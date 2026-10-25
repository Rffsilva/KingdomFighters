extends SceneTree
## Headless test for continue dungeons: the Kingdom's kept games
## (DungeonSaves), the referee keeping a checkpoint when the party has gone
## and not paying a kill twice, the Gatekeeper's list of kept dungeons, and
## a player who continues one through the gateway: the host opens it as a run
## with empty seats, hands the player its game as text, and the referee and the
## player's game go on from its frame in step. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_resume.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const DIR := "user://test_dungeon_resume"

var _failures: Array[String] = []
var _state: ServerState


## A gateway that keeps what it sends instead of sending it.
class Sniff:
	extends Gateway
	var sent: Array = []

	func _send_to(id: int, channel: String, text: String) -> void:
		sent.append([id, channel, text])

	func texts_to(id: int, start: String) -> Array[String]:
		var out: Array[String] = []
		for s in sent:
			if s[0] == id and s[2].begins_with(start):
				out.append(s[2])
		return out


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


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))


func _entry(id: int, frame := 900) -> Dictionary:
	return {"id": id, "setup": {"seed": 5, "theme": 0, "level": 2, "monster_level": 3, "mode": 0, "made_for": 2},
		"names": ["Una", "Bran"], "frame": frame, "text": "x"}


func _xp_of(token: String) -> Vector2i:
	var sheet := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": token}).roster.slots[0])
	return Vector2i(sheet.level, sheet.xp)


func _saves_list() -> void:
	_clean()
	var store := SaveStore.new(DIR)
	var saves := DungeonSaves.new(store, "KING/1", 1000)
	var a := saves.new_id()
	var b := saves.new_id()
	_check(a != b, "every kept game has its own id")
	saves.put(_entry(a))
	saves.put(_entry(b))
	_check(saves.saves.size() == 2, "two kept games")
	_check(saves.get_save(a).setup.level == 2 and saves.get_save(a).names == ["Una", "Bran"], "a kept game keeps its setup and names")
	var again := _entry(a, 1200)
	saves.put(again)
	_check(saves.saves.size() == 2 and saves.get_save(a).frame == 1200, "the same id replaces the earlier save")
	_check(saves.listing().size() == 2 and not saves.listing()[0].has("text"), "the list has no game text")
	_check(saves.listing([a]).size() == 1 and saves.listing([a])[0].id == b, "the list leaves out the ones a party is down in")
	var reloaded := DungeonSaves.new(store, "KING/1", 1000)
	_check(reloaded.saves.size() == 2 and reloaded.new_id() > b, "the saves are kept on disk, and ids go on")
	_check(DungeonSaves.new(store, "OTHER", 1000).saves.is_empty(), "each Kingdom has its own")
	saves.now_override = 1000 + DungeonSaves.KEEP_SECONDS + 1
	saves.expire()
	_check(saves.saves.is_empty(), "a day later they are gone")
	saves.now_override = 5000
	for k in DungeonSaves.MAX + 2:
		saves.put(_entry(100 + k))
		saves.now_override += 1
	_check(saves.saves.size() == DungeonSaves.MAX and saves.get_save(100).is_empty(), "the oldest goes past the most a Kingdom keeps")
	saves.remove(104)
	_check(saves.get_save(104).is_empty(), "a save can be dropped")


func _client_run(referee: DungeonReferee, members: Array[Dictionary]) -> DungeonRun:
	var run := DungeonRun.new(DungeonRun.THEMES[0], 1, referee.run.seed_value, members, referee.run.monster_level)
	run.mode = referee.run.mode
	run.seats = DungeonRun.MAX_PARTY
	return run


func _initialize() -> void:
	_saves_list()
	DungeonReferee.trusting = false
	_copying()
	DungeonReferee.trusting = true
	_trusting()
	DungeonReferee.trusting = true
	if _failures.is_empty():
		print("test_dungeon_resume: all passed")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


## A Kingdom's room with two players in the hall, each with a character in
## their account: {gateway, room, ann, bob}.
func _world() -> Dictionary:
	_clean()
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var gateway := Sniff.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall)
	var room := gateway._open_room("KING1")
	var accounts := {1: ann, 2: bob}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		room.transport.deliver(str(id), "ctl", "H|" + _state.character_of(accounts[id].account.id, 0).to_code())
		room.transport.deliver(str(id), "ctl", "R|SLOT|0")
	var hall := LAYOUT.hall.get_center()
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = hall * CombatSim.UNITS_PER_PX
	return {"gateway": gateway, "room": room, "ann": ann, "bob": bob}


## The server trusts the players' games (the way it runs now): a seated player's
## game sends the game to keep, and a party that is cut off continues it.
func _trusting() -> void:
	var w := _world()
	var gateway: Sniff = w.gateway
	var room: Gateway.Room = w.room
	var ann: Dictionary = w.ann
	var hall := LAYOUT.hall.get_center()
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	var referee: DungeonReferee = room.referees[0]
	var sheets: Array[CharacterSheet] = []
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for a in [ann, w.bob]:
		var sheet := CharacterSheet.from_code(_state.character_of(a.account.id, 0).to_code(), _rules())
		members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	var party := DungeonGame.new(_client_run(referee, members), presets, true)
	for t in 400:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new(), SimInput.new(), SimInput.new()]
		party.step(inputs)
		if t == 350:
			break
	var kept_frame := party.sim.tick
	var saved := party.save()
	var text := party.checkpoint(saved)
	room.transport.deliver("1", "ctl", "R|CKPT|%d|0,0,0,0|%s" % [kept_frame, text])
	_check(room.saves.saves.size() == 1 and room.saves.saves[0].frame == kept_frame, "the game a player sends is kept")
	# Kills made after it were paid (the player's game reports them at once).
	room.transport.deliver("1", "ctl", "R|REPORT|400|0|0")
	var una_paid := _xp_of(ann.token)
	_check(una_paid.x > 1 or una_paid.y > 0, "the kills were paid")
	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "O")
	for t in 5:
		gateway.tick()
	_check(room.referees.is_empty(), "the party is gone")
	_check(room.saves.saves.size() == 1 and room.saves.saves[0].credit[0] == 400, "what was paid beyond the kept game is remembered")
	_check(room.link.saved_runs.size() == 1, "the Gatekeeper offers the dungeon")

	room.link.remotes[room.link.player_of("1")].pos = hall * CombatSim.UNITS_PER_PX
	var sid: int = room.saves.saves[0].id
	room.transport.deliver("1", "ctl", "j|%d" % sid)
	_check(room.referees.size() == 1 and room.referees[0].valid, "a referee follows the continued dungeon")
	var told := gateway.texts_to(1, "G|")
	var g := (told.back() as String).split("|") if not told.is_empty() else PackedStringArray()
	_check(g.size() >= 12 and int(g[9]) == kept_frame and int(g[11]) == -1, "the player is sent down at that frame, handed the game by the host")
	var by_index := {}
	for p in gateway.texts_to(1, "t|"):
		var f := p.split("|", true, 3)
		by_index[int(f[1])] = f[3]
	var got := ""
	for k in by_index.size():
		got += by_index[k]
	_check(got == text, "the game came whole")
	# Their game's first packet: they are in.
	room.transport.deliver("1", "inp", "Q|0;%d;%d;-1;0;0,0,0,0;0" % [kept_frame, kept_frame])
	# They re-kill 300 XP worth: it was paid already.
	room.transport.deliver("1", "ctl", "R|REPORT|300|0|0")
	_check(_xp_of(ann.token) == una_paid, "kills made again are not paid again")
	room.transport.deliver("1", "ctl", "R|REPORT|500|0|0")
	_check(_xp_of(ann.token) != una_paid, "the ones beyond are")
	# Cleared: nothing to continue.
	room.transport.deliver("1", "ctl", "R|REPORT|500|0|1")
	room.transport.deliver("1", "ctl", "O")
	for t in 5:
		gateway.tick()
	_check(room.saves.saves.is_empty() and room.link.saved_runs.is_empty(), "a cleared dungeon is not kept")
	gateway.close()
	_clean()


func _copying() -> void:
	_clean()
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var gateway := Sniff.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall)
	var room := gateway._open_room("KING1")
	var accounts := {1: ann, 2: bob}
	for id in accounts:
		gateway._account_of[id] = accounts[id].account.id
		gateway._clients[id] = null
		gateway._enter(id, room)
		room.transport.deliver(str(id), "ctl", "H|" + _state.character_of(accounts[id].account.id, 0).to_code())
		room.transport.deliver(str(id), "ctl", "R|SLOT|0")
	var hall := LAYOUT.hall.get_center()
	for id in [1, 2]:
		room.link.remotes[room.link.player_of(str(id))].pos = hall * CombatSim.UNITS_PER_PX
	_check(room.link.saved_runs.is_empty(), "nothing to continue at first")

	# A party goes down, plays, and is gone.
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	var referee: DungeonReferee = room.referees[0]
	var sessions: Array[PartySession] = []
	for s in 2:
		var members: Array[Dictionary] = []
		var presets: Array[FighterStats] = []
		for a in [ann, bob]:
			var sheet := CharacterSheet.from_code(_state.character_of(a.account.id, 0).to_code(), _rules())
			members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
			presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
		sessions.append(PartySession.new(DungeonGame.new(_client_run(referee, members), presets, true), s, 4, 3, 10, 3, [true, true, false, false]))
	for t in 340:
		for s in 2:
			var input := SimInput.new()
			sessions[s].update(NetInput.pack(input))
			for packet in sessions[s].outgoing:
				sessions[1 - s].receive(packet)
				room.transport.deliver(str(s + 1), "inp", "Q|" + packet)
			sessions[s].outgoing.clear()
		gateway.tick()
	_check(referee.frame >= DungeonReferee.MIN_SAVE_FRAMES, "the referee played enough to be worth keeping: %d" % referee.frame)
	referee.game.runner.kill_xp[0] = 400
	referee.game.runner.kill_xp[1] = 400
	room.transport.deliver("1", "ctl", "O")
	room.transport.deliver("2", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty(), "the party is gone: the referee is dropped")
	_check(room.saves.saves.size() == 1, "and the dungeon is kept")
	var kept: Dictionary = room.saves.saves[0] if not room.saves.saves.is_empty() else _entry(1)
	_check(kept.frame >= DungeonReferee.MIN_SAVE_FRAMES and kept.names[0] == "Una" and kept.names[1] == "Bran", "with its frame and who sat where")
	_check(room.link.saved_runs.size() == 1 and room.link.saved_runs.has(kept.id), "the Gatekeeper offers it")
	_check(not gateway.texts_to(1, "z|%d," % kept.id).is_empty(), "players are told what can be continued")
	var una_paid := _xp_of(ann.token)
	_check(una_paid.x > 1 or una_paid.y > 0, "the kills were paid when the party left")

	# A player continues it: the host opens it as a run and hands the game over.
	room.link.remotes[room.link.player_of("1")].pos = hall * CombatSim.UNITS_PER_PX
	room.transport.deliver("1", "ctl", "j|%d" % kept.id)
	_check(room.referees.size() == 1 and room.referees[0].valid, "a referee follows the continued dungeon")
	var resumed: DungeonReferee = room.referees[0]
	_check(resumed.frame == kept.frame, "from the frame it was kept at")
	var told := gateway.texts_to(1, "G|")
	_check(not told.is_empty(), "the player is told to go down")
	var g := (told.back() as String).split("|") if not told.is_empty() else PackedStringArray()
	_check(g.size() >= 12 and int(g[9]) == kept.frame and int(g[11]) == -1, "at that frame, handed the game by the host")
	var seat := int(g[10]) if g.size() >= 12 else 0
	_check(seat == 0, "in the seat their character had")
	_check(room.link.saved_runs.is_empty(), "it is not offered again while the party is down there")
	var pieces := gateway.texts_to(1, "t|")
	var text := ""
	var by_index := {}
	for p in pieces:
		var f := p.split("|", true, 3)
		by_index[int(f[1])] = f[3]
	for k in by_index.size():
		text += by_index[k]
	_check(not pieces.is_empty() and text == kept.text, "the game came as text, whole")

	# The player's own game, built from the text as the Online descent builds it.
	var sheet := CharacterSheet.from_code(_state.character_of(ann.account.id, 0).to_code(), _rules())
	var stats := DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE))
	var run := DungeonRun.new(DungeonRun.THEMES[0], resumed.run.level, resumed.run.seed_value,
		[{"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype}] as Array[Dictionary], resumed.run.monster_level)
	run.mode = resumed.run.mode
	run.seats = DungeonRun.MAX_PARTY
	run.made_for = resumed.run.made_for
	var game := DungeonGame.new(run, [] as Array[FighterStats], true)
	game.sit_at(kept.frame, seat, stats)
	_check(game.unpack(text, {}), "the text fits the dungeon")
	_check(game.runner.seated_players().is_empty(), "nobody sits in a kept game until they come back")
	_check(game.checksum() == resumed.game.checksum(), "the player's game and the referee's copy are the same")
	var present: Array = [false, false, false, false]
	present[seat] = true
	var session := PartySession.new(game, seat, 4, 3, 10, 3, present)
	session.begin_joined(kept.frame, present)
	for t in 300:
		var input := SimInput.new()
		session.update(NetInput.pack(input))
		for packet in session.outgoing:
			room.transport.deliver("1", "inp", "Q|" + packet)
		session.outgoing.clear()
		gateway.tick()
	_check(resumed.frame > kept.frame + 150, "both go on from there: %d" % resumed.frame)
	_check(not resumed.cheating[seat], "the player's game agrees with the copy")
	_check(game.runner.kill_xp[seat] < 400, "the kills before are not counted again")
	_check(_xp_of(ann.token) == una_paid, "and not paid again")

	# A dungeon that is won is not kept.
	resumed.game.runner.finished = true
	room.transport.deliver("1", "ctl", "O")
	for t in 60:
		gateway.tick()
	_check(room.referees.is_empty() and room.saves.saves.is_empty(), "a dungeon won is dropped from the kept ones")
	_check(room.link.saved_runs.is_empty(), "and no longer offered")
	gateway.close()
	_clean()
