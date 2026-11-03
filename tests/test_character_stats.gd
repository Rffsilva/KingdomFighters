extends SceneTree
## Headless tests for the character's stat list and its before / after
## (CharacterStats, the Armory's Character panel). Run with:
##   godot --headless --path . --script res://tests/test_character_stats.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator_colosseum_halberd.tres")
const GearChestScript := preload("res://scripts/game/gear_chest.gd")

var _failures: Array[String] = []


func _init() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var p := GLADIATOR.duplicate()
	var rows := CharacterStats.rows(p, rules, CONFIG)
	var labels: Array = rows.map(func(r): return r.label)
	for want in ["Combo hit 1", "Unique", "Health", "Armor", "Stamina", "Armor weight"]:
		_check(labels.has(want), "the list has %s: %s" % [want, labels])
	for want in ["Strength", "Dexterity", "Speed", "Spirit", "Intelligence", "Carry Weight"]:
		_check(labels.has(want), "the Stats group has %s" % want)
	var str_row: Dictionary = rows[labels.find("Strength")]
	_check(str_row.group == "Stats" and str_row.value == p.strength and str_row.stat == 0, "Strength row reads the points")
	var health: Dictionary = rows[labels.find("Health")]
	_check(health.value == rules.max_health(p), "Health is read through the rules")
	var hit: Dictionary = rows[labels.find("Combo hit 1")]
	var weapon: WeaponData = p.attack_weapons(CONFIG.default_weapon)[0]
	_check(hit.value == WeaponReadout.attack_damage_list(weapon, p, rules)[0], "damage is the weapon readout's")

	# Naked against dressed: more Armor, a heavier load, and no change in Health regeneration text.
	var naked := p.duplicate()
	naked.helm = null
	naked.chest = null
	naked.gloves = null
	naked.pants = null
	var diff := CharacterStats.compare(CharacterStats.rows(naked, rules, CONFIG), CharacterStats.rows(p, rules, CONFIG))
	var armor_row: Dictionary = diff[diff.map(func(r): return r.label).find("Armor")]
	_check(armor_row.delta > 0 and armor_row.mood == 1 and armor_row.delta_text.begins_with("+"), "armor on is better: %s" % armor_row)
	var weight_row: Dictionary = diff[diff.map(func(r): return r.label).find("Armor weight")]
	_check(weight_row.delta > 0 and weight_row.mood == 0, "a heavier load is shown but neutral")
	var same := CharacterStats.compare(rows, rows)
	_check(same.all(func(r): return r.delta_text == "" and r.mood == 0), "no change, no text")

	_check(CharacterStats.format(2500, CharacterStats.Fmt.MILLI) == "2.5", "milli format")
	_check(CharacterStats.delta_text(10, 7, CharacterStats.Fmt.INT) == "-3", "a drop is signed")
	_check(CharacterStats.format(3450, CharacterStats.Fmt.HUNDREDTH_PERCENT) == "34.5%", "Power format")

	# The Armory previews an item without wearing it.
	var chest = GearChestScript.new()
	var sheet := CharacterSheet.new()
	sheet.name = "Test"
	sheet.archetype = &"barbarian"
	chest.sheet = sheet
	GearChestScript.start_from_current(sheet)
	var before := chest.stat_rows()
	var worn_weapon = sheet.weapons[0]
	var other: WeaponData = null
	for w in load("res://data/training_catalog.tres").weapons:
		if w != worn_weapon and not w.is_off_hand() and w.damage > 0:
			other = w
			break
	var preview := chest.stat_rows(0, other)
	_check(sheet.weapons[0] == worn_weapon, "previewing puts the gear back")
	_check(before.size() == preview.size(), "same rows before and after")
	chest.free()
	if _failures.is_empty():
		print("test_character_stats: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
