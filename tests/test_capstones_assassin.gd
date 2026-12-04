extends SceneTree
## Headless tests for the Assassin's Skill trees (docs/content/skill-tree-capstones-spec.md, "Assassin"): the three
## two-part hybrid Skills (Serpent Knife, Shade Rush, Lotus of Night: ActionData.part2) and every `asn_` fx key baked
## into the real Skill with SkillUpgrades.from_fx and played in the sim. Run with:
##   godot --headless --path . --script res://tests/test_capstones_assassin.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const KRIS: WeaponData = preload("res://data/weapons/rimeblood_kris/rimeblood_kris.tres")
const SPECIALS := "res://data/specials/"
const SUPERS := "res://data/supers/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_the_three_skills_hit,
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


## The real Skill `id` (a Special, or a Super with `super_kind`) with `fx` baked in.
func _skill(id: String, fx: Dictionary = {}, super_kind := false) -> ActionData:
	return SkillUpgrades.from_fx(load((SUPERS if super_kind else SPECIALS) + id + ".tres"), fx)


## Fighter 0 (team 1, an Assassin with a Ritual Dagger, at the origin) holds `skill` (Special 1, or the Super) and
## `second` (Special 2) with `dex` Dexterity and `int_points` Intelligence; every row of `others` is [x px, y px] of an
## enemy dummy, or [x, y, team]. Real stat rules.
func _world(skill: ActionData, others: Array, dex := 40, int_points := 40, second: ActionData = null, super_kind := false) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = KRIS
	if super_kind:
		player.supers = [skill]
		player.specials = [null, null]
	else:
		player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_super = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.dexterity = dex
	player.intelligence = int_points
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


## One tick: `presses` maps a tick to a button ("s1", "s2", "super", "normal"); `steer` ticks hold SOUTH.
func _tick(sim: CombatSim, i: int, presses: Dictionary, aim := SOUTH, steer := []) -> void:
	var p := SimInput.new()
	var key: String = presses.get(i, "")
	p.special_1 = key == "s1"
	p.special_2 = key == "s2"
	p.super_move = key == "super"
	p.normal = key == "normal"
	p.super_held = key == "super"
	p.move_dir = aim if key != "" or steer.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


## Plays `ticks` ticks and returns every event with its tick.
func _play(sim: CombatSim, ticks: int, presses := {0: "s1"}, steer := []) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, presses, SOUTH, steer)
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


func _sum(values: Array) -> int:
	var total := 0
	for v in values:
		total += int(v)
	return total


## Health lost (in whole points) by fighter `i` of `sim` since its full Health: every source counts (hits, bites, echoes).
func _lost(sim: CombatSim, i: int) -> int:
	return (sim.fighters[i].max_health() * 1000 - sim.fighters[i].health_milli) / 1000


## The statuses put on `target` in `events`, in order.
func _statuses_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "status" and e.get("target", -1) == target:
			out.append(str(e.status))
	return out


func _damage(a: ActionData, dex: int, int_points: int) -> int:
	var sim := _world(a, [], dex, int_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


# --- The three two-part Skills ---

const TWO_PART := ["viper_knife", "knifepoint_rush", "death_lotus"]


func test_part2_has_its_own_stat() -> void:
	for id in TWO_PART:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		_check(two.part2.required_class == ActionData.WeaponClass.MAGIC, "%s: the second part is Magic" % id)
		_check(two.required_class == ActionData.WeaponClass.RANGED, "%s: the first part is Ranged" % id)
		var base := _damage(two, 40, 40)
		_check(_damage(two, 100, 40) > base, "%s: Dexterity grows the first part" % id)
		_check(_damage(two, 40, 100) > base, "%s: Intelligence grows the second part" % id)
		var pure := two.duplicate()
		pure.part2 = null
		_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "%s: without the second part Intelligence adds nothing" % id)
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		# the cast power of the whole Skill wraps both parts
		alone.cast_shape = two.cast_shape
		alone.startup = two.startup
		var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
		_check(absi(sum - base) <= 2, "%s: the two parts add up (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in TWO_PART:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Prec") and names.has("Int"), "%s asks Dexterity and Intelligence (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.dexterity = 100
		weak.intelligence = 0
		_check(not two.requirements_met(weak), "%s: no Intelligence: not met" % id)
		weak.intelligence = 100
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	for id in TWO_PART:
		var plain := _skill(id)
		var more := _skill(id, {"damage": 50})
		_check(more.damage_percent > plain.damage_percent, "%s: the first part grows" % id)
		_check(more.part2.damage > plain.part2.damage, "%s: the second part grows" % id)
		_check((load(SPECIALS + id + ".tres") as ActionData).part2.damage == plain.part2.damage, "%s: the shared resource is untouched" % id)


func test_the_three_skills_hit() -> void:
	var knife := _skill("viper_knife")
	var sim := _world(knife, [[0, 120]])
	var events := _play(sim, 80)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "Serpent Knife: one hit (%s)" % [hits])
	_check(_statuses_on(events, 1).has("poisoned"), "Serpent Knife Poisons")
	var rush := _skill("knifepoint_rush")
	sim = _world(rush, [[0, 90]])
	events = _play(sim, 60)
	_check(_hits_on(events, 1).size() >= 1, "Shade Rush cuts")
	if _hits_on(events, 1).size() >= 1:
		var pure := rush.duplicate()
		pure.part2 = null
		var sim2 := _world(pure, [[0, 90]])
		var lost2 := _sum(_hits_on(_play(sim2, 60), 1))
		_check(_sum(_hits_on(events, 1)) > lost2, "the Shade's part adds damage (%d vs %d)" % [_sum(_hits_on(events, 1)), lost2])
	var lotus := _skill("death_lotus")
	sim = _world(lotus, [[0, 60]])
	events = _play(sim, 140)
	_check(_hits_on(events, 1).size() >= 1, "Lotus of Night hits")
	_check(_statuses_on(events, 1).has("slowed"), "Lotus of Night Slows (black frost)")
