class_name WorldTimeline
extends RefCounted
## The Timeline Manager's rules (2026-11-07, Ricardo): rewinding the Open World's areas for a character.
## Every outing makes its map from a new seed, so the camps, patrols, chests and bounties are new each time; what a
## character keeps between outings is the field bosses it has beaten (WorldRun.boss_flag on the sheet), whose yards
## then stay quiet, whose chests stay opened and whose braziers burn at the outpost. Rewinding a boss's yard forgets
## that one: the boss stands again with a full chest and its brazier goes dark. Rewinding a region forgets them all,
## so the gate of the braziers shuts until the four fall again. Quest progress and the god's own flag are kept (a
## quest counter only goes up, and the god's title stays won). Rewinding is free.


## The yards of `region` for `sheet`: [{id, beaten}], in the region's order.
static func yards(sheet: CharacterSheet, region: WorldRegion) -> Array[Dictionary]:
	var beaten := WorldRun.beaten_of(sheet, region)
	var out: Array[Dictionary] = []
	for id in region.boss_camps:
		out.append({"id": id, "beaten": beaten.has(id)})
	return out


## Whether boss `id`'s yard can be rewound (its boss was beaten).
static func can_rewind(sheet: CharacterSheet, region: WorldRegion, id: StringName) -> bool:
	return sheet != null and region.boss_camps.has(id) and WorldRun.beaten_of(sheet, region).has(id)


## Whether any yard of `region` can be rewound.
static func can_rewind_region(sheet: CharacterSheet, region: WorldRegion) -> bool:
	return sheet != null and not WorldRun.beaten_of(sheet, region).is_empty()


## Rewinds boss `id`'s yard: the boss stands again. Returns whether anything changed.
static func rewind(sheet: CharacterSheet, region: WorldRegion, id: StringName) -> bool:
	if not can_rewind(sheet, region, id):
		return false
	sheet.quest_flags.erase(WorldRun.boss_flag(id))
	return true


## Rewinds every yard of `region`: all its bosses stand again and the gate of the braziers shuts. Returns how many
## yards changed.
static func rewind_region(sheet: CharacterSheet, region: WorldRegion) -> int:
	var count := 0
	for id in WorldRun.beaten_of(sheet, region):
		sheet.quest_flags.erase(WorldRun.boss_flag(id))
		count += 1
	return count
