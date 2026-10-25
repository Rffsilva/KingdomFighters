class_name DungeonSaves
extends RefCounted
## The dungeons a Kingdom's parties left unfinished (continue dungeons,
## docs/design/dungeons.md): the server's referee keeps a checkpoint of each
## descent while it follows it, and when the whole party has gone (a dropped
## connection, a release of the server) the party can continue from the last
## one. One document per Kingdom in the server's save store; each save is
## {id, setup ({seed, theme, level, monster_level, mode, made_for}), names (who
## sat in each seat), credit (the XP paid per seat beyond what the game holds), frame, text (the game, see DungeonGame.checkpoint) and
## saved_at (unix seconds)}. A save is dropped when its dungeon is won or lost,
## when it is a day old, and the oldest goes when a Kingdom has more than MAX.

## Seconds a save is kept (Proposed, 2026-10-25).
const KEEP_SECONDS := 24 * 3600
## Saves a Kingdom keeps at most (Proposed).
const MAX := 3

var store: SaveStore
var name: String
var saves: Array[Dictionary] = []
var _next := 1
## Clock override for tests (unix seconds), or 0 for the real one.
var now_override := 0


## `kingdom`: the Kingdom's room code, made safe for a file name.
func _init(save_store: SaveStore, kingdom: String, clock := 0) -> void:
	store = save_store
	now_override = clock
	name = "dungeon_saves_" + kingdom.to_lower().validate_filename().replace(" ", "_")
	var doc := store.read(name)
	_next = int(doc.get("next", 1))
	for save in doc.get("saves", []):
		if save is Dictionary and save.has("id") and save.has("text"):
			saves.append(_clean(save))
	_expire()


func _clean(save: Dictionary) -> Dictionary:
	var setup: Dictionary = save.get("setup", {})
	return {"id": int(save.id), "setup": {"seed": int(setup.get("seed", 1)), "theme": int(setup.get("theme", 0)),
		"level": int(setup.get("level", 1)), "monster_level": int(setup.get("monster_level", 1)),
		"mode": int(setup.get("mode", 0)), "made_for": int(setup.get("made_for", 1))},
		"names": Array(save.get("names", [])).map(func(n): return str(n)), "frame": int(save.get("frame", 0)),
		"text": str(save.text), "saved_at": int(save.get("saved_at", 0)),
		"credit": Array(save.get("credit", [0, 0, 0, 0])).map(func(n): return int(n))}


func now() -> int:
	return now_override if now_override > 0 else int(Time.get_unix_time_from_system())


## A new id for a descent that is about to be kept.
func new_id() -> int:
	var id := _next
	_next += 1
	return id


## The save `id`, or an empty dictionary.
func get_save(id: int) -> Dictionary:
	for save in saves:
		if save.id == id:
			return save
	return {}


## Keeps `save` (the same id replaces the earlier one).
func put(save: Dictionary) -> void:
	var entry := _clean(save)
	entry.saved_at = now()
	var at := -1
	for k in saves.size():
		if saves[k].id == entry.id:
			at = k
	if at >= 0:
		saves[at] = entry
	else:
		saves.append(entry)
	_expire()
	_write()


func remove(id: int) -> void:
	for k in saves.size():
		if saves[k].id == id:
			saves.remove_at(k)
			_write()
			return


## Drops the saves that are too old and the oldest past MAX. Returns whether
## any went.
func _expire() -> bool:
	var before := saves.size()
	saves = saves.filter(func(s): return now() - int(s.saved_at) <= KEEP_SECONDS)
	saves.sort_custom(func(a, b): return a.saved_at < b.saved_at)
	while saves.size() > MAX:
		saves.remove_at(0)
	return saves.size() != before


## Drops the old ones and writes if any went.
func expire() -> void:
	if _expire():
		_write()


## What a player in the gate hall is offered: the saves without the ones in
## `live` (ids of the saves whose party is down there now), without the text.
func listing(live: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for save in saves:
		if save.id in live:
			continue
		out.append({"id": save.id, "theme": save.setup.theme, "level": save.setup.level,
			"monster_level": save.setup.monster_level, "mode": save.setup.mode, "names": save.names})
	return out


func _write() -> void:
	store.write(name, {"next": _next, "saves": saves})
