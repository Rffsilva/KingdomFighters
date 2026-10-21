extends SceneTree
## Headless tests for the Fencer preset and its content: the Silverthorn
## Rapier and Wasp Hand Crossbow (the Rapiers' and Crossbows' move sets), the
## Galewing Recurve, the Duelist armor and the Fencer's Skills. Run with:
##   godot --headless --path . --script res://tests/test_fencer.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FENCER: FighterStats = preload("res://data/presets/fencer.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

const RAPIER: WeaponData = preload("res://data/weapons/silverthorn_rapier/silverthorn_rapier.tres")
const CROSSBOW: WeaponData = preload("res://data/weapons/wasp_crossbow/wasp_crossbow.tres")
const RECURVE: WeaponData = preload("res://data/weapons/galewing_recurve/galewing_recurve.tres")
const HUNTING_BOW: WeaponData = preload("res://data/weapons/hunting_bow/hunting_bow.tres")
const BUILT_WEAPONS: Array[WeaponData] = [
	preload("res://data/weapons/fists/fists.tres"), preload("res://data/weapons/club/club.tres"),
	preload("res://data/weapons/spear/spear.tres"), preload("res://data/weapons/staff/staff.tres"),
	preload("res://data/weapons/sacred_mace/sacred_mace.tres"), HUNTING_BOW,
	preload("res://data/weapons/war_hammer/war_hammer.tres"), preload("res://data/weapons/greatmaul/greatmaul.tres"),
	preload("res://data/weapons/wand/wand.tres"), preload("res://data/weapons/catalyst/catalyst.tres"), CROSSBOW,
]

const FLECHE: ActionData = preload("res://data/specials/fleche.tres")
const RIPOSTE: ActionData = preload("res://data/specials/riposte.tres")
const PASSATA_SOTTO: ActionData = preload("res://data/specials/passata_sotto.tres")
const SNAP_SHOT: ActionData = preload("res://data/specials/snap_shot.tres")
const FEINT_STEP: ActionData = preload("res://data/specials/feint_step.tres")
const EN_GARDE: ActionData = preload("res://data/specials/en_garde.tres")
const HEARTSEEKER: ActionData = preload("res://data/specials/heartseeker.tres")
const ARROW_RAIN: ActionData = preload("res://data/specials/arrow_rain.tres")
const THOUSAND_CUTS: ActionData = preload("res://data/supers/thousand_cuts.tres")
const AFTERIMAGE: ActionData = preload("res://data/supers/afterimage.tres")
const BOLT_STORM: ActionData = preload("res://data/supers/bolt_storm.tres")
const TWIN_FANGS: ActionData = preload("res://data/supers/twin_fangs.tres")
const ARROW_STORM: ActionData = preload("res://data/supers/arrow_storm.tres")
const GALE_ARROW: ActionData = preload("res://data/supers/gale_arrow.tres")
const PERFECT_DUEL: ActionData = preload("res://data/supers/perfect_duel.tres")
const DEADEYE: ActionData = preload("res://data/supers/deadeye.tres")
const ARROW_ECLIPSE: ActionData = preload("res://data/supers/arrow_eclipse.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_fencer_preset_build,
		test_fencer_sets_can_use_their_skills,
		test_fencer_wears_the_duelist_set,
		test_rapier_stats_and_moves,
		test_rapier_full_gatling_is_a_true_combo,
		test_rapier_thrust_hits_once,
		test_rapier_parry_beats_every_built_parry,
		test_crossbow_stats_and_moves,
		test_crossbow_full_gatling_is_a_true_combo,
		test_crossbow_bolts_fly,
		test_rapier_and_crossbow_off_hand_combos,
		test_galewing_recurve_is_a_bow,
		test_fleche_closes_in_and_links_into_a_light,
		test_riposte_is_an_invulnerable_reversal,
		test_passata_sotto_ends_behind_the_target,
		test_snap_shot_is_a_fast_bolt,
		test_feint_step_backs_off_untouchable,
		test_en_garde_speeds_up_the_user,
		test_heartseeker_hits_twice,
		test_arrow_rain_strikes_a_spot_ahead,
		test_thousand_cuts_flurry_then_finisher,
		test_afterimage_spins_through,
		test_bolt_storm_is_a_bolt_stream,
		test_twin_fangs_fires_two_arrows,
		test_arrow_storm_rains_on_a_spot,
		test_gale_arrow_hits_four_times,
		test_perfect_duel_dash_flurry_finisher,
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

func test_fencer_preset_build() -> void:
	var r: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(FENCER.display_name == "Fencer" and FENCER.level == 30, "the Fencer is level 30")
	_check(FENCER.stat_points_spent() == 145, "145 stat points spent (got %d)" % FENCER.stat_points_spent())
	for v in [FENCER.strength, FENCER.intelligence, FENCER.precision, FENCER.spirit, FENCER.dexterity,
			FENCER.endurance, FENCER.carry_weight]:
		_check(v % 5 == 0, "stats go in steps of 5")
	_check(FENCER.precision > FENCER.dexterity and FENCER.dexterity > FENCER.endurance
		and FENCER.endurance > 0, "Precision first, then Dexterity, then some Endurance")
	_check(FENCER.weapon == RAPIER and FENCER.off_hand == CROSSBOW, "set 1: the Rapier and the Crossbow")
	_check(FENCER.weapon_2 == RECURVE and FENCER.off_hand_2 == null, "set 2: the Galewing Recurve")
	_check(FENCER.equip_weight() <= r.carry_capacity(FENCER), "carries its gear (%d / %d)"
		% [FENCER.equip_weight(), r.carry_capacity(FENCER)])
	_check(FENCER.learned_specials.size() == 10 and FENCER.learned_supers.size() == 6
		and FENCER.learned_ultimates.size() == 3, "learned 10 Specials, 6 Supers and 3 Ultimates")
	for a in FENCER.learned_specials + FENCER.learned_supers + FENCER.learned_ultimates:
		_check(not a.requirements().is_empty() and a.requirements_met(FENCER),
			"meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
		_check(a.required_class in [ActionData.WeaponClass.RANGED, ActionData.WeaponClass.NONE],
			"%s is Ranged or Neutral" % a.display_name)
	_check(CATALOG.presets.has(FENCER), "the Fencer is in the Training Room presets")


func test_fencer_sets_can_use_their_skills() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 50)
	var f := sim.fighters[0]
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		f.stats.set(field, FENCER.get(field))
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


func test_fencer_wears_the_duelist_set() -> void:
	var worn := FENCER.armor()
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
	_check(FENCER.glancing_percent() == 24 and FENCER.total_defense() == 0 and weight == 8,
		"light tier: 24% Glancing Blows for weight 8")
	# Damage taken with the set on: all of it, 24% of it as Staggered damage.
	var sim := _sim(RAPIER, null, 10)
	var dummy := sim.fighters[1]
	for field in ["helm", "gloves", "chest", "pants"]:
		dummy.stats.set(field, FENCER.get(field))
	dummy.stats.precision = FENCER.precision
	var a := RAPIER.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	var dealt := RAPIER.attack_damage(a) * 1000
	_check(dummy.stagger_milli == dealt * 24 / 100, "24% of it is staggered")
	_check(dummy.max_health() * 1000 - dummy.health_milli == dealt - dummy.stagger_milli,
		"the rest is taken now, nothing cut")


# --- Weapons ---

func test_rapier_stats_and_moves() -> void:
	_check(RAPIER.types() == [ActionData.WeaponClass.RANGED], "Ranged only")
	_check(RAPIER.damage == 15 and RAPIER.weight == 3 and not RAPIER.two_handed, "15 damage, weight 3, one-handed")
	_check(RAPIER.scaling.precision == 100 and RAPIER.scaling.dexterity == 30, "Prec 100, Dex 30")
	var light := RAPIER.light_attack
	_check(light.startup <= 4 and light.reach >= 40, "a fast, long thrust")
	_check(RAPIER.medium_attack.move_distance > 0, "the medium lunges forward")
	_check(RAPIER.heavy_attack.rehit_interval == 0 and RAPIER.heavy_attack.move_distance > 0,
		"the heavy is one lunging thrust (one hit per attack)")
	_check(RAPIER.attack_damage(light) < RAPIER.attack_damage(RAPIER.medium_attack)
		and RAPIER.attack_damage(RAPIER.medium_attack) < RAPIER.attack_damage(RAPIER.heavy_attack),
		"light < medium < heavy")
	# Precision scales its damage.
	var sim := _sim(RAPIER, null, 10)
	var f := sim.fighters[0]
	var base := sim.hit_damage_milli(f, light, true)
	f.stats.precision = 20
	_check(sim.hit_damage_milli(f, light, true) > base, "Precision raises its damage")


func test_rapier_full_gatling_is_a_true_combo() -> void:
	var total := RAPIER.attack_damage(RAPIER.light_attack) + RAPIER.attack_damage(RAPIER.medium_attack) \
		+ RAPIER.attack_damage(RAPIER.heavy_attack)
	var result := _gatling(RAPIER, null, total)
	_check(result[0], "the dummy stays in hitstun until the thrust lands")
	_check(result[1], "light, medium and the thrust all land (%d)" % total)


func test_rapier_thrust_hits_once() -> void:
	var sim := _sim(RAPIER, null, 10)
	var events := _run(sim, 60, {0: [_input("heavy"), null]})
	_check(_hits(events) == 1, "one thrust (got %d)" % _hits(events))


func test_rapier_parry_beats_every_built_parry() -> void:
	var p := RAPIER.defense
	_check(p.kind == ActionData.Kind.PARRY, "a parry")
	for w in BUILT_WEAPONS:
		var d := w.defense
		if d.kind != ActionData.Kind.PARRY:
			continue
		_check(p.startup < d.startup and p.active > d.active and p.recovery < d.recovery,
			"better than the %s's parry (%s vs %s)" % [w.display_name, p.frame_data_text(), d.frame_data_text()])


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


func test_rapier_and_crossbow_off_hand_combos() -> void:
	# Main hand light and heavy, off hand medium and parry.
	for pair in [[RAPIER, CROSSBOW], [CROSSBOW, RAPIER]]:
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
	var sim := _sim(RAPIER, CROSSBOW, 10)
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

func test_fleche_closes_in_and_links_into_a_light() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 70, FLECHE)
	var dummy := sim.fighters[1]
	# The hit freeze delays its end.
	var end := FLECHE.total_frames() + FLECHE.hitstop
	var schedule := {0: [_input("x"), null], end - 1: [_input("light"), null]}
	var most := 0
	for _i in end + 30:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
	_check(_px(sim.fighters[0].pos.x) >= 60, "it runs in")
	_check(most == 2, "flèche, quick thrust: a 2-hit combo (got %d)" % most)
	_check(FLECHE.mana_cost <= 15, "cheap")


func test_riposte_is_an_invulnerable_reversal() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 40, RIPOSTE)
	var f := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	var invulnerable := true
	for _i in RIPOSTE.startup - 1:
		invulnerable = invulnerable and f.is_invulnerable()
		_run(sim, 1)
	_check(f.action == RIPOSTE and invulnerable, "invulnerable through its SF")
	_check(_hits(_run(sim, 10)) == 1, "hits 40 px away")
	_check(_hits(_use(RIPOSTE, RAPIER, CROSSBOW, 60)) == 0, "but not 60 px away")
	_check(RIPOSTE.recovery >= 30, "a big RF pays for it")


func test_passata_sotto_ends_behind_the_target() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 30, PASSATA_SOTTO)
	var events := _run(sim, PASSATA_SOTTO.total_frames() + 2, {0: [_input("x"), null]})
	_check(_hits(events) == 1, "hits once on the way through")
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "ends behind the target")


func test_snap_shot_is_a_fast_bolt() -> void:
	_check(SNAP_SHOT.startup <= 6 and SNAP_SHOT.mana_cost <= 12, "fast and cheap")
	_check(_hits(_use(SNAP_SHOT, CROSSBOW, null, 300, 60)) == 1, "hits from 300 px")


func test_feint_step_backs_off_untouchable() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 30, FEINT_STEP)
	var f := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	_check(f.action == FEINT_STEP and f.is_invulnerable(), "invulnerable from its first frame")
	_run(sim, FEINT_STEP.total_frames())
	_check(_px(f.pos.x) <= -80, "steps about 90 px back (at %d)" % _px(f.pos.x))
	_check(FEINT_STEP.required_class == ActionData.WeaponClass.NONE, "Neutral: works with any weapon")


func test_en_garde_speeds_up_the_user() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 300, EN_GARDE)
	var f := sim.fighters[0]
	_run(sim, EN_GARDE.startup + 2, {0: [_input("x"), null]})
	_check(f.buff != null and f.buff.id == &"en_garde", "the buff is on")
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

func test_thousand_cuts_flurry_then_finisher() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 10, THOUSAND_CUTS)
	var dummy := sim.fighters[1]
	var start_x := _px(dummy.pos.x)
	var events := _run(sim, 120, {0: [_input("s1"), null]})
	_check(_hits(events) == 7, "6 cuts and the finisher (got %d)" % _hits(events))
	_check(_px(dummy.pos.x) - start_x >= 90, "the finisher sends it flying")


func test_afterimage_spins_through() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 20, AFTERIMAGE)
	var events := _run(sim, AFTERIMAGE.total_frames() + 2, {0: [_input("s1"), null]})
	_check(_hits(events) >= 2, "several hits on the way through (got %d)" % _hits(events))
	_check(sim.fighters[0].pos.x > sim.fighters[1].pos.x, "ends behind the target")


func test_bolt_storm_is_a_bolt_stream() -> void:
	_check(_hits(_use(BOLT_STORM, CROSSBOW, RAPIER, 150, 120)) == 6, "6 bolts from 150 px")


func test_twin_fangs_fires_two_arrows() -> void:
	_check(_hits(_use(TWIN_FANGS, RECURVE, null, 150, 120)) == 2, "two arrows hit")


func test_arrow_storm_rains_on_a_spot() -> void:
	var gap := 170 - PLAYER.body_radius - DUMMY.body_radius
	_check(_hits(_use(ARROW_STORM, RECURVE, null, gap, 120)) == 5, "5 hits on the spot")


func test_gale_arrow_hits_four_times() -> void:
	_check(_hits(_use(GALE_ARROW, RECURVE, null, 150, 120)) == 4, "4 hits")


# --- Ultimates ---

func test_perfect_duel_dash_flurry_finisher() -> void:
	var sim := _sim(RAPIER, CROSSBOW, 120, PERFECT_DUEL)
	var f := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, 1, {0: [_input("ult"), null]})
	var invulnerable := true
	for _i in PERFECT_DUEL.startup + PERFECT_DUEL.active - 1:
		if f.action == PERFECT_DUEL:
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
