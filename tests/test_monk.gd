extends SceneTree
## Headless tests for the Monk preset: its weapons (the Dawnfist Wraps, the
## first Spirit Fists, and the Windreaper, the first Scythe), its Skills and
## its Pilgrim set. Run with:
##   godot --headless --path . --script res://tests/test_monk.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const MONK: FighterStats = preload("res://data/presets/monk_windreaper.tres")
const WRAPS: WeaponData = preload("res://data/weapons/dawnfist_wraps/dawnfist_wraps.tres")
const SCYTHE: WeaponData = preload("res://data/weapons/windreaper/windreaper.tres")

const LIGHTNING_DASH: ActionData = preload("res://data/specials/lightning_dash.tres")
const THUNDERCLAP_PALM: ActionData = preload("res://data/specials/thunderclap_palm.tres")
const REAPING_GALE: ActionData = preload("res://data/specials/reaping_gale.tres")
const WHIRLING_REAP: ActionData = preload("res://data/specials/whirling_reap.tres")
const EYE_OF_THE_STORM: ActionData = preload("res://data/supers/eye_of_the_storm.tres")
const MOON_REAVER: ActionData = preload("res://data/supers/moon_reaver.tres")
const BAR := 100 * 1000

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# These tests check each Skill's own numbers: the rule "a cast hits harder the longer it takes"
	# is switched off here and has its own test in test_casts.gd.
	CONFIG.set(&"cast_power_percent_per_second", 0)
	CONFIG.set("stat_rules", StatRules.unboosted())  # these check the Skills' own data
	for w in [WRAPS, SCYTHE]:
		w.set("spell_power", 0)  # and the Spells' own damage (Spell power has its own tests, test_weapon_step)
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_monk_preset_is_a_level_30_monk,
		test_monk_sets_use_only_their_skills_types,
		test_monk_weapon_stats,
		test_monk_weapons_full_gatling_is_a_true_combo,
		test_monk_weapon_waves_fly_their_range,
		test_windreaper_heavy_leaps_forward,
		test_thunderclap_palm_bursts_all_around,
		test_reaping_gale_flies_its_range,
		test_whirling_reap_hits_twice_all_around,
		test_moon_reaver_hits_everyone_in_its_path,
		test_eye_of_the_storm_pulls_in_then_reaps,
		test_pilgrim_set_stats,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


# --- Helpers ---

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _input(button := "", dir := Facing.NONE) -> SimInput:
	var input := SimInput.new()
	input.move_dir = dir
	input.normal = button == "light"
	input.medium_attack = button == "medium"
	input.unique = button == "heavy"
	input.defense = button == "defense"
	input.dodge = button == "dodge"
	input.special_1 = button == "x"
	input.special_2 = button == "b"
	input.super_move = button == "s1" or button == "ult"
	return input


## Steps the sim. `schedule` maps tick -> [player input, dummy input].
func _run(sim: CombatSim, ticks: int, schedule := {}) -> Array[Dictionary]:
	var all_events: Array[Dictionary] = []
	for _i in ticks:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		if schedule.has(sim.tick):
			var entry: Array = schedule[sim.tick]
			for k in entry.size():
				if entry[k] != null:
					inputs[k] = entry[k]
		sim.step(inputs)
		all_events.append_array(sim.events)
	return all_events


func _hits(events: Array[Dictionary]) -> int:
	return events.filter(func(e): return e.type == "hit").size()


## The player (stats at 0, no armor) holding `main` and `off`, with `skill`
## (if any) on X, Super 1 or the Ultimate and a full Super gauge; the dummy
## (no AI, no armor) `gap` px away, body edge to body edge: to the east
## (facing west) for a positive gap, to the west (behind the player) for a
## negative one.
func _sim(main: WeaponData, off: WeaponData, gap: int, skill: ActionData = null,
		dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	if skill:
		var only: Array[ActionData] = [skill]
		if skill.is_special:
			player.specials = only
		elif skill.super_cost == 1:
			player.supers = only
		else:
			player.supers = [skill]
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = dummy_rank
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var x := player.body_radius + dummy.body_radius + absi(gap)
	sim.add_fighter(dummy, Vector2i(x if gap >= 0 else -x, 0), 4 if gap >= 0 else 0)
	sim.fighters[0].super_milli = sim.super_max_milli()
	return sim


## The button that starts `skill` in a _sim.
func _button(skill: ActionData) -> String:
	if skill.is_special:
		return "x"
	return "s1" if skill.super_cost == 1 else "ult"


## The dummy's damage taken (whole points) after `skill` plays out.
func _use(sim: CombatSim, skill: ActionData, ticks := 150) -> Array[Dictionary]:
	return _run(sim, ticks, {0: [_input(_button(skill)), null]})


## Damage over time dealt in these events.
func _dot(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage
	return total


func _taken(sim: CombatSim) -> int:
	var dummy := sim.fighters[1]
	return dummy.max_health() - dummy.health()


## Pixels between the two fighters' centers.
func _distance(sim: CombatSim) -> int:
	return absi(sim.fighters[1].pos.x - sim.fighters[0].pos.x) / CombatSim.UNITS_PER_PX


# --- The preset ---

func test_monk_preset_is_a_level_30_monk() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(MONK.display_name == "Monk Scythe" and MONK.level == 30, "a level 30 Monk")
	_check(MONK.stat_points_spent() == 180, "180 stat points (got %d)" % MONK.stat_points_spent())
	_check(MONK.dexterity >= 60 and MONK.spirit >= 60, "Precision and Spirit first")
	_check(MONK.intelligence == 0, "no Intelligence")
	_check(MONK.weapon.family_id() == SCYTHE.id and MONK.weapon.two_handed, "set 1: the Windreaper family")
	_check(MONK.learned_specials.size() <= 10 and MONK.learned_supers.size() <= 9, "10 Specials and 9 Supers learned")
	var learned := MONK.learned_specials + MONK.learned_supers
	for set in 1:
		for a in MONK.specials_of() + MONK.supers_of():
			_check(learned.has(a), "%s is learned" % a.display_name)
	for a in learned:
		_check(a.requirements_met(MONK) and not a.requirements().is_empty(),
			"the Monk meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
	_check(MONK.armor().size() == 4, "a full Pilgrim set")
	_check(MONK.equip_weight() <= rules.carry_capacity(MONK), "carries its gear (%d / %d)"
		% [MONK.equip_weight(), rules.carry_capacity(MONK)])


func test_monk_sets_use_only_their_skills_types() -> void:
	var allowed := [ActionData.WeaponClass.NONE, ActionData.WeaponClass.RANGED, ActionData.WeaponClass.HOLY]
	var sim := _sim(MONK.weapon, null, 400)
	var f := sim.fighters[0]
	var all := {}
	for set in 1:
		for a in MONK.specials_of() + MONK.supers_of():
			all[a] = true
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
			_check(a.required_class in allowed, "%s is Ranged, Holy or Neutral" % a.display_name)
	_check(all.size() == 3, "3 different Skills")
	for a in MONK.learned_specials + MONK.learned_supers:
		_check(a.required_class in allowed, "learned %s is Ranged, Holy or Neutral" % a.display_name)


# --- Weapons ---

func test_monk_weapon_stats() -> void:
	var both := [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.HOLY]
	for w in [WRAPS, SCYTHE]:
		_check(w.types() == both, "%s is Ranged and Holy" % w.display_name)
		var sc: StatScaling = w.scaling
		_check(sc.dexterity == sc.spirit and sc.dexterity > 0 and sc.strength == 0 and sc.intelligence == 0,
			"%s: equal Precision and Spirit" % w.display_name)
		_check(w.defense == null, "%s has no block" % w.display_name)
	_check(WRAPS.damage == 15 and not WRAPS.two_handed, "Spirit Fists: 15 (the Scythe's ladder), one-handed")
	_check(SCYTHE.damage == 15 and SCYTHE.two_handed, "Scythe: 21, weight 8, two-handed")
	_check([WRAPS.attack_damage(WRAPS.light_attack), WRAPS.attack_damage(WRAPS.medium_attack),
		WRAPS.attack_damage(WRAPS.heavy_attack)] == [8, 15, 20], "Dawnfist Wraps: 7 / 14 / 19")
	_check([SCYTHE.attack_damage(SCYTHE.light_attack), SCYTHE.attack_damage(SCYTHE.medium_attack),
		SCYTHE.attack_damage(SCYTHE.heavy_attack)] == [10, 17, 20], "Windreaper: 8 / 14 / 18")
	for w in [WRAPS, SCYTHE]:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		_check(moves[0].damage_percent < moves[1].damage_percent and moves[1].damage_percent < moves[2].damage_percent,
			"%s: light < medium < heavy" % w.display_name)
	# The Combo is melee since 2026-10-28; the old heavy waves are the Uniques now.
	_check(WRAPS.heavy_attack.scaling_type == ActionData.WeaponClass.HOLY, "Palm of Dawn scales as Holy")
	_check(SCYTHE.medium_attack.projectile == null, "the Scythe's medium is a melee swing")
	# Stats scale its attacks: Dexterity 20 and Spirit 20 (20 + 20 effective).
	var sim := _sim(WRAPS, null, 5)
	sim.fighters[0].stats.dexterity = 20
	sim.fighters[0].stats.spirit = 20
	_run(sim, 30, {0: [_input("light"), null]})
	var expected := sim.hit_damage_milli(sim.fighters[0], WRAPS.light_attack, true)
	var taken := sim.fighters[1].stats.max_health * 1000 - sim.fighters[1].health_milli
	_check(taken == expected, "Spirit Jab with Precision 20 (Ranged school) (%d, got %d)" % [expected, taken])


func test_monk_weapons_full_gatling_is_a_true_combo() -> void:
	for pair in [[WRAPS, null], [SCYTHE, null]]:
		var w: WeaponData = pair[0]
		var sim := _sim(w, pair[1], 2)
		var dummy := sim.fighters[1]
		var light: ActionData = w.light_attack
		var medium: ActionData = w.medium_attack
		var heavy: ActionData = w.heavy_attack
		var light_hit := light.startup
		var medium_hit := light_hit + light.hitstop + medium.startup
		var schedule := {
			0: [_input("light"), null],
			light_hit + 1: [_input("light"), null],
			medium_hit + 1: [_input("light"), null],
		}
		var total := w.attack_damage(light) + w.attack_damage(medium) + w.attack_damage(heavy)
		var escaped := false
		var combo := 0
		for _i in 150:
			_run(sim, 1, schedule)
			combo = maxi(combo, dummy.combo_hits)
			if _taken(sim) == total:
				break
			if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
				escaped = true
		_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % w.display_name)
		_check(_taken(sim) == total, "%s: all three attacks hit (%d of %d)" % [w.display_name, _taken(sim), total])
		_check(combo == 3, "%s: a 3-hit combo (got %d)" % [w.display_name, combo])


## Dual wielded, the off hand gives the medium: the Dawnfist Wraps' Spirit
## Hook combos inside every one-handed main hand's gatling, and the Round
## Shield's bash inside the Dawnfist Wraps'.


func test_monk_weapon_waves_fly_their_range() -> void:
	# [weapon, button, a gap it reaches, a gap past its range]
	for c in [[WRAPS, "heavy", 240, 380], [SCYTHE, "heavy", 260, 420]]:
		var w: WeaponData = c[0]
		var a: ActionData = w.heavy_attack if c[1] == "heavy" else w.medium_attack
		var near := _sim(w, null, c[2])
		_run(near, 120, {0: [_input(c[1]), null]})
		_check(_taken(near) == w.attack_damage(a), "%s's wave hits %d px away" % [a.display_name, c[2]])
		var far := _sim(w, null, c[3])
		_run(far, 120, {0: [_input(c[1]), null]})
		_check(_taken(far) == 0, "%s's wave fades before %d px" % [a.display_name, c[3]])


func test_windreaper_heavy_leaps_forward() -> void:
	var sim := _sim(SCYTHE, null, 400)
	_run(sim, SCYTHE.heavy_attack.startup, {0: [_input("heavy"), null]})
	var moved := sim.fighters[0].pos.x / CombatSim.UNITS_PER_PX
	_check(moved == SCYTHE.heavy_attack.move_distance, "leaps %d px in its SF (got %d)"
		% [SCYTHE.heavy_attack.move_distance, moved])


func test_thunderclap_palm_bursts_all_around() -> void:
	var a := THUNDERCLAP_PALM
	_check(a.required_class == ActionData.WeaponClass.HOLY and a.area_radius > 0, "a Holy burst around the user")
	var sim := _sim(WRAPS, null, -10, a)
	_use(sim, a)
	_check(_taken(sim) == a.damage, "hits a dummy behind for %d" % a.damage)
	_check(_distance(sim) >= 24 + 26 + 10 + a.push_distance - 4, "pushed out (%d px apart)" % _distance(sim))
	var far := _sim(WRAPS, null, a.area_radius, a)
	_use(far, a)
	_check(_taken(far) == 0, "nothing past its radius")


func test_reaping_gale_flies_its_range() -> void:
	var a := REAPING_GALE
	var range_px: int = a.projectile.spawn_distance + a.projectile.speed * a.projectile.lifetime / 60
	_check(range_px == 436, "436 px")
	var sim := _sim(SCYTHE, null, 330, a)
	var events := _use(sim, a)
	_check(_taken(sim) - _dot(events) == SCYTHE.attack_damage(a), "%d damage with the Scythe" % SCYTHE.attack_damage(a))
	# The gale leaves the scythe's tip (projectile_offset) and fades range px on; the arena's wall is
	# nearer than that, so the shot itself is measured.
	var far := _sim(SCYTHE, null, 330, a)
	var farthest := 0
	for i in 150:
		_run(far, 1, {0: [_input(_button(a)), null]} if i == 0 else {})
		for shot in far.projectiles:
			farthest = maxi(farthest, shot.pos.x)
	_check(farthest <= (range_px + SCYTHE.projectile_offset + 10) * CombatSim.UNITS_PER_PX, "fades past its range (%d)" % farthest)


func test_whirling_reap_hits_twice_all_around() -> void:
	var a := WHIRLING_REAP
	for gap in [10, -10]:
		var sim := _sim(SCYTHE, null, gap, a)
		var events := _use(sim, a)
		_check(_hits(events) == 2, "two hits (gap %d, got %d)" % [gap, _hits(events)])
		_check(_taken(sim) == 2 * SCYTHE.attack_damage(a), "2 × %d damage" % SCYTHE.attack_damage(a))


func test_moon_reaver_hits_everyone_in_its_path() -> void:
	var a := MOON_REAVER
	var sim := _sim(WRAPS, null, 120, a)
	var extra: FighterStats = DUMMY.duplicate()
	extra.ai_attack_interval = 0
	var x := sim.fighters[1].pos.x / CombatSim.UNITS_PER_PX
	sim.add_fighter(extra, Vector2i(x, 36), 4)
	sim.add_fighter(extra, Vector2i(x + 50, -36), 4)
	_use(sim, a, 200)
	for i in [1, 2, 3]:
		var f := sim.fighters[i]
		_check(f.health_milli < f.max_health() * 1000, "the crescent hit fighter %d in its path" % i)


# --- Ultimates ---

func test_eye_of_the_storm_pulls_in_then_reaps() -> void:
	var a := EYE_OF_THE_STORM
	var sim := _sim(SCYTHE, null, 90, a)
	var dummy := sim.fighters[1]
	var player := sim.fighters[0]
	var x := dummy.pos.x
	var events := _run(sim, a.startup + a.active, {0: [_input("ult"), null]})
	_check(player.super_milli == sim.super_max_milli() - 2 * BAR, "two bars")
	_check(dummy.pos.x < x, "pulled in during the AF")
	_check(player.is_invulnerable(), "invulnerable through its AF")
	events.append_array(_run(sim, 80))
	var pulls := (a.active + a.rehit_interval - 1) / a.rehit_interval
	_check(_hits(events) == pulls + 1, "%d pulls, then the reap (got %d hits)" % [pulls, _hits(events)])
	_check(_taken(sim) == a.damage * pulls + a.next_action.damage and _taken(sim) == 50, "50 damage")
	var boss := _sim(SCYTHE, null, 90, a, FighterStats.Rank.BOSS)
	_run(boss, a.startup + 1, {0: [_input("ult"), null]})
	_check(boss.fighters[1].status != FighterState.Status.HITSTUN, "a Boss is never stunned")
	var empty := _sim(SCYTHE, null, 90, a)
	empty.fighters[0].super_milli = 2 * BAR - 1
	_run(empty, 1, {0: [_input("ult"), null]})
	_check(empty.fighters[0].action != a, "needs two bars")


# --- Armor ---

func test_pilgrim_set_stats() -> void:
	var pieces: Array = ["helm", "gloves", "chest", "pants"].map(func(n): return load("res://data/armor/pilgrim/%s.tres" % n))
	var ids := pieces.map(func(p): return p.id)
	_check(ids == [&"pilgrim_headwrap", &"prayer_bead_wraps", &"pilgrim_wraps", &"pilgrim_trousers"],
		"headwrap, prayer-bead wraps, pilgrim's wraps and trousers")
	var glancing := [3, 2, 4, 3]
	var health := [3, 2, 6, 4]
	var weight := [1, 1, 4, 2]
	for k in 4:
		var p: ArmorData = pieces[k]
		_check(p.slot == k and p.rarity == ArmorData.Rarity.NORMAL, "%s: slot and rarity" % p.display_name)
		_check(p.armor_type == ArmorData.ArmorType.PILGRIM_WRAPS and p.required_stats() == [&"dexterity", &"spirit"],
			"%s is Pilgrim Wraps (Dex / Spirit)" % p.display_name)
		_check(p.glancing_percent == glancing[k] and p.health_percent == health[k]
			and p.weight == weight[k] and p.defense == 0 and p.barrier == 0,
			"%s: Delayed damage, Health and weight" % p.display_name)
	# Half of a light Duelist set (24%) and of light Vestments (+15% Health, rounded up to 8% a hybrid tier 1).
	# Grown by the Monk's stats (ArmorData.scaling).
	_check(MONK.glancing_percent() >= 12 and MONK.armor_health_percent() > 15 and MONK.total_defense() == 0,
		"12% Delayed damage and over +15% Health in all")
	# Worn by the dummy: a Spirit Jab deals all its 8, 12% of it staggered.
	var sim := _sim(WRAPS, null, 5)
	var dummy := sim.fighters[1]
	for field in ["helm", "gloves", "chest", "pants", "dexterity", "spirit"]:
		dummy.stats.set(field, MONK.get(field))
	dummy.health_milli = dummy.max_health() * 1000
	_check(dummy.max_health() > dummy.rules.max_health(DUMMY) and dummy.max_health() == dummy.rules.max_health(dummy.stats), "the Health on the dummy")
	var events := _run(sim, 30, {0: [_input("light"), null]})
	var dealt := 0
	for e in events:
		if e.type == "hit" and e.target == 1:
			dealt += e.damage
	_check(dealt > 0 and dummy.max_health() - dummy.health() <= dealt, "the jab lands, no defense cuts it")
	# Before the first Staggered tick: 12% of the jab is still pending.
	_check(absi(dummy.stagger_milli - dealt * 1000 * 12 / 100) <= 1000,
		"12%% of it is staggered (%d)" % dummy.stagger_milli)

