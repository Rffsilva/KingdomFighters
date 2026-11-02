extends SceneTree
## Headless tests for earned levels: XP raises a character's level, the
## level-up pages pick each one later (stat points, Skill offers) at the
## Trainer, who also resets stat points. Run with:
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
	# Skill picks: a Special per 3 levels, a Super per 5, an Ultimate per 10, owed apart from stats.
	var r := _rules()
	var d := CharacterSheet.new()
	d.level = 30
	_check(d.skill_picks_owed(CharacterSheet.Kind.SPECIAL, r) == 10 and d.skill_picks_owed(CharacterSheet.Kind.SUPER, r) == 6
		and d.skill_picks_owed(CharacterSheet.Kind.ULTIMATE, r) == 3, "level 30 owes 10 Specials, 6 Supers, 3 Ultimates")
	d.skill_picks = [10, 6, 3]
	_check(not d.has_pending(r), "nothing owed once every pick is taken")
	d.level = 12
	d.clamp_picks(r)
	_check(d.skill_picks == [4, 2, 1], "lowering the level clamps the picks taken (%s)" % str(d.skill_picks))
	# An old save (no skill_picks) has the picks up to its picked level handled.
	var legacy := CharacterSheet.new()
	legacy.level = 12
	legacy.picked_level = 6
	var old_save := legacy.to_dict()
	old_save.erase("skill_picks")
	var migrated := CharacterSheet.from_dict(old_save)
	_check(migrated.skill_picks == [2, 1, 0], "an old save keeps the picks up to level 6 (%s)" % str(migrated.skill_picks))
	_check(migrated.skill_picks_owed(CharacterSheet.Kind.SPECIAL, r) == 2 and migrated.skill_picks_owed(CharacterSheet.Kind.SUPER, r) == 1
		and migrated.skill_picks_owed(CharacterSheet.Kind.ULTIMATE, r) == 1, "and owes the rest (levels 7 to 12)")
	_check(CharacterSheet.from_dict(migrated.to_dict()).skill_picks == [2, 1, 0], "the counts are saved")
	var settled := CharacterSheet.new()
	settled.level = 9
	var settled_old := settled.to_dict()
	settled_old.erase("skill_picks")
	_check(not CharacterSheet.from_dict(settled_old).has_pending(r), "an old character with every level picked owes nothing")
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
	Screen.trainer_slot = 0
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new(TEST_SAVE)
	screen.rng.seed = 5
	var went := []
	screen.open_scene = func(path: String): went.append(path)
	root.add_child(screen)
	_check(Screen.trainer_slot == -1, "the request is used up")
	_check(screen._page == Screen.Page.TRAINER, "the courtyard's Trainer opens his page")
	var texts: Array = screen.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check("Level stats: 18 points   (6 per level)" in texts, "Level stats shows 18 points and the rate (%s)" % str(texts))
	_check("Level specials: 1 pick   (1 every 3 levels)" in texts, "Level specials shows 1 pick and its rate")
	_check("Level supers: 0 picks   (1 every 5 levels)" in texts and "Level ultimates: 0 picks   (1 every 10 levels)" in texts,
		"Level supers and ultimates show 0 and their rates")
	_check("Reset points" in texts and texts.any(func(t): return t.begins_with("Leave")), "Reset points and Leave are there")
	var disabled: Array = screen._body.find_children("*", "Button", true, false).filter(func(b: Button): return b.disabled).map(func(b: Button): return b.text)
	_check(disabled.size() == 2, "the buttons with nothing owed are disabled (%s)" % str(disabled))
	var leave: Button = screen._footer.find_children("*", "Button", true, false)[0]
	_check(leave.text.begins_with("Leave"), "Leave sits in the footer, outside the scrolling page")
	screen._start_stats(0)
	_check(screen._page == Screen.Page.STATS and screen._draft.level == 4, "Level stats opens the stat page at the earned level")
	_check(screen._points_left() == 18, "all 18 earned points are to spend")
	_check(screen._footer.find_children("*", "Button", true, false).any(func(b: Button): return b.text == "Confirm points"),
		"Confirm sits in the footer")
	# The stat page shows the Character panel; each point shows its change.
	_check(screen._side.visible and not screen._side_body.find_children("*", "CharacterStatsPanel", true, false).is_empty(),
		"the stat page shows the Character panel on the right")
	screen._change(0, 1, true)
	var shown: Array = screen._side_body.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
	_check(shown.any(func(t): return t.begins_with("+")), "a point added shows what it changes (%s)" % str(shown.slice(0, 12)))
	screen._change(0, -1, false)
	# The Health stat is a row of the grid and a point can be spent on it.
	var health_row: int = CharacterSheet.STAT_KEYS.find(&"vitality")
	var row_labels: Array = screen._body.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
	_check(health_row == 6 and "Health" in row_labels, "the level-up page lists Health (%s)" % str(row_labels.slice(0, 12)))
	screen._change(health_row, 1, true)
	_check(screen._draft.stats[health_row] == 1 and screen._added[health_row] == 1, "a point can go into Health")
	screen._change(health_row, -1, false)
	screen._show_help(Screen.Page.STATS)
	var help: RichTextLabel = screen._body.find_children("*", "RichTextLabel", true, false)[0]
	_check(screen._page == Screen.Page.HELP and help.text.contains("Strength") and help.text.contains("Carry Weight"),
		"Help on the stat page explains each stat")
	screen._help_back.call()
	_check(screen._page == Screen.Page.STATS, "Back from Help returns to the stat page")
	# Stopping halfway saves nothing.
	screen._change(0, 1, true)
	screen._stop_level()
	_check(screen._page == Screen.Page.TRAINER and screen.roster.slots[0].spent_points() == CharacterSheet.points_at(1, _rules()),
		"stopping the stat page saves nothing")
	screen._start_stats(0)
	while screen._points_left() > 0:
		screen._change(0, 1, true)
	screen._finish_stats()
	var saved: CharacterSheet = screen.roster.slots[0]
	_check(saved.level == 4 and saved.levels_to_pick() == 0 and saved.picked() == 4, "the stat points are all spent, the level stays")
	_check(saved.spent_points() == CharacterSheet.points_at(4, screen.rules), "every stat point is spent")
	_check(screen._page == Screen.Page.TRAINER and went.is_empty(), "back at the Trainer, not yet in the courtyard")
	_check(saved.skill_picks_owed(CharacterSheet.Kind.SPECIAL, _rules()) == 1, "the Special pick still waits")
	# Level specials: the offer, its help, then the pick.
	screen._start_pick(0, CharacterSheet.Kind.SPECIAL)
	_check(screen._page == Screen.Page.OFFER, "Level specials opens the Special offer")
	var kind_name: String = screen._side_title.text
	_check(kind_name.begins_with("Your ") and kind_name != "Your Skills", "the offer's side lists only its own kind (%s)" % kind_name)
	screen._show_help(Screen.Page.OFFER, CharacterSheet.Kind.SPECIAL)
	var h: RichTextLabel = screen._body.find_children("*", "RichTextLabel", true, false)[0]
	_check(screen._page == Screen.Page.HELP and h.text.contains("Purposes"), "Help on a Skill pick explains the options and purposes")
	screen._help_back.call()
	screen._picked(screen._offer[0])
	saved = screen.roster.slots[0]
	_check(saved.skill_picks[0] == 1 and saved.skill_picks_owed(CharacterSheet.Kind.SPECIAL, _rules()) == 0, "the pick is counted")
	_check(saved.learned(CharacterSheet.Kind.SPECIAL).size() + saved.upgrades.size() >= 1, "a Skill was learned or upgraded")
	_check(screen._page == Screen.Page.TRAINER, "back at the Trainer after the pick")
	# Nothing owed: the pick does nothing.
	screen._start_pick(0, CharacterSheet.Kind.SUPER)
	_check(screen._page == Screen.Page.TRAINER, "a kind with nothing owed stays at the Trainer")
	# Stopping an offer halfway keeps the owed pick.
	saved.gain_xp(1200, _rules(), XP_CONFIG)
	screen.roster.save()
	_check(saved.level == 5 and saved.stat_points_owed(_rules()) == 6, "a new level brings 6 stat points")
	# Reset points: every stat point is taken back and respent, the Skills stay.
	var skills_before := saved.learned(CharacterSheet.Kind.SPECIAL).size() + saved.learned(CharacterSheet.Kind.SUPER).size() \
		+ saved.learned(CharacterSheet.Kind.ULTIMATE).size()
	var level_before := saved.level
	var xp_before := saved.xp
	screen._start_respend(0)
	_check(screen._page == Screen.Page.STATS and screen._respend and screen._draft.spent_points() == 0,
		"Reset points opens the stat page with every point to spend")
	_check(screen._points_left() == CharacterSheet.points_at(4, screen.rules), "all the points of the picked levels (not the waiting one) are free")
	_check(screen.roster.slots[0].spent_points() == CharacterSheet.points_at(4, screen.rules), "nothing changes until it is confirmed")
	screen._change(2, 1, true)
	screen._stop_level()
	_check(screen.roster.slots[0].spent_points() == CharacterSheet.points_at(4, screen.rules) and screen._page == Screen.Page.TRAINER,
		"stopping a reset keeps the old points")
	screen._start_respend(0)
	var confirm: Button = screen._footer.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == "Confirm points")[0]
	_check(confirm.disabled, "Confirm waits until every point is spent")
	var want := [0, 0, 0, 0, 0, 0, 0]
	while screen._points_left() > 0:
		screen._change(3, 1, true)
		want[3] += 1
	screen._finish_respend()
	var after := CharacterRoster.new(TEST_SAVE)
	after.load_saved()
	var c2: CharacterSheet = after.slots[0]
	_check(str(c2.stats) == str(want), "the respent points are saved (%s)" % str(c2.stats))
	_check(c2.level == level_before and c2.xp == xp_before and c2.levels_to_pick() == 1, "level, XP and the waiting level are untouched")
	var skills_after := c2.learned(CharacterSheet.Kind.SPECIAL).size() + c2.learned(CharacterSheet.Kind.SUPER).size() \
		+ c2.learned(CharacterSheet.Kind.ULTIMATE).size()
	_check(skills_after == skills_before and skills_before > 0, "the Skills are kept (%d)" % skills_after)
	_check(screen._page == Screen.Page.TRAINER, "back at the Trainer after a reset")
	# The Combat options are a Trainer page since 2026-11-02 (the Combat Master's menu moved here).
	var texts2: Array = screen._body.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check("Combat options" in texts2, "the Trainer has a Combat options button")
	screen._show_combat_options()
	_check(screen._page == Screen.Page.COMBAT and screen.combat_page != null, "Combat options opens its page")
	_check(screen.combat_page.preset_buttons.size() == AutoFlags.PRESETS.size(), "the page has a button per preset")
	screen._show_trainer(0)
	_check(screen._page == Screen.Page.TRAINER, "back from Combat options to the Trainer")
	screen._leave_trainer()
	_check(went == [Screen.COURTYARD], "Leave goes back to the courtyard (%s)" % str(went))
	# Not from the Trainer: the Kingdom's slots have no Level up button.
	screen.queue_free()
	var plain: Control = Screen.new()
	plain.roster = CharacterRoster.new(TEST_SAVE)
	root.add_child(plain)
	_check(plain._page == Screen.Page.SLOTS, "without a request the slots show")
	var slot_texts: Array = plain._body.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(slot_texts.filter(func(t): return t.begins_with("Level up")).is_empty(), "the slots no longer have a Level up button")
	plain.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	if _failures.is_empty():
		print("test_level_up: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
