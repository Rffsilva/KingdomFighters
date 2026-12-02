extends SceneTree
## Headless tests for the Crusader preset and its content (Censer Flail,
## Dawnbreaker, the Templar set and the Crusader's Skills). Run with:
##   godot --headless --path . --script res://tests/test_crusader.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const CRUSADER: FighterStats = preload("res://data/presets/crusader_dawnbreaker.tres")
const MACE: WeaponData = preload("res://data/weapons/sacred_mace/sacred_mace.tres")
const FLAIL: WeaponData = preload("res://data/weapons/censer_flail/censer_flail.tres")
const STAR: WeaponData = preload("res://data/weapons/dawnbreaker/dawnbreaker.tres")
const BURNING_CHARGE: ActionData = preload("res://data/specials/burning_charge.tres")
const CENSER_STORM: ActionData = preload("res://data/specials/censer_storm.tres")
const HALLOWED_EMBERS: ActionData = preload("res://data/specials/hallowed_embers.tres")
const FALLING_STAR: ActionData = preload("res://data/specials/falling_star.tres")
const ZEALOTS_FURY: ActionData = preload("res://data/supers/zealots_fury.tres")
const AEGIS: ActionData = preload("res://data/supers/aegis_of_flame.tres")
const CLEANSING_FIRE: ActionData = preload("res://data/supers/cleansing_fire.tres")
const DIVINE_VERDICT: ActionData = preload("res://data/supers/divine_verdict.tres")
const CRUSADE: ActionData = preload("res://data/supers/crusade.tres")
const PYRE: ActionData = preload("res://data/supers/pyre.tres")
const SUNFALL: ActionData = preload("res://data/supers/sunfall.tres")
const HELM: ArmorData = preload("res://data/armor/templar/templar_great_helm.tres")
const GAUNTLETS: ArmorData = preload("res://data/armor/templar/templar_gauntlets.tres")
const TABARD: ArmorData = preload("res://data/armor/templar/templar_tabard.tres")
const GREAVES: ArmorData = preload("res://data/armor/templar/templar_greaves.tres")
const RULES := preload("res://scripts/sim/stat_rules.gd")

## The weapons and Skills the tests press, slot by slot: the Crusader's original
## loadout (the Flails on set 1), so each Skill keeps a button whatever the
## preset equips now (the preset's own picks are checked by the sets test).
const TEST_KIT := {
	"weapon": FLAIL, "specials": [preload("res://data/specials/burning_charge.tres"), preload("res://data/specials/censer_storm.tres"), preload("res://data/specials/hallowed_embers.tres")],
	"supers": [preload("res://data/supers/zealots_fury.tres"), preload("res://data/supers/aegis_of_flame.tres")],
	"ultimate": preload("res://data/supers/crusade.tres"),
}

## The second fixture loadout (the kits that used to be weapon set 2).
const TEST_KIT_2 := {
	"weapon": STAR,
	"specials": [preload("res://data/specials/falling_star.tres"), preload("res://data/specials/holy_pillar.tres"), preload("res://data/specials/shoulder_charge.tres")],
	"supers": [preload("res://data/supers/cleansing_fire.tres"), preload("res://data/supers/divine_verdict.tres")],
	"ultimate": preload("res://data/supers/pyre.tres"),
}

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# These tests check each Skill's own numbers: the rule "a cast hits harder the longer it takes"
	# is switched off here and has its own test in test_casts.gd.
	CONFIG.set(&"cast_power_percent_per_second", 0)
	CONFIG.set("stat_rules", StatRules.unboosted())  # these check the Skills' own data
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_crusader_preset_is_a_level_30_build,
		test_crusader_sets_use_their_skills,
		test_crusader_is_in_the_catalog,
		test_censer_flail_stats,
		test_dawnbreaker_stats,
		test_dual_censer_flails_full_gatling_is_a_true_combo,
		test_dawnbreaker_full_gatling_is_a_true_combo,
		test_dawn_smite_hits_all_around,
		test_burning_charge_closes_in_and_stops_on_contact,
		test_censer_storm_hits_three_times_all_around,
		test_hallowed_embers_burn_a_spot_ahead,
		test_falling_star_leaps_in,
		test_morning_star_crush_combos_from_the_combo,
		test_zealots_fury_flurry_ends_in_a_finisher,
		test_aegis_of_flame_burns_around_and_buffs_hit_or_miss,
		test_cleansing_fire_is_a_multi_hit_wave,
		test_divine_verdict_two_blows_combo,
		test_crusade_dashes_in_and_buffs_on_contact,
		test_crusade_whiff_gives_no_buff,
		test_a_light_links_after_crusade,
		test_pyre_burns_around_and_heals,
		test_pyre_makes_a_boss_flinch,
		test_sunfall_strikes_a_spot_ahead,
		test_templar_set_stats,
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
	if button == "ult":
		input.set_meta(&"big_super", true)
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
		_use_big_super(sim, inputs)
		sim.step(inputs)
		all_events.append_array(sim.events)
	return all_events


func _hits(events: Array[Dictionary]) -> int:
	return events.filter(func(e): return e.type == "hit").size()


## Damage dealt by status effects (the burn) in these events.
func _dot(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage
	return total


## The player (stats at 0, so damage stays unscaled) with the Crusader's
## weapons and Skills, on weapon set `set`, with a full Super gauge; the
## dummy (no AI) `distance` px to the east (center to center), facing west.
func _crusader_sim(distance := 60, set := 0, dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	for field in ["weapon", "specials", "supers"]:
		player.set(field, CRUSADER.get(field))
	var kit: Dictionary = TEST_KIT_2 if set == 1 else TEST_KIT
	for field in kit:
		if kit[field] is Array:
			var skills: Array[ActionData] = []
			skills.assign(kit[field])
			player.set(field, skills)
		elif field == "ultimate":
			# The old Ultimate is a big Super: the "ult" press puts it in the Super slot.
			player.set_meta(&"big_super", kit[field])
		else:
			player.set(field, kit[field])
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = dummy_rank
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(distance, 0), 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


func _lost(sim: CombatSim) -> int:
	var dummy := sim.fighters[1]
	return dummy.stats.max_health - dummy.health()


func _gatling_is_a_true_combo(main: WeaponData, off: WeaponData) -> void:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	var dummy_stats: FighterStats = DUMMY.duplicate()
	dummy_stats.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy_stats, Vector2i(52, 0), 4)
	var dummy := sim.fighters[1]
	var light := main.light_attack
	var medium := off.medium_attack if off else main.medium_attack
	var heavy := main.heavy_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var total := main.attack_damage(light) + (off if off else main).attack_damage(medium) + main.attack_damage(heavy)
	var escaped := false
	for _i in 140:
		_run(sim, 1, schedule)
		if _lost(sim) == total:
			break
		if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % main.display_name)
	_check(_lost(sim) == total, "%s: all three attacks hit (%d, got %d)" % [main.display_name, total, _lost(sim)])


# --- The preset ---

func test_crusader_preset_is_a_level_30_build() -> void:
	var r: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else RULES.new()
	_check(CRUSADER.display_name == "Crusader Morning Star" and CRUSADER.level == 30, "the Crusader, level 30")
	_check(CRUSADER.stat_points_spent() == 180, "180 stat points (got %d)" % CRUSADER.stat_points_spent())
	_check(CRUSADER.strength >= 80 and CRUSADER.spirit >= 80 and CRUSADER.intelligence == 0
		and CRUSADER.dexterity == 0, "a Strength / Spirit build")
	_check(CRUSADER.weapon.family_id() == STAR.id, "a two-handed Dawnbreaker family weapon")
	_check(CRUSADER.learned_specials.size() == 10 and CRUSADER.learned_supers.size() == 9, "10 Specials and 9 Supers learned")
	var learned := CRUSADER.learned_specials + CRUSADER.learned_supers
	for a in learned:
		_check(a.requirements_met(CRUSADER), "meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
	_check(CRUSADER.chest.armor_type == ArmorData.ArmorType.TEMPLAR_MAIL, "wears Templar Mail")
	for piece in CRUSADER.armor():
		_check(CRUSADER.meets_requirement(piece), "meets %s's requirement" % piece.display_name)
	# The set's 13 and 38, grown by the preset's stats (ArmorData.scaling).
	_check(CRUSADER.total_defense() >= 13 and CRUSADER.armor_health_percent() > 15 and CRUSADER.max_barrier() == 0,
		"13 defense and over +15% Health, no Barrier")
	_check(CRUSADER.equip_weight() <= r.carry_capacity(CRUSADER), "carries its gear (%d / %d)"
		% [CRUSADER.equip_weight(), r.carry_capacity(CRUSADER)])


func test_crusader_sets_use_their_skills() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(CRUSADER, Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var all := {}
	for set in 1:
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		_check(skills.size() == 3 and not skills.has(null), "set %d: 2 Specials and a Super" % (set + 1))
		for a in skills:
			if a:
				all[a] = true
				_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
				var learned := CRUSADER.learned_specials + CRUSADER.learned_supers
				_check(learned.has(a), "%s is learned" % a.display_name)
				_check(a.required_class in [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.HOLY,
					ActionData.WeaponClass.NONE], "%s is Melee, Holy or Neutral" % a.display_name)
	_check(all.size() == 3, "3 different Skills")


func test_crusader_is_in_the_catalog() -> void:
	_check(CATALOG.presets.has(CRUSADER), "a preset")
	_check(CATALOG.weapons.has(FLAIL) and CATALOG.weapons.has(STAR), "both weapons")
	for piece in [HELM, GAUNTLETS, TABARD, GREAVES]:
		_check(CATALOG.armor.has(piece), "%s" % piece.display_name)
	for a in [BURNING_CHARGE, CENSER_STORM, HALLOWED_EMBERS, FALLING_STAR]:
		_check(CATALOG.specials.has(a), "%s" % a.display_name)
	for a in [ZEALOTS_FURY, AEGIS, CLEANSING_FIRE, DIVINE_VERDICT]:
		_check(CATALOG.supers.has(a), "%s" % a.display_name)
	for a in [CRUSADE, PYRE, SUNFALL]:
		_check(CATALOG.supers.has(a), "%s" % a.display_name)


# --- Weapons ---

func test_censer_flail_stats() -> void:
	_check(FLAIL.types() == [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.HOLY], "Melee and Holy")
	_check(FLAIL.damage == 16 and not FLAIL.two_handed, "14 damage, weight 5, one-handed")
	for sc in [FLAIL.scaling]:
		_check(sc.strength == 364 and sc.spirit == 364, "scales Str 364 / Spirit 364")
	_check(FLAIL.light_attack == MACE.light_attack and FLAIL.medium_attack == MACE.medium_attack
		and FLAIL.heavy_attack == MACE.heavy_attack and (FLAIL.defense == MACE.defense or FLAIL.shield), "the Flails' move set")
	_check(FLAIL.attack_damage(FLAIL.light_attack) == 10, "light: 9 at 0 stats")
	_check(FLAIL.school == WeaponData.School.MELEE and MACE.school == WeaponData.School.MELEE,
		"Melee school: Strength grows both")


func test_dawnbreaker_stats() -> void:
	_check(STAR.types() == [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.HOLY], "Melee and Holy")
	_check(STAR.damage == 11 and STAR.two_handed, "10 damage, weight 10, two-handed")
	for sc in [STAR.scaling]:
		_check(sc.strength == 303 and sc.spirit == 303, "scales Str 303")
	var moves := [STAR.light_attack, STAR.medium_attack, STAR.heavy_attack]
	for k in 2:
		_check(moves[k].damage_percent < moves[k + 1].damage_percent,
			"%s hits softer than %s" % [moves[k].display_name, moves[k + 1].display_name])
	_check(STAR.attack_damage(STAR.light_attack) == 10 and STAR.attack_damage(STAR.heavy_attack) == 19,
		"light 16, heavy 31 at 0 stats")
	# Slower than the Flails, faster than the Greatmaul (Colossal).
	_check(STAR.light_attack.startup > MACE.light_attack.startup and STAR.heavy_attack.startup < 30,
		"between a Flail and a Colossal Weapon")


func test_dual_censer_flails_full_gatling_is_a_true_combo() -> void:
	_gatling_is_a_true_combo(FLAIL, null)


func test_dawnbreaker_full_gatling_is_a_true_combo() -> void:
	_gatling_is_a_true_combo(STAR, null)
	_check(STAR.light_attack.hitstun >= STAR.medium_attack.startup + 2
		and STAR.medium_attack.hitstun >= STAR.heavy_attack.startup + 2, "hitstun >= next SF + 2")


## Morning Star Crush steps in, so it connects out of one, two or all three
## Combo hits of the morning star while the target is still in hitstun, also
## from the Combo's far range (Ricardo, 2026-11-16: it was too hard to combo into).
func test_morning_star_crush_combos_from_the_combo() -> void:
	var crush: ActionData = load("res://data/specials/morning_star_crush.tres")
	for combo_hits in [1, 2, 3]:
		for distance in [52, 75]:
			var player: FighterStats = PLAYER.duplicate()
			player.weapon = STAR
			var specials: Array[ActionData] = [crush]
			player.specials = specials
			var dummy_stats: FighterStats = DUMMY.duplicate()
			dummy_stats.ai_attack_interval = 0
			var sim := CombatSim.new(CONFIG)
			sim.add_fighter(player, Vector2i(0, 0), 0)
			sim.add_fighter(dummy_stats, Vector2i(distance, 0), 4)
			var me := sim.fighters[0]
			var dummy := sim.fighters[1]
			var hits := 0
			var escaped := false
			var crushed := false
			for _i in 300:
				var button := "x" if hits >= combo_hits else ("light" if hits > 0 or me.status != FighterState.Status.ACTION else "")
				for e in _run(sim, 1, {sim.tick: [_input(button), null]}):
					if e.type == "hit":
						hits += 1
						crushed = hits > combo_hits
				if crushed:
					break
				if hits > 0 and dummy.status != FighterState.Status.HITSTUN:
					escaped = true
			# No true combo any more (nothing holds the target but a stun): the queued Crush lands.
			_check(crushed, "Morning Star Crush lands after %d Combo hit(s) from %d px" % [combo_hits, distance])


func test_dawn_smite_hits_all_around() -> void:
	var smite := STAR.heavy_attack
	var sim := _crusader_sim(60, 1)
	var dummy := sim.fighters[1]
	dummy.pos = Vector2i(-70, 0) * CombatSim.UNITS_PER_PX
	_run(sim, smite.startup + 1, {0: [_input("heavy"), null]})
	_check(_lost(sim) == STAR.attack_damage(smite), "the Dawn Smite hits behind the user")


# --- Specials ---

func test_burning_charge_closes_in_and_stops_on_contact() -> void:
	var sim := _crusader_sim(130)
	var player := sim.fighters[0]
	var events := _run(sim, BURNING_CHARGE.total_frames() + BURNING_CHARGE.hitstop, {0: [_input("x"), null]})
	_check(_lost(sim) - _dot(events) == FLAIL.attack_damage(BURNING_CHARGE), "hits from 130 px away (lost %d)" % _lost(sim))
	_check(sim.fighters[1].status_effect == BURNING_CHARGE.hit_status, "sets the target burning")
	_check(player.pos.x < BURNING_CHARGE.move_distance * CombatSim.UNITS_PER_PX, "stopped on contact")


func test_censer_storm_hits_three_times_all_around() -> void:
	var sim := _crusader_sim(60)
	sim.fighters[1].pos = Vector2i(-60, 0) * CombatSim.UNITS_PER_PX
	var events := _run(sim, CENSER_STORM.total_frames() + 30, {0: [_input("b"), null]})
	_check(_hits(events) == 3, "three hits behind the user (got %d)" % _hits(events))
	_check(_lost(sim) - _dot(events) == 3 * FLAIL.attack_damage(CENSER_STORM), "3 × %d" % FLAIL.attack_damage(CENSER_STORM))


func test_hallowed_embers_burn_a_spot_ahead() -> void:
	var at := HALLOWED_EMBERS.projectile.spawn_distance
	var sim := _crusader_sim(at)
	var events := _run(sim, HALLOWED_EMBERS.startup + HALLOWED_EMBERS.projectile.lifetime + 2, {0: [_input(_promote(sim, "y")), null]})
	_check(_hits(events) == HALLOWED_EMBERS.projectile.max_hits, "the embers burn %d times (got %d)"
		% [HALLOWED_EMBERS.projectile.max_hits, _hits(events)])
	_check(_lost(sim) - _dot(events) == HALLOWED_EMBERS.damage * HALLOWED_EMBERS.projectile.max_hits, "spell damage per hit")
	_check(_dot(events) > 0, "and the target burns")
	var far := _crusader_sim(300)
	_run(far, HALLOWED_EMBERS.startup + HALLOWED_EMBERS.projectile.lifetime + 2, {0: [_input(_promote(far, "y")), null]})
	_check(_lost(far) == 0, "nothing past the burning ground")


func test_falling_star_leaps_in() -> void:
	var sim := _crusader_sim(150, 1)
	var player := sim.fighters[0]
	var events := _run(sim, FALLING_STAR.total_frames() + FALLING_STAR.hitstop, {0: [_input("x"), null]})
	_check(_lost(sim) - _dot(events) == STAR.attack_damage(FALLING_STAR), "lands on a target 150 px away (lost %d)" % _lost(sim))
	_check(player.pos.x >= 100 * CombatSim.UNITS_PER_PX, "leapt forward")


# --- Supers ---

func test_zealots_fury_flurry_ends_in_a_finisher() -> void:
	var sim := _crusader_sim(60)
	var dummy := sim.fighters[1]
	var finisher := ZEALOTS_FURY.next_action
	var events := _run(sim, 120, {0: [_input("s1"), null]})
	var flurry := events.filter(func(e): return e.type == "hit" and e.get("action", &"") == ZEALOTS_FURY.id).size()
	var final := events.filter(func(e): return e.type == "hit" and e.get("action", &"") == finisher.id).size()
	_check(flurry == 6, "six flurry hits (got %d)" % flurry)
	_check(final == 1, "then the finisher")
	_check(_lost(sim) - _dot(events) == 6 * FLAIL.attack_damage(ZEALOTS_FURY) + FLAIL.attack_damage(finisher),
		"all damage (lost %d)" % _lost(sim))
	_check(dummy.pos.x > 120 * CombatSim.UNITS_PER_PX, "the finisher throws it away")


func test_aegis_of_flame_burns_around_and_buffs_hit_or_miss() -> void:
	var sim := _crusader_sim(60)
	sim.fighters[1].pos = Vector2i(-60, 0) * CombatSim.UNITS_PER_PX
	var events := _run(sim, AEGIS.total_frames(), {0: [_input(_promote(sim, "s2")), null]})
	_check(_hits(events) == 4, "four hits all around (got %d)" % _hits(events))
	_check(_lost(sim) >= 4 * AEGIS.damage, "spell damage, plus the aura's burn once buffed")
	var whiff := _crusader_sim(700)
	_run(whiff, AEGIS.startup + 1, {0: [_input(_promote(whiff, "s2")), null]})
	_check(whiff.fighters[0].buff == AEGIS.self_buff, "buffed on the first AF frame, even on a whiff")
	_check(whiff.flinch_threshold(whiff.fighters[0]) > ActionData.Poise.LIGHT, "lights no longer flinch")


func test_cleansing_fire_is_a_multi_hit_wave() -> void:
	var sim := _crusader_sim(220, 1)
	var events := _run(sim, 90, {0: [_input("s1"), null]})
	_check(_hits(events) == CLEANSING_FIRE.projectile.max_hits, "%d hits 220 px away (got %d)"
		% [CLEANSING_FIRE.projectile.max_hits, _hits(events)])
	_check(_lost(sim) - _dot(events) == CLEANSING_FIRE.damage * CLEANSING_FIRE.projectile.max_hits, "spell damage per hit")
	_check(_dot(events) > 0, "and the target burns")


func test_divine_verdict_two_blows_combo() -> void:
	var sim := _crusader_sim(70, 1)
	var dummy := sim.fighters[1]
	var burst := DIVINE_VERDICT.next_action
	var total := STAR.attack_damage(DIVINE_VERDICT) + STAR.attack_damage(burst)
	var first_hit := -1
	var escaped := false
	for _i in 120:
		_run(sim, 1, {0: [_input(_promote(sim, "s2")), null]})
		if first_hit < 0 and _lost(sim) > 0:
			first_hit = sim.tick
		if _lost(sim) == total:
			break
		if first_hit >= 0 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(_lost(sim) == total, "the smash and the burst hit (%d, got %d)" % [total, _lost(sim)])
	_check(not escaped, "the dummy stays in hitstun between them")
	_check(DIVINE_VERDICT.startup + 2 <= STAR.heavy_attack.hitstun, "combos after the Dawn Smite")


# --- Ultimates ---

func test_crusade_dashes_in_and_buffs_on_contact() -> void:
	var sim := _crusader_sim(160)
	var player := sim.fighters[0]
	player.dodge_charges = 0
	var events := _run(sim, CRUSADE.total_frames(), {0: [_input("ult"), null]})
	# The burn it sets ticks during the run now (nothing freezes on a hit).
	var burn := 0
	for e in events:
		if e.type == "dot":
			burn += e.damage
	_check(_lost(sim) - burn == FLAIL.attack_damage(CRUSADE), "connected from 160 px away (lost %d, burn %d)" % [_lost(sim), burn])
	_check(player.buff == CRUSADE.contact_buff, "Crusade buff on contact")
	_check(player.dodge_charges == sim.rules.dodge_charges, "dodge charges refilled")
	_check(player.pos.x < CRUSADE.move_distance * CombatSim.UNITS_PER_PX, "the dash stopped on contact")
	# The buff's burn adds damage to the next weapon attack.
	_run(sim, 60)
	var before := _lost(sim)
	var light := _run(sim, 30, {sim.tick: [_input("light"), null]})
	_check(_lost(sim) - before - _dot(light) == FLAIL.attack_damage(FLAIL.light_attack) + CRUSADE.contact_buff.hit_bonus_damage,
		"a light burns for +%d" % CRUSADE.contact_buff.hit_bonus_damage)


func test_crusade_whiff_gives_no_buff() -> void:
	var sim := _crusader_sim(700)
	_run(sim, CRUSADE.total_frames() + 2, {0: [_input("ult"), null]})
	_check(sim.fighters[0].buff == null, "no buff without contact")


func test_a_light_links_after_crusade() -> void:
	var sim := _crusader_sim(160)
	var dummy := sim.fighters[1]
	var schedule := {0: [_input("ult"), null]}
	for t in range(CRUSADE.startup + 2, 90, 2):
		schedule[t] = [_input("light"), null]
	var most := 0
	for _i in 90:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
	_check(most >= 2, "Crusade, light: a combo (got %d hits)" % most)


func test_pyre_burns_around_and_heals() -> void:
	var sim := _crusader_sim(60, 1)
	var player := sim.fighters[0]
	sim.fighters[1].pos = Vector2i(-110, 0) * CombatSim.UNITS_PER_PX
	player.health_milli = 100 * 1000
	var events := _run(sim, PYRE.startup + 1, {0: [_input("ult"), null]})
	_check(player.health() == 100 + PYRE.heal, "healed %d at 0 stats (got %d)" % [PYRE.heal, player.health()])
	events.append_array(_run(sim, PYRE.active + 60))
	var hits := (PYRE.active + PYRE.rehit_interval - 1) / PYRE.rehit_interval
	_check(_hits(events) == hits, "%d hits behind the user (got %d)" % [hits, _hits(events)])
	_check(_lost(sim) - _dot(events) == hits * PYRE.damage, "spell damage per hit")
	_check(_dot(events) > 0, "the Pyre sets its targets Burning")
	# Scaled: Holy scaling heals more with the Crusader's stats.
	var strong := _crusader_sim(600, 1)
	strong.fighters[0].stats.strength = 50
	strong.fighters[0].stats.spirit = 50
	strong.fighters[0].health_milli = 100 * 1000
	_run(strong, PYRE.startup + 1, {0: [_input("ult"), null]})
	_check(strong.fighters[0].health() > 100 + PYRE.heal, "heals more with Strength and Spirit")


func test_pyre_makes_a_boss_flinch() -> void:
	var sim := _crusader_sim(80, 1, FighterStats.Rank.BOSS)
	_run(sim, PYRE.startup + 1, {0: [_input("ult"), null]})
	_check(sim.fighters[1].status != FighterState.Status.HITSTUN, "a Boss is never stunned")


func test_sunfall_strikes_a_spot_ahead() -> void:
	var at := SUNFALL.projectile.spawn_distance
	for pair in [[at, true]]:
		var sim := _crusader_sim(pair[0])
		var f := sim.fighters[0]
		f.stats.supers = [SUNFALL]
		var events := _run(sim, SUNFALL.startup + SUNFALL.projectile.lifetime + 2, {0: [_input("ult"), null]})
		if pair[1]:
			_check(_hits(events) == SUNFALL.projectile.max_hits, "the column hits %d times (got %d)"
				% [SUNFALL.projectile.max_hits, _hits(events)])
			_check(_lost(sim) == SUNFALL.damage * SUNFALL.projectile.max_hits, "spell damage per hit")
		else:
			_check(_lost(sim) == 0, "nothing hits right in front")


# --- Armor ---

func test_templar_set_stats() -> void:
	var pieces := [HELM, GAUNTLETS, TABARD, GREAVES]
	var slots := [ArmorData.Slot.HELM, ArmorData.Slot.GLOVES, ArmorData.Slot.CHEST, ArmorData.Slot.PANTS]
	var defense := 0
	var health := 0
	var weight := 0
	for k in 4:
		var piece: ArmorData = pieces[k]
		_check(piece.slot == slots[k] and piece.rarity == ArmorData.Rarity.NORMAL, "%s slot and rarity" % piece.display_name)
		_check(piece.armor_type == ArmorData.ArmorType.TEMPLAR_MAIL and piece.barrier == 0,
			"%s is Templar Mail" % piece.display_name)
		defense += piece.defense
		health += piece.health_percent
		weight += piece.weight
	# Half of a Plate and of a Vestments set at this weight.
	# 26 weight since the gear tiers (tier 1 at most 20, what a level 1 character carries).
	_check(defense == 13 and health == 15 and weight == 26,
		"13 defense, +15%% Health for 26 weight (got %d, %d, %d)" % [defense, health, weight])
	for piece in pieces:
		_check(piece.tier == 2 and piece.requirement == 15, "%s is tier 2: Str 15 / Spirit 15" % piece.display_name)
	# A heavy from the Morning Star into the Templar set: × 70 / 83.
	var wearer: FighterStats = DUMMY.duplicate()
	wearer.ai_attack_interval = 0
	wearer.strength = 50
	wearer.spirit = 50
	wearer.health_regen = false
	wearer.helm = HELM
	wearer.gloves = GAUNTLETS
	wearer.chest = TABARD
	wearer.pants = GREAVES
	var weak: FighterStats = wearer.duplicate()
	weak.spirit = 0
	_check(wearer.total_defense() == 13 and weak.armor_health_percent() < wearer.armor_health_percent(),
		"without Spirit the Vestments give no Health, its defense stays")
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = STAR
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(wearer, Vector2i(60, 0), 4)
	_run(sim, STAR.heavy_attack.startup + 2, {0: [_input("heavy"), null]})
	var expected := STAR.attack_damage(STAR.heavy_attack) * CONFIG.defense_scale / (CONFIG.defense_scale + 13)
	var lost := sim.fighters[1].max_health() - sim.fighters[1].health()
	# Regeneration may already have won a point back.
	_check(lost <= expected + 1 and lost >= expected - 2, "the heavy deals about %d through the set (got %d)" % [expected, lost])


## Display names of Skills, to compare loadouts.
func _names(skills: Array) -> Array:
	return skills.map(func(a): return a.display_name)


## The kit has 2 Specials and a Super: this preset's third Special ("y") and
## second Super ("s2") go into the first slot for the test, and the button
## that casts them is returned. Other buttons come back as they are.
func _promote(sim: CombatSim, button: String) -> String:
	if button != "y" and button != "s2":
		return button
	var f := sim.fighters[0]
	var stats := f.stats
	if not stats.has_meta("promoted"):
		var specials: Array[ActionData] = stats.specials
		var supers: Array[ActionData] = stats.supers
		var picked: Array[ActionData] = []
		picked.append(specials[2] if button == "y" else supers[1])
		if button == "y":
			stats.specials = picked
		else:
			stats.supers = picked
		stats.set_meta("promoted", button)
	return "x" if button == "y" else "s1"


## A press of "ult" (the retired Ultimate button) fires the fixture kit's old
## Ultimate, a big Super now: it takes the Super slot of the fighter pressing it,
## unless the test already put a big Super there.
func _use_big_super(sim: CombatSim, inputs: Array[SimInput]) -> void:
	for k in inputs.size():
		var f := sim.fighters[k] if k < sim.fighters.size() else null
		if not (inputs[k] and inputs[k].has_meta(&"big_super") and f and f.stats.has_meta(&"big_super")):
			continue
		var slot := f.stats.supers
		if slot.is_empty() or slot[0] == null or not slot[0].cancels_anything:
			f.stats.supers = [f.stats.get_meta(&"big_super")]
