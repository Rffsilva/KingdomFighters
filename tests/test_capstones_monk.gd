extends SceneTree
## Headless tests for the Monk's two-part hybrid Skills (Lotus Hook, Moonlit Fang, Bell Vault, Tethered Flash) and for
## the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md, "Monk"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_monk.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const WRAPS: WeaponData = preload("res://data/weapons/dawnfist_wraps/dawnfist_wraps.tres")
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
		test_lotus_hook,
		test_moonlit_fang,
		test_bell_vault,
		test_tethered_flash,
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


## Fighter 0 (team 1, at the origin, a Monk with the Dawnfist Wraps) uses `skill` on Special 1 (or, a Super, on the
## gauge) with the given Precision and Spirit; every row of `others` is [team, x px, y px, health percent] (fighter 1
## on): team 1 an ally, team 2 a dummy. Real stat rules, Mana full, health 50%.
func _world(skill: ActionData, others: Array, dex_points := 80, spirit_points := 80) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	_gauge = skill.is_gauge_move
	player.weapon = WRAPS
	if _gauge:
		player.supers = [skill]
	else:
		player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.dexterity = dex_points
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


func _sum(a: Array) -> int:
	var n := 0
	for v in a:
		n += int(v)
	return n


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, dex_points: int, spirit_points: int) -> int:
	var sim := _world(a, [], dex_points, spirit_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		var base := _damage(two, 40, 40)
		_check(_damage(two, 100, 40) > base, "%s: Precision grows the first part" % id)
		_check(_damage(two, 40, 100) > base, "%s: Spirit grows the second part" % id)
		var pure := two.duplicate()
		pure.part2 = null
		_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "%s: without the second part Spirit adds nothing" % id)
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		alone.cast_shape = pure.cast_shape
		alone.startup = pure.startup
		var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
		_check(absi(sum - base) <= 2, "%s: the two parts add up exactly (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Prec") and names.has("Spirit"), "%s asks Precision and Spirit (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.dexterity = 100
		weak.spirit = 0
		_check(not two.requirements_met(weak), "%s: no Spirit: not met" % id)
		weak.spirit = 100
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	var plain := _skill("crane_hook")
	var more := _skill("crane_hook", {"damage": 50})
	_check(more.damage_percent > plain.damage_percent, "the first part grows")
	_check(more.part2.damage > plain.part2.damage, "the second part grows")
	_check(load(SPECIALS + "crane_hook_lightning.tres").damage == plain.part2.damage, "the shared resource is untouched")


func test_lotus_hook() -> void:
	var a := _skill("crane_hook")
	var sim := _world(a, [[2, 0, 80, 100], [2, 40, 90, 100]])
	var y0 := sim.fighters[1].pos.y
	var events := _play(sim, 60)
	_check(_hits_on(events, 1).size() == 1, "the hook hits the first enemy once (%s)" % [_hits_on(events, 1)])
	_check(_hits_on(events, 2).is_empty(), "and only one enemy")
	_check(sim.fighters[1].pos.y < y0, "the hooked enemy is pulled in")
	_check(sim.fighters[1].mark_ticks > 0, "and Marked")


func test_moonlit_fang() -> void:
	var a := _skill("moon_fang")
	_check(a.after_zone != null and a.after_zone.projectile.heal_pulse > 0, "the line stays as a mending light")
	var sim := _world(a, [[2, 0, 160, 100], [1, 0, 150, 50]])
	var before := sim.fighters[2].health_milli
	var events := _play(sim, 160)
	_check(not _hits_on(events, 1).is_empty(), "the crescent cuts the enemy")
	_check(sim.fighters[2].health_milli > before, "the light mends the ally")


func test_bell_vault() -> void:
	var a := _skill("scythe_vault")
	_check(a.after_zone_at_end and a.after_zone != null, "a bell rings where you land")
	var sim := _world(a, [[2, 0, 175, 100], [1, 40, 150, 50]])
	var before := sim.fighters[2].health_milli
	var events := _play(sim, 140)
	_check(not _hits_on(events, 1).is_empty(), "the vault slices the enemy")
	_check(sim.fighters[2].health_milli > before, "the bell mends an ally near the landing")


func test_tethered_flash() -> void:
	var a := _skill("crescent_moon_flash")
	_check(a.mark_heal_percent > 0, "the crescents put the Mark of Life")
	var sim := _world(a, [[2, 0, 80, 100]])
	var events := _play(sim, 60)
	_check(_hits_on(events, 1).size() >= 3, "three crescents (%s)" % [_hits_on(events, 1)])
	_check(sim.fighters[1].mark_heal_percent > 0 and sim.fighters[1].mark_ticks > 0, "the enemy bears the Mark of Life")


func test_runs_are_deterministic() -> void:
	for id in ["crane_hook", "moon_fang", "scythe_vault", "crescent_moon_flash"]:
		var one := _world(_skill(id), [[2, 0, 90, 100], [1, 0, 150, 50]])
		var two := _world(_skill(id), [[2, 0, 90, 100], [1, 0, 150, 50]])
		_play(one, 120)
		_play(two, 120)
		_check(one.snapshot() == two.snapshot(), "%s: two runs end in the same state" % id)
