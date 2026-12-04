extends SceneTree
## Headless tests for the Scholar: its two-part hybrid Skills (Illuminated Bolt and Owl of Mercy: ActionData.part2 whose
## second part heals, `sch_mends`) and the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Scholar"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_scholar.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SUPERS_DIR := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_heals_not_hurts,
		test_part2_requirements_count,
		test_illuminated_bolt,
		test_owl_of_mercy,
		test_mend_targets,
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


## The real Skill `id` with `fx` baked in. A Magic Skill gets the Neutral type for the test (it would need a Magic weapon
## in hand to start): it still scales by the Intelligence it requires.
func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)
	if a.required_class == ActionData.WeaponClass.MAGIC:
		a.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 (team 1, at the origin) has `skill` on Special 1 (and `second` on Special 2) with Intelligence `int_points`
## and Spirit `spirit_points`; every row of `others` is [x px, y px] of an enemy dummy, or [x, y, team] (team 1: an ally).
func _world(skill: ActionData, others: Array, int_points := 40, spirit_points := 40, second: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.intelligence = int_points
	player.spirit = spirit_points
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


func _all_hits(events: Array) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			out.append(int(e.damage))
	return out


func _of_type(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


## The heals (amounts) fighter 0's Skill gave to `target`.
func _heals_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "heal" and e.get("healer", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.amount))
	return out


func _sum(a: Array) -> int:
	var n := 0
	for x in a:
		n += int(x)
	return n


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, int_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], int_points, spirit_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


## The size (milli) of the second part's number, as the mend would heal it.
func _mend_number(a: ActionData, int_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], int_points, spirit_points)
	return sim._part_damage_milli(sim.fighters[0], a, a.part2, false)


func test_part2_heals_not_hurts() -> void:
	for id in ["ink_bolt", "hunting_owl"]:
		var a := _skill(id)
		_check(a.part2 != null and a.part2.sch_mends, "%s has a second part that heals" % id)
		_check(a.part2.required_class == ActionData.WeaponClass.HOLY, "%s: the mend is Holy" % id)
		var base := _damage(a, 40, 40)
		_check(_damage(a, 40, 100) == base, "%s: Spirit does not grow the damage (the first part is pure Intelligence)" % id)
		_check(_damage(a, 100, 40) > base, "%s: Intelligence grows the damage" % id)
		var heal := _mend_number(a, 40, 40)
		_check(_mend_number(a, 40, 100) > heal and heal > 0, "%s: Spirit grows the mend" % id)
		_check(_mend_number(a, 100, 40) == heal, "%s: Intelligence does not grow the mend" % id)
		var plain := a.duplicate()
		plain.part2 = null
		_check(_damage(plain, 40, 40) == base, "%s: the mend adds nothing to the damage number" % id)


func test_part2_requirements_count() -> void:
	for id in ["ink_bolt", "hunting_owl"]:
		var a: ActionData = load(SPECIALS + id + ".tres")
		var names := a.requirements().map(func(r): return r[0])
		_check(names.has("Int") and names.has("Spirit"), "%s asks for Intelligence and Spirit (%s)" % [id, names])


func test_illuminated_bolt() -> void:
	# An enemy 120 px south, a wounded ally close to it, the user 0 px.
	var a := _skill("ink_bolt")
	var sim := _world(a, [[0, 120], [0, 160, 1]], 40, 40)
	sim.fighters[2].health_milli = 5000 * 1000
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	var before := sim.fighters[2].health_milli
	var ev := _play(sim, 60)
	_check(not _hits_on(ev, 1).is_empty(), "the ink hits the enemy")
	var slowed: bool = sim.fighters[1].status_effect != null
	_check(slowed, "the ink Slows the enemy")
	_check(_sum(_heals_on(ev, 2)) > 0 and sim.fighters[2].health_milli > before, "the light mends the ally nearest to the enemy")
	_check(_heals_on(ev, 0).is_empty(), "and not the user, who stands farther")
	var plain := a.duplicate()
	plain.part2 = null
	var sim2 := _world(plain, [[0, 120], [0, 160, 1]], 40, 40)
	sim2.fighters[2].health_milli = 5000 * 1000
	var ev2 := _play(sim2, 60)
	_check(_heals_on(ev2, 2).is_empty(), "without the second part nothing is mended")
	_check(_hits_on(ev, 1) == _hits_on(ev2, 1), "the damage is the same either way")


func test_owl_of_mercy() -> void:
	var a := _skill("hunting_owl")
	var sim := _world(a, [[0, 160]], 40, 40)
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	var before := sim.fighters[0].health_milli
	var ev := _play(sim, 220)
	var hits := _hits_on(ev, 1)
	var heals := _heals_on(ev, 0)
	_check(hits.size() >= 2, "the owl strikes more than once (%d)" % hits.size())
	_check(heals.size() == hits.size(), "each strike mends the user once (%d heals, %d strikes)" % [heals.size(), hits.size()])
	_check(sim.fighters[0].health_milli > before, "the user is healed")
	var plain := a.duplicate()
	plain.part2 = null
	var sim2 := _world(plain, [[0, 160]], 40, 40)
	sim2.fighters[0].health_milli = sim2.fighters[0].max_health() * 500
	_play(sim2, 220)
	_check(sim2.fighters[0].health_milli == before, "the plain owl mends nobody")


## `sch_mend_who` picks who is mended: 1 the user, 2 the most wounded ally, 3 every ally near the user, 4 every ally
## near the enemy.
func test_mend_targets() -> void:
	var rows := [[0, 200], [60, 220, 1], [-60, 230, 1], [400, 400, 1]]
	var seen := {}
	for who in [1, 2, 3, 4]:
		var a := _skill("ink_bolt")
		a.part2 = a.part2.duplicate()
		a.part2.sch_mend_who = who
		var sim := _world(a, rows, 40, 40)
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
		sim.fighters[2].health_milli = 3000 * 1000
		sim.fighters[3].health_milli = 9000 * 1000
		var ev := _play(sim, 60)
		seen[who] = [_sum(_heals_on(ev, 0)), _sum(_heals_on(ev, 2)), _sum(_heals_on(ev, 3)), _sum(_heals_on(ev, 4))]
	_check(seen[1][0] > 0 and seen[1][1] == 0 and seen[1][2] == 0, "who 1: only the user (%s)" % [seen[1]])
	_check(seen[2][1] > 0 and seen[2][0] == 0 and seen[2][2] == 0, "who 2: the most wounded ally (%s)" % [seen[2]])
	_check(seen[3][0] > 0 and seen[3][1] > 0 and seen[3][2] > 0 and seen[3][3] == 0, "who 3: every ally near the user (%s)" % [seen[3]])
	_check(seen[4][1] > 0 and seen[4][2] > 0 and seen[4][0] == 0 and seen[4][3] == 0, "who 4: allies near the enemy (%s)" % [seen[4]])


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("ink_bolt"), [[0, 120], [0, 160, 1]], 40, 40)
		out.append(_play(sim, 60).map(func(e): return str(e)))
	_check(out[0] == out[1], "the same run twice gives the same events")
