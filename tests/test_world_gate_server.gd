extends SceneTree
## Headless test for the game server's side of an online Open World party through the
## gateway: a request at the Open World gate starts an outing for
## the players standing there, the gateway's WorldKeeper pays the XP, the coins and a chest for each one opened
## when a player walks out. No sockets:
## the clients are ids the gateway is told about. Run with:
##   godot --headless --path . --script res://tests/test_world_gate_server.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const DIR := "user://test_world_gate_server"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _account(email: String, name: String, invite: String, hero: String) -> Dictionary:
	var a := _ask({"op": "register", "email": email, "name": name, "password": "longpassword", "invite": invite})
	var sheet := CharacterSheet.new()
	sheet.name = hero
	_ask({"op": "vault_put", "token": a.token, "rev": 0, "roster": {"slots": [sheet.to_dict(), null, null]}, "chest": {}})
	return a


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var yard := LAYOUT.open_world_spot
	var gateway := Gateway.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall, LAYOUT.yard_rect(LAYOUT.arena_door_x), yard)
	var room := gateway._open_room("KING1")
	var accounts := {1: ann, 2: bob}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		var sheet := CharacterSheet.new()
		sheet.name = "Hero%d" % id
		room.transport.deliver(str(id), "ctl", "H|" + sheet.to_code())
		room.transport.deliver(str(id), "ctl", "R|SLOT|0")
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = yard.get_center() * CombatSim.UNITS_PER_PX
	_check(room.link.world_yard == yard, "the room's host knows the Open World gate")

	room.transport.deliver("1", "ctl", "S|%d|0|3|0|0" % WorldGame.WORLD_KIND)
	_check(room.referees.size() == 1 and room.referees[0] is WorldKeeper, "a world keeper follows the party")
	_check((room.referees[0] as WorldKeeper).ids.size() == 2, "for the two at the gate")

	var before := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	room.transport.deliver("1", "ctl", "R|WORLD|600|40|2|0")
	var after := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(after.xp > before.xp or after.level > before.level, "the outing's XP is paid when a player walks out")
	var chest: Dictionary = _ask({"op": "vault_get", "token": ann.token}).chest
	_check(not chest.is_empty(), "and the chests and coins land in the account's chest")
	var once := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	room.transport.deliver("1", "ctl", "R|WORLD|600|40|2|0")
	var twice := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(twice.xp == once.xp and twice.level == once.level, "an outing is paid once")
	_check(room.saves.slot(DungeonSaves.KIND_SURVIVOR).is_empty() and room.saves.slot(DungeonSaves.KIND_DUNGEON).is_empty(),
		"nothing is kept for later")

	# A field boss's chest rolls that boss's unique: the Armory's count for it appears.
	room.transport.deliver("2", "ctl", "R|WORLD|0|0|2|0|dragonkin_skaldrake,+")  # the second is a hard camp's (one depth deeper)
	var bob_chest: Dictionary = _ask({"op": "vault_get", "token": bob.token}).chest
	_check(bob_chest.get("unique_misses", {}).has("dragonkin_skaldrake") or JSON.stringify(bob_chest).contains("stormcallers_wraps"),
		"a field boss's chest rolls its unique Online")

	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty(), "when everyone has left the keeper is dropped")
	gateway.close()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_world_gate_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
