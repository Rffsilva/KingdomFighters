extends SceneTree
## Headless tests for races and unit types: the multipliers, the budget that
## keeps races in check, what a Grunt, Champion or Elite can do. Run with:
##   godot --headless --path . --script res://tests/test_races.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")
const SPEAR: WeaponData = preload("res://data/weapons/spear/spear.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const BARBARIAN: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
const HUMAN: RaceData = preload("res://data/races/human.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")
const SKELETON: RaceData = preload("res://data/races/skeleton.tres")
const ORC: RaceData = preload("res://data/races/orc.tres")
const TROLL: RaceData = preload("res://data/races/troll.tres")
const DEMON: RaceData = preload("res://data/races/demon.tres")
const DRAGONKIN: RaceData = preload("res://data/races/dragonkin.tres")
const BUDGET: RaceBudget = preload("res://data/races/budget.tres")
const FIGHTER: UnitData = preload("res://data/units/fighter.tres")
const GRUNT: UnitData = preload("res://data/units/grunt.tres")
const CHAMPION: UnitData = preload("res://data/units/champion.tres")
const ELITE: UnitData = preload("res://data/units/elite.tres")
const LOOKS: RaceLooks = preload("res://art/style/races.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

var _failures: Array[String] = []
var _rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_humans_are_the_frame_of_reference()
	_test_every_race_is_in_budget()
	_test_budget_rejects_unbalanced_races()
	_test_goblin_chart()
	_test_skeleton_chart()
	_test_units_stack_inside_the_race()
	_test_resources()
	_test_damage()
	_test_speed()
	_test_dodge_passive()
	_test_reach_follows_size()
	_test_humans_keep_their_reach()
	_test_grunt_limits()
	_test_champion_limits()
	_test_elite_limits()
	_test_poise_by_unit()
	_test_soldiers_have_no_mana_or_gauge()
	_test_spirit_scales_the_gauge()
	_test_ai_soldiers_stay_in_their_limits()
	_test_determinism()
	_test_race_looks()
	_test_soldier_gear()
	_test_grunt_archers()
	_test_soldier_weapons_follow_the_weapon_rules()
	_test_soldier_damage_scales_linearly_with_level()
	_test_skeleton_gear()
	_test_bones_rise_after_5_seconds()
	_test_a_hit_breaks_the_bones()
	_test_only_some_races_leave_bones()
	_test_projectiles_break_bones()
	_test_training_dummy_skeleton()
	_test_a_pack_attacks_two_at_a_time()
	_test_soldier_swings_wind_up_slowly()
	_test_late_races()
	_test_orc_bloodrage()
	_test_troll_regeneration()
	_test_demon_searing_touch()
	_test_dragon_scales()
	if _failures.is_empty():
		print("test_races: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _input(button := "", dir := Facing.NONE) -> SimInput:
	var input := SimInput.new()
	input.move_dir = dir
	match button:
		"light": input.normal = true
		"medium": input.medium_attack = true
		"heavy": input.unique = true
		"defense":
			input.defense = true
			input.defense_held = true
		"dodge": input.dodge = true
		"x": input.special_1 = true
		"s1": input.super_move = true
		"ult": input.super_move = true
	return input


## A fighter with Fists of race `r` and unit `u`, at (0, 0) facing east, and a
## no-AI dummy `gap` px (edge to edge) to the east.
func _sim(r: RaceData, u: UnitData, gap := 20, dummy: FighterStats = null) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	var player: FighterStats = PLAYER.with_race(r, u)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var target: FighterStats = dummy if dummy else DUMMY.duplicate()
	target.ai_attack_interval = 0
	sim.add_fighter(target, Vector2i(player.radius() + target.radius() + gap, 0), 4)
	return sim


func _run(sim: CombatSim, ticks: int, schedule := {}) -> void:
	for _i in ticks:
		var inputs: Array[SimInput] = []
		var step: Array = schedule.get(sim.tick, [])
		for k in step.size():
			inputs.append(step[k])
		sim.step(inputs)


## The ids of the actions fighter `i` started during `ticks` ticks.
func _actions_seen(sim: CombatSim, i: int, ticks: int, schedule := {}) -> Array[StringName]:
	var seen: Array[StringName] = []
	for _t in ticks:
		_run(sim, 1, schedule)
		var f := sim.fighters[i]
		if f.status == FighterState.Status.ACTION and not seen.has(f.action.id):
			seen.append(f.action.id)
	return seen


func _test_humans_are_the_frame_of_reference() -> void:
	for key in RaceData.STATS:
		_check(HUMAN.percent_of(key) == 100, "humans are 100%% in %s" % key)
	_check(BUDGET.net(HUMAN) == 0, "humans' net is 0")
	_check(BUDGET.problems(HUMAN).is_empty(), "humans are in budget: %s" % [BUDGET.problems(HUMAN)])
	# No race, a human, and the Fighter unit all mean the same fighter.
	var plain := FighterState.new(PLAYER, _rules)
	for pair in [[HUMAN, null], [null, FIGHTER], [HUMAN, FIGHTER]]:
		var f := FighterState.new(PLAYER.with_race(pair[0], pair[1]), _rules)
		_check(f.max_health() == plain.max_health() and f.max_mana() == plain.max_mana()
			and f.max_stamina() == plain.max_stamina() and f.stats.radius() == plain.stats.radius()
			and f.stats.size_percent() == 100 and f.stats.damage_percent() == 100
			and f.stats.speed_percent() == 100, "%s / %s is the plain fighter" % pair)


func _test_every_race_is_in_budget() -> void:
	var dir := DirAccess.open("res://data/races")
	var count := 0
	for file in dir.get_files():
		if not file.ends_with(".tres") or file == "budget.tres":
			continue
		var race: RaceData = load("res://data/races/" + file)
		count += 1
		_check(BUDGET.problems(race).is_empty(), "%s is in budget: %s" % [file, BUDGET.problems(race)])
	_check(count >= 2, "the races folder holds the humans and the goblins")
	for u in [GRUNT, CHAMPION, ELITE, FIGHTER]:
		# A unit with no Mana can't use Skills (they cost it).
		_check(u.has_mana or not u.uses_skills, "%s: no Mana, no Skills" % u.id)


func _test_budget_rejects_unbalanced_races() -> void:
	var strong: RaceData = HUMAN.duplicate()
	strong.id = &"strong"
	strong.passive_name = "x"
	strong.damage_percent = 120
	_check(not BUDGET.problems(strong).is_empty(), "a benefit with no con is out of budget")
	strong.health_percent = 99
	_check(BUDGET.problems(strong).size() == 1, "one tiny con still leaves the net too high")
	strong.health_percent = 70
	strong.recharge_percent = 70
	strong.damage_percent = 130
	_check(BUDGET.problems(strong).is_empty(), "benefits offset by cons are in budget: %s" % [BUDGET.problems(strong)])
	strong.damage_percent = 10
	_check(not BUDGET.problems(strong).is_empty(), "a stat under the floor is flagged")
	var nameless: RaceData = GOBLIN.duplicate()
	nameless.passive_name = ""
	_check(not BUDGET.problems(nameless).is_empty(), "a race needs a passive")
	var weak: RaceData = HUMAN.duplicate()
	weak.id = &"weak"
	weak.passive_name = "x"
	weak.damage_percent = 60
	_check(not BUDGET.problems(weak).is_empty(), "a race far under the humans is out of budget too")


func _test_goblin_chart() -> void:
	# The document's example: faster, smaller, less damage, less Spirit,
	# more Mana, the same Carry Weight.
	_check(GOBLIN.speed_percent > 100 and GOBLIN.size_percent < 100, "goblins are faster and smaller")
	_check(GOBLIN.damage_percent < 100 and GOBLIN.spirit_percent < 100, "goblins deal less and have less Spirit")
	_check(GOBLIN.recharge_percent > 100 and GOBLIN.carry_weight_percent == 100, "goblins have more Mana, the same Carry Weight")
	_check(GOBLIN.dodge_distance_percent == 120, "goblins' dash is 20% faster")


func _test_skeleton_chart() -> void:
	# Brittle and short of Mana and Spirit, but tireless, hard hitting and strong.
	_check(SKELETON.health_percent < 100 and SKELETON.recharge_percent < 100 and SKELETON.spirit_percent < 100,
		"skeletons have less Health, Mana and Spirit")
	_check(SKELETON.stamina_percent > 100 and SKELETON.damage_percent > 100 and SKELETON.carry_weight_percent > 100,
		"skeletons have more Stamina, Damage and Carry Weight")
	_check(SKELETON.speed_percent == 100 and SKELETON.size_percent == 100, "and a human's speed and size")
	_check(SKELETON.revive_ticks == 5 * 60, "the bones come back after 5 seconds")
	_check(HUMAN.revive_ticks == 0 and GOBLIN.revive_ticks == 0, "other races stay down")


func _test_units_stack_inside_the_race() -> void:
	var elite_human := PLAYER.with_race(HUMAN, ELITE)
	_check(elite_human.size_percent() == 130, "an Elite human is 1.3 times human size")
	var elite_goblin := PLAYER.with_race(GOBLIN, ELITE)
	_check(elite_goblin.size_percent() == GOBLIN.size_percent * ELITE.size_percent / 100,
		"an Elite goblin is 1.3 times goblin size (%d)" % elite_goblin.size_percent())
	_check(PLAYER.with_race(HUMAN, GRUNT).size_percent() == 85, "a Grunt is 15% smaller")
	_check(PLAYER.with_race(HUMAN, CHAMPION).size_percent() == 115, "a Champion is 15% larger")
	_check(PLAYER.with_race(HUMAN, ELITE).speed_percent() == 70, "an Elite is 30% slower")
	_check(PLAYER.with_race(HUMAN, GRUNT).speed_percent() > PLAYER.with_race(HUMAN, CHAMPION).speed_percent()
		and PLAYER.with_race(HUMAN, CHAMPION).speed_percent() > elite_human.speed_percent(), "Grunts are the fastest, Elites the slowest")
	_check(PLAYER.with_race(GOBLIN, GRUNT).speed_percent() == GOBLIN.speed_percent * GRUNT.speed_percent / 100, "speed stacks")
	_check(elite_human.radius() == PLAYER.body_radius * 130 / 100, "the body radius follows the size")


func _test_resources() -> void:
	var human := FighterState.new(PLAYER, _rules)
	var goblin := FighterState.new(PLAYER.with_race(GOBLIN, null), _rules)
	_check(goblin.max_health() == human.max_health() * GOBLIN.health_percent / 100, "goblin Health")
	_check(goblin.max_mana() == human.max_mana() * GOBLIN.recharge_percent / 100, "goblin Mana")
	_check(absi(_rules.mana_regen_milli_per_second(goblin.stats)
		- _rules.mana_regen_milli_per_second(human.stats) * GOBLIN.recharge_percent / 100) <= 40, "goblin Mana regen")
	_check(goblin.max_stamina() == human.max_stamina(), "goblins have a human's Stamina")
	_check(_rules.carry_capacity(goblin.stats) == _rules.carry_capacity(human.stats), "goblins carry as much as humans")
	var big := FighterState.new(PLAYER.with_race(HUMAN, ELITE), _rules)
	_check(big.max_health() == human.max_health() * 3, "an Elite has a big Health pool")
	var grunt := FighterState.new(PLAYER.with_race(HUMAN, GRUNT), _rules)
	_check(grunt.max_health() == human.max_health() / 2, "a Grunt has half the Health")
	# Stamina and Carry Weight scale too.
	var hardy: RaceData = HUMAN.duplicate()
	hardy.stamina_percent = 150
	hardy.carry_weight_percent = 50
	var f := FighterState.new(PLAYER.with_race(hardy, null), _rules)
	_check(f.max_stamina() == human.max_stamina() * 150 / 100, "the race scales Stamina")
	_check(absi(_rules.stamina_regen_milli_per_second(f.stats)
		- _rules.stamina_regen_milli_per_second(human.stats) * 150 / 100) <= 40, "and Stamina regen")
	_check(_rules.carry_capacity(f.stats) == _rules.carry_capacity(human.stats) / 2, "Carry Weight scales capacity")


func _test_damage() -> void:
	var light := FISTS.light_attack
	var human := CombatSim.new(CONFIG)
	human.add_fighter(PLAYER, Vector2i.ZERO, 0)
	var goblin := CombatSim.new(CONFIG)
	goblin.add_fighter(PLAYER.with_race(GOBLIN, null), Vector2i.ZERO, 0)
	var base := human.hit_damage_milli(human.fighters[0], light, true)
	_check(base > 0, "the human's light deals damage")
	_check(goblin.hit_damage_milli(goblin.fighters[0], light, true) == base * GOBLIN.damage_percent / 100,
		"goblins deal %d%% damage" % GOBLIN.damage_percent)
	# It shows in the hit that lands.
	var human_sim := _sim(HUMAN, null)
	var goblin_sim := _sim(GOBLIN, null)
	_run(human_sim, 20, {0: [_input("light")]})
	_run(goblin_sim, 20, {0: [_input("light")]})
	var human_lost: int = human_sim.fighters[1].stats.max_health * 1000 - human_sim.fighters[1].health_milli
	var goblin_lost: int = goblin_sim.fighters[1].stats.max_health * 1000 - goblin_sim.fighters[1].health_milli
	_check(human_lost > 0 and goblin_lost > 0 and goblin_lost < human_lost, "the goblin's hit hurts less (%d < %d)" % [goblin_lost, human_lost])


func _test_speed() -> void:
	var human := CombatSim.new(CONFIG)
	human.add_fighter(PLAYER, Vector2i.ZERO, 0)
	var goblin := CombatSim.new(CONFIG)
	goblin.add_fighter(PLAYER.with_race(GOBLIN, null), Vector2i.ZERO, 0)
	_check(goblin.move_speed_of(goblin.fighters[0]) == human.move_speed_of(human.fighters[0]) * GOBLIN.speed_percent / 100,
		"goblins walk %d%% as fast" % GOBLIN.speed_percent)
	# Attacks play faster too: the heavy is over sooner.
	var heavy := FISTS.heavy_attack
	var human_len := _ticks_until_free(_sim(HUMAN, null), heavy)
	var goblin_len := _ticks_until_free(_sim(GOBLIN, null), heavy)
	var elite_len := _ticks_until_free(_sim(HUMAN, ELITE), heavy)
	_check(goblin_len < human_len, "a goblin's heavy is over sooner (%d < %d)" % [goblin_len, human_len])
	_check(elite_len > human_len, "an Elite's heavy takes longer (%d > %d)" % [elite_len, human_len])


## Ticks from pressing the heavy until fighter 0 is free again.
func _ticks_until_free(sim: CombatSim, _a: ActionData) -> int:
	for _t in 200:
		var inputs: Array[SimInput] = [_input("heavy") if sim.tick == 0 else null]
		sim.step(inputs)
		if sim.fighters[0].status == FighterState.Status.FREE:
			return sim.tick
	return -1


func _test_dodge_passive() -> void:
	var distances := {}
	for race in [HUMAN, GOBLIN]:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER.with_race(race, null), Vector2i.ZERO, 0)
		var inputs: Array[SimInput] = [_input("dodge", 0)]
		sim.step(inputs)
		_run(sim, PLAYER.dodge.total_frames() + 2)
		distances[race.id] = sim.fighters[0].pos.x / CombatSim.UNITS_PER_PX
	_check(distances[&"human"] == PLAYER.dodge.move_distance, "the human dodge travels %d (got %d)" % [PLAYER.dodge.move_distance, distances[&"human"]])
	_check(distances[&"goblin"] == PLAYER.dodge.move_distance * 120 / 100, "the goblin dodge goes 20%% farther (got %d)" % distances[&"goblin"])


func _reaches(f: FighterState, t: FighterState, a: ActionData, sim: CombatSim, gap: int) -> bool:
	f.action = a
	f.pos = Vector2i.ZERO
	f.facing = 0
	t.pos = Vector2i(f.stats.radius() + t.stats.radius() + gap, 0) * CombatSim.UNITS_PER_PX
	return sim.hitbox_contains(f, t)


## Attack reach follows the body size (decided 2026-10-24): 90 px past the
## body for a human, 90 x size for the others.
func _test_reach_follows_size() -> void:
	for pair in [[GOBLIN, null], [HUMAN, GRUNT], [HUMAN, ELITE], [GOBLIN, ELITE]]:
		var sim := CombatSim.new(CONFIG)
		var stats: FighterStats = PLAYER.with_race(pair[0], pair[1])
		sim.add_fighter(stats, Vector2i.ZERO, 0)
		sim.add_fighter(DUMMY.duplicate(), Vector2i(300, 0), 4)
		var reach := stats.scaled(FISTS.light_attack.reach)
		_check(_reaches(sim.fighters[0], sim.fighters[1], FISTS.light_attack, sim, reach),
			"%s %s hits at its reach %d" % [pair[0].id, pair[1].id if pair[1] else "-", reach])
		_check(not _reaches(sim.fighters[0], sim.fighters[1], FISTS.light_attack, sim, reach + 2),
			"%s %s misses 2 px past it" % [pair[0].id, pair[1].id if pair[1] else "-"])
	var goblin := PLAYER.with_race(GOBLIN, null)
	var human_reach := FISTS.light_attack.reach
	_check(goblin.scaled(human_reach) < human_reach, "a goblin reaches less than a human")
	_check(PLAYER.with_race(HUMAN, ELITE).scaled(human_reach) > human_reach, "an Elite reaches farther")
	# Areas too: the circle past the body scales with the size.
	var area := ActionData.new()
	area.area_radius = 114
	var sim := CombatSim.new(CONFIG)
	var stats: FighterStats = PLAYER.with_race(HUMAN, ELITE)
	sim.add_fighter(stats, Vector2i.ZERO, 0)
	sim.add_fighter(DUMMY.duplicate(), Vector2i(300, 0), 4)
	var far := stats.scaled(114) - stats.radius()
	_check(_reaches(sim.fighters[0], sim.fighters[1], area, sim, far), "an Elite's area reaches %d px past the body" % far)
	_check(not _reaches(sim.fighters[0], sim.fighters[1], area, sim, far + 2), "and no farther")
	# The AI measures its reach the same way.
	var bolt := ActionData.new()
	bolt.reach = 90
	_check(EnemyAi.reach_of(bolt, goblin.radius(), goblin.size_percent()) == goblin.scaled(90),
		"the AI knows a goblin's reach")


func _test_humans_keep_their_reach() -> void:
	# The fixed rule (90 / 135 / 180 px) holds for humans; see test_combat_sim.
	for race in [HUMAN, null]:
		var stats: FighterStats = PLAYER.with_race(race, null)
		for a in [SPEAR.light_attack, SPEAR.medium_attack, SPEAR.heavy_attack]:
			_check(stats.scaled(a.reach) == a.reach, "a human's %s keeps its reach" % a.id)
		_check(stats.radius() == PLAYER.body_radius, "a human keeps its body")


func _test_grunt_limits() -> void:
	var sim := _sim(HUMAN, GRUNT, 10)
	var seen := _actions_seen(sim, 0, 40, {0: [_input("medium")], 12: [_input("heavy")], 24: [_input("defense")],
		30: [_input("dodge", 0)], 36: [_input("x")]})
	_check(seen.is_empty(), "a Grunt can't use the medium, heavy, defense, dodge or a Skill: %s" % [seen])
	sim = _sim(HUMAN, GRUNT, 10)
	seen = _actions_seen(sim, 0, 40, {0: [_input("light")]})
	_check(seen == [FISTS.light_attack.id], "a Grunt can use the light: %s" % [seen])
	var f := sim.fighters[0]
	_check(sim.weapon_of(f).medium_attack == null and sim.weapon_of(f).heavy_attack == null and sim.weapon_of(f).defense == null,
		"a Grunt's moveset has the light only")
	_check(f.stats.usable_dodge() == null, "a Grunt has no dodge")
	# A shield doesn't give it a block.
	var shielded: FighterStats = PLAYER.with_race(HUMAN, GRUNT)
	shielded.weapon = SPEAR
	shielded.off_hand = SHIELD
	var armed := CombatSim.new(CONFIG)
	armed.add_fighter(shielded, Vector2i.ZERO, 0)
	armed.add_fighter(DUMMY.duplicate(), Vector2i(300, 0), 4)
	_check(armed.weapon_of(armed.fighters[0]).defense == null, "a Grunt with a shield can't block")
	_check(armed.weapon_of(armed.fighters[0]).light_attack == SPEAR.light_attack, "but keeps its weapon's light")
	# The real weapon is untouched.
	_check(SHIELD.defense != null and SPEAR.medium_attack != null, "the weapon data keeps its moves")


func _test_champion_limits() -> void:
	var sim := _sim(HUMAN, CHAMPION, 10)
	var seen := _actions_seen(sim, 0, 40, {0: [_input("defense")], 20: [_input("x")]})
	_check(seen.is_empty(), "a Champion can't block or use a Skill: %s" % [seen])
	for button in ["light", "medium", "heavy"]:
		sim = _sim(HUMAN, CHAMPION, 10)
		_check(not _actions_seen(sim, 0, 40, {0: [_input(button)]}).is_empty(), "a Champion can use the %s" % button)
	sim = _sim(HUMAN, CHAMPION, 10)
	_check(not _actions_seen(sim, 0, 20, {0: [_input("dodge", 0)]}).is_empty(), "a Champion can dodge")
	# Gatling: light, light gives the medium.
	sim = _sim(HUMAN, CHAMPION, 10)
	_run(sim, 1, {0: [_input("light")]})
	var light_hit := FISTS.light_attack.startup
	_run(sim, light_hit + 1)
	_check(sim.gatling_follow_up(sim.fighters[0], FISTS.light_attack) != null or sim.fighters[0].chain_length >= 1,
		"a Champion can gatling")
	var full := _gatling_length(HUMAN, CHAMPION)
	_check(full == 3, "a Champion's light, light, light chains to the heavy (got %d)" % full)
	_check(_gatling_length(HUMAN, GRUNT) == 1, "a Grunt can't chain")
	_check(_gatling_length(HUMAN, ELITE) == 3, "an Elite chains too")


## The longest gatling chain of a fighter that mashes light at point blank.
func _gatling_length(r: RaceData, u: UnitData) -> int:
	var sim := _sim(r, u, 0)
	var best := 0
	for t in 200:
		var inputs: Array[SimInput] = [_input("light") if t % 4 == 0 else null]
		sim.step(inputs)
		best = maxi(best, sim.fighters[0].chain_length)
		if sim.fighters[1].health() < 5:
			sim.fighters[1].health_milli = sim.fighters[1].max_health() * 1000
	return best


func _test_elite_limits() -> void:
	for button in ["light", "medium", "heavy", "defense"]:
		var sim := _sim(HUMAN, ELITE, 10)
		_check(not _actions_seen(sim, 0, 40, {0: [_input(button)]}).is_empty(), "an Elite can use the %s" % button)
	var sim := _sim(HUMAN, ELITE, 10)
	_check(_actions_seen(sim, 0, 40, {0: [_input("x")]}).is_empty(), "an Elite has no Skills")


## Which attack poise makes a unit flinch: Grunt any, Champion medium+,
## Elite heavy+.
func _test_poise_by_unit() -> void:
	for pair in [[GRUNT, "light", true], [GRUNT, "heavy", true], [CHAMPION, "light", false],
			[CHAMPION, "medium", true], [ELITE, "medium", false], [ELITE, "heavy", true]]:
		var attacker: FighterStats = PLAYER.duplicate()
		attacker.weapon = SPEAR
		var sim := CombatSim.new(CONFIG)
		var target: FighterStats = DUMMY.with_race(HUMAN, pair[0])
		target.ai_attack_interval = 0
		sim.add_fighter(attacker, Vector2i.ZERO, 0)
		sim.add_fighter(target, Vector2i(attacker.radius() + target.radius() + 20, 0), 4)
		var flinched := false
		for t in 60:
			var inputs: Array[SimInput] = [_input(pair[1]) if t == 0 else null]
			sim.step(inputs)
			if sim.fighters[1].status == FighterState.Status.HITSTUN:
				flinched = true
		_check(flinched == pair[2], "a %s %s from a %s" % [pair[0].id, "flinches" if pair[2] else "holds", pair[1]])


func _test_soldiers_have_no_mana_or_gauge() -> void:
	for u in [GRUNT, CHAMPION, ELITE]:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER.with_race(HUMAN, u), Vector2i.ZERO, 0)
		var f := sim.fighters[0]
		_check(f.max_mana() == 0 and f.mana() == 0 and _rules.mana_regen_milli_per_second(f.stats) == 0,
			"%s has no Mana" % u.id)
		_check(sim.super_max_milli(f) == 0, "%s has no Super gauge" % u.id)
		f.super_milli = 5000
		_run(sim, 1)
		sim._gain_super(f, 50000, 300)
		_check(f.super_milli <= 5000, "%s gains no Super gauge" % u.id)
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i.ZERO, 0)
	_check(sim.super_max_milli(sim.fighters[0]) > 0 and sim.fighters[0].max_mana() > 0, "Fighters keep both")


func _test_spirit_scales_the_gauge() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i.ZERO, 0)
	sim.add_fighter(PLAYER.with_race(GOBLIN, null), Vector2i.ZERO, 0)
	var human := sim.super_max_milli(sim.fighters[0])
	_check(sim.super_max_milli(sim.fighters[1]) == human * GOBLIN.spirit_percent / 100, "goblins hold less Super gauge")
	sim.fighters[0].super_milli = 0
	sim.fighters[1].super_milli = 0
	sim._gain_super(sim.fighters[0], 10000, 300)
	sim._gain_super(sim.fighters[1], 10000, 300)
	_check(sim.fighters[1].super_milli == sim.fighters[0].super_milli * GOBLIN.spirit_percent / 100, "and fill it slower")


## Soldiers on the Brigand's AI fight with what they have: a Grunt only ever
## uses the light, a Champion never blocks or uses a Skill.
func _test_ai_soldiers_stay_in_their_limits() -> void:
	for pair in [[GRUNT], [CHAMPION], [ELITE]]:
		var sim := CombatSim.new(CONFIG, 7)
		var brigand: FighterStats = BRIGAND.with_race(GOBLIN, pair[0])
		var player: FighterStats = PLAYER.duplicate()
		player.weapon = SPEAR
		sim.add_fighter(player, Vector2i(-100, 0), 0)
		sim.add_fighter(brigand, Vector2i(100, 0), 4)
		var kinds := {}
		var attacks := 0
		var last_serial := 0
		for t in 1800:
			var inputs: Array[SimInput] = [_input("light") if t % 50 == 0 else null]
			sim.step(inputs)
			sim.fighters[0].health_milli = sim.fighters[0].max_health() * 1000
			sim.fighters[1].health_milli = sim.fighters[1].max_health() * 1000
			var f := sim.fighters[1]
			if f.status == FighterState.Status.ACTION:
				kinds[f.action.kind] = true
				if f.action.kind == ActionData.Kind.ATTACK and f.action_serial != last_serial:
					last_serial = f.action_serial
					attacks += 1
					var slot := sim.weapon_of(f)
					if pair[0] == GRUNT:
						_check(f.action == slot.light_attack, "the Grunt AI only uses lights (%s)" % f.action.id)
		_check(attacks > 3, "the %s AI attacks (%d)" % [pair[0].id, attacks])
		var defends: bool = kinds.has(ActionData.Kind.BLOCK) or kinds.has(ActionData.Kind.PARRY)
		_check(not defends or pair[0] == ELITE, "the %s AI never blocks or parries" % pair[0].id)
		_check(not kinds.has(ActionData.Kind.DODGE) or pair[0] != GRUNT, "the Grunt AI never dodges")
		_check(sim.fighters[1].mana() == 0, "the %s AI has no Mana" % pair[0].id)


func _test_determinism() -> void:
	var snapshots: Array[String] = []
	for _run_index in 2:
		var sim := CombatSim.new(CONFIG, 3)
		sim.add_fighter(PLAYER.with_race(HUMAN, null), Vector2i(-100, 0), 0)
		sim.add_fighter(BRIGAND.with_race(GOBLIN, CHAMPION), Vector2i(100, 0), 4)
		for t in 600:
			var inputs: Array[SimInput] = [_input("light") if t % 37 == 0 else null]
			sim.step(inputs)
		snapshots.append(sim.snapshot())
	_check(snapshots[0] == snapshots[1], "the same inputs give the same result with races")


## The goblins have a look of their own (green skin, their own head), the
## humans use the character's.
func _test_race_looks() -> void:
	_check(LOOKS.look_of(HUMAN) == null and LOOKS.look_of(null) == null, "humans have no race look")
	var look := LOOKS.look_of(GOBLIN)
	_check(look != null and look.skin_color.a > 0.0 and look.head_scale > 1.0, "goblins have a look with green skin and a bigger head")
	if look == null:
		return
	for dir in ["S", "SE", "E", "NE", "N"]:
		for file in ["head_0_%s_ink.png", "head_0_%s_skin.png", "hair_0_%s_hair.png"]:
			_check(FileAccess.file_exists("%s/%s" % [look.folder, file % dir]), "goblin art %s %s" % [look.folder, file % dir])


## Soldiers wear their unit type's armor and carry their race's weapon, and
## none of it is offered to players (decided 2026-10-25).
func _test_soldier_gear() -> void:
	var slots := [ArmorData.Slot.HELM, ArmorData.Slot.GLOVES, ArmorData.Slot.CHEST, ArmorData.Slot.PANTS]
	var worn := {}
	for u in [GRUNT, CHAMPION, ELITE]:
		var pieces := [u.helm, u.gloves, u.chest, u.pants]
		for k in 4:
			var piece: ArmorData = pieces[k]
			_check(piece != null and piece.soldier_gear and piece.slot == slots[k] and piece.armor_type == ArmorData.ArmorType.NONE,
				"%s's piece %d is untyped soldier armor for its slot" % [u.id, k])
			if piece == null:
				continue
			_check(not worn.has(piece.id), "%s is worn by one unit type only" % piece.id)
			worn[piece.id] = true
			var file: String = ["head_S.png", "arm.png", "body_S.png", "legs_S_0.png"][piece.slot]
			_check(ResourceLoader.exists("res://art/armor/%s/%s" % [piece.art_folder(), file]), "%s has art" % piece.id)
	_check(FIGHTER.helm == null and FIGHTER.chest == null, "Fighters wear our armor: the unit sets none")
	# Heavier ranks wear more.
	var defense := func(u: UnitData) -> int: return u.helm.defense + u.gloves.defense + u.chest.defense + u.pants.defense
	_check(defense.call(GRUNT) < defense.call(CHAMPION) and defense.call(CHAMPION) < defense.call(ELITE),
		"soldier armor gets heavier with the rank")
	# Each unit type has weapons of its own, in the goblins' list.
	for u in [GRUNT, CHAMPION, ELITE]:
		var weapons := GOBLIN.soldier_weapons_for(u.id)
		_check(not weapons.is_empty(), "goblin %ss have a weapon" % u.id)
		for w in weapons:
			_check(w.soldier_unit == u.id, "%s is the %s's" % [w.id, u.id])
			_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id), "%s has art" % w.id)
	var grunt_weapons := GOBLIN.soldier_weapons_for(GRUNT.id)
	_check(grunt_weapons.size() == 2 and grunt_weapons[0].melee and grunt_weapons[1].ranged, "Grunts have a cleaver and a bow")
	# equipped_as_soldier: the armor, then the variant's weapon in both hands.
	var base: FighterStats = DUMMY.with_race(GOBLIN, GRUNT)
	var cleaver := base.equipped_as_soldier()
	var bow := base.equipped_as_soldier(1)
	_check(cleaver.weapon == grunt_weapons[0] and bow.weapon == grunt_weapons[1] and bow.off_hand == null,
		"the variant picks the Grunt's weapon")
	_check(bow.equipped_as_soldier(2).weapon == grunt_weapons[0], "variants wrap around")
	_check(cleaver.helm in GOBLIN.soldier_armor and cleaver.gloves in GOBLIN.soldier_armor
		and cleaver.chest in GOBLIN.soldier_armor and cleaver.pants in GOBLIN.soldier_armor,
		"a goblin Grunt wears the goblins' Grunt armor")
	_check(cleaver.chest.defense == GRUNT.chest.defense and cleaver.chest.soldier_unit == GRUNT.id,
		"as tough as the shared Grunt armor")
	_check(DUMMY.equipped_as_soldier().weapon == DUMMY.weapon and DUMMY.equipped_as_soldier().chest == DUMMY.chest,
		"with no unit nothing changes")
	var human_grunt: FighterStats = DUMMY.with_race(HUMAN, GRUNT).equipped_as_soldier()
	_check(human_grunt.weapon == DUMMY.weapon and human_grunt.chest == GRUNT.chest,
		"a race with no soldier weapons keeps the weapon but the unit's armor still shows its rank")
	_check(base.weapon == DUMMY.weapon and base.chest == null, "equipping doesn't change the original")
	_check(PLAYER.with_race(GOBLIN, FIGHTER).equipped_as_soldier().weapon == PLAYER.weapon, "a Fighter keeps its own weapon")
	# Never offered to players.
	for w in CATALOG.weapons:
		_check(w.soldier_unit == &"", "%s is in the catalog but is soldier gear" % w.id)
	for piece in CATALOG.armor:
		_check(not piece.soldier_gear, "%s is in the catalog but is soldier gear" % piece.id)
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if ResourceLoader.exists(path):
			var w: WeaponData = load(path)
			_check(w.soldier_unit == &"" or not CATALOG.weapons.has(w), "%s stays out of the catalog" % w.id)


## A Grunt with the scrap bow shoots a slow arrow that hurts, and still can't use
## anything but its light.
func _test_grunt_archers() -> void:
	var bow := GOBLIN.soldier_weapons_for(GRUNT.id)[1]
	var archer: FighterStats = BRIGAND.with_race(GOBLIN, GRUNT).equipped_as_soldier(1)
	_check(archer.weapon == bow, "the archer holds the scrap bow")
	var sim := CombatSim.new(CONFIG, 5)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(archer, Vector2i(220, 0), 4)
	var hurt := false
	var arrows := 0
	var last_serial := -1
	var heavy_used := false
	for t in 400:
		var inputs: Array[SimInput] = [_input("defense") if t % 90 > 60 else null]
		sim.step(inputs)
		arrows = maxi(arrows, sim.projectiles.size())
		for e in sim.events:
			if e.type == "hit" and e.target == 0:
				hurt = true
		var f := sim.fighters[1]
		if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK and f.action != bow.light_attack:
			heavy_used = true
	_check(arrows > 0, "the Grunt archer shoots arrows")
	_check(not heavy_used, "the Grunt archer only uses the bow's light")
	var arrow := bow.light_attack.projectile
	var hunting_arrow: ProjectileData = load("res://data/weapons/hunting_bow/quick_arrow.tres")
	_check(arrow.speed < hunting_arrow.speed, "scrap arrows fly slower than a hunting bow's")
	_check(bow.light_attack.damage_percent < (load("res://data/weapons/hunting_bow/hunting_bow.tres") as WeaponData).light_attack.damage_percent,
		"and hit weaker")
	_check(hurt or arrows > 0, "arrows are in the air")


## Soldier weapons follow the same attack rules as everyone's (one hit per
## target, the gatling ranges) so the AI and the combat tests treat them alike.
func _test_soldier_weapons_follow_the_weapon_rules() -> void:
	for w in GOBLIN.soldier_weapons:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		_check(w.defense != null and not moves.has(null), "%s has all 4 moves" % w.id)
		_check(not w.types().is_empty() and w.scaling != null, "%s has a type and a scaling" % w.id)
		_check(w.has_type(ActionData.WeaponClass.RANGED) == (w.id == &"scrap_bow"), "only the scrap bow is Ranged")
		_check(w.two_handed == (w.id in [&"scrap_bow", &"warcleaver"]), "%s hands" % w.id)


## A soldier's damage grows on a straight line with its level (+5% of the base
## per level past 1, decided 2026-10-25); everyone else scales with stats.
func _test_soldier_damage_scales_linearly_with_level() -> void:
	var light := FISTS.light_attack
	var per_level := _rules.soldier_damage_per_level_percent
	_check(per_level == 5, "soldiers gain 5% damage per level")
	var damage := func(r: RaceData, u: UnitData, level: int) -> int:
		var stats: FighterStats = PLAYER.with_race(r, u)
		stats.level = level
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(stats, Vector2i.ZERO, 0)
		return sim.hit_damage_milli(sim.fighters[0], light, true)
	for u in [GRUNT, CHAMPION, ELITE]:
		var first: int = damage.call(HUMAN, u, 1)
		_check(first > 0, "a level 1 %s deals damage" % u.id)
		_check(damage.call(HUMAN, u, 11) == first * (100 + 10 * per_level) / 100,
			"a level 11 %s deals +%d%%" % [u.id, 10 * per_level])
		_check(damage.call(HUMAN, u, 30) == first * (100 + 29 * per_level) / 100, "a level 30 %s deals 245%%" % u.id)
		# A straight line: equal steps.
		var step: int = damage.call(HUMAN, u, 2) - first
		_check(damage.call(HUMAN, u, 3) - damage.call(HUMAN, u, 2) == step and step > 0, "%s: equal damage steps" % u.id)
	_check(damage.call(GOBLIN, GRUNT, 11) == damage.call(GOBLIN, GRUNT, 1) * 150 / 100, "goblin soldiers scale too")
	# Fighters (and unit-less fighters) don't get it: their stats scale them.
	_check(damage.call(HUMAN, FIGHTER, 30) == damage.call(HUMAN, FIGHTER, 1), "a Fighter gets no soldier bonus")
	_check(damage.call(HUMAN, null, 30) == damage.call(HUMAN, null, 1), "a fighter with no unit gets no soldier bonus")
	# Health already grows by level for everyone.
	var low: FighterStats = DUMMY.with_race(GOBLIN, GRUNT)
	var high: FighterStats = low.duplicate()
	high.level = 11
	_check(_rules.max_health(high) > _rules.max_health(low), "a higher level soldier has more Health")


## Skeletons' own soldier weapons, the art of their look and the pile.
func _test_skeleton_gear() -> void:
	for u in [GRUNT, CHAMPION, ELITE]:
		var weapons := SKELETON.soldier_weapons_for(u.id)
		_check(not weapons.is_empty(), "skeleton %ss have a weapon" % u.id)
		for w in weapons:
			_check(w.soldier_unit == u.id and not CATALOG.weapons.has(w), "%s is the %s's, and soldiers only" % [w.id, u.id])
			_check(w.light_attack != null and w.medium_attack != null and w.heavy_attack != null and w.defense != null,
				"%s has all 4 moves" % w.id)
			_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id), "%s has art" % w.id)
			_check(w.has_type(ActionData.WeaponClass.RANGED) == (w.id == &"bone_bow"), "only the bone bow is Ranged")
			_check(w.two_handed == (w.id in [&"bone_bow", &"bone_halberd"]), "%s hands" % w.id)
	var grunt_weapons := SKELETON.soldier_weapons_for(GRUNT.id)
	_check(grunt_weapons.size() == 2 and grunt_weapons[0].melee and grunt_weapons[1].ranged, "Grunts have a sword and a bow")
	var look := LOOKS.look_of(SKELETON)
	_check(look != null and look.own_body and look.folder == "res://art/human/skeleton", "skeletons have a look with a body of their own")
	if look == null:
		return
	var files := ["pile_ink.png", "pile_skin.png", "arm_ink.png", "arm_skin.png"]
	for dir in ["S", "SE", "E", "NE", "N"]:
		files += ["head_0_%s_ink.png" % dir, "head_0_%s_skin.png" % dir, "body_%s_ink.png" % dir, "body_%s_skin.png" % dir]
		for frame in 5:
			files.append("legs_%s_%d_ink.png" % [dir, frame])
	for file in files:
		_check(FileAccess.file_exists("%s/%s" % [look.folder, file]), "skeleton art %s" % file)


## A skeleton sim: the player at (0, 0) facing east and a skeleton `gap` px to
## the east that never acts, left as a pile of bones when it is defeated.
func _bones_sim(gap := 20, refill := false) -> CombatSim:
	var skeleton: FighterStats = DUMMY.with_race(SKELETON, GRUNT)
	skeleton.ai_attack_interval = 0
	skeleton.refill_on_ko = refill
	skeleton.drop_coins = 3
	skeleton.coin_value = 5
	return _sim(HUMAN, null, gap, skeleton)


func _defeat(sim: CombatSim, i: int) -> void:
	sim.fighters[i].health_milli = 0
	sim._check_ko(sim.fighters[i], i)


func _event_count(sim: CombatSim, type: String) -> int:
	return sim.events.filter(func(e): return e.type == type).size()


## A defeated skeleton lies as a pile of bones for 5 seconds, then gets up with
## half its Health; its loot waits for the bones to be broken.
func _test_bones_rise_after_5_seconds() -> void:
	var sim := _bones_sim()
	var f := sim.fighters[1]
	_defeat(sim, 1)
	_check(f.status == FighterState.Status.KO and f.is_bones() and f.bones_ticks == 300, "defeated: a pile of bones, 300 ticks")
	_check(sim.pickups.is_empty(), "no loot while the bones may rise")
	var risen := -1
	for t in 400:
		_run(sim, 1)
		if risen < 0 and f.status != FighterState.Status.KO:
			risen = t
		_check(f.status == FighterState.Status.KO or t >= 299, "still bones at tick %d" % t)
	_check(risen >= 298 and risen <= 300, "it gets up after 300 ticks (tick %d)" % risen)
	_check(not f.is_bones() and f.status == FighterState.Status.FREE, "and is on its feet")
	_check(f.health_milli == f.max_health() * 500, "with half its Health (%d of %d)" % [f.health(), f.max_health()])
	_check(sim.pickups.is_empty(), "the loot is still not dropped")
	# It can be defeated again: another pile.
	_defeat(sim, 1)
	_check(f.is_bones() and f.bones_ticks == 300, "a second defeat is another pile")
	# While a pile it can't be hit by the usual rules or walk about.
	var pos := f.pos
	_run(sim, 30)
	_check(f.pos == pos, "bones stay put")


## Any hit on the bones breaks them for good and drops the loot.
func _test_a_hit_breaks_the_bones() -> void:
	var sim := _bones_sim()
	var f := sim.fighters[1]
	_defeat(sim, 1)
	var broke := 0
	var seen_drops := 0
	for t in 80:
		_run(sim, 1, {0: [_input("light", 0)]} if sim.tick == 0 else {})
		broke += _event_count(sim, "bones_broken")
		seen_drops += _event_count(sim, "drop")
	_check(broke == 1, "one hit breaks the bones once (%d)" % broke)
	_check(not f.is_bones() and f.status == FighterState.Status.KO, "defeated for good")
	_check(seen_drops == 1 and not sim.pickups.is_empty(), "and drops its loot")
	_run(sim, 400)
	_check(f.status == FighterState.Status.KO, "it never gets up")
	# Bones that nothing reaches still rise.
	var far := _bones_sim(300)
	_defeat(far, 1)
	_run(far, 80, {0: [_input("light", 0)]})
	_check(far.fighters[1].is_bones(), "a swing that falls short leaves the bones")
	# The same team does not break its own bones.
	var allies := _bones_sim()
	allies.fighters[0].stats = allies.fighters[0].stats.duplicate()
	allies.fighters[0].stats.team = 2
	allies.fighters[1].stats.team = 2
	_defeat(allies, 1)
	_run(allies, 80, {0: [_input("light", 0)]})
	_check(allies.fighters[1].is_bones(), "allies leave the bones alone")


func _test_only_some_races_leave_bones() -> void:
	# Only a race with revive_ticks leaves bones.
	for race in [HUMAN, GOBLIN]:
		var sim := _sim(HUMAN, null, 20, DUMMY.with_race(race, GRUNT))
		sim.fighters[1].stats.refill_on_ko = false
		_defeat(sim, 1)
		_check(sim.fighters[1].status == FighterState.Status.KO and not sim.fighters[1].is_bones(),
			"a %s stays down" % race.id)


## An arrow breaks the bones as well.
func _test_projectiles_break_bones() -> void:
	var sim := _bones_sim(200)
	var archer: FighterStats = sim.fighters[0].stats.duplicate()
	archer.weapon = SKELETON.soldier_weapons_for(GRUNT.id)[1]
	archer.off_hand = null
	sim.fighters[0].stats = archer
	_defeat(sim, 1)
	var broke := 0
	for t in 200:
		_run(sim, 1, {0: [_input("light", 0)]} if sim.tick == 0 else {})
		broke += _event_count(sim, "bones_broken")
	_check(broke == 1 and not sim.fighters[1].is_bones(), "an arrow breaks the bones (%d)" % broke)


## In the Training Room the dummy refills when defeated: a skeleton leaves its
## bones first, and a refilled one stands up whole when they are broken.
func _test_training_dummy_skeleton() -> void:
	var sim := _bones_sim(20, true)
	var f := sim.fighters[1]
	_defeat(sim, 1)
	_check(f.is_bones() and f.status == FighterState.Status.KO, "the Training Room skeleton leaves bones too")
	_run(sim, 60, {0: [_input("light", 0)]} if sim.tick == 0 else {})
	_check(not f.is_bones() and f.status == FighterState.Status.FREE and f.health_milli == f.max_health() * 1000,
		"broken bones refill the dummy as always")


## Five Grunts of one team against one player: never more than the profile's
## two attack at once, and two do at some point.
func _test_a_pack_attacks_two_at_a_time() -> void:
	var sim := CombatSim.new(CONFIG)
	var target_stats: FighterStats = PLAYER.duplicate()
	target_stats.team = 1
	var target := sim.add_fighter(target_stats, Vector2i.ZERO, 0)
	var pack: Array[int] = []
	for k in 5:
		var stats := BRIGAND.with_race(GOBLIN, GRUNT).equipped_as_soldier(k, true)
		stats.team = 2
		pack.append(sim.add_fighter(stats, Vector2i(120 + 15 * k, -60 + 30 * k), 4))
	var most := 0
	for tick in 900:
		sim.fighters[target].health_milli = sim.fighters[target].max_health() * 1000
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)
		var busy := 0
		for i in pack:
			var f := sim.fighters[i]
			if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK:
				busy += 1
		most = maxi(most, busy)
	_check(most <= 2, "no more than 2 of a pack attack one target at once (%d)" % most)
	_check(most == 2, "two of a pack do attack together (%d)" % most)


## A Grunt's light plays some startup frames again, so it winds up longer than
## the weapon's data says (eased 2026-11-07: Grunt 70%, a goblin's Speed 120%).
func _test_soldier_swings_wind_up_slowly() -> void:
	var sim := CombatSim.new(CONFIG)
	var stats := PLAYER.with_race(GOBLIN, GRUNT).equipped_as_soldier(0, true)
	stats.ai = null
	var i := sim.add_fighter(stats, Vector2i.ZERO, 0)
	sim.add_fighter(DUMMY, Vector2i(60, 0), 4)
	var light := sim.weapon_of(sim.fighters[i]).light_attack
	var wound := 0
	for tick in 120:
		var press := SimInput.new()
		press.normal = tick == 0
		var inputs: Array[SimInput] = [press, SimInput.new()]
		sim.step(inputs)
		var f := sim.fighters[i]
		if f.status == FighterState.Status.ACTION and f.phase() == FighterState.Phase.STARTUP:
			wound += 1
	_check(wound > light.startup, "a Grunt's swing winds up longer than its data (%d for %d)" % [wound, light.startup])


# --- The races of the dungeons from level 11 to 30 (2026-10-27) ---

## Orcs, trolls, demons and dragonkin: in budget, each with a passive, a look with its own
## head, and a soldier weapon for every unit type (with art).
func _test_late_races() -> void:
	for race in [ORC, TROLL, DEMON, DRAGONKIN]:
		_check(BUDGET.problems(race).is_empty(), "%s is in budget: %s" % [race.id, BUDGET.problems(race)])
		_check(not race.passive_name.is_empty(), "%s has a passive" % race.id)
		var look := LOOKS.look_of(race)
		_check(look != null and look.skin_color.a > 0.0 and look.folder != "", "%s has a look with its own head" % race.id)
		if look:
			for dir in ["S", "SE", "E", "NE", "N"]:
				for file in ["head_0_%s_ink.png", "hair_0_%s_ink.png"]:
					_check(FileAccess.file_exists("%s/%s" % [look.folder, file % dir]), "%s art %s" % [race.id, file % dir])
		for u in [GRUNT, CHAMPION, ELITE]:
			var weapons: Array[WeaponData] = race.soldier_weapons_for(u.id)
			# A Grunt has a melee weapon and its race's archer bow (2026-11-06); the others have one weapon.
			_check(weapons.size() == (2 if u == GRUNT else 1), "%s %ss have %d weapons" % [race.id, u.id, weapons.size()])
			if u == GRUNT and weapons.size() == 2:
				_check(weapons[0].melee and weapons[1].ranged and weapons[1].archer, "%s Grunts have a melee weapon and a bow" % race.id)
			for w in weapons:
				_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id), "%s has art" % w.id)
				_check(w.two_handed == (u == ELITE or w.archer), "%s hands" % w.id)
				_check(w.light_attack != null and w.medium_attack != null and w.heavy_attack != null and w.defense != null,
					"%s has its moves" % w.id)
		_check(not CATALOG.weapons.has(race.soldier_weapons[0]), "%s's soldier weapons stay out of the catalog" % race.id)
		_test_race_body_and_armor(race, look)
	_check(ORC.carry_weight_percent > 100 and ORC.speed_percent < 100, "orcs carry more and move slower")
	_check(TROLL.size_percent > ORC.size_percent and TROLL.health_percent > ORC.health_percent, "trolls are the biggest")
	_check(DEMON.recharge_percent > 100 and DEMON.health_percent < 100, "demons have Mana and little Health")


## The races' own bodies and soldier armor: 4 pieces per unit type, worn by its soldiers and not by a boss.
func _test_race_body_and_armor(race: RaceData, look: RaceLook) -> void:
	_check(look != null and look.own_body, "%s has a body of its own" % race.id)
	if look:
		for dir in ["S", "SE", "E", "NE", "N"]:
			_check(FileAccess.file_exists("%s/body_%s.png" % [look.folder, dir]), "%s body_%s" % [race.id, dir])
			_check(FileAccess.file_exists("%s/legs_%s_0.png" % [look.folder, dir]), "%s legs_%s" % [race.id, dir])
		_check(FileAccess.file_exists("%s/arm.png" % look.folder), "%s arm" % race.id)
	for u in [GRUNT, CHAMPION, ELITE]:
		var pieces := race.soldier_armor_for(u.id)
		var slots := {}
		for piece in pieces:
			slots[piece.slot] = true
			_check(piece.soldier_gear and piece.armor_type == ArmorData.ArmorType.NONE, "%s is untyped soldier armor" % piece.id)
			_check(not CATALOG.armor.has(piece), "%s stays out of the catalog" % piece.id)
			var file: String = ["head_S.png", "arm.png", "body_S.png", "legs_S_0.png"][piece.slot]
			_check(ResourceLoader.exists("res://art/armor/%s/%s" % [piece.art_folder(), file]), "%s has art" % piece.id)
			_check(ResourceLoader.exists("res://art/icons/armor/%s.png" % piece.id), "%s has an icon" % piece.id)
		_check(slots.size() == 4, "%s %ss have a piece for each slot" % [race.id, u.id])
		var worn := DUMMY.with_race(race, u).equipped_as_soldier()
		_check(worn.helm in pieces and worn.chest in pieces and worn.gloves in pieces and worn.pants in pieces,
			"%s %ss wear the race's armor" % [race.id, u.id])
		_check(worn.chest.defense == u.chest.defense and worn.chest.weight == u.chest.weight,
			"%s %s armor is as tough as the shared piece" % [race.id, u.id])
	# A boss keeps its own armor.
	for boss_path in ["res://data/units/orc_warchief.tres", "res://data/units/troll_mountain.tres"]:
		var boss: UnitData = load(boss_path)
		if boss.id.begins_with(race.id):
			_check(DUMMY.with_race(race, boss).equipped_as_soldier().chest == boss.chest, "%s keeps its own armor" % boss.id)
	# Goblins and skeletons have soldier armor of their own too (2026-10-28).
	_check(GOBLIN.soldier_armor.size() == 12, "goblins have soldier armor of their own")
	_check((load("res://data/races/skeleton.tres") as RaceData).soldier_armor.size() == 12,
		"skeletons have soldier armor of their own")


## Bloodrage: an orc deals 25% more damage under half Health, and only then.
func _test_orc_bloodrage() -> void:
	var damage := func(health_percent: int) -> int:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER.with_race(ORC, null), Vector2i.ZERO, 0)
		var f: FighterState = sim.fighters[0]
		f.health_milli = f.max_health() * 10 * health_percent
		return sim.hit_damage_milli(f, CONFIG.default_weapon.light_attack, true)
	var calm: int = damage.call(100)
	_check(damage.call(51) == calm, "no rage over half Health")
	_check(damage.call(49) == calm * ORC.rage_damage_percent / 100, "%d%% damage under half Health" % ORC.rage_damage_percent)
	var human := CombatSim.new(CONFIG)
	human.add_fighter(PLAYER.with_race(HUMAN, null), Vector2i.ZERO, 0)
	human.fighters[0].health_milli = human.fighters[0].max_health() * 100
	var base := human.hit_damage_milli(human.fighters[0], CONFIG.default_weapon.light_attack, true)
	var orc_calm := CombatSim.new(CONFIG)
	orc_calm.add_fighter(PLAYER.with_race(ORC, null), Vector2i.ZERO, 0)
	_check(orc_calm.hit_damage_milli(orc_calm.fighters[0], CONFIG.default_weapon.light_attack, true) == base * ORC.damage_percent / 100,
		"a calm orc deals its race's damage")


## Regeneration: a wounded troll heals 1% of its Health a second; a human doesn't.
func _test_troll_regeneration() -> void:
	var healed := func(race: RaceData) -> int:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER.with_race(race, null), Vector2i.ZERO, 0)
		var f: FighterState = sim.fighters[0]
		f.health_milli = f.max_health() * 500
		var before := f.health_milli
		_run(sim, 120)
		return f.health_milli - before
	var troll_gain: int = healed.call(TROLL)
	var human_gain: int = healed.call(HUMAN)
	var max_health: int = FighterState.new(PLAYER.with_race(TROLL, null), _rules).max_health()
	var human_max: int = FighterState.new(PLAYER.with_race(HUMAN, null), _rules).max_health()
	# Everyone regenerates 1% of their own max Health a second: only the troll's passive is extra.
	var base_gain: int = human_gain * max_health / human_max
	var expected := max_health * 10 * TROLL.regen_percent_per_second * 2
	_check(absi(troll_gain - base_gain - expected) <= max_health,
		"a troll regains %d%% of its Health a second more than a human (%d against %d in 2 s, expected %d more)"
		% [TROLL.regen_percent_per_second, troll_gain, base_gain, expected])


## Searing Touch: a demon's hit sets its target burning, unless the attack has a status or the
## target already has one.
func _test_demon_searing_touch() -> void:
	var hit := func(race: RaceData, with_status: bool) -> BuffData:
		var sim := _sim(race, null, 0)
		if with_status:
			sim.apply_status(sim.fighters[1], load("res://data/statuses/slowed.tres"))
		_run(sim, 60, {0: [_input("light")]})
		return sim.fighters[1].status_effect if sim.fighters[1].status_ticks > 0 else null
	var burning := hit.call(DEMON, false) as BuffData
	_check(burning != null and burning.id == &"burning", "a demon's hit sets the target burning")
	_check(hit.call(HUMAN, false) == null, "a human's hit sets nothing")
	var slowed := hit.call(DEMON, true) as BuffData
	_check(slowed != null and slowed.id == &"slowed", "it doesn't replace a status that is running")


## Dragon Scales: a dragonkin keeps 90% of the damage it takes.
func _test_dragon_scales() -> void:
	var taken := func(race: RaceData) -> int:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER.with_race(race, null), Vector2i.ZERO, 0)
		return sim.after_defense_milli(100000, sim.fighters[0])
	_check(int(taken.call(DRAGONKIN)) == int(taken.call(HUMAN)) * DRAGONKIN.damage_taken_percent / 100,
		"a dragonkin takes %d%% of the damage" % DRAGONKIN.damage_taken_percent)
