class_name ArchetypeData
extends Resource
## An archetype a new character starts as (decided 2026-10-25): it spends
## level 1's stat points and gives the starting gear, and the character's
## chest starts empty. Nothing else is locked in: stats and weapons decide
## what the character becomes. The 10 are listed in data/archetypes/all.tres.

@export var id: StringName
@export var display_name: String
## One line for the creator's archetype page.
@export_multiline var description: String
## Level 1's stat points, in CharacterSheet.STAT_KEYS order: 6 in a pure
## archetype's stat, 3 in each of a hybrid's two.
@export var starting_stats: Array[int] = [0, 0, 0, 0, 0, 0]
## Starting weapons: main hand and off hand (null = empty).
@export var weapons: Array[WeaponData] = [null, null]
## Starting armor by ArmorData.Slot (helm, gloves, chest, pants). Until each
## archetype has its tier 1 set, the Light tier of its armor type stands in.
@export var armor: Array[ArmorData] = [null, null, null, null]

## The starter shelf: the Skills a new character picks its first kit from, 2 of
## the Specials, 1 of the Supers, 1 of the Ultimates (tools/gen_starter_kits.py).
## They ignore their stat requirements (CharacterSheet.starter).
@export var starter_specials: Array[ActionData] = []
@export var starter_supers: Array[ActionData] = []
@export var starter_ultimates: Array[ActionData] = []


## The shelf of `kind`.
func shelf(kind: int) -> Array[ActionData]:
	return [starter_specials, starter_supers, starter_ultimates][kind]


## Every starting item: weapons, then armor, without empties or repeats.
func starting_gear() -> Array[Resource]:
	var out: Array[Resource] = []
	for item in weapons + armor:
		if item and item not in out:
			out.append(item)
	return out
