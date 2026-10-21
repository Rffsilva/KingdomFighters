extends SceneTree
## Headless tests for the Gladiator preset: its weapons (the Bloodsand Axe and
## the Colosseum Halberd, the first Axe and Halberd, which build their
## families' move sets), its Skills and its arena armor. Run with:
##   godot --headless --path . --script res://tests/test_gladiator.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator.tres")
const AXE: WeaponData = preload("res://data/weapons/bloodsand_axe/bloodsand_axe.tres")
const HALBERD: WeaponData = preload("res://data/weapons/colosseum_halberd/colosseum_halberd.tres")
const WAR_HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const SPEAR: WeaponData = preload("res://data/weapons/spear/spear.tres")
const CYCLONE_SLASH: ActionData = preload("res://data/specials/cyclone_slash.tres")
const HURLED_HATCHET: ActionData = preload("res://data/specials/hurled_hatchet.tres")
const CROWDS_ROAR: ActionData = preload("res://data/specials/crowds_roar.tres")
const REAPING_HOOK: ActionData = preload("res://data/specials/reaping_hook.tres")
const CRIMSON_GASH: ActionData = preload("res://data/specials/crimson_gash.tres")
const HEADSMANS_CLEAVE: ActionData = preload("res://data/specials/headsmans_cleave.tres")
const WHIRLWIND: ActionData = preload("res://data/supers/whirlwind.tres")
const AXE_STORM: ActionData = preload("res://data/supers/axe_storm.tres")
const BERSERKER_RUSH: ActionData = preload("res://data/supers/berserker_rush.tres")
const IMPALER: ActionData = preload("res://data/supers/arena_impaler.tres")
const EXECUTION: ActionData = preload("res://data/supers/execution.tres")
const POLLICE_VERSO: ActionData = preload("res://data/supers/pollice_verso.tres")
const CROWDS_FAVOR: BuffData = preload("res://data/supers/crowds_favor.tres")
const ARMOR := [
	preload("res://data/armor/gladiator/crested_galea.tres"),
	preload("res://data/armor/gladiator/gladiator_manica.tres"),
	preload("res://data/armor/gladiator/gladiator_half_plate.tres"),
	preload("res://data/armor/gladiator/gladiator_greaves.tres"),
]
const BAR := 100 * 1000

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_gladiator_preset_is_a_level_30_build,
		test_gladiator_sets_use_their_skills,
		test_bloodsand_axe_stats,
		test_colosseum_halberd_stats,
		test_gatlings_combo_on_paper,
		test_axe_full_gatling_is_a_true_combo,
		test_dual_axes_full_gatling_is_a_true_combo,
		test_halberd_full_gatling_is_a_true_combo,
		test_axe_throw_flies_and_scales_as_ranged,
		test_halberd_hurl_flies_far,
		test_hurled_hatchet_hits_at_range,
		test_crowds_roar_speeds_up_the_user,
		test_reaping_hook_hits_far_and_pulls_in,
		test_crimson_gash_cuts_three_times,
		test_headsmans_cleave_leaps_in,
		test_axe_storm_saws_through,
		test_impaler_three_parts_combo,
		test_execution_dashes_in_and_the_blow_connects,
		test_execution_whiff_gives_no_favor,
		test_execution_is_invulnerable_through_sf_and_af,
		test_pollice_verso_skewers_and_wins_the_crowd,
		test_gladiator_armor_stats,
		test_gladiator_armor_reduces_damage,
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


func _input(button := "") -> SimInput:
	var input := SimInput.new()
	input.light_attack = button == "light"
	input.medium_attack = button == "medium"
	input.heavy_attack = button == "heavy"
	input.special_x = button == "x"
	input.special_b = button == "b"
	input.special_y = button == "y"
	input.super_1 = button == "s1"
	input.super_2 = button == "s2"
	input.ultimate = button == "ult"
	return input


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


func _hits(events: Array[Dictionary], target := 1) -> int:
	return events.filter(func(e): return e.type == "hit" and e.target == target).size()


## A level 1 fighter with 0 stats holding `main` (and `off`), a dummy `gap` px
## (body edge to body edge) to the east. `skill` goes on X, the first Super
## slot or the Ultimate, by its kind.
func _sim(main: WeaponData, off: WeaponData = null, gap := 20, skill: ActionData = null,
		stats := {}) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	player.weapon_2 = null
	player.off_hand_2 = null
	for key in stats:
		player.set(key, stats[key])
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
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	sim.fighters[0].super_milli = 3 * BAR
	return sim


func _button(a: ActionData) -> String:
	if a.is_special:
		return "x"
	return "s1" if a.super_cost == 1 else "ult"


func _full_gatling(main: WeaponData, off: WeaponData) -> void:
	var sim := _sim(main, off, 20)
	var dummy := sim.fighters[1]
	var light := main.light_attack
	var medium := (off if off else main).medium_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + _chain_sf(medium)
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var hits := 0
	var escaped := false
	for _i in 150:
		hits += _hits(_run(sim, 1, schedule))
		if hits >= 3:
			break
		if sim.tick > light_hit and hits >= 1 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	var name := main.display_name + (" + " + off.display_name if off else "")
	_check(hits == 3, "%s: all three attacks hit (%d)" % [name, hits])
	_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % name)


# --- The preset ---

func test_gladiator_preset_is_a_level_30_build() -> void:
	var p := GLADIATOR
	_check(p.display_name == "Gladiator" and p.level == 30, "a level 30 Gladiator")
	_check(p.stat_points_spent() == 145, "145 stat points (%d)" % p.stat_points_spent())
	_check(p.strength >= p.precision and p.strength - p.precision <= 10, "Strength and Precision roughly balanced")
	_check(p.weapon == AXE and p.off_hand == AXE and p.weapon_2 == HALBERD and p.off_hand_2 == null,
		"set 1 two Bloodsand Axes, set 2 the Colosseum Halberd")
	_check(CATALOG.presets.has(p), "in the Presets tab")
	_check(p.helm == ARMOR[0] and p.gloves == ARMOR[1] and p.chest == ARMOR[2] and p.pants == ARMOR[3],
		"wears the arena set")
	for piece in p.armor():
		_check(p.meets_requirement(piece), "meets %s's requirement" % piece.display_name)
	for set in 2:
		for a in p.specials_of(set) + p.supers_of(set) + [p.ultimate_of(set)]:
			_check(a.requirements_met(p), "meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(p.equip_weight() <= rules.carry_capacity(p), "carries its gear (%d / %d)"
		% [p.equip_weight(), rules.carry_capacity(p)])


func test_gladiator_sets_use_their_skills() -> void:
	var p := GLADIATOR
	_check(_names(p.specials) == ["Hurled Hatchet", "Cyclone Slash", "Lunge"] and p.supers == [WHIRLWIND, AXE_STORM]
		and p.ultimate == EXECUTION, "set 1: the arena showman")
	_check(p.specials_2 == [REAPING_HOOK, CRIMSON_GASH, CROWDS_ROAR]
		and _names(p.supers_2) == ["Impaler", "Earthsplitter"] and p.ultimate_2 == POLLICE_VERSO,
		"set 2: the halberdier executioner")
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(p, Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	for set in 2:
		f.weapon_set = set
		for a in f.specials() + f.supers() + [f.ultimate()]:
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])


# --- Weapons ---

func test_bloodsand_axe_stats() -> void:
	_check(AXE.types() == [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.RANGED], "Melee and Ranged")
	_check(AXE.damage == 18 and AXE.weight == 5 and not AXE.two_handed and not AXE.is_shield,
		"one-handed, base damage 18, weight 5")
	for sc in [AXE.scaling]:
		_check(sc.strength == 60 and sc.precision == 60, "scaling Str 60 / Prec 60")
	_check(AXE.attack_damage(AXE.light_attack) == 13 and AXE.attack_damage(AXE.medium_attack) == 22
		and AXE.attack_damage(AXE.heavy_attack) == 26, "70 / 123 / 147% of 18")
	_check(AXE.heavy_attack.projectile != null and AXE.heavy_attack.scaling_type == ActionData.WeaponClass.RANGED,
		"the heavy is a Ranged throw")
	_check(AXE.light_attack.auto_face_range > 0, "the light has the proximity lock")


func test_colosseum_halberd_stats() -> void:
	_check(HALBERD.types() == [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.RANGED], "Melee and Ranged")
	_check(HALBERD.damage == 21 and HALBERD.weight == 10 and HALBERD.two_handed, "two-handed, 21, weight 10")
	for sc in [HALBERD.scaling]:
		_check(sc.strength == 60 and sc.precision == 60, "scaling Str 60 / Prec 60")
	_check(HALBERD.heavy_attack.projectile != null
		and HALBERD.heavy_attack.scaling_type == ActionData.WeaponClass.RANGED, "the heavy is a Ranged throw")
	_check(HALBERD.light_attack.reach > AXE.light_attack.reach and HALBERD.medium_attack.reach > AXE.medium_attack.reach,
		"the halberd outreaches the axe")
	_check(HALBERD.light_attack.startup > AXE.light_attack.startup, "and pays for it in startup")


func test_gatlings_combo_on_paper() -> void:
	for w in [AXE, HALBERD]:
		_check(w.light_attack.hitstun >= w.medium_attack.startup + 2
			and w.medium_attack.hitstun >= w.heavy_attack.startup + 2, "%s gatling rule" % w.display_name)
		_check(w.heavy_attack.hitstun >= CYCLONE_SLASH.startup + 2 and w.heavy_attack.hitstun >= WHIRLWIND.startup + 2,
			"%s heavy covers Cyclone Slash and Whirlwind" % w.display_name)
	# The axe in the off hand next to other one-handed mains.
	for main in [AXE, WAR_HAMMER]:
		_check(main.light_attack.hitstun >= AXE.medium_attack.startup + 2
			and AXE.medium_attack.hitstun >= main.heavy_attack.startup + 2,
			"%s + off-hand Axe combos" % main.display_name)


func test_axe_full_gatling_is_a_true_combo() -> void:
	_full_gatling(AXE, null)


func test_dual_axes_full_gatling_is_a_true_combo() -> void:
	_full_gatling(AXE, AXE)


func test_halberd_full_gatling_is_a_true_combo() -> void:
	_full_gatling(HALBERD, null)


func test_axe_throw_flies_and_scales_as_ranged() -> void:
	var sim := _sim(AXE, null, 200)
	var events := _run(sim, 80, {0: [_input("heavy"), null]})
	_check(_hits(events) == 1, "the thrown axe hits 200 px away")
	_check(sim.fighters[1].health() == sim.fighters[1].stats.max_health - AXE.attack_damage(AXE.heavy_attack),
		"for 150% of the axe")
	var far := _sim(AXE, null, 400)
	_check(_hits(_run(far, 90, {0: [_input("heavy"), null]})) == 0, "but not 400 px away (320 px range)")


func test_halberd_hurl_flies_far() -> void:
	var sim := _sim(HALBERD, null, 380)
	_check(_hits(_run(sim, 90, {0: [_input("heavy"), null]})) == 1, "the hurled halberd hits 380 px away")


# --- Skills ---

func test_hurled_hatchet_hits_at_range() -> void:
	var sim := _sim(AXE, AXE, 350, HURLED_HATCHET)
	var player := sim.fighters[0]
	var events := _run(sim, 90, {0: [_input("x"), null]})
	_check(_hits(events) == 1, "the hatchet hits 350 px away")
	_check(player.mana_milli <= (player.stats.max_mana - HURLED_HATCHET.mana_cost) * 1000 + 90 * 3 * 1000 / 60,
		"costs its Mana")
	_check(HURLED_HATCHET.required_class == ActionData.WeaponClass.RANGED, "a Ranged Special")


func test_crowds_roar_speeds_up_the_user() -> void:
	var sim := _sim(AXE, AXE, 200, CROWDS_ROAR)
	var player := sim.fighters[0]
	_run(sim, CROWDS_ROAR.startup + 1, {0: [_input("x"), null]})
	_check(player.buff != null and player.buff.id == &"crowds_roar", "the crowd roars on the first AF")
	_check(player.buff.action_speed_percent > 100 and player.buff.move_speed_percent > 100, "faster moves and steps")
	_check(CROWDS_ROAR.required_class == ActionData.WeaponClass.NONE, "Neutral: no weapon needed")


func test_reaping_hook_hits_far_and_pulls_in() -> void:
	var sim := _sim(HALBERD, null, 100, REAPING_HOOK)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var events := _run(sim, REAPING_HOOK.startup + 1, {0: [_input("x"), null]})
	_check(_hits(events) == 1, "the hook reaches 100 px")
	_run(sim, 30)
	_check(sim.gap_px(player, dummy) < 70, "the target is pulled in (gap %d)" % sim.gap_px(player, dummy))
	var advantage := REAPING_HOOK.hitstun - (REAPING_HOOK.active - 1 + REAPING_HOOK.recovery)
	_check(advantage >= HALBERD.light_attack.startup + 2, "+%d on hit: links a Halberd Thrust" % advantage)


func test_crimson_gash_cuts_three_times() -> void:
	var sim := _sim(HALBERD, null, 40, CRIMSON_GASH)
	_check(_hits(_run(sim, 60, {0: [_input("x"), null]})) == 3, "three cuts")


func test_headsmans_cleave_leaps_in() -> void:
	var sim := _sim(HALBERD, null, 120, HEADSMANS_CLEAVE)
	var events := _run(sim, HEADSMANS_CLEAVE.startup + HEADSMANS_CLEAVE.active, {0: [_input("x"), null]})
	_check(_hits(events) == 1, "the leap carries the cleave 120 px")
	_check(sim.fighters[0].pos.x >= 80 * CombatSim.UNITS_PER_PX, "the user leapt forward")
	_check(HEADSMANS_CLEAVE.poise == ActionData.Poise.HEAVY, "heavy poise")


func test_axe_storm_saws_through() -> void:
	var sim := _sim(AXE, AXE, 100, AXE_STORM)
	var events := _run(sim, 90, {0: [_input("s1"), null]})
	_check(_hits(events) >= 4, "the spinning axes hit at least 4 times (%d)" % _hits(events))
	_check(sim.fighters[0].super_milli < 3 * BAR, "costs a bar")


func test_impaler_three_parts_combo() -> void:
	var sim := _sim(HALBERD, null, 70, IMPALER)
	var dummy := sim.fighters[1]
	var hits := 0
	var escaped := false
	for _i in 90:
		hits += _hits(_run(sim, 1, {0: [_input("s1"), null]}))
		if hits >= 1 and hits < 3 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(hits == 3, "thrust, lift and hurl all hit (%d)" % hits)
	_check(not escaped, "a true combo")
	_check(sim.gap_px(sim.fighters[0], dummy) > 100, "the hurl throws the target away")


func test_execution_dashes_in_and_the_blow_connects() -> void:
	var sim := _sim(AXE, AXE, 130, EXECUTION)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.stamina_milli = 0
	var hits := 0
	var escaped := false
	for _i in 90:
		hits += _hits(_run(sim, 1, {0: [_input("ult"), null]}))
		if hits == 1 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(hits == 2, "the dash-in and the death blow hit (%d)" % hits)
	_check(not escaped, "the blow lands inside the dash's hitstun")
	_check(player.buff == CROWDS_FAVOR, "the crowd's favor on contact")
	_check(player.stamina_milli >= (player.stats.max_stamina - 5) * 1000, "Stamina refilled")
	_check(EXECUTION.poise == ActionData.Poise.ULTIMATE and EXECUTION.cancels_anything, "an Ultimate")


func test_execution_whiff_gives_no_favor() -> void:
	var sim := _sim(AXE, AXE, 600, EXECUTION)
	_run(sim, 80, {0: [_input("ult"), null]})
	_check(sim.fighters[0].buff == null, "no favor without contact")
	_check(sim.fighters[0].super_milli == 0, "3 bars spent anyway")


func test_execution_is_invulnerable_through_sf_and_af() -> void:
	_check(EXECUTION.invulnerable_from == 0
		and EXECUTION.invulnerable_frames == EXECUTION.startup + EXECUTION.active, "invulnerable SF + AF")
	var sim := _sim(AXE, AXE, 600, EXECUTION)
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("ult"), null]})
	var safe := true
	for _i in EXECUTION.startup + EXECUTION.active - 2:
		safe = safe and player.is_invulnerable()
		_run(sim, 1)
	_check(safe, "untouchable while dashing in")
	_run(sim, 4)
	_check(player.action == EXECUTION.next_action and not player.is_invulnerable(),
		"the death blow can be hit on a whiff")


func test_pollice_verso_skewers_and_wins_the_crowd() -> void:
	var sim := _sim(HALBERD, null, 120, POLLICE_VERSO)
	var player := sim.fighters[0]
	var events := _run(sim, 90, {0: [_input("ult"), null]})
	_check(_hits(events) >= 5, "the halberd skewers 5+ times (%d)" % _hits(events))
	_check(player.buff == CROWDS_FAVOR, "the crowd's favor on contact")
	_check(POLLICE_VERSO.required_class == ActionData.WeaponClass.RANGED, "a Ranged Ultimate")


# --- Armor ---

func test_gladiator_armor_stats() -> void:
	# Slot, requirement (Str and Prec), defense, Glancing Blows %, weight.
	var expected := [[0, 15, 2, 3, 5], [1, 10, 1, 2, 3], [2, 30, 4, 6, 12], [3, 20, 3, 5, 8]]
	var defense := 0
	var glancing := 0
	var weight := 0
	for k in 4:
		var piece: ArmorData = ARMOR[k]
		var e: Array = expected[k]
		_check(piece.slot == e[0] and piece.requirement == e[1] and piece.defense == e[2]
			and piece.glancing_percent == e[3] and piece.weight == e[4],
			"%s: slot, requirement, defense, Glancing Blows, weight" % piece.display_name)
		_check(piece.armor_type == ArmorData.ArmorType.BRIGANDINE and piece.rarity == ArmorData.Rarity.NORMAL,
			"%s: Brigandine, Normal" % piece.display_name)
		_check(piece.required_stats() == [&"strength", &"precision"], "%s needs Str and Prec" % piece.display_name)
		_check(CATALOG.armor.has(piece), "%s is in the catalog" % piece.display_name)
		defense += piece.defense
		glancing += piece.glancing_percent
		weight += piece.weight
	_check(defense == 10 and glancing == 16 and weight == 28,
		"medium tier, half of each: 10 defense and 16% Glancing Blows for 28 weight")
	_check(GLADIATOR.total_defense() == 10 and GLADIATOR.glancing_percent() == 16 and GLADIATOR.max_barrier() == 0,
		"the Gladiator gets all of it")


func test_gladiator_armor_reduces_damage() -> void:
	var bare := _sim(AXE, null, 20)
	_run(bare, 30, {0: [_input("heavy"), null]})
	var unarmored := bare.fighters[1].stats.max_health - bare.fighters[1].health()
	var sim := _sim(AXE, null, 20)
	var dummy: FighterStats = sim.fighters[1].stats
	dummy.helm = ARMOR[0]
	dummy.gloves = ARMOR[1]
	dummy.chest = ARMOR[2]
	dummy.pants = ARMOR[3]
	dummy.strength = 30
	dummy.precision = 30
	_run(sim, 30, {0: [_input("heavy"), null]})
	# Staggered damage is still to come: count it in.
	var armored := dummy.max_health - sim.fighters[1].health() + sim.fighters[1].stagger()
	var expected := (unarmored * CONFIG.defense_scale + (CONFIG.defense_scale + 10) / 2) / (CONFIG.defense_scale + 10)
	_check(armored < unarmored and absi(armored - expected) <= 2,
		"10 defense: %d -> %d (expected about %d)" % [unarmored, armored, expected])
	_check(sim.fighters[1].stagger() > 0, "and part of it is staggered")


## Display names of Skills, to compare loadouts.
func _names(skills: Array) -> Array:
	return skills.map(func(a): return a.display_name)


## Frames from the end of a hit's freeze to a gatling's next attack hitting:
## none when gatlings skip the SF (SimConfig.gatling_skips_startup).
func _chain_sf(a: ActionData) -> int:
	return 0 if CONFIG.gatling_skips_startup else a.startup
