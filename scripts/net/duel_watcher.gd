class_name DuelWatcher
extends RefCounted
## What a spectator plays of a duel: the same OnlineMatch the two duelists
## fight, driven only by their confirmed inputs. The host passes each
## duelist's rollback packets on (WorldLink.duel_watch_packet); a packet is
## "start;ack;frame;...;i0,i1,...", the sender's input for each frame from
## `start` on. The match is deterministic, so once both sides' input for a
## frame is here the spectator plays it and sees the duel as the duelists
## do, a few frames late. A few frames are held back first so a slow packet
## doesn't stutter it, and it plays faster when it falls behind. It needs the
## packets from the first frame on: someone who comes in mid duel sees the
## next one.

## Frames held back before it starts, and after running dry.
const JITTER_FRAMES := 4
## Behind by more than this many frames, it plays two a tick.
const CATCH_UP_FRAMES := 8

var match_state: OnlineMatch
## Next frame to play.
var frame := 0

## Per side: frame -> input, and how many frames are known in a row from 0.
var _inputs: Array[Dictionary] = [{}, {}]
var _known: Array[int] = [0, 0]
var _playing := false


## Same arguments as Duel (without the sides): `presets` P1 and P2.
func _init(match_seed: int, presets: Array[FighterStats], starts: Array, arena: SimConfig) -> void:
	var start_sets: Array[int] = [0, 0]
	match_state = OnlineMatch.new(match_seed, presets, Duel.ROUNDS, start_sets, arena, starts)


## A duelist's packet (`side` 0 for P1, 1 for P2).
func receive(side: int, packet: String) -> void:
	var parts := packet.split(";")
	if side < 0 or side > 1 or parts.size() < 9 or parts[8] == "":
		return
	var start := int(parts[0])
	var values := parts[8].split(",")
	for k in values.size():
		var f := start + k
		if f >= _known[side] and not _inputs[side].has(f):
			_inputs[side][f] = int(values[k])
	while _inputs[side].has(_known[side]):
		_known[side] += 1


## Frames known for both sides and not yet played.
func buffered() -> int:
	return mini(_known[0], _known[1]) - frame


## Plays what is due this tick; true when the match advanced.
func step() -> bool:
	if match_state.finished:
		return false
	var ready := buffered()
	if not _playing:
		if ready < JITTER_FRAMES:
			return false
		_playing = true
	if ready <= 0:
		_playing = false
		return false
	for k in 2 if ready > CATCH_UP_FRAMES else 1:
		if buffered() > 0:
			_play()
	return true


func _play() -> void:
	var inputs: Array[SimInput] = [NetInput.unpack(_inputs[0][frame]), NetInput.unpack(_inputs[1][frame])]
	match_state.step(inputs)
	for side in 2:
		_inputs[side].erase(frame)
	frame += 1
