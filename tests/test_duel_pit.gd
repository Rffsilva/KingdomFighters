extends SceneTree
## Headless tests for the Duel Pit: picking a rival and its level, the duel's
## rounds, the XP of a win (none for a loss) and where leaving goes. Run with:
##   godot --headless --path . --script res://tests/test_duel_pit.gd

const Arena := preload("res://scripts/game/duel_pit.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_duel_pit.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ana"
	c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
	c.level = 5
	roster.slots[0] = c
	roster.save()
	Arena.roster_path = TEST_SAVE
	Screen.courtyard_slot = 0
	var arena = load("res://scenes/duel_pit.tscn").instantiate()
	var went := []
	arena.open_scene = func(path: String): went.append(path)
	root.add_child(arena)
	_check(arena._menu.visible and arena.rival_level == 5, "the menu opens on the character's level")
	arena.pick_level(99)
	_check(arena.rival_level == 30, "the rival's level stops at the top")
	arena.pick_level(0)
	_check(arena.rival_level == 1, "...and at 1")
	arena.pick_rival(-1)
	_check(arena.rival_index == arena.CATALOG.presets.size() - 1, "the rivals wrap around")
	arena.pick_rival(0)
	arena.pick_level(10)
	var rival: FighterStats = arena.rival_stats()
	var preset: FighterStats = arena.CATALOG.presets[0]
	_check(rival.level == 10 and rival.strength == preset.strength * 10 / 30 and rival.ai != null,
		"the rival has the preset's stats in proportion to its level, and the AI")
	arena.start_duel()
	_check(arena._fighting and arena.sim.fighters.size() == 2 and not arena._menu.visible, "a duel starts")
	_check(arena.sim.fighters[1].stats.level == 10 and arena.sim.fighters[0].stats.level == 5, "the rival's level is set")
	# The rival goes down twice: the duel is won.
	var xp_before: int = arena.character.xp
	for round in 2:
		for k in arena.END_DELAY + 5:
			# Keep at it: the rival may be invulnerable (a Skill's start) on a tick.
			if arena.sim.fighters[1].health() > 0:
				arena.sim.hazard_hit(1, 10000000)
			arena._physics_process(1.0 / 60.0)
	_check(arena.wins[0] == 2 and arena.outcome == "won", "two round wins take the duel")
	var want := XpRules.kill_xp(arena.XP_CONFIG, XpRules.kill_pool(arena.XP_CONFIG, &"fighter", 10), 10, 5, 1, 0)
	_check(arena.xp_gained == want and want > 0, "the win gives a Fighter kill's XP (%d)" % arena.xp_gained)
	var saved := CharacterRoster.new(TEST_SAVE)
	saved.load_saved()
	_check(saved.slots[0].level == arena.character.level and saved.slots[0].xp == arena.character.xp
		and (arena.character.level > 5 or arena.character.xp > xp_before), "the XP is saved on the character")
	# Leaving goes to the courtyard (levels are picked at the Trainer).
	arena.leave()
	_check(went == [Arena.COURTYARD], "leaving goes to the courtyard")
	# A lost duel gives nothing.
	var level_before: int = arena.character.level
	var xp_mid: int = arena.character.xp
	arena.show_menu()
	arena.start_duel()
	for round in 2:
		arena.sim.hazard_hit(0, 10000000)
		for k in arena.END_DELAY + 5:
			arena._physics_process(1.0 / 60.0)
	_check(arena.outcome == "lost" and arena.character.xp == xp_mid and arena.character.level == level_before,
		"a lost duel gives no XP")
	# Esc in a fight forfeits back to the menu.
	arena.show_menu()
	arena.start_duel()
	arena._leave_fight()
	_check(not arena._fighting and arena._menu.visible, "Esc in a fight goes back to the menu")
	# Player vs player: needs a second gamepad, plays no AI and gives no XP.
	arena.show_menu()
	arena.pick_versus_player(true)
	arena.pads_provider = func() -> Array: return []
	arena.start_duel()
	_check(not arena._fighting and arena._menu.visible, "a second player needs a gamepad")
	arena.pads_provider = func() -> Array: return [3, 4]
	arena.start_duel()
	_check(arena._fighting and arena.sim.fighters[1].stats.ai == null and arena._p1.controller == 3 and arena._p2.controller == 4,
		"two gamepads: no AI, each side its own pad")
	arena.pads_provider = func() -> Array: return [4]
	var pads: Array = arena._controllers()
	_check(pads == [InputBindings.KEYBOARD_CONTROLLER, 4], "one gamepad: player 1 on the keyboard, player 2 on the pad")
	var xp_pvp: int = arena.character.xp
	for round in 2:
		for k in arena.END_DELAY + 5:
			if arena.sim.fighters[1].health() > 0:
				arena.sim.hazard_hit(1, 10000000)
			arena._physics_process(1.0 / 60.0)
	_check(arena.outcome == "won" and arena.character.xp == xp_pvp, "a duel against a friend gives no XP")
	arena.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	Arena.roster_path = CharacterRoster.SAVE_PATH
	Screen.courtyard_slot = -1
	if _failures.is_empty():
		print("test_duel_pit: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
