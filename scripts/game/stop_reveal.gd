class_name StopReveal
extends RefCounted
## Progressive reveal of the courtyard (docs/design/first-hour.md): a new
## character meets the Helper, the Armory, the Trainer, the Wardrobe, the pen,
## the Gatekeeper and the Survive door first; the other stops show a closed
## sign until the character has earned them. A stop opens when its quest is
## done or its level is reached, and every stop opens at `OPEN_ALL_LEVEL`, so
## an older save (levels 5 and up) sees everything. Derived from the character,
## nothing is saved. Numbers Proposed.

## From this level every stop is open.
const OPEN_ALL_LEVEL := 5
## Per closed stop: the quest that opens it, the level that opens it, the line
## the closed sign gives.
const RULES := {
	&"blacksmith": {"quest": "first_attribute", "level": 4, "hint": "Find a piece of gear with an attribute, or reach level 4."},
	&"weapon_master": {"quest": "first_loot", "level": 3, "hint": "Bring your first loot home from a dungeon, or reach level 3."},
	&"kingdom_bank": {"quest": "level_3", "level": 3, "hint": "Reach level 3."},
	&"open_world": {"quest": "first_loot", "level": 3, "hint": "Bring your first loot home from a dungeon, or reach level 3."},
	&"timeline": {"quest": "first_loot", "level": 3, "hint": "Bring your first loot home from a dungeon, or reach level 3."},
	&"gambler": {"quest": "", "level": OPEN_ALL_LEVEL, "hint": "Reach level 5."},
	# The Marshal (Battles step 1) opens at his own level, not with everything at level 5 (`late`).
	&"marshal": {"quest": "", "level": Marshal.OPEN_LEVEL, "late": true, "gated": true, "hint": "Reach level 10."},
	# The keep's great hall (the throne room, The castle step 1; folded into the courtyard 2026-11-14) opens with the Marshal:
	# its stations (table, roll, map, tree) read this rule too (`HALL_STATIONS`).
	&"throne": {"quest": "", "level": CourtyardLayout.OPEN_LEVEL, "late": true, "gated": true, "hint": "Reach level 10."},
	&"online": {"quest": "", "level": OPEN_ALL_LEVEL, "hint": "Reach level 5."},
	&"duel_pit": {"quest": "", "level": OPEN_ALL_LEVEL, "hint": "Reach level 5."},
}


## Whether the stop `id` (a spot id) is open to `sheet`.
static func is_open(id: StringName, sheet: CharacterSheet) -> bool:
	id = rule_id(id)
	if not RULES.has(id) or sheet == null:
		return true
	var rule: Dictionary = RULES[id]
	if sheet.level >= OPEN_ALL_LEVEL and not rule.get("late", false):
		return true
	if sheet.level >= int(rule.level):
		return true
	return rule.quest != "" and rule.quest in sheet.quests_done


## The rule that governs a spot: the great hall's stations all follow `throne`.
static func rule_id(id: StringName) -> StringName:
	return &"throne" if id in CourtyardLayout.HALL_STATIONS else id


## The closed sign's line for a stop that is not open, or "".
static func hint(id: StringName, sheet: CharacterSheet) -> String:
	if is_open(id, sheet):
		return ""
	return RULES[rule_id(id)].hint


## The ids of the stops closed to `sheet`.
static func closed_ids(sheet: CharacterSheet) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in RULES:
		# A stop still behind its dev gate is not on the map at all, so it has no closed sign.
		if RULES[id].get("gated", false) and not (CourtyardLayout.hall_available() if id == &"throne" else Marshal.available()):
			continue
		if not is_open(id, sheet):
			out.append(id)
	return out
