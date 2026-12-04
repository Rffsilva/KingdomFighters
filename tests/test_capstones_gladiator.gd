extends SceneTree
## Headless tests for the Gladiator's two-part hybrid Skills (Cleave and Cast, Bladestorm, Pinning Chop: ActionData.part2,
## Strength first, Precision second) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Gladiator"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_gladiator.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const AXE: WeaponData = preload("res://data/weapons/bloodsand_axe/bloodsand_axe.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_cleave_and_cast,
		test_bladestorm,
		test_pinning_chop,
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


## The real Skill `id` with `fx` baked in.
func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)


## Fighter 0 (team 1, at the origin) has `skill` on Special 1 (and `second` on Special 2) with Strength `str_points` and
## Precision `dex_points`; every row of `others` is [x px, y px] of an enemy dummy, or [x, y, team]. Real stat rules.
func _world(skill: ActionData, others: Array, str_points := 0, dex_points := 0, second: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.weapon = AXE
	player.health_regen = false
	player.strength = str_points
	player.dexterity = dex_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = DUMMY.duplicate()
		stats.team = row[2] if row.size() > 2 else 2
		stats.health_regen = false
		stats.max_health = 20000
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[0], row[1]), 4)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## One tick: Special 1 pressed at the ticks in `presses`, Special 2 at `second`, the Combo at `normals`, aiming SOUTH.
func _tick(sim: CombatSim, i: int, presses: Array, normals := [], second := []) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.special_2 = second.has(i)
	p.normal = normals.has(i)
	p.move_dir = SOUTH if presses.has(i) or normals.has(i) or second.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, normals := [], second := [], presses := [0]) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, presses, normals, second)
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


func _of_type(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


func _damage(a: ActionData, str_points: int, dex_points: int) -> int:
	var sim := _world(a, [], str_points, dex_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		_check(two.part2.required_class == ActionData.WeaponClass.RANGED, "%s: the second part is Ranged" % id)
		var pure := two.duplicate()
		pure.part2 = null
		var base := _damage(two, 80, 80)
		var more_str := _damage(two, 160, 80)
		_check(more_str > base, "%s: Strength grows the first part (%d vs %d)" % [id, more_str, base])
		# Precision grows the second part (its own stat) on top of the amplifier that grows every hit.
		var grow_two := _damage(two, 80, 160) - base
		var grow_pure := _damage(pure, 80, 160) - _damage(pure, 80, 80)
		_check(grow_two > grow_pure, "%s: Precision grows the second part more (%d vs %d)" % [id, grow_two, grow_pure])
		# Strength changes only the first part: the same gain with or without the second part.
		var str_two := _damage(two, 160, 80) - base
		var str_pure := _damage(pure, 160, 80) - _damage(pure, 80, 80)
		_check(absi(str_two - str_pure) <= 2, "%s: Strength grows only the first part (%d vs %d)" % [id, str_two, str_pure])
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		var sum := _damage(pure, 80, 80) + _damage(alone, 80, 80)
		_check(absi(sum - base) <= 2, "%s: the two parts add up exactly (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Str") and names.has("Prec"), "%s asks Strength and Precision (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.strength = 200
		weak.dexterity = 0
		_check(not two.requirements_met(weak), "%s: no Precision: not met" % id)
		weak.dexterity = 200
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var plain := _skill(id)
		var more := _skill(id, {"damage": 50})
		_check(more.damage_percent > plain.damage_percent, "%s: the first part grows" % id)
		_check(more.part2.damage_percent > plain.part2.damage_percent, "%s: the second part grows" % id)
		_check((load(SPECIALS + id + "_" + {"gut_cleave": "hatchet", "whirling_halberd": "blades", "colossus_overhead": "javelin"}[id] + ".tres") as ActionData).damage_percent == plain.part2.damage_percent,
			"%s: the shared resource is untouched" % id)


func test_cleave_and_cast() -> void:
	var a := _skill("gut_cleave")
	var sim := _world(a, [[0, 50]], 80, 80)
	var events := _play(sim, 60)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "one hit (%s)" % [hits])
	if hits.size() == 1:
		var pure := a.duplicate()
		pure.part2 = null
		var one := (sim.hit_damage_milli(sim.fighters[0], pure, true) + 500) / 1000
		_check(hits[0] > one * 0.9 and hits[0] > 0, "the hit carries the hatchet too (%d vs %d)" % [hits[0], one])
	_check(not _of_type(events, "status").filter(func(e): return e.get("status", &"") == &"stunned").is_empty(),
		"the cleave lifts the enemy")


func test_bladestorm() -> void:
	var a := _skill("whirling_halberd")
	var plain := a.duplicate()
	plain.part2 = null
	var with := _hits_on(_play(_world(a, [[0, 45]], 80, 80), 70), 1)
	var without := _hits_on(_play(_world(plain, [[0, 45]], 80, 80), 70), 1)
	_check(with.size() >= 3 and with.size() == without.size(), "a spin of blows (%d vs %d)" % [with.size(), without.size()])
	if with.size() >= 3 and with.size() == without.size():
		for k in with.size():
			_check(with[k] > without[k], "blow %d flings a blade (%s vs %s)" % [k, with, without])


func test_pinning_chop() -> void:
	var a := _skill("colossus_overhead")
	var sim := _world(a, [[0, 60]], 80, 80)
	var hits := _hits_on(_play(sim, 80), 1)
	_check(hits.size() == 1 and hits[0] > 0, "one hit (%s)" % [hits])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "the javelin pins the enemy")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("whirling_halberd"), [[0, 45]], 80, 80)
		out.append(_hits_on(_play(sim, 70), 1))
	_check(out[0] == out[1], "same run, same hits (%s vs %s)" % [out[0], out[1]])
