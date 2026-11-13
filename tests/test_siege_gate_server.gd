extends SceneTree
## Headless test for the game server's side of an online siege (docs/design/battles.md, Online lanes) through the
## gateway: a request at the Marshal's map table starts a siege for the players standing there (the Kingdom's soldiers and
## castle sent with the start, a locked threat refused), the SiegeKeeper settles the Kingdom exactly once on the settling
## seat's word (the starter's, else the next seat if the starter left) and pays each player their own XP and chest once.
## No sockets:
## the clients are ids the gateway is told about. Run with:
##   godot --headless --path . --script res://tests/test_siege_gate_server.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const DIR := "user://test_siege_gate_server"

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
	var now := [1000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var yard := LAYOUT.marshal_yard()
	var gateway := Gateway.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall, LAYOUT.yard_rect(LAYOUT.arena_door_x), LAYOUT.open_world_spot)
	gateway.siege_yard = yard
	var room := gateway._open_room("KING1")
	_check(room.link.siege_yard == yard and room.link.siege_kit.is_valid(), "the room's host knows the Marshal's table and the Kingdom's kit")
	_state.realm("KING1").army = {"grunt": 5, "champion": 1}
	_state.realm("KING1").treasury = 100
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

	room.transport.deliver("1", "ctl", "S|%d|0|2|0|0" % BattleGame.SIEGE_KIND)
	_check(room.referees.is_empty(), "a threat above the open one is refused")
	room.transport.deliver("1", "ctl", "S|%d|0|1|0|0" % BattleGame.SIEGE_KIND)
	_check(room.referees.size() == 1 and room.referees[0] is SiegeKeeper, "a siege keeper follows the party")
	var keeper: SiegeKeeper = room.referees[0]
	var first: int = room.link.player_of("1")
	_check(keeper.ids.size() == 2 and keeper.ids[0] == first, "for the two at the table, the one who asked first")
	var setup: Dictionary = {}
	for run in room.link._runs:
		setup = room.link._runs[run].setup
	_check(int(setup.get("kit", {}).get("army", {}).get("grunt", 0)) == 5, "the Kingdom's army is in the start")
	_check(room.link.runs.values().all(func(r): return r.free == 0), "the siege shows no free seat")

	# Only the settling seat settles: Bob's word is ignored, Ann's counts, and only once.
	now[0] += 120
	room.transport.deliver("2", "ctl", "R|SIEGE|1|grunt:3")
	_check(not keeper.settled, "a seat that is not the settling one cannot settle")
	room.transport.deliver("1", "ctl", "R|SIEGE|1|grunt:2")
	_check(keeper.settled, "the starter's word settles")
	var realm := _state.realm("KING1")
	_check(realm.army_count(&"grunt") == 3, "two soldiers fell: %d left" % realm.army_count(&"grunt"))
	_check(realm.treasury > 100 and realm.siege_open == 2, "the spoils went to the treasury and the next threat opened")
	var treasury := realm.treasury
	room.transport.deliver("1", "ctl", "R|SIEGE|1|grunt:2")
	_check(realm.treasury == treasury and realm.army_count(&"grunt") == 3, "the Kingdom is settled once")

	var before := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	room.transport.deliver("1", "ctl", "R|SIEGEPAY|600|1|8")
	var after := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(after.xp > before.xp or after.level > before.level, "the player's XP is paid")
	_check(not _ask({"op": "vault_get", "token": ann.token}).chest.is_empty(), "and their own chest lands in the account")
	var once := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	room.transport.deliver("1", "ctl", "R|SIEGEPAY|600|1|8")
	var twice := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(twice.xp == once.xp and twice.level == once.level, "a player is paid once")
	var bob_before := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": bob.token}).roster.slots[0])
	room.transport.deliver("2", "ctl", "R|SIEGEPAY|400|0|8")
	var bob_after := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": bob.token}).roster.slots[0])
	_check(bob_after.xp > bob_before.xp or bob_after.level > bob_before.level, "the other player is paid their own")

	# One army, one siege: another cannot begin while this one lives.
	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty(), "when everyone has left the keeper is dropped")

	# The starter leaves before the end: the next seat settles.
	room.link.remotes[room.link.player_of("1")].pos = yard.get_center() * CombatSim.UNITS_PER_PX
	room.link.remotes[room.link.player_of("2")].pos = yard.get_center() * CombatSim.UNITS_PER_PX
	room.transport.deliver("1", "ctl", "S|%d|0|2|0|0" % BattleGame.SIEGE_KIND)
	_check(room.referees.size() == 1, "the next threat is open now")
	if room.referees.size() == 1:
		var k2: SiegeKeeper = room.referees[0]
		room.transport.deliver("1", "ctl", "O")
		_check(k2.settler_id() == room.link.player_of("2"), "the starter left: the next seat settles")
		now[0] += 120
		room.transport.deliver("2", "ctl", "R|SIEGE|0|")
		_check(k2.settled, "and its word counts (a loss costs repairs)")
	gateway.close()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_siege_gate_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
