extends SceneTree
## Headless test of the Skill tree screen (trinity step 6b): a tile for every node, a press spends a
## point, the budget shows inactive nodes, Reset gives the points back, Back and Start close it, and
## the Skill book stand opens it. Run with:
##   godot --headless --path . --script res://tests/test_skill_tree_screen.gd

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const SkillStand := preload("res://scripts/game/skill_stand.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	var skill: ActionData = load(pools.wizard.special[0])
	var hero := CharacterSheet.new()
	hero.name = "Tester"
	hero.start_as(ARCHETYPES.archetypes[0])
	hero.specials.append(skill)
	hero.add_skill_xp(skill.resource_path, SkillUpgrades.xp_at(9))
	var roster := CharacterRoster.new("user://test_tree_roster.json")
	roster.slots[0] = hero
	var fighter := hero.fighter_stats(FighterStats.new())
	fighter.strength = 8
	fighter.intelligence = 8
	fighter.dexterity = 8
	fighter.spirit = 8
	fighter.specials = [skill] as Array[ActionData]
	var screen := SkillTreeScreen.new()
	root.add_child(screen)
	screen.open(hero, roster, skill, fighter)
	await process_frame
	await process_frame
	var nodes := SkillUpgrades.nodes(skill)
	_check(screen._buttons.size() == nodes.size(), "a tile for every node")
	_check(screen._buttons.values().all(func(b: Button): return b.focus_mode != Control.FOCUS_NONE and b.custom_minimum_size.y >= 44),
		"every tile is a focusable, finger-sized button")
	_check(screen._title.text.contains("Lv 9"), "the Skill's level shows")
	_check(screen._points.text == "8", "its 8 points show")
	# A budget of 32 pays 4 nodes: the 8 points of the default path reach 4 or fewer nodes.
	var plan: Dictionary = screen._plan[skill.resource_path]
	_check(plan.all.size() == 8, "the default path fills the 8 points")
	# A press on a root spends a point and keeps the order.
	var root_id: String = SkillUpgrades.choices(skill, [])[0]
	screen._on_node(root_id)
	_check(hero.upgrade_picks(skill) == [root_id] and hero.points_left(skill) == 7, "a press spends a point")
	_check(roster.slots[0] == hero, "and the roster keeps it")
	# A press on a node deep in the tree spends the points above it too.
	var deep: String = str(nodes[-1].id)
	screen._on_node(deep)
	_check(hero.upgrade_picks(skill).size() > 1 and SkillUpgrades.valid(skill, hero.upgrade_picks(skill)), "a deep node takes its parents")
	# Reset is free.
	screen._on_reset()
	_check(hero.upgrade_picks(skill).is_empty() and hero.points_left(skill) == 8, "Reset gives the points back")
	# Not enough points: refused with a message.
	var poor := CharacterSheet.new()
	poor.specials.append(skill)
	screen.sheet = poor
	screen._refresh()
	screen._on_node(root_id)
	_check(poor.upgrade_picks(skill).is_empty() and screen._say.text != "", "no point, no spend, and it says so")
	screen.sheet = hero
	# A Cleric tree: the capstones are a last row with their style chips.
	var cleric: ActionData = load("res://data/specials/mending_light.tres")
	var cap_sheet := CharacterSheet.new()
	cap_sheet.archetype = &"cleric"
	cap_sheet.specials.append(cleric)
	cap_sheet.add_skill_xp(cleric.resource_path, SkillUpgrades.xp_at(4))
	var cap_screen := SkillTreeScreen.new()
	root.add_child(cap_screen)
	cap_screen.open(cap_sheet, roster, cleric, fighter)
	await process_frame
	await process_frame
	var caps := SkillUpgrades.capstones(cleric)
	_check(cap_screen._buttons.size() == 7, "a tile for the 4 plain nodes and the 3 capstones")
	var cap_btn: Button = cap_screen._buttons[str(caps[0].id)]
	_check(cap_btn.text.contains("6 points needed") and cap_btn.modulate.a < 1.0, "a locked capstone says how many points it needs")
	_check(cap_btn.get_parent() is VBoxContainer and cap_btn.get_parent().get_child_count() == 2, "each capstone has a style chip")
	_check(cap_btn.focus_mode != Control.FOCUS_NONE and cap_btn.custom_minimum_size.y >= 44, "a capstone is a focusable, finger-sized button")
	cap_screen._on_node(str(caps[0].id))
	_check(cap_sheet.upgrade_picks(cleric).is_empty() and cap_screen._say.text.contains("6 points"), "a locked capstone refuses and says why")
	cap_sheet.add_skill_xp(cleric.resource_path, SkillUpgrades.xp_at(10))
	cap_screen._refresh()
	await process_frame
	cap_screen._on_node(str(caps[1].id))
	_check(SkillUpgrades.rank_of(cap_sheet.upgrade_picks(cleric), str(caps[1].id)) == 1, "a press on a capstone takes it")
	await process_frame
	_check((cap_screen._buttons[str(caps[0].id)] as Button).modulate.a < 0.5, "the two not chosen are dimmed")
	cap_screen._on_node(str(caps[0].id))
	_check(SkillUpgrades.rank_of(cap_sheet.upgrade_picks(cleric), str(caps[0].id)) == 0, "a second capstone is refused")
	cap_screen._on_reset()
	await process_frame
	_check(cap_sheet.upgrade_picks(cleric).is_empty() and (cap_screen._buttons[str(caps[0].id)] as Button).modulate.a >= 0.8, "Reset frees the choice")
	var cap_default := SkillUpgrades.default_capstone(cleric)
	_check((cap_screen._buttons[cap_default] as Button).text.contains("Default"), "after a reset the default capstone is on and says so")
	var other_cap: String = str(caps.filter(func(n): return str(n.id) != cap_default)[0].id)
	cap_screen._on_node(other_cap)
	_check(SkillUpgrades.rank_of(cap_sheet.upgrade_picks(cleric), other_cap) == 1
		and cap_default not in SkillUpgrades.effective(cleric, cap_sheet.upgrade_picks(cleric), 10), "another capstone can be taken over the default")
	cap_screen._close()
	await process_frame
	# Back closes it and says so.
	var closed := [false]
	screen.closed.connect(func(): closed[0] = true)
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	screen._input(back)
	_check(closed[0], "Back closes the screen")
	await process_frame
	# The Skill book stand opens it.
	var chest := SkillStand.new()
	chest.set("account_path", "user://test_tree_account.json")
	root.add_child(chest)
	chest.open(roster, 0)
	var opened: SkillTreeScreen = chest.open_tree(skill, fighter)
	await process_frame
	_check(opened != null and opened.skill == skill and chest.is_ancestor_of(opened), "the Skill book stand opens the tree of a Skill")
	opened._close()
	await process_frame
	if _failures.is_empty():
		print("test_skill_tree_screen: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
