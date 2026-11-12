extends SceneTree
## Headless tests for the Duel Pit (player vs player): picking player 2's
## fighter and level, the duel's rounds, no XP, cancelling and where leaving goes. Run with:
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
	_check(rival.level == 10 and rival.strength == preset.strength * 10 / 30 and rival.ai == null,
		"the second player has the preset's stats in proportion to its level, and no AI")
	# No second controller: no duel, and nothing to fight the AI with.
	arena.pads_provider = func() -> Array: return []
	arena.start_duel()
	_check(not arena._fighting and arena._menu.visible, "a duel needs a second gamepad")
	arena.pads_provider = func() -> Array: return [3, 4]
	arena.start_duel()
	_check(arena._fighting and arena.sim.fighters.size() == 2 and not arena._menu.visible, "a duel starts")
	_check(arena.sim.fighters[1].stats.level == 10 and arena.sim.fighters[0].stats.level == 5, "the second player's level is set")
	_check(arena.sim.fighters[1].stats.ai == null and arena._p1.controller == 3 and arena._p2.controller == 4,
		"two gamepads: no AI, each side its own pad")
	_check(arena.view.coach.enabled and arena.view.coach.ticks == 0, "the duel keeps a lesson for player 1")
	var wrapped: Array[String] = Arena._wrap("one two three four five six", 12)
	_check(wrapped == ["one two", "three four", "five six"], "a lesson wraps into short lines: %s" % [wrapped])
	arena.pads_provider = func() -> Array: return [4]
	var pads: Array = arena._controllers()
	_check(pads == [InputBindings.KEYBOARD_CONTROLLER, 4], "one gamepad: player 1 on the keyboard, player 2 on the pad")
	# Esc in a fight cancels the duel: back to the menu, no result.
	arena._leave_fight()
	_check(not arena._fighting and arena._menu.visible and arena.outcome == "", "Esc in a fight cancels it")
	# Player 2 goes down twice: player 1 takes the duel, with no XP.
	arena.pads_provider = func() -> Array: return [3, 4]
	arena.start_duel()
	var xp_before: int = arena.character.xp
	for round in 2:
		for k in arena.END_DELAY + 5:
			# Keep at it: a side may be invulnerable (a Skill's start) on a tick.
			if arena.sim.fighters[1].health() > 0:
				arena.sim.hazard_hit(1, 10000000)
			arena._physics_process(1.0 / 60.0)
	_check(arena.wins[0] == 2 and arena.outcome == "won", "two round wins take the duel")
	_check(arena.character.xp == xp_before, "a duel gives no XP")
	# Leaving goes to the courtyard.
	arena.leave()
	_check(went == [Arena.COURTYARD], "leaving goes to the courtyard")
	# Player 2 can win too.
	arena.show_menu()
	arena.start_duel()
	for round in 2:
		arena.sim.hazard_hit(0, 10000000)
		for k in arena.END_DELAY + 5:
			arena._physics_process(1.0 / 60.0)
	_check(arena.outcome == "lost", "player 2 can take the duel")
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
