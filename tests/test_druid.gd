extends SceneTree
## Headless tests for the Druid preset: its weapons (Thornroot Cudgel,
## Elderthorn Spear), its Skills and its Barkhide armor. Run with:
##   godot --headless --path . --script res://tests/test_druid.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const DRUID: FighterStats = preload("res://data/presets/druid_elderthorn_spear.tres")
const CLUB: WeaponData = preload("res://data/weapons/thornroot_cudgel/crooked_branch.tres")
const SPEAR: WeaponData = preload("res://data/weapons/elderthorn_spear/sharpened_branch.tres")
const CUDGEL: WeaponData = preload("res://data/weapons/thornroot_cudgel/thornroot_cudgel.tres")
const ELDERTHORN: WeaponData = preload("res://data/weapons/elderthorn_spear/elderthorn_spear.tres")
const ROOTS: ActionData = preload("res://data/specials/entangling_roots.tres")
const POUNCE: ActionData = preload("res://data/specials/feral_pounce.tres")
const PRIMAL_HUNT: ActionData = preload("res://data/supers/primal_hunt.tres")
const CROWN: ArmorData = preload("res://data/armor/barkhide/antler_crown.tres")
const GLOVES: ArmorData = preload("res://data/armor/barkhide/rootbound_gloves.tres")
const HAUBERK: ArmorData = preload("res://data/armor/barkhide/barkhide_hauberk.tres")
const LEGGINGS: ArmorData = preload("res://data/armor/barkhide/mossweave_leggings.tres")

var _failures: Array[String] = []
var _current := ""


const TEST_KIT := {
	"weapon": CUDGEL, "specials": [null, preload("res://data/specials/entangling_roots.tres"), null],
	"supers": [null, null],
	"ultimate": null,
}

## The second fixture loadout (the kits that used to be weapon set 2).
const TEST_KIT_2 := {
	"weapon": ELDERTHORN,
	"specials": [preload("res://data/specials/feral_pounce.tres"), null, null],
	"supers": [null, null],
	"ultimate": preload("res://data/supers/primal_hunt.tres"),
}


func _init() -> void:
	# These tests check each Skill's own numbers: the rule "a cast hits harder the longer it takes"
	# is switched off here and has its own test in test_casts.gd.
	CONFIG.set(&"cast_power_percent_per_second", 0)
	CONFIG.set("stat_rules", StatRules.unboosted())  # these check the Skills' own data
	PoiseLegacy.apply(CONFIG)
	var tests: Array[Callable] = [
		test_druid_sets_use_their_own_skills,
		test_druid_weapons_are_melee_and_magic_hybrids,
		test_druid_weapons_full_gatling_is_a_true_combo,
		test_feral_pounce_leaps_in_and_stops_on_contact,
		test_primal_hunt_dashes_in_and_a_heavy_follows,
		test_barkhide_set_gives_defense_and_barrier,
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


## Damage dealt by status effects (the poison) in these events.
func _dot(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage
	return total


func _lost(f: FighterState) -> int:
	return f.max_health() - f.health()


func _druid_sim(set: int, gap: int) -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var player: FighterStats = PLAYER.duplicate()
	for field in ["weapon", "specials", "supers",
			"dodge"]:
		player.set(field, DRUID.get(field))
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
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var d := player.body_radius + dummy.body_radius + absi(gap)
	sim.add_fighter(dummy, Vector2i(d if gap >= 0 else -d, 0), 4 if gap >= 0 else 0)
	var f := sim.fighters[0]
	f.super_milli = sim.super_max_milli(f)
	return sim


func test_druid_sets_use_their_own_skills() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(DRUID, Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	for set in 1:
		var skills: Array[ActionData] = []
		skills.append_array(f.specials())
		skills.append_array(f.supers())
		_check(skills.size() == 3 and not skills.has(null), "set %d: 2 Specials and a Super" % (set + 1))
		for a in skills:
			_check(sim.has_class_for(f, a), "set %d can use %s" % [set + 1, a.display_name])
			_check(a.required_class in [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.MAGIC,
				ActionData.WeaponClass.NONE], "%s is a Druid type (Melee, Magic or Neutral)" % a.display_name)


# --- Weapons ---

func test_druid_weapons_are_melee_and_magic_hybrids() -> void:
	for entry in [[CUDGEL, CLUB, 16, 5, false, 364], [ELDERTHORN, SPEAR, 16, 6, true, 303]]:
		var w: WeaponData = entry[0]
		var family: WeaponData = entry[1]
		_check(w.types() == [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.MAGIC],
			"%s is Melee and Magic" % w.display_name)
		_check(w.damage == entry[2] and w.two_handed == entry[4],
			"%s: base damage %d, weight %d" % [w.display_name, entry[2], entry[3]])
		for sc in [w.scaling]:
			_check(sc.strength == entry[5] and sc.intelligence == entry[5] and sc.dexterity == 0 and sc.spirit == 0,
				"%s scales %d / %d with Strength and Intelligence" % [w.display_name, entry[5], entry[5]])
		_check(w.light_attack == family.light_attack and w.medium_attack == family.medium_attack
			and w.heavy_attack == family.heavy_attack and (w.defense == family.defense or w.shield),
			"%s shares the %s's move set" % [w.display_name, family.display_name])
	_check(CUDGEL.attack_damage(CUDGEL.light_attack) == 12, "a cudgel light deals 12 at 0 stats")
	_check(ELDERTHORN.attack_damage(ELDERTHORN.heavy_attack) == 30, "a spear heavy deals 28 at 0 stats")


## Light, medium, heavy (RB pressed again continues the chain): the dummy
## never leaves hitstun. On the cudgels the medium comes from the off hand
## (the same cudgel).
func test_druid_weapons_full_gatling_is_a_true_combo() -> void:
	for set in 1:
		var sim := _druid_sim(set, 10)
		var f := sim.fighters[0]
		var dummy := sim.fighters[1]
		var w: WeaponData = [CUDGEL, ELDERTHORN][set]
		var light := w.light_attack
		var medium := w.medium_attack
		var heavy := w.heavy_attack
		var light_hit := light.startup
		var medium_hit := light_hit + light.hitstop + medium.startup
		var schedule := {
			0: [_input("light"), null],
			light_hit + 1: [_input("light"), null],
			medium_hit + 1: [_input("light"), null],
		}
		var total := w.attack_damage(light) + w.attack_damage(medium) + w.attack_damage(heavy)
		var escaped := false
		for _i in 120:
			_run(sim, 1, schedule)
			if _lost(dummy) == total:
				break
			if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
				escaped = true
		_check(f.main_hand() == w, "%s in hand" % w.display_name)
		_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % w.display_name)
		_check(_lost(dummy) == total, "%s: all three attacks hit (%d of %d)" % [w.display_name, _lost(dummy), total])


func test_feral_pounce_leaps_in_and_stops_on_contact() -> void:
	var sim := _druid_sim(1, 90)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, POUNCE.total_frames() + 20, {0: [_input("x"), null]})
	_check(_lost(dummy) == ELDERTHORN.attack_damage(POUNCE), "the pounce lands from 90 px for %d"
		% ELDERTHORN.attack_damage(POUNCE))
	_check(player.pos.x < POUNCE.move_distance * CombatSim.UNITS_PER_PX, "and stops on contact")
	var whiff := _druid_sim(1, 400)
	_run(whiff, POUNCE.total_frames() + 2, {0: [_input("x"), null]})
	_check(whiff.fighters[0].pos.x == POUNCE.move_distance * CombatSim.UNITS_PER_PX,
		"a whiff leaps the full %d px" % POUNCE.move_distance)


func test_primal_hunt_dashes_in_and_a_heavy_follows() -> void:
	var sim := _druid_sim(1, 150)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var caught := false
	var escaped := false
	var heavy_pressed := false
	var most := 0
	for _i in 150:
		var schedule := {0: [_input("ult"), null]}
		if (caught and not heavy_pressed and player.action == PRIMAL_HUNT
				and player.action_tick == PRIMAL_HUNT.total_frames() - 1):
			schedule[sim.tick] = [_input("heavy"), null]
			heavy_pressed = true
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
		if dummy.status == FighterState.Status.HITSTUN:
			caught = true
		elif caught and most < 2:
			escaped = true
	_check(caught, "the hunt caught the target 150 px away")
	_check(player.buff == PRIMAL_HUNT.contact_buff, "Alpha's Fury on contact")
	_check(not escaped and most >= 2, "hunt, spear heavy: a 2-hit combo (got %d)" % most)
	var whiff := _druid_sim(1, 600)
	_run(whiff, PRIMAL_HUNT.total_frames() + 2, {0: [_input("ult"), null]})
	_check(whiff.fighters[0].buff == null, "no Alpha's Fury on a whiff")


# --- Armor ---

func test_barkhide_set_gives_defense_and_barrier() -> void:
	var barkhide := ArmorData.ArmorType.BARKHIDE
	var expect := [[CROWN, ArmorData.Slot.HELM, barkhide, 18, 3, 15, 6],
		[GLOVES, ArmorData.Slot.GLOVES, barkhide, 12, 2, 10, 1],
		[HAUBERK, ArmorData.Slot.CHEST, barkhide, 42, 6, 30, 12],
		[LEGGINGS, ArmorData.Slot.PANTS, barkhide, 36, 4, 25, 4]]
	for e in expect:
		var piece: ArmorData = e[0]
		# Every piece needs its tier's 15 Str / 15 Int since the gear tiers (e[3] was before).
		_check(piece.slot == e[1] and piece.armor_type == e[2] and piece.requirement == 15 and piece.tier == 2
			and piece.defense == e[4] and piece.barrier == e[5] and piece.weight == e[6]
			and piece.rarity == ArmorData.Rarity.NORMAL, "%s stats" % piece.display_name)
		_check(DRUID.meets_requirement(piece), "the Druid meets %s's requirement" % piece.display_name)
		_check(CATALOG.armor.has(piece), "%s is in the catalog" % piece.display_name)
	# Every piece gives both.
	# The set's 15 and 80, grown by the Druid's stats (ArmorData.scaling).
	_check(DRUID.total_defense() >= 15, "15 defense or more (got %d)" % DRUID.total_defense())
	_check(DRUID.max_barrier() > 80, "over 80 Barrier (got %d)" % DRUID.max_barrier())
	var half: FighterStats = DRUID.duplicate()
	half.intelligence = 0
	_check(half.total_defense() == 0 and half.max_barrier() == 0,
		"with Strength alone the hybrid pieces give nothing (both stats needed)")
	# A strike lands softer on the Druid's bark: × 50 / (50 + 15).
	var sim := _druid_sim(0, 10)
	var player := sim.fighters[0]
	player.stats.helm = CROWN
	player.stats.chest = HAUBERK
	player.stats.strength = 50
	player.stats.intelligence = 50
	var strike := DUMMY.weapon.light_attack
	# Health before the hit: the pieces' cut (Wild: a little max Health) was put on after the spawn.
	var before := player.health()
	_run(sim, strike.startup + 2, {0: [null, _input("light", 4)]})
	var raw := DUMMY.weapon.attack_damage(strike)
	var lost := before - player.health()
	_check(lost > 0 and lost < raw, "armor cuts the hit (%d of %d)" % [lost, raw])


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
