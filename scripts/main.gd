extends Node2D
## ORBIT POP — game state machine and core loop.

enum S { MENU, PLAYING, DYING, OVER, SKINS, PAUSED, RESUMING, SHOP, RANKING, ABILITIES }

const SUBSTEP := 1.0 / 120.0
const HIT_STOP := 0.09
const DEATH_DELAY := 0.8

@onready var bg: Backdrop = $Background
@onready var world: Node2D = $World
@onready var planet: Planet = $World/Planet
@onready var hazards_root: Node2D = $World/Hazards
@onready var player: OrbitPlayer = $World/Player
@onready var fx: Fx = $World/Fx
@onready var ui: GameUI = $UI

var state := S.MENU
var director := Director.new()
## Longest a fairness check may run in one frame before going on in the next (Director.slice_us).
const CHECK_SLICE_US := 4000
var gt := 0.0                 # gameplay clock (drives every hazard)
var score := 0
var best_at_start := 0
## Duel or daily challenge run (see Duel, Daily): {kind ("duel" / "daily"), seed, target
## (score to beat, -1 = none yet), name, code}. Same seed for everyone, no abilities, no continue.
var duel := {}
var world_at_start := 1
var _pending_link := ""      # a duel link that arrived during a run (shown back in the menu)
var _perf_worst := 0.0       # slowest game frame of this run (ms), logged to DIAG at game over
var _killer := "None"        # obstacle kind that ended the run (statistics)
## First-run tutorial. Step 1: the first meteor comes, time slows to a stop just before it, the
## tip says TAP TO FLIP, and the game waits for the tap (no death possible meanwhile). Then NICE!
## Planet-jump tip: the first time the player is at a crossing of two planets, slow motion and
## TAP NOW! while the crossing lasts (up to 3 crossings).
const TUT_LEAD := 0.6          # s of game time before the first meteor arrives
const JUMP_TIP_SCALE := 0.3    # game speed while the planet-jump tip is shown
var _tut_step := 0             # 1 = waiting for the first tap, 0 = no tutorial in this run
var _tut_meteor: Hazard
var _tut_scale := 1.0          # game speed factor of the tutorial
var _tut_shown_at := -1.0
var _jump_tip := false
var _jump_tries := 0
var _event_stage := -1         # weekly event on a single world (Stages index), -1 = normal worlds
var _world_intro_left := 0.0   # first time in a world: a second of slow motion with its banner
## Gestures: the tap flips at once as always; keeping the finger still for HOLD_TIME starts the
## SLOW-MO; moving it SWIPE_PX within SWIPE_TIME undoes that flip and starts AIMING the TELEPORT:
## the game slows to AIM_SCALE, the finger drags the aim (AIM_GAIN x its move, from the player) to
## the nearest orbit point of any planet, and letting go warps there. Back on the player = cancel
## (no charge spent); after AIM_MAX real seconds it warps on its own.
const HOLD_TIME := 0.5
const HOLD_SHOW := 0.15        # the charging ring appears after this
const SWIPE_PX := 14.0
const SWIPE_TIME := 0.35
const AIM_SCALE := 0.15
const AIM_MAX := 1.6
const AIM_GAIN := 1.6
const AIM_CANCEL_PX := 7.0     # aim closer than this to the player: letting go cancels
var _aim := {}                 # {origin (finger at the swipe), pos (finger now), t (real s), k, a, cancel}
var aim_view: AimPreview
var _touch := {}               # {pos, t (real s), dir, orbit, done}
var _near_streak := 0          # combo: near misses in a row (a normal pass breaks it)
var best_combo := 0            # longest combo of this run (share card, stats)
var _death_frame: Image        # the field at the moment of the hit (share card)
var _killer_kind := ""         # obstacle kind that ended the run (tip after a bad run)
var _run_record := false
var _freeze := 0.0             # PERFECT hit-stop: the game stands still for a few frames
## Combo multiplier on the near-miss points only (so the worlds do not fly by): [combo from, x]
const COMBO_TIERS := [[10, 5], [6, 3], [3, 2]]
## Coins for reaching these combos in a run
const COMBO_COINS := {5: 5, 10: 15, 20: 40}
## A near miss closer than this (rad) is a PERFECT: flash, hit-stop, buzz, +2
const PERFECT_CLEAR := 0.045
const PERFECT_FREEZE := 0.07
var _missions_before: Array = []   # missions + weekly at the start of the run (menu card after it)
var _mission_card_pending := false
var _perf_slow := 0          # frames over 33 ms
var duel_lead := false
var record_announced := false
var hazards: Array = []
var bubbles: Array = []
var tapped_once := false
var near_count := 0
var continued := false        # rewarded continue already used this run
var bubbles_popped := 0
var picked_coins := 0         # coins collected on the orbits this run
var _hist: Array = []         # [time, angle, dir, orbit, omega] every ~20 ms (death report)
var coins_awarded := 0        # coins already paid out for this run (continue-safe)
var run_coins := 0            # coins shown on game over (doubled by a rewarded ad)
var coins_doubled := false
var shield_hits := 0          # SHIELD ability: hits left this run
var shield_recharge_at := -1.0
var teleports := 0            # TELEPORT ability charges left in this run
var turbo_charges := 0        # TURBO ability charges left in this run
var turbo_left := 0.0         # real seconds of TURBO still running (faster game, points x2)
var second_life := false      # SECOND LIFE ability unused in this run
var _layer := 0               # altitude layer (Stages.LAYERS) the run is in
var xp_awarded := 0           # XP already paid out for this run (continue-safe)
var stage := 0                # current world (Stages index)
var world_no := 1             # world number shown to the player
var _stage_pending := -1
var _morph_t := -1.0
const MORPH_TIME := 1.3
var shield_until := 0.0
var _death_angle := 0.0

var _grace := 0.0
var _state_t := 0.0
var _shake := 0.0
var _world_y := 0.0
var _world_y_target := 0.0
var _menu_flip := 2.0
var _resume_left := 0.0
var _tween: Tween


func _ready() -> void:
	randomize()
	director.slice_us = CHECK_SLICE_US
	aim_view = AimPreview.new()
	aim_view.z_index = 5
	aim_view.visible = false
	world.add_child(aim_view)
	player.set_skin(Save.skin)
	apply_style()
	player.reset()
	ui.play_pressed.connect(func():
		duel = {}
		start_run())
	ui.retry_pressed.connect(func():
		duel = {}
		Monetization.between_runs(start_run))
	ui.duel_new_pressed.connect(func():
		if state == S.OVER:   # rematch from the game over: same ad pacing as RETRY
			Monetization.between_runs(func(): start_duel({}))
		else:
			start_duel({}))
	ui.duel_accept_pressed.connect(start_duel)
	ui.duel_send_pressed.connect(_send_duel)
	Progress.shared.merged.connect(func():
		if state == S.MENU:
			apply_style()
			ui.refresh_menu()
			if ui.popup.visible and ui.popup.get_meta("kind", "") == "daily" and not Save.daily_available():
				ui.hide_popup())   # the gift was already taken on the other device
	Progress.linker.duel_link.connect(func(code):
		Progress.ga.design("Duel:LinkOpened")
		_pending_link = code
		_show_pending_link())
	ui.daily_pressed.connect(func():
		if state == S.OVER:   # another try from the game over: same ad pacing as RETRY
			Monetization.between_runs(start_daily)
		else:
			start_daily())
	ui.event_pressed.connect(func():
		if state == S.OVER:
			Monetization.between_runs(start_event)
		else:
			start_event())
	ui.daily_video_pressed.connect(func():
		if not Monetization.show_rewarded("daily_try"):
			ui.toast(L.t("NO_AD"), Color8(255, 150, 160)))
	ui.menu_pressed.connect(func():
		if state == S.OVER:
			Monetization.between_runs(go_menu)
		else:
			go_menu())
	ui.skins_pressed.connect(open_skins)
	ui.shop_pressed.connect(open_shop)
	ui.skin_selected.connect(_on_skin_selected)
	ui.continue_pressed.connect(_on_continue_pressed)
	ui.double_pressed.connect(func():
		if not Monetization.show_rewarded("double_coins"):
			ui.toast(L.t("NO_AD"), Color8(255, 150, 160)))
	ui.teleport_pressed.connect(use_teleport)
	ui.turbo_pressed.connect(use_turbo)
	ui.share_pressed.connect(_share)
	ui.ability_video_pressed.connect(func():
		if not Monetization.show_rewarded("ability_video"):
			ui.toast(L.t("NO_AD"), Color8(255, 150, 160)))
	ui.ranking_pressed.connect(open_ranking)
	ui.abilities_pressed.connect(open_abilities)
	ui.pause_pressed.connect(_pause)
	ui.resume_pressed.connect(_resume)
	ui.quit_pressed.connect(_quit_run)
	ui.language_changed.connect(func(): get_tree().reload_current_scene())
	ui.style_changed.connect(apply_style)
	ui.daily_claim.connect(_on_daily_claim)
	ui.free_coins_pressed.connect(func():
		if Save.free_ads_left() > 0 and not Monetization.show_rewarded("free_coins"):
			ui.toast(L.t("NO_AD"), Color8(255, 150, 160)))
	ui.buy_pressed.connect(func(id): Monetization.buy(id))
	ui.restore_pressed.connect(func(): Monetization.restore())
	Monetization.rewarded_finished.connect(_on_rewarded)
	Monetization.purchase_result.connect(_on_purchase_result)
	Monetization.store_changed.connect(func(): if state == S.SHOP: ui.refresh_shop())
	Web.fit(get_window())
	get_viewport().size_changed.connect(_layout)
	_layout()
	_world_y = _world_y_target
	go_menu()
	Sfx.set_music(true)
	if Web.on():   # opened with a code to go on with the game of another device (?t=)
		var code := str(Web.page().pase())
		if code != "" and Save.games == 0:
			ui.use_pass(code)
		elif code != "":
			ui.ask_pass(code)


func _layout() -> void:
	var sz := get_viewport_rect().size
	var cy := (sz.y + 8.0) * 0.5 if state in [S.MENU, S.SKINS, S.SHOP, S.RANKING, S.ABILITIES] else sz.y * 0.5 + 14.0
	_world_y_target = roundf(cy)


# ------------------------------------------------------------------ states

func go_menu() -> void:
	state = S.MENU
	duel = {}
	Sfx.set_group("")   # the menu keeps the main song
	Monetization.run_active = false
	Monetization.hide_banner()
	stage = 0
	world_no = 1
	_stage_pending = -1
	_morph_t = -1.0
	Orbit.reset()
	apply_style()
	_state_t = 0.0
	_clear_field()
	player.reset(player.angle)
	player.omega = 1.5
	player.happy = true
	planet.mood = Planet.Mood.SMILE
	_layout()
	bg.reset_climb()
	ui.show_menu()
	if _mission_card_pending:
		_mission_card_pending = false
		var now := Progress.missions() + [Progress.weekly()]
		var moved := false
		for k in mini(now.size(), _missions_before.size()):
			if int(now[k]["progress"]) != int(_missions_before[k]["progress"]) or bool(now[k]["done"]) != bool(_missions_before[k]["done"]):
				moved = true
		if moved and now.size() == _missions_before.size():
			ui.show_mission_progress(_missions_before, now)
	if _pending_link != "":
		_show_pending_link.call_deferred()
	elif Save.daily_available():
		ui.show_daily()
	elif Monetization.should_offer_welcome():
		Monetization.start_welcome()
		ui.show_welcome()
	elif Monetization.should_offer_starter() and Monetization.welcome_secs() <= 0:
		Save.starter_seen = true
		Save.save_data()
		ui.show_starter()


func open_skins() -> void:
	Progress.ga.design("UI:Open:Style")
	state = S.SKINS
	ui.show_skins()
	_menu_banner(ui.STYLE_H)


func open_abilities() -> void:
	Progress.ga.design("UI:Open:Abilities")
	state = S.ABILITIES
	ui.show_abilities()
	_menu_banner(ui.ABILITIES_H)


## Banner on a menu screen, only when the screen has room for it below its box.
func _menu_banner(box_h: int) -> void:
	if ui.banner_room(box_h):
		Monetization.show_banner()
	else:
		Monetization.hide_banner()


func open_ranking() -> void:
	Progress.ga.design("UI:Open:Ranking")
	state = S.RANKING
	ui.show_ranking()
	Monetization.show_banner()


func _resume() -> void:
	if state != S.PAUSED:
		return
	_resume_left = 1.2
	state = S.RESUMING
	ui.show_countdown(3)
	Sfx.play("tick")


## Leaving a paused run from the pause menu: it still counts (stats, coins, missions).
func _quit_run() -> void:
	if state != S.PAUSED:
		return
	Save.submit_run(score)
	Monetization.on_game_over()
	Progress.run_finished(score, world_no, gt)
	var earned := _run_coins()
	Save.add_coins(earned - coins_awarded)
	coins_awarded = earned
	_award_xp()
	if not duel.is_empty():
		var dr := _finish_duel()
		if dr["pay"] > 0:
			ui.toast(L.t("PLUS_COINS", dr["pay"]), Color8(255, 222, 70))
	Monetization.between_runs(go_menu)


# ------------------------------------------------------------------ duels

## d: a decoded friend's duel (Duel.decode), or {} to create a new challenge on a fresh seed.
func start_duel(d: Dictionary) -> void:
	Progress.ga.design("Duel:Start:" + ("New" if int(d.get("target", -1)) < 0 else "Reply"))
	ui.hide_popup()
	if d.is_empty():
		duel = {"kind": "duel", "seed": Duel.new_seed(randi()), "target": -1, "name": "", "code": ""}
	else:
		duel = {"kind": "duel", "seed": int(d["seed"]), "target": int(d["score"]), "name": str(d["name"]), "code": str(d["code"])}
		Save.duel_started(str(d["code"]))
	start_run()


## Today's challenge (same run for everyone), if a try is left.
func start_daily() -> void:
	Progress.ga.design("Daily:Start", Save.daily_tries_left())
	ui.hide_popup()
	if Save.daily_tries_left() <= 0:
		ui.toast(L.t("DAILY_NO_TRIES"), Color8(255, 150, 160))
		go_menu()
		return
	Save.daily_started()
	duel = {"kind": "daily", "seed": Daily.seed_for(Save.daily_today()), "target": int(Save.daily_state()["best"]),
		"name": "", "code": ""}
	start_run()


## This week's event (see Events): same run for everyone this week, unlimited tries.
func start_event() -> void:
	var ev := Save.event_info()
	Progress.ga.design("Event:Start:" + str(ev["id"]), int(Save.event_state()["tries"]))
	ui.hide_popup()
	Save.event_started()
	duel = {"kind": "event", "seed": Events.seed_for(Save.event_week()), "target": int(Save.event_state()["best"]),
		"name": "", "code": "", "event": ev}
	start_run()


## After a duel run: {mode: "new" | "reply", result, pay, mine, theirs, name, code (to send)}.
## After a daily try: {mode: "daily", best (new best today), pay, today (best), tries, video}.
func _finish_duel() -> Dictionary:
	if duel.get("kind", "duel") == "event":
		var er := Save.event_finished(score)
		var wk := int(Save.event_state()["best"])
		Progress.submit_board("EVENT", wk)
		var eout := {"mode": "event", "best": er["best"], "pay": er["pay"], "week": wk, "mine": score,
			"paid": int(Save.event_state()["paid"])}
		duel["last"] = eout
		Progress.ga.design("Event:Finish:" + str(duel["event"]["id"]), score)
		Progress.ga.resource("Source", "Coins", int(er["pay"]), "Event", str(duel["event"]["id"]))
		if int(er["pay"]) > 0:
			Sfx.play("record")
		return eout
	if duel.get("kind", "duel") == "daily":
		var r := Save.daily_finished(score)
		var today := int(Save.daily_state()["best"])
		Progress.submit_board("DAILY", today)
		var dout := {"mode": "daily", "best": r["best"], "pay": r["pay"], "today": today, "mine": score,
			"tries": Save.daily_tries_left(), "video": Save.daily_video_left() if Monetization.rewarded_ready() else 0}
		duel["last"] = dout
		Progress.ga.design("Daily:Finish", score)
		return dout
	var me := Duel.clean_name(Progress.games.player_name if Progress.games.player_name != "" else Progress.shared.player_name)
	var out := {"mine": score, "theirs": int(duel["target"]), "name": str(duel["name"]), "pay": 0, "result": "",
		"code": Duel.encode(int(duel["seed"]), score, me)}
	if int(duel["target"]) < 0:
		out["mode"] = "new"
	else:
		out["mode"] = "reply"
		out["result"] = Duel.outcome(score, int(duel["target"]))
		out["pay"] = Save.duel_finished(out["result"])
		Sfx.play("record" if out["result"] == "win" else "unlock")
	Save.duel_created(str(out["code"]))
	duel["last"] = out
	Progress.ga.design("Duel:Result:" + (str(out["result"]).capitalize() if out["mode"] == "reply" else "New"), score)
	Progress.ga.resource("Source", "Coins", int(out["pay"]), "Duel", str(out["result"]))
	return out


## A friend's duel link opens the challenge in the menu (never in the middle of a run).
func _show_pending_link() -> void:
	if _pending_link == "" or state != S.MENU:
		return
	ui.offer_duel_text(_pending_link)
	_pending_link = ""


## Shares my score on this run: a new challenge, or my answer to a friend's duel (won or tied).
func _send_duel() -> void:
	Progress.ga.design("Duel:Share")
	var last: Dictionary = duel.get("last", {})
	if last.is_empty():
		return
	var key := "DUEL_SHARE" if last["mode"] == "new" else "DUEL_SHARE_BACK"
	var text := L.t(key, [int(last["mine"]), Linker.duel_url(str(last["code"]))])
	if not Progress.sharer.share_score(text, null):
		ui.toast(L.t("COPIED"), Color8(120, 255, 200))


## Shares a designed score card (the moment of the hit, score, world, best combo, a dare) and a
## text with the store link.
func _share() -> void:
	Progress.ga.design("Share:Card", score)
	var w := Stages.world(stage)
	var img: Image = await ui.share_card(_death_frame, {"score": score, "world": world_no,
		"world_name": L.t("WORLD_" + str(w["id"]).to_upper()), "combo": best_combo, "record": _run_record})
	if not Progress.share(score, img):
		ui.toast(L.t("COPIED"), Color8(120, 255, 200))


func open_shop(tab := "packs") -> void:
	Progress.ga.design("UI:Open:Shop:" + tab)
	state = S.SHOP
	ui.show_shop(tab)
	Monetization.show_banner()


func apply_style() -> void:
	player.set_skin(Save.skin)
	player.trail_style = Save.trail
	_apply_world(stage, false)


func _apply_world(i: int, animated: bool) -> void:
	var w := Stages.world(i)
	ui.set_field_reach(Stages.reach(i))
	bg.apply_world(w, animated)
	planet.set_world(w.get("planets", [w["planet"], w.get("planet2", w["planet"])]))


func _on_daily_claim(doubled: bool) -> void:
	Progress.ga.design("Gift:Claim:" + ("Video" if doubled else "Free"), Save.daily_day)
	if doubled:
		if not Monetization.show_rewarded("daily_double"):
			ui.toast(L.t("NO_AD"), Color8(255, 150, 160))
		return
	_give_daily(1)


func _give_daily(mult: int) -> void:
	var g := Save.claim_daily(mult)
	if g.is_empty():
		return
	ui.toast(L.t("PLUS_COINS", int(g["coins"]) * mult), Color8(255, 222, 70))
	Sfx.play("unlock")
	ui.hide_popup()
	ui.refresh_menu()


const _STORE_MSG := {"TEST PURCHASE": "TEST_PURCHASE", "THANK YOU!": "THANKS", "CANCELLED": "CANCELLED", "PENDING": "PENDING",
	"FAILED": "FAILED", "RESTORED": "RESTORED", "OWNED": "OWNED", "STORE OFFLINE": "STORE_OFFLINE", "STORE ERROR": "STORE_ERROR"}


func _on_purchase_result(id: String, ok: bool, message: String) -> void:
	if ok and id != "restore":
		var price := str(MonetizationConfig.FALLBACK_PRICES.get(id, "$0")).trim_prefix("$")
		Progress.ga.business("Product", id, roundi(float(price) * 100.0))
	Progress.ga.design("Shop:Purchase:%s:%s" % [id, "OK" if ok else str(message)])
	var text := L.t(_STORE_MSG[message]) if _STORE_MSG.has(message) else message
	if MonetizationConfig.CONSUMABLES.has(id) and ok:
		text = L.t("PLUS_COINS", MonetizationConfig.CONSUMABLES[id] + Monetization.last_bonus)
	elif ok and Monetization.last_bonus > 0:
		text = L.t("OFFER_BOUGHT", Monetization.last_bonus)
	ui.toast(text, Color8(120, 255, 200) if ok else Color8(255, 150, 160))
	Sfx.play("unlock" if ok and id != "restore" else ("select" if ok else "deny"))
	if state == S.SHOP:
		ui.refresh_shop()
	elif state == S.MENU:
		ui.refresh_menu()


func _on_continue_pressed() -> void:
	if Monetization.continue_is_free():
		Save.free_continue_day = Save.day_number()
		Save.save_data()
		revive()
		return
	if not Monetization.show_rewarded("continue"):
		ui.toast(L.t("NO_AD"), Color8(255, 150, 160))


func _on_rewarded(placement: String, granted: bool) -> void:
	Progress.ga.design("Ads:Rewarded:%s:%s" % [placement, "Granted" if granted else "Closed"])
	match placement:
		"double_coins":
			if granted and not coins_doubled:
				coins_doubled = true
				Save.add_coins(run_coins)
				run_coins *= 2
				ui.set_over_coins(run_coins, false)
				Sfx.play("unlock")
			return
		"daily_double":
			if granted:
				_give_daily(2)
			return
		"ability_video":
			if granted:
				var up: String = Save.video_ad_watched()
				if up != "":
					ui.toast(L.t("UPGRADED", L.t("AB_" + up.to_upper())), Color8(120, 255, 200))
					Sfx.play("unlock")
				ui.refresh_abilities()
			return
		"daily_try":
			if granted:
				Save.daily_extra_try()
				start_daily()
			return
		"free_coins":
			if granted:
				Save.note_free_ad()
				Save.add_coins(MonetizationConfig.FREE_COIN_AD_REWARD)
				ui.toast(L.t("PLUS_COINS", MonetizationConfig.FREE_COIN_AD_REWARD), Color8(255, 222, 70))
				Sfx.play("unlock")
				ui.refresh_shop()
			return
	if placement == "continue" and state == S.OVER:
		if granted:
			revive()
		else:
			ui.toast(L.t("NO_REWARD"), Color8(255, 150, 160))
			ui.show_game_over(score, Save.best, false, [], false)


## Rewarded continue: same run, same score, field cleared and a short shield.
func revive() -> void:
	Save.undo_last_run()
	for h in hazards:
		h.queue_free()
	hazards.clear()
	continued = true
	state = S.PLAYING
	Monetization.run_active = true
	_grace = 0.3
	var k := player.orbit
	player.reset(_death_angle)
	player.orbit = mini(k, Orbit.count() - 1)
	player.happy = false
	shield_until = gt + MonetizationConfig.CONTINUE_SHIELD
	director.next_t = gt + 1.0
	planet.mood = Planet.Mood.SMILE
	ui.show_hud_continue(score, best_at_start)
	if record_announced:
		ui.announce_record()
	Sfx.play("go")


func _on_skin_selected(i: int) -> void:
	Save.skin = i
	Save.save_data()
	player.set_skin(i)


func start_run() -> void:
	_clear_field()
	state = S.PLAYING
	_state_t = 0.0
	_grace = 0.12
	gt = 0.0
	score = 0
	near_count = 0
	tapped_once = false
	record_announced = false
	continued = false
	shield_until = 0.0
	bubbles_popped = 0
	picked_coins = 0
	_hist.clear()
	coins_awarded = 0
	run_coins = 0
	coins_doubled = false
	Monetization.run_active = true
	Monetization.hide_banner()
	var dm := not duel.is_empty()
	shield_hits = 0 if dm else Upgrades.shield_hits(Save.ability("shield"))
	shield_recharge_at = -1.0
	player.shield_boost = shield_hits > 0
	player.shield_layers = shield_hits
	teleports = 0 if dm else Save.ability("teleport")
	turbo_charges = 0 if dm else Save.ability("turbo")
	turbo_left = 0.0
	player.turbo = false
	second_life = not dm and Save.ability("secondlife") > 0
	duel_lead = false
	xp_awarded = 0
	stage = 0
	world_no = 1
	_stage_pending = -1
	_morph_t = -1.0
	Orbit.set_time(0.0)
	Orbit.reset()
	_apply_world(0, false)
	Progress.run_started()
	best_at_start = Save.best
	if dm:
		director.reset(int(duel["seed"]), Duel.RECENT_AVG)
	else:
		director.reset(randi(), Save.recent_average())
	director.bubble_rate = 1.0
	var ev: Dictionary = duel.get("event", {}) if dm else {}
	director.only = ev.get("only", [])
	director.only_kinds = ev.get("kinds", [])
	director.omega_mul = float(ev.get("omega", 1.0))
	director.surges = ev.is_empty()   # a weekly event already has its own theme
	director.escalate = not ev.is_empty()
	_event_stage = int(ev.get("stage", -1))
	if _event_stage >= 0:
		# the whole run on one world (no world changes, see _add_score)
		stage = _event_stage
		Orbit.set_shape(Stages.LIST[stage]["orbits"], true, Stages.motion(stage))
		_apply_world(stage, false)
		director.stage = stage
	_layer = Stages.layer(score)
	Sfx.set_group(Sfx.group_for_stage(stage))
	player.reset(-PI * 0.5)
	player.happy = false
	player.omega = director.omega(0.0)
	planet.mood = Planet.Mood.SMILE
	bg.speed_mul = 1.0
	_layout()
	ui.show_hud(best_at_start, Save.games < 5)
	ui.set_score(score)
	ui.set_world_progress(score, best_at_start)
	ui.set_teleport(teleports)
	ui.set_turbo(turbo_charges)
	ui.set_run_coins(0)
	if dm and duel.get("kind", "duel") == "event":
		ui.set_event_target(L.t("EV_" + str(duel["event"]["id"]).to_upper()), int(duel["target"]))
	elif dm and duel.get("kind", "duel") == "daily":
		ui.set_daily_target(int(duel["target"]))
	elif dm and int(duel["target"]) >= 0:
		ui.set_duel_target(str(duel["name"]), int(duel["target"]))
	world_at_start = int(Save.stats.get("best_world", 1))
	_perf_worst = 0.0
	_perf_slow = 0
	ui.set_altitude(score)
	bg.reset_climb()
	_killer = "None"
	_tut_step = 1 if duel.is_empty() and Save.games == 0 and not Save.tutorial_done else 0
	_tut_meteor = null
	_tut_scale = 1.0
	_world_intro_left = 0.0
	_touch = {}
	_aim_stop()
	player.hold = 0.0
	_near_streak = 0
	best_combo = 0
	_freeze = 0.0
	ui.set_combo(0, 1)
	_ability_tip()
	_missions_before = Progress.missions() + [Progress.weekly()]
	_tut_shown_at = -1.0
	_jump_tip = false
	ui.hide_tip()
	if dm and duel.get("kind", "duel") == "event":
		var ek := "EV_" + str(duel["event"]["id"]).to_upper()
		ui.show_tip(L.t(ek), L.t("EVENT_RAMP"), 3.0)
	Progress.ga.progression("Start", _ga_mode(), _ga_world())
	Sfx.play("go")


func _clear_field() -> void:
	for h in hazards:
		h.queue_free()
	for b in bubbles:
		b.queue_free()
	hazards.clear()
	bubbles.clear()
	fx.clear()


## Statistics: the run's mode and world as GameAnalytics progression levels.
func _ga_mode() -> String:
	if duel.is_empty():
		return "Normal"
	return {"daily": "Daily", "event": "Event"}.get(duel.get("kind", "duel"), "Duel")


func _ga_world() -> String:
	return "World%02d" % world_no


func _die() -> void:
	_death_report()
	if second_life:
		_use_second_life()
		return
	state = S.DYING
	Monetization.run_active = false
	_death_frame = null
	_capture_death()
	_death_angle = player.angle
	_state_t = 0.0
	player.die()
	planet.mood = Planet.Mood.WORRY
	_shake = 5.0
	fx.burst(player.position, 22, [Color.WHITE, player.color(), Color8(255, 236, 90)], 110.0, 0.6, 3.0, 120.0)
	fx.ring(player.position, Color.WHITE, 4.0, 26.0, 0.35)
	Sfx.play("hit")
	Save.vibrate(70)


func _game_over() -> void:
	state = S.OVER
	Diag.log("perf: world %d, worst frame %.0f ms, %d frames over 33 ms" % [world_no, _perf_worst, _perf_slow])
	var res := Save.submit_run(score)
	_run_record = res["record"] and score > 0
	if best_combo >= 3:
		Progress.ga.design("Run:BestCombo", best_combo)
	Monetization.on_game_over(res["record"] and score > 0)
	Progress.run_finished(score, world_no, gt)
	var earned := _run_coins()
	Save.add_coins(earned - coins_awarded)
	run_coins = earned - coins_awarded
	coins_awarded = earned
	var ga = Progress.ga
	ga.progression("Fail", _ga_mode(), _ga_world(), "", score)
	ga.design("Death:%s:%s" % [_killer, _ga_world()], score)
	ga.design("Run:Seconds:" + _ga_mode(), roundf(gt))
	ga.design("Run:NearMisses", near_count)
	if continued:
		ga.design("Run:Continued", score)
	ga.resource("Source", "Coins", run_coins, "Run", _ga_mode())
	var xp_gain := _award_xp()
	ui.show_game_over(score, Save.best, res["record"], res["unlocked"], duel.is_empty() and Monetization.can_continue(score, continued),
		Monetization.continue_is_free())
	ui.show_over_progress(score, _run_record, _event_stage < 0)
	# a bad run (nothing new): a tip about the obstacle that got the player
	if duel.is_empty() and not _run_record and res["unlocked"].is_empty() and (Save.games <= 25 or score < maxi(10, Save.best / 3)):
		ui.show_over_tip(_killer_kind)
		Progress.ga.design("Tip:Shown:" + (_killer_kind if _killer_kind != "" else "any"))
	if not duel.is_empty():
		var dr := _finish_duel()
		ui.show_duel_result(dr)
	ui.set_over_coins(run_coins, run_coins > 0 and not coins_doubled and Monetization.rewarded_ready())
	ui.set_over_xp(xp_gain)
	for msg in Progress.take_pending():
		ui.toast(msg, Color8(255, 236, 140))
	if res["record"] and score > 0:
		Sfx.play("record")
	elif not res["unlocked"].is_empty():
		Sfx.play("unlock")
	# a happy moment (record, new world, won duel, daily best) is when we may ask for a rating
	var last: Dictionary = duel.get("last", {})
	var happy := Reviewer.happy(res["record"] and score > 0, score, int(Save.stats.get("best_world", 1)) > world_at_start,
		last.get("result", "") == "win", bool(last.get("best", false)) and score >= Reviewer.MIN_SCORE)
	_mission_card_pending = true
	if not res["unlocked"].is_empty():
		var idx: int = res["unlocked"][-1]
		get_tree().create_timer(0.8).timeout.connect(func():
			if state == S.OVER and not ui.popup.visible:
				ui.show_reveal("skins", idx))
		return   # the new skin is the moment: no rating request or offer on top of it
	var asked := Progress.reviewer.maybe_ask(Save, happy)
	if not duel.is_empty():
		return   # the duel / daily result is the moment: no permission request or offer on top of it
	if not asked:
		Progress.notifier.maybe_ask_permission(Save)
	# otherwise maybe an offer at the right moment (near record, short of an upgrade...)
	var offer: Dictionary = {} if asked else Monetization.offer_for(score, res["record"] and score > 0)
	if not offer.is_empty():
		get_tree().create_timer(0.7).timeout.connect(func():
			if state == S.OVER:
				ui.show_offer(offer["id"], offer["why"]))


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	_gesture(event)
	var tap := false
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and state == S.PLAYING \
			and ui.blocks_tap(event.position):
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_T and state == S.PLAYING:
		use_teleport()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_S and state == S.PLAYING:
		use_turbo()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]:
		if state == S.PLAYING:
			_pause()
		elif state == S.PAUSED:
			_resume()
		return
	if event is InputEventScreenTouch and event.pressed:
		tap = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		tap = true
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_SPACE, KEY_UP, KEY_ENTER, KEY_DOWN]:
		if state == S.OVER and _state_t > 0.3:
			start_run()
			return
		if state == S.MENU:
			start_run()
			return
		tap = true
	if not tap:
		return
	match state:
		S.PLAYING:
			if _grace <= 0.0:
				var before := {"pos": event.position if "position" in event else Vector2.ZERO,
					"t": Time.get_ticks_msec() / 1000.0, "dir": player.dir, "orbit": player.orbit, "done": false,
					"pointer": not (event is InputEventKey)}
				_flip()
				_touch = before if before["pointer"] else {}
		S.PAUSED:
			pass  # use the CONTINUE / MENU buttons


## Tutorial pacing (see TUT_LEAD): slows the game to a stop before the first meteor until the
## first tap, and to JUMP_TIP_SCALE while the planet-jump tip is up.
func _tutorial(delta: float) -> void:
	var target := 1.0
	if _tut_step == 1 and _tut_meteor != null and is_instance_valid(_tut_meteor):
		if gt >= _tut_meteor.t_danger_start - TUT_LEAD:
			target = 0.0
			if _tut_shown_at < 0.0:
				_tut_shown_at = gt
				ui.hide_hint()
				ui.show_tip(L.t("TAP_HINT"), L.t("TUT_TAP_SUB"))
				Progress.ga.design("Tutorial:Tap:Shown")
	if duel.is_empty() and not Save.jump_tip_done and _tut_step == 0 and Orbit.count() >= 2:
		var at := Orbit.crossing_at(player.angle, player.orbit) >= 0
		if at and not _jump_tip:
			_jump_tip = true
			_jump_tries += 1
			ui.show_tip(L.t("TUT_JUMP"), L.t("TUT_JUMP_SUB"))
			Progress.ga.design("Tutorial:Jump:Shown", _jump_tries)
		elif not at and _jump_tip:
			_jump_tip = false
			ui.hide_tip()
			if _jump_tries >= 3:
				Save.jump_tip_done = true   # three crossings without a jump: stop insisting
				Progress.ga.design("Tutorial:Jump:Skipped")
		if _jump_tip:
			target = JUMP_TIP_SCALE
	if _world_intro_left > 0.0:
		_world_intro_left -= delta
		target = minf(target, 0.35)
	_tut_scale = move_toward(_tut_scale, target, delta * 5.0)


func _flip() -> void:
	var switched := player.tap()
	if _tut_step == 1:
		_tut_step = 0
		_tut_scale = 1.0
		Save.tutorial_done = true
		Save.save_data()
		ui.show_tip(L.t("TUT_NICE"), L.t("TUT_NICE_SUB"), 2.2)
		Progress.ga.design("Tutorial:Tap:Done", roundf(gt))
	if _jump_tip and switched:
		_jump_tip = false
		Save.jump_tip_done = true
		Save.save_data()
		ui.show_tip(L.t("TUT_NICE"), L.t("TUT_JUMP_DONE"), 2.0)
		Progress.ga.design("Tutorial:Jump:Done", _jump_tries)
	if not tapped_once:
		tapped_once = true
		ui.hide_hint()
	if switched:
		fx.ring(player.position, Color8(255, 236, 90), 4.0, 16.0, 0.25)
		fx.text(L.t("SWITCH_FX"), player.position + Vector2(0, -14), Color8(255, 236, 90))
		Sfx.play("close", 1.3, -4.0)
		Progress.event("switch")
		return
	Progress.event("flip")
	var back := -Vector2(-sin(player.angle), cos(player.angle)) * player.dir
	fx.burst(player.position, 5, [Color.WHITE, player.color()], 40.0, 0.25, 2.0, 0.0, back, 0.7)
	Sfx.play("flip", randf_range(0.95, 1.08))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()
		Progress.notifier.reschedule(Save)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match state:
			S.PLAYING, S.RESUMING:
				_pause()
			S.PAUSED, S.OVER, S.SKINS, S.SHOP, S.RANKING, S.ABILITIES:
				go_menu()
			S.MENU:
				get_tree().quit()


func _pause() -> void:
	if state == S.PLAYING or state == S.RESUMING:
		state = S.PAUSED
		ui.show_pause()


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_state_t += delta
	_grace -= delta
	_world_y = lerpf(_world_y, _world_y_target, minf(1.0, delta * 8.0))
	_shake = maxf(0.0, _shake - delta * 18.0)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	world.position = Vector2(roundf(get_viewport_rect().size.x * 0.5), roundf(_world_y + _sway())) + sh.round()
	_update_ascent(delta)
	match state:
		S.MENU, S.SKINS, S.SHOP, S.RANKING, S.ABILITIES:
			_menu_flip -= delta
			if _menu_flip <= 0.0:
				_menu_flip = randf_range(1.6, 3.6)
				player.flip()
			player.advance(delta)
		S.PLAYING:
			_hold_update()
			_tutorial(delta)
			var left := delta * _tut_scale
			if _freeze > 0.0:   # PERFECT hit-stop: nothing moves for a moment (fair: the hazards stop too)
				_freeze -= delta
				left = 0.0
			if turbo_left > 0.0:
				turbo_left -= delta
				left *= Upgrades.TURBO_SCALE
				if turbo_left <= 0.0:
					_turbo_end()
			if not _aim.is_empty():
				left *= AIM_SCALE
				_aim_update(_aim["pos"])   # planets move: keep the aim on an orbit
				if Time.get_ticks_msec() / 1000.0 - float(_aim["t"]) > AIM_MAX:
					_aim_finish()
			var t0 := Time.get_ticks_usec()
			while left > 0.0 and state == S.PLAYING:
				var step := minf(SUBSTEP, left)
				left -= step
				_sim(step)
			# performance report for testers (DIAG): the slowest game frame of the run
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			_perf_worst = maxf(_perf_worst, ms)
			if ms > 33.0:
				_perf_slow += 1
		S.DYING:
			var vis_dt := 0.0 if _state_t < HIT_STOP else delta * 0.6
			gt += vis_dt
			_tick_objects()
			if _state_t >= DEATH_DELAY:
				_game_over()
		S.OVER:
			gt += delta
			_tick_objects()
		S.RESUMING:
			_resume_left -= delta
			ui.show_countdown(ceili(_resume_left / 0.4))
			if _resume_left <= 0.0:
				state = S.PLAYING
				ui.show_hud_resume()
	planet.look = Vector2(cos(player.angle), sin(player.angle))
	planet.player_angle = player.angle
	planet.player_orbit = player.orbit
	planet.player_pos = player.position
	_cleanup()


## Visual only: the whole planetary system gently rises and falls in later worlds.
func _sway() -> float:
	if state != S.PLAYING or Save.reduce_motion or world_no < 6:
		return 0.0
	var amp := 2.0 if world_no < 11 else 4.0
	return amp * sin(gt * 1.1)


## Scenery scrolls down while playing (we climb), faster in later worlds; a short drop on
## each world change. Off with "Reduce motion".
func _update_ascent(delta: float) -> void:
	var target := 0.0
	if state == S.PLAYING and not Save.reduce_motion:
		target = (5.0 + 1.6 * mini(world_no, 16)) * (1.0 + director.level(gt) * 0.6)
		if _morph_t >= 0.0:
			target = -target * 0.7
	bg.vspeed = lerpf(bg.vspeed, target, minf(1.0, delta * 2.5))


func _sim(dt: float) -> void:
	gt += dt
	Orbit.set_time(gt)
	player.omega = director.omega(gt)
	player.advance(dt)
	# short history of the player's state for the death report
	if _hist.is_empty() or gt - float(_hist[-1][0]) >= 0.02:
		_hist.append([gt, player.angle, player.dir, player.orbit, player.omega])
		if _hist.size() > 150:
			_hist.pop_front()
	_update_world(dt)
	var spawn := director.update(gt, player.angle, player.dir, hazards, player.orbit)
	if director.announce != "":
		_surge_banner(director.announce)
		director.announce = ""
	for h in spawn["hazards"]:
		if _tut_step == 1 and _tut_meteor == null and h is Meteor:
			_tut_meteor = h
		hazards.append(h)
		hazards_root.add_child(h)
		if h is Meteor:
			h.impacted.connect(_on_meteor_impact)
		if h.t_danger_start - gt < 2.0:
			Sfx.play("warn", 1.0, -6.0)
		_new_obstacle(h)
	for b in spawn["bubbles"]:
		bubbles.append(b)
		hazards_root.add_child(b)
	_tick_objects()
	# collisions + near misses
	var worry := false
	if shield_recharge_at > 0.0 and gt >= shield_recharge_at:
		shield_recharge_at = -1.0
		shield_hits = 1
		player.shield_boost = true
		player.shield_layers = 1
		fx.text(L.t("SHIELD_UP"), player.position + Vector2(0, -16), Color8(140, 230, 255))
		Sfx.play("unlock", 1.3, -6.0)
	var shielded := gt < shield_until
	player.shield = maxf(0.0, shield_until - gt)
	for h in hazards:
		var c: float = h.clearance(gt, player.angle, player.orbit)
		if c < 0.0 and not shielded:
			if shield_hits > 0:
				_break_shield()
				shielded = true
				continue
			if _tut_step == 1:
				continue   # the tutorial waits for the first tap: no death before it
			_killer = h.get_script().get_global_name() if h.get_script() else "Hazard"
			_killer_kind = Director.kind_of(h)
			_die()
			return
		if c < INF:
			h.min_clear = minf(h.min_clear, c)
			if c < 0.35:
				worry = true
		if not h.scored and gt > h.t_danger_end:
			h.scored = true
			_award(h)
	planet.mood = Planet.Mood.OH if worry else Planet.Mood.SMILE
	# pickups: touch them, or with MAGNET they fly to the player from any orbit
	var reach: float = 0.0 if not duel.is_empty() else Upgrades.MAGNET_RADIUS[clampi(Save.ability("magnet"), 0, Upgrades.MAGNET_RADIUS.size() - 1)]
	var me := Orbit.pos(player.orbit, player.angle)
	for b in bubbles:
		if b.t_end <= gt:
			continue
		var take := false
		if b.flying or (reach > 0.0 and b.ready_to_take() and b.world_pos().distance_to(me) < reach):
			take = b.fly_to(me, dt)
		else:
			take = b.touches(player.angle, player.orbit)
		if take:
			_collect(b)
	bg.speed_mul = (1.0 + director.level(gt) * 1.5) * (1.0 + (director._grav_mul(gt) - 1.0) * 6.0) \
		* (2.5 if turbo_left > 0.0 else 1.0)   # gravity pulse and TURBO: the sky rushes


## The field at the hit for the share card: one frame drawn without the HUD, then the flash.
func _capture_death() -> void:
	ui.hud.visible = false
	await RenderingServer.frame_post_draw
	_death_frame = _grab_frame()
	if state == S.DYING:
		ui.hud.visible = true
		ui.flash()


## The last frame drawn (the field at the hit), without the HUD's ability buttons / tips: just
## the picture. Null on the headless test renderer.
func _grab_frame() -> Image:
	var tex := get_viewport().get_texture()
	if tex == null:
		return null
	var img := tex.get_image()
	return img if img != null and not img.is_empty() else null


## An orbital surge starts: its name and a hint in the tip band, a low warning sound.
func _surge_banner(kind: String) -> void:
	var key := "SURGE_" + kind.to_upper()
	ui.show_tip(L.t(key), L.t(key + "_D"), 2.4)
	Sfx.play("warn", 0.7, -2.0)
	Save.vibrate(20)
	_shake = maxf(_shake, 2.0)
	Progress.ga.design("Surge:" + kind.capitalize() + ":" + _ga_world())


## The first time an obstacle kind shows up: its name and how to beat it, with a moment of
## slow motion to read it (not in the tutorial; once per kind, see the collection screen).
func _new_obstacle(h: Hazard) -> void:
	var kind := Director.kind_of(h)
	if kind == "" or Save.seen_obstacles.has(kind) or _tut_step == 1:
		return
	Save.seen_obstacles.append(kind)
	Save.save_data()
	var key := "OB_" + kind.to_upper()
	ui.show_tip(L.t("NEW_OB_T", L.t(key)), L.t(key + "_D"), 2.6)
	Sfx.play("unlock", 1.25, -4.0)
	if not Save.reduce_motion and duel.is_empty():   # duels / daily: the same run for everyone
		_world_intro_left = maxf(_world_intro_left, 1.0)
	Progress.ga.design("Obstacle:New:" + kind)


## Death report (Settings > tap the version 5 times): from the moment the newest hazard could
## be seen (spawn + reaction time), was there still a way out? "IMPOSSIBLE" means a bug to fix.
func _death_report() -> void:
	if hazards.is_empty() or _hist.is_empty():
		return
	var newest := -INF
	for h in hazards:
		newest = maxf(newest, h.t_spawn)
	var seen := newest + Survival.HUMAN_REACT
	var st: Array = _hist[-1]
	for e in _hist:
		if float(e[0]) >= seen:
			st = e
			break
	var keep := Orbit.time
	var t0 := float(st[0])
	if Orbit.moving():
		Orbit.set_time(t0)
	var ok := t0 >= gt or Survival.can_survive(hazards, t0, float(st[1]), int(st[2]), float(st[4]), true, int(st[3]))
	if Orbit.moving():
		Orbit.set_time(keep)
	var names: Array = hazards.map(func(h): return h.get_script().get_global_name())
	Diag.log("death w%d %dpts %s [%s]" % [world_no, score, "avoidable" if ok else "IMPOSSIBLE", ",".join(names)])


func _collect(b: Bubble) -> void:
	var p := b.world_pos()
	b.t_end = -1.0
	b.visible = false
	if b.is_coin():
		picked_coins += b.value
		Progress.event("coin", b.value)
		ui.set_run_coins(picked_coins)
		fx.burst(p, 6 if b.value == 1 else 14, [Color8(255, 222, 70), Color.WHITE], 50.0, 0.3, 1.5)
		if b.value > 1:
			fx.ring(p, Color8(255, 220, 90), 4.0, 16.0, 0.3)
			fx.text("+%d" % b.value, p + Vector2(0, -10), Color8(255, 222, 70))
		Sfx.play("coin", 1.0 + minf(0.3, 0.05 * (picked_coins % 7)), -3.0)
		return
	var pts := (2 + (Save.ability("bubbles") * Upgrades.BUBBLE_BONUS if duel.is_empty() else 0)) * _turbo_x()
	_add_score(pts)
	bubbles_popped += 1
	Progress.event("bubble")
	fx.burst(p, 14, [Color.WHITE, Color8(120, 220, 255), Color8(255, 222, 70)], 70.0, 0.4, 2.0)
	fx.ring(p, Color8(180, 240, 255), 4.0, 18.0, 0.3)
	fx.text(L.t("POP_FX", pts), p + Vector2(0, -12), Color8(255, 236, 90))
	Sfx.play("pop")


## Finger moving / lifted after a tap: a quick swipe starts aiming the TELEPORT (lifting warps),
## lifting ends the hold.
func _gesture(event: InputEvent) -> void:
	if state != S.PLAYING:
		return
	var released: bool = (event is InputEventScreenTouch and not event.pressed) \
		or (event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	var moved: bool = event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
		and event.device != InputEvent.DEVICE_ID_EMULATION)
	if not _aim.is_empty():
		if released:
			_touch = {}
			_aim_finish()
		elif moved:
			_aim_update(event.position)
		return
	if _touch.is_empty():
		return
	if released:
		_touch = {}
		player.hold = 0.0
		return
	if not moved or _touch["done"]:
		return
	var v: Vector2 = event.position - _touch["pos"]
	if v.length() < SWIPE_PX:
		return
	_touch["done"] = true
	player.hold = 0.0
	if Time.get_ticks_msec() / 1000.0 - float(_touch["t"]) > SWIPE_TIME or teleports <= 0 or player.orbit != int(_touch["orbit"]):
		return   # too slow, no charges, or the tap was a planet jump: keep it
	if player.dir != int(_touch["dir"]):
		player.flip()   # the swipe's own tap flipped: undo it, the swipe decides
	_aim = {"origin": _touch["pos"], "pos": event.position, "t": Time.get_ticks_msec() / 1000.0,
		"k": player.orbit, "a": player.angle, "cancel": true}
	_aim_update(event.position)


## The aim point = the player + AIM_GAIN x the finger's move since the swipe, snapped to the
## nearest point of any orbit.
func _aim_update(finger: Vector2) -> void:
	_aim["pos"] = finger
	var drag: Vector2 = (finger - _aim["origin"]) * AIM_GAIN
	var p := player.position + drag
	_aim["cancel"] = drag.length() < AIM_CANCEL_PX
	var best_d := INF
	for j in Orbit.count():
		var aj := Orbit.nearest_angle(j, p)
		var d := Orbit.pos(j, aj).distance_to(p)
		if d < best_d:
			best_d = d
			_aim["k"] = j
			_aim["a"] = aj
	aim_view.show_aim(player.position, Orbit.pos(int(_aim["k"]), float(_aim["a"])), _aim["cancel"])


func _aim_finish() -> void:
	if _aim.is_empty():
		return
	var dest := [int(_aim["k"]), float(_aim["a"])]
	var cancel: bool = _aim["cancel"]
	_aim_stop()
	if not cancel:
		_warp(_safe_spot(dest))


func _aim_stop() -> void:
	_aim = {}
	if aim_view != null:
		aim_view.hide_aim()


## Finger kept still after a tap: the ring fills, then the TURBO starts.
func _hold_update() -> void:
	if _touch.is_empty() or _touch["done"] or turbo_charges <= 0 or turbo_left > 0.0:
		player.hold = 0.0
		return
	var held: float = Time.get_ticks_msec() / 1000.0 - float(_touch["t"])
	player.hold = clampf((held - HOLD_SHOW) / (HOLD_TIME - HOLD_SHOW), 0.0, 1.0) if held > HOLD_SHOW else 0.0
	if held >= HOLD_TIME:
		_touch["done"] = true
		player.hold = 0.0
		use_turbo()


## The first runs with TURBO / TELEPORT: a tip about their gesture (once each).
func _ability_tip() -> void:
	if not duel.is_empty() or _tut_step == 1:
		return
	for t in [["turbo", turbo_charges, "TIP_HOLD", "TIP_HOLD_SUB"], ["swipe", teleports, "TIP_SWIPE", "TIP_SWIPE_SUB"]]:
		if int(t[1]) > 0 and not Save.ability_tips.has(t[0]):
			Save.ability_tips.append(t[0])
			Save.save_data()
			var title: String = L.t(t[2])
			var sub: String = L.t(t[3])
			get_tree().create_timer(1.2).timeout.connect(func():
				if state == S.PLAYING:
					ui.show_tip(title, sub, 3.5))
			return


## Where a swipe takes the player: onto another planet's orbit if the swipe points at it,
## otherwise TELEPORT_ARC along the current orbit; then the nearest safe spot around there.
func _teleport_target(swipe: Vector2) -> Array:
	var k := player.orbit
	var a := player.angle
	if swipe == Vector2.ZERO:
		return [k, a + PI]   # keyboard T / tests: the opposite side
	var sn := swipe.normalized()
	var p := Orbit.pos(k, a)
	var tangent := (Orbit.pos(k, a + 0.02) - Orbit.pos(k, a - 0.02)).normalized()
	var along := sn.dot(tangent)
	var best := [-1, 0.0, 0.0]   # orbit, angle, alignment
	for j in Orbit.count():
		if j == k:
			continue
		var near_a := 0.0
		var near_d := INF
		for s in 72:
			var aa := -PI + TAU * s / 72.0
			var dd := Orbit.pos(j, aa).distance_to(p)
			if dd < near_d:
				near_d = dd
				near_a = aa
		var to := Orbit.pos(j, near_a) - p
		if to.length() < 2.0:
			continue
		var al := sn.dot(to.normalized())
		if al > best[2]:
			best = [j, near_a, al]
	var dest := [k, a + (1.0 if along >= 0.0 else -1.0) * Upgrades.TELEPORT_ARC]
	if int(best[0]) >= 0 and float(best[2]) > 0.6 and float(best[2]) > absf(along):
		dest = [best[0], best[1]]
	return _safe_spot(dest)


## The nearest spot around [orbit, angle] where the player can survive.
func _safe_spot(dest: Array) -> Array:
	var rate: float = director.omega_rate(gt)
	for off in [0.0, 0.12, -0.12, 0.24, -0.24, 0.36, -0.36, 0.5, -0.5]:
		var cand: float = float(dest[1]) + off
		if Survival.can_survive(hazards, gt, cand, player.dir, player.omega, false, int(dest[0]), Survival.MARGIN, Survival.TAP_GAP, 0.0, rate):
			return [dest[0], cand]
	return dest


## TELEPORT button / keyboard T / tests: the way the swipe points (opposite side without one).
func use_teleport(swipe := Vector2.ZERO) -> void:
	if teleports <= 0 or state != S.PLAYING:
		return
	_warp(_teleport_target(swipe))


func _warp(dest: Array) -> void:
	if teleports <= 0 or state != S.PLAYING:
		return
	teleports -= 1
	var from := player.position
	player.teleport_to(int(dest[0]), float(dest[1]))
	shield_until = maxf(shield_until, gt + 0.5)
	fx.burst(from, 12, [Color8(200, 140, 255), Color.WHITE], 60.0, 0.35, 2.0)
	fx.ring(player.position, Color8(200, 140, 255), 14.0, 3.0, 0.3)
	fx.text(L.t("WARP_FX"), player.position + Vector2(0, -14), Color8(220, 170, 255))
	Sfx.play("pop", 1.4)
	ui.set_teleport(teleports)
	Progress.event("teleport")


func use_turbo() -> void:
	if turbo_charges <= 0 or state != S.PLAYING or turbo_left > 0.0:
		return
	turbo_charges -= 1
	turbo_left = Upgrades.TURBO_TIME
	player.turbo = true
	_shake = maxf(_shake, 2.0)
	fx.ring(player.position, Color8(255, 190, 70), 6.0, 44.0, 0.4)
	fx.burst(player.position, 16, [Color8(255, 190, 70), Color.WHITE], 90.0, 0.4, 2.0)
	fx.text(L.t("TURBO_FX", Upgrades.TURBO_POINTS), player.position + Vector2(0, -16), Color8(255, 200, 80), 1.2, 1.0)
	Sfx.play("pop", 1.6)
	Save.vibrate(20)
	ui.set_turbo(turbo_charges, true)
	Progress.ga.design("Ability:Turbo")


func _turbo_end() -> void:
	turbo_left = 0.0
	player.turbo = false
	ui.set_turbo(turbo_charges, false)
	if state == S.PLAYING:
		fx.ring(player.position, Color(1, 1, 1, 0.7), 30.0, 8.0, 0.3)


## Points multiplier right now (TURBO).
func _turbo_x() -> int:
	return Upgrades.TURBO_POINTS if turbo_left > 0.0 else 1


## EXPLORER: coins for the world just reached (not in duels, the daily challenge or events).
func _explorer_pay() -> void:
	if not duel.is_empty():
		return
	var c: int = Upgrades.EXPLORER_COINS[clampi(Save.ability("explorer"), 0, Upgrades.EXPLORER_COINS.size() - 1)]
	if c <= 0:
		return
	picked_coins += c
	ui.set_run_coins(picked_coins)
	fx.text(L.t("EXPLORER_FX", c), player.position + Vector2(0, -26), Color8(255, 214, 72), 1.1, 1.2)
	Sfx.play("coin", 1.1)


## SECOND LIFE ability: a fatal hit clears the field and the run goes on (once per run).
func _use_second_life() -> void:
	second_life = false
	for h in hazards:
		h.queue_free()
	hazards.clear()
	shield_until = gt + 2.0
	director.next_t = gt + 1.0
	_shake = 4.0
	ui.flash()
	fx.burst(player.position, 20, [Color8(255, 110, 150), Color.WHITE], 100.0, 0.5, 2.5)
	fx.text(L.t("SECOND_LIFE_FX"), player.position + Vector2(0, -18), Color8(255, 130, 170), 1.0, 1.2)
	Sfx.play("record")
	Save.vibrate(50)


## Coins earned this run, with the COINS+ ability.
func _run_coins() -> int:
	var base := floorf(score * MonetizationConfig.COINS_PER_SCORE) + bubbles_popped * MonetizationConfig.COINS_PER_BUBBLE \
		+ picked_coins
	var x2 := 2.0 if Save.owns("coins_x2") else 1.0   # COINS x2 FOREVER purchase
	return int(floor(base * Upgrades.coin_mult(Save.ability("coins")) * x2))


## Pays the run's XP not given yet (a continue pays only the difference). Returns XP added now.
func _award_xp() -> int:
	var total_xp := Upgrades.run_xp(score, Save.games == 1)
	var gain := total_xp - xp_awarded
	xp_awarded = total_xp
	Progress.award_xp(gain)
	return gain


func _break_shield() -> void:
	shield_hits -= 1
	player.shield_layers = shield_hits
	player.shield_boost = shield_hits > 0
	if shield_hits <= 0 and Save.ability("shield") >= 2:
		shield_recharge_at = gt + Upgrades.SHIELD_RECHARGE
	shield_until = gt + 1.0
	_shake = 3.0
	fx.burst(player.position, 16, [Color8(140, 230, 255), Color.WHITE], 90.0, 0.4, 2.0)
	fx.ring(player.position, Color8(140, 230, 255), 8.0, 26.0, 0.3)
	fx.text(L.t("SHIELD_FX"), player.position + Vector2(0, -16), Color8(140, 230, 255))
	Sfx.play("pop", 0.8)
	Save.vibrate(30)


func _award(h) -> void:
	var la: float = h.label_angle(gt)
	var p := Orbit.on_ring(la, Orbit.radius(0, la) + 14.0)
	if h.min_clear < Orbit.NEAR:
		near_count += 1
		Progress.event("near")
		# combo: near misses in a row multiply the near-miss points (x2 from 3, x3 from 6, x5 from 10)
		_near_streak += 1
		best_combo = maxi(best_combo, _near_streak)
		Progress.event("combo", _near_streak)
		var mult := combo_mult(_near_streak)
		var perfect: bool = h.min_clear < PERFECT_CLEAR
		var pts := (2 * mult + (2 if perfect else 0)) * _turbo_x()
		_add_score(pts)
		var big := minf(1.0 + 0.12 * (mult - 1), 1.5)
		var txt: String = L.t("PERFECT_FX", pts) if perfect else (L.t("CLOSE_FX") if mult == 1 else "+%d" % pts)
		var col := Color.WHITE if perfect else (Color8(120, 255, 200) if mult == 1 else Color8(255, 236, 90))
		fx.text(txt, player.position + Vector2(0, -14), col, big + (0.3 if perfect else 0.0))
		fx.ring(player.position, Color.WHITE, 6.0, 20.0 + 4.0 * mult + (10.0 if perfect else 0.0), 0.25)
		fx.burst(player.position, 8 + 4 * mult + (12 if perfect else 0), [Color.WHITE, col], 60.0 + (40.0 if perfect else 0.0), 0.3, 2.0)
		Sfx.play("close", 1.0 + 0.06 * mini(_near_streak - 1, 10))
		if perfect:
			Sfx.play("record", 1.7, -8.0)
			Save.vibrate(25)
			if not Save.reduce_motion:
				_freeze = PERFECT_FREEZE
				ui.flash(0.45)
		if mult > 1:
			_shake = maxf(_shake, 0.8 + mult * 0.4)
		ui.set_combo(_near_streak, mult)
		if COMBO_COINS.has(_near_streak):
			var c: int = COMBO_COINS[_near_streak]
			picked_coins += c
			ui.set_run_coins(picked_coins)
			fx.text(L.t("COMBO_COINS", [_near_streak, c]), player.position + Vector2(0, -26), Color8(255, 214, 72), 1.2, 1.1)
			Sfx.play("coin", 1.2)
	else:
		if _near_streak >= 3:
			fx.text(L.t("COMBO_END", _near_streak), player.position + Vector2(0, -24), Color(1, 1, 1, 0.8), 0.9)
		_near_streak = 0
		ui.set_combo(0, 1)
		_add_score(_turbo_x())
		fx.text("+%d" % _turbo_x(), p, Color8(255, 190, 70) if turbo_left > 0.0 else Color.WHITE)
		Sfx.play("score", 1.0, -4.0)


static func combo_mult(combo: int) -> int:
	for t in COMBO_TIERS:
		if combo >= int(t[0]):
			return int(t[1])
	return 1


func _add_score(n: int) -> void:
	score += n
	ui.set_score(score)
	ui.set_altitude(score)
	ui.set_world_progress(score, best_at_start)
	Progress.event("score_now", score)
	var target := Stages.number_for_score(score)
	if target > world_no and _stage_pending < 0 and _event_stage < 0:
		_stage_pending = Stages.index_for_score(score)
		director.hold = true
	if not duel.is_empty() and int(duel["target"]) > 0 and not duel_lead and score > int(duel["target"]):
		duel_lead = true
		ui.announce_duel_lead(str(duel.get("kind", "duel")))
		Sfx.play("record")
	if not record_announced and best_at_start > 0 and score > best_at_start and (duel.is_empty() or int(duel["target"]) < 0):
		record_announced = true
		ui.announce_record()
		fx.text(L.t("NEW_BEST"), player.position + Vector2(0, -24), Color8(255, 128, 178), 1.0, 1.2)
		Sfx.play("record")


## World change: wait until the field is clear, then morph orbit + sky + planet.
func _update_world(dt: float) -> void:
	if _stage_pending >= 0 and _morph_t < 0.0 and hazards.is_empty():
		_morph_t = 0.0
		for b in bubbles:
			b.queue_free()
		bubbles.clear()
		Orbit.set_shape(Stages.LIST[_stage_pending]["orbits"], false, Stages.motion(_stage_pending))
		_apply_world(_stage_pending, true)
		planet.bump()
		world_no = Stages.number_for_score(score)
		var w := Stages.world(_stage_pending)
		var orbits: Array = Stages.LIST[_stage_pending]["orbits"]
		var tip := ""
		if not Stages.motion(_stage_pending).is_empty():
			tip = L.t("MOVE_TIP")
		elif orbits.size() >= 2:
			tip = L.t("JUMP_TIP") if orbits[1].has("center") else L.t("CROSS_TIP")
		var ly := Stages.layer(score)
		var layer_name := ""
		if ly != _layer:
			_layer = ly
			layer_name = L.t(Stages.LAYERS[ly][1])
		ui.world_banner(world_no, L.t("WORLD_" + str(w["id"]).to_upper()), tip, layer_name)
		Sfx.set_group(Sfx.group_for_stage(_stage_pending))
		Sfx.play("unlock")
		if world_no > int(Save.stats.get("best_world", 1)):
			Progress.ga.design("World:FirstReach:%02d" % world_no)
			if not Save.reduce_motion and duel.is_empty():
				_world_intro_left = 1.2
		Progress.ga.progression("Complete", _ga_mode(), "World%02d" % (world_no - 1), "", score)
		Progress.event("world", world_no)
		_explorer_pay()
	if _morph_t >= 0.0:
		_morph_t += dt
		var k := clampf(_morph_t / MORPH_TIME, 0.0, 1.0)
		Orbit.set_blend(k * k * (3.0 - 2.0 * k))
		if k >= 1.0:
			_morph_t = -1.0
			stage = _stage_pending
			_stage_pending = -1
			if player.orbit >= Orbit.count():
				player.orbit = 0
			director.stage = stage
			director.world = world_no
			director.hold = false
			director.next_t = gt + 0.6
			director.next_bubble = gt + 2.0


func _tick_objects() -> void:
	for h in hazards:
		h.tick(gt)
	for b in bubbles:
		b.tick(gt)


func _on_meteor_impact(_pos: Vector2) -> void:
	planet.bump()
	if state == S.PLAYING:
		_shake = maxf(_shake, 1.2)


func _cleanup() -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h = hazards[i]
		if h.is_done(gt) and h.scored:
			hazards.remove_at(i)
			h.queue_free()
	for i in range(bubbles.size() - 1, -1, -1):
		var b = bubbles[i]
		if gt > b.t_end:
			bubbles.remove_at(i)
			b.queue_free()
