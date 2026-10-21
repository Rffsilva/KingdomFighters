extends SceneTree
## Headless tests for the Monk preset: its weapons (the Dawnfist Wraps, the
## first Spirit Fists, and the Windreaper, the first Scythe), its Skills and
## its Pilgrim set. Run with:
##   godot --headless --path . --script res://tests/test_monk.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const MONK: FighterStats = preload("res://data/presets/monk.tres")
const WRAPS: WeaponData = preload("res://data/weapons/dawnfist_wraps/dawnfist_wraps.tres")
const SCYTHE: WeaponData = preload("res://data/weapons/windreaper/windreaper.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const LIGHTNING_DASH: ActionData = preload("res://data/specials/lightning_dash.tres")
const ASCENDING_DRAGON: ActionData = preload("res://data/specials/ascending_dragon.tres")
const THUNDERCLAP_PALM: ActionData = preload("res://data/specials/thunderclap_palm.tres")
const REAPING_GALE: ActionData = preload("res://data/specials/reaping_gale.tres")
const WHIRLING_REAP: ActionData = preload("res://data/specials/whirling_reap.tres")
const ZEPHYR_STEP: ActionData = preload("res://data/specials/zephyr_step.tres")
const HUNDRED_HANDS: ActionData = preload("res://data/supers/hundred_hands.tres")
const SUNFALL_PALM: ActionData = preload("res://data/supers/sunfall_palm.tres")
const REAPERS_TEMPEST: ActionData = preload("res://data/supers/reapers_tempest.tres")
const NINTH_HEAVEN_GALE: ActionData = preload("res://data/supers/ninth_heaven_gale.tres")
const SKYWARD_DRAGON: ActionData = preload("res://data/supers/skyward_dragon.tres")
const THUNDER_MANTRA: ActionData = preload("res://data/supers/thunder_mantra.tres")
const THUNDER_GOD: ActionData = preload("res://data/supers/thunder_god.tres")
const EYE_OF_THE_STORM: ActionData = preload("res://data/supers/eye_of_the_storm.tres")
const NIRVANA_RUSH: ActionData = preload("res://data/supers/nirvana_rush.tres")
const BAR := 100 * 1000

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_monk_preset_is_a_level_30_monk,
		test_monk_sets_use_only_their_skills_types,
		test_monk_weapon_stats,
		test_monk_weapons_full_gatling_is_a_true_combo,
		test_dawnfist_wraps_off_hand_combos,
		test_monk_weapon_waves_fly_their_range,
		test_windreaper_heavy_leaps_forward,
		test_ascending_dragon_is_an_invulnerable_ranged_uppercut,
		test_thunderclap_palm_bursts_all_around,
		test_reaping_gale_flies_its_range,
		test_whirling_reap_hits_twice_all_around,
		test_zephyr_step_slips_back_untouchable,
		test_hundred_hands_ends_in_heavens_palm,
		test_sunfall_palm_beam_carries_the_target,
		test_reapers_tempest_spins_through,
		test_ninth_heaven_gale_carries_the_target,
		test_skyward_dragon_hits_twice,
		test_thunder_mantra_strikes_at_range,
		test_monk_supers_invulnerable_during_startup,
		test_monk_melee_supers_combo_after_the_heavies,
		test_eye_of_the_storm_pulls_in_then_reaps,
		test_nirvana_rush_dashes_in_and_buffs_on_contact,
		test_pilgrim_set_stats,
		test_monk_content_is_in_the_catalog,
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
	input.light_attack = button == "light"
	input.medium_attack = button == "medium"
	input.heavy_attack = button == "heavy"
	input.defense = button == "defense"
	input.dodge = button == "dodge"
	input.special_x = button == "x"
	input.special_b = button == "b"
	input.special_y = button == "y"
	input.super_1 = button == "s1"
	input.super_2 = button == "s2"
	input.ultimate = button == "ult"
	input.weapon_swap = button == "swap"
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
	player.off_hand = off
	player.weapon_2 = null
	player.off_hand_2 = null
	if skill:
		var only: Array[ActionData] = [skill]
		if skill.is_special:
			player.specials = only
		elif skill.super_cost == 1:
			player.supers = only
		else:
			player.ultimate = skill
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
	_check(MONK.display_name == "Monk" and MONK.level == 30, "a level 30 Monk")
	_check(MONK.stat_points_spent() == 145, "145 stat points (got %d)" % MONK.stat_points_spent())
	_check(MONK.precision == 55 and MONK.spirit == 50 and MONK.dexterity == 25 and MONK.endurance == 15,
		"Precision and Spirit first, then Dexterity")
	_check(MONK.strength == 0 and MONK.intelligence == 0, "no Strength or Intelligence")
	for stat in ["strength", "intelligence", "precision", "spirit", "dexterity", "endurance", "carry_weight"]:
		_check(int(MONK.get(stat)) % 5 == 0, "%s in steps of 5" % stat)
	_check(MONK.weapon == WRAPS and MONK.off_hand == WRAPS, "set 1: a Dawnfist Wraps in each hand")
	_check(MONK.weapon_2 == SCYTHE and SCYTHE.two_handed and MONK.off_hand_2 == null, "set 2: the Windreaper")
	_check(MONK.learned_specials.size() == 10 and MONK.learned_supers.size() == 6
		and MONK.learned_ultimates.size() == 3, "10 Specials, 6 Supers and 3 Ultimates learned")
	var learned := MONK.learned_specials + MONK.learned_supers + MONK.learned_ultimates
	for set in 2:
		for a in MONK.specials_of(set) + MONK.supers_of(set) + [MONK.ultimate_of(set)]:
			_check(learned.has(a), "%s is learned" % a.display_name)
	for a in learned:
		_check(a.requirements_met(MONK) and not a.requirements().is_empty(),
			"the Monk meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
	_check(MONK.specials[0] == LIGHTNING_DASH and MONK.ultimate == THUNDER_GOD,
		"the Monk's built Skills: Lightning Dash and Thunder God")
	_check(MONK.armor().size() == 4, "a full Pilgrim set")
	_check(MONK.equip_weight() <= rules.carry_capacity(MONK), "carries its gear (%d / %d)"
		% [MONK.equip_weight(), rules.carry_capacity(MONK)])


func test_monk_sets_use_only_their_skills_types() -> void:
	var allowed := [ActionData.WeaponClass.NONE, ActionData.WeaponClass.RANGED, ActionData.WeaponClass.HOLY]
	var sim := _sim(MONK.weapon, MONK.off_hand, 400)
	var f := sim.fighters[0]
	f.stats.weapon_2 = MONK.weapon_2
	var all := {}
	for set in 2:
		f.weapon_set = set
		for a in MONK.specials_of(set) + MONK.supers_of(set) + [MONK.ultimate_of(set)]:
			all[a] = true
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
			_check(a.required_class in allowed, "%s is Ranged, Holy or Neutral" % a.display_name)
	_check(all.size() == 12, "12 different Skills")
	for a in MONK.learned_specials + MONK.learned_supers + MONK.learned_ultimates:
		_check(a.required_class in allowed, "learned %s is Ranged, Holy or Neutral" % a.display_name)


# --- Weapons ---

func test_monk_weapon_stats() -> void:
	var both := [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.HOLY]
	for w in [WRAPS, SCYTHE]:
		_check(w.types() == both, "%s is Ranged and Holy" % w.display_name)
		var sc: StatScaling = w.scaling
		_check(sc.precision == 60 and sc.spirit == 60 and sc.strength == 0 and sc.intelligence == 0
			and sc.dexterity == 0, "%s: Prec 60 / Spirit 60" % w.display_name)
		_check(w.defense.kind == ActionData.Kind.PARRY and not w.is_shield, "%s parries" % w.display_name)
	_check(WRAPS.damage == 13 and WRAPS.weight == 2 and not WRAPS.two_handed, "Spirit Fists: 13, weight 2, one-handed")
	_check(SCYTHE.damage == 15 and SCYTHE.weight == 8 and SCYTHE.two_handed, "Scythe: 15, weight 8, two-handed")
	_check([WRAPS.attack_damage(WRAPS.light_attack), WRAPS.attack_damage(WRAPS.medium_attack),
		WRAPS.attack_damage(WRAPS.heavy_attack)] == [6, 12, 16], "Dawnfist Wraps: 6 / 12 / 16")
	_check([SCYTHE.attack_damage(SCYTHE.light_attack), SCYTHE.attack_damage(SCYTHE.medium_attack),
		SCYTHE.attack_damage(SCYTHE.heavy_attack)] == [10, 16, 20], "Windreaper: 10 / 16 / 20")
	for w in [WRAPS, SCYTHE]:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		_check(moves[0].damage_percent < moves[1].damage_percent and moves[1].damage_percent < moves[2].damage_percent,
			"%s: light < medium < heavy" % w.display_name)
	_check(WRAPS.heavy_attack.projectile != null and WRAPS.heavy_attack.reach > 0,
		"Palm of Dawn: a wave of light with its melee hitbox")
	_check(WRAPS.heavy_attack.scaling_type == ActionData.WeaponClass.HOLY, "Palm of Dawn scales as Holy")
	_check(SCYTHE.medium_attack.projectile != null and SCYTHE.heavy_attack.projectile != null,
		"the Scythe's medium and heavy send waves of wind")
	# Stats scale its attacks: Precision 20 and Spirit 20 (24 + 24 effective).
	var sim := _sim(WRAPS, null, 5)
	sim.fighters[0].stats.precision = 20
	sim.fighters[0].stats.spirit = 20
	_run(sim, 30, {0: [_input("light"), null]})
	var expected := WRAPS.attack_damage(WRAPS.light_attack) * 1000 * (10000 + 24 * 60 + 24 * 60) / 10000
	var taken := sim.fighters[1].stats.max_health * 1000 - sim.fighters[1].health_milli
	_check(taken == expected, "Spirit Jab with Prec 20 / Spirit 20: +28.8%% (%d, got %d)" % [expected, taken])


func test_monk_weapons_full_gatling_is_a_true_combo() -> void:
	for pair in [[WRAPS, WRAPS], [WRAPS, null], [SCYTHE, null]]:
		var w: WeaponData = pair[0]
		var sim := _sim(w, pair[1], 2)
		var dummy := sim.fighters[1]
		var light: ActionData = w.light_attack
		var medium: ActionData = w.medium_attack
		var heavy: ActionData = w.heavy_attack
		_check(light.hitstun >= medium.startup + 2 and medium.hitstun >= heavy.startup + 2,
			"%s: hitstun >= next SF + 2" % w.display_name)
		var light_hit := light.startup
		var medium_hit := light_hit + light.hitstop + _chain_sf(medium)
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
func test_dawnfist_wraps_off_hand_combos() -> void:
	var hook := WRAPS.medium_attack
	for main in CATALOG.weapons:
		if main.two_handed or main.is_shield:
			continue
		_check(main.light_attack.hitstun >= hook.startup + 2 and hook.hitstun >= main.heavy_attack.startup + 2,
			"%s + Dawnfist Wraps (off hand) combos" % main.display_name)
	var bash := SHIELD.medium_attack
	_check(WRAPS.light_attack.hitstun >= bash.startup + 2 and bash.hitstun >= WRAPS.heavy_attack.startup + 2,
		"Dawnfist Wraps + Round Shield combos")


func test_monk_weapon_waves_fly_their_range() -> void:
	# [weapon, button, a gap it reaches, a gap past its range]
	for c in [[WRAPS, "heavy", 240, 380], [SCYTHE, "medium", 160, 300], [SCYTHE, "heavy", 260, 420]]:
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


# --- Specials ---

func test_ascending_dragon_is_an_invulnerable_ranged_uppercut() -> void:
	var a := ASCENDING_DRAGON
	_check(a.required_class == ActionData.WeaponClass.RANGED and a.is_special, "a Ranged Special")
	var sim := _sim(WRAPS, WRAPS, 10, a)
	var player := sim.fighters[0]
	var mana := player.mana_milli
	var stamina := player.stamina_milli
	var strike := DUMMY.weapon.light_attack
	# The dummy's strike becomes active on the uppercut's last SF frame.
	var start := strike.startup - a.startup + 1
	_run(sim, start + 1, {0: [null, _input("light", 4)], start: [_input("x"), null]})
	_check(player.action == a, "starts")
	_check(player.mana_milli < mana - (a.mana_cost - 1) * 1000 and player.stamina_milli < stamina,
		"costs Mana and Stamina")
	var events := _run(sim, strike.startup + 1 - sim.tick)
	_check(events.any(func(e): return e.type == "evade"), "invulnerable during its SF")
	_check(player.health() == player.max_health(), "no damage taken")
	events.append_array(_run(sim, 60))
	_check(_taken(sim) - _dot(events) == WRAPS.attack_damage(a), "%d damage with the Wraps" % WRAPS.attack_damage(a))
	_check(_distance(sim) >= 24 + 26 + a.push_distance, "launched away")
	_check(a.startup < WRAPS.heavy_attack.hitstun, "combos after the Palm of Dawn")


func test_thunderclap_palm_bursts_all_around() -> void:
	var a := THUNDERCLAP_PALM
	_check(a.required_class == ActionData.WeaponClass.HOLY and a.area_radius > 0, "a Holy burst around the user")
	var sim := _sim(WRAPS, WRAPS, -10, a)
	_use(sim, a)
	_check(_taken(sim) == a.damage, "hits a dummy behind for %d" % a.damage)
	_check(_distance(sim) >= 24 + 26 + 10 + a.push_distance - 4, "pushed out (%d px apart)" % _distance(sim))
	var far := _sim(WRAPS, WRAPS, a.area_radius, a)
	_use(far, a)
	_check(_taken(far) == 0, "nothing past its radius")


func test_reaping_gale_flies_its_range() -> void:
	var a := REAPING_GALE
	var range_px: int = a.projectile.spawn_distance + a.projectile.speed * a.projectile.lifetime / 60
	_check(range_px == 436, "436 px")
	var sim := _sim(SCYTHE, null, 330, a)
	var events := _use(sim, a)
	_check(_taken(sim) - _dot(events) == SCYTHE.attack_damage(a), "%d damage with the Scythe" % SCYTHE.attack_damage(a))
	var far := _sim(SCYTHE, null, range_px + 20, a)
	_use(far, a)
	_check(_taken(far) == 0, "fades past its range")


func test_whirling_reap_hits_twice_all_around() -> void:
	var a := WHIRLING_REAP
	for gap in [10, -10]:
		var sim := _sim(SCYTHE, null, gap, a)
		var events := _use(sim, a)
		_check(_hits(events) == 2, "two hits (gap %d, got %d)" % [gap, _hits(events)])
		_check(_taken(sim) == 2 * SCYTHE.attack_damage(a), "2 × %d damage" % SCYTHE.attack_damage(a))


func test_zephyr_step_slips_back_untouchable() -> void:
	var a := ZEPHYR_STEP
	_check(a.required_class == ActionData.WeaponClass.NONE and a.no_hitbox, "a Neutral step with no hitbox")
	var sim := _sim(SCYTHE, null, 400, a)
	var player := sim.fighters[0]
	_use(sim, a, a.startup + a.active + a.recovery)
	_check(player.pos.x == a.move_distance * CombatSim.UNITS_PER_PX, "slips %d px back" % -a.move_distance)
	_check(player.status == FighterState.Status.FREE, "recovered")
	# Invulnerable through SF and AF: a strike landing on its last AF frame goes through.
	var close := _sim(SCYTHE, null, 2, a)
	var strike := DUMMY.weapon.light_attack
	var start := strike.startup - (a.invulnerable_frames - 1)
	var events := _run(close, 40, {0: [null, _input("light", 4)], start: [_input("x"), null]})
	_check(not events.any(func(e): return e.type == "hit" and e.target == 0), "nothing hits the stepping Monk")


# --- Supers ---

func test_hundred_hands_ends_in_heavens_palm() -> void:
	var a := HUNDRED_HANDS
	var sim := _sim(WRAPS, WRAPS, 10, a)
	var events := _use(sim, a)
	var flurry := a.active / a.rehit_interval
	_check(_hits(events) == flurry + 1, "%d hits and the finisher (got %d)" % [flurry, _hits(events)])
	var total := WRAPS.attack_damage(a) * flurry + WRAPS.attack_damage(a.next_action)
	_check(_taken(sim) - _dot(events) == total, "%d damage with the Wraps (got %d)" % [total, _taken(sim)])
	_check(_distance(sim) >= 24 + 26 + a.next_action.push_distance - 20, "sent flying")
	_check(sim.fighters[0].super_milli == sim.super_max_milli() - BAR, "one bar")


func test_sunfall_palm_beam_carries_the_target() -> void:
	var a := SUNFALL_PALM
	var sim := _sim(WRAPS, WRAPS, 60, a)
	var events := _use(sim, a)
	_check(_hits(events) == a.projectile.max_hits, "%d hits (got %d)" % [a.projectile.max_hits, _hits(events)])
	_check(_taken(sim) - _dot(events) == a.damage * a.projectile.max_hits, "%d damage" % (a.damage * a.projectile.max_hits))


func test_reapers_tempest_spins_through() -> void:
	var a := REAPERS_TEMPEST
	var sim := _sim(SCYTHE, null, 10, a)
	var events := _use(sim, a)
	var hits := a.active / a.rehit_interval
	_check(_hits(events) == hits, "%d hits (got %d)" % [hits, _hits(events)])
	_check(_taken(sim) - _dot(events) == hits * SCYTHE.attack_damage(a), "%d damage with the Scythe" % (hits * SCYTHE.attack_damage(a)))
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "ends on the far side")


func test_ninth_heaven_gale_carries_the_target() -> void:
	var a := NINTH_HEAVEN_GALE
	for gap in [10, 120]:
		var sim := _sim(SCYTHE, null, gap, a)
		var events := _use(sim, a, 200)
		_check(_hits(events) == a.projectile.max_hits, "gap %d: %d hits (got %d)"
			% [gap, a.projectile.max_hits, _hits(events)])
		_check(_taken(sim) - _dot(events) == a.damage * a.projectile.max_hits,
			"gap %d: %d damage (got %d)" % [gap, a.damage * a.projectile.max_hits, _taken(sim)])


func test_skyward_dragon_hits_twice() -> void:
	var a := SKYWARD_DRAGON
	var sim := _sim(WRAPS, WRAPS, 4, a)
	var events := _use(sim, a)
	_check(_hits(events) == 2, "two hits (got %d)" % _hits(events))
	_check(_taken(sim) - _dot(events) == 2 * WRAPS.attack_damage(a), "2 × %d damage" % WRAPS.attack_damage(a))


func test_thunder_mantra_strikes_at_range() -> void:
	var a := THUNDER_MANTRA
	var sim := _sim(WRAPS, WRAPS, 90, a)
	var events := _use(sim, a)
	var total := a.damage * maxi(1, a.projectile.max_hits)
	_check(_taken(sim) - _dot(events) == total, "%d damage %d px ahead" % [total, a.projectile.spawn_distance])
	var close := _sim(WRAPS, WRAPS, 2, a)
	_use(close, a)
	_check(_taken(close) == 0, "misses point blank")


func test_monk_supers_invulnerable_during_startup() -> void:
	var strike := DUMMY.weapon.light_attack
	for pair in [[HUNDRED_HANDS, WRAPS], [SUNFALL_PALM, WRAPS], [REAPERS_TEMPEST, SCYTHE],
			[NINTH_HEAVEN_GALE, SCYTHE], [SKYWARD_DRAGON, WRAPS], [THUNDER_MANTRA, WRAPS]]:
		var a: ActionData = pair[0]
		_check(a.invulnerable_from == 0 and a.invulnerable_frames == a.startup, "%s: invulnerable SF" % a.display_name)
		var sim := _sim(pair[1], null, 2, a)
		var events := _run(sim, strike.startup + 1, {
			0: [null, _input("light", 4)],
			strike.startup - a.startup + 1: [_input("s1"), null],
		})
		_check(events.any(func(e): return e.type == "evade"), "%s dodges a strike in its SF" % a.display_name)


func test_monk_melee_supers_combo_after_the_heavies() -> void:
	_check(HUNDRED_HANDS.startup + 2 <= WRAPS.heavy_attack.hitstun, "Hundred Hands after the Palm of Dawn")
	_check(SKYWARD_DRAGON.startup + 2 <= WRAPS.heavy_attack.hitstun, "Skyward Dragon after the Palm of Dawn")
	_check(REAPERS_TEMPEST.startup + 2 <= SCYTHE.heavy_attack.hitstun, "Reaper's Tempest after the Leaping Reap")
	var sim := _sim(WRAPS, WRAPS, 4, HUNDRED_HANDS)
	var dummy := sim.fighters[1]
	var heavy := WRAPS.heavy_attack
	var schedule := {0: [_input("heavy"), null]}
	for t in range(heavy.startup + 1, heavy.startup + heavy.hitstop + 2):
		schedule[t] = [_input("s1"), null]
	var combo := 0
	for _i in 150:
		_run(sim, 1, schedule)
		combo = maxi(combo, dummy.combo_hits)
	var flurry := HUNDRED_HANDS.active / HUNDRED_HANDS.rehit_interval
	_check(combo == 1 + flurry + 1, "heavy, the flurry and Heaven's Palm in one combo (got %d)" % combo)


# --- Ultimates ---

func test_eye_of_the_storm_pulls_in_then_reaps() -> void:
	var a := EYE_OF_THE_STORM
	var sim := _sim(SCYTHE, null, 90, a)
	var dummy := sim.fighters[1]
	var player := sim.fighters[0]
	var x := dummy.pos.x
	var events := _run(sim, a.startup + a.active, {0: [_input("ult"), null]})
	_check(player.super_milli == sim.super_max_milli() - 3 * BAR, "three bars")
	_check(dummy.pos.x < x, "pulled in during the AF")
	_check(player.is_invulnerable(), "invulnerable through its AF")
	events.append_array(_run(sim, 80))
	var pulls := (a.active + a.rehit_interval - 1) / a.rehit_interval
	_check(_hits(events) == pulls + 1, "%d pulls, then the reap (got %d hits)" % [pulls, _hits(events)])
	_check(_taken(sim) == a.damage * pulls + a.next_action.damage and _taken(sim) == 50, "50 damage")
	var boss := _sim(SCYTHE, null, 90, a, FighterStats.Rank.BOSS)
	_run(boss, a.startup + 1, {0: [_input("ult"), null]})
	_check(boss.fighters[1].status == FighterState.Status.HITSTUN, "a Boss flinches")
	var empty := _sim(SCYTHE, null, 90, a)
	empty.fighters[0].super_milli = 3 * BAR - 1
	_run(empty, 1, {0: [_input("ult"), null]})
	_check(empty.fighters[0].action != a, "needs three bars")


func test_nirvana_rush_dashes_in_and_buffs_on_contact() -> void:
	var a := NIRVANA_RUSH
	var sim := _sim(WRAPS, WRAPS, 150, a)
	var player := sim.fighters[0]
	var events := _use(sim, a)
	var hits := a.active / a.rehit_interval
	_check(_hits(events) >= hits - 1, "rushes 150 px and lands its flurry (%d hits)" % _hits(events))
	_check(_taken(sim) - _dot(events) == _hits(events) * WRAPS.attack_damage(a), "%d damage each" % WRAPS.attack_damage(a))
	_check(player.buff == a.contact_buff, "Nirvana on contact")
	_check(a.contact_buff.poise_bonus == 1 and a.contact_buff.cost_percent == 80 and a.contact_buff.duration > 0,
		"+1 poise, costs × 80%")
	var whiff := _sim(WRAPS, WRAPS, 600, a)
	_use(whiff, a)
	_check(whiff.fighters[0].buff == null, "no buff on a whiff")


# --- Armor ---

func test_pilgrim_set_stats() -> void:
	var pieces := MONK.armor()
	var ids := pieces.map(func(p): return p.id)
	_check(ids == [&"pilgrim_headwrap", &"prayer_bead_wraps", &"pilgrim_wraps", &"pilgrim_trousers"],
		"headwrap, prayer-bead wraps, pilgrim's wraps and trousers")
	var glancing := [3, 2, 4, 3]
	var health := [6, 4, 12, 8]
	var regen := [500, 250, 750, 500]
	var weight := [1, 1, 4, 2]
	for k in 4:
		var p: ArmorData = pieces[k]
		_check(p.slot == k and p.rarity == ArmorData.Rarity.NORMAL, "%s: slot and rarity" % p.display_name)
		_check(p.armor_type == ArmorData.ArmorType.PILGRIM_WRAPS and p.required_stats() == [&"precision", &"spirit"],
			"%s is Pilgrim Wraps (Prec / Spirit)" % p.display_name)
		_check(p.glancing_percent == glancing[k] and p.health == health[k] and p.health_regen_milli == regen[k]
			and p.weight == weight[k] and p.defense == 0 and p.barrier == 0,
			"%s: Glancing Blows, Health, regeneration and weight" % p.display_name)
	# Half of a light Duelist set (24%) and of light Vestments (+60 Health,
	# +4 Health a second).
	_check(MONK.glancing_percent() == 12 and MONK.armor_health() == 30 and MONK.total_defense() == 0,
		"12% Glancing Blows and +30 Health in all")
	_check(MONK.health_regen_milli() == MONK.health_regen_per_second * 1000 + 2000, "+2 Health a second")
	# Worn by the dummy: a Spirit Jab deals all its 8, 12% of it staggered.
	var sim := _sim(WRAPS, null, 5)
	var dummy := sim.fighters[1]
	for field in ["helm", "gloves", "chest", "pants", "precision", "spirit"]:
		dummy.stats.set(field, MONK.get(field))
	dummy.health_milli = dummy.max_health() * 1000
	_check(dummy.max_health() == dummy.rules.max_health(DUMMY) + 30, "+30 max Health on the dummy")
	var events := _run(sim, 30, {0: [_input("light"), null]})
	var dealt := 0
	for e in events:
		if e.type == "hit" and e.target == 1:
			dealt += e.damage
	_check(dealt > 0 and dummy.max_health() - dummy.health() <= dealt, "the jab lands, no defense cuts it")
	# Before the first Staggered tick: 12% of the jab is still pending.
	_check(absi(dummy.stagger_milli - dealt * 1000 * 12 / 100) <= 1000,
		"12%% of it is staggered (%d)" % dummy.stagger_milli)


func test_monk_content_is_in_the_catalog() -> void:
	_check(CATALOG.presets.has(MONK), "the Monk preset")
	_check(CATALOG.weapons.has(WRAPS) and CATALOG.weapons.has(SCYTHE), "both weapons")
	for p in MONK.armor():
		_check(CATALOG.armor.has(p), "%s" % p.display_name)
	for a in [ASCENDING_DRAGON, THUNDERCLAP_PALM, REAPING_GALE, WHIRLING_REAP, ZEPHYR_STEP]:
		_check(CATALOG.specials.has(a), "%s" % a.display_name)
	for a in [HUNDRED_HANDS, SUNFALL_PALM, REAPERS_TEMPEST, NINTH_HEAVEN_GALE, SKYWARD_DRAGON, THUNDER_MANTRA]:
		_check(CATALOG.supers.has(a), "%s" % a.display_name)
	for a in [EYE_OF_THE_STORM, NIRVANA_RUSH]:
		_check(CATALOG.ultimates.has(a), "%s" % a.display_name)


## Frames from the end of a hit's freeze to a gatling's next attack hitting:
## none when gatlings skip the SF (SimConfig.gatling_skips_startup).
func _chain_sf(a: ActionData) -> int:
	return 0 if CONFIG.gatling_skips_startup else a.startup
