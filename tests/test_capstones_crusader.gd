extends SceneTree
## Headless tests for the Crusader's two-part hybrid Skills (Smiting Chain, Hallowed Crush, Pilgrim's March:
## ActionData.part2 and a Holy trail) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Crusader"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_crusader.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const FLAIL: WeaponData = preload("res://data/weapons/censer_flail/censer_flail.tres")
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
		test_every_special_has_three_capstones_and_a_default,
		test_shield_wall,
		test_blessed_road_and_burning_road,
		test_smoke_of_peace_and_censer_swing,
		test_kindled_blows,
		test_prayer_for_another_and_quick_prayer,
		test_penance,
		test_chain_them_and_smite_from_afar_and_judged,
		test_the_ground_capstones,
		test_the_crush_capstones,
		test_the_armor_and_judgment_capstones,
		test_verdict,
		test_the_charge_capstones,
		test_the_hammer_capstones,
		test_the_vow_capstones,
		test_the_avatar_capstones,
		test_every_super_has_three_capstones_and_a_default,
		test_holy_crusade_line_and_capstones,
		test_sacred_flames_capstones,
		test_seraphs_wrath_capstones,
		test_templar_storm_capstones,
		test_last_crusade_capstones,
		test_capstones_are_rebuilt_and_saved,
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
	player.weapon = FLAIL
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
		if row[0] != 1:
			stats.max_health = 5000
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


# --- Skill trees: the Specials' capstones ---

## The real Skill `id` with the fx of its tree node `node_id` baked in.
func _cap(id: String, node_id: String) -> ActionData:
	var base: ActionData = load(SPECIALS + id + ".tres")
	var n := SkillUpgrades.node(base, node_id)
	_check(not n.is_empty(), "%s has a node %s" % [id, node_id])
	return SkillUpgrades.from_fx(base, n.get("fx", {}))


func _cap_super(id: String, node_id: String) -> ActionData:
	var base: ActionData = load(SUPERS + id + ".tres")
	var n := SkillUpgrades.node(base, node_id)
	_check(not n.is_empty(), "%s has a node %s" % [id, node_id])
	return SkillUpgrades.from_fx(base, n.get("fx", {}))


## `_play` with extra presses: `normals` are ticks the Combo is pressed on, `walk_from` the tick the user walks south from.
func _go(sim: CombatSim, ticks: int, normals: Array = [], walk_from := -1) -> Array:
	var out := []
	for i in ticks:
		var p := SimInput.new()
		if _gauge:
			p.super_move = i == 0
		else:
			p.special_1 = i == 0
		p.normal = normals.has(i)
		if i == 0:
			p.move_dir = SOUTH
		elif walk_from >= 0 and i >= walk_from:
			p.move_dir = SOUTH
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _healed(sim: CombatSim, index: int, before: int) -> int:
	return sim.fighters[index].health_milli - before


func test_every_special_has_three_capstones_and_a_default() -> void:
	var ids := ["iron_march", "ember_censer", "penitent_prayer", "chain_snap", "burning_ground", "morning_star_crush",
		"blessed_armor", "judgment_smite", "crusaders_charge", "hammer_of_faith", "vow_of_the_martyr", "avatar_of_dawn"]
	for id in ids:
		var a: ActionData = load(SPECIALS + id + ".tres")
		var caps := SkillUpgrades.capstones(a)
		_check(caps.size() == 3, "%s has 3 capstones (%d)" % [id, caps.size()])
		var plain_ranks := 0
		for n in SkillUpgrades.nodes(a):
			if not SkillUpgrades.is_capstone(n):
				plain_ranks += int(n.ranks)
		_check(plain_ranks == 10, "%s has 10 plain ranks (%d)" % [id, plain_ranks])
		var default := SkillUpgrades.default_capstone(a)
		_check(not SkillUpgrades.node(a, default).is_empty() and SkillUpgrades.is_capstone(SkillUpgrades.node(a, default)),
			"%s names a default capstone (%s)" % [id, default])
		for c in caps:
			var baked := SkillUpgrades.from_fx(a, c.fx)
			_check(baked != null and baked.baked_from == a.data_path(), "%s: %s bakes" % [id, c.id])


func test_shield_wall() -> void:
	var a := _cap("iron_march", "shield_wall")
	_check(a.self_buff != null and a.self_buff.damage_taken_percent == 70, "30% less damage taken")
	var sim := _world(a, [[2, 0, 45, 100]])
	sim.fighters[1].stats.max_health = 5000
	sim.fighters[1].health_milli = 5000000
	_go(sim, 30)
	var f := sim.fighters[0]
	_check(f.buff != null and f.buff.id == &"crusader_shield", "the buff is on while marching")
	_check(sim.after_defense_milli(10000, f) == sim.after_defense_milli(10000, sim.fighters[1]) * 70 / 100 or sim.after_defense_milli(10000, f) < 10000,
		"and it cuts a blow")
	_check(sim.fighters[1].taunt_ticks > 0, "whoever the march hits is taunted")
	var base := _world(_skill("iron_march"), [[2, 0, 45, 100]])
	_go(base, 30)
	_check(base.fighters[0].buff == null and base.fighters[1].taunt_ticks == 0, "the plain march has neither")


func test_blessed_road_and_burning_road() -> void:
	var road := _cap("iron_march", "blessed_road")
	_check(road.trail_action.damage == 0 and road.trail_action.projectile.heal_pulse == 10, "the road mends and no longer burns")
	var burn := _cap("iron_march", "burning_road")
	_check(burn.trail_action.hit_status != null and burn.trail_action.hit_status.id == &"burning", "the road burns")
	_check(burn.trail_action.hit_heal == 2, "and mends the user per hit")
	# A hit on the road mends the user: an enemy put on the first tile.
	var with := _world(burn, [[2, 0, 400, 100]])
	var without_heal := burn.duplicate()
	without_heal.trail_action = burn.trail_action.duplicate()
	without_heal.trail_action.hit_heal = 0
	var plain := _world(without_heal, [[2, 0, 400, 100]])
	for sim in [with, plain]:
		sim.fighters[1].stats.max_health = 5000
		sim.fighters[1].health_milli = 5000000
		sim.fighters[1].stats.move_speed = 0
	for i in 60:
		for sim in [with, plain]:
			_tick(sim, i)
			if i == 20 and not sim.projectiles.is_empty():
				sim.fighters[1].pos = sim.projectiles[0].pos
	_check(with.fighters[1].status_effect != null and with.fighters[1].status_effect.id == &"burning", "the enemy on the road burns")
	_check(with.fighters[0].health_milli > plain.fighters[0].health_milli, "and every hit mends the Crusader (%d vs %d)" % [with.fighters[0].health_milli, plain.fighters[0].health_milli])


func test_smoke_of_peace_and_censer_swing() -> void:
	var smoke := _cap("ember_censer", "smoke_of_peace")
	var sim := _world(smoke, [[1, 0, 60, 40], [2, 0, 160, 100]])
	var before := sim.fighters[1].health_milli
	_go(sim, 110)
	_check(_healed(sim, 1, before) > 0, "the embers mend the ally they pass")
	var base := _world(_skill("ember_censer"), [[1, 0, 60, 40], [2, 0, 160, 100]])
	_go(base, 110)
	_check(_healed(base, 1, before) == 0, "the plain embers do not")
	var swing := _cap("ember_censer", "censer_swing")
	_check(swing.projectile == null and swing.area_radius == 100, "the arc replaces the throw")
	var sim2 := _world(swing, [[2, 70, 40, 100]])
	var events := _go(sim2, 110)
	_check(_hits_on(events, 1).size() >= 1, "the arc burns the enemy beside the Crusader")
	_check(sim2.projectiles.is_empty(), "no ember was thrown")


func test_kindled_blows() -> void:
	var a := _cap("ember_censer", "kindled_blows")
	_check(a.kindle_px == 90, "kindle is baked")
	var plain := func(skill: ActionData) -> CombatSim:
		var sim := _world(skill, [[2, 0, 55, 100], [2, 80, 55, 100]])
		for k in [1, 2]:
			sim.fighters[k].stats.max_health = 5000
			sim.fighters[k].health_milli = 5000000
			sim.fighters[k].stats.move_speed = 0
		return sim
	var sim: CombatSim = plain.call(a)
	_go(sim, 140, [112])
	_check(sim.fighters[2].status_effect != null and sim.fighters[2].status_effect.id == &"burning",
		"a Combo hit on the Burning enemy sets its neighbour Burning")
	var base: CombatSim = plain.call(_skill("ember_censer"))
	_go(base, 140, [112])
	_check(base.fighters[2].status_effect == null, "without it the neighbour is not touched")


func test_prayer_for_another_and_quick_prayer() -> void:
	var a := _cap("penitent_prayer", "prayer_for_another")
	var sim := _world(a, [[1, 60, 0, 30]])
	var ally := sim.fighters[1].health_milli
	var me := sim.fighters[0].health_milli
	_go(sim, 90)
	_check(_healed(sim, 1, ally) > 0 and sim.fighters[0].health_milli == me, "the prayer lands on the wounded ally, not on you")
	var alone := _world(a, [])
	var me2 := alone.fighters[0].health_milli
	_go(alone, 90)
	_check(alone.fighters[0].health_milli > me2, "with no one near it heals you")
	var quick := _cap("penitent_prayer", "quick_prayer")
	_check(quick.cast_shape == ActionData.CastShape.INSTANT and quick.cooldown_ticks == 480, "instant, 8 second cooldown")


func test_penance() -> void:
	var a := _cap("penitent_prayer", "penance")
	var hits := func(skill: ActionData) -> Array:
		var sim := _world(skill, [[2, 0, 40, 100]])
		sim.fighters[1].stats.max_health = 5000
		sim.fighters[1].health_milli = 5000000
		sim.fighters[1].stats.move_speed = 0
		return _hits_on(_go(sim, 150, [60, 100]), 1)
	var with: Array = hits.call(a)
	var base: Array = hits.call(_skill("penitent_prayer"))
	_check(with.size() >= 2 and base.size() >= 2, "two Combo hits land (%s, %s)" % [with, base])
	if with.size() >= 2 and base.size() >= 2:
		_check(with[0] > base[0], "the first blow after the prayer hits harder (%d vs %d)" % [with[0], base[0]])
		_check(with[1] == base[1], "and only that one (%d vs %d)" % [with[1], base[1]])


func test_chain_them_and_smite_from_afar_and_judged() -> void:
	var rows := [[2, 0, 60, 100], [2, 20, 70, 100], [2, -20, 80, 100]]
	var count := func(skill: ActionData) -> int:
		var sim := _world(skill, rows)
		for k in [1, 2, 3]:
			sim.fighters[k].stats.max_health = 5000
			sim.fighters[k].health_milli = 5000000
		var n := 0
		var seen := {}
		for e in _go(sim, 40):
			if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
				seen[e.target] = true
		n = seen.size()
		return n
	_check(count.call(_skill("chain_snap")) == 1, "the plain chain yanks one enemy")
	_check(count.call(_cap("chain_snap", "chain_them")) == 3, "Chain Them takes up to three")
	var afar := _cap("chain_snap", "smite_from_afar")
	_check(afar.yank_px == 0, "no yank")
	var far := _world(afar, [[2, 0, 160, 100]])
	var plain := _world(_skill("chain_snap"), [[2, 0, 160, 100]])
	var got := _hits_on(_go(far, 40), 1)
	var none := _hits_on(_go(plain, 40), 1)
	_check(got.size() == 1 and none.is_empty(), "the holy fire falls at range the plain chain cannot reach")
	_check(far.fighters[1].pos.y == 16000, "and the enemy stays where it stood")
	var judged := _cap("chain_snap", "judged")
	var sim := _world(judged, [[2, 0, 60, 100]])
	sim.fighters[1].stats.max_health = 5000
	sim.fighters[1].health_milli = 5000000
	_go(sim, 30)
	var t := sim.fighters[1]
	_check(t.status_effect != null and t.status_effect.id == &"judged", "the yanked enemy is Judged")
	var holy: ActionData = load(SPECIALS + "penitent_prayer.tres")
	var melee: ActionData = load(SPECIALS + "iron_march.tres")
	var holy_hit: ActionData = load(SPECIALS + "ember_censer.tres")
	_check(CrusaderRules.more_percent(sim.fighters[0], t, holy_hit) == 20, "20% more holy damage")
	_check(CrusaderRules.more_percent(sim.fighters[0], t, melee) == 0 and holy != null, "and no more melee damage")


func test_the_ground_capstones() -> void:
	var sanct := _cap("burning_ground", "sanctified")
	_check(sanct.projectile.heal_pulse == 16, "twice the heal")
	var heal_in := func(skill: ActionData) -> int:
		var sim := _world(skill, [[1, 40, 0, 40]])
		var before := sim.fighters[1].health_milli
		_go(sim, 130)
		return _healed(sim, 1, before)
	_check(heal_in.call(sanct) > heal_in.call(_skill("burning_ground")), "the ally on the ground is mended more")
	var bastion := _cap("burning_ground", "bastion")
	var sim := _world(bastion, [])
	_go(sim, 150)
	var f := sim.fighters[0]
	_check(f.buff != null and f.buff.id == &"zone_guard", "standing on the ground gives the guard")
	_check(sim.after_defense_milli(10000, f) < sim.after_defense_milli(10000, _world(_skill("burning_ground"), []).fighters[0]),
		"and a blow lands lighter")
	var march := _cap("burning_ground", "marching_ground")
	_check(march.projectile.motion == ProjectileData.Motion.ORBIT, "the ground follows")
	var sim2 := _world(march, [])
	_go(sim2, 120, [], 100)
	var near := false
	for p in sim2.projectiles:
		near = near or (p.pos - sim2.fighters[0].pos).length_squared() < 40 * 40 * 10000
	_check(near, "the ground is where the Crusader walked to")


func test_the_crush_capstones() -> void:
	var crater := _cap("morning_star_crush", "crater")
	_check(crater.heal == 0 and crater.area_radius == 160, "no ring, twice as wide")
	var sim := _world(crater, [[1, 0, 90, 40], [2, 0, 130, 100]])
	sim.fighters[2].stats.max_health = 5000
	sim.fighters[2].health_milli = 5000000
	var ally := sim.fighters[1].health_milli
	var hits := _hits_on(_go(sim, 60), 2)
	_check(hits.size() == 1 and _healed(sim, 1, ally) == 0, "it crushes farther and heals no one")
	var wide := _cap("morning_star_crush", "wide_blessing")
	var heal_at := func(skill: ActionData) -> int:
		var s := _world(skill, [[1, 170, 0, 40], [2, 0, 40, 100]])
		var before := s.fighters[1].health_milli
		_go(s, 60)
		return _healed(s, 1, before)
	_check(heal_at.call(wide) > 0 and heal_at.call(_skill("morning_star_crush")) == 0, "the ring reaches an ally 170 px away")
	var faith := _cap("morning_star_crush", "crush_of_faith")
	var total := func(skill: ActionData) -> int:
		var s := _world(skill, [[1, 60, 0, 30], [2, 0, 40, 100], [2, 30, 50, 100]])
		for k in [2, 3]:
			s.fighters[k].stats.max_health = 5000
			s.fighters[k].health_milli = 5000000
		var before := s.fighters[1].health_milli
		_go(s, 60)
		return _healed(s, 1, before)
	_check(total.call(faith) > total.call(_skill("morning_star_crush")), "more enemies crushed, a bigger heal")


func test_the_armor_and_judgment_capstones() -> void:
	var shared := _cap("blessed_armor", "shared_blessing")
	var sim := _world(shared, [[1, 100, 0, 100]])
	_go(sim, 90)
	_check(sim.fighters[1].buff != null, "an ally within 150 px gets the blessing too")
	var thorns := _cap("blessed_armor", "thorns_of_faith")
	_check(thorns.self_buff.thorns_status != null and thorns.self_buff.thorns_status.id == &"burning", "thorns burn")
	var quick := _cap("blessed_armor", "quick_blessing")
	_check(quick.cast_shape == ActionData.CastShape.INSTANT and quick.cooldown_ticks == 600, "quick blessing")
	var three := _cap("judgment_smite", "three_judgments")
	var s3 := _world(three, [[2, 0, 100, 100], [2, 60, 120, 100], [2, -60, 140, 100]])
	for k in [1, 2, 3]:
		s3.fighters[k].stats.max_health = 5000
		s3.fighters[k].health_milli = 5000000
	var seen := {}
	for e in _go(s3, 60):
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			seen[e.target] = true
	_check(seen.size() == 3, "three pillars (%s)" % [seen.keys()])
	var sentence := _cap("judgment_smite", "sentence")
	var s := _world(sentence, [[2, 0, 100, 100]])
	s.fighters[1].stats.max_health = 5000
	s.fighters[1].health_milli = 5000000
	_go(s, 40)
	_check(s.fighters[1].taunt_ticks > 120, "the pinned enemy is taunted for 5 seconds")


func test_verdict() -> void:
	var a := _cap("judgment_smite", "verdict")
	var run := func(skill: ActionData) -> Array:
		var sim := _world(skill, [[2, 0, 45, 100]])
		sim.fighters[1].stats.max_health = 5000
		sim.fighters[1].health_milli = 5000000
		sim.fighters[1].stats.move_speed = 0
		return _go(sim, 110, [60])
	var with: Array = run.call(a)
	var base: Array = run.call(_skill("judgment_smite"))
	var echoes := func(events: Array) -> int:
		return events.filter(func(e): return e.get("type", "") == "echo").size()
	_check(echoes.call(with) == 1 and echoes.call(base) == 0, "the Combo on the pinned enemy adds the pillar's damage once")


func test_the_charge_capstones() -> void:
	var vanguard := _cap("crusaders_charge", "vanguard")
	var sim := _world(vanguard, [[1, 10, 0, 100]])
	sim.fighters[1].stats.move_speed = 0
	for i in 110:
		_tick(sim, i)
		if i == 24 and not sim.projectiles.is_empty():
			sim.fighters[1].pos = sim.projectiles[0].pos
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.id == &"uplifted", "an ally on the trail is uplifted")
	var base := _world(_skill("crusaders_charge"), [[1, 10, 0, 100]])
	for i in 110:
		_tick(base, i)
		if i == 24 and not base.projectiles.is_empty():
			base.fighters[1].pos = base.projectiles[0].pos
	_check(base.fighters[1].status_effect == null, "the plain trail does nothing for them")
	var back := _cap("crusaders_charge", "charge_back")
	_check(back.charge_back and back.move_frames == 36, "the charge is out and back")
	var s := _world(back, [])
	_go(s, 120)
	_check(absi(s.fighters[0].pos.y) < 1500, "the Crusader is back where he started (%s)" % [s.fighters[0].pos])
	var plain := _world(_skill("crusaders_charge"), [])
	_go(plain, 120)
	_check(plain.fighters[0].pos.y > 10000, "the plain charge ends far away (%s)" % [plain.fighters[0].pos])
	var mercy := _cap("crusaders_charge", "trail_of_mercy")
	_check(mercy.trail_action.damage == 0 and mercy.trail_action.projectile.heal_pulse == 10, "mercy")


func test_the_hammer_capstones() -> void:
	var leap := _cap("hammer_of_faith", "guardians_leap")
	var sim := _world(leap, [[1, 0, 60, 100], [2, 40, 90, 100]])
	sim.fighters[2].stats.max_health = 5000
	sim.fighters[2].health_milli = 5000000
	_go(sim, 90)
	_check(sim.fighters[0].pos.y < 5000, "the Crusader lands short of the ally, not past (%s)" % [sim.fighters[0].pos])
	_check(sim.fighters[2].taunt_ticks > 0, "and everything round the crater is taunted")
	var plain := _world(_skill("hammer_of_faith"), [[1, 0, 60, 100]])
	_go(plain, 90)
	_check(plain.fighters[0].pos.y > 10000, "the plain leap overshoots (%s)" % [plain.fighters[0].pos])
	var dawn := _cap("hammer_of_faith", "dawn_crater")
	var s := _world(dawn, [[1, 0, 195, 30]])
	var before := s.fighters[1].health_milli
	_go(s, 140)
	_check(_healed(s, 1, before) > 0, "an ally in the landing crater is mended")
	var b := _world(_skill("hammer_of_faith"), [[1, 0, 195, 30]])
	_go(b, 140)
	_check(_healed(b, 1, before) == 0, "the plain hammer mends no one")
	var meteor := _cap("hammer_of_faith", "meteor")
	var base := _skill("hammer_of_faith")
	_check(meteor.startup == base.startup + 40 and meteor.area_radius == base.area_radius * 2 and meteor.damage_percent > base.damage_percent * 19 / 10,
		"a longer wind-up, twice the crater, twice the blow")


func test_the_vow_capstones() -> void:
	var unbroken := _cap("vow_of_the_martyr", "unbroken_vow")
	_check(unbroken.active == 48, "the stance lasts twice as long")
	var other := _cap("vow_of_the_martyr", "vow_for_another")
	var sim := _world(other, [[1, 60, 0, 30]])
	var ally := sim.fighters[1].health_milli
	var me := sim.fighters[0].health_milli
	_go(sim, 20)
	_check(_healed(sim, 1, ally) > 0 and sim.fighters[0].health_milli == me, "the ally gets the heal")
	var reck := _cap("vow_of_the_martyr", "reckoning")
	var run := func(skill: ActionData) -> Array:
		var s := _world(skill, [[2, 0, 45, 100]])
		s.fighters[1].stats.max_health = 5000
		s.fighters[1].health_milli = 5000000
		s.fighters[1].stats.move_speed = 0
		var out := []
		for i in 90:
			_tick(s, i)
			if i == 10:
				s.fighters[0].health_milli -= 30000  # a blow taken during the stance
			for e in s.events:
				out.append(e.duplicate())
		return out
	var with: Array = run.call(reck)
	var base: Array = run.call(_skill("vow_of_the_martyr"))
	var bonus := with.filter(func(e): return e.get("type", "") == "echo")
	_check(bonus.size() == 1 and int(bonus[0].damage) >= 55, "the answer adds twice the 30 taken (%s)" % [bonus])
	_check(base.filter(func(e): return e.get("type", "") == "echo").is_empty(), "the plain vow adds nothing")


func test_the_avatar_capstones() -> void:
	var stone := _cap("avatar_of_dawn", "wings_of_stone")
	_check(stone.push_distance == 0, "no knockback")
	var s := _world(stone, [[2, 0, 80, 100]])
	s.fighters[1].stats.max_health = 5000
	s.fighters[1].health_milli = 5000000
	_go(s, 140)
	_check(s.fighters[1].taunt_ticks > 0, "the burst taunts")
	var mercy := _cap("avatar_of_dawn", "wings_of_mercy")
	var run := func(skill: ActionData) -> int:
		var sim := _world(skill, [[1, 160, 0, 30]])
		var before := sim.fighters[1].health_milli
		_go(sim, 140)
		return _healed(sim, 1, before)
	_check(run.call(mercy) > 0 and run.call(_skill("avatar_of_dawn")) == 0, "the heal reaches an ally 160 px away")
	var second := _cap("avatar_of_dawn", "second_dawn")
	var sim := _world(second, [[2, 0, 80, 100]])
	sim.fighters[1].stats.max_health = 5000
	sim.fighters[1].health_milli = 5000000
	var stood: Vector2i = sim.fighters[1].pos
	var hits := _hits_on(_go(sim, 170), 1)
	# (the burst throws the enemy back out of its reach since bug batch 6; a monster walks back in, this one is carried)
	sim.fighters[1].pos = stood
	hits.append_array(_hits_on(_go(sim, 170), 1))
	_check(hits.size() == 2, "the burst repeats (%s)" % [hits])


# --- Skill trees: the Supers ---

func _fat(sim: CombatSim, indices: Array) -> void:
	for k in indices:
		sim.fighters[k].stats.max_health = 5000
		sim.fighters[k].health_milli = 5000000
		sim.fighters[k].stats.move_speed = 0


func test_every_super_has_three_capstones_and_a_default() -> void:
	for id in ["holy_crusade", "sacred_flames", "seraphs_wrath", "templar_storm", "last_crusade"]:
		var a: ActionData = load(SUPERS + id + ".tres")
		var caps := SkillUpgrades.capstones(a)
		_check(caps.size() == 3, "%s has 3 capstones (%d)" % [id, caps.size()])
		var plain_ranks := 0
		var plain_nodes := 0
		for n in SkillUpgrades.nodes(a):
			if not SkillUpgrades.is_capstone(n):
				plain_ranks += int(n.ranks)
				plain_nodes += 1
		_check(plain_nodes == 3 and plain_ranks >= 6, "%s has 3 plain nodes of 6 ranks or more (%d, %d)" % [id, plain_nodes, plain_ranks])
		var default := SkillUpgrades.default_capstone(a)
		_check(SkillUpgrades.is_capstone(SkillUpgrades.node(a, default)), "%s names a default capstone (%s)" % [id, default])
		for c in caps:
			_check(SkillUpgrades.from_fx(a, c.fx).baked_from == a.data_path(), "%s: %s bakes" % [id, c.id])


func test_holy_crusade_line_and_capstones() -> void:
	var base: ActionData = load(SUPERS + "holy_crusade.tres")
	_check(base.part2 != null and base.part2.required_class == ActionData.WeaponClass.HOLY, "the knights are a Holy part")
	_check(_damage(base, 40, 100) > _damage(base, 40, 40), "Spirit grows the knights")
	var a := SkillUpgrades.from_fx(base, {})
	var sim := _world(a, [[2, 0, 70, 100], [2, 250, 70, 100], [2, -250, 70, 100]])
	_fat(sim, [1, 2, 3])
	var seen := {}
	for e in _go(sim, 70):
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			seen[e.target] = true
	_check(seen.size() == 3, "the line is as wide as the screen (%s)" % [seen.keys()])
	var hits := func(skill: ActionData) -> int:
		var s := _world(skill, [[2, 0, 70, 100]])
		_fat(s, [1])
		return _hits_on(_go(s, 70), 1).size()
	_check(hits.call(_cap_super("holy_crusade", "cavalry")) > hits.call(a), "Cavalry tramples more often")
	var pil := _cap_super("holy_crusade", "pilgrims")
	var s2 := _world(pil, [[1, 15, 120, 30]])
	var before := s2.fighters[1].health_milli
	_go(s2, 70)
	_check(_healed(s2, 1, before) > 0, "Pilgrims mend the ally the march passes")
	var banner := _cap_super("holy_crusade", "banner")
	_check(banner.after_zone != null and banner.after_zone_at_end, "the banner is planted at the end")
	var s3 := _world(banner, [[1, 0, 300, 30]])
	var b3 := s3.fighters[1].health_milli
	_go(s3, 160)
	_check(_healed(s3, 1, b3) > 0, "an ally at the end of the march is mended")
	_check(s3.fighters[1].buff != null and s3.fighters[1].buff.id == &"banner_blessing", "and hits harder")
	var s4 := _world(a, [[1, 0, 300, 30]])
	_go(s4, 160)
	_check(s4.fighters[1].buff == null, "the plain march gives no banner")


func test_sacred_flames_capstones() -> void:
	var base := SkillUpgrades.from_fx(load(SUPERS + "sacred_flames.tres"), {})
	var p: ProjectileData = base.projectile
	_check(p.radius_at(240) > p.radius_at(0) + 100, "the circle grows wider each second (%d to %d)" % [p.radius_at(0), p.radius_at(240)])
	var far := _world(base, [[2, 190, 0, 100]])
	_fat(far, [1])
	_go(far, 40)
	_check(far.fighters[1].health_milli == 5000000, "an enemy outside the first circle is not hit")
	_go(far, 200)
	_check(far.fighters[1].health_milli < 5000000, "the circle reaches him once it has grown")
	var pyre := _cap_super("sacred_flames", "pyre")
	var rows := [[2, 50, 0, 100], [2, 90, 0, 100], [1, -60, 0, 30]]
	var sim := _world(pyre, rows)
	_fat(sim, [1, 2])
	sim.fighters[1].health_milli = 3000  # about to die inside
	var plain := _world(base, rows)
	_fat(plain, [1, 2])
	plain.fighters[1].health_milli = 3000
	var fell := _go(sim, 60).any(func(e): return e.get("type", "") == "ko" and e.get("target", -1) == 1)
	_go(plain, 60)
	_check(fell, "the weak enemy dies")
	_check(sim.fighters[2].health_milli < plain.fighters[2].health_milli, "and bursts on its neighbour (%d vs %d)" % [sim.fighters[2].health_milli, plain.fighters[2].health_milli])
	_check(sim.fighters[3].health_milli > plain.fighters[3].health_milli, "and mends the party")
	var hearth := _cap_super("sacred_flames", "hearth")
	var h := _world(hearth, [[2, 50, 0, 100], [1, -60, 0, 30]])
	_fat(h, [1])
	var h_before := h.fighters[2].health_milli
	_go(h, 130)
	_check(h.fighters[1].health_milli == 5000000, "Hearth burns no one")
	_check(_healed(h, 2, h_before) > 0, "and mends the ally in the circle")
	var trial := _cap_super("sacred_flames", "trial_by_fire")
	var t := _world(trial, [[2, 50, 0, 100]])
	_fat(t, [1])
	_go(t, 60)
	_check(t.fighters[1].status_effect != null and t.fighters[1].status_effect.rooted and t.fighters[1].taunt_ticks > 0, "Rooted and taunted")


func test_seraphs_wrath_capstones() -> void:
	var base := SkillUpgrades.from_fx(load(SUPERS + "seraphs_wrath.tres"), {})
	_check(base.hail_percent > 0, "the seraph casts pillars of its own")
	var bursts := func(skill: ActionData) -> int:
		var s := _world(skill, [[2, 0, 200, 100], [2, 40, 230, 100]])
		_fat(s, [1, 2])
		return _go(s, 160).filter(func(e): return e.get("type", "") == "burst").size()
	_check(bursts.call(base) >= 4, "pillars fall on the enemies where you point (%d)" % bursts.call(base))
	var wings := _cap_super("seraphs_wrath", "six_wings")
	var sim := _world(wings, [[1, 60, 0, 30]])
	var before := sim.fighters[1].health_milli
	_go(sim, 200)
	_check(_healed(sim, 1, before) > 0, "the seraph mends the most wounded ally")
	var sword := _cap_super("seraphs_wrath", "flaming_sword")
	var s2 := _world(sword, [[2, 0, 45, 100]])
	_fat(s2, [1])
	_go(s2, 60, [40])
	_check(s2.fighters[0].buff != null and s2.fighters[0].buff.id == &"flaming_sword", "the sword is in hand")
	_check(s2.fighters[1].status_effect != null and s2.fighters[1].status_effect.id == &"burning", "and a Combo hit sets the enemy Burning")
	var temple := _cap_super("seraphs_wrath", "pillars_of_the_temple")
	var s3 := _world(temple, [[2, 0, 200, 100]])
	_fat(s3, [1])
	_go(s3, 60)
	_check(s3.rubble_count() >= 4, "the pillars stand as a ring (%d)" % s3.rubble_count())
	var s4 := _world(base, [[2, 0, 200, 100]])
	_go(s4, 60)
	_check(s4.rubble_count() == 0, "the plain wrath leaves none")


func test_templar_storm_capstones() -> void:
	var base := SkillUpgrades.from_fx(load(SUPERS + "templar_storm.tres"), {})
	var s := _world(base, [[2, 0, 50, 100], [2, 70, 20, 100]])
	_fat(s, [1, 2])
	var seen := {}
	for e in _go(s, 70):
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			seen[e.target] = true
	_check(seen.size() == 2, "each blow hits everyone around the target too (%s)" % [seen.keys()])
	var chain := _cap_super("templar_storm", "ball_and_chain")
	var c := _world(chain, [[2, 0, 50, 100]])
	_fat(c, [1])
	_go(c, 80)
	_check(c.fighters[1].tether_ticks > 0, "the target is chained")
	c.fighters[1].pos = c.fighters[0].pos + Vector2i(30000, 0)
	for k in 200:
		c.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var gap := (c.fighters[1].pos - c.fighters[0].pos).length()
	_check(gap < 20000, "and cannot get away (%d)" % gap)
	var mercy := _cap_super("templar_storm", "storm_of_mercy")
	var m := _world(mercy, [[2, 0, 50, 100], [1, -60, 0, 30]])
	_fat(m, [1])
	var before := m.fighters[2].health_milli
	_go(m, 70)
	_check(_healed(m, 2, before) > 0, "each blow mends the nearest ally")
	var blows := _cap_super("templar_storm", "hundred_blows")
	var count := func(skill: ActionData) -> int:
		var sim := _world(skill, [[2, 0, 50, 100]])
		_fat(sim, [1])
		sim.fighters[0].stats.infinite_specials = false
		sim.fighters[0].mana_milli = 50000  # five turns' worth
		return _hits_on(_go(sim, 400), 1).size()
	var with: int = count.call(blows)
	var without: int = count.call(base)
	_check(with > without * 3 / 2, "the storm goes on while Mana lasts (%d vs %d)" % [with, without])
	var drained := _world(blows, [[2, 0, 50, 100]])
	_fat(drained, [1])
	drained.fighters[0].stats.infinite_specials = false
	drained.fighters[0].mana_milli = 0
	_check(_hits_on(_go(drained, 400), 1).size() < with, "with no Mana to start with it goes on less")


func test_last_crusade_capstones() -> void:
	var base := SkillUpgrades.from_fx(load(SUPERS + "last_crusade.tres"), {})
	_check(base.after_zone != null, "the cross stays on the ground")
	var sim := _world(base, [[2, 60, 0, 100], [1, -80, 0, 30]])
	_fat(sim, [1])
	var ally := sim.fighters[2].health_milli
	_go(sim, 60)
	var health_at_60 := sim.fighters[1].health_milli
	for i in 200:
		sim.step([SimInput.new(), SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(sim.fighters[1].health_milli < health_at_60, "enemies on the cross keep burning")
	_check(_healed(sim, 2, ally) > 0, "and allies on it are mended")
	_check(not sim.projectiles.is_empty(), "the cross is still there after 4 seconds")
	var martyr := _cap_super("last_crusade", "martyrdom")
	var m := _world(martyr, [])
	_go(m, 20)
	m.fighters[0].health_milli = 100
	m._take_damage(m.fighters[0], 50000)
	m._check_ko(m.fighters[0], 0)
	_check(m.fighters[0].health_milli == m.fighters[0].max_health() * 500 and m.fighters[0].status != FighterState.Status.KO, "Martyrdom: up at half Health")
	m.fighters[0].health_milli = 100
	m._take_damage(m.fighters[0], 50000)
	m.events.clear()
	m._check_ko(m.fighters[0], 0)
	_check(m.events.any(func(e): return e.get("type", "") == "ko"), "but only once")
	var ring := _cap_super("last_crusade", "cathedral_of_steel")
	var r := _world(ring, [])
	_go(r, 30)
	_check(r.rubble_count() >= 4, "the cathedral's walls stand (%d)" % r.rubble_count())
	var asc := _cap_super("last_crusade", "ascension")
	var far := _world(asc, [[1, 700, 0, 30]])
	var far_before := far.fighters[1].health_milli
	_go(far, 40)
	_check(_healed(far, 1, far_before) > 0, "the heal reaches an ally 700 px away")
	var near := _world(base, [[1, 700, 0, 30]])
	_go(near, 40)
	_check(_healed(near, 1, far_before) == 0, "the plain Super's heal does not")


func test_capstones_are_rebuilt_and_saved() -> void:
	var keys := ["max_targets", "yank_px", "hit_heal", "blow_heal", "blow_more_percent", "kindle_px", "heal_per_hit", "charge_back",
		"leap_ally", "reckon_percent", "pyre_percent", "tether_seconds", "loop_mana", "after_zone_at_end", "ring_zone_px",
		"martyr_seconds", "startup", "active", "move_frames", "heal", "mana_cost", "rehit_interval", "taunt_ticks"]
	var seen := 0
	for dir in [SPECIALS, SUPERS]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".tres"):
				continue
			var base = load(dir + file)
			if not base is ActionData or SkillUpgrades.capstones(base).is_empty():
				continue
			if not str(base.required_class) in ["1", "3"] and base.requires_spirit == 0:
				continue
			for c in SkillUpgrades.capstones(base):
				if not (base.requires_strength > 0 or base.requires_spirit > 0):
					continue
				var a := SkillUpgrades.from_fx(base, c.fx)
				var b := SkillUpgrades.from_fx(load(a.baked_from), a.baked_fx.duplicate())
				seen += 1
				for k in keys:
					_check(a.get(k) == b.get(k), "%s %s: %s rebuilds" % [file, c.id, k])
	_check(seen >= 51, "the capstones of every Skill were rebuilt (%d)" % seen)
	# A saved state with a banner, a cross and a Hundred Blows running restores exactly.
	for pair in [["holy_crusade", "banner", 120], ["last_crusade", "martyrdom", 90], ["templar_storm", "hundred_blows", 100]]:
		var sim := _world(_cap_super(pair[0], pair[1]), [[2, 0, 50, 100], [1, 0, 200, 50]])
		_fat(sim, [1])
		_go(sim, pair[2])
		var saved := sim.save_state()
		var at := sim.snapshot()
		_go(sim, 30)
		sim.load_state(saved)
		_check(sim.snapshot() == at, "%s: a saved state restores exactly" % pair[1])
