class_name PartySession
extends RefCounted
## Rollback netcode for a party of up to four players (a co-op descent), the
## RollbackSession's idea for N sides: every player runs the same
## deterministic game, plays its own input `input_delay` frames late, guesses
## the others' from their last one, and goes back to a saved state and plays
## the frames again when a real input differs from the guess. The packets
## travel through the host (WorldLink.send_descent_packet), which passes each
## on to all the others: a packet says who sent it, so the host reads none.
##
## The game it drives (see DungeonGame) needs: save() -> Variant, load(Variant),
## step(Array[SimInput]) and checksum() -> int, and must be deterministic.
##
## A player who leaves is `finish()`ed at the last frame the host got from
## them; from there their input is nothing, the same on every side.
##
## Saving the game every frame costs a lot with fifty fighters, so with
## `save_every` above 1 only every Nth frame is saved, and a rollback loads the
## save before the wrong frame and plays the right ones again from there.
##
## Wire format, one string per tick:
##   "side;start;frame;check_frame;check_hash;known0,known1,...;i0,i1,..."
## `start` is the frame of the first input (packed with NetInput) and `known`
## says how many frames of each side's inputs the sender already has, so the
## inputs a player hasn't acknowledged go out again every tick.

## Frames between a press and the sim seeing it.
var input_delay := 2
## Most frames played on a guess before the session waits for a player.
var max_predict := 8
## Every this many frames the players compare a checksum of the confirmed state.
const CHECK_INTERVAL := 30
## Inputs sent per packet, at most.
const MAX_SENT := 40
## A finished player's last frames that never came: after this many ticks the
## session stops waiting for them.
const FINISH_WAIT_TICKS := 120
## Stands for "every frame is known" for a player who has finished.
const FOREVER := 1 << 30
## `_from` of a seat nobody has sat in.
const NEVER := 1 << 30

var local_side: int
var side_count: int
var game
var save_every := 1
## Next frame to simulate.
var frame := 0
## Packets to send, in order: the owner empties it every tick.
var outgoing: Array[String] = []
## First frame where a rollback is needed, or -1.
var pending_rollback := -1
## Frame where the players' states differed, or -1.
var desync_frame := -1
var rollbacks := 0
var frames_resimulated := 0
## Per side: ticks since a packet came (this side's own stays 0).
var silent_ticks: Array[int] = []
## The game as it stood at the frame a newcomer joins, owed to that newcomer by
## this player: {side, frame, state}. The owner sends each and empties it.
var snapshots: Array[Dictionary] = []
## Events (sounds, messages) a rollback's replay made that the first play of
## that frame did not: the owner reads and empties it every tick. Needs a game
## with `step_events() -> Array[Dictionary]`.
var late_events: Array[Dictionary] = []

## Frame -> input the local side presses at that frame (already delayed).
var _local: Dictionary = {}
## Per side: frame -> confirmed input.
var _remote: Array[Dictionary] = []
## Frame -> the inputs of every side the game was played with.
var _used: Dictionary = {}
## Frame -> game state saved before that frame was played.
var _states: Dictionary = {}
## Frame -> the events (as text) its last play made.
var _played_events: Dictionary = {}
## Per side: frames known in a row from frame 0.
var _known: Array[int] = []
## Per side: how many of the local side's frames that side says it has.
var _acked: Array[int] = []
## Per side: the frame its inputs end at once it has finished, or -1.
var _final: Array[int] = []
var _final_waited: Array[int] = []
var _last_input: Array[int] = []
## Per side: the first frame it presses anything (a player who joins later).
var _from: Array[int] = []
## Players on their way in: {side, frame, started, provides}. The game waits at
## their frame until they have sent something (`started`).
var _joins: Array[Dictionary] = []
## Frame -> checksum of the state before that frame, every CHECK_INTERVAL.
var _checks: Dictionary = {}
## Per side: frame -> that side's checksum.
var _remote_checks: Array[Dictionary] = []
## Presses made while the session was waiting: they are not lost.
var _pending_presses := 0


## `present`: which sides have a player (all, when empty); the others are seats
## nobody sits in, whose input is nothing until someone joins.
func _init(game_to_drive, side: int, sides: int, delay := 2, predict := 8, save_interval := 1,
		present: Array = []) -> void:
	game = game_to_drive
	local_side = side
	side_count = sides
	input_delay = delay
	max_predict = predict
	save_every = maxi(save_interval, 1)
	for s in sides:
		_remote.append({})
		_known.append(0)
		_acked.append(0)
		_final.append(-1)
		_final_waited.append(0)
		_last_input.append(0)
		_from.append(0)
		_remote_checks.append({})
		silent_ticks.append(0)
		if not present.is_empty() and not present[s]:
			_final[s] = 0
			_from[s] = NEVER
	for f in input_delay:
		_local[f] = 0


## One physics tick. `local` is the packed input read this tick. Returns true
## when the game advanced a frame.
func update(local: int) -> bool:
	for s in side_count:
		silent_ticks[s] += 1
		if _final[s] >= 0 and _known[s] < _final[s]:
			_final_waited[s] += 1
			if _final_waited[s] > FINISH_WAIT_TICKS:
				_final[s] = _known[s]
	silent_ticks[local_side] = 0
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
		_play(frame, false)
		frame += 1
		advanced = true
	else:
		_apply_rollback()
	_exchange_checks()
	_offer_snapshots()
	_prune()
	_send()
	return advanced


## Frames of side `s` known in a row (everything, once it has finished).
func confirmed(s: int) -> int:
	if s == local_side or (_final[s] >= 0 and _known[s] >= _final[s]):
		return FOREVER
	return _known[s]


## The fewest frames known of any other player.
func min_confirmed() -> int:
	var low := FOREVER
	for s in side_count:
		low = mini(low, confirmed(s))
	return low


func _can_advance() -> bool:
	for j in _joins:
		if not j.started and frame >= j.frame:
			return false
	return frame < min_confirmed() + max_predict


## Player `side` is gone: their input ends at frame `last` (the host's count).
func finish(side: int, last: int) -> void:
	if side == local_side or side < 0 or side >= side_count or _final[side] >= 0:
		return
	_final[side] = last
	if game.has_method("get_up_at"):
		game.get_up_at(last, side)
	# What the game played on a guess past `last` was wrong.
	if _used.has(last) or last < frame:
		_mark_wrong(last)


## Player `side` sits down from frame `at` on (the host's pick, the same for
## everybody). The game waits at that frame until the newcomer has sent
## something; `provides` is true for the one player whose game is handed to
## them (see `snapshots`).
func join(side: int, at: int, provides: bool) -> void:
	if side == local_side or side < 0 or side >= side_count:
		return
	_final[side] = -1
	_final_waited[side] = 0
	_from[side] = at
	_remote[side].clear()
	for k in input_delay:
		_remote[side][at + k] = 0
	_known[side] = at
	_last_input[side] = 0
	while _remote[side].has(_known[side]):
		_known[side] += 1
	_acked[side] = at
	silent_ticks[side] = 0
	_joins = _joins.filter(func(j): return j.side != side)
	_joins.append({"side": side, "frame": at, "started": false, "provides": provides, "sent": false})
	if at < frame:
		_mark_wrong(at)


## The newcomer didn't come after all.
func cancel_join(side: int) -> void:
	for j in _joins:
		if j.side == side and not j.started:
			if game.has_method("cancel_sit"):
				game.cancel_sit(j.frame, side)
			_final[side] = 0
			_from[side] = NEVER
			_remote[side].clear()
			_known[side] = 0
	_joins = _joins.filter(func(j): return j.side != side or j.started)


## This player is the newcomer: the game was handed over (it stands before
## frame `at`) and `present` says who else is playing.
func begin_joined(at: int, present: Array) -> void:
	frame = at
	for s in side_count:
		if s == local_side:
			_from[s] = at
			_final[s] = -1
		elif present[s]:
			_from[s] = 0
			_final[s] = -1
			_known[s] = at
			_acked[s] = at
		else:
			_from[s] = NEVER
			_final[s] = 0
			_known[s] = 0
	for k in input_delay:
		_local[at + k] = 0
	_states[at] = game.save()


## The newest saved state every input before it is known for: {frame, state}
## (a game that can be kept and come back to), or {} when there is none.
func settled_state() -> Dictionary:
	var up_to := mini(min_confirmed(), frame)
	var best := -1
	for f in _states.keys():
		if f <= up_to and f > best:
			best = f
	if best < 0:
		return {}
	return {"frame": best, "state": _states[best]}


## Whether `side` has a player right now.
func is_seated(side: int) -> bool:
	return _from[side] != NEVER and (_final[side] < 0 or frame < _final[side])


## Whether player `side` has finished (left).
func has_finished(side: int) -> bool:
	return _final[side] >= 0


## Hands the game to the players who joined: when this session is the one
## whose job it is, and the game stands at their frame with every input before it
## known, it saves the game for them.
func _offer_snapshots() -> void:
	if pending_rollback >= 0:
		return
	for j in _joins:
		if not j.provides or j.sent or min_confirmed() < j.frame:
			continue
		if frame == j.frame:
			j.sent = true
			snapshots.append({"side": j.side, "frame": j.frame, "state": game.save()})
		elif frame > j.frame and _states.has(j.frame):
			j.sent = true
			snapshots.append({"side": j.side, "frame": j.frame, "state": _states[j.frame]})


func _mark_wrong(f: int) -> void:
	pending_rollback = f if pending_rollback < 0 else mini(pending_rollback, f)


func _apply_rollback() -> void:
	if pending_rollback < 0:
		return
	var from := pending_rollback
	pending_rollback = -1
	var base := from - from % save_every
	if from >= frame or not _states.has(base):
		return
	rollbacks += 1
	game.load(_states[base])
	for f in range(base, frame):
		_play(f, f < from)
		frames_resimulated += 1


## Saves the state before frame `f` (every `save_every` frames), then plays
## it. A `replay` of a frame before the wrong one uses what was played.
func _play(f: int, replay: bool) -> void:
	if f % save_every == 0 and not (replay and _states.has(f)):
		_states[f] = game.save()
	if f % CHECK_INTERVAL == 0 and not replay:
		_checks[f] = game.checksum()
	var used: Array[int] = []
	var inputs: Array[SimInput] = []
	for s in side_count:
		var v: int
		if s == local_side:
			v = _local.get(f, 0)
		elif replay and _used.has(f):
			v = _used[f][s]
		else:
			v = _input_of(s, f)
		used.append(v)
		inputs.append(NetInput.unpack(v))
	_used[f] = used
	game.step(inputs)
	if game.has_method("step_events"):
		_note_events(f, replay)


## Keeps what frame `f` just made. A play of a frame that was played before
## (a rollback's replay) hands on the events the earlier play didn't make; the
## view already heard the others. A `replay` of the frames before the wrong
## one changes nothing.
func _note_events(f: int, replay: bool) -> void:
	if replay and _played_events.has(f):
		return
	var texts: Array[String] = []
	var made: Array[Dictionary] = game.step_events()
	for e in made:
		texts.append(str(e))
	if _played_events.has(f):
		for i in made.size():
			if not texts[i] in _played_events[f]:
				late_events.append(made[i])
	_played_events[f] = texts


## What side `s` presses at frame `f`: the real input, nothing once they have
## finished, else a guess from their last one.
func _input_of(s: int, f: int) -> int:
	if f < _from[s]:
		return 0
	if _remote[s].has(f):
		return _remote[s][f]
	if _final[s] >= 0 and f >= _final[s]:
		return 0
	return NetInput.predict(_last_input[s])


## Takes a packet from another player (relayed by the host). Late, repeated or
## lost ones are fine.
func receive(packet: String) -> void:
	var parts := packet.split(";")
	if parts.size() < 7:
		return
	var s := int(parts[0])
	if s < 0 or s >= side_count or s == local_side:
		return
	silent_ticks[s] = 0
	for j in _joins:
		if j.side == s:
			j.started = true
	var start := int(parts[1])
	var counts := parts[5].split(",")
	if counts.size() == side_count:
		_acked[s] = maxi(_acked[s], int(counts[local_side]))
	if int(parts[3]) >= 0:
		_remote_checks[s][int(parts[3])] = int(parts[4])
	if parts[6] != "":
		var values := parts[6].split(",")
		for k in values.size():
			_store_remote(s, start + k, int(values[k]))
	while _remote[s].has(_known[s]):
		_last_input[s] = _remote[s][_known[s]]
		_known[s] += 1


func _store_remote(s: int, f: int, v: int) -> void:
	if f < _known[s] or _remote[s].has(f):
		return
	_remote[s][f] = v
	# The game already played this frame on a guess, and guessed wrong.
	if _used.has(f) and _used[f][s] != v:
		_mark_wrong(f)


## Compares the checksums of confirmed states with the other players'.
func _exchange_checks() -> void:
	for s in side_count:
		for f in _remote_checks[s].keys():
			if _checks.has(f) and f <= min_confirmed():
				if _checks[f] != _remote_checks[s][f] and desync_frame < 0:
					desync_frame = f
				_remote_checks[s].erase(f)


func _send() -> void:
	var last := frame + input_delay - 1
	var low_ack := FOREVER
	for s in side_count:
		if s != local_side and _final[s] < 0:
			low_ack = mini(low_ack, _acked[s])
	# Alone in the game nobody acknowledges anything, but the server's referee
	# still follows the inputs: the newest ones go out every tick.
	if low_ack == FOREVER:
		low_ack = maxi(last + 1 - MAX_SENT, 0)
	var first := maxi(low_ack, last + 1 - MAX_SENT)
	var values: Array[String] = []
	for f in range(first, last + 1):
		values.append(str(_local.get(f, 0)))
	var counts: Array[String] = []
	for s in side_count:
		counts.append(str(_known[s]))
	# The newest checksum of a state that came from real inputs only.
	var check_frame := -1
	var up_to := min_confirmed()
	for f in _checks.keys():
		if f <= up_to and f > check_frame:
			check_frame = f
	outgoing.append("%d;%d;%d;%d;%d;%s;%s" % [local_side, first, frame, check_frame,
		_checks.get(check_frame, 0), ",".join(counts), ",".join(values)])


func _prune() -> void:
	# Keep what a rollback can still ask for: from the lowest unconfirmed
	# frame, back to the save before it.
	var low := mini(min_confirmed(), frame) - 1
	var base := low - low % save_every
	for f in _states.keys():
		if f < base:
			_states.erase(f)
	for f in _used.keys():
		if f < base:
			_used.erase(f)
			_played_events.erase(f)
	for s in side_count:
		for f in _remote[s].keys():
			if f < base:
				_remote[s].erase(f)
	var sent_to := FOREVER
	for s in side_count:
		if s != local_side and _final[s] < 0:
			sent_to = mini(sent_to, _acked[s])
	if sent_to == FOREVER:
		sent_to = maxi(frame + input_delay - MAX_SENT, 0)
	for f in _local.keys():
		if f < mini(sent_to, base) - 1:
			_local.erase(f)
	for f in _checks.keys():
		if f < low - CHECK_INTERVAL * 4:
			_checks.erase(f)
	for s in side_count:
		for f in _remote_checks[s].keys():
			if f < low - CHECK_INTERVAL * 4:
				_remote_checks[s].erase(f)


## Frames behind the real inputs the game is playing on a guess.
func predicted_frames() -> int:
	var low := min_confirmed()
	return maxi(frame - low, 0) if low != FOREVER else 0
