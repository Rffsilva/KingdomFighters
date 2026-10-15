class_name StateUtil
extends RefCounted
## Copies the script variables of a sim object to a dictionary and back, so
## the sim can save and restore its whole state (rollback netcode). Resources
## (actions, weapons, stats) are shared, never copied: they are data and never
## change during a match. Arrays and dictionaries are copied one level deep,
## which covers every state variable (they only hold ints).


static func read(obj: Object) -> Dictionary:
	var out := {}
	for p in obj.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var v: Variant = obj.get(p.name)
			out[p.name] = v.duplicate() if v is Array or v is Dictionary else v
	return out


static func write(obj: Object, state: Dictionary) -> void:
	for key in state:
		var v: Variant = state[key]
		obj.set(key, v.duplicate() if v is Array or v is Dictionary else v)
