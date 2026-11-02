class_name RunLoot
extends RefCounted
## What a run (a dungeon, a Survivor run, an Arena cash out) brought home, waiting
## for the courtyard: every mode pushes one entry on leaving and the courtyard
## shows them as the loot summary when the character arrives (docs/design/loot-drops.md).
## The gear is already in the Armory by then; the summary only tells what came in.

## Entries {source, loot: ChestLoot, result: AccountChest.receive's answer, xp, levels, note, lesson}
## (`lesson` is RunCoach's one line, "" for none).
static var pending: Array[Dictionary] = []


## A run with a haul: `loot` rolled for the run and `result` what the Armory did with it.
static func push(source: String, loot: ChestLoot, result: Dictionary, xp: int, levels: int, note := "",
		lesson := "") -> void:
	pending.append({"source": source, "loot": loot, "result": result, "xp": xp, "levels": levels, "note": note,
		"lesson": lesson})


## A run with no loot (lost, left early): still tells the XP and gold it kept.
static func push_none(source: String, gold: int, xp: int, levels: int, note: String, lesson := "") -> void:
	var empty := ChestLoot.new()
	empty.gold = gold
	push(source, empty, {"stored": [], "sold": [], "gold": gold}, xp, levels, note, lesson)


## Hands every waiting entry to the courtyard (oldest first) and clears the list.
static func take() -> Array[Dictionary]:
	var out := pending.duplicate()
	pending.clear()
	return out
