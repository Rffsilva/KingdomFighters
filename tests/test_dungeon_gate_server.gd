extends SceneTree
## Headless test for the gateway's side of dungeon runs: the Gatekeeper's
## request takes the players standing in the gate hall (and only them) out of
## the Kingdom's room into a run, their characters read from their accounts,
## and leaving puts them back where a client asks for a room. No sockets: the
## clients are ids the gateway is told about. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_gate_server.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const DIR := "user://test_dungeon_gate_server"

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


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var cat := _account("c@x.com", "Cat", _ask({"op": "make_access", "token": ann.token}).token, "Cora")
	var gateway := Gateway.new(CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), Vector2i(5000, 6000), _state)
	var room := gateway._open_room("KING1")
	var accounts := {1: ann, 2: bob, 3: cat}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		var sheet := CharacterSheet.new()
		sheet.name = "Hero%d" % id
		room.transport.deliver(str(id), "ctl", "H|" + sheet.to_code())
		gateway._on_message(id, "R|SLOT|0")
	_check(room.link.count() == 3, "three players in the Kingdom's room")
	# Ann and Bob stand in the gate hall, Cat does not.
	var hall := LAYOUT.hall.get_center()
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = hall * CombatSim.UNITS_PER_PX
	room.link.remotes[room.link.player_of("3")].pos = Vector2i.ZERO

	# A request from someone outside the hall is refused.
	gateway._on_message(3, "R|GO|" + JSON.stringify({"theme": 0, "level": 1, "monster_level": 0}))
	_check(gateway._runs.is_empty() and gateway._clients[3] == room, "outside the hall nothing starts")
	# The Gatekeeper's request from the hall.
	gateway._on_message(1, "R|GO|" + JSON.stringify({"theme": 0, "level": 1, "monster_level": 0}))
	_check(gateway._runs.size() == 1, "a run starts")
	var run: DungeonRoom = gateway._runs[0]
	_check(run.members.size() == 2 and run.members[0].client == 1 and run.members[1].client == 2, "with the two in the hall, the asker first")
	_check(gateway._clients[1] == null and gateway._clients[2] == null and gateway._clients[3] == room, "they left the courtyard, Cat stayed")
	_check(room.link.count() == 1, "the courtyard lost them")
	_check(gateway._dungeons.get(1) == run and gateway._dungeons.get(2) == run, "their texts now go to the run")
	# A text from the run's player reaches it.
	gateway._on_message(1, "R|I|0|%d" % NetInput.pack(_pressed()))
	_check(run.members[0].queue.size() == 1, "inputs reach the run")
	run.tick()
	_check(run.session.ticks == 1, "the gateway ticks the run")
	gateway.tick()
	_check(run.session.ticks == 2, "the gateway ticks every run")
	# Leaving puts a player back where a client asks for a room.
	gateway._on_message(1, "R|LEAVE")
	_check(not gateway._dungeons.has(1) and gateway._clients.has(1) and gateway._clients[1] == null, "a player who leaves is free again")
	# A dropped connection leaves the run; the last one out closes it.
	gateway._on_closed(2)
	_check(run.closed and gateway._runs.is_empty(), "when everyone has gone the run closes")
	# The vault changed nothing without a clear.
	var una := _ask({"op": "vault_get", "token": ann.token})
	_check(int(una.rev) == 1, "no grants for a run nobody earned anything in")
	gateway.close()
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_dungeon_gate_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _pressed() -> SimInput:
	var input := SimInput.new()
	input.move_dir = 2
	return input
