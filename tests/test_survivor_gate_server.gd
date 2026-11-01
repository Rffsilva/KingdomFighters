extends SceneTree
## Headless test for the game server's side of an online Survivors party through the
## gateway: a request to the Warden starts a party for the Survive yard's
## players, the gateway's SurvivorKeeper keeps the game as the Kingdom's Survivors slot
## and pays the kills' XP and the chest of a player who walks out. No sockets:
## the clients are ids the gateway is told about. Run with:
##   godot --headless --path . --script res://tests/test_survivor_gate_server.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const DIR := "user://test_survivor_gate_server"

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
	var yard := LAYOUT.yard_rect(LAYOUT.arena_door_x)
	var gateway := Gateway.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall, yard)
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
	_check(room.link.arena_yard == yard, "the room's host knows the Survive yard")

	room.transport.deliver("1", "ctl", "S|%d|0|1|0|0" % SurvivorGame.SURVIVOR_KIND)
	_check(room.referees.size() == 1 and room.referees[0] is SurvivorKeeper, "a Survivors keeper follows the party, not a dungeon referee")
	var keeper: SurvivorKeeper = room.referees[0]
	_check(keeper.ids.size() == 2, "for the two in the yard")
	_check(room.referee_of.has(room.link.player_of("1")) or room.referee_of.size() == 2, "each player has the keeper")

	# The game is kept as the Kingdom's Survivors slot, not as a dungeon.
	room.transport.deliver("1", "ctl", "R|CKPT|400|0,0,0,0|%s" % "1:AAAA")
	var slot := room.saves.slot(DungeonSaves.KIND_SURVIVOR)
	_check(not slot.is_empty() and slot.setup.theme == SurvivorGame.SURVIVOR_KIND and slot.frame == 400, "the Survivors slot holds the game: %s" % [slot])
	_check(room.saves.slot(DungeonSaves.KIND_DUNGEON).is_empty(), "the dungeon slot is untouched")

	# Kills are paid, a walk out opens the chest and answers the player.
	var before := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	room.transport.deliver("1", "ctl", "R|SURVIVE|500|0|0|0|0")
	var mid := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(mid.xp > before.xp or mid.level > before.level, "the kills' XP is paid")
	room.transport.deliver("1", "ctl", "R|SURVIVE|500|300|5|3|40")
	var after := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(after.xp > mid.xp or after.level > mid.level, "the chest's XP is paid on a walk out")
	var chest: Dictionary = _ask({"op": "vault_get", "token": ann.token}).chest
	_check(not chest.is_empty(), "and its loot lands in the account's chest")
	# A second chest from the same walk out is not paid again.
	room.transport.deliver("1", "ctl", "R|SURVIVE|500|300|5|3|40")
	var again := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(again.xp == after.xp and again.level == after.level, "the chest opens once")

	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "R|CKPT|-")
	_check(room.saves.slot(DungeonSaves.KIND_SURVIVOR).is_empty(), "a finished run leaves no slot")
	room.transport.deliver("2", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty(), "when everyone has left the keeper is dropped")
	gateway.close()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_survivor_gate_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
