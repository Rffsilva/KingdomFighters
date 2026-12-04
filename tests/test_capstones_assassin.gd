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
		test_every_tree_is_whole,
		test_shades_are_left,
		test_pools_are_left,
		test_the_serpent_of_nest_knife,
		test_shades_repeat_the_cut,
		test_a_shades_second_blade,
		test_hits_that_do_more,
		test_edges_and_the_twice_buff,
		test_hunters,
		test_contract,
		test_steal,
		test_swap,
		test_projectile_keys,
		test_raven_king,
		test_shadow_dance,
		test_thousand_shadows,
		test_eclipse,
		test_every_capstone_changes_its_skill,
		test_the_tiles_survive_state_codec,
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


## The real Skill `id` (a Special, or a Super with `super_kind`) with `fx` baked in.
func _skill(id: String, fx: Dictionary = {}, super_kind := false) -> ActionData:
	return SkillUpgrades.from_fx(load((SUPERS if super_kind else SPECIALS) + id + ".tres"), fx)


## Fighter 0 (team 1, an Assassin with a Ritual Dagger, at the origin) holds `skill` (Special 1, or the Super) and
## `second` (Special 2) with `dex` Dexterity and `int_points` Intelligence; every row of `others` is [x px, y px] of an
## enemy dummy, or [x, y, team]. Real stat rules.
func _world(skill: ActionData, others: Array, dex := 100, int_points := 100, second: ActionData = null, super_kind := false) -> CombatSim:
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


# --- Helpers for the capstones ---

func _units() -> int:
	return CombatSim.UNITS_PER_PX


## The Shades (ProjectileData.shade) the user of `sim` has out.
func _shades(sim: CombatSim) -> Array:
	return AssassinRules.shades_of(sim, 0)


## A Shade tile (the one a capstone leaves) of `seconds`, ready to be planted with `_plant`.
func _shade_tile(seconds := 20) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + "knifepoint_rush.tres"), {"asn_shade": seconds, "asn_shade_damage": 0}).companion


func _plant(sim: CombatSim, tile: ActionData, at: Vector2i) -> void:
	sim._spawn_tile(0, sim.fighters[0], tile, at)


func _kills(events: Array, target: int) -> int:
	return events.filter(func(e): return e.get("type", "") == "ko" and e.get("target", -1) == target).size()


func _statuses(f: FighterState) -> String:
	return str(f.status_effect.id) if f.status_effect != null and f.status_ticks > 0 else ""


func _planted(sim: CombatSim, suffix: String) -> int:
	var n := 0
	for p in sim.projectiles:
		if str(p.action.id).ends_with(suffix):
			n += 1
	return n


func _tree_shape(path: String) -> Array:
	var tree: Dictionary = SkillUpgrades.data().get("trees", {}).get(path, {})
	var caps := 0
	var ranks := 0
	for n in tree.get("nodes", []):
		if n.get("capstone", false):
			caps += 1
		else:
			ranks += int(n.ranks)
	return [caps, ranks, str(tree.get("default_capstone", ""))]


# --- The trees ---

func test_every_tree_is_whole() -> void:
	for id in ["viper_knife", "shadow_cat", "knifepoint_rush", "black_frost", "serpent_coil", "umbral_step", "death_lotus",
			"nightmare_cat", "assassinate", "viper_nest", "shadow_clones", "ghost_kunai"]:
		var shape := _tree_shape(SPECIALS + id + ".tres")
		_check(shape[0] == 3 and shape[1] == 10 and shape[2] != "", "%s: 3 capstones, 10 ranks, a default (%s)" % [id, shape])
	for id in ["raven_storm", "shadow_dance", "final_contract", "thousand_shadows", "eclipse"]:
		var shape := _tree_shape(SUPERS + id + ".tres")
		_check(shape[0] == 3 and shape[1] >= 6 and shape[2] != "", "%s: 3 capstones, 6 ranks or more, a default (%s)" % [id, shape])


# --- Tiles ---

func test_shades_are_left() -> void:
	# Cat's Shadow: where the cat's time ends. Shade Marker: where the kunai ends. Standing Shade: where the rush ends.
	var cases := [
		["shadow_cat", {"asn_shade": 5, "asn_at": "end", "asn_shade_damage": 8}, 520],
		["ghost_kunai", {"asn_shade": 5, "asn_at": "end", "asn_shade_damage": 8}, 130],
		["knifepoint_rush", {"asn_shade": 5, "asn_at": "move_end", "asn_shade_damage": 10}, 40],
	]
	for row in cases:
		var with := _world(_skill(row[0], row[1]), [[0, 200]])
		var without := _world(_skill(row[0]), [[0, 200]])
		_play(with, row[2])
		_play(without, row[2])
		_check(_shades(with).size() >= 1, "%s leaves a Shade (%d)" % [row[0], _shades(with).size()])
		_check(_shades(without).is_empty(), "%s leaves none without the capstone" % row[0])
	# Messenger: each raven of the Super becomes a Shade where its time ends.
	var raven := _skill("raven_storm", {"asn_shade": 6, "asn_at": "end", "asn_shade_damage": 10}, true)
	var sim := _world(raven, [[0, 200]], 100, 100, null, true)
	_play(sim, 560, {0: "super"})
	_check(_shades(sim).size() >= 1, "Messenger: a raven became a Shade (%d)" % _shades(sim).size())


func test_pools_are_left() -> void:
	var cases := [
		["black_frost", {"asn_zone": 4, "asn_at": "start", "asn_zone_radius": 60, "asn_zone_damage": 4, "asn_zone_status": "slowed"}],
		["umbral_step", {"asn_zone": 5, "asn_at": "start", "asn_zone_radius": 70, "asn_zone_damage": 4, "asn_zone_status": "slowed"}],
		["death_lotus", {"asn_zone": 4, "asn_at": "start", "asn_zone_radius": 110, "asn_zone_damage": 4, "asn_zone_status": "slowed"}],
	]
	for row in cases:
		var with := _world(_skill(row[0], row[1]), [[0, 40]])
		var without := _world(_skill(row[0]), [[0, 40]])
		_play(with, 130)
		_play(without, 130)
		_check(_planted(with, "_asn_zone") == 1, "%s leaves one pool (%d)" % [row[0], _planted(with, "_asn_zone")])
		_check(_planted(without, "_asn_zone") == 0, "%s leaves none without it" % row[0])
	# The pool hurts whoever stands in it.
	var sim := _world(_skill("umbral_step", {"asn_zone": 5, "asn_at": "start", "asn_zone_radius": 70, "asn_zone_damage": 40, "asn_zone_status": "slowed"}), [[0, 20]])
	var events := _play(sim, 120)
	_check(_hits_on(events, 1).size() >= 1, "the pool hits the enemy standing in it (%s)" % [_hits_on(events, 1)])


func test_the_serpent_of_nest_knife() -> void:
	var skill := _skill("viper_knife", {"asn_shade": 6, "asn_look": "serpent", "asn_shade_status": "poisoned", "asn_shade_damage": 6})
	var sim := _world(skill, [[0, 200]])
	_play(sim, 80)
	var serpents := 0
	for p in sim.projectiles:
		if p.action.projectile.familiar and p.action.projectile.familiar_look == &"serpent":
			serpents += 1
	_check(serpents == 1, "a serpent hunts on (%d)" % serpents)
	_check(_shades(sim).is_empty(), "and it is no Shade")


# --- Shades repeat ---

func test_shades_repeat_the_cut() -> void:
	# Echo Rush and the others: a Shade stands by an enemy the Skill does not reach; with the capstone it is cut anyway.
	var cases := [["knifepoint_rush", {"asn_cut": 70, "asn_cut_radius": 70}, 50],
		["black_frost", {"asn_cut": 60, "asn_cut_radius": 60}, 40],
		["death_lotus", {"asn_cut": 40, "asn_cut_radius": 110}, 150],
		["serpent_coil", {"asn_cut": 100, "asn_cut_radius": 70, "asn_cut_count": 1}, 150]]
	for row in cases:
		var with := _world(_skill(row[0], row[1]), [[400, 0]])
		var without := _world(_skill(row[0]), [[400, 0]])
		for sim in [with, without]:
			_plant(sim, _shade_tile(), sim.fighters[1].pos)
		var a := _lost(with, 1)
		_play(with, row[2] + 130)
		_play(without, row[2] + 130)
		_check(_lost(with, 1) > _lost(without, 1), "%s: the Shade's cut lands (%d vs %d)" % [row[0], _lost(with, 1), _lost(without, 1)])
	# The nearest `count` Shades only: with two Shades and count 1, one cut lands.
	var two := _world(_skill("black_frost", {"asn_cut": 60, "asn_cut_radius": 60, "asn_cut_count": 1}), [[400, 0], [-400, 0]])
	_plant(two, _shade_tile(), two.fighters[1].pos)
	_plant(two, _shade_tile(), two.fighters[2].pos)
	_play(two, 100)
	var hurt := 0
	for k in [1, 2]:
		if _lost(two, k) > 0:
			hurt += 1
	_check(hurt == 1, "count 1: one of two Shades cuts (%d)" % hurt)
	# Army of Me: inside the copy window a Special is also cut by the Shades.
	var army := _world(_skill("viper_knife"), [[400, 0]])
	var calm := _world(_skill("viper_knife"), [[400, 0]])
	for sim in [army, calm]:
		_plant(sim, _shade_tile(), sim.fighters[1].pos)
	army.fighters[0].asn_copy_ticks = 400
	army.fighters[0].asn_copy_percent = 50
	_play(army, 60)
	_play(calm, 60)
	_check(_lost(army, 1) > _lost(calm, 1), "a Special inside the copy window is cut by the Shade (%d vs %d)" % [_lost(army, 1), _lost(calm, 1)])
	var head := _skill("thousand_shadows", {"asn_copy": 8, "asn_copy_percent": 50}, true)
	_check(head.asn_copy_seconds == 8 and head.asn_copy_percent == 50, "Army of Me opens the window")
	var sim := _world(head, [[0, 60]], 100, 100, null, true)
	_play(sim, 20, {0: "super"})
	_check(sim.fighters[0].asn_copy_ticks > 0, "the copy window is open after the Super starts")


func test_a_shades_second_blade() -> void:
	var with := _world(_skill("assassinate", {"asn_blade": 60}), [[0, 190]])
	var without := _world(_skill("assassinate"), [[0, 190]])
	for sim in [with, without]:
		_plant(sim, _shade_tile(), Vector2i(0, -300) * _units())
		_play(sim, 60)
	_check(_lost(with, 1) > _lost(without, 1), "a Shade strikes the target again (%d vs %d)" % [_lost(with, 1), _lost(without, 1)])
	var alone := _world(_skill("assassinate", {"asn_blade": 60}), [[0, 190]])
	var base := _world(_skill("assassinate"), [[0, 190]])
	_play(alone, 60)
	_play(base, 60)
	_check(_lost(alone, 1) == _lost(base, 1), "no Shade, no second blade")


# --- Hits that do more ---

func test_hits_that_do_more() -> void:
	var sim := _world(_skill("assassinate", {"asn_prey": 50, "asn_beast": 100, "asn_blood": 100, "asn_finale": 40}), [[0, 80], [0, 160], [300, 0]])
	var a: ActionData = sim.fighters[0].stats.specials[0]
	var f := sim.fighters[0]
	var t := sim.fighters[1]
	_check(AssassinRules.more_percent(sim, f, 0, t, a) == 0, "nothing more at full Health, with no status and no beast")
	sim.apply_status(t, load("res://data/statuses/poisoned.tres"))
	_check(AssassinRules.more_percent(sim, f, 0, t, a) == 50 + 40, "under a status: 50%% more, and 40%% for the one enemy under a status (%d)" % AssassinRules.more_percent(sim, f, 0, t, a))
	sim.apply_status(sim.fighters[2], load("res://data/statuses/bleeding.tres"))
	_check(AssassinRules.more_percent(sim, f, 0, t, a) == 50 + 80, "the finale counts every afflicted enemy (%d)" % AssassinRules.more_percent(sim, f, 0, t, a))
	f.health_milli = f.max_health() * 1000 / 5
	_check(AssassinRules.more_percent(sim, f, 0, t, a) == 50 + 80 + 80, "at 20%% Health: 80%% more (%d)" % AssassinRules.more_percent(sim, f, 0, t, a))
	_plant(sim, _shade_tile(), t.pos)
	_check(AssassinRules.more_percent(sim, f, 0, t, a) == 50 + 80 + 80 + 100, "a beast on the target: 100%% more (%d)" % AssassinRules.more_percent(sim, f, 0, t, a))
	_check(AssassinRules.more_percent(sim, f, 0, sim.fighters[3], a) == 80 + 80, "the beast is not on the other enemy (%d)" % AssassinRules.more_percent(sim, f, 0, sim.fighters[3], a))
	# Played: Blood Price cuts deeper when the user is hurt.
	var hurt := _world(_skill("final_contract", {"asn_blood": 100}, true), [[0, 230]], 100, 100, null, true)
	var well := _world(_skill("final_contract", {"asn_blood": 100}, true), [[0, 230]], 100, 100, null, true)
	hurt.fighters[0].health_milli = hurt.fighters[0].max_health() * 1000 / 5
	_play(hurt, 40, {0: "super"})
	_play(well, 40, {0: "super"})
	_check(_lost(hurt, 1) > _lost(well, 1) * 15 / 10, "Blood Price: a hurt user cuts deeper (%d vs %d)" % [_lost(hurt, 1), _lost(well, 1)])


func test_edges_and_the_twice_buff() -> void:
	for pair in [["asn_killing_frost", "slowed"], ["asn_easy_prey", "rooted"]]:
		var edge: BuffData = load("res://data/statuses/%s.tres" % pair[0])
		_check(edge.asn_edge_need == StringName(pair[1]) and edge.asn_edge_percent > 0, "%s needs %s" % [pair[0], pair[1]])
		var with := _world(_skill("viper_knife"), [[0, 80]])
		var without := _world(_skill("viper_knife"), [[0, 80]])
		with.fighters[0].buff = edge
		with.fighters[0].buff_ticks = 400
		for sim in [with, without]:
			sim.apply_status(sim.fighters[1], load("res://data/statuses/%s.tres" % pair[1]))
			_play(sim, 60)
		_check(_lost(with, 1) > _lost(without, 1), "%s: more damage to a %s enemy (%d vs %d)" % [pair[0], pair[1], _lost(with, 1), _lost(without, 1)])
		var other := _world(_skill("viper_knife"), [[0, 80]])
		other.fighters[0].buff = edge
		other.fighters[0].buff_ticks = 400
		var plain := _world(_skill("viper_knife"), [[0, 80]])
		_play(other, 60)
		_play(plain, 60)
		_check(_lost(other, 1) == _lost(plain, 1), "%s: no more damage to an enemy under no status" % pair[0])
	# Under the Eclipse: the knife strikes a second time.
	var twice := _world(_skill("viper_knife"), [[0, 80]])
	twice.fighters[0].buff = load("res://data/statuses/asn_eclipse.tres")
	twice.fighters[0].buff_ticks = 400
	var events := _play(twice, 60)
	_check(events.filter(func(e): return e.get("type", "") == "echo").size() >= 1, "the knife strikes twice under the eclipse")
	var plain2 := _world(_skill("viper_knife"), [[0, 80]])
	_play(plain2, 60)
	_check(_lost(twice, 1) > _lost(plain2, 1), "and it hurts more (%d vs %d)" % [_lost(twice, 1), _lost(plain2, 1)])


func test_hunters() -> void:
	var skill := _skill("shadow_cat", {"asn_hunt": true, "asn_prey": 50})
	_check(skill.projectile.asn_prey and skill.asn_prey_percent == 50, "the cat hunts the afflicted and claws them harder")
	_check(not (load(SPECIALS + "shadow_cat_projectile.tres") as ProjectileData).asn_prey, "the shared projectile is untouched")
	# The cat goes to the afflicted enemy first even though another stands nearer.
	var first_target := {}
	for key in ["hunt", "plain"]:
		var sim := _world(_skill("shadow_cat", {"asn_hunt": true, "asn_prey": 50} if key == "hunt" else {}), [[150, 0], [-300, 0]])
		sim.apply_status(sim.fighters[2], load("res://data/statuses/slowed.tres"), 400)
		var events := _play(sim, 200)
		first_target[key] = -1
		for e in events:
			if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
				first_target[key] = int(e.target)
				break
	_check(first_target["hunt"] == 2, "the hunting cat goes to the afflicted enemy first (%s)" % [first_target])
	_check(first_target["plain"] != 2, "the plain cat goes to the nearer one (%s)" % [first_target])
	var more := _world(_skill("shadow_cat", {"asn_prey": 50}), [[0, 60]])
	var base := _world(_skill("shadow_cat"), [[0, 60]])
	for sim in [more, base]:
		sim.apply_status(sim.fighters[1], load("res://data/statuses/poisoned.tres"), 600)
		_play(sim, 300)
	_check(_lost(more, 1) > _lost(base, 1), "the cat claws an afflicted enemy harder (%d vs %d)" % [_lost(more, 1), _lost(base, 1)])


# --- Contract and steal ---

func test_contract() -> void:
	var with := _world(_skill("assassinate", {"asn_contract": 6}), [[0, 190]])
	var without := _world(_skill("assassinate"), [[0, 190]])
	var falls := 0
	for sim in [with, without]:
		sim.fighters[0].stats.infinite_specials = false
		sim.fighters[1].health_milli = 500
		falls += _kills(_play(sim, 40), 1)
	_check(falls == 2, "the target falls")
	_check(with.fighters[0].mana_milli > without.fighters[0].mana_milli, "the contract pays the Mana back (%d vs %d)" % [with.fighters[0].mana_milli, without.fighters[0].mana_milli])
	# A contract on a target that lives does nothing, and runs out.
	var lives := _world(_skill("assassinate", {"asn_contract": 6}), [[0, 190]])
	lives.fighters[0].stats.infinite_specials = false
	_play(lives, 30)
	_check(lives.fighters[1].asn_contract_ticks > 0 and lives.fighters[1].health_milli > 0, "the target carries the contract")
	for i in 400:
		_tick(lives, 100 + i, {})
	_check(lives.fighters[1].asn_contract_ticks == 0, "and it runs out")
	# Fine Print: the contract passes to the next enemy.
	var pass_on := _world(_skill("assassinate", {"asn_contract": 6, "asn_pass": 1}), [[0, 190], [0, 300]])
	pass_on.fighters[0].stats.infinite_specials = false
	pass_on.fighters[1].health_milli = 500
	_play(pass_on, 40)
	_check(pass_on.fighters[2].asn_contract_ticks > 0 and pass_on.fighters[2].asn_contract_left == 0, "the contract passed to the other enemy")
	# Final Contract pays its bar back.
	var bars := _world(_skill("final_contract", {}, true), [[0, 230]], 100, 100, null, true)
	bars.fighters[0].stats.infinite_super = false
	bars.fighters[0].super_milli = bars.super_max_milli(bars.fighters[0])
	var full := bars.fighters[0].super_milli
	bars.fighters[1].health_milli = 500
	var killed := _kills(_play(bars, 40, {0: "super"}), 1)
	_check(killed == 1 and bars.fighters[0].super_milli >= full, "Final Contract paid back its bar (%d of %d)" % [bars.fighters[0].super_milli, full])
	var kept := _world(_skill("final_contract", {}, true), [[0, 230]], 100, 100, null, true)
	kept.fighters[0].stats.infinite_super = false
	kept.fighters[0].super_milli = kept.super_max_milli(kept.fighters[0])
	_play(kept, 40, {0: "super"})
	_check(kept.fighters[0].super_milli < full, "without a kill the bar stays spent")


func test_steal() -> void:
	var with := _world(_skill("raven_storm", {}, true), [[0, 100]], 100, 100, null, true)
	var without_skill: ActionData = _skill("raven_storm", {}, true).duplicate()
	without_skill.asn_steal_percent = 0
	var without := _world(without_skill, [[0, 100]], 100, 100, null, true)
	for sim in [with, without]:
		sim.fighters[0].stats.infinite_specials = false
		sim.fighters[0].mana_milli = 0
		_play(sim, 240, {0: "super"})
	_check(with.fighters[0].mana_milli > without.fighters[0].mana_milli, "the ravens steal Mana (%d vs %d)" % [with.fighters[0].mana_milli, without.fighters[0].mana_milli])
	_check((load(SUPERS + "raven_storm.tres") as ActionData).asn_steal_percent == 25, "the shared Super is untouched")


# --- Swap and the projectile keys ---

func test_swap() -> void:
	var results := {}
	for key in ["swap", "plain"]:
		var sim := _world(_skill("umbral_step", {"asn_swap": true} if key == "swap" else {}), [])
		_plant(sim, _shade_tile(), Vector2i(0, 200) * _units())
		_play(sim, 40)
		var near := 999999
		for p in _shades(sim):
			near = mini(near, (p.pos - Vector2i.ZERO).length() / _units())
		results[key] = [sim.fighters[0].pos.y / _units(), near]
	_check(results["swap"][0] > 100 and results["plain"][0] > 100, "the user rises at the Shade (%s)" % [results])
	_check(results["swap"][1] < results["plain"][1], "the Shade stands where the user began (%s)" % [results])


func test_projectile_keys() -> void:
	var base := _skill("shadow_clones")
	var lasting := _skill("shadow_clones", {"asn_lasting": 100})
	_check(lasting.projectile.lifetime == base.projectile.lifetime * 2 and lasting.projectile.max_hits == base.projectile.max_hits * 2, "Long Night doubles the time and the hits")
	var stay := _skill("shadow_clones", {"asn_stay": true})
	_check(stay.projectile.seek_range == 0 and base.projectile.seek_range > 0, "Bodyguards never hunt")
	var legion := _skill("shadow_clones", {"count": 5, "count_percent": 70})
	_check(legion.projectile.orbit_count == 5 and legion.damage < base.damage, "Legion: five Shades, each weaker")
	# Steel Lotus: twice the knives.
	var twice := _skill("death_lotus", {"asn_no_part2": true, "asn_no_status": true, "asn_rehit": 100})
	var plain := _skill("death_lotus")
	_check(twice.part2 == null and twice.hit_status == null and plain.part2 != null, "Steel Lotus: no frost")
	var a := _world(twice, [[0, 60]])
	var b := _world(plain, [[0, 60]])
	var ha := _hits_on(_play(a, 160), 1).size()
	var hb := _hits_on(_play(b, 160), 1).size()
	_check(ha > hb, "Steel Lotus throws more knives (%d vs %d)" % [ha, hb])
	# Twin Fangs: no serpent, two knives.
	var fangs := _skill("viper_knife", {"asn_no_part2": true, "twin": 30, "twin_percent": 100, "status": 100})
	_check(fangs.part2 == null and fangs.twin_px == 30, "Twin Fangs: no serpent, a second knife")
	var sim := _world(fangs, [[30, 120], [-30, 120]])
	var events := _play(sim, 80)
	_check(_hits_on(events, 1).size() + _hits_on(events, 2).size() >= 2, "both knives hit")
	# Thousand Cuts: the flurry shrinks and hits harder.
	var cuts := _skill("thousand_shadows", {"asn_focus": 150, "asn_focus_radius": 60}, true)
	var wide := _skill("thousand_shadows", {}, true)
	_check(cuts.area_radius == 60 and cuts.damage_percent == wide.damage_percent * 5 / 2, "Thousand Cuts: 60 px, 150%% harder (%d, %d)" % [cuts.area_radius, cuts.damage_percent])


func test_raven_king() -> void:
	var king := _skill("raven_storm", {"asn_ride": 260, "asn_ride_burst": 600}, true)
	_check(king.projectile == null and king.move_distance == 260, "no flock, a ride")
	var sim := _world(king, [[0, 250]], 100, 100, null, true)
	var events := _play(sim, 80, {0: "super"})
	_check(sim.fighters[0].pos.y > 200 * _units(), "the user dives toward where it aims (%d)" % [sim.fighters[0].pos.y / _units()])
	_check(_hits_on(events, 1).size() >= 1, "and lands on the enemy it dives onto (%s)" % [_hits_on(events, 1)])


# --- Supers ---

func test_shadow_dance() -> void:
	var dance := _skill("shadow_dance", {}, true)
	var links := 1
	var link := dance
	while link.next_action != null:
		link = link.next_action
		links += 1
	_check(links == 5, "five dashes (%d)" % links)
	var sim := _world(dance, [[0, 300]], 100, 100, null, true)
	var seen := {}
	var unseen := false
	for i in 120:
		_tick(sim, i, {0: "super"}, SOUTH, [])
		if sim.fighters[0].action != null:
			seen[str(sim.fighters[0].action.id)] = true
		unseen = unseen or sim.fighters[0].unseen_ticks > 0
	_check(seen.has("shadow_dance_5"), "the dance goes through all five dashes (%s)" % [seen.keys()])
	_check(unseen, "the field goes dark: the dancer is unseen")
	_check(sim.fighters[0].pos.y > 300 * _units(), "five dashes of 150 px (to the arena wall) (%d)" % [sim.fighters[0].pos.y / _units()])
	# The stick steers each dash: held EAST, the dance goes east.
	var east := _world(_skill("shadow_dance", {}, true), [], 100, 100, null, true)
	for i in 120:
		var p := SimInput.new()
		p.super_move = i == 0
		p.super_held = i == 0
		p.move_dir = Facing.from_offset(1, 0)
		var inputs: Array[SimInput] = [p]
		east.step(inputs)
	_check(east.fighters[0].pos.x > 400 * _units() and absi(east.fighters[0].pos.y) < 150 * _units(), "held east, the dance goes east (%s)" % [east.fighters[0].pos / _units()])
	# Dance Partners: a Shade at every stop; Pitch Black: one pool; Blade Waltz: Bleeding and the finale.
	var fx := {"asn_links_shade": 8, "asn_links_at": "move_end", "asn_links_shade_damage": 8, "asn_tail_cut": 80, "asn_tail_cut_radius": 90}
	var partners := _skill("shadow_dance", fx, true)
	var s2 := _world(partners, [[0, 300]], 100, 100, null, true)
	_play(s2, 110, {0: "super"})
	_check(_shades(s2).size() >= 4, "a Shade at the stops (%d)" % _shades(s2).size())
	var tail := partners
	while tail.next_action != null:
		tail = tail.next_action
	_check(tail.asn_cut_percent == 80 and partners.asn_cut_percent == 0, "the last dash repeats the dance")
	var black := _skill("shadow_dance", {"asn_tail_zone": 6, "asn_tail_at": "move_end", "asn_tail_zone_radius": 130, "asn_tail_zone_damage": 6,
		"asn_tail_zone_status": "poisoned", "asn_tail_zone_core": "slowed"}, true)
	var s3 := _world(black, [[0, 300]], 100, 100, null, true)
	_play(s3, 110, {0: "super"})
	_check(_planted(s3, "_asn_zone") == 1, "one pool at the last stop (%d)" % _planted(s3, "_asn_zone"))
	var waltz := _skill("shadow_dance", {"asn_links_status": "bleeding", "asn_tail_finale": 50}, true)
	var wl := waltz
	var bleeding := 0
	while wl != null:
		bleeding += 1 if wl.hit_status != null and wl.hit_status.id == &"bleeding" else 0
		wl = wl.next_action
	_check(bleeding == 5, "every dash makes Bleed (%d)" % bleeding)
	var last := waltz
	while last.next_action != null:
		last = last.next_action
	_check(last.asn_finale_percent == 50 and waltz.asn_finale_percent == 0, "the last dash hits harder for each afflicted enemy")


func test_thousand_shadows() -> void:
	var sim := _world(_skill("thousand_shadows", {}, true), [[0, 60]], 100, 100, null, true)
	_play(sim, 90, {0: "super"})
	_check(_shades(sim).size() == 6, "the shadows stay as six Shades (%d)" % _shades(sim).size())
	var night := _skill("thousand_shadows", {"asn_links_status": "slowed", "unseen": 6}, true)
	_check(night.hit_status.id == &"slowed" and night.next_action.hit_status.id == &"slowed" and night.next_action.unseen_seconds == 6, "Night Without End: Slowed, unseen")


func test_eclipse() -> void:
	var sim := _world(_skill("eclipse", {}, true), [[0, 200]], 100, 100, null, true)
	_play(sim, 30, {0: "super"})
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.id == &"asn_eclipse", "under the eclipse the buff stands")
	var totality := _world(_skill("eclipse", {"asn_shade": 6, "asn_at": "start", "asn_shade_count": 5, "asn_shade_damage": 10, "asn_shade_range": 500}, true), [[0, 200]], 100, 100, null, true)
	_play(totality, 40, {0: "super"})
	_check(_shades(totality).size() == 5, "Totality: five Shades (%d)" % _shades(totality).size())
	var moon := _world(_skill("eclipse", {"expire_burst": 80, "expire_status": "rooted"}, true), [[0, 200]], 100, 100, null, true)
	var held := false
	for i in 420:
		_tick(moon, i, {0: "super"})
		if i > 340 and _statuses(moon.fighters[1]) == "rooted":
			held = true
	_check(held, "New Moon: frozen solid when the eclipse ends")
	var corona := _skill("eclipse", {"swap_status": "burning", "knock": 100}, true)
	_check(corona.hit_status.id == &"burning" and corona.push_distance < (load(SUPERS + "eclipse.tres") as ActionData).push_distance, "Corona burns and pulls harder")


# --- Every capstone, the codec, determinism ---

func test_every_capstone_changes_its_skill() -> void:
	var trees: Dictionary = SkillUpgrades.data().get("trees", {})
	for id in ["viper_knife", "shadow_cat", "knifepoint_rush", "black_frost", "serpent_coil", "umbral_step", "death_lotus", "nightmare_cat",
			"assassinate", "viper_nest", "shadow_clones", "ghost_kunai"]:
		_every_capstone(SPECIALS + id + ".tres", trees)
	for id in ["raven_storm", "shadow_dance", "final_contract", "thousand_shadows", "eclipse"]:
		_every_capstone(SUPERS + id + ".tres", trees)


func _every_capstone(path: String, trees: Dictionary) -> void:
	var base: ActionData = load(path)
	for n in trees[path].nodes:
		if not n.get("capstone", false):
			continue
		var baked := SkillUpgrades.from_fx(base, n.fx)
		_check(_signature(baked) != _signature(base), "%s / %s changes the Skill" % [path.get_file(), n.id])


## A text of what a baked Skill carries (its fields, and its chain, tile and projectile).
func _signature(a: ActionData) -> String:
	var parts := []
	var link := a
	var depth := 0
	while link != null and depth < 8:
		var p := link.projectile
		parts.append([link.damage, link.damage_percent, link.mana_cost, link.cooldown_ticks, link.area_radius, link.move_distance, link.part2 != null,
			str(link.hit_status.id) if link.hit_status != null else "", link.asn_where, link.asn_cut_percent, link.asn_blade_percent,
			link.asn_prey_percent, link.asn_beast_percent, link.asn_blood_percent, link.asn_finale_percent, link.asn_contract_seconds,
			link.asn_contract_pass, link.asn_steal_percent, link.asn_copy_seconds, link.asn_swap, link.companion != null,
			link.stalk_percent, link.unseen_seconds, link.echo_seconds, link.venom_percent, link.twin_px, link.shots, link.rehit_interval,
			link.land_burst_percent, link.expire_burst_percent, link.push_distance, link.self_buff != null, p != null,
			p.orbit_count if p != null else 0, p.lifetime if p != null else 0, p.seek_range if p != null else 0,
			p.asn_prey if p != null else false, p.max_hits if p != null else 0, link.companion_at_end])
		link = link.next_action
		depth += 1
	return str(parts)


func test_the_tiles_survive_state_codec() -> void:
	var skill := _skill("shadow_dance", {"asn_links_shade": 8, "asn_links_at": "move_end", "asn_links_shade_damage": 8}, true)
	_check(skill.companion != null and skill.next_action.companion == skill.companion, "every dash makes the same Shade")
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"c": skill.companion, "s": skill})), null, null)
	_check(back.c is ActionData and back.c.projectile != null and back.c.projectile.shade, "the Shade tile survives StateCodec")
	var pool := _skill("black_frost", {"asn_zone": 4, "asn_at": "start", "asn_zone_radius": 60, "asn_zone_damage": 4})
	var back2: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"c": pool.companion})), null, null)
	_check(back2.c is ActionData and back2.c.projectile.speed == 0, "the pool tile survives StateCodec")
	_check(StateCodec.unnamed.is_empty(), "nothing is left unnamed (%s)" % [StateCodec.unnamed])
	var again := SkillUpgrades.from_fx(load(SPECIALS + "black_frost.tres"), pool.baked_fx)
	_check(again.asn_where == 1 and again.companion != null, "a replica gets the same Skill from baked_fx")


func test_runs_are_deterministic() -> void:
	var rows := [[0, 60], [100, 100], [-150, 130]]
	var first := _world(_skill("shadow_clones", {"asn_lasting": 100, "echo_seconds": 5, "echo_percent": 150}), rows)
	var second := _world(_skill("shadow_clones", {"asn_lasting": 100, "echo_seconds": 5, "echo_percent": 150}), rows)
	for sim in [first, second]:
		_plant(sim, _shade_tile(), sim.fighters[1].pos)
		_play(sim, 200, {0: "s1", 60: "normal"})
	_check(first.snapshot() == second.snapshot(), "two runs give the same state")
	var saved := first.save_state()
	var at := first.snapshot()
	_play(first, 30, {})
	first.load_state(saved)
	_check(first.snapshot() == at, "a saved state restores exactly")
