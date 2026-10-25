extends SceneTree
## Headless test for a dungeon run on the game server (DungeonRoom): the
## characters come from the vaults, the inputs of the players become frames
## that a client session plays to the same state as the server's, the end pays
## each account, the chest is the server's to open, and a player who leaves
## keeps what their kills gave. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_room.gd

const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_dungeon_room"

var _failures: Array[String] = []
var _sent: Array[Array] = []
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


func _texts(client: int, kind: String) -> Array[String]:
	var out: Array[String] = []
	for s in _sent:
		if s[0] == client and s[1].begins_with("R|" + kind):
			out.append(s[1])
	return out


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _account("a@x.com", "Ann", _state.ensure_bootstrap(), "Una")
	var bob := _account("b@x.com", "Bob", _ask({"op": "make_access", "token": ann.token}).token, "Bran")
	var party: Array[Dictionary] = [
		{"client": 1, "account": ann.account.id, "slot": 0, "sheet": _state.character_of(ann.account.id, 0)},
		{"client": 2, "account": bob.account.id, "slot": 0, "sheet": _state.character_of(bob.account.id, 0)}]
	var run := DungeonRun.new(THEME, 1, 11, [{"name": "Una", "level": 1}, {"name": "Bran", "level": 1}] as Array[Dictionary])
	var room := DungeonRoom.new(_state, run, party, func(c: int, t: String): _sent.append([c, t]))
	var released := []
	room.released.connect(func(c): released.append(c))
	_check(_texts(1, "BEGIN").size() == 1 and _texts(2, "BEGIN").size() == 1, "every player is told the run begins")
	var begin: Dictionary = JSON.parse_string(_texts(2, "BEGIN")[0].substr(8))
	_check(int(begin.me) == 1 and begin.party.size() == 2 and begin.party[1].name == "Bran", "with the party and their own place: %s" % [begin.keys()])
	_check(int(begin.seed) == 11 and int(begin.theme) == 0, "and the run's seed and dungeon")

	# Inputs in, frames out; a client session plays them to the server's state.
	var sheets: Array[CharacterSheet] = []
	for c in begin.party:
		sheets.append(CharacterSheet.from_dict(c))
	var members: Array[Dictionary] = [{"name": "Una", "level": 1}, {"name": "Bran", "level": 1}]
	var client := DungeonSession.new(DungeonRun.new(THEME, int(begin.level), int(begin.seed), members, int(begin.monster_level)), sheets)
	var n := [0, 0]
	for t in 600:
		for p in 2:
			var input := SimInput.new()
			input.move_dir = (t / 30 + p) % 8
			input.light_attack = t % 50 == 0
			room.handle(p + 1, "I|%d|%d" % [n[p], NetInput.pack(input)])
			n[p] += 1
		room.tick()
	_check(room.session.ticks == 600, "the server steps every tick")
	var played := 0
	for text in _texts(1, "F|"):
		var parts := text.split("|")
		_check(int(parts[2]) == played, "frames arrive in order")
		for frame in parts[3].split("/"):
			var packed: Array[int] = []
			for v in frame.split(","):
				packed.append(int(v))
			client.step(packed)
			played += 1
	_check(played == 600 and client.checksum() == room.session.checksum(), "a client playing the frames holds the server's state")
	var sums := _texts(2, "C|")
	_check(sums.size() == 1, "the checksum is sent now and then")
	_check(room.session.fighters.size() == 2 and room.session.sim.fighters[0].pos != room.session.sim.fighters[1].pos, "each fighter moved on its own")

	# A press is not lost when inputs pile up.
	var late := DungeonRoom.Member.new()
	for i in 12:
		late.queue.append(0)
	late.queue[2] = NetInput.pack(_pressed())
	var seen := false
	for i in 12:
		if room._take(late) & ~((1 << NetInput.DIR_BITS) - 1) != 0:
			seen = true
	_check(seen, "a backlog is folded without losing a press")

	# Leaving early keeps what the kills gave, and nothing else.
	room.session.runner.kill_xp[0] = 400
	room.handle(1, "LEAVE")
	_check(released == [1] and _texts(1, "LEFT").size() == 1, "a player who leaves goes back to the courtyard")
	var una := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(una.xp > 0 or una.level > 1, "their kills' XP is theirs")
	var xp_after := una.xp + una.level * 1000
	room.handle(1, "I|%d|0" % n[0])
	_check(_texts(2, "END").is_empty(), "the run goes on for the others")

	# The end: clear it, pay the player who stayed, open the chest.
	room.session.runner.kill_xp[1] = 600
	room.session.runner.finished = true
	room.session.sim.gold = 90
	room.tick()
	var end: Dictionary = JSON.parse_string(_texts(2, "END")[0].substr(6))
	_check(end.cleared and int(end.xp[1]) == 600 and int(end.gold[1]) == 45 and int(end.gold[0]) == 0, "the end pays who stayed: %s" % [end])
	var bran := _ask({"op": "vault_get", "token": bob.token})
	_check(int(bran.chest.gold) == 45, "gold is in the account chest")
	var una_again := CharacterSheet.from_dict(_ask({"op": "vault_get", "token": ann.token}).roster.slots[0])
	_check(una_again.xp + una_again.level * 1000 == xp_after, "and nothing more for the one who left")
	room.handle(2, "CHEST")
	_check(_texts(2, "CHEST")[0] == "R|CHEST|{}", "the chest stays shut away from it")
	var spot: Vector2i = room.session.map.tile_to_px(room.session.runner.chest_feature(1).tile)
	room.session.sim.fighters[1].pos = spot * CombatSim.UNITS_PER_PX
	room.handle(2, "CHEST")
	var chest_text := _texts(2, "CHEST")[1]
	var got: Dictionary = JSON.parse_string(chest_text.substr(8))
	_check(chest_text != "R|CHEST|{}" and got.has("xp"), "by the chest it opens: %s" % chest_text)
	_check(_texts(2, "OPENED").size() == 1, "and the party is told")
	room.handle(2, "CHEST")
	_check(_texts(2, "CHEST").size() == 3 and _texts(2, "CHEST")[2] == "R|CHEST|{}", "it opens once")
	var bran2 := _ask({"op": "vault_get", "token": bob.token})
	_check(bran2.chest.pieces.size() > 0 or int(bran2.chest.gold) > 45, "its loot is in the account chest")

	# Everyone gone: the room is over.
	var done := [false]
	room.finished.connect(func(): done[0] = true)
	room.handle(2, "LEAVE")
	_check(done[0] and room.closed, "a room with no one left closes")

	for f in ["accounts", "kingdoms", "vault_%d" % ann.account.id, "vault_%d_before" % ann.account.id, "vault_%d" % bob.account.id, "vault_%d_before" % bob.account.id]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f + ".json"))
	if _failures.is_empty():
		print("test_dungeon_room: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _pressed() -> SimInput:
	var input := SimInput.new()
	input.move_dir = -1
	input.heavy_attack = true
	return input
