class_name OnlineMatch
extends RefCounted
## The online Versus match as one deterministic game the RollbackSession can
## save, load and step: the sim plus the round flow (round wins, the pause
## after a KO, the next round). Same rules as Versus: a KO wins the round (a
## double KO is a draw), each side's Super gauge carries over, and the first
## side to `rounds_to_win` takes the match. Both players are humans, so no AI.
##
## Everything here is integers and the same on both peers: the host picks
## `seed` and both sides build the same match from it.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The base fighter every side starts from; the preset dresses it.
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const Versus := preload("res://scripts/game/versus.gd")
const START_POS := [Vector2i(-120, 0), Vector2i(120, 0)]
const START_FACING := [0, 4]
## Ticks between the KO and the next round, or the end of the match.
const END_DELAY := 120

var sim: CombatSim
var rounds_to_win: int
var wins: Array[int] = [0, 0]
var round_number := 1
## Ticks since the round was decided, or -1 while it's on.
var over_ticks := -1
## The match is won: it stops advancing.
var finished := false
## Who won the last round: 0, 1, or -1 for none yet / a draw.
var last_round_winner := -1
var draw := false

var _seed: int
var _presets: Array[FighterStats] = []
var _start_set: Array[int] = [0, 0]
var _arena: SimConfig
var _starts: Array


## `presets`: the FighterStats picked by each side (P1, P2); `start_sets`: the weapon set (0 or 1) each starts every round with.
## `arena` and `starts` (pixels) set where it is fought: the default arena, or e.g. the castle's dueling ground.
func _init(match_seed: int, presets: Array[FighterStats], rounds := 2, start_sets: Array[int] = [0, 0],
		arena: SimConfig = CONFIG, starts: Array = START_POS) -> void:
	_seed = match_seed
	_presets = presets
	_start_set = start_sets
	_arena = arena
	_starts = starts
	rounds_to_win = rounds
	_start_round([0, 0])


func _start_round(gauges: Array) -> void:
	sim = CombatSim.new(_arena, _seed + round_number * 7919)
	for side in 2:
		var stats: FighterStats = PLAYER.duplicate()
		Versus.dress(stats, _presets[side])
		stats.refill_on_ko = false
		sim.add_fighter(stats, _starts[side], START_FACING[side])
		sim.fighters[side].super_milli = mini(gauges[side], sim.super_max_milli())
		sim.fighters[side].weapon_set = _start_set[side]
	over_ticks = -1
	last_round_winner = -1
	draw = false


func step(inputs: Array[SimInput]) -> void:
	if finished:
		return
	sim.step(inputs)
	_check_ko()


func _check_ko() -> void:
	if over_ticks >= 0:
		over_ticks += 1
		if over_ticks == END_DELAY:
			if match_winner() != -1:
				finished = true
			else:
				round_number += 1
				_start_round(sim.fighters.map(func(f): return f.super_milli))
		return
	var down := sim.fighters.map(func(f): return f.status == FighterState.Status.KO)
	if not down.has(true):
		return
	over_ticks = 0
	if not down.has(false):
		draw = true
		return
	last_round_winner = 1 if down[0] else 0
	wins[last_round_winner] += 1


## The side that has won the match, or -1 while it's on.
func match_winner() -> int:
	for side in 2:
		if wins[side] >= rounds_to_win:
			return side
	return -1


## The big text across the arena between rounds, or "".
func banner() -> String:
	if over_ticks < 0:
		return ""
	if draw:
		return "Draw"
	if match_winner() != -1:
		return "P%d wins  %d - %d" % [last_round_winner + 1, wins[0], wins[1]]
	return "P%d wins round %d" % [last_round_winner + 1, round_number]


# --- What the RollbackSession needs ---

## The whole state of the match. The sim object itself is replaced at every
## round start, so it is saved by value and loaded into a fresh round's sim.
func save() -> Dictionary:
	return {"sim": sim.save_state(), "wins": wins.duplicate(), "round": round_number, "over": over_ticks,
		"finished": finished, "winner": last_round_winner, "draw": draw}


func load(state: Dictionary) -> void:
	if round_number != state.round:
		round_number = state.round
		_start_round([0, 0])
	sim.load_state(state.sim)
	wins = state.wins.duplicate()
	over_ticks = state.over
	finished = state.finished
	last_round_winner = state.winner
	draw = state.draw


## A number that is the same on both peers when the match state is.
func checksum() -> int:
	return ("%s|%s|%d|%d|%s|%d" % [sim.snapshot(), wins, round_number, over_ticks, finished, last_round_winner]).hash()
