extends SceneTree
## Headless tests for earned levels: XP raises a character's level, the
## level-up pages pick each one later (stat points, Skill offers), and the
## dungeon's end opens them. Run with:
##   godot --headless --path . --script res://tests/test_level_up.gd

const Screen := preload("res://scripts/game/characters_screen.gd")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const TEST_SAVE := "user://test_level_up.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_sheet()
	_test_screen.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _rules() -> StatRules:
	return StatRules.new()


func _test_sheet() -> void:
	var c := CharacterSheet.new()
	c.name = "Ana"
	_check(c.levels_to_pick() == 0 and c.picked() == 1, "a new character has nothing to pick")
	c.level = 8
	_check(c.levels_to_pick() == 0, "a level set directly is all picked (as before)")
	var gained := c.gain_xp(300 * 8 + 10, _rules(), XP_CONFIG)
	_check(gained == 1 and c.level == 9 and c.xp == 10, "XP raises the level")
	_check(c.levels_to_pick() == 1 and c.picked() == 8, "the new level waits to be picked")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.levels_to_pick() == 1 and back.level == 9, "a pending level is saved")
	var old := c.to_dict()
	old.erase("picked_level")
	_check(CharacterSheet.from_dict(old).levels_to_pick() == 0, "a save from before earned levels has all its levels picked")
	var sent := CharacterSheet.from_code(c.to_code(), _rules())
	_check(sent != null and sent.levels_to_pick() == 0 and sent.level == 9, "a character sent as text has none pending")
	c.level = 30
	c.picked_level = 29
	c.gain_xp(100000, _rules(), XP_CONFIG)
	_check(c.level == 30 and c.xp == 0, "XP stops at the top level")


func _test_screen() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Bo"
	c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
	_check(c.gain_xp(1800, _rules(), XP_CONFIG) == 3 and c.level == 4, "1,800 XP is 3 levels")
	roster.slots[0] = c
	roster.save()
	Screen.level_up_slot = 0
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(TEST_SAVE)
	screen.rng.seed = 5
	var went := []
	screen.open_scene = func(path: String): went.append(path)
	root.add_child(screen)
	_check(Screen.level_up_slot == -1, "the request is used up")
	_check(screen._page == Screen.Page.STATS and screen._draft.level == 2,
		"the dungeon's end opens the first earned level (level 2)")
	var seen: Array[int] = []
	var guard := 0
	while guard < 200 and went.is_empty():
		guard += 1
		if screen._page == Screen.Page.STATS:
			if seen.is_empty() or seen[-1] != screen._draft.level:
				seen.append(screen._draft.level)
			while screen._points_left() > 0:
				screen._change(0, 1, true)
			screen._after_stats()
		elif screen._page == Screen.Page.OFFER:
			screen._picked(screen._offer[0] if not screen._offer.is_empty() else null)
		else:
			break
	_check(seen == [2, 3, 4], "levels 2, 3 and 4 are picked in turn (%s)" % str(seen))
	var saved: CharacterSheet = screen.roster.slots[0]
	_check(saved.level == 4 and saved.levels_to_pick() == 0 and saved.picked() == 4,
		"the character ends at level 4, all picked")
	_check(saved.spent_points() == CharacterSheet.points_at(4, screen.rules), "every stat point is spent")
	_check(went == [Screen.COURTYARD], "then back to the courtyard (%s)" % str(went))
	# Not from the dungeon: the Kingdom's slots, with a Level up button while levels wait.
	saved.gain_xp(1200, _rules(), XP_CONFIG)
	screen.roster.save()
	screen.queue_free()
	var plain: Control = Screen.new()
	plain.roster = CharacterRoster.new(TEST_SAVE)
	root.add_child(plain)
	_check(plain._page == Screen.Page.SLOTS, "without a request the slots show")
	var texts: Array = plain._body.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check("Level up (1)" in texts, "a slot with a level waiting has a Level up button")
	plain.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if _failures.is_empty():
		print("test_level_up: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
