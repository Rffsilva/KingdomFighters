extends SceneTree
## Headless tests for the Ranger preset and its content: the Kestrel
## Throwing Knives and Wasp Hand Crossbow (the Throwing Weapons' and Crossbows' move sets), the
## Galewing Recurve, the Duelist armor and the Ranger's Skills. Run with:
##   godot --headless --path . --script res://tests/test_ranger.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const RANGER: FighterStats = preload("res://data/presets/ranger.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

const KNIVES: WeaponData = preload("res://data/weapons/kestrel_knives/kestrel_knives.tres")
const SHURIKEN: WeaponData = preload("res://data/weapons/ironleaf_shuriken/ironleaf_shuriken.tres")
const CHAKRAM: WeaponData = preload("res://data/weapons/moonring_chakram/moonring_chakram.tres")
const KUNAI: WeaponData = preload("res://data/weapons/nightfang_kunai/nightfang_kunai.tres")
const CROSSBOW: WeaponData = preload("res://data/weapons/wasp_crossbow/wasp_crossbow.tres")
const RECURVE: WeaponData = preload("res://data/weapons/galewing_recurve/galewing_recurve.tres")
const HUNTING_BOW: WeaponData = preload("res://data/weapons/hunting_bow/hunting_bow.tres")

const SKIRMISH_THROW: ActionData = preload("res://data/specials/skirmish_throw.tres")
const COUNTER_SHOT: ActionData = preload("res://data/specials/counter_shot.tres")
const VAULTING_SHOT: ActionData = preload("res://data/specials/vaulting_shot.tres")
const SNAP_SHOT: ActionData = preload("res://data/specials/snap_shot.tres")
const DISENGAGE: ActionData = preload("res://data/specials/disengage.tres")
const EAGLE_EYE: ActionData = preload("res://data/specials/eagle_eye.tres")
const HEARTSEEKER: ActionData = preload("res://data/specials/heartseeker.tres")
const ARROW_RAIN: ActionData = preload("res://data/specials/arrow_rain.tres")
const THOUSAND_KNIVES: ActionData = preload("res://data/supers/thousand_knives.tres")
const STRAFING_RUN: ActionData = preload("res://data/supers/strafing_run.tres")
const BOLT_STORM: ActionData = preload("res://data/supers/bolt_storm.tres")
const TWIN_FANGS: ActionData = preload("res://data/supers/twin_fangs.tres")
const ARROW_STORM: ActionData = preload("res://data/supers/arrow_storm.tres")
const GALE_ARROW: ActionData = preload("res://data/supers/gale_arrow.tres")
const HUNTS_END: ActionData = preload("res://data/supers/hunts_end.tres")
const DEADEYE: ActionData = preload("res://data/supers/deadeye.tres")
const ARROW_ECLIPSE: ActionData = preload("res://data/supers/arrow_eclipse.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_ranger_preset_build,
		test_ranger_sets_can_use_their_skills,
		test_ranger_wears_the_duelist_set,
		test_knives_stats_and_moves,
		test_knives_full_gatling_is_a_true_combo,
		test_each_throw_hits_once,
		test_knives_hit_from_afar,
		test_every_throwing_weapon_is_a_ranged_one_hander,
		test_throwing_weapons_full_gatlings_are_true_combos,
		test_throwing_weapons_hit_once_up_close_and_from_afar,
		test_throwing_weapons_have_their_own_move_sets,
		test_chain_kunai_pulls_the_target_in,
		test_crossbow_stats_and_moves,
		test_crossbow_full_gatling_is_a_true_combo,
		test_crossbow_bolts_fly,
		test_knives_and_crossbow_off_hand_combos,
		test_galewing_recurve_is_a_bow,
		test_skirmish_throw_closes_in_and_links_into_a_light,
		test_counter_shot_is_an_invulnerable_reversal,
		test_vaulting_shot_ends_behind_the_target,
		test_snap_shot_is_a_fast_bolt,
		test_disengage_backs_off_untouchable,
		test_eagle_eye_speeds_up_the_user,
		test_heartseeker_hits_twice,
		test_arrow_rain_strikes_a_spot_ahead,
		test_thousand_knives_flurry_then_finisher,
		test_strafing_run_goes_through,
		test_bolt_storm_is_a_bolt_stream,
		test_twin_fangs_fires_two_arrows,
		test_arrow_storm_rains_on_a_spot,
		test_gale_arrow_hits_four_times,
		test_hunts_end_dash_volley_finisher,
		test_deadeye_buffs_hit_or_miss,
		test_arrow_eclipse_covers_a_wide_area,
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


## Player (stats 0) at (0, 0) facing east with `main` and `off`, a dummy (no
## AI, no weapon) `gap` px away (body edge to body edge) facing west. The
## player's first Special, Super or Ultimate slot holds `skill`, and the
## gauge is full.
func _sim(main: WeaponData, off: WeaponData, gap: int, skill: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	player.weapon_2 = null
	player.off_hand_2 = null
	var none: Array[ActionData] = []
	player.specials = none
	player.supers = none
	player.ultimate = null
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
	dummy.weapon = null
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


func _button(skill: ActionData) -> String:
	if skill.is_special:
		return "x"
	return "s1" if skill.super_cost == 1 else "ult"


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


## Hits on the dummy in `events`.
func _hits(events: Array[Dictionary]) -> int:
	var n := 0
	for e in events:
		if e.get("type") == "hit" and e.get("target") == 1:
			n += 1
	return n


## Uses `skill` with the given weapons against a dummy `gap` px away and
## returns the events over `ticks` ticks.
func _use(skill: ActionData, main: WeaponData, off: WeaponData, gap: int, ticks := 150) -> Array[Dictionary]:
	var sim := _sim(main, off, gap, skill)
	return _run(sim, ticks, {0: [_input(_button(skill)), null]})


func _px(units: int) -> int:
	return units / CombatSim.UNITS_PER_PX


## Light, medium, heavy by repeating the light button, each pressed during the
## previous hit's freeze. Returns whether the dummy stayed in hitstun from the
## first hit until `total` damage was dealt, and whether it all landed.
func _gatling(main: WeaponData, off: WeaponData, total: int) -> Array:
	var sim := _sim(main, off, 2)
	var w := sim.weapon_of(sim.fighters[0])
	var dummy := sim.fighters[1]
	var light_hit := w.light_attack.startup
	var medium_hit := light_hit + w.light_attack.hitstop + _chain_sf(w.medium_attack)
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var escaped := false
	for _i in 150:
		_run(sim, 1, schedule)
		if dummy.health() <= dummy.max_health() - total:
			break
		if sim.tick > light_hit + 1 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	return [not escaped, dummy.health() == dummy.max_health() - total]


# --- The preset ---

func test_ranger_preset_build() -> void:
	var r: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(RANGER.display_name == "Ranger" and RANGER.level == 30, "the Ranger is level 30")
	_check(RANGER.stat_points_spent() == 145, "145 stat points spent (got %d)" % RANGER.stat_points_spent())
	for v in [RANGER.strength, RANGER.intelligence, RANGER.precision, RANGER.spirit, RANGER.dexterity,
			RANGER.endurance, RANGER.carry_weight]:
		_check(v % 5 == 0, "stats go in steps of 5")
	_check(RANGER.precision > RANGER.dexterity and RANGER.dexterity > RANGER.endurance
		and RANGER.endurance > 0, "Precision first, then Dexterity, then some Endurance")
	_check(RANGER.weapon == KNIVES and RANGER.off_hand == CROSSBOW, "set 1: the Throwing Knives and the Crossbow")
	_check(RANGER.weapon_2 == RECURVE and RANGER.off_hand_2 == null, "set 2: the Galewing Recurve")
	_check(RANGER.equip_weight() <= r.carry_capacity(RANGER), "carries its gear (%d / %d)"
		% [RANGER.equip_weight(), r.carry_capacity(RANGER)])
	_check(RANGER.learned_specials.size() == 10 and RANGER.learned_supers.size() == 6
		and RANGER.learned_ultimates.size() == 3, "learned 10 Specials, 6 Supers and 3 Ultimates")
	for a in RANGER.learned_specials + RANGER.learned_supers + RANGER.learned_ultimates:
		_check(not a.requirements().is_empty() and a.requirements_met(RANGER),
			"meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
		_check(a.required_class in [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.NONE],
			"%s is Ranged or Neutral" % a.display_name)
	_check(CATALOG.presets.has(RANGER), "the Ranger is in the Training Room presets")


func test_ranger_sets_can_use_their_skills() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 50)
	var f := sim.fighters[0]
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		f.stats.set(field, RANGER.get(field))
	var all := {}
	for set in 2:
		f.weapon_set = set
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		skills.append(f.ultimate())
		_check(skills.size() == 6 and not skills.has(null), "set %d: 3 Specials, 2 Supers, an Ultimate" % (set + 1))
		for a in skills:
			if a:
				all[a] = true
				_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
	_check(all.size() == 12, "12 different Skills across the two sets")


func test_ranger_wears_the_duelist_set() -> void:
	var worn := RANGER.armor()
	_check(worn.size() == 4, "a full set")
	var slots: Array[int] = []
	var weight := 0
	for piece in worn:
		slots.append(piece.slot)
		weight += piece.weight
		_check(piece.armor_type == ArmorData.ArmorType.DUELIST and piece.required_stats() == [&"precision"],
			"%s is Duelist armor (Precision)" % piece.display_name)
		_check(piece.rarity == ArmorData.Rarity.NORMAL and piece.barrier == 0 and piece.defense == 0,
			"%s: Normal, Glancing Blows only" % piece.display_name)
		_check(CATALOG.armor.has(piece), "%s is in the Training Room" % piece.display_name)
	_check(slots == [ArmorData.Slot.HELM, ArmorData.Slot.GLOVES, ArmorData.Slot.CHEST, ArmorData.Slot.PANTS],
		"one piece per slot")
	_check(RANGER.glancing_percent() == 24 and RANGER.total_defense() == 0 and weight == 8,
		"light tier: 24% Glancing Blows for weight 8")
	# Damage taken with the set on: all of it, 24% of it as Staggered damage.
	var sim := _sim(KNIVES, null, 10)
	var dummy := sim.fighters[1]
	for field in ["helm", "gloves", "chest", "pants"]:
		dummy.stats.set(field, RANGER.get(field))
	dummy.stats.precision = RANGER.precision
	var a := KNIVES.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	var dealt := KNIVES.attack_damage(a) * 1000
	_check(dummy.stagger_milli == dealt * 24 / 100, "24% of it is staggered")
	_check(dummy.max_health() * 1000 - dummy.health_milli == dealt - dummy.stagger_milli,
		"the rest is taken now, nothing cut")


# --- Weapons ---

func test_knives_stats_and_moves() -> void:
	_check(KNIVES.types() == [ActionData.WeaponClass.RANGED], "Ranged only")
	_check(KNIVES.damage == 15 and KNIVES.weight == 3 and not KNIVES.two_handed, "15 damage, weight 3, one-handed")
	_check(KNIVES.scaling.precision == 100 and KNIVES.scaling.dexterity == 30, "Prec 100, Dex 30")
	var attacks: Array[ActionData] = [KNIVES.light_attack, KNIVES.medium_attack, KNIVES.heavy_attack]
	var ranges: Array[int] = [90, 135, 180]
	for k in 3:
		var a := attacks[k]
		_check(a.projectile != null and a.projectile.max_hits == 1, "%s throws one blade" % a.display_name)
		_check(a.reach == ranges[k] and a.move_distance == 0, "%s: a %d px melee hitbox, no step" % [a.display_name,
			ranges[k]])
		if k > 0:
			var prev := attacks[k - 1]
			_check(a.startup > prev.startup and a.recovery > prev.recovery, "%s is more committal" % a.display_name)
			_check(KNIVES.attack_damage(a) > KNIVES.attack_damage(prev), "%s hits harder" % a.display_name)
	_check(KNIVES.medium_attack.projectile.radius > 2 * KNIVES.light_attack.projectile.radius,
		"the fan is much wider than a single knife")
	_check(KNIVES.heavy_attack.push_distance > 2 * KNIVES.medium_attack.push_distance, "the heavy knocks back")
	# Precision scales its damage.
	var sim := _sim(KNIVES, null, 10)
	var f := sim.fighters[0]
	var light := KNIVES.light_attack
	var base := sim.hit_damage_milli(f, light, true)
	f.stats.precision = 20
	_check(sim.hit_damage_milli(f, light, true) > base, "Precision raises its damage")


func test_knives_full_gatling_is_a_true_combo() -> void:
	var total := KNIVES.attack_damage(KNIVES.light_attack) + KNIVES.attack_damage(KNIVES.medium_attack) \
		+ KNIVES.attack_damage(KNIVES.heavy_attack)
	var result := _gatling(KNIVES, null, total)
	_check(result[0], "the dummy stays in hitstun until the heavy throw lands")
	_check(result[1], "light, medium and heavy all land (%d)" % total)


## Up close the melee hitbox and the thrown blade share the attack: one hit.
func test_each_throw_hits_once() -> void:
	for button in ["light", "medium", "heavy"]:
		var sim := _sim(KNIVES, null, 10)
		var events := _run(sim, 60, {0: [_input(button), null]})
		_check(_hits(events) == 1, "%s: one hit (got %d)" % [button, _hits(events)])


func test_knives_hit_from_afar() -> void:
	for button in ["light", "medium", "heavy"]:
		var sim := _sim(KNIVES, null, 180)
		var events := _run(sim, 60, {0: [_input(button), null]})
		_check(_hits(events) == 1, "%s hits from 180 px" % button)


const THROWERS: Array[WeaponData] = [KNIVES, SHURIKEN, CHAKRAM, KUNAI]


func test_every_throwing_weapon_is_a_ranged_one_hander() -> void:
	for w in THROWERS:
		_check(w.types() == [ActionData.WeaponClass.RANGED] and not w.two_handed, "%s: Ranged, one-handed" % w.display_name)
		_check(w.damage == 15 and w.scaling.precision == 100 and w.scaling.dexterity == 30,
			"%s: 15 damage, Prec 100, Dex 30" % w.display_name)
		_check(CATALOG.weapons.has(w), "%s is in the Training Room" % w.display_name)


func test_throwing_weapons_full_gatlings_are_true_combos() -> void:
	for w: WeaponData in [SHURIKEN, CHAKRAM, KUNAI]:
		var total: int = w.attack_damage(w.light_attack) + w.attack_damage(w.medium_attack) + w.attack_damage(w.heavy_attack)
		var result := _gatling(w, null, total)
		_check(result[0] and result[1], "%s: light, medium and heavy all land in hitstun" % w.display_name)


func test_throwing_weapons_hit_once_up_close_and_from_afar() -> void:
	for w: WeaponData in [SHURIKEN, CHAKRAM, KUNAI]:
		for button in ["light", "medium", "heavy"]:
			var a: ActionData = w.get(button + "_attack")
			var events := _run(_sim(w, null, 10), 60, {0: [_input(button), null]})
			_check(_hits(events) == 1, "%s %s: one hit up close (got %d)" % [w.display_name, button, _hits(events)])
			if a.projectile:
				_check(a.projectile.max_hits == 1, "%s throws one blade" % a.display_name)
				events = _run(_sim(w, null, 150), 60, {0: [_input(button), null]})
				_check(_hits(events) == 1, "%s hits from 150 px" % a.display_name)


## Every family member throws its own way.
func test_throwing_weapons_have_their_own_move_sets() -> void:
	for w in THROWERS:
		_check(w.light_attack.startup >= SHURIKEN.light_attack.startup, "the Shuriken's light is the fastest")
		_check(w.heavy_attack.projectile.radius <= CHAKRAM.heavy_attack.projectile.radius, "the Chakram's ring is the widest")
	_check(CHAKRAM.heavy_attack.damage_percent > KNIVES.heavy_attack.damage_percent
		and CHAKRAM.heavy_attack.startup > KNIVES.heavy_attack.startup, "the Chakram hits harder and slower")
	var stab := KUNAI.light_attack
	_check(stab.projectile == null and stab.stop_in_range and stab.reach + stab.move_distance == 90,
		"the Kunai's light is a stab that steps in to 90 px")
	var sim := _sim(KUNAI, null, 60)
	_check(_hits(_run(sim, 30, {0: [_input("light"), null]})) == 1, "the stab reaches 60 px away")


func test_chain_kunai_pulls_the_target_in() -> void:
	var sim := _sim(KUNAI, null, 150)
	var dummy := sim.fighters[1]
	var start := dummy.pos.x
	var events := _run(sim, 60, {0: [_input("heavy"), null]})
	_check(_hits(events) == 1, "the chain kunai hits from 150 px")
	_check(dummy.pos.x < start, "and pulls the target in")


func test_crossbow_stats_and_moves() -> void:
	_check(CROSSBOW.types() == [ActionData.WeaponClass.RANGED], "Ranged only")
	_check(CROSSBOW.damage == 15 and CROSSBOW.weight == 4 and not CROSSBOW.two_handed,
		"15 damage, weight 4, one-handed")
	_check(CROSSBOW.scaling.precision == 100 and CROSSBOW.scaling.dexterity == 30, "Prec 100, Dex 30")
	_check(CROSSBOW.light_attack.projectile == null and CROSSBOW.light_attack.reach > 0, "the light is a melee swipe")
	for a in [CROSSBOW.medium_attack, CROSSBOW.heavy_attack]:
		_check(a.projectile != null and a.projectile.max_hits == 1 and a.reach > 0,
			"%s fires one bolt and keeps a short melee hitbox" % a.display_name)
	_check(CROSSBOW.heavy_attack.projectile.speed > CROSSBOW.medium_attack.projectile.speed, "the heavy bolt is faster")


func test_crossbow_full_gatling_is_a_true_combo() -> void:
	var total := CROSSBOW.attack_damage(CROSSBOW.light_attack) + CROSSBOW.attack_damage(CROSSBOW.medium_attack) \
		+ CROSSBOW.attack_damage(CROSSBOW.heavy_attack)
	var result := _gatling(CROSSBOW, null, total)
	_check(result[0], "the dummy stays in hitstun until the heavy bolt")
	_check(result[1], "all three attacks land (%d)" % total)


func test_crossbow_bolts_fly() -> void:
	for pair in [["medium", CROSSBOW.medium_attack], ["heavy", CROSSBOW.heavy_attack]]:
		var a: ActionData = pair[1]
		var sim := _sim(CROSSBOW, null, 300)
		var events := _run(sim, 60, {0: [_input(pair[0]), null]})
		_check(_hits(events) == 1, "%s hits from 300 px" % a.display_name)


func test_knives_and_crossbow_off_hand_combos() -> void:
	# Main hand light and heavy, off hand medium and parry.
	for pair in [[KNIVES, CROSSBOW], [CROSSBOW, KNIVES]]:
		var main: WeaponData = pair[0]
		var off: WeaponData = pair[1]
		_check(main.light_attack.hitstun >= off.medium_attack.startup + 2
			and off.medium_attack.hitstun >= main.heavy_attack.startup + 2,
			"%s + %s: hitstun covers the next SF" % [main.display_name, off.display_name])
		var total := main.attack_damage(main.light_attack) + off.attack_damage(off.medium_attack) \
			+ main.attack_damage(main.heavy_attack)
		var result := _gatling(main, off, total)
		_check(result[0] and result[1], "%s + %s: the full gatling is a true combo" % [main.display_name,
			off.display_name])
	var sim := _sim(KNIVES, CROSSBOW, 10)
	_check(sim.weapon_of(sim.fighters[0]).defense == CROSSBOW.defense, "the off hand gives the parry")


func test_galewing_recurve_is_a_bow() -> void:
	_check(RECURVE.types() == [ActionData.WeaponClass.RANGED] and RECURVE.two_handed, "two-handed, Ranged")
	_check(RECURVE.damage == 18 and RECURVE.weight == 3, "base damage 18, weight 3")
	_check(RECURVE.scaling.precision == 100 and RECURVE.scaling.dexterity == 30, "Prec 100, Dex 30")
	_check(RECURVE.light_attack == HUNTING_BOW.light_attack and RECURVE.medium_attack == HUNTING_BOW.medium_attack
		and RECURVE.heavy_attack == HUNTING_BOW.heavy_attack and RECURVE.defense == HUNTING_BOW.defense,
		"the Bows' move set")
	_check(RECURVE.attack_damage(RECURVE.light_attack) > HUNTING_BOW.attack_damage(HUNTING_BOW.light_attack),
		"hits harder than the Hunting Bow (pre-retune)")


# --- Specials ---

func test_skirmish_throw_closes_in_and_links_into_a_light() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 70, SKIRMISH_THROW)
	var dummy := sim.fighters[1]
	# The hit freeze delays its end.
	var end := SKIRMISH_THROW.total_frames() + SKIRMISH_THROW.hitstop
	var schedule := {0: [_input("x"), null], end - 1: [_input("light"), null]}
	var most := 0
	for _i in end + 30:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
	_check(_px(sim.fighters[0].pos.x) >= 60, "it runs in")
	_check(most == 2, "skirmish throw, flick knife: a 2-hit combo (got %d)" % most)
	_check(SKIRMISH_THROW.mana_cost <= 15, "cheap")


func test_counter_shot_is_an_invulnerable_reversal() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 40, COUNTER_SHOT)
	var f := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	var invulnerable := true
	for _i in COUNTER_SHOT.startup - 1:
		invulnerable = invulnerable and f.is_invulnerable()
		_run(sim, 1)
	_check(f.action == COUNTER_SHOT and invulnerable, "invulnerable through its SF")
	_check(_hits(_run(sim, 20)) == 1, "hits 40 px away")
	_check(_hits(_use(COUNTER_SHOT, KNIVES, CROSSBOW, 60)) == 1, "the bolt reaches 60 px away")
	_check(_hits(_use(COUNTER_SHOT, KNIVES, CROSSBOW, 200)) == 0, "but not 200 px away")
	_check(COUNTER_SHOT.recovery >= 30, "a big RF pays for it")


func test_vaulting_shot_ends_behind_the_target() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 30, VAULTING_SHOT)
	var events := _run(sim, VAULTING_SHOT.total_frames() + 2, {0: [_input("x"), null]})
	_check(_hits(events) == 1, "hits once on the way through")
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "ends behind the target")


func test_snap_shot_is_a_fast_bolt() -> void:
	_check(SNAP_SHOT.startup <= 6 and SNAP_SHOT.mana_cost <= 12, "fast and cheap")
	_check(_hits(_use(SNAP_SHOT, CROSSBOW, null, 300, 60)) == 1, "hits from 300 px")


func test_disengage_backs_off_untouchable() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 30, DISENGAGE)
	var f := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	_check(f.action == DISENGAGE and f.is_invulnerable(), "invulnerable from its first frame")
	_run(sim, DISENGAGE.total_frames())
	_check(_px(f.pos.x) <= -80, "steps about 90 px back (at %d)" % _px(f.pos.x))
	_check(DISENGAGE.required_class == ActionData.WeaponClass.NONE, "Neutral: works with any weapon")


func test_eagle_eye_speeds_up_the_user() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 300, EAGLE_EYE)
	var f := sim.fighters[0]
	_run(sim, EAGLE_EYE.startup + 2, {0: [_input("x"), null]})
	_check(f.buff != null and f.buff.id == &"eagle_eye", "the buff is on")
	_check(f.buff and f.buff.action_speed_percent > 100 and f.buff.move_speed_percent > 100,
		"faster attacks and movement")


func test_heartseeker_hits_twice() -> void:
	_check(_hits(_use(HEARTSEEKER, RECURVE, null, 200, 90)) == 2, "the arrow pierces for 2 hits")


func test_arrow_rain_strikes_a_spot_ahead() -> void:
	# The rain falls 150 px ahead of the archer's center.
	var gap := 150 - PLAYER.body_radius - DUMMY.body_radius
	_check(_hits(_use(ARROW_RAIN, RECURVE, null, gap, 90)) == 3, "3 hits on the spot")
	_check(_hits(_use(ARROW_RAIN, RECURVE, null, 0, 90)) == 0, "nothing up close")


# --- Supers ---

func test_thousand_knives_flurry_then_finisher() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 10, THOUSAND_KNIVES)
	var dummy := sim.fighters[1]
	var start_x := _px(dummy.pos.x)
	var events := _run(sim, 120, {0: [_input("s1"), null]})
	_check(_hits(events) == 7, "6 knives and the finisher (got %d)" % _hits(events))
	_check(_px(dummy.pos.x) - start_x >= 90, "the finisher sends it flying")


func test_strafing_run_goes_through() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 20, STRAFING_RUN)
	var events := _run(sim, STRAFING_RUN.total_frames() + 2, {0: [_input("s1"), null]})
	_check(_hits(events) >= 2, "several hits on the way through (got %d)" % _hits(events))
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "ends behind the target")


func test_bolt_storm_is_a_bolt_stream() -> void:
	_check(_hits(_use(BOLT_STORM, CROSSBOW, KNIVES, 150, 120)) == 6, "6 bolts from 150 px")


func test_twin_fangs_fires_two_arrows() -> void:
	_check(_hits(_use(TWIN_FANGS, RECURVE, null, 150, 120)) == 2, "two arrows hit")


func test_arrow_storm_rains_on_a_spot() -> void:
	var gap := 170 - PLAYER.body_radius - DUMMY.body_radius
	_check(_hits(_use(ARROW_STORM, RECURVE, null, gap, 120)) == 5, "5 hits on the spot")


func test_gale_arrow_hits_four_times() -> void:
	_check(_hits(_use(GALE_ARROW, RECURVE, null, 150, 120)) == 4, "4 hits")


# --- Ultimates ---

func test_hunts_end_dash_volley_finisher() -> void:
	var sim := _sim(KNIVES, CROSSBOW, 120, HUNTS_END)
	var f := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, 1, {0: [_input("ult"), null]})
	var invulnerable := true
	for _i in HUNTS_END.startup + HUNTS_END.active - 1:
		if f.action == HUNTS_END:
			invulnerable = invulnerable and f.is_invulnerable()
		_run(sim, 1)
	_check(invulnerable, "invulnerable through SF and AF")
	_check(dummy.health() < dummy.max_health(), "the dash-in connects")
	var events := _run(sim, 150)
	_check(_hits(events) >= 7, "the flurry and finisher land (got %d hits after the dash)" % _hits(events))
	_check(dummy.health() < dummy.max_health() - 40, "a big chunk of Health")


func test_deadeye_buffs_hit_or_miss() -> void:
	# A whiff: nothing in front.
	var sim := _sim(RECURVE, null, 10, DEADEYE)
	var f := sim.fighters[0]
	f.facing = 4
	_run(sim, DEADEYE.startup + 2, {0: [_input("ult"), null]})
	_check(f.buff != null and f.buff.id == &"deadeye", "the buff is on after a whiff")
	_check(f.buff and f.buff.cost_percent < 100 and f.buff.action_speed_percent > 100
		and f.buff.hit_bonus_damage > 0, "cheaper, faster, harder")
	_check(_hits(_use(DEADEYE, RECURVE, null, 250, 60)) == 1, "the arrow hits from 250 px")


func test_arrow_eclipse_covers_a_wide_area() -> void:
	var gap := 160 - PLAYER.body_radius - DUMMY.body_radius
	_check(_hits(_use(ARROW_ECLIPSE, RECURVE, null, gap, 120)) == 6, "6 hits on the spot")
	_check(_hits(_use(ARROW_ECLIPSE, RECURVE, null, gap + 100, 120)) == 6, "still 6 hits 100 px further")


## Frames from the end of a hit's freeze to a gatling's next attack hitting:
## none when gatlings skip the SF (SimConfig.gatling_skips_startup).
func _chain_sf(a: ActionData) -> int:
	return 0 if CONFIG.gatling_skips_startup else a.startup
