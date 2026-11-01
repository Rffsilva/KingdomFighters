class_name RollbackSession
extends RefCounted
## Rollback netcode for two players, over any transport that can send a
## string to the other side (unordered, lossy and late are all fine).
##
## Both sides run the same deterministic game. Each tick the session takes the
## local input, plays it `input_delay` frames later, guesses the other side's
## input from the last one it saw, and steps the game. When the real input of
## an earlier frame arrives and differs from the guess, the session loads the
## state saved before that frame and plays the frames again with the truth.
## If it is `max_predict` frames ahead of what it knows, it waits.
##
## The game it drives (see OnlineMatch) needs: save() -> Variant, load(Variant),
## step(Array[SimInput]) and checksum() -> int, and must be deterministic.
##
## Wire format, one string per tick:
##   "start;ack;frame;sent_ms;echo_ms;held_ms;check_frame;check_hash;i0,i1,..."
## `start` is the frame of the first input (packed with NetInput) and `ack` is
## how many of the other side's frames this side already has, so the inputs
## the other side hasn't acknowledged go out again every tick.

## Frames between a press and the sim seeing it (the cost of a smooth rollback).
var input_delay := 2
## Most frames played on a guess before the session waits for the other side.
var max_predict := 8
## Every this many frames both sides compare a checksum of the confirmed state.
const CHECK_INTERVAL := 30
## Inputs sent per packet, at most.
const MAX_SENT := 40
## Frames of lead (over what the other side is expected to be at) that make a
## tick wait, so two clocks that drift don't pile up guesses.
const MAX_LEAD := 2

var local_side: int
var game
## Next frame to simulate.
var frame := 0
## Packets to send, in order: the owner empties it every tick.
var outgoing: Array[String] = []
## First frame where a rollback is needed, or -1.
var pending_rollback := -1
## Frame where the two sides' states differed, or -1.
var desync_frame := -1
var rollbacks := 0
var frames_resimulated := 0
## Round trip in ms, from the packets' echoes (-1 until measured).
var rtt_ms := -1

## Frame -> input the local side presses at that frame (already delayed).
var _local: Dictionary = {}
## Frame -> confirmed input of the other side.
var _remote: Dictionary = {}
## Frame -> input of the other side the game was played with.
var _used: Dictionary = {}
## Frame -> game state saved before that frame was played.
var _states: Dictionary = {}
## Frames of the other side known in a row from frame 0.
var _remote_known := 0
## Frames of the local side the other side has told us it has.
var _remote_ack := 0
var _last_remote_input := 0
## Frame -> checksum of the state before that frame, every CHECK_INTERVAL.
var _checks: Dictionary = {}
var _remote_checks: Dictionary = {}
## The other side's frame in its last packet, and the ticks since.
var _remote_frame := 0
var _since_packet := 0
var _heard := false
var _echo_ms := 0
var _echo_at_ms := 0
var _skipped_last := false
## Presses made while the session was waiting: they are not lost.
var _pending_presses := 0
## Ticks since a packet arrived, to tell a dropped connection.
var silent_ticks := 0


func _init(game_to_drive, side: int, delay := 2, predict := 8) -> void:
	game = game_to_drive
	local_side = side
	input_delay = delay
	max_predict = predict
	for f in input_delay:
		_local[f] = 0


## One physics tick. `local` is the packed input read this tick; `now_ms` is
## a monotonic clock in ms. Returns true when the game advanced a frame.
func update(local: int, now_ms: int) -> bool:
	silent_ticks += 1
	_since_packet += 1
	# Taps made while waiting still count once the session moves again.
	var held_mask := (1 << (NetInput.DIR_BITS + NetInput.BUTTONS.size() + NetInput.PICK_BITS)) - 1
	var press_mask := held_mask & ~(((1 << NetInput.DIR_BITS) - 1) | (1 << NetInput.HELD_BIT))
	_pending_presses |= local & press_mask
	var advanced := false
	if _can_advance():
		var sampled := (local & ~press_mask) | _pending_presses
		_pending_presses = 0
		_local[frame + input_delay] = sampled
		_apply_rollback()
		_play_current()
		advanced = true
		_skipped_last = false
	else:
		_skipped_last = true
		_apply_rollback()
	_exchange_checks()
	_prune()
	_send(now_ms)
	return advanced


func _can_advance() -> bool:
	if frame >= _remote_known + max_predict:
		return false
	# Ahead of the other side's clock: wait a tick (never two in a row).
	if _heard and not _skipped_last and _lead() >= MAX_LEAD:
		return false
	return true


## How many frames this side is ahead of where the other side is by now.
func _lead() -> int:
	var one_way_ticks := 0 if rtt_ms < 0 else rtt_ms * CombatSim.TICKS_PER_SECOND / 2000
	return frame - (_remote_frame + one_way_ticks + _since_packet)


func _apply_rollback() -> void:
	if pending_rollback < 0:
		return
	var from := pending_rollback
	pending_rollback = -1
	if from >= frame or not _states.has(from):
		return
	rollbacks += 1
	game.load(_states[from])
	for f in range(from, frame):
		_play(f)
		frames_resimulated += 1


func _play_current() -> void:
	_play(frame)
	frame += 1


## Saves the state before frame `f`, then plays it.
func _play(f: int) -> void:
	_states[f] = game.save()
	if f % CHECK_INTERVAL == 0:
		_checks[f] = game.checksum()
	var theirs: int = _remote[f] if _remote.has(f) else NetInput.predict(_last_remote_input)
	_used[f] = theirs
	var inputs: Array[SimInput] = [null, null]
	inputs[local_side] = NetInput.unpack(_local.get(f, 0))
	inputs[1 - local_side] = NetInput.unpack(theirs)
	game.step(inputs)


## Takes a packet from the other side. Late, repeated or lost ones are fine.
func receive(packet: String, now_ms: int) -> void:
	var parts := packet.split(";")
	if parts.size() < 9:
		return
	silent_ticks = 0
	var start := int(parts[0])
	_remote_ack = maxi(_remote_ack, int(parts[1]))
	var their_frame := int(parts[2])
	if not _heard or their_frame >= _remote_frame:
		_remote_frame = their_frame
		_since_packet = 0
	_heard = true
	_echo_ms = int(parts[3])
	_echo_at_ms = now_ms
	var echoed := int(parts[4])
	if echoed > 0:
		var rtt := now_ms - echoed - int(parts[5])
		if rtt >= 0:
			rtt_ms = rtt if rtt_ms < 0 else (rtt_ms * 3 + rtt) / 4
	if int(parts[6]) >= 0:
		_remote_checks[int(parts[6])] = int(parts[7])
	if parts[8] != "":
		var values := parts[8].split(",")
		for k in values.size():
			_store_remote(start + k, int(values[k]))
	while _remote.has(_remote_known):
		_last_remote_input = _remote[_remote_known]
		_remote_known += 1


func _store_remote(f: int, v: int) -> void:
	if f < _remote_known or _remote.has(f):
		return
	_remote[f] = v
	# The game already played this frame on a guess, and guessed wrong.
	if _used.has(f) and _used[f] != v:
		pending_rollback = f if pending_rollback < 0 else mini(pending_rollback, f)


## Compares the checksums of confirmed states with the other side's.
func _exchange_checks() -> void:
	for f in _remote_checks.keys():
		if _checks.has(f) and f <= _remote_known:
			if _checks[f] != _remote_checks[f] and desync_frame < 0:
				desync_frame = f
			_remote_checks.erase(f)


func _send(now_ms: int) -> void:
	var last := frame + input_delay - 1
	var first := maxi(_remote_ack, last + 1 - MAX_SENT)
	var values: Array[String] = []
	for f in range(first, last + 1):
		values.append(str(_local.get(f, 0)))
	# The newest checksum of a state that came from real inputs only.
	var check_frame := -1
	for f in _checks.keys():
		if f <= _remote_known and f > check_frame:
			check_frame = f
	var held := now_ms - _echo_at_ms if _echo_ms > 0 else 0
	outgoing.append("%d;%d;%d;%d;%d;%d;%d;%d;%s" % [first, _remote_known, frame, now_ms, _echo_ms, held,
		check_frame, _checks.get(check_frame, 0), ",".join(values)])


func _prune() -> void:
	# Keep what a rollback can still ask for.
	var keep_from := mini(_remote_known, frame) - 1
	for f in _states.keys():
		if f < keep_from:
			_states.erase(f)
			_used.erase(f)
			_remote.erase(f)
	for f in _local.keys():
		if f < mini(_remote_ack, keep_from) - 1:
			_local.erase(f)
	for f in _checks.keys():
		if f < keep_from - CHECK_INTERVAL * 4:
			_checks.erase(f)
	for f in _remote_checks.keys():
		if f < keep_from - CHECK_INTERVAL * 4:
			_remote_checks.erase(f)


## Frames behind the real inputs the game is playing on a guess.
func predicted_frames() -> int:
	return maxi(frame - _remote_known, 0)
