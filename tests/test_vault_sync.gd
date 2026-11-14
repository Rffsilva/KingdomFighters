extends SceneTree
## Headless test for the client's side of the account vault (VaultSync,
## SavePaths): signing in switches the game's saves to the account's mirror,
## which is filled from the server; a changed file is sent; a second device
## gets the characters from the server; a device that is behind takes the
## newer copy; without the server the game carries on from the mirror. Run with:
##   godot --headless --path . --script res://tests/test_vault_sync.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_vault_sync"

var _gateway: Gateway
var _state: ServerState
var _failures: Array[String] = []


func _initialize() -> void:
	# A dead server is reported at once here (the game waits for a hosted server that is starting).
	AccountClient.wake_msec = 0
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _holds_una(held: Dictionary) -> bool:
	if int(held.get("rev", 0)) < 1 or not (held.get("roster") is Dictionary) or not (held.get("chest") is Dictionary):
		return false
	var slots: Array = held.roster.get("slots", [])
	return not slots.is_empty() and slots[0] is Dictionary and slots[0].get("name", "") == "Una" and int(held.chest.get("gold", 0)) == 123


func _run() -> void:
	_clean(DIR)
	# A chest left on the device by an earlier test would be sent first and make
	# the "a changed file is sent" wait pass before the character is sent.
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://account.json"))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var stat_rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_gateway = Gateway.new(stat_rules, Vector2i(5000, 6000), _state)
	_gateway.listen(0, "127.0.0.1")
	var url := "ws://127.0.0.1:%d" % _gateway.ws.port()
	process_frame.connect(func():
		_gateway.poll()
		_gateway.tick())
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var id: int = ann.account.id
	_clean("user://vault_%d" % id)

	var sync := VaultSync.new()
	root.add_child(sync)
	_check(SavePaths.characters() == SavePaths.DEVICE_CHARACTERS, "before a sign-in the saves are the device's")
	sync.begin(url, ann.token, id)
	_check(SavePaths.characters() == "user://vault_%d/characters.json" % id, "signing in switches to the account's saves")
	_check(await _until(func(): return sync.status.begins_with("Your characters are kept")), "the vault is read")

	# A character made on this device is sent.
	var una := CharacterSheet.new()
	una.name = "Una"
	una.quest_flags["skillq:hits_melee"] = 7
	var roster := CharacterRoster.new()
	_check(roster.path == SavePaths.characters(), "a roster opens the account's saves")
	roster.slots[0] = una
	roster.save()
	var chest := AccountChest.new()
	chest.gold = 123
	AccountStore.save(chest)
	# The roster and the chest go as two sends, in either order on a slow machine:
	# wait for both.
	_check(await _until(func(): return _holds_una(_ask({"op": "vault_get", "token": ann.token}))), "a changed file is sent")
	var held := _ask({"op": "vault_get", "token": ann.token})
	_check(_holds_una(held), "the server holds the character and the chest")
	_check(int(held.roster.slots[0].get("quest_flags", {}).get("skillq:hits_melee", 0)) == 7, "and its Skill quest counters")

	# Another device: nothing local, the server's copy comes.
	sync.end()
	_check(SavePaths.characters() == SavePaths.DEVICE_CHARACTERS, "signing out goes back to the device's saves")
	_clean("user://vault_%d" % id)
	sync.begin(url, ann.token, id)
	_check(await _until(func(): return FileAccess.file_exists(SavePaths.characters())), "a new device gets the characters")
	var other := CharacterRoster.new()
	other.load_saved()
	_check(other.slots[0] != null and other.slots[0].name == "Una", "the character is there")
	_check(AccountStore.load_saved().gold == 123, "and the chest")

	# The Combat options (combat.cfg) travel with the account.
	AutoSettings.set_flags(AutoFlags.SURVIVOR)
	_check(await _until(func(): return int(_ask({"op": "vault_get", "token": ann.token}).get("settings", {}).get("auto_flags", -1)) == AutoFlags.SURVIVOR), "the Combat options are sent")
	sync.end()
	_clean("user://vault_%d" % id)
	AutoSettings.forced = -1
	sync.begin(url, ann.token, id)
	_check(await _until(func(): return FileAccess.file_exists(SavePaths.characters())), "a new device pulls again")
	_check(AutoSettings.flags() == AutoFlags.SURVIVOR, "and takes the account's Combat options")
	# What the player was taught (lessons, tour, tips) travels the same way.
	for f in ["user://t_sync_tutorial.cfg", "user://t_sync_tips.cfg"]:
		_clean_file(f)
	ProgressSync.tutorial_path = "user://t_sync_tutorial.cfg"
	KingdomTour.save_path = "user://t_sync_tutorial.cfg"
	Tips.save_path = "user://t_sync_tips.cfg"
	Tips.load_again()
	var lessons := ConfigFile.new()
	lessons.set_value("tutorial", "completed", ["move", "03_combo"])
	lessons.save(ProgressSync.tutorial_path)
	KingdomTour.mark_done(&"armory")
	_check(await _until(func(): return _ask({"op": "vault_get", "token": ann.token}).get("settings", {}).get("progress", {}).get("tour_done", []) == ["armory"]), "the lessons and the tour are sent")
	sync.end()
	_clean("user://vault_%d" % id)
	_clean_file("user://t_sync_tutorial.cfg")
	sync.begin(url, ann.token, id)
	_check(await _until(func(): return FileAccess.file_exists(SavePaths.characters())), "a new device pulls once more")
	var got := ConfigFile.new()
	got.load(ProgressSync.tutorial_path)
	var names: Array = got.get_value("tutorial", "completed", [])
	_check(names.has("move") and names.has("combo") and KingdomTour.read_done().has(&"armory"), "and knows the lessons and the tour stop: %s" % [names])
	# A solo run in progress is kept on the account too (RunSync).
	DungeonSave.path_override = "user://t_sync_dungeon_run.dat"
	SurvivorSave.path_override = "user://t_sync_survivor_run.dat"
	_clean_file(DungeonSave.path_override)
	_clean_file(SurvivorSave.path_override)
	DungeonSave.store("RUN-A")
	_check(await _until(func(): return _ask({"op": "run_get", "token": ann.token}).get("runs", {}).get("dungeon", "") == "RUN-A"), "a run in progress is sent")
	# The run ends on this device (won, left, or the character fell): the account forgets it at once.
	DungeonSave.clear()
	_check(await _until(func(): return _ask({"op": "run_get", "token": ann.token}).get("runs", {}).get("dungeon", "x") == ""), "a run that ended is taken off the account")
	# Another device left a run: a device that has none of its own takes it.
	sync.end()
	_clean("user://vault_%d" % id)
	_check(_ask({"op": "run_put", "token": ann.token, "kind": "survivor", "text": "RUN-B"}).ok, "(another device saves a Survivors run)")
	sync.begin(url, ann.token, id)
	_check(await _until(func(): return FileAccess.file_exists(SurvivorSave.file_path())), "a device with no run of its own gets the account's")
	_check(FileAccess.get_file_as_string(SurvivorSave.file_path()) == "RUN-B", "as it was saved")
	# It ends here: gone from the account, and a later look at the server does not bring it back.
	SurvivorSave.clear()
	_check(await _until(func(): return _ask({"op": "run_get", "token": ann.token}).get("runs", {}).get("survivor", "x") == ""), "a run ended here is gone from the account")
	sync._runs._since_poll = RunSync.POLL_SECONDS
	for k in 40:
		await process_frame
	_check(not FileAccess.file_exists(SurvivorSave.file_path()), "and is never brought back")
	# A run this device plays on wins over the account's older copy.
	sync.end()
	_clean("user://vault_%d" % id)
	DungeonSave.store("RUN-MINE")
	_check(_ask({"op": "run_put", "token": ann.token, "kind": "dungeon", "text": "RUN-OLD"}).ok, "(the account holds an older run)")
	sync.begin(url, ann.token, id)
	_check(await _until(func(): return _ask({"op": "run_get", "token": ann.token}).get("runs", {}).get("dungeon", "") == "RUN-MINE"), "the device's own run replaces the account's")
	_check(FileAccess.get_file_as_string(DungeonSave.file_path()) == "RUN-MINE", "and stays on the device")
	DungeonSave.clear()
	await _until(func(): return _ask({"op": "run_get", "token": ann.token}).get("runs", {}).get("dungeon", "x") == "")
	DungeonSave.path_override = ""
	SurvivorSave.path_override = ""

	# A hostile value is cleaned on the way in.
	var held_now := _ask({"op": "vault_get", "token": ann.token})
	var dirty := _ask({"op": "vault_put", "token": ann.token, "rev": held_now.rev, "roster": held_now.roster,
			"chest": held_now.chest, "settings": {"auto_flags": 9999, "evil": "x", "asked": 5}})
	var cleaned: Dictionary = _ask({"op": "vault_get", "token": ann.token}).settings
	_check(dirty.ok and cleaned.auto_flags == AutoFlags.ALL and not cleaned.has("evil") and not cleaned.has("asked")
			and cleaned.get("progress", {}).get("tour_done", []) == ["armory"], "settings are cleaned on the server, the progress it holds stays: %s" % cleaned)

	# Behind: another device saved first.
	var rev_now := int(_ask({"op": "vault_get", "token": ann.token}).rev)
	var newer := _ask({"op": "vault_get", "token": ann.token})
	newer.roster.slots[1] = CharacterSheet.new().to_dict()
	newer.roster.slots[1].name = "Newer"
	_check(_ask({"op": "vault_put", "token": ann.token, "rev": rev_now, "roster": newer.roster, "chest": newer.chest}).ok, "the server moves on without this device")
	var mine := CharacterRoster.new()
	mine.load_saved()
	mine.slots[2] = CharacterSheet.new()
	mine.slots[2].name = "Mine"
	mine.save()
	_check(await _until(func(): return sync.status.begins_with("Another device saved first")), "a device that is behind is told")
	var after := CharacterRoster.new()
	after.load_saved()
	_check(after.slots[1] != null and after.slots[1].name == "Newer" and after.slots[2] == null, "and takes the newer copy")
	sync.end()

	# A device's own characters come along into an empty account, once.
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
			"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var bob_id: int = bob.account.id
	_clean("user://vault_%d" % bob_id)
	# The device's own files belong to whoever runs this: put them back after.
	var kept := {}
	for path in [SavePaths.DEVICE_CHARACTERS, SavePaths.DEVICE_ACCOUNT]:
		kept[path] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else null
	var device := CharacterRoster.new(SavePaths.DEVICE_CHARACTERS)
	device.slots[1] = CharacterSheet.new()
	device.slots[1].name = "Device"
	device.save()
	var device_chest := AccountChest.new()
	device_chest.gold = 77
	AccountStore.save(device_chest, SavePaths.DEVICE_ACCOUNT)
	var bob_sync := VaultSync.new()
	root.add_child(bob_sync)
	bob_sync.begin(url, bob.token, bob_id)
	_check(await _until(func(): return int(_ask({"op": "vault_get", "token": bob.token}).rev) >= 1), "an empty account takes the device's characters")
	var bob_held := _ask({"op": "vault_get", "token": bob.token})
	_check(bob_held.roster.slots[1].name == "Device" and bob_held.chest.gold == 77, "with the chest")
	bob_sync.end()
	# A second device, with a different character in the same slot, is asked.
	_clean("user://vault_%d" % bob_id)
	device.slots[1].name = "Other device"
	device.save()
	bob_sync.begin(url, bob.token, bob_id)
	_check(await _until(func(): return not bob_sync.pending.is_empty()), "a different character in a slot is a conflict")
	_check(bob_sync.pending.conflicts == ["slot 1"], "only that slot: %s" % [bob_sync.pending.conflicts])
	var seen := CharacterRoster.new()
	seen.load_saved()
	_check(seen.slots[1] != null and seen.slots[1].name == "Device", "until the player picks the game has the account's")
	var held_rev := int(_ask({"op": "vault_get", "token": bob.token}).rev)
	bob_sync.resolve({1: "account"})
	_check(await _until(func(): return bob_sync.status.begins_with("Your characters are kept")), "picking the account's copy")
	_check(int(_ask({"op": "vault_get", "token": bob.token}).rev) == held_rev, "changes nothing on the server")
	bob_sync.end()
	# The same device files are not asked about again.
	_clean("user://vault_%d" % bob_id)
	bob_sync.begin(url, bob.token, bob_id)
	_check(await _until(func(): return FileAccess.file_exists(SavePaths.characters())), "the account's characters come again")
	await create_timer(2.5).timeout
	_check(bob_sync.pending.is_empty(), "the same device files are not asked about twice")
	bob_sync.end()
	# New changes on the device, and this time the device's copy is kept.
	_clean("user://vault_%d" % bob_id)
	device.slots[1].name = "Third"
	device.save()
	bob_sync.begin(url, bob.token, bob_id)
	_check(await _until(func(): return not bob_sync.pending.is_empty()), "a changed device is asked again")
	bob_sync.resolve({1: "device"})
	_check(await _until(func(): return _ask({"op": "vault_get", "token": bob.token}).roster.slots[1].name == "Third"), "the device's pick goes to the server")
	bob_sync.end()
	for path in kept:
		if kept[path] == null:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(kept[path])
	_clean("user://vault_%d" % bob_id)

	# No server: the mirror carries on.
	var offline := VaultSync.new()
	root.add_child(offline)
	offline.begin("ws://127.0.0.1:1", ann.token, id)
	_check(await _until(func(): return offline.status.begins_with("The server can't be reached")), "an unreachable server is reported")
	var local := CharacterRoster.new()
	local.load_saved()
	_check(local.slots[0] != null and local.slots[0].name == "Una", "the game carries on from the mirror")
	offline.end()
	SavePaths.use_device()
	_clean("user://vault_%d" % id)
	if _failures.is_empty():
		print("test_vault_sync: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _clean(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)


func _until(cond: Callable) -> bool:
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 15000:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _clean_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
