extends SceneTree
## Headless tests for upgrade levels +1 to +12 and the jewels (docs/design/
## equipment-and-loot.md, Gear tiers, rarity and upgrade level): the table, the
## upgrade's odds, costs, failures and extra jewels, the +5% a level on
## weapons, Skills, heals and armor, saving, and the Celestial Blacksmith.
## Run with:
##   godot --headless --path . --script res://tests/test_gear_levels.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")
const STAFF: WeaponData = preload("res://data/weapons/staff/staff.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const ANKLE_HOOK: ActionData = preload("res://data/specials/skull_cracker.tres")
const HEAL: ActionData = preload("res://data/specials/heal.tres")
const CHESTPLATE: ArmorData = preload("res://data/armor/leather/chest.tres")
const POWER := ChestLoot.Jewel.POWER
const CHANCE := ChestLoot.Jewel.CHANCE
const CHAOS := ChestLoot.Jewel.CHAOS
const R := GearUpgrade.Result
const Blacksmith := preload("res://scripts/game/celestial_blacksmith.gd")
const TEST_ROSTER := "user://test_gear_levels_roster.json"
const TEST_ACCOUNT := "user://test_gear_levels_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_table()
	_test_power_steps()
	_test_chance_steps()
	_test_chaos_steps()
	_test_weapon_damage()
	_test_armor_values()
	_test_saving()
	_test_blacksmith.call_deferred()


func _finish() -> void:
	if _failures.is_empty():
		print("test_gear_levels: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _leveled(item: Resource, level: int) -> Resource:
	return GearInstance.make(item, 0, [], level)


func _chest(power := 0, chance := 0, chaos := 0) -> AccountChest:
	var chest := AccountChest.new()
	chest.jewels = [power, chance, chaos, 0, 0]
	return chest


func _test_table() -> void:
	_check(JEWELS.level_percent(0) == 100 and JEWELS.level_percent(1) == 105 and JEWELS.level_percent(12) == 160,
		"+1 is 105%, +12 is 160%")
	for level in 5:
		_check(JEWELS.jewel_for(level) == POWER and JEWELS.chance(level) == 100, "+%d takes Power, 100%%" % (level + 1))
	for level in range(5, 9):
		_check(JEWELS.jewel_for(level) == CHANCE and JEWELS.chance(level) == 75, "+%d takes Chance, 75%%" % (level + 1))
		_check(JEWELS.failed_level(level) == mini(level, 6), "a failed +%d leaves +%d" % [level + 1, mini(level, 6)])
	for level in range(9, 12):
		_check(JEWELS.jewel_for(level) == CHAOS and JEWELS.chance(level) == 50, "+%d takes Chaos, 50%%" % (level + 1))
		_check(JEWELS.failed_level(level) == -1, "a failed +%d destroys the piece" % (level + 1))
	_check(JEWELS.jewel_for(12) == -1 and JEWELS.chance(12) == 0, "nothing past +12")
	_check(not JEWELS.takes_extras(8) and JEWELS.takes_extras(9), "extra jewels only from the step to +10")
	_check(JEWELS.chance(9, [0, 2, 1]) == 70, "extras: 2 Chance and 1 Chaos add 20%")
	_check(JEWELS.chance(9, [50, 0, 0]) == 75 and JEWELS.chance(11, [0, 0, 9]) == 75, "extras raise the chance to 75% at most")
	_check(JEWELS.chance(6, [0, 5, 5]) == 75, "extras do nothing before +10")


func _test_power_steps() -> void:
	var chest := _chest(5)
	var forge := GearUpgrade.new(JEWELS, chest)
	var piece: WeaponData = _leveled(HAMMER, 0)
	piece = GearInstance.own(HAMMER)
	_check(piece != HAMMER and GearInstance.is_instance(piece), "own() always makes a copy")
	for k in 5:
		_check(forge.upgrade(piece, [], 99) == R.UPGRADED, "Power always works (+%d)" % (k + 1))
	_check(piece.gear_level == 5 and chest.jewels == [0, 0, 0, 0, 0], "five Jewels of Power: +5")
	_check(forge.can_upgrade(piece) == R.NO_JEWEL, "+6 needs a Jewel of Chance")
	_check(HAMMER.gear_level == 0, "the shared data piece stays +0")


func _test_chance_steps() -> void:
	var chest := _chest(0, 5)
	var forge := GearUpgrade.new(JEWELS, chest)
	var piece: WeaponData = _leveled(HAMMER, 5)
	_check(forge.upgrade(piece, [], 75) == R.FAILED and piece.gear_level == 5, "a failed +6 stays +5")
	_check(chest.jewels[CHANCE] == 4, "a failure still takes the jewel")
	_check(forge.upgrade(piece, [], 74) == R.UPGRADED and piece.gear_level == 6, "a roll under 75 makes +6")
	forge.upgrade(piece, [], 0)
	forge.upgrade(piece, [], 0)
	_check(piece.gear_level == 8, "+8")
	_check(forge.upgrade(piece, [], 90) == R.FAILED and piece.gear_level == 6, "a failed +9 goes back to +6")
	_check(forge.upgrade(piece, [1, 0, 0], 0) == R.NO_JEWEL, "out of Jewels of Chance")


func _test_chaos_steps() -> void:
	var chest := _chest(10, 3, 3)
	var forge := GearUpgrade.new(JEWELS, chest)
	var piece: WeaponData = GearInstance.make(HAMMER, 2, [1, 2], 9)
	_check(forge.cost(piece, [5, 1, 0]) == [5, 1, 1], "a try takes its Chaos jewel and the extras")
	_check(forge.can_upgrade(piece, [11, 0, 0]) == R.NO_EXTRA, "extras must be in the pouch")
	_check(forge.chance(piece, [5, 1, 0]) == 65, "5 Power and 1 Chance raise 50% to 65%")
	_check(forge.upgrade(piece, [5, 1, 0], 64) == R.UPGRADED and piece.gear_level == 10, "+10")
	_check(chest.jewels == [5, 2, 2, 0, 0], "the jewels are spent")
	_check(forge.upgrade(piece, [], 50) == R.DESTROYED and piece.gems.is_empty(), "a failed Chaos destroys it")
	var top: WeaponData = _leveled(HAMMER, 12)
	_check(forge.can_upgrade(top) == R.MAXED, "+12 is the top")
	# Insurance (2026-11-11): gold keeps the piece when a Chaos try fails.
	var tier: int = HAMMER.tier
	_check(JEWELS.insurance_gold(9, tier) == 1250 * tier and JEWELS.insurance_gold(11, tier) == 3750 * tier, "insurance: 1250 gold a tier, times 1, 2 and 3 for +10, +11 and +12")
	_check(JEWELS.insurance_gold(5, tier) == 0 and JEWELS.insurance_gold(12, tier) == 0, "a step that can't destroy the piece has no insurance")
	var rich := _chest(0, 0, 3)
	var safe := GearUpgrade.new(JEWELS, rich)
	var kept: WeaponData = GearInstance.make(HAMMER, 2, [1, 2], 9)
	_check(safe.insurance_cost(kept) == 1250 * tier, "the piece's tier sets the price")
	_check(safe.can_upgrade(kept, [], true) == R.NO_GOLD and safe.can_upgrade(kept) == R.OK, "no gold, no insurance; the bare try is still open")
	rich.gold = 1250 * tier * 2 + 7
	_check(safe.upgrade(kept, [], 99, true) == R.SAVED and kept.gear_level == 9 and kept.gems == [1, 2], "an insured failure keeps the piece, its level and its attributes")
	_check(rich.gold == 1250 * tier + 7 and rich.jewels[2] == 2, "the gold and the jewel are spent")
	_check(safe.upgrade(kept, [], 0, true) == R.UPGRADED and kept.gear_level == 10 and rich.gold == 7, "an insured success still pays the insurance")
	# Extras before +10 are ignored, not spent.
	var mid: WeaponData = _leveled(HAMMER, 6)
	chest.jewels = [3, 1, 0, 0, 0]
	forge.upgrade(mid, [3, 0, 0], 0)
	_check(chest.jewels == [3, 0, 0, 0, 0] and mid.gear_level == 7, "extras aren't taken before +10")


## A sim with the player (weapons `main` and `off`, chest `armor`) and a dummy.
func _sim(main: WeaponData, off: WeaponData = null, armor: ArmorData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	player.chest = armor
	var dummy: FighterStats = DUMMY.duplicate()
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


func _test_weapon_damage() -> void:
	var plain := _sim(HAMMER, SHIELD)
	var leveled := _sim(_leveled(HAMMER, 4), SHIELD)
	var light := HAMMER.light_attack
	var base := plain.hit_damage_milli(plain.fighters[0], light, true)
	_check(leveled.hit_damage_milli(leveled.fighters[0], light, true) == base * 120 / 100,
		"a +4 hammer's light deals 120%% (%d vs %d)" % [leveled.hit_damage_milli(leveled.fighters[0], light, true), base])
	var twelve := _sim(_leveled(HAMMER, 12), SHIELD)
	var t := twelve.hit_damage_milli(twelve.fighters[0], light, true)
	_check(absi(t - base * 160 / 100) <= 1, "+12 deals 160%")
	# A Melee Skill grows with the hand that gives its base.
	var skill_base := plain.hit_damage_milli(plain.fighters[0], ANKLE_HOOK, true)
	var skill := leveled.hit_damage_milli(leveled.fighters[0], ANKLE_HOOK, true)
	_check(skill > skill_base, "a Melee Skill grows with the weapon's level")
	_check(leveled.gear_level_percent(leveled.fighters[0], ANKLE_HOOK) == 110, "its level percent: the Melee hands' average")
	# Spells and heals grow with the held weapons of their type.
	# (Trinity step 2: a Spell takes the held weapon's level through its Spell power, not a percent.)
	var wand := _sim(STAFF)
	var wand4 := _sim(_leveled(STAFF, 4))
	_check(STAFF.spell_power > 0 and wand4.spell_power_of(wand4.fighters[0], ActionData.WeaponClass.MAGIC)
		> wand.spell_power_of(wand.fighters[0], ActionData.WeaponClass.MAGIC), "a +4 staff has more Spell power")
	_check(wand4.gear_level_percent(wand4.fighters[0], HEAL) == 100, "a Holy heal doesn't take a Magic wand's level")
	# A Neutral Skill takes no weapon's level.
	var neutral := ActionData.new()
	neutral.required_class = ActionData.WeaponClass.NONE
	_check(leveled.gear_level_percent(leveled.fighters[0], neutral) == 100, "a Neutral Skill takes no level")


func _test_armor_values() -> void:
	var plain := _sim(HAMMER, null, CHESTPLATE)
	var leveled := _sim(HAMMER, null, _leveled(CHESTPLATE, 10))
	var d := plain.fighters[0].stats.total_defense(plain.rules)
	_check(leveled.fighters[0].stats.total_defense(leveled.rules) == d * 150 / 100, "a +10 chest gives 150% defense")
	_check(GearLevels.percent(null) == 100 and GearLevels.average_percent([]) == 100, "no piece: 100%")


func _test_saving() -> void:
	var sheet := CharacterSheet.new()
	sheet.start_as(preload("res://data/archetypes/barbarian.tres"))
	var hammer: WeaponData = _leveled(HAMMER, 7)
	sheet.owned.append(hammer)
	sheet.weapons[0] = hammer
	var back := CharacterSheet.from_dict(JSON.parse_string(JSON.stringify(sheet.to_dict())))
	_check(back.weapons[0] != null and back.weapons[0].gear_level == 7 and back.weapons[0] in back.owned,
		"a worn +7 Normal piece is saved with its level")
	var entry := {"path": HAMMER.resource_path, "rarity": 0, "gems": [], "level": 40}
	var loaded: WeaponData = GearInstance.from_entry(entry, func(p): return load(p))
	_check(loaded.gear_level == JEWELS.max_level, "a saved level is clamped to the top")


## The Celestial Blacksmith: Power on the character's own shared piece, a Chance
## failure, extra jewels and a Chaos failure that destroys the piece.
func _test_blacksmith() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var smith: Blacksmith = Blacksmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	smith.open(roster, 0)
	smith.account.jewels = [5, 2, 4, 0, 0]
	_check(smith.visible and smith.forge != null and smith._title.text.begins_with("Celestial Blacksmith"), "the Blacksmith opens")
	_check(smith.list_tiles().size() == c.owned.size(), "the Blacksmith lists every owned piece")
	var worn: WeaponData = c.weapons[0]
	_check(not GearInstance.is_instance(worn), "the starting weapon is the shared data piece")
	smith._select(worn)
	var changes := [0]
	smith.gear_changed.connect(func(): changes[0] += 1)
	_check(smith.upgrade(worn, 0) == R.UPGRADED, "Power upgrades it")
	_check(changes[0] == 1, "an upgrade announces the gear change at once (Online tells the room)")
	var mine: WeaponData = c.weapons[0]
	_check(mine != worn and GearInstance.is_instance(mine) and mine.gear_level == 1 and mine in c.owned
		and worn not in c.owned, "the worn piece became its own +1 copy")
	_check(worn.gear_level == 0, "the shared piece stays +0")
	_check(smith.account.jewels[POWER] == 4, "a Jewel of Power was spent")
	# A try that can fail asks twice.
	mine.gear_level = 6
	smith._select(mine)
	smith._press_upgrade()
	_check(smith.pending == "upgrade" and mine.gear_level == 6, "a Chance try waits for a second press")
	smith.rng.seed = 1
	smith._press_upgrade()
	_check(smith.pending == "" and smith.account.jewels[CHANCE] == 1, "the second press tries")
	# Extra jewels raise a Chaos try.
	mine.gear_level = 9
	smith._select(mine)
	smith.add_extra(POWER, 1)
	smith.add_extra(CHANCE, 1)
	_check(smith.extras == [1, 1, 0], "extras are added")
	_check(smith.forge.chance(mine, smith.extras) == 57, "and raise the chance (50 + 2 + 5)")
	smith.add_extra(CHANCE, 1)
	_check(smith.extras == [1, 1, 0], "no more extras than the pouch holds")
	smith._refresh(false)
	var warned := false
	smith._press_upgrade()
	for child in smith._detail.get_children():
		if child is Button and child.text.contains("destroyed"):
			warned = true
	_check(warned, "a Chaos try warns that the piece can be destroyed")
	# From +10 the panel (gauge, failure line, extras row) keeps the Upgrade button on screen.
	smith.pending = ""
	smith._refresh(false)
	await process_frame
	await process_frame
	var scroll: ScrollContainer = smith._detail.get_parent()
	var button: Button
	for child in smith._detail.get_children():
		if child is Button and child.text.begins_with("Upgrade"):
			button = child
	_check(button != null and button.position.y + button.size.y <= scroll.size.y,
		"the Upgrade button of the +10 try is inside the detail panel without scrolling")
	# Insured: the same failure keeps the piece and takes the gold.
	smith.account.jewels[2] += 1
	smith.set_insured(true)
	_check(not smith.insured, "no gold, no insurance")
	smith.account.gold = 100000
	smith.set_insured(true)
	var premium: int = smith.forge.insurance_cost(mine)
	_check(smith.insured and premium > 0, "the insurance is switched on for the try")
	_check(smith.upgrade(mine, 99) == R.SAVED and mine in c.owned and c.weapons[0] == mine, "an insured failed Chaos try keeps the piece worn")
	_check(smith.account.gold == 100000 - premium and not smith.insured, "it takes the gold and switches itself off")
	_check(smith.upgrade(mine, 99) == R.DESTROYED, "a failed Chaos try")
	_check(mine not in c.owned and c.weapons[0] == null and smith.account.jewels == [3, 0, 3, 0, 0],
		"destroys the piece, takes it off and spends the jewels")
	var saved := AccountStore.load_saved(TEST_ACCOUNT)
	_check(saved.jewels == [3, 0, 3, 0, 0], "the jewels are saved")
	smith.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ROSTER))
	_finish()
