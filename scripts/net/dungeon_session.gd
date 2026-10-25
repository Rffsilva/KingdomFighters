class_name DungeonSession
extends RefCounted
## One dungeon run as a deterministic game that the server and every client of
## a party build the same way (docs/design/server.md, dungeon runs on the
## server): the map the DungeonRun makes, the CombatSim, the DungeonRunner and
## one fighter per party member, in party order. It advances one tick at a
## time from the packed inputs of every player (NetInput), so machines that
## are fed the same frames hold the same state. Kingdom mode's dungeon scene
## builds the same things for one player.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

var run: DungeonRun
var map: DungeonMap
var sim: CombatSim
var runner: DungeonRunner
## Party member -> fighter index in the sim.
var fighters: Array[int] = []
## Ticks played.
var ticks := 0


## `sheets` are the party's characters, in the order of `dungeon_run.party`.
func _init(dungeon_run: DungeonRun, sheets: Array[CharacterSheet]) -> void:
	run = dungeon_run
	map = run.make_map()
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	sim = CombatSim.new(config, run.seed_value)
	for i in sheets.size():
		var player := sheets[i].to_preset(CATALOG.presets, BASE)
		# A fallen character stays down: the run is over for them.
		player.refill_on_ko = false
		fighters.append(sim.add_fighter(player, map.tile_to_px(map.start_tiles[mini(i, map.start_tiles.size() - 1)]), 2))
	runner = DungeonRunner.new(map, run.theme, sim, fighters)
	runner.mode = run.mode


## Plays one tick. `packed` holds each party member's NetInput.
func step(packed: Array[int]) -> void:
	var inputs: Array[SimInput] = []
	for i in sim.fighters.size():
		inputs.append(NetInput.unpack(packed[i]) if i < packed.size() else SimInput.new())
	runner.step()
	sim.step(inputs)
	ticks += 1


## Whether the run is over: the dungeon cleared or the whole party fallen.
func is_over() -> bool:
	return runner.finished or runner.failed


func cleared() -> bool:
	return runner.finished


## A short fingerprint of the whole state, to compare machines.
func checksum() -> String:
	return sim.snapshot().md5_text()
