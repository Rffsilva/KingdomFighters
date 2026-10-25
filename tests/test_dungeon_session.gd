extends SceneTree
## Headless test for dungeon runs on the server: the session built from the
## party's characters is the same on every machine fed the same inputs, and
## the rewards are written into an account's vault by the server. Run with:
##   godot --headless --path . --script res://tests/test_dungeon_session.gd

const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_dungeon_session"

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sheet(name: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	return c


func _run_for(sheets: Array[CharacterSheet]) -> DungeonRun:
	var members: Array[Dictionary] = []
	for c in sheets:
		members.append({"name": c.name, "level": c.level})
	return DungeonRun.new(THEME, 1, 7, members)


func _initialize() -> void:
	var sheets: Array[CharacterSheet] = [_sheet("Ann"), _sheet("Bo")]
	var a := DungeonSession.new(_run_for(sheets), sheets)
	var b := DungeonSession.new(_run_for(sheets), sheets)
	_check(a.fighters.size() == 2 and a.sim.fighters.size() >= 2, "one fighter per party member")
	_check(a.sim.fighters[0].pos != a.sim.fighters[1].pos, "the party starts on different tiles")
	_check(a.checksum() == b.checksum(), "two sessions of the same party start the same")

	# The same frames give the same state, everywhere.
	var seed_state := 12345
	var moved := false
	var start: Vector2i = a.sim.fighters[0].pos
	for t in 900:
		seed_state = (seed_state * 1103515245 + 12345) & 0x7fffffff
		var frame: Array[int] = []
		for p in 2:
			var input := SimInput.new()
			input.move_dir = ((seed_state >> (4 + p * 3)) % 9) - 1 if t % 40 < 30 else -1
			input.light_attack = (seed_state >> (9 + p)) % 17 == 0
			frame.append(NetInput.pack(input))
		a.step(frame)
		b.step(frame)
		if t % 100 == 99:
			_check(a.checksum() == b.checksum(), "same state after %d ticks" % (t + 1))
	moved = a.sim.fighters[0].pos != start
	_check(moved and a.ticks == 900, "the run advanced")
	# Different inputs give a different state.
	var c := DungeonSession.new(_run_for(sheets), sheets)
	for t in 900:
		c.step([0, 0] as Array[int])
	_check(c.checksum() != a.checksum(), "other inputs, other state")

	# The rewards go into the vault.
	var vault := AccountVault.empty()
	vault.roster.slots[0] = sheets[0].to_dict()
	vault.roster.slots[1] = sheets[1].to_dict()
	_check(DungeonRewards.gold_share(100, 3, true) == 33 and DungeonRewards.gold_share(100, 3, false) == 0, "gold is split, and kept only when cleared")
	var levels := DungeonRewards.grant(vault, 0, 5000, 40)
	var after := CharacterSheet.from_dict(vault.roster.slots[0])
	_check(levels > 0 and after.level == 1 + levels and after.saved_at > 0, "XP raises the character: %d levels" % levels)
	_check(int(vault.chest.gold) == 40, "gold goes to the chest")
	_check(DungeonRewards.grant(vault, 2, 10, 0) == -1, "an empty slot gets nothing")
	var opened := DungeonRewards.chest(vault, 1, 1, 1, ChestConfig.Difficulty.EASY, 7, false)
	_check(not opened.is_empty() and opened.result.has("stored"), "the end chest is rolled for the slot's character")
	var again := DungeonRewards.chest(AccountVault.empty(), 0, 0, 1, ChestConfig.Difficulty.EASY, 7, false)
	_check(again.is_empty(), "no character, no chest")

	# The server's own say on a vault: a new revision a device takes.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	var state := ServerState.new(SaveStore.new(DIR), rules)
	var ann := state_register(state)
	var id: int = ann.account.id
	var put := _ask(state, {"op": "vault_put", "token": ann.token, "rev": 0, "roster": {"slots": [sheets[0].to_dict(), null, null]}, "chest": {}})
	_check(put.ok and state.character_of(id, 0).name == "Ann" and state.character_of(id, 1) == null, "the server reads the character from the vault")
	state.grant(id, func(v): return DungeonRewards.grant(v, 0, 900, 5))
	var held := _ask(state, {"op": "vault_get", "token": ann.token})
	_check(int(held.rev) == int(put.rev) + 1 and held.chest.gold == 5, "a grant is a new revision")
	var stale := _ask(state, {"op": "vault_put", "token": ann.token, "rev": put.rev, "roster": held.roster, "chest": held.chest})
	_check(not stale.ok and stale.error == "stale", "a device that was behind is told")

	for f in ["accounts", "kingdoms", "vault_%d" % id, "vault_%d_before" % id]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f + ".json"))
	if _failures.is_empty():
		print("test_dungeon_session: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _ask(state: ServerState, op: Dictionary) -> Dictionary:
	var got := [{}]
	state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func state_register(state: ServerState) -> Dictionary:
	return _ask(state, {"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": state.ensure_bootstrap()})
