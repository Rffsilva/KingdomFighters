extends SceneTree
## Headless test for the server's referee of a co-op descent
## (DungeonReferee): it follows the party's game from the packets the room
## passes on, built from the characters in the accounts; honest players are
## never flagged, a player whose game differs (a stronger character than the
## account's) is, XP, gold and the end chest are paid from its copy and not
## to a flagged player. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_referee.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const DIR := "user://test_dungeon_referee"
const IDS := [10, 11]

var _failures: Array[String] = []
var _state: ServerState
var _told: Array = []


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


func _setup() -> Dictionary:
	return {"theme": 0, "level": 1, "seed": 21, "monster_level": 1, "mode": ChestConfig.Difficulty.EASY}


## A player's own game, built as OnlineDescent builds it from the characters
## of the party (`boost`: this player's own character is a level higher).
func _client_game(sheets: Array[CharacterSheet], boost := -1) -> DungeonGame:
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for i in sheets.size():
		var sheet := CharacterSheet.from_code(sheets[i].to_code(), _rules())
		if i == boost:
			sheet.level = 12
			sheet.stats[0] = 40
		members.append({"name": sheet.name, "level": sheet.level if i != boost else 1, "archetype": sheet.archetype})
		presets.append(DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	var run := DungeonRun.new(DungeonRun.THEMES[0], 1, 21, members, 1)
	run.mode = ChestConfig.Difficulty.EASY
	run.seats = DungeonRun.MAX_PARTY
	return DungeonGame.new(run, presets, true)


func _script(side: int, f: int) -> int:
	var input := SimInput.new()
	input.move_dir = ((f / 20) + side * 3) % 8
	input.normal = f % 37 == side
	return NetInput.pack(input)


## Plays `frames` of a two player party and passes every packet to the other
## player and to the referee.
func _play(referee: DungeonReferee, sheets: Array[CharacterSheet], boost: int, frames: int) -> void:
	var sessions: Array[PartySession] = []
	for s in 2:
		sessions.append(PartySession.new(_client_game(sheets, boost if boost == s else -1), s, 4, 2, 8, 3, [true, true, false, false]))
	for t in frames:
		for s in 2:
			sessions[s].update(_script(s, t))
			for packet in sessions[s].outgoing:
				sessions[1 - s].receive(packet)
				referee.receive(IDS[s], packet)
			sessions[s].outgoing.clear()
		referee.tick()
	for k in 40:
		referee.tick()


func _referee(accounts: Array) -> DungeonReferee:
	var players: Array[Dictionary] = []
	for a in accounts:
		players.append({"account": a.account.id, "slot": 0})
	return DungeonReferee.new(_state, _setup(), IDS, players, func(id: int, text: String): _told.append([id, text]))


func _initialize() -> void:
	# The copy-playing referee first (trusting is the default).
	DungeonReferee.trusting = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var accounts := [ann, bob]
	var sheets: Array[CharacterSheet] = [_state.character_of(ann.account.id, 0), _state.character_of(bob.account.id, 0)]

	# A party with no character in an account is not refereed.
	var empty: Array[Dictionary] = [{"account": 0, "slot": 0}, {"account": bob.account.id, "slot": 0}]
	_check(not DungeonReferee.new(_state, _setup(), IDS, empty, func(_a, _b): pass).valid, "no character, no referee")

	# Honest players: followed, never flagged.
	var referee := _referee(accounts)
	_check(referee.valid, "a referee for two characters from the accounts")
	_play(referee, sheets, -1, 300)
	_check(referee.frame >= 240, "the referee plays the party's frames: %d" % referee.frame)
	_check(not referee.cheating[0] and not referee.cheating[1], "honest games agree with the copy")

	# A player whose game is built from a different character is flagged.
	var cheat := _referee(accounts)
	_play(cheat, sheets, 1, 300)
	_check(cheat.cheating[1] and not cheat.cheating[0], "the player with another character is flagged, the other is not: %s" % [cheat.cheating])

	# What the copy sees is paid; a flagged player gets nothing.
	cheat.game.runner.kill_xp[0] = 300
	cheat.game.runner.kill_xp[1] = 300
	var rev_b := int(_ask({"op": "vault_get", "token": bob.token}).rev)
	cheat.left(IDS[0], cheat.frame)
	cheat.left(IDS[1], cheat.frame)
	cheat.tick()
	var una := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(una.xp > 0 or una.level > 1, "a player's kills are paid")
	_check(int(_ask({"op": "vault_get", "token": bob.token}).rev) == rev_b, "a flagged player is not paid")
	_check(cheat.done(), "when everyone has gone the copy is done")

	# A cleared dungeon: the whole pool of gold to each who stayed, and the chest.
	var winner := _referee(accounts)
	# The players' games hold the characters as the accounts have them now.
	sheets = [_state.character_of(ann.account.id, 0), _state.character_of(bob.account.id, 0)]
	_play(winner, sheets, -1, 120)
	winner.game.runner.rooms[winner.game.map.chest_room].cleared = true
	winner.game.runner.finished = true
	winner.game.sim.gold = 70
	winner.tick()
	_check(int(_ask({"op": "vault_get", "token": ann.token}).chest.gold) == 70, "the gold of a cleared dungeon is paid")
	_check(int(_ask({"op": "vault_get", "token": bob.token}).chest.gold) == 70, "to everyone who stayed")
	winner.chest(IDS[0])
	_check(_told.back() == [IDS[0], "CHEST|{}"], "the chest stays shut away from it")
	var spot: Vector2i = winner.game.map.tile_to_px(winner.game.runner.chest_feature(0).tile)
	winner.game.sim.fighters[0].pos = spot * CombatSim.UNITS_PER_PX
	winner.chest(IDS[0])
	var answer: Array = _told.back()
	_check(answer[0] == IDS[0] and answer[1] != "CHEST|{}" and answer[1].begins_with("CHEST|"), "by the chest it opens: %s" % [answer])
	winner.chest(IDS[0])
	_check(_told.back()[1] == "CHEST|{}", "it opens once")
	var held := _ask({"op": "vault_get", "token": ann.token})
	_check(held.chest.pieces.size() > 0 or int(held.chest.gold) > 70, "its loot is in the account chest")

	# A third player sits in a free seat: followed from their frame, flagged when
	# their account has no character, and the join can be called off.
	var third := _referee(accounts)
	var code: String = sheets[0].to_code()
	third.join(2, 7, {"account": 0, "slot": 0}, 60, code)
	_check(third.valid and third.game._sits.get(60, {}).has(2), "a joiner is seated at their frame")
	_check(third.cheating[2], "a joiner with no character in an account is followed, not paid")
	third.cancel_join(7)
	_check(not third.game._sits.get(60, {}).has(2), "a join called off takes the seat back")

	# A trusting referee plays no copy: it pays what the players' games report.
	DungeonReferee.trusting = true
	var trust := _referee(accounts)
	_check(trust.valid and trust.game == null, "a trusting referee plays no copy")
	trust.tick()
	trust.report(IDS[0], 300, 0, false)
	var una2 := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(una2.xp > una.xp or una2.level > una.level, "reported kills are paid")
	var gold_before := int(_ask({"op": "vault_get", "token": ann.token}).chest.gold)
	trust.chest(IDS[0], false, 100)
	_check(_told.back() == [IDS[0], "CHEST|{}"], "the chest stays shut until the game reports a clear")
	trust.report(IDS[0], 300, 55, true)
	trust.report(IDS[0], 300, 55, true)
	_check(int(_ask({"op": "vault_get", "token": ann.token}).chest.gold) == gold_before + 55, "the gold is paid once")
	trust.chest(IDS[0], false, 100)
	_check(_told.back()[1] != "CHEST|{}" and _told.back()[1].begins_with("CHEST|"), "after a clear the chest opens: %s" % [_told.back()])
	trust.chest(IDS[0], false, 100)
	_check(_told.back()[1] == "CHEST|{}", "the chest opens once")
	# A player who clears the dungeon and goes without opening their chest still gets it.
	var bob_before := _ask({"op": "vault_get", "token": bob.token})
	var bob_sheet := CharacterSheet.from_dict(bob_before.roster.slots[0])
	# The Deep's weekly board takes the clear time the game reports (the host's clock on the owner's netcode).
	trust.chest(IDS[1], false, 0, &"", true, 777)
	_check(int(trust._span_of(IDS[1]).get("clear_ticks", 0)) == 777, "the chest request carries the clear time the game reports")
	trust.report(IDS[1], 0, 0, true, true)
	trust.left(IDS[1], 500)
	var bob_after := _ask({"op": "vault_get", "token": bob.token})
	var bob_sheet2 := CharacterSheet.from_dict(bob_after.roster.slots[0])
	_check(bob_after.chest.pieces.size() > bob_before.chest.pieces.size() or int(bob_after.chest.gold) > int(bob_before.chest.gold) + 70,
		"leaving a cleared dungeon opens the chest left shut")
	_check(bob_sheet2.xp > bob_sheet.xp or bob_sheet2.level > bob_sheet.level, "and pays its XP")
	trust.left(IDS[0], 500)
	_check(trust.done(), "a trusting referee is done when everyone has gone")

	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_dungeon_referee: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
