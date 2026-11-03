extends SceneTree
## Headless tests for the Skill quests and the Skill book (skill rework 2 step
## 4, docs/design/skill-rework.md sections 4, 5 and 11; SkillQuests,
## SuperTally's counters, the Armory's book tab). Run with:
##   godot --headless --path . --script res://tests/test_skill_quests.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const POOLS := "res://data/skill_pools.json"
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_SAVE := "user://test_skill_quests.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_learning()
	_test_tally()
	_test_book.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _failures.is_empty():
		print("test_skill_quests: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## Every pool Skill past the fixed kit is in exactly one theme of its
## archetype, and the counts grow along each theme.
func _test_data() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	for arch in ARCHETYPES.archetypes:
		var themes := SkillQuests.themes(arch.id)
		_check(not themes.is_empty(), "%s has Skill quests" % arch.id)
		var seen := {}
		for t in themes:
			var last := 0
			for step in t.steps:
				# A Boss trophy counts its own boss: no growing count.
				if not step.has("counter"):
					_check(int(step.count) > last, "%s %s: the counts grow" % [arch.id, t.id])
					last = int(step.count)
				_check(not seen.has(step.skill), "%s: %s is in one theme" % [arch.id, step.skill])
				seen[step.skill] = true
				_check(SkillQuests.skill_of(step) != null, "%s exists" % step.skill)
			for step in t.steps:
				_check(step.has("text") or "%d" in str(t.text), "%s %s has a quest line with its count" % [arch.id, t.id])
		var kit := arch.fixed_kit([arch.weapons[0], arch.weapons[1]])
		for kind in ["special", "super", "ultimate"]:
			for path in pools[String(arch.id)][kind]:
				var a: ActionData = load(path)
				_check(seen.has(path) or a in kit, "%s's %s is learned by a quest" % [arch.id, a.id])


func _test_learning() -> void:
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee")
	var first: Dictionary = t.steps[0]
	var a := SkillQuests.skill_of(first)
	_check(SkillQuests.learn_earned(c).is_empty(), "nothing is learned at 0")
	SkillQuests.add(c, str(t.counter), int(first.count) - 1)
	_check(SkillQuests.learn_earned(c).is_empty() and not c.knows(a), "one short teaches nothing")
	SkillQuests.add(c, str(t.counter), 1)
	var learned := SkillQuests.learn_earned(c)
	_check(learned == [a] and c.knows(a), "reaching the count teaches the theme's next Skill")
	_check(SkillQuests.next_step(c, t) == t.steps[1], "the next step moves on")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.knows(a) and SkillQuests.value(back, t) == int(first.count), "the counter and the Skill are saved")
	_check(SkillQuests.quest_text(t, first).contains(str(int(first.count))), "the quest line names its count")


func _test_tally() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	player.off_hand = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 20, 0), 4)
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 90:
		var input := SimInput.new()
		input.normal = i % 30 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("hits_melee", 0)) >= 1, "a Melee weapon's hits count for Melee (%s)" % str(tally.quest_counts))
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	_check(tally.save_into(c) and SkillQuests.value(c, SkillQuests.theme(&"barbarian", "melee")) >= 1,
		"the run's hits go into the character")


func _test_book() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var barb: ArchetypeData = ARCHETYPES.find(&"barbarian")
	var c := CharacterSheet.new()
	c.name = "Reader"
	c.start_as(barb)
	c.start_fixed_kit(barb)
	var t := SkillQuests.theme(&"barbarian", "melee")
	SkillQuests.add(c, str(t.counter), int(t.steps[0].count))
	roster.slots[0] = c
	roster.save()
	var chest: GearChest = GearChest.new()
	chest.account_path = "user://test_skill_quests_account.json"
	root.add_child(chest)
	chest.next_tab = GearChest.Tab.BOOK
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.BOOK, "the lectern opens the Armory on its Skill book")
	_check(c.knows(SkillQuests.skill_of(t.steps[0])), "opening the book teaches what the counts reached")
	var labels: Array = chest.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check(labels.any(func(s): return s.begins_with("Melee  1/")), "the Melee page lists 1 learned (%s)" % str(labels.slice(0, 8)))
	chest.close()
	chest.open(roster, 0)
	_check(chest.tab == GearChest.Tab.EQUIPMENT, "the Armory itself still opens on Equipment")
	chest.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_skill_quests_account.json"))
	_finish()
