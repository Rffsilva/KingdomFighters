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
	_check(saves.saves.size() == 1, "a kept game")
	_check(DungeonSaves.MAX == 1, "a Kingdom has one live dungeon")
	_check(saves.get_save(a).setup.level == 2 and saves.get_save(a).names == ["Una", "Bran"], "a kept game keeps its setup and names")
	var again := _entry(a, 1200)
	again.cleared = true
	again.members = [{"account": 3, "slot": 0, "seat": 1, "name": "Bran", "opened": true}]
	saves.put(again)
	_check(saves.saves.size() == 1 and saves.get_save(a).frame == 1200, "the same id replaces the earlier save")
	_check(saves.get_save(a).cleared and saves.get_save(a).members[0].opened and saves.get_save(a).members[0].account == 3,
		"it remembers that it is won and who has had their chest")
	_check(saves.listing([], 3600)[0].closes_in == 3600 - (saves.now() - saves.saves[0].saved_at) and saves.listing()[0].closes_in == -1,
		"the list says how long a save has until it closes, -1 with no limit")
	_check(saves.listing().size() == 1 and not saves.listing()[0].has("text") and saves.listing()[0].cleared, "the list has no game text")
	_check(saves.listing([a]).is_empty(), "the list leaves out the one a party is down in")
	var reloaded := DungeonSaves.new(store, "KING/1", 1000)
	_check(reloaded.saves.size() == 1 and reloaded.new_id() > b and reloaded.saves[0].members.size() == 1, "the save is kept on disk, and ids go on")
	_check(DungeonSaves.new(store, "OTHER", 1000).saves.is_empty(), "each Kingdom has its own")
	var won: Dictionary = saves.get_save(a)
	var gone := func(_id: int) -> bool: return false
	won = won.duplicate(true)
	won.cleared = true
	won.members[0].opened = false
	_check(DungeonSaves.holds_chests(won) and not DungeonSaves.holds_chests(won, gone), "an unopened chest holds the save, but not when its account is deleted")
	saves.now_override = 1000 + 30 * 24 * 3600
	saves.expire()
	_check(saves.saves.size() == 1, "the live dungeon does not expire")
	_check(saves.idle(60).size() == 1 and saves.idle(40 * 24 * 3600).is_empty(), "a save nobody touched for a while is idle")
	_check(saves.listing()[0].kind == DungeonSaves.KIND_DUNGEON and saves.listing()[0].idle > 0, "the list says the kind and how long it has been idle")
	var survivors := _entry(saves.new_id())
	survivors.kind = DungeonSaves.KIND_SURVIVOR
	saves.put(survivors)
	_check(saves.saves.size() == 2 and not saves.slot(DungeonSaves.KIND_SURVIVOR).is_empty(), "the Survivors run has a slot of its own beside the dungeon's")
	saves.put(_entry(saves.new_id()))
	_check(saves.saves.size() == 2 and saves.slot(DungeonSaves.KIND_SURVIVOR).id == survivors.id, "a second dungeon replaces the first, the Survivors run's stays")
	saves.remove(a)
	_check(saves.get_save(a).is_empty(), "a save can be dropped")


func _client_run(referee: DungeonReferee, members: Array[Dictionary]) -> DungeonRun:
	var run := DungeonRun.new(DungeonRun.THEMES[0], 1, referee.run.seed_value, members, referee.run.monster_level)
	run.mode = referee.run.mode
	run.seats = DungeonRun.MAX_PARTY
	return run


func _initialize() -> void:
	_saves_list()
	_idle_close()
	_chests_wait()
	DungeonReferee.trusting = false
	_copying()
	DungeonReferee.trusting = true
	_trusting()
	DungeonReferee.trusting = true
	_all_opened()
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
	# Cleared: Ann leaves without breaking her chest, so it is opened for her; Bob
	# left before the clear and his chest waits: the dungeon stays live.
	var bob_chest: int = _ask({"op": "vault_get", "token": w.bob.token}).chest.pieces.size()
	var ann_chest: int = _ask({"op": "vault_get", "token": ann.token}).chest.pieces.size()
	room.transport.deliver("1", "ctl", "R|REPORT|500|0|1|1")
	room.transport.deliver("1", "ctl", "O")
	for t in 5:
		gateway.tick()
	_check(room.saves.saves.size() == 1 and room.saves.saves[0].cleared, "a won dungeon with unopened chests stays live")
	_check(room.saves.saves[0].members.size() == 2, "it knows its two members")
	_check(_ask({"op": "vault_get", "token": ann.token}).chest.pieces.size() > ann_chest, "Ann's chest was opened as she left")
	_check(_ask({"op": "vault_get", "token": w.bob.token}).chest.pieces.size() == bob_chest, "Bob's chest waits")
	_check(room.link.saved_runs.size() == 1 and room.link.saved_runs[room.saves.saves[0].id].cleared, "the Gatekeeper shows it as won")
	_check(room.link.saved_runs[room.saves.saves[0].id].closes_in == -1, "and that it waits for the chest instead of closing")
	# Only one dungeon at a time.
	room.link.remotes[room.link.player_of("1")].pos = hall * CombatSim.UNITS_PER_PX
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	_check(room.referees.is_empty(), "a new dungeon can't start while one is live")
	_check(not gateway.texts_to(1, "F|").is_empty() and (gateway.texts_to(1, "F|").back() as String).contains("live"), "...the Gatekeeper says why")
	# Closing: Bob's waiting chest is paid, the slot is free.
	room.transport.deliver("1", "ctl", "X")
	_check(room.saves.saves.is_empty() and room.link.saved_runs.is_empty(), "closing drops the live dungeon")
	_check(_ask({"op": "vault_get", "token": w.bob.token}).chest.pieces.size() > bob_chest, "...and pays Bob's chest into his Armory")
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	_check(room.referees.size() == 1, "a new dungeon can start now")
	gateway.close()
	_clean()


## The live dungeon ends by itself when its last member opens their chest.
func _all_opened() -> void:
	var w := _world()
	var gateway: Sniff = w.gateway
	var room: Gateway.Room = w.room
	room.transport.deliver("1", "ctl", "S|0|1|1|0|0")
	var referee: DungeonReferee = room.referees[0]
	var party := DungeonGame.new(_client_run(referee, [{"name": "a", "level": 1, "archetype": &"barbarian"}]),
			[DungeonGame.player_stats(BASE)] as Array[FighterStats], true)
	for t in 400:
		party.step([SimInput.new(), SimInput.new(), SimInput.new(), SimInput.new()] as Array[SimInput])
	room.transport.deliver("1", "ctl", "R|CKPT|%d|0,0,0,0|%s" % [party.sim.tick, party.checkpoint(party.save())])
	room.transport.deliver("1", "ctl", "R|REPORT|0|10|1|0")
	room.transport.deliver("2", "ctl", "R|REPORT|0|10|1|0")
	_check(room.saves.saves.size() == 1 and room.saves.saves[0].cleared, "the clear is kept with the game")
	room.transport.deliver("1", "ctl", "R|CHEST|0|100")
	_check(room.saves.saves.size() == 1 and room.saves.saves[0].members[0].opened and not room.saves.saves[0].members[1].opened,
		"one chest opened, one waiting")
	room.transport.deliver("2", "ctl", "R|CHEST|0|100")
	_check(room.saves.saves.is_empty(), "the dungeon ends when every member has opened their chest")
	gateway.close()
	_clean()


func _idle_close() -> void:
	_clean()
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var gateway := Sniff.new(_rules(), Vector2i(5000, 6000), _state, LAYOUT.hall)
	var room := gateway._open_room("KING2")
	var id := room.saves.new_id()
	room.saves.put(_entry(id))
	var start := room.saves.now()
	room.saves.now_override = start + rules.slot_idle_minutes * 60 - 10
	gateway._close_idle_slots(room)
	_check(room.saves.saves.size() == 1, "a slot idle for less than the timeout stays")
	room.saves.now_override = start + rules.slot_idle_minutes * 60 + 10
	gateway._close_idle_slots(room)
	_check(room.saves.saves.is_empty(), "a slot idle for longer than the timeout closes by itself")
	var survivors := _entry(room.saves.new_id())
	survivors.kind = DungeonSaves.KIND_SURVIVOR
	room.saves.now_override = start
	room.saves.put(survivors)
	room.saves.now_override = start + rules.slot_idle_minutes * 60 + 10
	gateway._close_idle_slots(room)
	_check(room.saves.saves.is_empty(), "an idle Survivors slot closes by itself too")
	rules.slot_idle_minutes = 0
	room.saves.put(_entry(room.saves.new_id()))
	room.saves.now_override += 365 * 24 * 3600
	gateway._close_idle_slots(room)
	_check(room.saves.saves.size() == 1, "0 minutes turns the idle close off")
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


## A won dungeon with a chest nobody opened is never closed by idling, a
## restart does not count as idle time, and any member may close it once it has
## waited the usual time; a chest whose character moved slots still pays.
func _chests_wait() -> void:
	_clean()
	var w := _world()
	var gateway: Sniff = w.gateway
	var room: Gateway.Room = w.room
	var rules: ServerRules = _state.rules
	var won := _entry(room.saves.new_id())
	won.cleared = true
	won.members = [{"account": int(w.ann.account.id), "slot": 0, "seat": 0, "name": "x", "opened": false},
		{"account": int(w.bob.account.id), "slot": 0, "seat": 1, "name": "y", "opened": true}]
	room.saves.put(won)
	room.saves.now_override = room.saves.now() + rules.slot_idle_minutes * 60 * 10
	gateway._close_idle_slots(room)
	_check(room.saves.saves.size() == 1, "a won dungeon with an unopened chest is not closed by idling")
	_check(room.saves.listing([], 3600)[0].closes_in == -1, "...and the list says it does not close")
	# Any member of the Kingdom may close it once it is abandoned; the chest is paid.
	var chest_before: int = _ask({"op": "vault_get", "token": w.ann.token}).chest.pieces.size()
	room.transport.deliver("2", "ctl", "X")
	_check(room.saves.saves.is_empty(), "an abandoned won dungeon can be closed by another member")
	_check(_ask({"op": "vault_get", "token": w.ann.token}).chest.pieces.size() > chest_before, "...and the waiting chest was paid")
	gateway.close()
	_clean()
