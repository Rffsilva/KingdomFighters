extends SceneTree
## Headless tests for the view of the weapon step (docs/content/weapon-step-spec.md, bundle B): a weapon that is
## too heavy is locked like armor ("Too heavy: N of M", hidden by the Wearable only switch), Equip best keeps a
## carryable set and prefers the weapon, the Spell power sentence, the compare card's Spell power and weight rows,
## the Character panel's weight line. Run with:
##   godot --headless --path . --script res://tests/test_weapon_weight_menus.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")
const TEST_ROSTER := "user://test_weapon_weight_roster.json"
const TEST_ACCOUNT := "user://test_weapon_weight_account.json"

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_weapon_is_locked_when_too_heavy,
		test_equip_best_prefers_the_weapon_and_fits,
		test_equip_best_makes_room_by_taking_armor_off,
		test_spell_power_sentence,
		test_compare_numbers,
		test_character_weight_row,
	]
	for t in tests:
		_current = t.get_method()
		await t.call()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
	if _failures.is_empty():
		print("test_weapon_weight_menus: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## The pool's weapon of `archetype` at `tier` (the first, or the first whose name has `name_part`).
func _weapon(archetype: StringName, tier: int, name_part := "") -> WeaponData:
	for w in POOL.entry_of(archetype).weapons:
		if w.tier == tier and (name_part == "" or name_part in w.display_name.to_lower()):
			return w
	return null


func _armor(archetype: StringName, tier: int, slot: int) -> ArmorData:
	for p in POOL.entry_of(archetype).armor:
		if p.tier == tier and p.slot == slot:
			return p
	return null


## A Barbarian of every school stat 100 in its starting kit, with an Armory menu open on it. The menu's rules have
## a base capacity that gives exactly `capacity_over` more than the weapon and armor it wears.
func _open_menu(capacity_over: int) -> Control:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Heavy"
	c.start_as(BARBARIAN)
	for i in 4:
		c.stats[i] = 100
	roster.slots[0] = c
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var menu: Control = preload("res://scripts/game/gear_chest.gd").new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	var rules: StatRules = (CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()).duplicate()
	rules.base_carry_capacity += GearBest.carried(c) + capacity_over - rules.carry_capacity(c.fighter_stats())
	menu.rules = rules
	menu.account.pieces.clear()
	return menu


func test_weapon_is_locked_when_too_heavy() -> void:
	var menu := await _open_menu(0)
	var c: CharacterSheet = menu.sheet
	var heavy := _weapon(&"barbarian", 4)
	_check(heavy.weight > c.weapons[0].weight, "the tier 4 weapon weighs more than the worn one")
	var cap: int = menu.rules.carry_capacity(c.fighter_stats())
	_check(GearBest.carried(c) == cap, "set up: carrying exactly the capacity (%d of %d)" % [GearBest.carried(c), cap])
	_check(not menu.fits_slot(0, heavy), "a heavier weapon does not fit")
	_check(menu.fits_slot(0, c.weapons[0]) and menu.fits_slot(0, null), "the worn weapon and bare hands always do")
	var want := "Too heavy: %d of %d" % [cap + heavy.weight - c.weapons[0].weight, cap]
	_check(menu.lock_reason(0, heavy) == want, "the card says '%s' (got '%s')" % [want, menu.lock_reason(0, heavy)])
	_check(not menu.equip(0, heavy) and c.weapons[0] != heavy, "equip refuses it")
	# Armor off makes room, as for armor.
	menu.equip(1, null)
	_check(GearBest.carried(c) < cap, "armor off lowers the load")
	_check(menu.fits_slot(0, heavy) == (GearBest.weight_with_weapon(c, heavy) <= cap), "the room armor leaves counts")
	menu.queue_free()


func test_equip_best_prefers_the_weapon_and_fits() -> void:
	var t4 := _weapon(&"barbarian", 4)
	var menu := await _open_menu(0)
	var c: CharacterSheet = menu.sheet
	var gap: int = t4.weight - c.weapons[0].weight
	# Room for the heavier weapon and no more: a tier 4 chest in the Armory must lose to the weapon.
	menu.rules.base_carry_capacity += gap
	var chest_new := _armor(&"barbarian", 4, ArmorData.Slot.CHEST)
	menu.account.pieces.append(LootItem.new(t4, 0, &"barbarian"))
	menu.account.pieces.append(LootItem.new(chest_new, 0, &"barbarian"))
	var cap: int = menu.rules.carry_capacity(c.fighter_stats())
	_check(GearBest.carried(c) + gap == cap, "set up: room for the weapon only (%d + %d vs %d)" % [GearBest.carried(c), gap, cap])
	var changed: int = menu.equip_best()
	_check(c.weapons[0].tier == 4, "Equip best took the tier 4 weapon")
	_check(GearBest.carried(c) <= cap, "and the set is carryable (%d of %d)" % [GearBest.carried(c), cap])
	_check(c.armor[ArmorData.Slot.CHEST].tier < 4, "the armor did not take the weapon's room")
	_check(changed >= 1, "it reports the change")
	menu.queue_free()


func test_equip_best_makes_room_by_taking_armor_off() -> void:
	var t4 := _weapon(&"barbarian", 4)
	var menu := await _open_menu(0)
	var c: CharacterSheet = menu.sheet
	# Capacity: the tier 4 weapon fits alone but not with the armor worn.
	var armor_weight := CharacterSheet.armor_weight(c.armor)
	menu.rules.base_carry_capacity += (t4.weight + armor_weight - 3) - menu.rules.carry_capacity(c.fighter_stats())
	var cap: int = menu.rules.carry_capacity(c.fighter_stats())
	menu.account.pieces.append(LootItem.new(t4, 0, &"barbarian"))
	_check(t4.weight <= cap and t4.weight + armor_weight > cap, "set up: the weapon fits alone, not with the armor")
	menu.equip_best()
	_check(c.weapons[0].tier == 4, "the higher tier weapon is kept over armor")
	_check(GearBest.carried(c) <= cap, "the set fits (%d of %d)" % [GearBest.carried(c), cap])
	_check(c.armor.any(func(p): return p != null), "some armor is still worn")
	menu.queue_free()


func test_spell_power_sentence() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var staff := _weapon(&"wizard", 2)
	var percent := (rules.spell_power_permille(staff.spell_power, 100) - 1000) / 10
	var want := "Spell power %d: your Spells, Incantations and heals are %d%% stronger" % [staff.spell_power, percent]
	_check(WeaponReadout.spell_power_text(staff, rules) == want, "the sentence: %s" % WeaponReadout.spell_power_text(staff, rules))
	_check(staff.spell_power == 20 and percent == 30, "a tier 2 caster weapon: Spell power 20 is 30%% stronger (%d, %d)" % [staff.spell_power, percent])
	_check(WeaponReadout.text(staff, null, rules).contains(want), "the readout carries it")
	_check(WeaponReadout.text(staff, null, rules).contains("Weight %d" % staff.weight), "and the weight")
	var flail := _weapon(&"crusader", 2, "flail")
	_check(flail != null and flail.spell_power > 0 and WeaponReadout.scaling_text(flail, rules).contains("heals are"), "a Flail's readout has the sentence too")
	var axe := _weapon(&"barbarian", 2)
	_check(not WeaponReadout.text(axe, null, rules).contains("Spell power"), "a Barbarian weapon has no Spell power line")
	var card := CompareCard.new()
	card.show_plain(staff, FighterStats.new(), "", false, rules)
	_check(card.sentence_text() == want, "the weapon card shows the sentence")
	card.show_plain(axe, FighterStats.new(), "", false, rules)
	_check(card.sentence_text() == "", "and none for a weapon without Spell power")
	card.free()


func test_compare_numbers() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var worn := _weapon(&"wizard", 1)
	var item := _weapon(&"wizard", 3)
	var s := FighterStats.new()
	s.weapon = worn
	var after := s.duplicate()
	after.weapon = item
	var card := CompareCard.new()
	card.show_gear(item, worn, s, after, "A: wear", false, rules)
	var sp := _row(card, "spell_power")
	_check(not sp.is_empty() and sp.old_value == worn.spell_power and sp.new_value == item.spell_power and sp.better == 1,
		"more Spell power is green: %s" % sp)
	var w := _row(card, "weight")
	_check(not w.is_empty() and w.old_value == worn.weight and w.new_value == item.weight and w.better == -1, "a heavier weapon is red: %s" % w)
	var total := _row(card, "total_weight")
	_check(not total.is_empty() and total.old_value == s.equip_weight() and total.new_value == after.equip_weight(), "the total counts the weapon: %s" % total)
	var back := CompareCard.new()
	back.show_gear(worn, item, after, s, "A: wear", false, rules)
	_check(_row(back, "weight").better == 1 and _row(back, "spell_power").better == -1, "lighter is green, less Spell power red")
	card.free()
	back.free()


func _row(card: CompareCard, key: String) -> Dictionary:
	for r in card.rows():
		if r.key == key:
			return r
	return {}


func test_character_weight_row() -> void:
	var p: FighterStats = preload("res://data/fighters/player.tres").duplicate()
	p.weapon = _weapon(&"barbarian", 3)
	p.helm = _armor(&"barbarian", 1, ArmorData.Slot.HELM)
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var rows := CharacterStats.rows(p, rules, CONFIG)
	var found := false
	for r in rows:
		if r.label == "Weight carried":
			found = true
			_check(r.value == p.weapon.weight + p.helm.weight, "the line counts the weapon (%d)" % r.value)
	_check(found, "the Character panel has a weight line")
