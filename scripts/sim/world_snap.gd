class_name WorldSnap
extends RefCounted
## Copies the script variables of a world object (the WorldRunner, a FieldBoss) to a dictionary and back, for
## rollback netcode (WorldGame). Arrays and dictionaries are copied deep; a DungeonRng is its one number; every
## other object (the map, the sim, a buff) is shared, it never changes during a game. `skip` names variables left out
## (what only one player's game keeps). Integer data only, like the rest of the sim.


static func read(obj: Object, skip: Array = []) -> Dictionary:
	var out := {}
	for name in StateUtil.names_of(obj):
		if skip.has(name):
			continue
		out[name] = _copy(obj.get(name))
	return out


static func write(obj: Object, state: Dictionary) -> void:
	for name in state:
		var saved: Variant = state[name]
		var current: Variant = obj.get(name)
		if current is DungeonRng:
			current._state = saved.rng
		elif saved is Array and current is Array and current.is_typed():
			# Text brings arrays back untyped: the object's own type is kept.
			var copy: Array = current.duplicate()
			copy.clear()
			copy.append_array(_copy(saved))
			obj.set(name, copy)
		elif saved is Dictionary and saved.has("rng") and saved.size() == 1:
			continue
		else:
			obj.set(name, _copy(saved))


static func _copy(v: Variant) -> Variant:
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	if v is DungeonRng:
		return {"rng": v._state}
	return v


## `state` (a read) without the objects it shares with the game (the runner a boss points at, the map), for text:
## the receiving game has its own.
static func plain(state: Dictionary) -> Dictionary:
	var out := {}
	for name in state:
		if not state[name] is Object:
			out[name] = state[name]
	return out
