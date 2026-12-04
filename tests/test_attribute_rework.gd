extends SceneTree
## Headless tests for the twelve attributes (docs/content/gear-cuts-spec.md, "Twelve attributes"): every code in the
## table loads as one of the twelve (the same face, the same size), each of the twelve in the sim, and the roll's lean
## toward a piece's cut. Run with:
##   godot --headless --path . --script res://tests/test_attribute_rework.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const CHESTPLATE: ArmorData = preload("res://data/armor/leather/chest.tres")
const HELM: ArmorData = preload("res://data/armor/leather/helm.tres")
const E := AttributeData.Effect
const LIVE: Array[StringName] = [&"power", &"mending", &"swiftness", &"lifesteal", &"breaker", &"surge",
	&"vitality", &"regrowth", &"recall", &"bulwark", &"fleetfoot", &"wellspring"]

var _failures: Array[String] = []


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_every_code_loads()
	_test_weapon_effects()
	_test_haste()
	_test_menace()
	_test_armor_effects()
	_test_lean()
	if _failures.is_empty():
		print("test_attribute_rework: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _code(id: StringName, size: int) -> int:
	for k in TABLE.attributes.size():
		if TABLE.attributes[k].id == id:
			return TABLE.code(k, size)
	return -1


func _with_attributes(item: Resource, ids_sizes: Array) -> Resource:
	var attributes: Array[int] = []
	for pair in ids_sizes:
		attributes.append(_code(pair[0], pair[1]))
	return GearInstance.make(item, 2, attributes)


## The player (weapon `main`, armor `worn`) at 0 and a standing dummy 50 px east.
func _sim(main: WeaponData, worn: Array = []) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	for piece in worn:
		player.set("helm" if piece.slot == ArmorData.Slot.HELM else "chest", piece)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.refill_on_ko = false
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


func _press(sim: CombatSim) -> void:
	var input := SimInput.new()
	input.normal = true
	sim.step([input, SimInput.new()])


func _idle(sim: CombatSim, ticks: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _i in ticks:
		sim.step([SimInput.new(), SimInput.new()])
		events.append_array(sim.events)
	return events


func _vals(id: StringName, want: Array) -> bool:
	var v := TABLE.attribute_of(_code(id, 0)).values
	return v[0] == want[0] and v[1] == want[1] and v[2] == want[2]


func _damage_dealt(sim: CombatSim) -> int:
	var dealt := 0
	_press(sim)
	for e in _idle(sim, 60):
		if e.type == "hit":
			dealt += e.damage
	return dealt


## EVERY code the table holds (a kind retired in any earlier round too) turns into one of the twelve live kinds, of its
## own face (a weapon kind into a weapon one) and at the same size, in one step.
func _test_every_code_loads() -> void:
	var live := {}
	for k in TABLE.attributes.size():
		if TABLE.attributes[k].retired_into == &"":
			live[TABLE.attributes[k].id] = true
	_check(live.size() == 12, "twelve live kinds (%d)" % live.size())
	for id in LIVE:
		_check(live.has(id), "%s is live" % id)
	_check(TABLE.kinds_of_face(AttributeData.Face.WEAPON).size() == 6 and TABLE.kinds_of_face(AttributeData.Face.ARMOR).size() == 6,
		"six weapon and six armor kinds are rolled")
	for code in TABLE.code_count():
		var heir := TABLE.canonical(code)
		var from: AttributeData = TABLE.attributes[TABLE.kind_of(code)]
		var to: AttributeData = TABLE.attributes[TABLE.kind_of(heir)]
		_check(to.retired_into == &"" and live.has(to.id), "%s (code %d) loads as a live kind, not %s" % [from.id, code, to.id])
		_check(to.face == from.face, "%s keeps its face (%s)" % [from.id, to.id])
		_check(TABLE.size_of(heir) == TABLE.size_of(code), "%s keeps its size" % from.id)
		_check(TABLE.canonical(heir) == heir, "%s's heir is final" % from.id)
		_check(TABLE.attribute_of(code) == to, "%s reads as %s" % [from.id, to.id])
	# A saved piece with old kinds loads as their heirs.
	var piece := _with_attributes(HAMMER, [[&"executioner", 2], [&"quickcast", 0]])
	var loaded := GearInstance.from_entry(GearInstance.to_entry(piece), func(_path): return HAMMER)
	_check(loaded != null and loaded.attributes == [_code(&"power", 2), _code(&"swiftness", 0)], "an old piece loads as Power and Haste")


func _test_weapon_effects() -> void:
	# Power: a plain Increase to all damage, attacks and Skills (3 / 6 / 12%).
	var plain := _damage_dealt(_sim(HAMMER))
	for size in 3:
		var pct: int = TABLE.attribute_of(_code(&"power", size)).values[size]
		var more := _damage_dealt(_sim(_with_attributes(HAMMER, [[&"power", size]])))
		_check(plain > 0 and absi(more - plain * (100 + pct) / 100) <= 1, "Power %d%%: %d from %d" % [pct, more, plain])
	_check(_vals(&"power", [3, 6, 12]), "Power is 3 / 6 / 12")
	# Mending: healing 5 / 10 / 20% (a Skill's heal, whatever the weapon's old scope).
	var base_sim := _sim(HAMMER)
	var mend_sim := _sim(_with_attributes(HAMMER, [[&"mending", 2]]))
	var heal := base_sim.skill_heal_milli(base_sim.fighters[0], FIREBALL, 100)
	_check(heal > 0 and mend_sim.skill_heal_milli(mend_sim.fighters[0], FIREBALL, 100) == heal * 120 / 100, "a large Mending Increases healing by 20%")
	_check(_vals(&"mending", [5, 10, 20]), "Mending is 5 / 10 / 20")
	# Leech: heals a share of the damage dealt by attacks and Skills (2 / 4 / 8%).
	var leech := _sim(_with_attributes(HAMMER, [[&"lifesteal", 2]]))
	var none := _sim(HAMMER)
	for s in [leech, none]:
		s.fighters[0].health_milli = 50000
	var dealt := _damage_dealt(leech)
	_damage_dealt(none)
	var healed: int = leech.fighters[0].health_milli - none.fighters[0].health_milli
	_check(dealt > 0 and healed > 0 and absi(healed - dealt * 80) <= 1000, "a large Leech heals 8%% of the damage (%d healed, %d dealt)" % [healed / 1000, dealt])
	_check(TABLE.attribute_of(_code(&"lifesteal", 0)).display_name == "Leech", "Lifesteal is named Leech")
	# Surge: Super gain on a hit (2 / 4 / 8%), as it was.
	var surge := _sim(_with_attributes(HAMMER, [[&"surge", 2]]))
	var plain_surge := _sim(HAMMER)
	for s in [surge, plain_surge]:
		_press(s)
		_idle(s, 40)
	_check(surge.fighters[0].super_milli - plain_surge.fighters[0].super_milli == 8 * CONFIG.super_bar_size * 10, "a large Surge adds 8%% of a bar per hit")


## Haste: attack speed AND cast bars and Special startup / recovery, 3 / 6 / 12%.
func _test_haste() -> void:
	var slow := _sim(HAMMER)
	var fast := _sim(_with_attributes(HAMMER, [[&"swiftness", 2], [&"swiftness", 2], [&"swiftness", 2]]))
	_press(slow)
	_press(fast)
	_idle(slow, 20)
	_idle(fast, 20)
	_check(fast.fighters[0].status != FighterState.Status.ACTION and slow.fighters[0].status == FighterState.Status.ACTION, "Haste plays an attack faster")
	# A Special's startup (its cast bar) runs faster: the played tick moves ahead of a plain fighter's.
	var plain := _sim(HAMMER)
	var hasty := _sim(_with_attributes(HAMMER, [[&"swiftness", 2]]))
	var ahead := 0
	for s in [plain, hasty]:
		var f: FighterState = s.fighters[0]
		f.action = FIREBALL
		f.status = FighterState.Status.ACTION
		f.action_tick = 0
		for _i in 20:
			s._speed_up(f)
	ahead = hasty.fighters[0].action_tick - plain.fighters[0].action_tick
	_check(FIREBALL.startup > 4 and ahead >= 2, "Haste shortens a Special's cast time (%d ticks ahead)" % ahead)


## Menace: more threat and more poise damage (10 / 20 / 40%).
func _test_menace() -> void:
	var plain := _sim(HAMMER)
	var menace := _sim(_with_attributes(HAMMER, [[&"breaker", 2]]))
	for s in [plain, menace]:
		_press(s)
		# Read both at the first hit, before the poise bar drains or a second hit lands.
		for _i in 40:
			if _idle(s, 1).any(func(e): return e.type == "hit"):
				break
	var t_plain: int = plain.fighters[1].threat[0]
	var t_menace: int = menace.fighters[1].threat[0]
	_check(t_plain > 0 and absi(t_menace - t_plain * 140 / 100) <= t_plain / 50, "a large Menace Increases threat by 40%% once (%d vs %d)" % [t_menace, t_plain])
	# Poise: the bar sits 30% of a hit short of full; only the Menace hit (+40%) fills it and stuns.
	var stunned := []
	for s in [_sim(HAMMER), _sim(_with_attributes(HAMMER, [[&"breaker", 2]]))]:
		var hit_poise: int = s.poise_damage_milli(s.fighters[0], HAMMER.light_attack.poise)
		s.fighters[1].poise_milli = s.poise_max_of(s.fighters[1]) * 1000 - hit_poise * 130 / 100
		_press(s)
		_idle(s, 40)
		stunned.append(s.fighters[1].stun_immunity_ticks > 0 or s.fighters[1].status == FighterState.Status.HITSTUN)
	_check(hit_poise_ok(stunned), "a large Menace's extra poise damage fills the bar (%s)" % [stunned])


func hit_poise_ok(stunned: Array) -> bool:
	return not stunned[0] and stunned[1]


func _test_armor_effects() -> void:
	var base := _sim(HAMMER)
	var worn := _sim(HAMMER, [_with_attributes(CHESTPLATE, [[&"recall", 2], [&"vitality", 2]]),
		_with_attributes(HELM, [[&"regrowth", 2], [&"wellspring", 2]])])
	var f := worn.fighters[0]
	var b := base.fighters[0]
	_check(f.max_health() == b.max_health() + 40, "Vitality adds 40 Health")
	_check(f.max_mana() == b.max_mana() + 40, "Mana Font adds 40 Mana")
	_check(f.stats.armor_attribute(E.ADD_HEALTH_REGEN) == 2000, "Regrowth adds 2 Health a second")
	var rules: StatRules = worn.rules
	var plain_refill := rules.mana_regen_milli_per_second(b.stats)
	var well_refill := rules.mana_regen_milli_per_second(f.stats)
	var wanted := (rules.max_mana(f.stats) * 1000 / rules.mana_regen_seconds) * 120 / 100
	_check(plain_refill > 0 and well_refill == wanted and well_refill > plain_refill, "a large Wellspring refills Mana 20%% faster (%d vs %d)" % [well_refill, plain_refill])
	f.health_milli = 10000
	b.health_milli = 10000
	_idle(worn, 60)
	_idle(base, 60)
	_check(f.health_milli - b.health_milli >= 1900, "Regrowth regenerates (%d)" % (f.health_milli - b.health_milli))
	var guard := _with_attributes(CHESTPLATE, [[&"bulwark", 2]])
	_check(guard.defense * 100 > 0 and GearAttributes.sum(guard, E.INCREASE_DEFENSES) == 20, "a large Bulwark is 20%")
	_check(base.move_speed_of(b) + 11 < _sim(HAMMER, [_with_attributes(CHESTPLATE, [[&"fleetfoot", 2]])]).move_speed_of(
		_sim(HAMMER, [_with_attributes(CHESTPLATE, [[&"fleetfoot", 2]])]).fighters[0]), "Fleetfoot (Add 12) speeds walking")


func _count_kinds(item: Resource, cut: StringName, archetype: StringName, stats: FighterStats, ids: Array) -> int:
	var n := 0
	for seed_value in 400:
		for code in ChestRoller._roll_attributes(DungeonRng.new(seed_value + 1), CHEST_CONFIG, item, 2, stats, cut, archetype):
			if ids.has(TABLE.attribute_of(code).id):
				n += 1
	return n


## The roll leans toward the piece's cut (armor) or the cut the wearer wears most (weapons, the class default else);
## the old caster / attacker lean is gone.
func _test_lean() -> void:
	# Armor: a Health cut (Wild, small line) leans toward Vitality and Regrowth, a Guard cut (Wall) toward Bulwark.
	var health_cut := _count_kinds(HELM, &"wild", &"", null, [&"vitality", &"regrowth"])
	var guard_cut := _count_kinds(HELM, &"wall", &"", null, [&"vitality", &"regrowth"])
	_check(health_cut > guard_cut * 130 / 100, "a Health cut rolls Vitality and Regrowth more often (%d vs %d)" % [health_cut, guard_cut])
	var guard_bulwark := _count_kinds(HELM, &"wall", &"", null, [&"bulwark"])
	var health_bulwark := _count_kinds(HELM, &"wild", &"", null, [&"bulwark"])
	_check(guard_bulwark > health_bulwark * 130 / 100, "a Guard cut rolls Bulwark more often (%d vs %d)" % [guard_bulwark, health_bulwark])
	# A Mana cut (Volley's small line) leans toward Mana Font and Wellspring.
	var mana_cut := _count_kinds(HELM, &"volley", &"", null, [&"recall", &"wellspring"])
	var other := _count_kinds(HELM, &"wall", &"", null, [&"recall", &"wellspring"])
	_check(mana_cut > other * 130 / 100, "a Mana cut rolls Mana Font and Wellspring more often (%d vs %d)" % [mana_cut, other])
	# Weapons: with nothing worn, the class default (Barbarian: Reaver, Damage and Haste) leans toward Power and Haste.
	var barb := _count_kinds(HAMMER, &"", &"barbarian", null, [&"power", &"swiftness"])
	var wiz_no_haste := _count_kinds(HAMMER, &"", &"cleric", null, [&"swiftness"])
	var barb_haste := _count_kinds(HAMMER, &"", &"barbarian", null, [&"swiftness"])
	_check(barb_haste > wiz_no_haste * 130 / 100 and barb > 0, "the class default's cut leans a weapon (%d vs %d)" % [barb_haste, wiz_no_haste])
	# Weapons: the cut the character wears most leans (two Wall pieces: Guard and Threat, so Menace).
	var wearer: FighterStats = PLAYER.duplicate()
	var helm: ArmorData = HELM.duplicate()
	var chest: ArmorData = CHESTPLATE.duplicate()
	helm.cut = &"wall"
	chest.cut = &"wall"
	wearer.helm = helm
	wearer.chest = chest
	var menace_worn := _count_kinds(HAMMER, &"", &"barbarian", wearer, [&"breaker"])
	var menace_default := _count_kinds(HAMMER, &"", &"barbarian", null, [&"breaker"])
	_check(menace_worn > menace_default * 130 / 100, "a weapon leans toward the cut worn most (%d vs %d)" % [menace_worn, menace_default])
	# Control and Summons lean toward nothing; the roll is deterministic from the seed.
	var a := ChestRoller._roll_attributes(DungeonRng.new(7), CHEST_CONFIG, HAMMER, 2, null, &"", &"barbarian")
	var b := ChestRoller._roll_attributes(DungeonRng.new(7), CHEST_CONFIG, HAMMER, 2, null, &"", &"barbarian")
	_check(a == b and a.size() == 2, "the same seed rolls the same attributes")
	_check(ChestRoller.lean_lines(HELM, &"trapper", &"", null).has(&"control"), "Control is a line like the others")
	for id in [&"power", &"mending", &"swiftness", &"breaker", &"bulwark", &"vitality", &"regrowth", &"recall", &"wellspring"]:
		_check(not TABLE.attributes[_code(id, 0) / 3].lean_lines.has(&"control") and not TABLE.attributes[_code(id, 0) / 3].lean_lines.has(&"summons"),
			"%s does not lean toward Control or Summons" % id)
