class_name SceneRelease
extends RefCounted
## Lets go of what a scene's view objects hold when the scene leaves (2026-11-13).
##
## Why: a counted object (RefCounted) is freed when nothing holds it, so two that hold each other are never
## freed. It is easy to write by accident: a painter keeps a list of props whose `draw` is a lambda that
## uses the painter (a lambda holds the object it was written in and what it captured), or a helper is
## given its owner (`OrcYards.new(self)`). Every Open World outing left its map, sim, painter and the art
## they had cached in memory this way, and a browser tab ran out of memory after some minutes of play.
##
## A scene calls `SceneRelease.drop(painter)` in `_exit_tree` for each view object it made. A helper that
## must know its owner holds it with `weakref`. tests/test_scene_release.gd plays every scene and fails
## when one of its objects outlives it.


## Empties every list and dictionary `obj` holds and lets go of the counted objects and callables in its
## variables, so no ring through `obj` survives. The lists are replaced, never emptied in place: one of
## them may be shared with an object that lives on (an Online game's map).
static func drop(obj: Object) -> void:
	if obj == null or not is_instance_valid(obj):
		return
	for prop in obj.get_property_list():
		if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var v: Variant = obj.get(prop.name)
		if v is Array or v is Dictionary:
			if v.is_empty() or v.is_read_only():
				continue
			var empty: Variant = v.duplicate()
			empty.clear()
			obj.set(prop.name, empty)
		elif v is Callable:
			obj.set(prop.name, Callable())
		elif v is RefCounted and not (v is Resource and v.resource_path != ""):
			obj.set(prop.name, null)
