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
	if done.first and CONFIG.first_clear_pays(depth):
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


## The curses of a run of `depth` with `seed_value` as short lines, one per curse ("Fury: Monsters hit 125% as hard").
static func curse_lines(depth: int, seed_value: int) -> Array[String]:
	var out: Array[String] = []
	for id in CONFIG.curses(depth, seed_value):
		out.append("%s: %s" % [CONFIG.curse_name(id), CONFIG.curse_line(id)])
	return out


## A curse's picture as a card cell ({texture or glyph, text}), from its icon spec in the config: a status glyph, a
## monster rank, a potion or a HUD glyph (the hourglass).
static func curse_cell(id: StringName, style: ArtStyle) -> Dictionary:
	var spec := CONFIG.curse_icon(id).split(":", true, 1)
	var kind := spec[0]
	var key := spec[1] if spec.size() > 1 else ""
	var cell := {"text": CONFIG.curse_name(id)}
	match kind:
		"status":
			cell["texture"] = SkillIcons.status_colored(style, StringName(key))
		"rank":
			cell["texture"] = ItemIcons.rank_texture(StringName(key))
		"potion":
			cell["texture"] = ItemIcons.potion_texture(PickupState.Kind.HEALTH_POTION)
		_:
			cell["glyph"] = StringName(key)
			cell["tint"] = style.health
	return cell


## The week now (UTC), from the clock of this machine: the server's for an Online Kingdom, whose host draws the seed.
static func this_week() -> int:
	return CONFIG.week_of(int(Time.get_unix_time_from_system()))


## Whether `sheet` can play this week's Depth: the Deep is open to it down to that Depth.
static func weekly_open(sheet: CharacterSheet) -> bool:
	return open_depth(sheet) >= CONFIG.weekly_depth


## Writes a clear of Depth `depth` with seed `seed_value` on `sheet` as this `week`'s best time when it is this week's
## Depth and was in time (`ticks` > 0). Returns whether it is a new best.
static func record_weekly(sheet: CharacterSheet, depth: int, seed_value: int, week: int, ticks: int) -> bool:
	if sheet == null or ticks <= 0 or not CONFIG.is_weekly(depth, seed_value, week):
		return false
	return sheet.record_weekly(week, ticks)


## The lines of a Kingdom board ([{name, ticks}], best first): "1. Ivo  7:31".
static func board_lines(board: Array) -> Array[String]:
	var out: Array[String] = []
	for k in board.size():
		out.append("%d. %s  %s" % [k + 1, str(board[k].get("name", "")), clock_text(int(board[k].get("ticks", 0)))])
	return out
