extends SceneTree
## Headless tests for the Cleric preset: its weapons (Penitent's Lash, Sunward
## Seal, Sceptre of the Last Rite), its Skills and the Dawn Vestments. Run with:
##   godot --headless --path . --script res://tests/test_cleric.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const LASH: WeaponData = preload("res://data/weapons/penitent_lash/penitent_lash.tres")
const SCEPTRE: WeaponData = preload("res://data/weapons/last_rite_sceptre/last_rite_sceptre.tres")
const WAR_HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const CLUB: WeaponData = preload("res://data/weapons/club/club.tres")
const HEAL: ActionData = preload("res://data/specials/heal.tres")
const HOLY_PILLAR: ActionData = preload("res://data/specials/holy_pillar.tres")
const LUMEN_SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")
const CHAINS: ActionData = preload("res://data/specials/chains_of_penance.tres")
const VERDICT: ActionData = preload("res://data/supers/heavens_verdict.tres")
const VESTMENTS: Array[ArmorData] = [
	preload("res://data/armor/dawn_vestments/helm.tres"),
	preload("res://data/armor/dawn_vestments/gloves.tres"),
	preload("res://data/armor/dawn_vestments/chest.tres"),
	preload("res://data/armor/dawn_vestments/pants.tres"),
]

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# These tests check each Skill's own numbers: the rule "a cast hits harder the longer it takes"
	# is switched off here and has its own test in test_casts.gd.
	CONFIG.set(&"cast_power_percent_per_second", 0)
	CONFIG.set("stat_rules", StatRules.unboosted())  # these check the Skills' own data
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_cleric_preset_is_a_level_30_spirit_build,
		test_cleric_sets_use_their_skills,
		test_cleric_weapons_stats,
		test_cleric_weapons_full_gatling_is_a_true_combo,
		test_lash_reaches_far,
		test_sceptre_orb_flies,
		test_lumen_shard_flies_its_range,
		test_chains_of_penance_pull_in_and_link,
		test_heavens_verdict_fervor_only_on_contact,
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
	if skill:
		var only: Array[ActionData] = [skill]
		if skill.is_special:
			player.specials = only
		elif skill.super_cost == 1:
			player.supers = only
		else:
			player.supers = [skill]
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
	_check(p.display_name == "Cleric Lash" and p.level == 30, "a level 30 Cleric Lash")
	_check(p.stat_points_spent() == 180, "180 stat points (got %d)" % p.stat_points_spent())
	_check(p.spirit > 0 and p.strength == 0 and p.intelligence == 0 and p.dexterity == 0,
		"Spirit only, no Strength (its Stamina comes from attributes)")
	_check(p.weapon.family_id() == LASH.id, "a Penitent's Lash family weapon")
	_check(p.learned_specials.size() <= 10 and p.learned_supers.size() <= 9,
		"learned 10 Specials and 9 Supers")
	for a in p.learned_specials + p.learned_supers:
		_check(a.requirements_met(p), "meets %s's requirements (%s)" % [a.display_name, a.requirements_text()])
		_check(a.required_class == ActionData.WeaponClass.HOLY, "%s is Holy" % a.display_name)
	_check(p.learned_specials.has(HEAL) and p.learned_specials.has(HOLY_PILLAR), "Heal and Holy Pillar learned")
	_check(p.chest.armor_type == ArmorData.ArmorType.VESTMENTS and p.chest.tier == 4, "wears tier 4 Vestments")
	var rules := CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_check(p.equip_weight() <= rules.carry_capacity(p), "carries its gear")
	# The set's +60%, grown by the preset's Spirit (ArmorData.scaling).
	_check(p.armor_health_percent() > 60 and p.total_defense() == 0 and p.max_barrier() == 0,
		"over +60% Health from the Vestments, no defense or Barrier")


func test_cleric_sets_use_their_skills() -> void:
	var sim := _sim(LASH)
	var f := sim.fighters[0]
	for field in ["weapon", "specials", "supers"]:
		f.stats.set(field, CLERIC.get(field))
	var all := {}
	for set in 1:
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		_check(skills.size() == 3 and not skills.has(null), "set %d: 2 Specials and a Super" % (set + 1))
		for a in skills:
			all[a] = true
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
	_check(all.size() == 3, "3 different Skills")
	_check(CLERIC.supers == [VERDICT], "Heaven's Verdict, the old Ultimate, is its Super")


# --- Weapons ---

func test_cleric_weapons_stats() -> void:
	var holy: Array[int] = [ActionData.WeaponClass.HOLY]
	for entry in [[LASH, 11, 503, 2, false], [SCEPTRE, 21, 419, 5, true]]:
		var w: WeaponData = entry[0]
		_check(CATALOG.weapons.has(w), "%s is in the catalog" % w.display_name)
		_check(w.types() == holy, "%s is Holy only" % w.display_name)
		_check(w.damage == entry[1], "%s base damage %d" % [w.display_name, entry[1]])
		_check(w.scaling.spirit == entry[2], "%s Holy: Spirit %d" % [w.display_name, entry[2]])
		_check(w.two_handed == entry[4], "%s weight and hands" % w.display_name)
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		for k in 2:
			_check(moves[k].damage_percent < moves[k + 1].damage_percent,
				"%s hits softer than %s" % [moves[k].display_name, moves[k + 1].display_name])
		_check(w.defense == null, "%s: no block of its own" % w.display_name)
	# The Seal is an off hand: its weight is the strength of its block, not a damage scaling.
	_check(LASH.scaling.spirit > SCEPTRE.scaling.spirit, "the Lash scales above the two-handed Sceptre")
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
	for w in [LASH, SCEPTRE]:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack]
		_check(moves[0].hitstun >= moves[1].startup + 2 and moves[1].hitstun >= moves[2].startup + 2,
			"%s: hitstun covers the next SF + 2" % w.display_name)
		_true_combo(w, null, w.display_name)






func test_lash_reaches_far() -> void:
	var light := LASH.light_attack
	for pair in [[light.reach, true], [light.reach + 20, false]]:
		var sim := _sim(LASH, null, pair[0])
		var events := _run(sim, light.startup + light.active, {0: [_input("light"), null]})
		_check((_hits(events, [light.id]).size() == 1) == pair[1], "Lash Crack at %d px: %s" % [pair[0], pair[1]])
	var heavy := LASH.heavy_attack
	_check(heavy.reach == light.reach and heavy.reach == LASH.medium_attack.reach, "the three hits share one hitbox")
	var sim := _sim(LASH, null, heavy.reach - 2)
	var events := _run(sim, heavy.startup + heavy.active, {0: [_input("heavy"), null]})
	_check(_hits(events, [heavy.id]).size() == 1, "the Overhead Lash hits %d px away" % (heavy.reach - 2))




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
		var sim := _sim(LASH, null, pair[0], LUMEN_SHARD)
		var events := _use(sim, LUMEN_SHARD, 90 + LUMEN_SHARD.startup)
		_check((_hits(events, [LUMEN_SHARD.id]).size() == 1) == pair[1], "Lumen Shard at %d px: %s"
			% [pair[0], pair[1]])


func test_chains_of_penance_pull_in_and_link() -> void:
	var sim := _sim(LASH, null, 150, CHAINS)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var start_gap := sim.gap_px(player, dummy)
	var events: Array[Dictionary] = []
	var hit_tick := -1
	for _i in 60 + CHAINS.startup:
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


func test_heavens_verdict_fervor_only_on_contact() -> void:
	var sim := _sim(LASH, null, 100, VERDICT)
	var player := sim.fighters[0]
	var events := _use(sim, VERDICT, 70)
	var hits := _hits(events, [VERDICT.id])
	_check(hits.size() == 6, "the column strikes 6 times (got %d)" % hits.size())
	_check(_total(hits) == 6 * (VERDICT.damage + LASH.spell_power), "%d damage at 0 stats, with the Lash's Spell power (got %d)" % [6 * (VERDICT.damage + LASH.spell_power), _total(hits)])
	_check(player.buff == VERDICT.contact_buff, "Zealous Fervor on contact")
	_check(player.buff.action_speed_percent == 120 and player.buff.hit_bonus_damage == 3,
		"attacks 20% faster, +3 damage a hit")
	var miss := _sim(LASH, null, 400, VERDICT)
	_use(miss, VERDICT, 70)
	_check(miss.fighters[0].buff == null, "no Fervor on a whiff")


# --- Armor ---

func test_dawn_vestments_stats() -> void:
	# Name, slot, Spirit requirement, Percent Health, weight.
	var expected := [["Mitre of the Dawn", ArmorData.Slot.HELM, 18, 6, 3],
		["Votive Gloves", ArmorData.Slot.GLOVES, 12, 3, 2],
		["Chasuble of the Dawn", ArmorData.Slot.CHEST, 42, 12, 8],
		["Hallowed Cassock", ArmorData.Slot.PANTS, 30, 9, 6]]
	var health := 0
	var weight := 0
	for k in 4:
		var piece := VESTMENTS[k]
		var e: Array = expected[k]
		_check(piece.display_name == e[0] and piece.slot == e[1], "%s in its slot" % e[0])
		# Every piece needs its tier's 30 Spirit since the gear tiers (e[2] was before).
		_check(piece.requirement == 30 and piece.tier == 2 and piece.health_percent == e[3] and piece.weight == e[4]
			 and piece.defense == 0, "%s: Spirit, Health, weight" % e[0])
		_check(piece.armor_type == ArmorData.ArmorType.VESTMENTS and piece.rarity == ArmorData.Rarity.NORMAL,
			"%s: Vestments, Normal" % e[0])
		_check(CATALOG.armor.has(piece), "%s is in the catalog" % e[0])
		health += piece.health_percent
		weight += piece.weight
	_check(health == 30 and weight == 19, "the set: +30% Health for 19 weight")
	# Worn by a dummy with the Spirit for it: the Overhead Lash's full 15.
	var sim := _sim(LASH, null, 20)
	var dummy := sim.fighters[1]
	dummy.stats.helm = VESTMENTS[0]
	dummy.stats.gloves = VESTMENTS[1]
	dummy.stats.chest = VESTMENTS[2]
	dummy.stats.pants = VESTMENTS[3]
	dummy.stats.spirit = 35
	_check(dummy.max_health() == dummy.rules.max_health(dummy.stats) and dummy.stats.armor_health_percent() > 30 and dummy.max_health() > dummy.stats.max_health,
		"over +30% max Health (grown by its Spirit)")
	dummy.health_milli = dummy.max_health() * 1000
	var events := _run(sim, LASH.heavy_attack.startup + 1, {0: [_input("heavy"), null]})
	var hits := _hits(events, [LASH.heavy_attack.id])
	_check(hits.size() == 1 and hits[0].damage == LASH.attack_damage(LASH.heavy_attack),
		"no defense: the Overhead Lash deals its percent")
	var low := dummy.health_milli
	dummy.stats.health_regen = true
	_run(sim, 60)
	_check(dummy.health_milli - low >= dummy.max_health() * 9, "1%% of max Health a second comes back (%d)" % (dummy.health_milli - low))
