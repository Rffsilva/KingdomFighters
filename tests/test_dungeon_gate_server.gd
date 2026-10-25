extends SceneTree
## Headless test for the game server's side of a co-op descent through the
## gateway: a player says which character of their account they play, the
## Gatekeeper's request starts a descent for the hall's party, the gateway's
## referee follows the packets the room passes on and pays the kills' XP when
## a player leaves, and a player who asks for the chest is answered. No
## sockets: the clients are ids the gateway is told about. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_gate_server.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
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


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _initialize() -> void:
	# This test covers the referee that plays a copy (the server trusts the players by default).
	DungeonReferee.trusting = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var gateway := Gateway.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall)
	var room := gateway._open_room("KING1")
	var told: Array = []
	var accounts := {1: ann, 2: bob}
	var hello := {}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		var sheet := CharacterSheet.new()
		sheet.name = "Hero%d" % id
		room.transport.deliver(str(id), "ctl", "H|" + sheet.to_code())
		room.transport.deliver(str(id), "ctl", "R|SLOT|0")
	_check(room.link.count() == 2 and room.slots.size() == 2, "two players in the Kingdom's room, each with the slot they play")
	var hall := LAYOUT.hall.get_center()
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = hall * CombatSim.UNITS_PER_PX

	# The Gatekeeper's request starts the descent and the referee follows it.
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	_check(room.referees.size() == 1 and room.referees[0].valid, "a referee follows the descent")
	var referee: DungeonReferee = room.referees[0]
	var pids := [room.link.player_of("1"), room.link.player_of("2")]
	_check(referee.ids == pids, "for the party in the hall")

	# Both players' games, built from the accounts' characters, play through the room.
	var sessions: Array[PartySession] = []
	for s in 2:
		var members: Array[Dictionary] = []
		var presets: Array[FighterStats] = []
		for a in [ann, bob]:
			var sheet := CharacterSheet.from_code(_state.character_of(a.account.id, 0).to_code(), _rules())
			members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
			presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
		var run := DungeonRun.new(DungeonRun.THEMES[0], 1, referee.run.seed_value, members, referee.run.monster_level)
		run.mode = referee.run.mode
		run.seats = DungeonRun.MAX_PARTY
		sessions.append(PartySession.new(DungeonGame.new(run, presets, true), s, 4, 3, 10, 3, [true, true, false, false]))
	for t in 200:
		for s in 2:
			var input := SimInput.new()
			input.move_dir = ((t / 25) + s * 3) % 8
			sessions[s].update(NetInput.pack(input))
			for packet in sessions[s].outgoing:
				sessions[1 - s].receive(packet)
				room.transport.deliver(str(s + 1), "inp", "Q|" + packet)
			sessions[s].outgoing.clear()
		gateway.tick()
	_check(referee.frame > 100, "the referee played the party's frames: %d" % referee.frame)
	_check(not referee.cheating[0] and not referee.cheating[1], "honest players are not flagged")

	# A player leaves: the kills they made are paid from the server's copy.
	referee.game.runner.kill_xp[0] = 400
	room.transport.deliver("1", "ctl", "O")
	for t in 20:
		gateway.tick()
	var una := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(una.xp > 0 or una.level > 1, "the server paid the leaver's XP")
	# The other asks for a chest before the dungeon is cleared: told no.
	room.transport.deliver("2", "ctl", "R|CHEST")
	_check(room.referees.size() == 1, "the descent goes on for the one who stayed")
	room.transport.deliver("2", "ctl", "O")
	for t in 300:
		gateway.tick()
	_check(room.referees.is_empty(), "when everyone has left the referee is dropped")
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
