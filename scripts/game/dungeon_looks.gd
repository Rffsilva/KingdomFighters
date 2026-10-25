class_name DungeonLooks
extends Resource
## The looks of the dungeon themes (art/style/dungeon_looks.tres), by theme id.

@export var looks: Array[DungeonLook] = []


## The look of theme `id`, or null for a theme drawn in the default stones.
func look_of(id: StringName) -> DungeonLook:
	for look in looks:
		if look.theme_id == id:
			return look
	return null
