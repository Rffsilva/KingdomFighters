class_name ArchetypeList
extends Resource
## The archetypes a new character can pick, in the order the creator shows
## them (data/archetypes/all.tres).

@export var archetypes: Array[ArchetypeData] = []


func find(id: StringName) -> ArchetypeData:
	for a in archetypes:
		if a.id == id:
			return a
	return null
