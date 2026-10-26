extends SceneTree
## Headless tests for the Cleric preset: its weapons (Penitent's Lash, Sunward
## Seal, Sceptre of the Last Rite), its Skills and the Dawn Vestments. Run with:
##   godot --headless --path . --script res://tests/test_cleric.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric.tres")
const LASH: WeaponData = preload("res://data/weapons/penitent_lash/penitent_lash.tres")
const SEAL: WeaponData = preload("res://data/weapons/sunward_seal/sunward_seal.tres")
const SCEPTRE: WeaponData = preload("res://data/weapons/last_rite_sceptre/last_rite_sceptre.tres")
const WAR_HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const CLUB: WeaponData = preload("res://data/weapons/club/club.tres")
const HEAL: ActionData = preload("res://data/specials/heal.tres")
const HOLY_PILLAR: ActionData = preload("res://data/specials/holy_pillar.tres")
const LUMEN_SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")
const CHAINS: ActionData = preload("res://data/specials/chains_of_penance.tres")
const BENEDICTION: ActionData = preload("res://data/specials/mending_benediction.tres")
const AEGIS: ActionData = preload("res://data/specials/aegis_of_faith.tres")
const CONSECRATED: ActionData = preload("res://data/specials/consecrated_ground.tres")
const REBUKE: ActionData = preload("res://data/specials/sacred_rebuke.tres")
const JUDGMENT: ActionData = preload("res://data/specials/pillar_of_judgment.tres")
const MIRACLE: ActionData = preload("res://data/specials/miracle_of_mending.tres")
const FURY: ActionData = preload("res://data/supers/flagellants_fury.tres")
const RAY: ActionData = preload("res://data/supers/ray_of_absolution.tres")
const SANCTUARY: ActionData = preload("res://data/supers/sanctuary_of_light.tres")
const TRIUNE: ActionData = preload("res://data/supers/triune_pillars.tres")
const HYMN: ActionData = preload("res://data/supers/hymn_of_the_faithful.tres")
const SERAPH: ActionData = preload("res://data/supers/seraphs_descent.tres")
const DIVINE: ActionData = preload("res://data/supers/divine_intervention.tres")
const VERDICT: ActionData = preload("res://data/supers/heavens_verdict.tres")
const REQUIEM: ActionData = preload("res://data/supers/requiem_of_light.tres")
const VESTMENTS: Array[ArmorData] = [
	preload("res://data/armor/dawn_vestments/helm.tres"),
	preload("res://data/armor/dawn_vestments/gloves.tres"),
	preload("res://data/armor/dawn_vestments/chest.tres"),
	preload("res://data/armor/dawn_vestments/pants.tres"),
]

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_cleric_preset_is_a_level_30_spirit_build,
		test_cleric_sets_use_their_skills,
		test_cleric_weapons_stats,
		test_cleric_weapons_full_gatling_is_a_true_combo,
		test_lash_and_seal_dual_wield_combo,
		test_seal_and_lash_off_hand_combos,
		test_lash_reaches_far,
		test_seal_column_strikes_mid_range,
		test_sceptre_orb_flies,
		test_lumen_shard_flies_its_range,
		test_chains_of_penance_pull_in_and_link,
		test_benediction_heals_and_repels,
		test_consecrated_ground_hits_three_times,
		test_sacred_rebuke_invulnerable_during_startup,
		test_pillar_of_judgment_strikes_far_not_close,
		test_miracle_of_mending_heals_big,
		test_aegis_of_faith_shrugs_off_lights,
		test_flagellants_fury_lashes_then_finishes,
		test_ray_of_absolution_hits_five_times,
		test_sanctuary_heals_and_repels,
		test_triune_pillars_strike_three_spots,
		test_hymn_of_the_faithful_blesses_the_user,
		test_seraphs_descent_leaps_through,
		test_divine_intervention_saves_the_day,
		test_heavens_verdict_fervor_only_on_contact,
		test_requiem_of_light_hits_five_times,
		test_cleric_supers_invulnerable_during_startup,
		test_dawn_vestments_stats,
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


## A plain player (level 1, no stats) with `main` and `off` in hand, the dummy
## `gap` px away (body edge to body edge) to the east, facing west. `skill` goes
## on X, Super 1 or the Ultimate by its kind; the gauge starts full.
func _sim(main: WeaponData, off: WeaponData = null, gap := 20, skill: ActionData = null,
		stats := {}) -> CombatSim:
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
	for key in stats:
		player.set(key, stats[key])
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


func _button(a: ActionData) -> String:
	if a.is_special:
		return "x"
	return "s1" if a.super_cost == 1 else "ult"


func _input(button := "") -> SimInput:
	var input := SimInput.new()
	input.normal = button == "light"
	input.medium_attack = button == "medium"
	input.unique = button == "heavy"
	input.special_1 = button == "x"
	input.super_move = button == "s1"
	input.ultimate = button == "ult"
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


## Uses `a` on the first tick and runs `ticks` ticks; returns the events.
func _use(sim: CombatSim, a: ActionData, ticks: int) -> Array[Dictionary]:
	return _run(sim, ticks, {sim.tick: [_input(_button(a)), null]})


## Hits on the dummy by actions with these ids.
func _hits(events: Array[Dictionary], ids: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e.type == "hit" and e.get("target", -1) == 1 and StringName(e.action) in ids:
			out.append(e)
	return out


func _total(hits: Array[Dictionary]) -> int:
	var sum := 0
	for e in hits:
		sum += e.damage
	return sum


# --- The preset ---

func test_cleric_preset_is_a_level_30_spirit_build() -> void:
	var p := CLERIC
	_check(CATALOG.presets.has(p), "the Cleric is in the Presets tab")
	_check(p.display_name == "Cleric" and p.level == 30, "a level 30 Cleric")
	_check(p.stat_points_spent() == 180, "180 stat points (got %d)" % p.stat_points_spent())
	for stat in ["strength", "intelligence", "precision", "spirit", "dexterity", "endurance", "carry_weight"]:
		_check(int(p.get(stat)) % 3 == 0, "%s in steps of 3" % stat)
	_check(p.spirit > p.endurance and p.endurance > p.dexterity and p.dexterity > 0
		and p.strength == 0 and p.intelligence == 0 and p.precision == 0,
		"Spirit first, then Endurance, a little Dexterity")
	_check(p.weapon == LASH and p.off_hand == SEAL and p.weapon_2 == SCEPTRE and p.off_hand_2 == null,
		"the Penitent's Lash and Sunward Seal, then the Sceptre of the Last Rite")
	_check(p.learned_specials.size() == 10 and p.learned_supers.size() == 6 and p.learned_ultimates.size() == 3,
		"learned 10 Specials, 6 Supers and 3 Ultimates")
	for a in p.learned_specials + p.learned_supers + p.learned_ultimates:
		_check(a.requirements_met(p), "meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
		_check(a.required_class == ActionData.WeaponClass.HOLY, "%s is Holy" % a.display_name)
	_check(p.learned_specials.has(HEAL) and p.learned_specials.has(HOLY_PILLAR), "Heal and Holy Pillar learned")
	_check(p.armor() == VESTMENTS, "wears the Dawn Vestments")
	var rules := CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(p.equip_weight() <= rules.carry_capacity(p), "carries its gear")
	# The set's +100, grown by the preset's Spirit (ArmorData.scaling).
	_check(p.armor_health() > 100 and p.total_defense() == 0 and p.max_barrier() == 0,
		"over +100 Health from the Vestments, no defense or Barrier")


func test_cleric_sets_use_their_skills() -> void:
	var sim := _sim(LASH)
	var f := sim.fighters[0]
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		f.stats.set(field, CLERIC.get(field))
	var all := {}
	for set in 2:
		f.weapon_set = set
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		skills.append(f.ultimate())
		_check(skills.size() == 4 and not skills.has(null), "set %d: 2 Specials, a Super and an Ultimate" % (set + 1))
		for a in skills:
			all[a] = true
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
	_check(all.size() == 8, "8 different Skills")
	_check(CLERIC.ultimate == VERDICT and CLERIC.ultimate_2 == DIVINE, "Heaven's Verdict, then Divine Intervention")


# --- Weapons ---

func test_cleric_weapons_stats() -> void:
	var holy: Array[int] = [ActionData.WeaponClass.HOLY]
	for entry in [[LASH, 10, 80, 2, false], [SEAL, 10, 120, 1, false], [SCEPTRE, 20, 100, 5, true]]:
		var w: WeaponData = entry[0]
		_check(CATALOG.weapons.has(w), "%s is in the catalog" % w.display_name)
		_check(w.types() == holy, "%s is Holy only" % w.display_name)
		_check(w.damage == entry[1], "%s base damage %d" % [w.display_name, entry[1]])
		_check(w.scaling.spirit == entry[2], "%s Holy: Spirit %d" % [w.display_name, entry[2]])
		_check(w.weight == entry[3] and w.two_handed == entry[4], "%s weight and hands" % w.display_name)
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		for k in 2:
			_check(moves[k].damage_percent < moves[k + 1].damage_percent,
				"%s hits softer than %s" % [moves[k].display_name, moves[k + 1].display_name])
		# The Seal has the holy block (2026-10-21); the others parry.
		var kind := ActionData.Kind.BLOCK if w == SEAL else ActionData.Kind.PARRY
		_check(w.defense.kind == kind, "%s: its defense" % w.display_name)
	_check(SEAL.scaling.spirit > SCEPTRE.scaling.spirit
		and SCEPTRE.scaling.spirit > LASH.scaling.spirit,
		"the Seal scales highest, the Lash lowest")
	# 0 stats: the light deals its percent; Spirit raises it.
	var sim := _sim(LASH, null, 20)
	_run(sim, LASH.light_attack.startup + 1, {0: [_input("light"), null]})
	var dummy := sim.fighters[1]
	_check(dummy.health() == dummy.stats.max_health - LASH.attack_damage(LASH.light_attack),
		"the Lash light deals its percent at 0 stats")
	sim = _sim(LASH, null, 20, null, {"spirit": 40})
	_run(sim, LASH.light_attack.startup + 1, {0: [_input("light"), null]})
	dummy = sim.fighters[1]
	_check(dummy.health() < dummy.stats.max_health - 6, "and more with Spirit")


## Light, medium and heavy all land before the dummy leaves hitstun: the
## light button pressed again as each hit lands climbs the gatling.
func _true_combo(main: WeaponData, off: WeaponData, label: String, gap := 2) -> void:
	var sim := _sim(main, off, gap)
	var w := sim.weapon_of(sim.fighters[0])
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
	var events: Array[Dictionary] = []
	var escaped := false
	for _i in 140:
		events.append_array(_run(sim, 1, schedule))
		if _hits(events, [heavy.id]).size() > 0:
			break
		if sim.tick > light_hit + 1 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	var landed := _hits(events, [light.id, medium.id, heavy.id])
	_check(landed.size() == 3, "%s: all three attacks hit (%d)" % [label, landed.size()])
	_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % label)


func test_cleric_weapons_full_gatling_is_a_true_combo() -> void:
	for w in [LASH, SEAL, SCEPTRE]:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		_check(moves[0].hitstun >= moves[1].startup + 2 and moves[1].hitstun >= moves[2].startup + 2,
			"%s: hitstun covers the next SF + 2" % w.display_name)
		_true_combo(w, null, w.display_name)


func test_lash_and_seal_dual_wield_combo() -> void:
	# The preset's set 1: the Lash's crack, the Seal's burst, the Lash's overhead.
	_true_combo(LASH, SEAL, "Lash + Seal")
	var sim := _sim(LASH, SEAL)
	var w := sim.weapon_of(sim.fighters[0])
	_check(w.light_attack == LASH.light_attack and w.medium_attack == SEAL.medium_attack
		and w.heavy_attack == LASH.heavy_attack and w.defense == SEAL.defense,
		"main hand light and heavy, off hand medium and parry")


func test_seal_and_lash_off_hand_combos() -> void:
	# Off-hand rule: main light hitstun >= off medium SF + 2, off medium hitstun >= main heavy SF + 2.
	for pair in [[LASH, SEAL, true], [SEAL, LASH, true], [WAR_HAMMER, SEAL, true], [WAR_HAMMER, LASH, true],
			[CLUB, SEAL, true], [CLUB, LASH, true]]:
		var main: WeaponData = pair[0]
		var off: WeaponData = pair[1]
		var combos := (main.light_attack.hitstun >= off.medium_attack.startup + 2
			and off.medium_attack.hitstun >= main.heavy_attack.startup + 2)
		_check(combos == pair[2], "%s + %s gatling combos" % [main.display_name, off.display_name])


func test_lash_reaches_far() -> void:
	var light := LASH.light_attack
	for pair in [[light.reach, true], [light.reach + 20, false]]:
		var sim := _sim(LASH, null, pair[0])
		var events := _run(sim, light.startup + light.active, {0: [_input("light"), null]})
		_check((_hits(events, [light.id]).size() == 1) == pair[1], "Lash Crack at %d px: %s" % [pair[0], pair[1]])
	var heavy := LASH.heavy_attack
	_check(heavy.reach > light.reach and heavy.reach > LASH.medium_attack.reach, "the overhead reaches farthest")
	var sim := _sim(LASH, null, heavy.reach - 2)
	var events := _run(sim, heavy.startup + heavy.active, {0: [_input("heavy"), null]})
	_check(_hits(events, [heavy.id]).size() == 1, "the Overhead Lash hits %d px away" % (heavy.reach - 2))


func test_seal_column_strikes_mid_range() -> void:
	var heavy := SEAL.heavy_attack
	_check(heavy.projectile.speed == 0, "the column stays where it strikes")
	var sim := _sim(SEAL, null, 70)
	var events := _run(sim, heavy.startup + 8, {0: [_input("heavy"), null]})
	_check(_hits(events, [heavy.id]).size() == 1, "the Column of Light hits 70 px away")
	_check(SEAL.medium_attack.area_radius > 0 and SEAL.light_attack.projectile != null,
		"a spark, a burst all around, a column")


func test_sceptre_orb_flies() -> void:
	var heavy := SCEPTRE.heavy_attack
	var sim := _sim(SCEPTRE, null, 200)
	var events := _run(sim, 80, {0: [_input("heavy"), null]})
	_check(_hits(events, [heavy.id]).size() == 1, "the Holy Orb hits 200 px away")
	_check(SCEPTRE.light_attack.projectile == null and SCEPTRE.light_attack.reach > 0, "the knock is melee")


# --- Specials ---

func test_lumen_shard_flies_its_range() -> void:
	var p := LUMEN_SHARD.projectile
	var range_px := p.speed * p.lifetime / 60
	for pair in [[range_px - 40, true], [range_px + 80, false]]:
		var sim := _sim(SEAL, null, pair[0], LUMEN_SHARD)
		var events := _use(sim, LUMEN_SHARD, 90)
		_check((_hits(events, [LUMEN_SHARD.id]).size() == 1) == pair[1], "Lumen Shard at %d px: %s"
			% [pair[0], pair[1]])


func test_chains_of_penance_pull_in_and_link() -> void:
	var sim := _sim(LASH, null, 150, CHAINS)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var start_gap := sim.gap_px(player, dummy)
	var events: Array[Dictionary] = []
	var hit_tick := -1
	for _i in 60:
		events.append_array(_use(sim, CHAINS, 1) if sim.tick == 0 else _run(sim, 1))
		if hit_tick < 0 and _hits(events, [CHAINS.id]).size() > 0:
			hit_tick = sim.tick
		if hit_tick >= 0 and sim.tick > hit_tick + CHAINS.hitstop + CHAINS.push_frames + 2:
			break
	_check(hit_tick > 0, "the chain hits 150 px away")
	_check(sim.gap_px(player, dummy) <= start_gap + CHAINS.push_distance + 5,
		"and drags the target in (gap %d from %d)" % [sim.gap_px(player, dummy), start_gap])
	# Frame advantage: the Lash's light links before the target recovers.
	_check(dummy.status == FighterState.Status.HITSTUN, "still in hitstun")
	while player.status != FighterState.Status.FREE:
		_run(sim, 1)
	var link := _run(sim, LASH.light_attack.startup + 1, {sim.tick: [_input("light"), null]})
	_check(_hits(link, [LASH.light_attack.id]).size() == 1, "the Lash Crack links after the chain")


func test_benediction_heals_and_repels() -> void:
	var sim := _sim(SEAL, null, 10, BENEDICTION)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.health_milli = 100 * 1000
	var x := dummy.pos.x
	# The heal lands with the hit on the first AF frame, then the hit's freeze:
	# it applies once (CombatSim._apply_self_effects).
	var events := _use(sim, BENEDICTION, BENEDICTION.startup + 20)
	_check(player.health() == 100 + BENEDICTION.heal, "heals %d (got %d)" % [BENEDICTION.heal, player.health() - 100])
	_check(_hits(events, [BENEDICTION.id]).size() == 1, "hits all around")
	_check(dummy.pos.x - x >= (BENEDICTION.push_distance - 2) * CombatSim.UNITS_PER_PX, "and pushes away")


func test_consecrated_ground_hits_three_times() -> void:
	var sim := _sim(SEAL, null, 30, CONSECRATED)
	var events := _use(sim, CONSECRATED, CONSECRATED.startup + CONSECRATED.projectile.lifetime + 5)
	var hits := _hits(events, [CONSECRATED.id])
	_check(hits.size() == 3, "the ground burns three times (got %d)" % hits.size())
	_check(CONSECRATED.projectile.speed == 0 and CONSECRATED.projectile.lifetime >= 120, "and stays 2 s")


func test_sacred_rebuke_invulnerable_during_startup() -> void:
	_check(REBUKE.invulnerable_from == 0 and REBUKE.invulnerable_frames == REBUKE.startup, "invulnerable in SF")
	var sim := _sim(SEAL, null, 10, REBUKE)
	var player := sim.fighters[0]
	_use(sim, REBUKE, 1)
	_check(player.is_invulnerable(), "invulnerable on its first frame")
	var events := _run(sim, REBUKE.startup + 4)
	_check(_hits(events, [REBUKE.id]).size() == 1, "then repels")
	_check(not player.is_invulnerable(), "hittable in RF")


func test_pillar_of_judgment_strikes_far_not_close() -> void:
	for pair in [[100, true], [10, false]]:
		var sim := _sim(SEAL, null, pair[0], JUDGMENT)
		var events := _use(sim, JUDGMENT, JUDGMENT.startup + 10)
		_check((_hits(events, [JUDGMENT.id]).size() == 1) == pair[1], "Pillar of Judgment at %d px: %s"
			% [pair[0], pair[1]])
	_check(JUDGMENT.poise == ActionData.Poise.HEAVY and JUDGMENT.damage > HOLY_PILLAR.damage,
		"a heavier pillar than Holy Pillar")


func test_miracle_of_mending_heals_big() -> void:
	var sim := _sim(SEAL, null, 40, MIRACLE)
	var player := sim.fighters[0]
	player.health_milli = 50 * 1000
	_use(sim, MIRACLE, MIRACLE.startup + 1)
	_check(player.health() == 50 + MIRACLE.heal, "heals %d at 0 stats" % MIRACLE.heal)
	_check(MIRACLE.heal >= 2 * HEAL.heal and MIRACLE.mana_cost > HEAL.mana_cost, "twice Heal, for more Mana")


func test_aegis_of_faith_shrugs_off_lights() -> void:
	var sim := _sim(SEAL, null, 40, AEGIS)
	var player := sim.fighters[0]
	_use(sim, AEGIS, AEGIS.startup + 1)
	_check(player.buff == AEGIS.self_buff and player.buff.poise_bonus == 1, "Aegis of Faith: +1 poise")
	_check(player.buff_ticks > 0 and AEGIS.self_buff.duration > 0, "for %d s" % (AEGIS.self_buff.duration / 60))


# --- Supers ---

func test_flagellants_fury_lashes_then_finishes() -> void:
	var sim := _sim(LASH, null, 30, FURY)
	var player := sim.fighters[0]
	var bars := player.super_milli
	var events := _use(sim, FURY, 120)
	_check(bars - player.super_milli == sim.super_cost_milli(FURY), "costs 1 bar")
	var lashes := _hits(events, [FURY.id])
	var finisher := _hits(events, [FURY.next_action.id])
	_check(lashes.size() == FURY.active / FURY.rehit_interval, "%d lashes (got %d)"
		% [FURY.active / FURY.rehit_interval, lashes.size()])
	_check(finisher.size() == 1, "then the Final Lash")
	var fury_total := lashes.size() * FURY.damage + FURY.next_action.damage
	_check(_total(lashes) + _total(finisher) == fury_total, "%d damage at 0 stats (got %d)"
		% [fury_total, _total(lashes) + _total(finisher)])
	_check(FURY.startup + 2 <= LASH.heavy_attack.hitstun, "combos after the Overhead Lash")


func test_ray_of_absolution_hits_five_times() -> void:
	var sim := _sim(SEAL, null, 200, RAY)
	var events := _use(sim, RAY, 90)
	var hits := _hits(events, [RAY.id])
	_check(hits.size() == 5 and _total(hits) == 5 * RAY.damage, "5 hits, %d damage 200 px away (got %d, %d)"
		% [5 * RAY.damage, hits.size(), _total(hits)])


func test_sanctuary_heals_and_repels() -> void:
	var sim := _sim(SCEPTRE, null, 40, SANCTUARY)
	var player := sim.fighters[0]
	player.health_milli = 100 * 1000
	# Past the hit's freeze: the heal applies once, not again when the freeze ends.
	var events := _use(sim, SANCTUARY, SANCTUARY.startup + SANCTUARY.hitstop + 5)
	_check(player.health() == 100 + SANCTUARY.heal, "heals %d once (got %d)" % [SANCTUARY.heal, player.health() - 100])
	_check(_hits(events, [SANCTUARY.id]).size() == 1, "and blasts the target 40 px away")


func test_triune_pillars_strike_three_spots() -> void:
	var second := TRIUNE.next_action
	var third := second.next_action
	_check(second and third and third.next_action == null, "three pillars")
	_check(TRIUNE.projectile.spawn_distance < second.projectile.spawn_distance
		and second.projectile.spawn_distance < third.projectile.spawn_distance, "each farther out")
	# A target at the third pillar's spot is struck only by it.
	var body := PLAYER.body_radius
	var sim := _sim(SCEPTRE, null, third.projectile.spawn_distance - 2 * body, TRIUNE)
	var events := _use(sim, TRIUNE, 80)
	_check(_hits(events, [TRIUNE.id, second.id]).is_empty() and _hits(events, [third.id]).size() == 1,
		"far away: only the third pillar")
	# Between the first and the second: two pillars in a row.
	sim = _sim(SCEPTRE, null, 100 - 2 * body, TRIUNE)
	events = _use(sim, TRIUNE, 80)
	_check(_hits(events, [TRIUNE.id]).size() == 1 and _hits(events, [second.id]).size() == 1,
		"between the first two: both strike")


func test_hymn_of_the_faithful_blesses_the_user() -> void:
	var sim := _sim(SEAL, null, 200, HYMN)
	var player := sim.fighters[0]
	player.stamina_milli = 0
	_use(sim, HYMN, HYMN.startup + 1)
	var b := HYMN.self_buff
	_check(player.buff == b and b.poise_bonus == 1 and b.cost_percent == 65, "+1 poise, costs x 65%")
	_check(player.stamina_milli == player.max_stamina() * 1000, "Stamina refilled")


func test_seraphs_descent_leaps_through() -> void:
	var sim := _sim(SEAL, null, 60, SERAPH)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var events := _use(sim, SERAPH, SERAPH.startup + SERAPH.active)
	_check(player.pos.x > dummy.pos.x - 10 * CombatSim.UNITS_PER_PX or _hits(events, [SERAPH.id]).size() == 1,
		"leaps in")
	_check(_hits(events, [SERAPH.id]).size() == 1, "and lands on the target")


# --- Ultimates ---

func test_divine_intervention_saves_the_day() -> void:
	var sim := _sim(SCEPTRE, null, 60, DIVINE)
	var player := sim.fighters[0]
	player.health_milli = 20 * 1000
	player.mana_milli = 0
	_check(sim.super_cost_milli(DIVINE) == 2 * CONFIG.super_bar_size * 1000, "costs 2 bars")
	_use(sim, DIVINE, 1)
	_check(player.is_invulnerable(), "invulnerable from its first frame")
	var events := _run(sim, DIVINE.startup + DIVINE.active - 1)
	_check(player.is_invulnerable(), "through SF and AF")
	_check(player.health() == 20 + DIVINE.heal, "heals %d" % DIVINE.heal)
	_check(player.buff == DIVINE.self_buff and player.mana_milli >= player.max_mana() * 1000 - 1000,
		"Divine Grace: Mana refilled")
	_check(player.buff.poise_bonus == 1 and player.buff.cost_percent == 50 and player.buff.duration > 0,
		"+1 poise, costs halved")
	_check(_hits(events, [DIVINE.id]).size() == 1, "and blasts the target away")
	_run(sim, DIVINE.hitstop + 3)
	_check(not player.is_invulnerable(), "hittable in RF")
	# A Boss flinches.
	var boss := _sim(SCEPTRE, null, 60, DIVINE)
	boss.fighters[1].stats.rank = FighterStats.Rank.BOSS
	_use(boss, DIVINE, DIVINE.startup + 2)
	_check(boss.fighters[1].status == FighterState.Status.HITSTUN, "a Boss flinches")


func test_heavens_verdict_fervor_only_on_contact() -> void:
	var sim := _sim(LASH, SEAL, 100, VERDICT)
	var player := sim.fighters[0]
	var events := _use(sim, VERDICT, 70)
	var hits := _hits(events, [VERDICT.id])
	_check(hits.size() == 6, "the column strikes 6 times (got %d)" % hits.size())
	_check(_total(hits) == 6 * VERDICT.damage, "%d damage at 0 stats (got %d)" % [6 * VERDICT.damage, _total(hits)])
	_check(player.buff == VERDICT.contact_buff, "Zealous Fervor on contact")
	_check(player.buff.action_speed_percent == 120 and player.buff.hit_bonus_damage == 3,
		"attacks 20% faster, +3 damage a hit")
	var miss := _sim(LASH, SEAL, 400, VERDICT)
	_use(miss, VERDICT, 70)
	_check(miss.fighters[0].buff == null, "no Fervor on a whiff")


func test_requiem_of_light_hits_five_times() -> void:
	var sim := _sim(SEAL, null, 60, REQUIEM)
	var events := _use(sim, REQUIEM, REQUIEM.startup + REQUIEM.active + 5 * REQUIEM.hitstop + 5)
	var hits := _hits(events, [REQUIEM.id])
	_check(hits.size() == 5 and _total(hits) == 45, "5 hits, 45 damage (got %d, %d)" % [hits.size(), _total(hits)])


func test_cleric_supers_invulnerable_during_startup() -> void:
	for a in [FURY, RAY, SANCTUARY, TRIUNE, HYMN, SERAPH]:
		var sim := _sim(SCEPTRE, null, 300, a)
		var player := sim.fighters[0]
		_use(sim, a, a.startup - 1)
		_check(player.action == a and player.is_invulnerable(), "%s invulnerable in its last SF frame" % a.display_name)
		_check(a.requires_spirit >= 30 and a.requires_spirit <= 84, "%s: tier II to IV" % a.display_name)
	for a in [DIVINE, VERDICT, REQUIEM]:
		_check(a.requires_spirit >= 54 and a.requires_spirit <= 84, "%s: tier III to IV" % a.display_name)


# --- Armor ---

func test_dawn_vestments_stats() -> void:
	# Name, slot, Spirit requirement, Health, Health regen (thousandths a second), weight.
	var expected := [["Mitre of the Dawn", ArmorData.Slot.HELM, 18, 15, 1000, 3],
		["Votive Gloves", ArmorData.Slot.GLOVES, 12, 10, 500, 2],
		["Chasuble of the Dawn", ArmorData.Slot.CHEST, 42, 45, 2500, 8],
		["Hallowed Cassock", ArmorData.Slot.PANTS, 30, 30, 2000, 6]]
	var health := 0
	var regen := 0
	var weight := 0
	for k in 4:
		var piece := VESTMENTS[k]
		var e: Array = expected[k]
		_check(piece.display_name == e[0] and piece.slot == e[1], "%s in its slot" % e[0])
		# Every piece needs its tier's 30 Spirit since the gear tiers (e[2] was before).
		_check(piece.requirement == 30 and piece.tier == 2 and piece.health == e[3] and piece.health_regen_milli == e[4]
			and piece.weight == e[5] and piece.defense == 0, "%s: Spirit, Health, regeneration, weight" % e[0])
		_check(piece.armor_type == ArmorData.ArmorType.VESTMENTS and piece.rarity == ArmorData.Rarity.NORMAL,
			"%s: Vestments, Normal" % e[0])
		_check(CATALOG.armor.has(piece), "%s is in the catalog" % e[0])
		health += piece.health
		regen += piece.health_regen_milli
		weight += piece.weight
	_check(health == 100 and regen == 6000 and weight == 19, "the set: +100 Health and +6 a second for 19 weight")
	# Worn by a dummy with the Spirit for it: the Overhead Lash's full 15, then
	# regeneration brings it back.
	var sim := _sim(LASH, null, 20)
	var dummy := sim.fighters[1]
	dummy.stats.helm = VESTMENTS[0]
	dummy.stats.gloves = VESTMENTS[1]
	dummy.stats.chest = VESTMENTS[2]
	dummy.stats.pants = VESTMENTS[3]
	dummy.stats.spirit = 35
	_check(dummy.max_health() == dummy.rules.max_health(dummy.stats) and dummy.stats.armor_health() > 100,
		"over +100 max Health (grown by its Spirit)")
	dummy.health_milli = dummy.max_health() * 1000
	var events := _run(sim, LASH.heavy_attack.startup + 1, {0: [_input("heavy"), null]})
	var hits := _hits(events, [LASH.heavy_attack.id])
	_check(hits.size() == 1 and hits[0].damage == LASH.attack_damage(LASH.heavy_attack),
		"no defense: the Overhead Lash deals its percent")
	var low := dummy.health_milli
	_run(sim, 60)
	_check(dummy.health_milli - low >= 5000, "about 6 Health a second comes back (%d)" % (dummy.health_milli - low))
