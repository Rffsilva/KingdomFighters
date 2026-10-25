class_name DungeonGame
extends RefCounted
## A co-op descent as one deterministic game the PartySession can save, load
## and step: the dungeon's map, the CombatSim with every player's fighter and
## the monsters, and the DungeonRunner that wakes, locks and counts. Every
## player's game builds the same one from the same DungeonRun and the same
## fighters, so it is the same everywhere (integers only, seeded by the run).
##
## Fighter `side` of the sim is the player `side` of the party; the monsters
## come after them. The sim has no networking and the runner no input: the
## session hands `step()` every player's input for the tick.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")

var run: DungeonRun
var map: DungeonMap
var sim: CombatSim
var runner: DungeonRunner


## `presets`: each player's fighter, in party order (they stand at the map's
## start tiles in that order). A fallen character stays down: the run is
## over for it, unless a teammate breaks its tombstone (a party of two or
## more; alone, a fall ends the run).
func _init(dungeon_run: DungeonRun, presets: Array[FighterStats]) -> void:
	run = dungeon_run
	map = run.make_map()
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	sim = CombatSim.new(config, run.seed_value)
	var players: Array[int] = []
	for i in presets.size():
		presets[i].refill_on_ko = false
		presets[i].tombstone = presets.size() > 1
		players.append(sim.add_fighter(presets[i], map.tile_to_px(map.start_tiles[i % map.start_tiles.size()]), 2))
	runner = DungeonRunner.new(map, run.theme, sim, players)
	runner.mode = run.mode


## One tick: `inputs[i]` is player i's.
func step(inputs: Array[SimInput]) -> void:
	runner.step()
	sim.step(inputs)


## What the last step made: the sim's events and the runner's.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(runner.events)
	return out


# --- What the PartySession needs ---

func save() -> Dictionary:
	return {"sim": sim.save_state(), "runner": runner.save()}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	runner.load(state.runner)


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d" % [sim.snapshot(), runner.checksum()]).hash()
