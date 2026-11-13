class_name ServerCourtyard
extends RefCounted
## The game server's own copy of a room's courtyard (docs/design/server.md,
## phase 3): a `CombatSim` with the courtyard's walls and one fighter for each
## player, stepped every tick with the inputs that player sent. A player
## reports where they stood after each input (the clients' replicas ease onto
## it), and since 2026-11-01 the **client is the source of truth**: the
## server's fighter is put where the report says and the player is never
## corrected, so a player with lag doesn't jump around on their own screen.
## Between reports the server's fighter walks with the inputs.
##
## The fighters are replicas (harmless, can't be hit), like the others on a
## client's screen: the courtyard has no fighting between players.

const CONFIG_OWNER := preload("res://scripts/game/courtyard.gd")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const HALL: ThroneRoomLayout = preload("res://data/kingdom/throne_room.tres")

## Ticks after a teleport in which the reports (frames from before it) are
## not taken.
const GRACE_TICKS := 60
## The spots a character may be put at, by the name the client says (every
## name `Courtyard.start_point` knows).
const SPOTS: Array[StringName] = [&"armory", &"blacksmith", &"kingdom_bank", &"trainer", &"helper",
	&"wardrobe", &"weapon_master", &"timeline", &"gambler", &"marshal", &"book", &"open_world", &"hall", &"throne", &"door", &"arena", &"duel_pit"]

var sim: CombatSim
## The throne room's own sim (its layout's walls) for the players whose place is the hall.
var hall_sim: CombatSim
var link: WorldLink
## Player id -> that player's fighter in `sim`.
var _fighters := {}
var _presets: Array[FighterStats]
var _base: FighterStats
## Player id -> the character of their account's vault they play (a
## CharacterSheet), or null: what the fighter is built from instead of what the
## player declared (set by the gateway on a server with accounts).
var vault_sheet := Callable()
## Ids of the players whose fighter stands in `hall_sim`.
var _in_hall := {}
## Player id -> ticks left in which their reports are not taken.
var _grace := {}


func _init(world_link: WorldLink, presets: Array[FighterStats], base: FighterStats) -> void:
	link = world_link
	_presets = presets
	_base = base
	sim = CombatSim.new(CONFIG_OWNER.arena_config(), 1)
	hall_sim = CombatSim.new(HALL.room_config(CONFIG_OWNER.CONFIG), 1)
	link.simulated = true
	link.joined.connect(_on_joined)
	link.left.connect(_on_left)
	link.updated.connect(_on_updated)
	link.teleport_asked.connect(_on_teleport)


## The fighter of player `id`, or null.
func fighter_of(id: int) -> FighterState:
	return _fighters.get(id)


func _spawn(id: int, pos: Vector2i, facing: int) -> void:
	var sheet: CharacterSheet = link.remotes[id].sheet
	if vault_sheet.is_valid():
		var kept: CharacterSheet = vault_sheet.call(id)
		if kept != null:
			sheet = kept
	var stats := OnlineWorld.replica_stats(sheet, _presets, _base)
	var room := _room_for(link.remotes[id].place)
	var index := room.add_fighter(stats, Vector2i.ZERO, facing)
	room.fighters[index].pos = pos
	_fighters[id] = room.fighters[index]
	if room == hall_sim:
		_in_hall[id] = true


func _on_joined(id: int) -> void:
	if not _fighters.has(id) and link.remotes.has(id):
		_spawn(id, link.remotes[id].pos, link.remotes[id].facing)


func _room_for(place: int) -> CombatSim:
	return hall_sim if place == WorldLink.PLACE_HALL else sim


func _on_left(id: int) -> void:
	if _fighters.has(id):
		var room := hall_sim if _in_hall.has(id) else sim
		var index := room.fighters.find(_fighters[id])
		if index >= 0:
			room.remove_fighter(index)
		_fighters.erase(id)
		_in_hall.erase(id)
		_grace.erase(id)


## A player says their character was put at a spot: it is, from wherever they
## stood (the client is trusted, 2026-11-01). Only a name no spot has is ignored.
func _on_teleport(id: int, name: String) -> void:
	var f: FighterState = _fighters.get(id)
	var at := StringName(name)
	if f == null or not at in SPOTS or _in_hall.has(id):
		return
	f.pos = CONFIG_OWNER.start_point(at) * CombatSim.UNITS_PER_PX
	link.remotes[id].pos = f.pos
	_grace[id] = GRACE_TICKS


## A new character for the same player: a new fighter where the old stood.
func refresh(id: int) -> void:
	_on_updated(id)


func _on_updated(id: int) -> void:
	if not _fighters.has(id):
		return
	var old: FighterState = _fighters[id]
	_on_left(id)
	_spawn(id, old.pos, old.facing)


## A player who changed place (the throne room's door) is put in the other sim, where their next report says.
func _sync_places() -> void:
	for id in _fighters.keys():
		var r: WorldLink.Remote = link.remotes.get(id)
		if r != null and (r.place == WorldLink.PLACE_HALL) != _in_hall.has(id):
			var old: FighterState = _fighters[id]
			_on_left(id)
			var arrival: Vector2i = HALL.spawn if r.place == WorldLink.PLACE_HALL else CONFIG_OWNER.start_point(&"throne")
			_spawn(id, arrival * CombatSim.UNITS_PER_PX, old.facing)
			r.pos = _fighters[id].pos
			_grace.erase(id)


## One tick: every player's next input is played, then the fighters are put
## where their players reported.
func step() -> void:
	if _fighters.is_empty():
		return
	_sync_places()
	var who := {}
	for id in _fighters:
		who[_fighters[id]] = id
	for room in [sim, hall_sim]:
		if room.fighters.is_empty():
			continue
		var inputs: Array[SimInput] = []
		for f in room.fighters:
			var input := NetInput.unpack(link.pull_input(who[f]))
			if room == sim:
				input = CONFIG_OWNER.filter_input(input, LAYOUT.in_pen(f.pos / CombatSim.UNITS_PER_PX))
			inputs.append(input)
		room.step(inputs)
	for id in _fighters:
		_reconcile(id, _fighters[id])


func _reconcile(id: int, f: FighterState) -> void:
	var r: WorldLink.Remote = link.remotes.get(id)
	if r == null:
		return
	r.pos = f.pos
	r.facing = f.facing
	var claim: Variant = link.take_correction(id)
	if int(_grace.get(id, 0)) > 0:
		_grace[id] -= 1
		return
	if claim == null:
		return
	# The client is the source of truth: its report is taken as it is.
	r.diverged = false
	f.pos = claim.pos
	if f.status == FighterState.Status.FREE:
		f.facing = claim.facing
	r.pos = f.pos
	r.facing = f.facing
