class_name ServerCourtyard
extends RefCounted
## The game server's own copy of a room's courtyard (docs/design/server.md,
## phase 3): a `CombatSim` with the courtyard's walls and one fighter for each
## player, stepped every tick with the inputs that player sent, so where a
## player stands is the sim's word and not their own. A player reports where
## they stood after each input anyway (the clients' replicas ease onto it):
## the server compares it with its fighter. A small difference is the client's
## own world (its training dummy, the others' replicas) and the server's
## fighter eases a little toward it; a big one is a wrong position (a hack, a
## bug) and the player is told where they stand (`WorldLink.correct`), while
## everybody else is shown the server's position until they agree again.
##
## The fighters are replicas (harmless, can't be hit), like the others on a
## client's screen: the courtyard has no fighting between players.

const CONFIG_OWNER := preload("res://scripts/game/courtyard.gd")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

## A report further than this from the server's fighter (sim units, 120
## pixels) is wrong.
const DRIFT_UNITS := 12000
## The most the server's fighter eases toward a report that is not wrong, per
## axis and tick (the sim speaks 100 units a pixel): about 24 pixels a second.
const EASE_UNITS := 40
## Ticks between two corrections to the same player.
const CORRECT_EVERY := 12
## Ticks after a teleport in which the reports (frames from before it) are
## not compared.
const GRACE_TICKS := 60
## Ticks after leaving a dungeon in which the player may arrive at the hall.
const HALL_WINDOW := 1800
## The spots a character may be put at, by the name the client says.
const SPOTS: Array[StringName] = [&"armory", &"gemsmith", &"blacksmith", &"kingdom_bank", &"trainer", &"hall", &"door"]

var sim: CombatSim
var link: WorldLink
## Player id -> that player's fighter in `sim`.
var _fighters := {}
var _presets: Array[FighterStats]
var _base: FighterStats
## Player id -> the character of their account's vault they play (a
## CharacterSheet), or null: what the fighter is built from instead of what the
## player declared (set by the gateway on a server with accounts).
var vault_sheet := Callable()
## Player id -> ticks since they were last corrected.
var _quiet := {}
## Corrections sent so far, for tests and logs.
var corrections := 0
## Player id -> ticks left in which their reports are not compared.
var _grace := {}
## Player id -> ticks since they left a dungeon (kept HALL_WINDOW ticks).
var _out_of_dungeon := {}


func _init(world_link: WorldLink, presets: Array[FighterStats], base: FighterStats) -> void:
	link = world_link
	_presets = presets
	_base = base
	sim = CombatSim.new(CONFIG_OWNER.arena_config(), 1)
	link.simulated = true
	link.joined.connect(_on_joined)
	link.left.connect(_on_left)
	link.updated.connect(_on_updated)
	link.teleport_asked.connect(_on_teleport)
	link.descent_left.connect(func(id: int, _last: int): _out_of_dungeon[id] = 0)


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
	var index := sim.add_fighter(stats, Vector2i.ZERO, facing)
	sim.fighters[index].pos = pos
	_fighters[id] = sim.fighters[index]
	_quiet[id] = CORRECT_EVERY


func _on_joined(id: int) -> void:
	if not _fighters.has(id) and link.remotes.has(id):
		_spawn(id, link.remotes[id].pos, link.remotes[id].facing)


func _on_left(id: int) -> void:
	if _fighters.has(id):
		var index := sim.fighters.find(_fighters[id])
		if index >= 0:
			sim.remove_fighter(index)
		_fighters.erase(id)
		_quiet.erase(id)
		_grace.erase(id)
		_out_of_dungeon.erase(id)


## A player says their character was put at a spot. It is, when they stand on
## a spot of the courtyard (a door, a chest), or are just out of a dungeon and
## the spot is the hall.
func _on_teleport(id: int, name: String) -> void:
	var f: FighterState = _fighters.get(id)
	var at := StringName(name)
	if f == null or not at in SPOTS:
		return
	var here: Vector2i = f.pos / CombatSim.UNITS_PER_PX
	var allowed := not CONFIG_OWNER.spot_at(here).is_empty() or (at == &"hall" and _out_of_dungeon.has(id))
	if not allowed:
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


## One tick: every player's next input is played, then the positions they
## reported are compared with the fighters'.
func step() -> void:
	if _fighters.is_empty():
		return
	var who := {}
	for id in _fighters:
		who[_fighters[id]] = id
	var inputs: Array[SimInput] = []
	for f in sim.fighters:
		var input := NetInput.unpack(link.pull_input(who[f]))
		inputs.append(CONFIG_OWNER.filter_input(input, LAYOUT.in_pen(f.pos / CombatSim.UNITS_PER_PX)))
	sim.step(inputs)
	for id in _fighters:
		_reconcile(id, _fighters[id])


func _reconcile(id: int, f: FighterState) -> void:
	var r: WorldLink.Remote = link.remotes.get(id)
	if r == null:
		return
	r.pos = f.pos
	r.facing = f.facing
	_quiet[id] = int(_quiet.get(id, 0)) + 1
	if _out_of_dungeon.has(id):
		_out_of_dungeon[id] += 1
		if _out_of_dungeon[id] > HALL_WINDOW:
			_out_of_dungeon.erase(id)
	var claim: Variant = link.take_correction(id)
	if int(_grace.get(id, 0)) > 0:
		_grace[id] -= 1
		return
	if claim == null:
		return
	var off: Vector2i = claim.pos - f.pos
	# The pen is fenced and holds the player's own dummy, which the server
	# does not have: a dash at it goes far from where the server's fighter
	# goes. Inside the pen the report is taken as it is.
	if LAYOUT.in_pen(claim.pos / CombatSim.UNITS_PER_PX) and LAYOUT.in_pen(f.pos / CombatSim.UNITS_PER_PX):
		r.diverged = false
		f.pos = claim.pos
		r.pos = f.pos
		return
	if off.x * off.x + off.y * off.y > DRIFT_UNITS * DRIFT_UNITS:
		r.diverged = true
		if _quiet[id] >= CORRECT_EVERY:
			_quiet[id] = 0
			corrections += 1
			link.correct(id, f.pos, f.facing, r.applied)
		return
	r.diverged = false
	f.pos += Vector2i(clampi(off.x, -EASE_UNITS, EASE_UNITS), clampi(off.y, -EASE_UNITS, EASE_UNITS))
	r.pos = f.pos
