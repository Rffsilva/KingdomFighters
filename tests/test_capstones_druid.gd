extends SceneTree
## Headless tests for the Druid's two-part hybrid Skills (Rootbreaker, Thornpath Charge, Pack Frenzy: ActionData.part2
## and a trail of another kind) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Druid"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_druid.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_rootbreaker_hits_and_roots,
		test_thornpath_trail_is_magic,
		test_pack_frenzy_bites_every_blow,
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


## Fighter 0 (team 1, at the origin) uses `skill` on Special 1 with Strength `str_points` and Intelligence
## `int_points`; every row of `others` is [x px, y px] of an enemy dummy. Real stat rules (the hybrid base on).
func _world(skill: ActionData, others: Array, str_points := 0, int_points := 0) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, null]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.strength = str_points
	player.intelligence = int_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = DUMMY.duplicate()
		stats.team = 2
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[0], row[1]), 4)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


func _tick(sim: CombatSim, i: int, presses: Array) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.move_dir = SOUTH if presses.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, [0])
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
func _damage(a: ActionData, str_points: int, int_points: int) -> int:
	var sim := _world(a, [], str_points, int_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	var two := _skill("oak_bash")
	_check(two.part2 != null, "Rootbreaker has a second part")
	var base := _damage(two, 40, 40)
	var more_str := _damage(two, 100, 40)
	var more_int := _damage(two, 40, 100)
	_check(more_str > base, "Strength grows the first part (%d vs %d)" % [more_str, base])
	_check(more_int > base, "Intelligence grows the second part (%d vs %d)" % [more_int, base])
	# The same Skill without its second part is a pure Strength blow: Intelligence changes nothing.
	var pure := two.duplicate()
	pure.part2 = null
	_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "without the second part Intelligence adds nothing")
	_check(_damage(pure, 40, 40) < base, "the second part adds its damage (%d vs %d)" % [_damage(pure, 40, 40), base])
	# The second part is a hit of its own kind: its damage equals what it would deal as a Skill by itself.
	var alone: ActionData = two.part2.duplicate()
	alone.is_special = true
	var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
	_check(absi(sum - base) <= 2, "the two parts add up exactly (%d + %d vs %d)" % [_damage(pure, 40, 40), _damage(alone, 40, 40), base])


func test_part2_requirements_count() -> void:
	var two: ActionData = load(SPECIALS + "oak_bash.tres")
	var names := []
	for pair in two.requirements():
		names.append(pair[0])
	_check(names.has("Str") and names.has("Int"), "Rootbreaker asks Strength and Intelligence (%s)" % [names])
	var weak: FighterStats = PLAYER.duplicate()
	weak.strength = 100
	weak.intelligence = 0
	_check(not two.requirements_met(weak), "no Intelligence: not met")
	weak.intelligence = 100
	_check(two.requirements_met(weak), "both stats: met")
	var charge: ActionData = load(SPECIALS + "bear_form_charge.tres")
	names.clear()
	for pair in charge.requirements():
		names.append(pair[0])
	_check(names.has("Str") and names.has("Int"), "Thornpath Charge asks both through its thorns (%s)" % [names])


func test_part2_damage_node_grows_both() -> void:
	var plain := _skill("oak_bash")
	var more := _skill("oak_bash", {"damage": 50})
	_check(more.damage_percent > plain.damage_percent, "the first part grows")
	_check(more.part2.damage > plain.part2.damage, "the second part grows")
	_check(load(SPECIALS + "oak_bash_roots.tres").damage == plain.part2.damage, "the shared resource is untouched")
	var charge := _skill("bear_form_charge", {"damage": 50})
	_check(charge.trail_action.damage > (load(SPECIALS + "bear_form_charge_tile.tres") as ActionData).damage, "the thorns grow too")


func test_rootbreaker_hits_and_roots() -> void:
	var a := _skill("oak_bash")
	var sim := _world(a, [[0, 50]], 40, 40)
	var events := _play(sim, 60)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "one hit (%s)" % [hits])
	if hits.size() == 1:
		var expect := (sim.hit_damage_milli(sim.fighters[0], a, true) + 500) / 1000
		var got: int = hits[0]
		# the hit is the whole Skill's damage (the dummy has no defense to speak of)
		_check(got > 0 and got <= expect, "the hit carries both parts (%d, Skill says %d)" % [got, expect])
		var pure := a.duplicate()
		pure.part2 = null
		var one := (sim.hit_damage_milli(sim.fighters[0], pure, true) + 500) / 1000
		_check(got > one * 0.9 and expect > one, "and more than the club alone (%d vs %d)" % [got, one])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "the roots hold the target")


func test_thornpath_trail_is_magic() -> void:
	var a := _skill("bear_form_charge")
	var sim := _world(a, [[0, 150]], 40, 40)
	var low := _world(a, [[0, 150]], 40, 0)
	var tile: ActionData = a.trail_action
	_check(tile != null and tile.required_class == ActionData.WeaponClass.MAGIC, "the thorns are a Magic part")
	_check(sim.hit_damage_milli(sim.fighters[0], tile, false) > low.hit_damage_milli(low.fighters[0], tile, false),
		"Intelligence grows the thorns")
	_check(sim.hit_damage_milli(sim.fighters[0], a, true) == low.hit_damage_milli(low.fighters[0], a, true),
		"and not the charge")
	var laid := 0
	for i in 80:
		_tick(sim, i, [0])
		laid = maxi(laid, sim.projectiles.size())
	_check(laid >= 2, "the charge lays thorns on its way (%d)" % laid)


func test_pack_frenzy_bites_every_blow() -> void:
	var a := _skill("mauling_frenzy")
	var plain := a.duplicate()
	plain.part2 = null
	plain.next_action = a.next_action.duplicate()
	plain.next_action.part2 = null
	var with := _world(a, [[0, 45]], 40, 40)
	var without := _world(plain, [[0, 45]], 40, 40)
	var ev_with := _hits_on(_play(with, 70), 1)
	var ev_without := _hits_on(_play(without, 70), 1)
	_check(ev_with.size() >= 3 and ev_with.size() == ev_without.size(), "a flurry of blows (%d vs %d)" % [ev_with.size(), ev_without.size()])
	if ev_with.size() >= 3 and ev_with.size() == ev_without.size():
		for k in ev_with.size():
			_check(ev_with[k] > ev_without[k], "blow %d carries a bite (%s vs %s)" % [k, ev_with, ev_without])
	_check(a.next_action != null and a.next_action.part2 != null, "the finishing blow bites too")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("mauling_frenzy"), [[0, 45]], 40, 40)
		var hits := _hits_on(_play(sim, 70), 1)
		out.append(hits)
	_check(out[0] == out[1], "the same run twice gives the same hits")
