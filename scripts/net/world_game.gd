class_name WorldGame
extends RefCounted
## An online Open World party as one deterministic game the PartySession can save and step (docs/design/goblin-lands.md,
## Online): the outing's map, the CombatSim with the four seats' fighters and the soldiers the WorldRunner brings in,
## and the runner itself (camps, patrols, field bosses, the god's fight). It has the shape of DungeonGame: seats the
## party's players sit in, a player who leaves gets up at the frame their inputs end at. Every player's game builds the
## same one from the same WorldRun and the same characters, so it is the same everywhere (integers only).
##
## Fighter `seat` of the sim is the player of that seat; the soldiers come after the four. Not in yet: a player joining
## an outing already under way (the party that stood at the gate goes out together).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const SEATS := DungeonRun.MAX_PARTY
## A run's `theme` in a descent setup that stands for the Open World (the dungeons are the indexes of
## DungeonRun.THEMES, 101 is Survivors).
const WORLD_KIND := 102
## The setup's `level` says which region: 0 the Scrapmoor, 1 the god's arena.
const REGION_SCRAPMOOR := 0
const REGION_ARENA := 1
## Where an empty seat's fighter waits (pixels past the map's corner).
const AWAY_PX := 9000
## How long a fallen party lies before the game stands it up at the outpost.
const FALL_TICKS := 150

var run: WorldRun
var map: WorldMap
var sim: CombatSim
var runner: WorldRunner
var _empty: Array[FighterStats] = []
## Tick -> [seat] of the players who get up at that tick. Not part of the saved state: a game that goes back plays
## them again.
var _gets_up := {}
## Ticks left of a fall (0: the party stands).
var fall_left := 0
## Events of the game itself (the party stood up) for the scene.
var events: Array[Dictionary] = []


## `sheets`: each player's character in seat order (null leaves a seat empty).
func _init(world_run: WorldRun, sheets: Array) -> void:
	run = world_run
	var count := 0
	var lead: CharacterSheet = null
	for sheet in sheets:
		if sheet != null:
			count += 1
			if lead == null:
				lead = sheet
	map = run.make_map(maxi(count, 1), lead)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	sim = CombatSim.new(config, run.seed_value)
	sim.cache_stats = true
	var players: Array[int] = []
	var level := 1
	for i in SEATS:
		_empty.append(_empty_seat())
		if i < sheets.size() and sheets[i] != null:
			var stats: FighterStats = sheets[i].to_preset(CATALOG.presets, BASE)
			stats.refill_on_ko = false
			stats.replica = false
			level = maxi(level, sheets[i].level)
			players.append(sim.add_fighter(stats, map.spawn + Vector2i(60 * players.size(), 0), 2))
		else:
			players.append(sim.add_fighter(_empty[i], Vector2i(AWAY_PX, AWAY_PX), 2))
			_stand_down(players[i])
	runner = WorldRunner.new(map, sim, players, level)
	for i in SEATS:
		runner.seated[i] = i < sheets.size() and sheets[i] != null


## An empty seat's fighter: harmless, down, out of the way.
func _empty_seat() -> FighterStats:
	var stats := BASE.duplicate()
	stats.replica = true
	stats.refill_on_ko = false
	return stats


func _stand_down(slot: int) -> void:
	var f := sim.fighters[slot]
	f.health_milli = 0
	f.status = FighterState.Status.KO


## One tick: `inputs[i]` is seat i's.
func step(inputs: Array[SimInput]) -> void:
	events.clear()
	_seat_changes()
	runner.step()
	_fall()
	sim.step(inputs)


## A whole party down on the moor lies a while, then wakes at the outpost (the god's arena ends the outing instead).
func _fall() -> void:
	if not runner.failed or map.arena:
		return
	if fall_left == 0:
		fall_left = FALL_TICKS
	fall_left -= 1
	if fall_left == 0:
		runner.respawn_party()
		events.append({"type": "stood_up"})


func place_of(seat: int) -> Vector3i:
	var f := sim.fighters[runner.players[seat]]
	return Vector3i(f.pos.x, f.pos.y, f.facing)


## Puts seat `seat`'s character where its own player's game had it (PartySession: a player's own character never
## rewinds).
func put(seat: int, place: Vector3i) -> void:
	var f := sim.fighters[runner.players[seat]]
	f.pos = Vector2i(place.x, place.y)
	f.facing = place.z


## What the last step made: the sim's events and the runner's.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(runner.events)
	out.append_array(events)
	return out


func save() -> Dictionary:
	return {"sim": sim.save_state(), "runner": runner.save(), "fall": fall_left}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	runner.load(state.runner)
	fall_left = state.fall


## The player in `seat` is gone from tick `tick` on.
func get_up_at(tick: int, seat: int) -> void:
	if not _gets_up.has(tick):
		_gets_up[tick] = []
	if not seat in _gets_up[tick]:
		_gets_up[tick].append(seat)


func _seat_changes() -> void:
	if not _gets_up.has(sim.tick):
		return
	var seats: Array = _gets_up[sim.tick]
	seats.sort()
	for seat in seats:
		var slot := runner.players[seat]
		var blank := FighterState.new(_empty[seat], sim.rules)
		blank.pos = Vector2i(AWAY_PX, AWAY_PX) * CombatSim.UNITS_PER_PX
		blank.facing = 2
		StateUtil.write(sim.fighters[slot], StateUtil.read(blank))
		_stand_down(slot)
		runner.seated[seat] = false


func is_seated(seat: int) -> bool:
	return runner.seated[seat]


func seated_players() -> Array[int]:
	var out: Array[int] = []
	for i in SEATS:
		if runner.seated[i]:
			out.append(i)
	return out


## Whether the outing is over for the whole party (everyone fell in the arena, or the runner failed).
func over() -> bool:
	return runner.failed


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d|%d" % [sim.snapshot(), runner.checksum(), fall_left]).hash()
