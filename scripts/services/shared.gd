class_name Shared
extends Node
## The leaderboard and the saved game shared by the browser version and the Android app. Play Games
## has no web version, so both talk to our own server (tintaislena-web repo, functions/api/orbit.js).
## No sign-up: the first time the server gives this device a player {id, key} with a nickname, kept
## in its own file. An 8-letter code (pass) makes another device use the same player.
##
## In the browser this IS Progress.games (same methods and signals as play_games.gd). In the app it
## works next to Play Games: its world table is the board "WORLD".
## Progress goes up by itself in the menus, never during a run; if another device saved in between,
## both are combined (Save.merge; coins: theirs plus what was won here since the last copy).

signal signed_in_changed(signed: bool)
signal cloud_loaded(data: Dictionary)
signal player_loaded(name: String)
signal rank_loaded(board: String, rank: int, score: int)
signal top_loaded(board: String, rows: Array)
signal top_failed(board: String)   # no connection
signal merged                      # progress of another device arrived

const URL := "https://tintaislena.pages.dev"
const FILE := "user://orbitpop_account.cfg"
const SAVE_EVERY := 20.0           # s between two copies of the progress
const RETRY := [10.0, 30.0, 120.0, 600.0]

var available := false
var signed_in := false
var player_name := ""
var player_id := ""
var ranks := {}
var saved_unix := 0        # last time the copy was known to be up to date
var off := false           # the player deleted the data: nothing is sent until they come back
var url := URL
var file := FILE
var transport := Callable()   # tests: func(body: Dictionary) -> Dictionary, instead of the network
var busy := func() -> bool: return Monetization.run_active

var _key := ""
var _rev := 0
var _base_coins := -1      # coins in the last copy both sides agreed on
var _sent_hash := 0        # progress in that copy
var _best_sent := 0
var _marks := {}           # board -> [score, period or -1]: still to send
var _dirty := false
var _read := false         # the copy was looked at in this session
var _working := false
var _wait := 2.0
var _since_save := 1e9
var _fails := 0


func start() -> void:
	if Web.on():
		url = str(Web.page().origen())
	elif not OS.has_feature("android") or OS.has_feature("unlock_all"):
		return
	begin()


func begin() -> void:
	available = true
	signed_in = true
	_load()
	Save.changed.connect(func(): _dirty = true)
	_dirty = true
	if not off:
		_mark_best()
	if player_name != "":
		player_loaded.emit.call_deferred(player_name)


func _process(delta: float) -> void:
	if not available:
		return
	_since_save += delta
	_wait -= delta
	if _wait <= 0.0 and not _working:
		_wait = 1.0
		work()


# ------------------------------------------------------------------ talking to the server

func _call(action: String, extra := {}) -> Dictionary:
	var body := {"a": action, "de": "web" if Web.on() else "app"}
	if player_id != "":
		body["id"] = player_id
		body["clave"] = _key
	body.merge(extra, true)
	if transport.is_valid():
		return transport.call(body)
	var req := HTTPRequest.new()
	add_child(req)
	if req.request(url + "/api/orbit", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		req.queue_free()
		return {}
	_limit(req)
	var res: Array = await req.request_completed
	req.queue_free()
	var d = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8()) if res[0] == HTTPRequest.RESULT_SUCCESS else null
	return Save._whole(d) if d is Dictionary else {}


## 15 seconds of play time: HTTPRequest's own limit also counts the time the game was in the background,
## and gave up on the request before sending it.
func _limit(req: HTTPRequest) -> void:
	var left := 15.0
	while left > 0.0:
		await get_tree().process_frame
		if not is_instance_valid(req) or req.is_queued_for_deletion():
			return
		left -= minf(get_process_delta_time(), 0.25)
	req.cancel_request()
	req.request_completed.emit(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())


## The player was deleted from another device.
func _gone(r: Dictionary) -> bool:
	if r.get("error", "") != "jugador":
		return false
	_forget()
	return true


func _forget() -> void:
	player_id = ""; _key = ""; player_name = ""
	_rev = 0; _base_coins = -1; _sent_hash = 0; _best_sent = 0; saved_unix = 0
	_marks = {}; ranks = {}
	off = true
	_store()
	player_loaded.emit("")


## Sends what is waiting. True if nothing went wrong.
func work() -> bool:
	if _working or off:
		return true
	_working = true
	var ok: bool = await _work()
	_working = false
	if ok:
		_fails = 0
	else:
		_wait = RETRY[mini(_fails, RETRY.size() - 1)]
		_fails += 1
	return ok


func _work() -> bool:
	if player_id == "":
		if Save.games == 0 and _marks.is_empty():
			return true   # nothing to keep yet
		if not await _enter():
			return false
	if not _marks.is_empty() and not await _send_marks():
		return false
	if busy.call() or player_id == "":
		return true
	if not _read:
		var r: Dictionary = await _call("lee")
		if _gone(r):
			return true
		if not r.get("ok", false):
			return false
		_read = true
		_rename(str(r["nombre"]))
		if int(r["rev"]) != _rev:
			_take(r)
	if _dirty and _since_save >= SAVE_EVERY:
		return await _save()
	return true


func _enter(wanted := "") -> bool:
	var r: Dictionary = await _call("entra", {"region": Progress.region(), "nombre": wanted})
	if not r.get("ok", false):
		return false
	_become(r)
	_rev = 0
	_read = true
	_since_save = 1e9
	return true


func _become(r: Dictionary) -> void:
	player_id = str(r["id"])
	_key = str(r["clave"])
	off = false
	_dirty = true
	_rename(str(r["nombre"]))
	_mark_best()
	_store()


func _rename(n: String) -> void:
	if n == player_name:
		return
	player_name = n
	_store()
	player_loaded.emit(n)


# ------------------------------------------------------------------ saved game

func _export() -> Dictionary:
	return Save._whole(JSON.parse_string(JSON.stringify(Save.export_data())))


static func _hash(d: Dictionary) -> int:
	var c := d.duplicate()
	c.erase("saved_at")
	return JSON.stringify(c, "", true).hash()


func _save() -> bool:
	for i in 3:
		var d := _export()
		if _hash(d) == _sent_hash:
			_dirty = false
			return true
		_dirty = false
		var r: Dictionary = await _call("guarda", {"rev": _rev, "datos": d})
		if r.get("ok", false):
			_agree(int(r["rev"]), d)
			return true
		if _gone(r):
			return true
		_dirty = true
		if r.get("error", "") != "otra":
			return false
		if busy.call():
			return true   # a run has started: it is combined back in the menu
		_take(r)
	return false


func _agree(rev: int, d: Dictionary) -> void:
	_rev = rev
	_sent_hash = _hash(d)
	_base_coins = int(d["coins"])
	_since_save = 0.0
	saved_unix = int(Time.get_unix_time_from_system())
	_store()


## Another device saved since our last copy: combine both.
func _take(r: Dictionary) -> void:
	_rev = int(r["rev"])
	if not r.get("datos") is Dictionary:
		_dirty = true
		return
	var d: Dictionary = r["datos"]
	var theirs := int(d.get("coins", 0))
	var untouched := _hash(_export()) == _sent_hash
	var coins := maxi(Save.coins, theirs) if _base_coins < 0 else maxi(0, theirs + Save.coins - _base_coins)
	var daily := [Save.daily_day, Save.daily_last]
	if not Web.on():
		d["purchases"] = []   # in the app only the store says what was bought
	# style, missions and the rest follow the other device unless something was done here meanwhile
	d["saved_at"] = Save.saved_at + 1 if untouched or _base_coins < 0 else 0
	if str(d.get("daily_last", "")) >= str(daily[1]):   # the gift is one a day, whatever the device
		daily = [int(d.get("daily_day", 0)), str(d.get("daily_last", ""))]
	Save.merge(d)
	Save.coins = coins
	Save.daily_day = daily[0]
	Save.daily_last = daily[1]
	Save.tutorial_done = Save.tutorial_done or Save.games > 0
	Save.save_data()
	_base_coins = theirs
	_sent_hash = 0
	_dirty = true
	_since_save = 1e9
	_store()
	merged.emit()


func save_cloud(_data: Dictionary) -> void:
	_dirty = true


## Now, without waiting for the next turn (the "my game" screen).
func save_now() -> bool:
	while _working:
		await get_tree().process_frame
	_since_save = 1e9
	_dirty = true
	return await work() and player_id != ""


# ------------------------------------------------------------------ leaderboards

static func _table(board: String) -> String:
	return {"WORLD": "GLOBAL", "DAILY": "TODAY", "EVENT": "WEEK"}.get(board, board)


func _shown(table: String) -> String:
	return table if Progress.games == self else ("WORLD" if table == "GLOBAL" else "")


func submit_score(board: String, score: int) -> void:
	if not available or off or score <= 0:
		return
	_mark(_table(board), score)
	if board == "GLOBAL":
		_mark("DAY", score)
	_wait = minf(_wait, 0.2)


## A record from before this table existed (or from before this player).
func _mark_best() -> void:
	if Save.best > _best_sent:
		_mark("GLOBAL", Save.best)
		_mark(Progress.region(), Save.best)


func _mark(table: String, score: int) -> void:
	var period := -1
	match table:
		"TODAY", "DAY": period = Save.daily_today()
		"WEEK": period = Save.event_week()
	var old: Array = _marks.get(table, [0, period])
	if old[1] == period and old[0] >= score:
		return
	_marks[table] = [score, period]
	_store()


func _send_marks() -> bool:
	var sent := _marks.duplicate(true)
	var list: Array = []
	for t in sent:
		if t == "DAY" and sent[t][1] != Save.daily_today():
			continue   # a run without connection another day: it is only in the all-time tables
		list.append([t, sent[t][0]] if sent[t][1] < 0 or t == "DAY" else [t, sent[t][0], sent[t][1]])
	var r: Dictionary = await _call("puntos", {"marcas": list})
	if _gone(r):
		return true
	if not r.get("ok", false):
		return false
	for t in sent:
		if _marks.get(t) == sent[t]:
			_marks.erase(t)
	if sent.has("GLOBAL"):
		_best_sent = maxi(_best_sent, int(sent["GLOBAL"][0]))
	_store()
	var places: Dictionary = r.get("puestos", {})
	for t in places:
		if places[t] is Array:
			_ranked(t, places[t])
	return true


func _ranked(table: String, place: Array) -> void:
	var board := _shown(table)
	if board != "":
		ranks[board] = int(place[0])
		rank_loaded.emit(board, int(place[0]), int(place[1]))


func load_rank(_board: String) -> void:
	pass   # it comes with the table


func load_top(board: String) -> bool:
	if not available or board == "FRIENDS":
		return false
	_load_top(board)
	return true


func _load_top(board: String) -> void:
	if not _marks.is_empty():
		await work()   # the run just played must be there
	var r: Dictionary = await _call("tabla", {"t": _table(board)})
	if not r.get("ok", false):
		top_failed.emit(board)
		return
	if r.get("yo") is Array:
		ranks[board] = int(r["yo"][0])
	else:
		ranks.erase(board)
	top_loaded.emit(board, r["filas"].map(func(f): return {"rank": int(f[0]), "name": str(f[1]), "score": int(f[2]), "me": bool(f[3]), "app": f[4] == "app"}))


# ------------------------------------------------------------------ player

## "" = done, else the l10n key of what went wrong.
func rename(wanted: String) -> String:
	while _working:
		await get_tree().process_frame
	_working = true
	var out := ""
	if player_id == "":
		out = "" if await _enter() else "NET_OFF"
	if out == "":
		var r: Dictionary = await _call("nombre", {"nombre": wanted})
		if r.get("ok", false):
			_rename(str(r["nombre"]))
		else:
			out = "NAME_BAD" if r.get("error", "") == "nombre" else "NET_OFF"
	_working = false
	return out


## A code to open this game on another device: {codigo, min}, or {} without connection.
## long: for the icon on an iPhone's home screen (a day instead of minutes).
func make_pass(long := false) -> Dictionary:
	if player_id == "" and not await _enter():
		return {}
	if not await save_now():
		return {}
	var r: Dictionary = await _call("pase", {"largo": long})
	return r if r.get("ok", false) else {}


## This device goes on with the game behind the code; what it had is combined with it.
func use_pass(code: String) -> String:
	while _working:
		await get_tree().process_frame
	_working = true
	var r: Dictionary = await _call("une", {"codigo": code})
	if not r.get("ok", false):
		_working = false
		return "PASS_BAD" if r.get("error", "") == "codigo" else "NET_OFF"
	_rev = -1
	_base_coins = -1
	_sent_hash = 0
	_best_sent = 0
	_read = false
	ranks = {}
	_become(r)
	_working = false
	_since_save = 1e9
	return "" if await work() else "NET_OFF"


func erase() -> bool:
	while _working:
		await get_tree().process_frame
	if player_id != "":
		var r: Dictionary = await _call("borra")
		if not r.get("ok", false) and r.get("error", "") != "jugador":
			return false
	_forget()
	return true


# ------------------------------------------------------------------ same calls as play_games.gd

func sign_in() -> void: pass
func show_board(_board: String) -> bool: return false
func unlock(_ach: String) -> void: pass
func show_achievements() -> bool: return false


# ------------------------------------------------------------------ file

func _load() -> void:
	var c := ConfigFile.new()
	if c.load(file) != OK:
		return
	player_id = str(c.get_value("player", "id", ""))
	_key = str(c.get_value("player", "key", ""))
	player_name = str(c.get_value("player", "name", ""))
	off = bool(c.get_value("player", "off", false))
	_rev = int(c.get_value("copy", "rev", 0))
	_base_coins = int(c.get_value("copy", "coins", -1))
	_sent_hash = int(c.get_value("copy", "hash", 0))
	saved_unix = int(c.get_value("copy", "when", 0))
	_best_sent = int(c.get_value("scores", "best_sent", 0))
	_marks = c.get_value("scores", "waiting", {})


func _store() -> void:
	var c := ConfigFile.new()
	c.set_value("player", "id", player_id)
	c.set_value("player", "key", _key)
	c.set_value("player", "name", player_name)
	c.set_value("player", "off", off)
	c.set_value("copy", "rev", _rev)
	c.set_value("copy", "coins", _base_coins)
	c.set_value("copy", "hash", _sent_hash)
	c.set_value("copy", "when", saved_unix)
	c.set_value("scores", "best_sent", _best_sent)
	c.set_value("scores", "waiting", _marks)
	c.save(file)
	if Web.on():   # the page needs it to install the game on an iPhone
		Web.page().cuenta(player_id, _key)
