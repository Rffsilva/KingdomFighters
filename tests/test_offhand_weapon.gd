extends SceneTree
## Headless tests for one-handed weapons in the off hand (decided 2026-10-30):
## B parries with the off hand weapon's parry, and it adds 10% of its base
## damage to the wearer's attacks and 10% of its scaling to its Power. Its
## attacks, types and gems stay out of it. Run with:
##   godot --headless --path . --script res://tests/test_offhand_weapon.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const KNIVES: WeaponData = preload("res://data/weapons/kestrel_knives/kestrel_knives.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const GREATMAUL: WeaponData = preload("res://data/weapons/greatmaul/greatmaul.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_which_weapons_may_go_in_the_off_hand,
		test_the_off_hand_weapon_gives_its_parry,
		test_the_off_hand_weapon_adds_a_share_of_its_damage,
		test_the_off_hand_weapon_adds_a_share_of_its_scaling,
		test_the_off_hand_weapon_does_not_attack_but_gives_types,
		test_a_two_handed_main_hand_ignores_it,
		test_a_shield_still_blocks,
		test_a_one_handed_weapon_needs_its_full_requirement_in_the_off_hand,
		test_the_chest_offers_one_handed_weapons_for_the_off_hand,
		test_the_same_weapon_in_both_hands_is_two_pieces,
		test_a_preset_dual_wields,
		test_chest_rolls_give_one_handed_weapons_for_the_off_hand,
		test_a_second_copy_is_offered_for_the_other_hand,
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
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _sim(main: WeaponData, off: WeaponData, strength := 30, dexterity := 30) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = main
	p.off_hand = off
	p.strength = strength
	p.dexterity = dexterity
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(p, Vector2i(0, 0), 0)
	return sim


func test_which_weapons_may_go_in_the_off_hand() -> void:
	_check(HAMMER.can_off_hand(), "a one-handed hammer may")
	_check(KNIVES.can_off_hand(), "knives may")
	_check(WAND.can_off_hand(), "a wand may")
	_check(not GREATMAUL.can_off_hand(), "a two-handed weapon may not")
	_check(not SHIELD.can_off_hand(), "a shield is an off hand already")
	_check(not FISTS.can_off_hand(), "Fists may not")


func test_the_off_hand_weapon_gives_its_parry() -> void:
	var sim := _sim(HAMMER, KNIVES)
	var w := sim.weapon_of(sim.fighters[0])
	_check(w.defense == KNIVES.defense, "B parries with the knives' parry")
	_check(w.light_attack == HAMMER.light_attack, "the Combo is still the hammer's")
	_check(w.unique_action() == HAMMER.unique_action(), "and so is the Unique")
	sim = _sim(HAMMER, null)
	_check(sim.weapon_of(sim.fighters[0]).defense == HAMMER.defense, "alone, the hammer parries")


func test_the_off_hand_weapon_adds_a_share_of_its_damage() -> void:
	var a := HAMMER.light_attack
	var plain := _sim(HAMMER, null)
	var dual := _sim(HAMMER, KNIVES)
	var base := plain.hit_damage_milli(plain.fighters[0], a, true)
	var more := dual.hit_damage_milli(dual.fighters[0], a, true)
	_check(more > base, "the hit is stronger (%d vs %d)" % [more, base])
	var power: int = dual.power(dual.fighters[0])
	var expected := ((HAMMER.attack_damage(a) * 1000) + KNIVES.damage * 1000 * a.damage_percent / 100 * 10 / 100) * (10000 + power) / 10000 * (1000 + dual.rules.attack_damage_bonus_tenths(dual.fighters[0].stats)) / 1000
	_check(absi(more - expected) <= 3, "the base grows by 10%% of the knives' damage (%d, expected %d)" % [more, expected])


func test_the_off_hand_weapon_adds_a_share_of_its_scaling() -> void:
	var plain := _sim(HAMMER, null, 30, 60)
	var dual := _sim(HAMMER, KNIVES, 30, 60)
	var knives_bonus := KNIVES.scaling_bonus(dual.fighters[0].stats, dual.rules)
	_check(knives_bonus > 0, "the knives scale with the wearer's stats")
	_check(dual.power(dual.fighters[0]) == plain.power(plain.fighters[0]) + knives_bonus / 10, "Power grows by 10%% of the knives' bonus")


func test_the_off_hand_weapon_does_not_attack_but_gives_types() -> void:
	var sim := _sim(HAMMER, WAND)
	var f := sim.fighters[0]
	_check(f.stats.held_weapons(null).has(WAND), "it is a held weapon")
	_check(f.stats.attack_weapons(CONFIG.default_weapon) == [HAMMER], "the hammer is the only attacker")
	_check(sim.weapons_of_type(f, ActionData.WeaponClass.MAGIC).has(WAND), "its Magic type opens Magic Skills")
	var twin := _sim(HAMMER, KNIVES)
	_check(not twin.weapons_of_type(twin.fighters[0], ActionData.WeaponClass.MELEE).has(KNIVES), "but a Melee Skill's base is the main hand's when both are Melee")


func test_a_two_handed_main_hand_ignores_it() -> void:
	var sim := _sim(GREATMAUL, KNIVES)
	_check(sim.fighters[0].stats.off_hand_weapon() == null, "no off hand weapon next to a two-hander")
	_check(sim.weapon_of(sim.fighters[0]).defense == GREATMAUL.defense, "the greatmaul parries")


func test_a_shield_still_blocks() -> void:
	var sim := _sim(HAMMER, SHIELD)
	_check(sim.fighters[0].stats.off_hand_weapon() == null, "a shield is no off hand weapon")
	_check(sim.weapon_of(sim.fighters[0]).defense == SHIELD.defense, "it blocks")


func test_a_one_handed_weapon_needs_its_full_requirement_in_the_off_hand() -> void:
	_check(HAMMER.requirement_in(true) == HAMMER.requirement, "all of it in the off hand")
	_check(HAMMER.requirement_in(false) == HAMMER.requirement, "all of it in the main hand")
	_check(SHIELD.requirement_in(true) == SHIELD.requirement, "an off hand item's own requirement is already its half")
	var p: FighterStats = PLAYER.duplicate()
	p.strength = HAMMER.requirement / 2
	_check(not HAMMER.requirements_met(p, true), "half the points do not wield it in the off hand")


func test_the_chest_offers_one_handed_weapons_for_the_off_hand() -> void:
	var chest := load("res://scripts/game/gear_chest.gd")
	_check(HAMMER in chest.choices(1), "the off hand slot lists the hammer")
	_check(SHIELD in chest.choices(1), "and the shield")
	_check(HAMMER in chest.choices(0) and not (SHIELD in chest.choices(0)), "the main hand lists the hammer, not the shield")
	_check(not (GREATMAUL in chest.choices(1)), "no two-handed weapon in the off hand")


func test_the_same_weapon_in_both_hands_is_two_pieces() -> void:
	var a: ArchetypeData = ArchetypeData.new()
	var picked: Array[WeaponData] = [HAMMER, HAMMER]
	_check(a.starting_gear(picked).count(HAMMER) == 2, "a starting loadout of one weapon twice owns two pieces")
	var c := CharacterSheet.new()
	c.start_as(a, picked)
	_check(c.owned.count(HAMMER) == 2, "the new character owns both")
	var gemmed := GearInstance.own(HAMMER)
	c.replace_item(HAMMER, gemmed)
	_check(c.weapons[0] == gemmed and c.weapons[1] == HAMMER, "a change to one copy leaves the other hand's alone")
	# An old save owned one copy for both hands: loading adds the missing one.
	var d := c.to_dict()
	d["owned"] = [HAMMER.resource_path]
	d["weapons"] = [HAMMER.resource_path, HAMMER.resource_path]
	var loaded := CharacterSheet.from_dict(d)
	_check(loaded.owned.count(HAMMER) == 2, "an old save is repaired on load")


func test_a_second_copy_is_offered_for_the_other_hand() -> void:
	var chest := load("res://scripts/game/gear_chest.gd")
	var c := CharacterSheet.new()
	c.archetype = &"assassin"
	c.weapons.assign([KNIVES, null])
	c.owned = [KNIVES]
	_check(not (KNIVES in chest.choices(1, c, [])), "the worn knives are not offered again with no spare")
	_check(KNIVES in chest.choices(1, c, [KNIVES]), "a second copy in the Armory can go in the off hand")
	c.owned = [KNIVES, KNIVES]
	_check(KNIVES in chest.choices(1, c, []), "a second owned copy can go in the off hand")


func test_a_preset_dual_wields() -> void:
	var catalog = load("res://data/training_catalog.tres")
	var found := 0
	for p in catalog.presets:
		var off: WeaponData = p.off_hand
		if off and off.can_off_hand():
			found += 1
			_check(off.requirements_met(p, true), "%s meets its off hand weapon's requirement" % p.display_name)
			_check(p.weapon and not p.weapon.two_handed, "%s has a one-handed main hand" % p.display_name)
	_check(found >= 1, "a preset has a one-handed weapon in the off hand")


func test_chest_rolls_give_one_handed_weapons_for_the_off_hand() -> void:
	var config: ChestConfig = load("res://data/loot/chest_config.tres")
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var chest := load("res://scripts/game/gear_chest.gd")
	var dual := 0
	for s in 300:
		var loot := ChestRoller.roll(config, pool, 4, 30, ChestConfig.Difficulty.EASY, &"assassin", s, 0)
		for piece in loot.gear:
			var w := piece.item as WeaponData
			if w and w.can_off_hand():
				dual += 1
				_check(w in chest.choices(1), "%s can be worn in the off hand" % w.display_name)
				break
	_check(dual > 0, "chests roll weapons that go in the off hand")
