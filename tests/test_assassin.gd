extends SceneTree
## Tests for the Assassin preset and its content: the Ritual Daggers
## (Rimeblood Kris) and Spellblades (Gloamfrost Spellblade) move sets, the
## Assassin's Skills and the Shadowweave set.
## Run with: godot --headless --path . --script res://tests/test_assassin.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ASSASSIN: FighterStats = preload("res://data/presets/assassin.tres")
const KRIS: WeaponData = preload("res://data/weapons/rimeblood_kris/rimeblood_kris.tres")
const SPELLBLADE: WeaponData = preload("res://data/weapons/gloamfrost_spellblade/gloamfrost_spellblade.tres")
const RIME_KNIFE: ActionData = preload("res://data/specials/rime_knife.tres")
const SHADOW_STEP: ActionData = preload("res://data/specials/shadow_step.tres")
const HOARFROST_SIGIL: ActionData = preload("res://data/specials/hoarfrost_sigil.tres")
const FROST_CRESCENT: ActionData = preload("res://data/specials/frost_crescent.tres")
const WRAITH_THRUST: ActionData = preload("res://data/specials/wraith_thrust.tres")
const SHATTER: ActionData = preload("res://data/specials/shatter.tres")
const FROST_FLURRY: ActionData = preload("res://data/supers/frost_flurry.tres")
const HAIL_OF_KNIVES: ActionData = preload("res://data/supers/hail_of_knives.tres")
const FROZEN_WALTZ: ActionData = preload("res://data/supers/frozen_waltz.tres")
const WINTER_MOON: ActionData = preload("res://data/supers/winter_moon.tres")
const ABSOLUTE_ZERO: ActionData = preload("res://data/supers/absolute_zero.tres")
const NIGHTFALL: ActionData = preload("res://data/supers/nightfall_execution.tres")
const WRAITH_VEIL: BuffData = preload("res://data/supers/wraith_veil.tres")
const COWL: ArmorData = preload("res://data/armor/shadowweave/helm.tres")
const WRAPS: ArmorData = preload("res://data/armor/shadowweave/gloves.tres")
const COAT: ArmorData = preload("res://data/armor/shadowweave/chest.tres")
const LEGGINGS: ArmorData = preload("res://data/armor/shadowweave/pants.tres")
const BAR := 100 * 1000

## The weapons and Skills the tests press, slot by slot: the Assassin's original
## loadout (the Krises on set 1), so each Skill keeps a button whatever the
## preset equips now (the preset's own picks are checked by the sets test).
const TEST_KIT := {
	"weapon": KRIS, "off_hand": KRIS, "weapon_2": SPELLBLADE, "off_hand_2": null,
	"specials": [preload("res://data/specials/rime_knife.tres"), preload("res://data/specials/shadow_step.tres"), preload("res://data/specials/hoarfrost_sigil.tres")],
	"supers": [preload("res://data/supers/frost_flurry.tres"), preload("res://data/supers/hail_of_knives.tres")],
	"ultimate": preload("res://data/supers/absolute_zero.tres"),
	"specials_2": [preload("res://data/specials/frost_crescent.tres"), preload("res://data/specials/wraith_thrust.tres"), preload("res://data/specials/shatter.tres")],
	"supers_2": [preload("res://data/supers/frozen_waltz.tres"), preload("res://data/supers/winter_moon.tres")],
	"ultimate_2": preload("res://data/supers/nightfall_execution.tres"),
}

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_assassin_preset_is_a_level_30_build,
		test_assassin_skills_fit_their_weapon_sets,
		test_assassin_preset_is_in_the_catalog,
		test_ritual_dagger_stats,
		test_ritual_dagger_is_the_fastest_weapon,
		test_spellblade_stats,
		test_dual_kris_full_gatling_is_a_true_combo,
		test_kris_off_hand_combos_with_other_one_handers,
		test_spellblade_full_gatling_is_a_true_combo,
		test_hex_knife_is_thrown,
		test_rime_lunge_closes_in,
		test_gloam_wave_flies_from_the_spellblade,
		test_rime_knife_flies_its_range,
		test_shadow_step_passes_through_and_is_invulnerable,
		test_hoarfrost_sigil_freezes_at_range,
		test_frost_crescent_hits_twice,
		test_wraith_thrust_stops_on_contact,
		test_shatter_hits_all_around,
		test_assassin_supers_are_invulnerable_during_startup,
		test_frost_flurry_ends_in_a_shattering_stab,
		test_hail_of_knives_hits_six_times,
		test_frozen_waltz_lands_three_cuts,
		test_winter_moon_hits_four_times,
		test_absolute_zero_freezes_for_a_full_gatling,
		test_nightfall_execution_dashes_in_and_veils_on_contact,
		test_nightfall_execution_whiff_gives_no_veil,
		test_shadowweave_set_stats,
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


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## Player at (0, 0) facing east with the Assassin's weapons and Skills (stats
## 0, so damage is the base damage), on weapon set `set`; a dummy (no AI)
## `distance` px (center to center) to the east, facing west.
func _sim(distance: int, set := 0, bars := 0) -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var player: FighterStats = PLAYER.duplicate()
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		player.set(field, ASSASSIN.get(field))
	for field in TEST_KIT:
		if TEST_KIT[field] is Array:
			var skills: Array[ActionData] = []
			skills.assign(TEST_KIT[field])
			player.set(field, skills)
		else:
			player.set(field, TEST_KIT[field])
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(distance, 0), 4)
	sim.fighters[0].weapon_set = set
	sim.fighters[0].super_milli = bars * BAR
	return sim


## A sim where the player fights with `main` (and `off`) only.
func _weapon_sim(main: WeaponData, off: WeaponData = null, distance := 50) -> CombatSim:
	var sim := _sim(distance)
	sim.fighters[0].stats.weapon = main
	sim.fighters[0].stats.off_hand = off
	return sim


## Center distance for a body-edge gap.
func _at_gap(gap: int) -> int:
	return PLAYER.body_radius + DUMMY.body_radius + gap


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
	input.super_move = button == "s1"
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


## Damage over time dealt in these events.
func _dot(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage
	return total


func _hits(events: Array[Dictionary]) -> int:
	return events.filter(func(e): return e.type == "hit").size()


func _has_event(events: Array[Dictionary], type: String) -> bool:
	return events.any(func(e): return e.type == type)


## Presses `button` on tick 0 and runs `ticks`; returns the hit events count.
func _cast(distance: int, button: String, set := 0, bars := 0, ticks := 150) -> Array:
	var sim := _sim(distance, set, bars)
	var events := _run(sim, ticks, {0: [_input(_promote(sim, button)), null]})
	return [sim, events]


## The full light, light, light gatling (light, medium, heavy) of the
## player's moveset is a true combo: the dummy stays in hitstun throughout.
func _check_true_combo(sim: CombatSim, label: String) -> void:
	var dummy := sim.fighters[1]
	var w := sim.weapon_of(sim.fighters[0])
	var light := w.light_attack
	var medium := w.medium_attack
	var heavy := w.heavy_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var escaped := false
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and sim.tick <= heavy_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "%s: the dummy stays in hitstun from the light to the heavy" % label)
	_check(sim.fighters[0].chain_length == 3, "%s: chain length is 3" % label)
	_check(dummy.combo_hits == 3, "%s: all three attacks hit (got %d)" % [label, dummy.combo_hits])


# --- The preset ---

func test_assassin_preset_is_a_level_30_build() -> void:
	var p := ASSASSIN
	_check(p.display_name == "Assassin", "named Assassin")
	_check(p.level == 30, "level 30")
	_check(p.stat_points_spent() == 180, "180 stat points (got %d)" % p.stat_points_spent())
	_check(p.intelligence >= 50 and p.precision >= 45 and p.dexterity >= 30,
		"Intelligence and Precision first, real Dexterity")
	for stat in [p.strength, p.intelligence, p.precision, p.spirit, p.dexterity, p.endurance, p.carry_weight]:
		_check(stat % 3 == 0, "stats in steps of 3")
	_check(p.weapon == SPELLBLADE and p.off_hand == null, "set 1: the Gloamfrost Spellblade")
	_check(p.weapon_2 == KRIS and p.off_hand_2 == KRIS, "set 2: a Rimeblood Kris in each hand")
	_check(p.learned_specials.size() == 10 and p.learned_supers.size() == 6 and p.learned_ultimates.size() == 3,
		"10 Specials, 6 Supers, 3 Ultimates learned")
	var learned := p.learned_specials + p.learned_supers + p.learned_ultimates
	for a in learned:
		_check(a.requirements_met(p), "meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
	_check(p.armor() == [COWL, WRAPS, COAT, LEGGINGS], "wears the Shadowweave set")
	for piece in p.armor():
		_check(p.meets_requirement(piece), "meets %s's requirement" % piece.display_name)
	# The set's 100 Barrier and 17%, grown by the preset's stats (ArmorData.scaling).
	_check(p.max_barrier() > 100 and p.glancing_percent() >= 17 and p.total_defense() == 0,
		"over 100 Barrier and 17% Delayed damage, no defense")
	_check(p.equip_weight() <= _rules().carry_capacity(p), "carries its gear")


func test_assassin_skills_fit_their_weapon_sets() -> void:
	var p := ASSASSIN
	var learned := p.learned_specials + p.learned_supers + p.learned_ultimates
	for set in 2:
		var weapons: Array = p.held_weapons(set, null)
		var skills: Array = p.specials_of(set) + p.supers_of(set) + [p.ultimate_of(set)]
		_check(skills.size() == 4 and not skills.has(null), "set %d has 2 Specials, a Super and an Ultimate" % (set + 1))
		for a in skills:
			var usable: bool = a.required_class == ActionData.WeaponClass.NONE or weapons.any(
				func(w): return w.has_type(a.required_class))
			_check(usable, "set %d can use %s" % [set + 1, a.display_name])
			_check(learned.has(a), "%s is learned" % a.display_name)
			_check(a.required_class in [ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.RANGED],
				"%s is Magic or Ranged" % a.display_name)
	# Distinct sets: no Skill equipped in both.
	for a in p.specials_of(0) + p.supers_of(0) + [p.ultimate_of(0)]:
		_check(not (p.specials_of(1) + p.supers_of(1) + [p.ultimate_of(1)]).has(a), "%s is set 1 only" % a.display_name)


func test_assassin_preset_is_in_the_catalog() -> void:
	_check(CATALOG.presets.has(ASSASSIN), "the Assassin is a preset")
	_check(CATALOG.weapons.has(KRIS) and CATALOG.weapons.has(SPELLBLADE), "its weapons are in the Character tab")
	for piece in [COWL, WRAPS, COAT, LEGGINGS]:
		_check(CATALOG.armor.has(piece), "%s is in the catalog" % piece.display_name)
	for a in [RIME_KNIFE, SHADOW_STEP, HOARFROST_SIGIL, FROST_CRESCENT, WRAITH_THRUST, SHATTER]:
		_check(CATALOG.specials.has(a), "%s is in the catalog" % a.display_name)
	for a in [FROST_FLURRY, HAIL_OF_KNIVES, FROZEN_WALTZ, WINTER_MOON]:
		_check(CATALOG.supers.has(a), "%s is in the catalog" % a.display_name)
	for a in [ABSOLUTE_ZERO, NIGHTFALL]:
		_check(CATALOG.ultimates.has(a), "%s is in the catalog" % a.display_name)


# --- Weapons ---

func test_ritual_dagger_stats() -> void:
	_check(KRIS.types() == [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.MAGIC], "Ranged and Magic")
	_check(KRIS.damage == 22 and KRIS.weight == 1 and not KRIS.two_handed and not KRIS.is_shield,
		"base damage 22, weight 1, one-handed")
	for sc in [KRIS.scaling]:
		_check(sc.intelligence == 60 and sc.precision == 60 and sc.strength == 0, "Int 60, Prec 60")
	_check(KRIS.attack_damage(KRIS.light_attack) == 9 and KRIS.attack_damage(KRIS.medium_attack) == 18
		and KRIS.attack_damage(KRIS.heavy_attack) == 32, "light 9, medium 18, heavy 32")
	_check(KRIS.medium_attack.projectile != null and KRIS.heavy_attack.projectile == null,
		"the medium throws a knife, the heavy is a melee lunge")
	_check(KRIS.medium_attack.scaling_type == ActionData.WeaponClass.MAGIC
		and KRIS.heavy_attack.scaling_type == ActionData.WeaponClass.MAGIC, "the thrown knife and the lunge are Magic")
	_check(KRIS.defense.kind == ActionData.Kind.PARRY, "LT parries")


func test_ritual_dagger_is_the_fastest_weapon() -> void:
	var light := KRIS.light_attack
	for w in CATALOG.weapons + [FISTS]:
		if w.family_id() == KRIS.id:
			continue
		_check(light.startup < w.light_attack.startup and light.recovery < w.light_attack.recovery,
			"the Kris Stab beats %s's light (SF %d, RF %d)" % [w.display_name, w.light_attack.startup,
				w.light_attack.recovery])
	var parry := KRIS.defense
	_check(parry.active < FISTS.defense.active and parry.recovery < FISTS.defense.recovery,
		"short parry window, fast recovery")


func test_spellblade_stats() -> void:
	_check(SPELLBLADE.types() == [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.MAGIC], "Ranged and Magic")
	_check(SPELLBLADE.damage == 10 and SPELLBLADE.weight == 7 and SPELLBLADE.two_handed,
		"base damage 10, weight 7, two-handed")
	for sc in [SPELLBLADE.scaling]:
		_check(sc.intelligence == 60 and sc.precision == 60, "Int 60, Prec 60")
	_check(SPELLBLADE.attack_damage(SPELLBLADE.light_attack) == 6
		and SPELLBLADE.attack_damage(SPELLBLADE.medium_attack) == 10
		and SPELLBLADE.attack_damage(SPELLBLADE.heavy_attack) == 13, "light 6, medium 10, heavy 13")
	_check(SPELLBLADE.heavy_attack.projectile != null
		and SPELLBLADE.heavy_attack.scaling_type == ActionData.WeaponClass.MAGIC, "the heavy fires a Magic blade wave")


func test_dual_kris_full_gatling_is_a_true_combo() -> void:
	_check_true_combo(_weapon_sim(KRIS, KRIS), "two Krises")
	_check_true_combo(_weapon_sim(KRIS), "one Kris")


## Dual wielded, the off hand gives the medium: check which one-handed pairs
## combo with the Kris on either side.
func test_kris_off_hand_combos_with_other_one_handers() -> void:
	var k := KRIS
	_check(k.light_attack.hitstun >= k.medium_attack.startup + 2 and k.medium_attack.hitstun >= k.heavy_attack.startup + 2,
		"Kris + Kris")
	var war_hammer: WeaponData = load("res://data/weapons/war_hammer/war_hammer.tres")
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	for main in [war_hammer, wand]:
		# Kris in the off hand: main light → Hex Knife → main heavy.
		_check(main.light_attack.hitstun >= k.medium_attack.startup + 2
			and k.medium_attack.hitstun >= main.heavy_attack.startup + 2,
			"%s + Kris combos" % main.display_name)
	_check_true_combo(_weapon_sim(wand, KRIS), "Wand + Kris")


func test_spellblade_full_gatling_is_a_true_combo() -> void:
	_check_true_combo(_weapon_sim(SPELLBLADE), "Spellblade")


func test_hex_knife_is_thrown() -> void:
	var sim := _weapon_sim(KRIS, KRIS, 300)
	var medium := KRIS.medium_attack
	_run(sim, medium.startup + 1, {0: [_input("medium"), null]})
	_check(sim.projectiles.size() == 1, "a knife is thrown on the first AF")
	var events := _run(sim, 40)
	_check(_hits(events) == 1, "it hits the dummy 300 px away")
	var reach_px := medium.projectile.speed * medium.projectile.lifetime / 60
	_check(reach_px == 360, "it flies 360 px")


func test_rime_lunge_closes_in() -> void:
	# A stab that steps in: it catches a target up close and one 180 px out.
	var heavy := KRIS.heavy_attack
	_check(heavy.reach + heavy.move_distance == 180, "the stab and the step-in reach 180")
	for gap in [56, 120, 180]:
		var sim := _weapon_sim(KRIS, KRIS, _at_gap(gap))
		var events := _run(sim, 40, {0: [_input("heavy"), null]})
		_check(_hits(events) == 1, "the lunge hit at a %d px gap" % gap)
		_check(sim.fighters[1].health() == sim.fighters[1].max_health() - KRIS.attack_damage(heavy),
			"for the heavy's damage at %d" % gap)
	# It steps in (the fighter ends up near the target), and misses past its reach.
	var far := _weapon_sim(KRIS, KRIS, _at_gap(200))
	_check(_hits(_run(far, 40, {0: [_input("heavy"), null]})) == 0, "nothing at a 200 px gap")


func test_gloam_wave_flies_from_the_spellblade() -> void:
	var sim := _weapon_sim(SPELLBLADE, null, 250)
	var events := _run(sim, 60, {0: [_input("heavy"), null]})
	_check(_hits(events) == 1, "the blade wave hit 250 px away")


# --- Specials ---

func test_rime_knife_flies_its_range() -> void:
	var r := _cast(280, "x")
	var sim: CombatSim = r[0]
	_check(_hits(r[1]) == 1, "the Rime Knife hit 280 px away")
	var cost := _sim(280)
	_run(cost, 1, {0: [_input("x"), null]})
	_check(cost.fighters[0].mana() == cost.fighters[0].max_mana() - RIME_KNIFE.mana_cost, "costs its Mana")
	var p := RIME_KNIFE.projectile
	_check(p.speed * p.lifetime / 60 == 312, "flies 312 px")
	_check(RIME_KNIFE.poise == ActionData.Poise.LIGHT and RIME_KNIFE.required_class == ActionData.WeaponClass.RANGED,
		"a light-poise Ranged throw")
	var far := _cast(450, "x")
	_check(_hits(far[1]) == 0, "nothing at 450 px")


func test_shadow_step_passes_through_and_is_invulnerable() -> void:
	var r := _cast(70, "b")
	var sim: CombatSim = r[0]
	_check(_hits(r[1]) == 1, "the step strikes on the way")
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "and ends behind the target")
	# Invulnerable during its SF: the dummy's strike passes through.
	var inv := _sim(50)
	var strike := DUMMY.weapon.light_attack
	var events := _run(inv, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup - 2: [_input("b"), null],
	})
	_check(_has_event(events, "evade"), "invulnerable as it vanishes")


func test_hoarfrost_sigil_freezes_at_range() -> void:
	var sim := _sim(110)
	var dummy := sim.fighters[1]
	_run(sim, 1, {0: [_input(_promote(sim, "y")), null]})
	var longest := 0
	var stun := 0
	var events: Array[Dictionary] = []
	for _i in 120:
		events.append_array(_run(sim, 1))
		stun = stun + 1 if dummy.status == FighterState.Status.HITSTUN else 0
		longest = maxi(longest, stun)
	_check(_hits(events) == 1, "the sigil caught the dummy 110 px away")
	_check(longest >= HOARFROST_SIGIL.hitstun, "frozen for its hitstun (%d frames)" % longest)
	_check(_hits(_cast(40, "y")[1]) == 0, "it misses up close: a zoning trap")


func test_frost_crescent_hits_twice() -> void:
	var r := _cast(150, "x", 1)
	_check(_hits(r[1]) == 2, "two hits at 150 px (got %d)" % _hits(r[1]))
	var sim: CombatSim = r[0]
	_check(sim.fighters[1].health() == sim.fighters[1].max_health() - 2 * FROST_CRESCENT.damage, "7 + 7")


func test_wraith_thrust_stops_on_contact() -> void:
	var r := _cast(150, "b", 1)
	var sim: CombatSim = r[0]
	_check(_hits(r[1]) == 1, "the thrust reached 150 px")
	_check(sim.fighters[0].pos.x < sim.fighters[1].pos.x, "stopped in front of the target")
	_check(sim.fighters[1].max_health() - sim.fighters[1].health() == SPELLBLADE.attack_damage(WRAITH_THRUST),
		"140% of the Spellblade")
	var inv := _sim(50, 1)
	var strike := DUMMY.weapon.light_attack
	var events := _run(inv, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup - 2: [_input("b"), null],
	})
	_check(_has_event(events, "evade"), "invulnerable during its SF")


func test_shatter_hits_all_around() -> void:
	var sim := _sim(50, 1)
	# Face away from the dummy: the burst still catches it.
	sim.fighters[0].facing = 4
	var events := _run(sim, 60, {0: [_input(_promote(sim, "y")), null]})
	_check(_hits(events) == 1, "the area hit behind the user")
	_check(SHATTER.poise == ActionData.Poise.HEAVY, "heavy poise")


# --- Supers ---

func test_assassin_supers_are_invulnerable_during_startup() -> void:
	for sup in [[0, "s1", FROST_FLURRY], [0, "s2", HAIL_OF_KNIVES], [1, "s1", FROZEN_WALTZ], [1, "s2", WINTER_MOON]]:
		var sim := _sim(50, sup[0], 1)
		var strike := DUMMY.weapon.light_attack
		var events := _run(sim, strike.startup + 1, {
			0: [null, _input("light", 4)],
			strike.startup - 1: [_input(_promote(sim, sup[1])), null],
		})
		_check(_has_event(events, "evade"), "%s is invulnerable during its SF" % sup[2].display_name)
		_check(sim.fighters[0].super_milli == 0, "%s spends its bar" % sup[2].display_name)


func test_frost_flurry_ends_in_a_shattering_stab() -> void:
	var sim := _sim(60, 0, 1)
	var dummy := sim.fighters[1]
	var x := dummy.pos.x
	var events := _run(sim, 150, {0: [_input("s1"), null]})
	var stabs := FROST_FLURRY.active / FROST_FLURRY.rehit_interval
	_check(_hits(events) == stabs + 1, "%d stabs and the finisher (got %d)" % [stabs, _hits(events)])
	_check(dummy.pos.x - x >= (FROST_FLURRY.next_action.push_distance - 20) * CombatSim.UNITS_PER_PX,
		"the finisher sends the target flying")
	var total := KRIS.attack_damage(FROST_FLURRY) * stabs + KRIS.attack_damage(FROST_FLURRY.next_action)
	_check(dummy.max_health() - dummy.health() - _dot(events) == total, "%d damage in all" % total)


func test_hail_of_knives_hits_six_times() -> void:
	var r := _cast(200, "s2", 0, 1)
	_check(_hits(r[1]) == 6, "six knives at 200 px (got %d)" % _hits(r[1]))


func test_frozen_waltz_lands_three_cuts() -> void:
	var r := _cast(80, "s1", 1, 1)
	var sim: CombatSim = r[0]
	_check(_hits(r[1]) == 3, "three cuts (got %d)" % _hits(r[1]))
	var total := 0
	var a := FROZEN_WALTZ
	while a:
		total += SPELLBLADE.attack_damage(a)
		a = a.next_action
	_check(sim.fighters[1].max_health() - sim.fighters[1].health() - _dot(r[1]) == total, "%d damage" % total)


func test_winter_moon_hits_four_times() -> void:
	var r := _cast(200, "s2", 1, 1)
	_check(_hits(r[1]) == 4, "four hits at 200 px (got %d)" % _hits(r[1]))


# --- Ultimates ---

func test_absolute_zero_freezes_for_a_full_gatling() -> void:
	var sim := _sim(_at_gap(10), 0, 3)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var frozen := false
	var escaped := false
	var most := 0
	for _i in 200:
		var schedule := {0: [_input("ult"), null]}
		if frozen and sim.tick > 0:
			schedule[sim.tick] = [_input("light"), null]
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
		if dummy.status == FighterState.Status.HITSTUN:
			frozen = true
		elif frozen and most < 4:
			escaped = true
	_check(frozen, "Absolute Zero hit")
	_check(not escaped, "the target stays frozen until the full gatling lands")
	_check(most >= 4, "Absolute Zero, light, medium, heavy: 4 hits (got %d)" % most)
	# A Boss flinches, and it hits a target behind the user too.
	var boss := _sim(_at_gap(60), 0, 3)
	boss.fighters[1].stats.rank = FighterStats.Rank.BOSS
	boss.fighters[0].facing = 4
	var events := _run(boss, 30, {0: [_input("ult"), null]})
	_check(_hits(events) == 1 and boss.fighters[1].status == FighterState.Status.HITSTUN,
		"a Boss behind the user is frozen")
	# Invulnerable through SF and AF, hittable in RF.
	_check(ABSOLUTE_ZERO.invulnerable_frames == ABSOLUTE_ZERO.startup + ABSOLUTE_ZERO.active, "invulnerable SF + AF")


func test_nightfall_execution_dashes_in_and_veils_on_contact() -> void:
	var sim := _sim(200, 1, 3)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.stamina_milli = 0
	var events := _run(sim, 40, {0: [_input("ult"), null]})
	_check(_hits(events) == 1, "the execution connected from 200 px away")
	_check(player.buff == WRAITH_VEIL, "Wraith Veil on contact")
	_check(sim.gap_px(player, dummy) <= 24, "the target is kept close (gap %d)" % sim.gap_px(player, dummy))
	_check(dummy.max_health() - dummy.health() == SPELLBLADE.attack_damage(NIGHTFALL), "250% of the Spellblade")
	_check(sim.stamina_cost_milli(player, SPELLBLADE.light_attack)
		== SPELLBLADE.light_attack.stamina_cost * 1000 * WRAITH_VEIL.cost_percent / 100, "costs cut to 60%")
	# The long hitstun leaves time for the Spellblade's heavy.
	var follow := _sim(200, 1, 3)
	var p2 := follow.fighters[0]
	var d2 := follow.fighters[1]
	var grabbed := false
	var escaped := false
	var pressed := false
	var most := 0
	for _i in 120:
		var schedule := {0: [_input("ult"), null]}
		if grabbed and not pressed and p2.action == NIGHTFALL and p2.action_tick == NIGHTFALL.total_frames() - 1:
			schedule[follow.tick] = [_input("heavy"), null]
			pressed = true
		_run(follow, 1, schedule)
		most = maxi(most, d2.combo_hits)
		if d2.status == FighterState.Status.HITSTUN:
			grabbed = true
		elif grabbed and most < 2:
			escaped = true
	_check(grabbed and not escaped and most >= 2, "the Gloam Wave follows up (got %d hits)" % most)


func test_nightfall_execution_whiff_gives_no_veil() -> void:
	var sim := _sim(700, 1, 3)
	_run(sim, NIGHTFALL.total_frames() + 2, {0: [_input("ult"), null]})
	_check(sim.fighters[0].buff == null, "no Wraith Veil without contact")


# --- Armor ---

func test_shadowweave_set_stats() -> void:
	var pieces := [COWL, WRAPS, COAT, LEGGINGS]
	var slots := [ArmorData.Slot.HELM, ArmorData.Slot.GLOVES, ArmorData.Slot.CHEST, ArmorData.Slot.PANTS]
	var barrier := 0
	var glancing := 0
	var weight := 0
	for k in 4:
		var piece: ArmorData = pieces[k]
		_check(piece.slot == slots[k] and piece.rarity == ArmorData.Rarity.NORMAL, "%s slot and rarity" % piece.display_name)
		_check(piece.armor_type == ArmorData.ArmorType.SHADOWWEAVE and piece.defense == 0,
			"%s is Shadowweave" % piece.display_name)
		barrier += piece.barrier
		glancing += piece.glancing_percent
		weight += piece.weight
	# Half of a light Arcane set (140) and of the Duelist set (24%) would be 70
	# and 12%: Shadowweave gets about 40% more of each, since Delayed damage
	# never count what the Barrier soaks.
	_check(barrier == 100 and glancing == 17 and weight == 8,
		"100 Barrier and 17%% Delayed damage for 8 weight (got %d, %d, %d)" % [barrier, glancing, weight])
	for piece in pieces:
		_check(piece.tier == 2 and piece.requirement == 15, "%s is tier 2: Int 15 / Prec 15" % piece.display_name)
	var s: FighterStats = PLAYER.duplicate()
	s.chest = COAT
	# No stat requirements (2026-10-24): both defenses at 0 in every stat.
	_check(s.max_barrier() == COAT.barrier and s.glancing_percent() == COAT.glancing_percent,
		"its Barrier and Delayed damage whatever the stats")


## The kit has 2 Specials and a Super: this preset's third Special ("y") and
## second Super ("s2") go into the first slot for the test, and the button
## that casts them is returned. Other buttons come back as they are.
func _promote(sim: CombatSim, button: String) -> String:
	if button != "y" and button != "s2":
		return button
	var f := sim.fighters[0]
	var stats := f.stats
	if not stats.has_meta("promoted"):
		var specials: Array[ActionData] = stats.specials if f.weapon_set == 0 else FighterStats._with_fallback(stats.specials_2, stats.specials)
		var supers: Array[ActionData] = stats.supers if f.weapon_set == 0 else FighterStats._with_fallback(stats.supers_2, stats.supers)
		var picked: Array[ActionData] = []
		picked.append(specials[2] if button == "y" else supers[1])
		if button == "y":
			if f.weapon_set == 0:
				stats.specials = picked
			else:
				stats.specials_2 = picked
		elif f.weapon_set == 0:
			stats.supers = picked
		else:
			stats.supers_2 = picked
		stats.set_meta("promoted", button)
	return "x" if button == "y" else "s1"
