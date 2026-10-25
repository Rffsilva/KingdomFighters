class_name GearPool
extends Resource
## Every archetype's gear that a chest can drop (data/loot/gear_pool.tres):
## one entry per archetype with built tiers. An archetype missing here has no
## gear of its own to find yet, so its chests fall back to anyone's.

@export var entries: Array[GearPoolEntry] = []


func entry_of(archetype: StringName) -> GearPoolEntry:
	for e in entries:
		if e.archetype == archetype:
			return e
	return null
