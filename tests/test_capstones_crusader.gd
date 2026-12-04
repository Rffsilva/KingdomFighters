extends SceneTree
## Headless tests for the Crusader's two-part hybrid Skills (Smiting Chain, Hallowed Crush, Pilgrim's March:
## ActionData.part2 and a Holy trail) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Crusader"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_crusader.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SUPERS := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""
var _gauge := false


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_smiting_chain_yanks_and_burns,
		test_hallowed_crush_heals_a_ring,
		test_pilgrims_march_blesses_the_ground,
		test_runs_are_deterministic,
	]
	if Facing.from_offset(0, 1) != SOUTH:
		_failures.append("SOUTH is not Facing.from_offset(0, 1)")
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)


func _super(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SUPERS + id + ".tres"), fx)


## Fighter 0 (team 1, at the origin) uses `skill` on Special 1 (or, a Super, on the gauge) with the given Strength and
## Spirit; every row of `others` is [team, x px, y px, health percent] (fighter 1 on): team 1 an ally (a Crusader's
## stats), team 2 a dummy. Real stat rules, Mana full, health 50%.
func _world(skill: ActionData, others: Array, str_points := 40, spirit_points := 40) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	_gauge = skill.is_gauge_move
	if _gauge:
		player.supers = [skill]
	else:
		player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.strength = str_points
	player.spirit = spirit_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
		sim.fighters[-1].health_milli = sim.fighters[-1].max_health() * 10 * row[3]
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	sim.fighters[0].super_milli = 3 * CONFIG.super_bar_size * 1000
	return sim


func _tick(sim: CombatSim, i: int, aim := SOUTH) -> void:
	var p := SimInput.new()
	if _gauge:
		p.super_move = i == 0
	else:
		p.special_1 = i == 0
	p.move_dir = aim if i == 0 else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, aim := SOUTH) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, aim)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _hits_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.damage))
	return out


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, str_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], str_points, spirit_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	for id in ["chain_snap", "morning_star_crush"]:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		var base := _damage(two, 40, 40)
		_check(_damage(two, 100, 40) > base, "%s: Strength grows the first part" % id)
		_check(_damage(two, 40, 100) > base, "%s: Spirit grows the second part" % id)
		var pure := two.duplicate()
		pure.part2 = null
		_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "%s: without the second part Spirit adds nothing" % id)
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
		_check(absi(sum - base) <= 2, "%s: the two parts add up exactly (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in ["chain_snap", "morning_star_crush", "iron_march"]:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Str") and names.has("Spirit"), "%s asks Strength and Spirit (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.strength = 100
		weak.spirit = 0
		_check(not two.requirements_met(weak), "%s: no Spirit: not met" % id)
		weak.spirit = 100
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	var plain := _skill("chain_snap")
	var more := _skill("chain_snap", {"damage": 50})
	_check(more.damage_percent > plain.damage_percent, "the first part grows")
	_check(more.part2.damage > plain.part2.damage, "the second part grows")
	_check(load(SPECIALS + "chain_snap_fire.tres").damage == plain.part2.damage, "the shared resource is untouched")
	var march := _skill("iron_march", {"damage": 50})
	_check(march.trail_action.damage > (load(SPECIALS + "iron_march_tile.tres") as ActionData).damage, "the blessed ground grows too")


func test_smiting_chain_yanks_and_burns() -> void:
	var a := _skill("chain_snap")
	var sim := _world(a, [[2, 0, 80, 100]])
	var start_y := sim.fighters[1].pos.y
	var events := _play(sim, 60)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "one hit (%s)" % [hits])
	_check(sim.fighters[1].pos.y < start_y, "the chain yanks the enemy in (%d to %d)" % [start_y, sim.fighters[1].pos.y])
	if hits.size() == 1:
		var pure := a.duplicate()
		pure.part2 = null
		var one := (sim.hit_damage_milli(sim.fighters[0], pure, true) + 500) / 1000
		_check(hits[0] > one, "the hit carries the holy fire as well (%d vs %d)" % [hits[0], one])


func test_hallowed_crush_heals_a_ring() -> void:
	var a := _skill("morning_star_crush")
	var sim := _world(a, [[2, 0, 40, 100], [1, 70, 0, 50]])
	var ally_before := sim.fighters[2].health_milli
	var self_before := sim.fighters[0].health_milli
	var events := _play(sim, 60)
	_check(_hits_on(events, 1).size() == 1, "the crush hits the enemy")
	_check(sim.fighters[2].health_milli > ally_before, "the ring of light heals the ally")
	_check(sim.fighters[0].health_milli > self_before, "and the Crusader")
	var plain := a.duplicate()
	plain.heal = 0
	var sim2 := _world(plain, [[2, 0, 40, 100], [1, 70, 0, 50]])
	_play(sim2, 60)
	_check(sim2.fighters[2].health_milli == ally_before, "without the heal the ally stays as it was")
	_check(a.hit_status != null and a.hit_status.id == &"staggered", "and the crush still staggers")


func test_pilgrims_march_blesses_the_ground() -> void:
	var a := _skill("iron_march")
	var tile: ActionData = a.trail_action
	_check(tile != null and tile.required_class == ActionData.WeaponClass.HOLY, "the ground is a Holy part")
	var sim := _world(a, [[1, 15, 105, 40]])
	var low := _world(a, [[1, 15, 105, 40]], 40, 0)
	_check(sim.hit_damage_milli(sim.fighters[0], tile, false) > low.hit_damage_milli(low.fighters[0], tile, false),
		"Spirit grows the ground")
	_check(sim.hit_damage_milli(sim.fighters[0], a, true) == low.hit_damage_milli(low.fighters[0], a, true),
		"and not the march")
	var ally_before := sim.fighters[1].health_milli
	var laid := 0
	for i in 140:
		_tick(sim, i)
		laid = maxi(laid, sim.projectiles.size())
		if i == 20 and not sim.projectiles.is_empty():
			sim.fighters[1].pos = sim.projectiles[0].pos  # the ally steps onto the first of the ground
	_check(laid >= 2, "the march lays ground on its way (%d)" % laid)
	_check(sim.fighters[1].health_milli > ally_before, "the ground mends an ally who stands on it")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("chain_snap"), [[2, 0, 80, 100]])
		out.append(_hits_on(_play(sim, 60), 1))
	_check(out[0] == out[1], "the same run twice gives the same hits")
