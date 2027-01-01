extends SceneTree
## Table and saved game shared by the app and the web, against a real copy of the server:
##   node server (functions/api/orbit.js) on a port, then
##   godot --headless --path . --script tests/shared_server_test.gd -- --url=http://127.0.0.1:8150

var fails := 0
var checks := 0
var save
var base := ""


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("  FAIL: ", msg)


## Another device: its own progress and its own account file.
func device(n: int) -> Object:
	var sh = load("res://scripts/services/shared.gd").new()
	sh.url = base
	sh.file = "user://test_account_%d.cfg" % n
	DirAccess.remove_absolute(ProjectSettings.globalize_path(sh.file))
	sh.busy = func(): return false
	sh.set_process(false)
	get_root().add_child(sh)
	return sh


var _states := {}
var _now := 0


func use(n: int) -> void:
	if _now != 0:
		_states[_now] = {"d": save.export_data().duplicate(true), "saved": save.saved_at}
	save.reset_all()
	_now = n
	if _states.has(n):
		var d: Dictionary = _states[n]["d"]
		for k in d:
			if k not in ["skin", "unlock_rules"]:
				save.set(k, d[k])


func _initialize() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--url="):
			base = a.substr(6)
	save = get_root().get_node("Save")
	save.path = "user://test_shared_save.cfg"
	var got := {}
	# device 1: has played before the table existed
	use(1)
	save.games = 9; save.best = 130; save.coins = 500; save.owned_items = ["skins:robo"]; save.purchases = ["no_ads"]
	var a = device(1)
	a.top_loaded.connect(func(b, rows): got[b] = rows)
	a.begin()
	ok(await a.work(), "first contact")
	ok(a.player_name.begins_with("POPPY") and a.player_id != "", "nickname given")
	ok(await a.save_now(), "progress saved")
	a._load_top("GLOBAL")
	while not got.has("GLOBAL"): await process_frame
	ok(got["GLOBAL"].size() == 1 and got["GLOBAL"][0]["score"] == 130 and got["GLOBAL"][0]["me"], "old record on the board")
	ok(await a.rename("JAVI") == "" and a.player_name == "JAVI", "rename")
	ok(await a.rename("PUTA") == "NAME_BAD", "bad name")
	var p: Dictionary = await a.make_pass()
	ok(str(p.get("codigo", "")).length() == 8, "code")
	# device 2: new, a few coins, a better score
	use(2)
	save.games = 2; save.best = 150; save.coins = 60; save.purchases = []
	var b = device(2)
	b.begin()
	await b.work()
	ok(await b.use_pass("XXXXXXXX") == "PASS_BAD", "wrong code")
	ok(await b.use_pass(p["codigo"]) == "", "code accepted")
	ok(b.player_id == a.player_id and b.player_name == "JAVI", "same player")
	ok(save.best == 150 and save.coins == 500 and save.games == 9 and save.owned_items.has("skins:robo"), "progress combined: best %d coins %d" % [save.best, save.coins])
	ok(not save.purchases.has("no_ads"), "the app never takes purchases from the server")
	ok(save.tutorial_done, "no tutorial again")
	await b.save_now()
	save.coins += 40; save.best = 170
	b.submit_score("GLOBAL", 170)
	ok(await b.save_now(), "device 2 saves")
	# device 1 comes back: spent 100 meanwhile
	use(1)
	ok(save.coins == 500 and save.best == 130, "device 1 as it was")
	save.coins -= 100
	ok(await a.save_now(), "device 1 saves over a newer copy")
	ok(save.coins == 440 and save.best == 170, "three-way coins: %d best %d" % [save.coins, save.best])
	ok(save.purchases.has("no_ads"), "its purchase stays")
	use(2)
	b._read = false
	await b.work()
	ok(save.coins == 440, "device 2 follows: %d" % save.coins)
	got.clear()
	a._load_top("GLOBAL")
	while not got.has("GLOBAL"): await process_frame
	ok(got["GLOBAL"].size() == 1 and got["GLOBAL"][0]["score"] == 170 and got["GLOBAL"][0]["name"] == "JAVI", "one player on the board")
	# nothing new: nothing is sent
	var rev = b._rev
	await b.save_now()
	ok(b._rev == rev, "no copy without changes")
	# a run in progress is never touched
	b.busy = func(): return true
	b._read = false
	save.coins += 5
	await b.work()
	ok(b._rev == rev and not b._read, "quiet during a run")
	b.busy = func(): return false
	# no connection: the score waits
	b.url = "http://127.0.0.1:1"
	b.submit_score("GLOBAL", 200); b.submit_score("DAILY", 12)
	ok(not await b.work() and b._marks.size() == 3, "offline: waiting")
	var c = load("res://scripts/services/shared.gd").new()
	c.file = b.file
	c._load()
	ok(c._marks.size() == 3 and c.player_id == b.player_id, "waiting scores survive closing")
	c.free()
	b.url = base
	ok(await b.work() and b._marks.is_empty() and b.ranks.get("WORLD", -1) == 1, "sent when back")
	# delete
	ok(await b.erase() and b.off and b.player_id == "", "deleted")
	use(1)
	save.coins += 1
	await a.save_now()
	ok(a.off and save.best == 170, "the other device notices and keeps its game")
	ok(await a.rename("NUEVO") == "" and not a.off and a.player_name == "NUEVO", "back in with a name")
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
