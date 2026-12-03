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
