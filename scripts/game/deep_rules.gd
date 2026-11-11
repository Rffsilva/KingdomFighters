class_name DeepRules
extends RefCounted
## The Deep's rules around a character and a party (docs/design/the-deep.md, Proposed 2026-11-11): when it opens,
## which Depth is open, what a clear writes down and what it pays beyond the chest. The run itself is
## `DungeonRun.deep`; the numbers are `DeepConfig` (data/dungeons/deep_config.tres).

const CONFIG: DeepConfig = preload("res://data/dungeons/deep_config.tres")


## Whether the Deep is open to `sheet`: the open level reached and the Dragon's Roost's floors beaten.
static func unlocked(sheet: CharacterSheet) -> bool:
	if sheet != null and sheet.deep_remote:
		return sheet.deep_open > 0
	return sheet != null and sheet.level >= CONFIG.open_level \
		and sheet.floors_cleared(CONFIG.open_theme) >= CONFIG.open_floor


## The highest Depth open to `sheet`: 0 while the Deep is closed, else 1 and up to the last built Depth.
static func open_depth(sheet: CharacterSheet) -> int:
	if not unlocked(sheet):
		return 0
	return clampi(sheet.deep_open, 1, CONFIG.last_depth)


## The Depth a party plays by default: the lowest of its members' open Depths (0 when any member's Deep is closed).
static func party_depth(sheets: Array) -> int:
	var lowest := CONFIG.last_depth
	for s in sheets:
		lowest = mini(lowest, open_depth(s))
	return lowest if not sheets.is_empty() else 0


## What a clear of Depth `depth` writes on `sheet`, `in_time` or late. Returns {first, opened, jewels}: whether it
## is the first clear of that Depth, whether it opened the next Depth, and the jewels the first clear pays (a
## ChestLoot.Jewel kind -> count).
static func record(sheet: CharacterSheet, depth: int, in_time: bool) -> Dictionary:
	var done := sheet.record_deep(depth, in_time, CONFIG.last_depth)
	var jewels := {}
	if done.first and CONFIG.first_clear_jewels > 0:
		jewels[CONFIG.first_clear_jewel] = CONFIG.first_clear_jewels
	return {"first": done.first, "opened": done.opened, "jewels": jewels}


## Whether `sheet` has cleared Depth `depth` before (a first clear pays a jewel only once).
static func cleared_before(sheet: CharacterSheet, depth: int) -> bool:
	return sheet != null and sheet.deep_best >= depth


## A short label for a Depth, for the card and the banner.
static func label(depth: int) -> String:
	return "Depth %d" % depth


## "12:00" for `ticks` of the sand clock (rounded up to the second).
static func clock_text(ticks: int) -> String:
	var seconds := (maxi(ticks, 0) + CombatSim.TICKS_PER_SECOND - 1) / CombatSim.TICKS_PER_SECOND
	return "%d:%02d" % [seconds / 60, seconds % 60]
