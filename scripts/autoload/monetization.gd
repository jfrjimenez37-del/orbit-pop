extends Node
## Monetization facade: rewarded "continue", paced interstitials and one-time purchases.
## Providers are swappable: real plugins on Android (AdMob / Google Play Billing) when they are
## installed, clearly-labelled test providers on PC and debug builds, nothing otherwise.
## Hard rule: no ad is ever shown while a run is active.

signal rewarded_finished(placement: String, granted: bool)
signal purchase_result(product_id: String, ok: bool, message: String)
signal store_changed

const AdsMock := preload("res://scripts/monetization/ads_mock.gd")
const AdsAdmob := preload("res://scripts/monetization/ads_admob.gd")
const AdsWeb := preload("res://scripts/monetization/ads_web.gd")
const StoreMock := preload("res://scripts/monetization/store_mock.gd")
const StorePlay := preload("res://scripts/monetization/store_play.gd")

var ads: Node        # null = ads disabled
var store: Node      # null = store unavailable
var run_active := false
var ads_mode := "none"
var store_mode := "none"   # "play" | "test" | "app" (browser version: the shop is shown, buying opens Google Play)
var clock := func() -> float: return Time.get_ticks_msec() / 1000.0
var unix := func() -> float: return Time.get_unix_time_from_system()   # offer countdowns (saved)
var last_bonus := 0              # bonus coins of the purchase just completed (for the toast)
var _bonus_for := {}             # product id -> bonus locked in when the purchase started

var _runs_since_ad := 0
var _last_ad_time := -1e9
var _placement := ""
var _after_interstitial: Callable


func _ready() -> void:
	var android := OS.has_feature("android")
	var force_mock := OS.get_cmdline_user_args().has("--mock-monetization")
	if Web.on() and not force_mock:
		_set_ads(AdsWeb.new(), "web")
		if str(Web.page().tienda()) == "prueba":
			_set_store(StoreMock.new(), "test")
		else:
			store_mode = "app"
		return
	if android and AdsAdmob.plugin_script() != null and not force_mock:
		_set_ads(AdsAdmob.new(), "admob")
	elif OS.is_debug_build() or force_mock:
		_set_ads(AdsMock.new(), "test")
	if android and StorePlay.plugin_script() != null and not force_mock:
		_set_store(StorePlay.new(), "play")
	elif OS.is_debug_build() or force_mock:
		_set_store(StoreMock.new(), "test")
	Diag.log("ads=%s (admob plugin %s)  store=%s (billing plugin %s)" % [ads_mode if ads else "none",
		"yes" if AdsAdmob.plugin_script() != null else "NO", store_mode if store else "none",
		"yes" if StorePlay.plugin_script() != null else "NO"])


func _set_ads(node: Node, mode: String) -> void:
	if ads:
		ads.queue_free()
	ads = node
	ads_mode = mode
	add_child(ads)
	ads.rewarded_done.connect(_on_rewarded_done)
	ads.interstitial_done.connect(_on_interstitial_done)
	ads.start()


func _set_store(node: Node, mode: String) -> void:
	if store:
		store.queue_free()
	store = node
	store_mode = mode
	add_child(store)
	store.prices_updated.connect(func(): store_changed.emit())
	store.purchase_done.connect(_on_purchase_done)
	store.restored.connect(_on_restored)
	store.start(MonetizationConfig.PRODUCTS)


## For tests: plug instant test providers.
func use_test_providers() -> void:
	_set_ads(AdsMock.new(), "test")
	ads.instant = true
	_set_store(StoreMock.new(), "test")


# ------------------------------------------------------------------ ads

func ads_removed() -> bool:
	return Save.owns("no_ads")


## NO ADS owners get one free continue a day; after that the continue is a video like for
## everyone (a rewarded video is a choice, never an interruption).
func continue_is_free() -> bool:
	return Save.owns("no_ads") and Save.free_continue_day != Save.day_number()


func can_continue(score: int, already_used: bool) -> bool:
	if run_active or already_used or score < MonetizationConfig.CONTINUE_MIN_SCORE:
		return false
	return continue_is_free() or rewarded_ready()


func rewarded_ready() -> bool:
	return ads != null and ads.rewarded_ready()


func show_banner() -> void:
	if ads != null and not ads_removed():
		ads.show_banner()


func hide_banner() -> void:
	if ads != null:
		ads.hide_banner()


func show_rewarded(placement: String) -> bool:
	if run_active or ads == null or not ads.rewarded_ready() or _placement != "":
		return false
	_placement = placement
	ads.show_rewarded()
	return true


func _on_rewarded_done(granted: bool) -> void:
	var p := _placement
	_placement = ""
	# a watched rewarded ad counts as the player's ad break
	_runs_since_ad = 0
	_last_ad_time = clock.call()
	rewarded_finished.emit(p, granted)


var _last_record := false


## Called once per finished run (game over).
func on_game_over(record := false) -> void:
	_runs_since_ad += 1
	_last_record = record


func should_show_interstitial() -> bool:
	return not run_active and ads != null and not ads_removed() \
		and Save.games >= MonetizationConfig.INTERSTITIAL_GRACE_GAMES \
		and int(Save.stats.get("days_played", 0)) >= MonetizationConfig.INTERSTITIAL_GRACE_DAYS \
		and Save.sessions >= 2 and not _last_record \
		and _runs_since_ad >= MonetizationConfig.INTERSTITIAL_EVERY_RUNS \
		and clock.call() - _last_ad_time >= MonetizationConfig.INTERSTITIAL_COOLDOWN \
		and ads.interstitial_ready()


## Use between runs (retry / menu). Runs `then` right away, or after a paced interstitial.
var ad_since_offer := false   # a forced ad was shown since the last offer (-> NO ADS offer)
var offer_this_session := false


## Offer to show on this game over (see Offers), or {}.
func offer_for(score: int, record: bool) -> Dictionary:
	if not store_available():
		return {}
	var cost := -1
	for a in Upgrades.ABILITIES:
		var c := Upgrades.price(a["id"], Save.ability(a["id"]))
		if Save.ability_unlocked(a["id"]) and c > 0 and (cost < 0 or c < cost):
			cost = c
	var o := Offers.pick({"games": Save.games, "score": score, "best": Save.best, "record": record, "coins": Save.coins,
		"upgrade_cost": cost, "ad_shown": ad_since_offer, "session_shown": offer_this_session, "today": Save.day_number(),
		"owned": func(id): return Save.owns(id) and not MonetizationConfig.CONSUMABLES.has(id), "last_shown": Save.offers})
	if not o.is_empty():
		offer_this_session = true
		ad_since_offer = false
		Save.offers[o["id"]] = Save.day_number()
		Save.offer_live = Offers.make_live(o, unix.call())
		Save.save_data()
	return o


## Seconds left on the bonus of the live offer for `id` (0 = none, or already owned).
func offer_secs(id: String) -> int:
	if Save.owns(id) and not MonetizationConfig.CONSUMABLES.has(id):
		return 0
	return Offers.seconds_left(Save.offer_live, id, unix.call())


## The product with a running bonus ("" = none).
func live_offer_id() -> String:
	var id: String = Save.offer_live.get("id", "")
	return id if id != "" and offer_secs(id) > 0 else ""


func between_runs(then: Callable) -> void:
	if should_show_interstitial():
		ad_since_offer = true
		_after_interstitial = then
		_runs_since_ad = 0
		_last_ad_time = clock.call()
		Progress.ga.design("Ads:Interstitial:Shown", Save.games)
		ads.show_interstitial()
	else:
		then.call()


func _on_interstitial_done() -> void:
	var cb := _after_interstitial
	_after_interstitial = Callable()
	if cb.is_valid():
		cb.call()


# ------------------------------------------------------------------ store

func store_available() -> bool:
	return store != null and store.available()


func price(id: String) -> String:
	return store.price(id) if store else MonetizationConfig.FALLBACK_PRICES.get(id, "?")


func buy(id: String) -> void:
	if store_mode == "app":
		Web.page().abre("play")
		return
	if Save.owns(id) and not MonetizationConfig.CONSUMABLES.has(id):
		purchase_result.emit(id, true, "OWNED")
		return
	if not store_available():
		purchase_result.emit(id, false, "STORE OFFLINE")
		return
	# the bonus counts if the purchase starts before the countdown ends (Play may confirm it later)
	if offer_secs(id) > 0:
		_bonus_for[id] = int(Save.offer_live.get("bonus", 0))
	store.buy(id)


func restore() -> void:
	if store_available():
		store.restore()


func _on_purchase_done(id: String, ok: bool, message: String) -> void:
	last_bonus = 0
	if ok:
		if MonetizationConfig.CONSUMABLES.has(id):
			Save.add_coins(MonetizationConfig.CONSUMABLES[id])
		else:
			Save.grant(id)
		last_bonus = int(_bonus_for.get(id, 0))
		_bonus_for.erase(id)
		if last_bonus > 0:
			Save.add_coins(last_bonus)
			if Save.offer_live.get("id", "") == id:
				Save.offer_live = {}
			Save.save_data()
	elif message != "PENDING":
		_bonus_for.erase(id)
	if ok and ads_removed():   # the banner on screen goes away with the purchase
		hide_banner()
	purchase_result.emit(id, ok, message)
	store_changed.emit()


func _on_restored(owned: Array) -> void:
	for id in owned:
		Save.grant(id)
	purchase_result.emit("restore", true, "RESTORED")
	store_changed.emit()


## Welcome offer: after the 5th and the 20th run (not while one is still running), if Play sells
## the half-price pack and no pack is owned.
func should_offer_welcome() -> bool:
	var at: Array = MonetizationConfig.WELCOME_AT_GAMES
	return Save.welcome_count < at.size() and Save.games >= int(at[Save.welcome_count]) and welcome_secs() <= 0 \
		and store_available() and store.has_method("listed") and store.listed(MonetizationConfig.WELCOME_PRODUCT) \
		and starter_listed()


func start_welcome() -> void:
	Save.welcome_shown = true
	Save.welcome_count += 1
	# a player past both marks (old save) gets it once, not twice in a row
	while Save.welcome_count < MonetizationConfig.WELCOME_AT_GAMES.size() \
			and Save.games >= int(MonetizationConfig.WELCOME_AT_GAMES[Save.welcome_count]):
		Save.welcome_count += 1
	Save.welcome_until = int(unix.call()) + MonetizationConfig.WELCOME_HOURS * 3600
	Save.save_data()


## Seconds left on the welcome offer (0 = over, never started, or a pack is owned).
func welcome_secs() -> int:
	if not starter_listed():
		return 0
	return maxi(0, Save.welcome_until - int(unix.call()))


func should_offer_starter() -> bool:
	return not Save.starter_seen and Save.games >= MonetizationConfig.STARTER_AFTER_GAMES \
		and not Save.owns("no_ads") and store_available()


func starter_listed() -> bool:
	return not Save.owns("starter") and not Save.owns("no_ads")


## GDPR: re-open the consent / privacy options form. Returns false when there is no real form (PC/test).
func show_privacy_options() -> bool:
	if ads != null and ads.has_method("show_privacy"):
		ads.show_privacy()
		return true
	return false
