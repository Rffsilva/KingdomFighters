class_name GearLevels
extends RefCounted
## What a piece's upgrade level (+0 to +12) is worth: a multiplier on top of
## everything the piece gives (JewelTable, data/loot/jewel_table.tres).

const TABLE: JewelTable = preload("res://data/loot/jewel_table.tres")


## The percent of its +0 value `item` (a WeaponData or ArmorData, or null:
## 100) is worth at its upgrade level.
static func percent(item) -> int:
	return 100 if item == null else TABLE.level_percent(item.gear_level)


## The average level percent of `items` (100 for none).
static func average_percent(items: Array) -> int:
	if items.is_empty():
		return 100
	var total := 0
	for item in items:
		total += percent(item)
	return total / items.size()
