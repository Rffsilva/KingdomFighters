extends SceneTree
## Headless tests for the race and boss Skills (skill rework 2 steps 5b and
## 5c: tools/gen_trophy_skills.gd, the race themes and the Boss trophies in
## SkillQuests, SuperTally's kill counters). Run with:
##   godot --headless --path . --script res://tests/test_trophy_skills.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")
const BOMB_KING: UnitData = preload("res://data/units/goblin_bomb_king.tres")
const BOMB_LOB: ActionData = preload("res://data/specials/trophies/bomb_lob_skill.tres")
const SKULL_CRUSHER: ActionData = preload("res://data/specials/trophies/skull_crusher_skill.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_data()
	_test_learning()
	_test_tally()
	_test_cast()
	if _failures.is_empty():
		print("test_trophy_skills: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every boss has a trophy, every race a theme of 2, all of them in the catalog,
## Neutral and open to any build; every archetype sees the same ones.
func _test_data() -> void:
	var themes := SkillQuests.themes(&"wizard")
	var bosses := {}
	var races := 0
	for t in themes:
		if t.family == "Race":
			races += 1
			_check(t.steps.size() == 3, "%s teaches a Special, a Super and a 3-bar Super" % t.name)
			var big := SkillQuests.skill_of(t.steps[2])
			_check(big != null and big.super_cost == 3 and big.cancels_anything, "%s's third is a 3-bar big Super" % t.name)
		if t.id == "bosses":
			for step in t.steps:
				bosses[str(step.counter)] = true
				_check(int(step.count) == 1 and str(step.text).begins_with("Defeat "), "a trophy is one win (%s)" % step.text)
	_check(races == 6, "a theme per race (%d)" % races)
	var deeds := themes.filter(func(t): return t.family == "Deed" and str(t.id).begins_with("deed_"))
	_check(deeds.size() == 3, "three deeds: Perfect parries, Survivor minutes, Duel Pit wins (%d)" % deeds.size())
	for f in DirAccess.get_files_at("res://data/units"):
		var u := load("res://data/units/" + f) as UnitData
		if u != null and u.category == UnitData.Category.BOSS:
			_check(bosses.has("boss_" + String(u.id)), "%s has a trophy" % u.id)
	var all: Array = CATALOG.specials + CATALOG.supers
	for t in themes:
		if t.family != "Race" and t.id != "bosses":
			continue
		for step in t.steps:
			var a := SkillQuests.skill_of(step)
			_check(a != null and a in all, "%s is in the catalog" % step.skill)
			if a:
				_check(not a.has_requirements() and a.required_class == ActionData.WeaponClass.NONE and a.own_scaling != null,
					"%s is Neutral, needs no stats and scales with any build" % a.id)
				_check(not a.telegraphed and a.startup <= 18, "%s is at a player's pace" % a.id)
	_check(SkillQuests.themes(&"barbarian").filter(func(t): return t.family == "Race").size() == 6, "every archetype has them")


func _test_learning() -> void:
	var c := CharacterSheet.new()
	c.archetype = &"barbarian"
	SkillQuests.learn_earned(c) # the ladders' stat-only first Skills come first
	SkillQuests.add(c, "kills_goblin", 99)
	_check(SkillQuests.learn_earned(c).is_empty(), "99 goblins teach nothing yet")
	SkillQuests.add(c, "kills_goblin", 1)
	var learned := SkillQuests.learn_earned(c)
	_check(learned == [SKULL_CRUSHER], "100 goblins teach the goblin Special (%s)" % str(learned.map(func(a): return a.id)))
	SkillQuests.add(c, "boss_goblin_bomb_king", 1)
	learned = SkillQuests.learn_earned(c)
	_check(learned == [BOMB_LOB], "beating the Bomb King teaches Bomb Lob, and only it (%s)" % str(learned.map(func(a): return a.id)))
	var t := SkillQuests.theme(&"barbarian", "bosses")
	_check(SkillQuests.quest_text(t, t.steps[0]).begins_with("Defeat "), "a trophy's quest names its boss")


func _test_tally() -> void:
	var player: FighterStats = BASE.duplicate()
	player.weapon = load("res://data/weapons/war_hammer/war_hammer.tres")
	player.off_hand = null
	var boss: FighterStats = DUMMY.duplicate()
	boss.ai_attack_interval = 0
	boss.race = GOBLIN
	boss.unit = BOMB_KING
	boss.team = 1
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(boss, Vector2i(player.body_radius + boss.body_radius + 20, 0), 4)
	sim.fighters[1].health_milli = 1000
	var tally := SuperTally.new()
	tally.enabled = true
	for i in 90:
		var input := SimInput.new()
		input.normal = i % 30 == 0
		sim.step([input, SimInput.new()])
		tally.observe(sim, 0, sim.events)
	_check(int(tally.quest_counts.get("kills_goblin", 0)) == 1, "a goblin defeated counts for the Goblins (%s)" % str(tally.quest_counts))
	_check(int(tally.quest_counts.get("boss_goblin_bomb_king", 0)) == 1, "and a boss for its trophy")


func _test_cast() -> void:
	var player: FighterStats = BASE.duplicate()
	player.specials = [BOMB_LOB]
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(160, 0), 4)
	var start := sim.fighters[1].health_milli
	for i in 120:
		var input := SimInput.new()
		input.special_1 = i == 0
		sim.step([input, SimInput.new()])
	_check(sim.fighters[1].health_milli < start, "a player throws Bomb Lob and it hurts")
