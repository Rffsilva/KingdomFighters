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


## The Pit Marshal stands at the tiltyard's gate (the Duel Pit's gate and yard behind the keep are gone).
func _test_tiltyard() -> void:
	var layout: CourtyardLayout = load("res://data/kingdom/courtyard.tres")
	var courtyard := load("res://scripts/game/courtyard.gd")
	var spot := {}
	for s in layout.spots():
		if s.id == &"duel_pit":
			spot = s
		_check(not String(s.id).begins_with("pit") or s.id == &"duel_pit", "no pit mark is a spot any more")
	_check(not spot.is_empty() and spot.name == "Pit Marshal", "the Pit Marshal is a spot")
	var gate := Rect2i(layout.duel_ground.position.x - 60, layout.duel_gate_top, 60, layout.duel_gate_bottom - layout.duel_gate_top)
	_check((spot.area as Rect2i).grow(layout.reach).intersects(gate) and layout.pit_yard().intersects(layout.duel_ground),
		"he stands at the gate of the tiltyard")
	_check(courtyard.start_point(&"duel_pit") == layout.spawn_duel_pit and not layout.duel_ground.has_point(layout.spawn_duel_pit),
		"coming back from the Duel Pit lands by him, outside the ring")
	_check(courtyard.DUEL_PIT == "res://scenes/duel_pit.tscn", "Use on him opens the same Duel Pit scene")
	_check(layout.yard_at(layout.duel_ground.get_center()) == &"duel_pit", "the tiltyard is the Duel Pit's yard")


func _run() -> void:
	_test_tiltyard()
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ana"
	c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
	c.level = 5
	roster.slots[0] = c
	var friend := CharacterSheet.new()
	friend.name = "Bo"
	friend.start_as(Screen.ARCHETYPES.find(&"wizard"))
	friend.level = 12
	roster.slots[1] = friend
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
	_check(arena.rival_index == arena.CATALOG.presets.size() + 1, "the rivals wrap around, the saved characters last")
	_check(arena.rival_name().begins_with("Bo"), "...a saved character shows its name")
	var bo: FighterStats = arena.rival_stats()
	_check(bo.level == 12 and bo.ai == null and bo.display_name == "Bo", "a saved character plays as it is, at its own level")
	arena.pick_rival(arena.CATALOG.presets.size() - 1)
	_check(arena.rival_name() == arena.CATALOG.presets[arena.CATALOG.presets.size() - 1].display_name, "the presets stay first")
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
	# A second player on the keyboard's arrows: no second gamepad needed.
	arena.show_menu()
	arena.pads_provider = func() -> Array: return []
	arena.set_p2_keyboard(true)
	_check(arena._controllers() == [InputBindings.KEYBOARD_CONTROLLER, InputBindings.SECOND_KEYBOARD_CONTROLLER], "the keyboard holds both players")
	arena.pick_rival(arena.CATALOG.presets.size())
	arena.start_duel()
	_check(arena._fighting and arena._p2.controller == InputBindings.KEYBOARD_CONTROLLER
			and arena._p2.binding(InputBindings.Device.KEYBOARD, "move_up") == ["k:%d" % KEY_UP]
			and arena._p1.binding(InputBindings.Device.KEYBOARD, "move_up") != arena._p2.binding(InputBindings.Device.KEYBOARD, "move_up"),
			"player 2 reads the arrows, player 1 keeps their own keys")
	_check(arena.sim.fighters[1].stats.level == 5 or arena.sim.fighters[1].stats.level == 12, "a saved character is player 2")
	arena.pads_provider = func() -> Array: return [7]
	_check(arena._controllers() == [7, InputBindings.SECOND_KEYBOARD_CONTROLLER], "with a gamepad, player 1 takes it and player 2 the arrows")
	var keys := {}
	for action in InputBindings.SECOND_KEYBOARD:
		for code in InputBindings.SECOND_KEYBOARD[action]:
			_check(not keys.has(code), "the second keyboard binds %s once" % code)
			keys[code] = true
			for first in InputBindings.DEFAULTS[InputBindings.Device.KEYBOARD].values():
				_check(code not in first or action == "step_frame", "%s is not also a first player key" % code)
	arena.set_p2_keyboard(false)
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
