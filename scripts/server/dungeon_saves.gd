class_name DungeonSaves
extends RefCounted
## The dungeons a Kingdom's parties left unfinished (continue dungeons,
## docs/design/dungeons.md): the server's referee keeps a checkpoint of each
## descent while it follows it, and when the whole party has gone (a dropped
## connection, a release of the server) the party can continue from the last
## one. One document per Kingdom in the server's save store; each save is
## {id, setup ({seed, theme, level, monster_level, mode, made_for}), names (who
## sat in each seat), credit (the XP paid per seat beyond what the game holds), frame, text (the game, see DungeonGame.checkpoint) and
## saved_at (unix seconds), cleared (the dungeon is won: its chests are
## waiting) and members (everyone who ever sat in it: {account, slot, name,
## opened}, whether their end chest is paid)). A Kingdom has ONE live dungeon
## (2026-10-25, Ricardo): the save is dropped when the dungeon is lost, when
## every member has opened their chest, or when someone closes it at the
## Gatekeeper (`DungeonReferee.close_live`). It never expires on its own, and a
## won one with an unopened chest is not closed by idling either.

## Seconds a save is kept, 0 for ever (the live dungeon waits for its chests).
const KEEP_SECONDS := 0
## Saves a Kingdom keeps at most of each kind: one slot per activity
## (2026-10-28, Ricardo): one live dungeon, one live Survivors run (the wave
## Arena's slot until 2026-11-01).
const MAX := 1
## The kinds of activity that have a slot.
const KIND_DUNGEON := "dungeon"
const KIND_SURVIVOR := "survivor"
const KINDS := [KIND_DUNGEON, KIND_SURVIVOR]
## What the Survivors slot was called while it held the wave Arena's parties.
const LEGACY_KIND_ARENA := "arena"
## The wave Arena's `theme` in a setup (retired 2026-11-01): such a save can't be played any more.
const LEGACY_ARENA_THEME := 100

var store: SaveStore
var name: String
var saves: Array[Dictionary] = []
var _next := 1
## Says whether an account still exists (account id -> bool); the server sets it,
## unset: every account does.
var known_account := Callable()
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
			# A kept wave Arena game (retired 2026-11-01) is dropped; a Survivors one kept under the old name moves up.
			if str(save.get("kind", "")) == LEGACY_KIND_ARENA and int(save.get("setup", {}).get("theme", 0)) == LEGACY_ARENA_THEME:
				continue
			saves.append(_clean(save))
	# The time the server was down is nobody's idle time: a restart must not
	# close the dungeons it interrupted.
	for save in saves:
		save.saved_at = now()
	_expire()


func _clean(save: Dictionary) -> Dictionary:
	var setup: Dictionary = save.get("setup", {})
	var kind := str(save.get("kind", KIND_DUNGEON))
	if kind == LEGACY_KIND_ARENA:
		kind = KIND_SURVIVOR
	return {"id": int(save.id), "kind": kind if kind in KINDS else KIND_DUNGEON, "setup": {"seed": int(setup.get("seed", 1)), "theme": int(setup.get("theme", 0)),
		"level": int(setup.get("level", 1)), "monster_level": int(setup.get("monster_level", 1)),
		"mode": int(setup.get("mode", 0)), "made_for": int(setup.get("made_for", 1))},
		"names": Array(save.get("names", [])).map(func(n): return str(n)), "frame": int(save.get("frame", 0)),
		"text": str(save.text), "saved_at": int(save.get("saved_at", 0)),
		"credit": Array(save.get("credit", [0, 0, 0, 0])).map(func(n): return int(n)),
		"cleared": bool(save.get("cleared", false)), "boss": bool(save.get("boss", false)),
		"members": Array(save.get("members", [])).filter(func(m): return m is Dictionary).map(func(m): return {
			"account": int(m.get("account", 0)), "slot": int(m.get("slot", -1)), "seat": int(m.get("seat", 0)),
			"name": str(m.get("name", "")), "opened": bool(m.get("opened", false))})}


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
	if KEEP_SECONDS > 0:
		saves = saves.filter(func(s): return now() - int(s.saved_at) <= KEEP_SECONDS)
	saves.sort_custom(func(a, b): return a.saved_at < b.saved_at)
	for kind in KINDS:
		while saves.filter(func(s): return s.kind == kind).size() > MAX:
			saves.remove_at(saves.find_custom(func(s): return s.kind == kind))
	return saves.size() != before


## Drops the old ones and writes if any went.
func expire() -> void:
	if _expire():
		_write()


## The slot of `kind` (a live dungeon or Survivors run), or an empty dictionary.
func slot(kind: String) -> Dictionary:
	for save in saves:
		if save.kind == kind:
			return save
	return {}


## Whether the save is a won dungeon with a chest nobody has opened: it is never
## closed by idling, the chest waits for its owner (2026-10-28).
## `known` (account id -> bool, optional) says which accounts still exist: a
## deleted account's chest waits for nobody.
static func holds_chests(save: Dictionary, known := Callable()) -> bool:
	if not save.get("cleared", false):
		return false
	for m in save.get("members", []):
		if not m.opened and int(m.account) > 0 and (known.is_null() or known.call(int(m.account))):
			return true
	return false


## The saves nobody has touched for `seconds` (the referee rewrites a save as
## long as a party is in it, so its `saved_at` is when the last player left),
## apart from the ones that hold an unopened chest.
## The caller closes them, and not while a party is down there.
func idle(seconds: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for save in saves:
		if now() - int(save.saved_at) > seconds and not holds_chests(save, known_account):
			out.append(save)
	return out


## What a player in the gate hall is offered: the saves without the ones in
## `live` (ids of the saves whose party is down there now), without the text.
## `idle_limit` (seconds, 0 for none) says how long each has until it closes.
func listing(live: Array = [], idle_limit := 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for save in saves:
		if save.id in live:
			continue
		out.append({"id": save.id, "kind": save.kind, "idle": maxi(now() - int(save.saved_at), 0),
			"closes_in": maxi(idle_limit - (now() - int(save.saved_at)), 0) if idle_limit > 0 and not holds_chests(save, known_account) else -1, "theme": save.setup.theme, "level": save.setup.level,
			"monster_level": save.setup.monster_level, "mode": save.setup.mode, "names": save.names,
			"cleared": save.cleared})
	return out


func _write() -> void:
	store.write(name, {"next": _next, "saves": saves})
