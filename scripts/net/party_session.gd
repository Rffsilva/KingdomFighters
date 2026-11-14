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
## **A player's own character never rewinds** (2026-11-01, Ricardo: no rollback
## on laggy people). With a game that has `place_of(side) -> Vector3i` and
## `put(side, Vector3i)`, each player's game writes down where its own
## character stood (x, y, facing) the first time it played a frame, sends it
## with its inputs, and every game puts that character there after that frame,
## a rollback's replay too: a late input moves the monsters and the others,
## never your own character on your screen, and every game still agrees. A side's
## frame is confirmed once both its input and its place are known.
##
## Wire format, one string per tick:
##   "side;start;frame;check_frame;check_hash;k0/p0,k1/p1,...;i0,i1,...;pstart:x/y/f,..."
## `start` is the frame of the first input (packed with NetInput), `k` and `p`
## say how many frames of each side's inputs and places the sender already has,
## so what a player hasn't acknowledged goes out again every tick, and `pstart`
## is the frame of the first place (the last field is empty for a game without
## places).

## Frames between a press and the sim seeing it.
var input_delay := 2
## The delay this session started with: what a newcomer's first frames are
## made of (they send their own, whatever this player's delay has grown to).
var base_delay := 2
## Adaptive delay (Proposed, 2026-11-01): when a frame of the game costs over
## `heavy_step_ms` to play and the game keeps running more than `input_delay`
## frames ahead of the real inputs (so rollbacks replay heavy frames), this
## player's delay grows by one, up to `max_delay`, at most every
## ADAPT_TICKS. It never shrinks. Only this player's own inputs are
## later; the others see ordinary inputs. 0 turns it off.
var heavy_step_ms := 0.0
var max_delay := 6
const ADAPT_TICKS := 90
var step_ms_average := 0.0
var delay_raises := 0
var _adapt_wait := 0
var _raise_delay := 0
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

## Evening the clocks: a player who did not wait while another did (a link gone
## quiet, a slow frame) would stay that far ahead for the rest of the run and
## guess that many frames of the others. One who is more than `even_slack` frames
## ahead of the slowest player lets one tick in `even_every` pass without a frame.
var even_slack := 2
var even_every := 8
## A lead older than this many ticks (no packet since) is not acted on.
var even_fresh_ticks := 10
## Ticks this player let pass to even the clocks.
var evened := 0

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
## Per side: twice the frames this player is ahead of that one (both ends see the
## same link delay, so it cancels), as of its last packet.
var _lead: Array[int] = []
var _even_wait := 0
## Players on their way in: {side, frame, started, provides}. The game waits at
## their frame until they have sent something (`started`).
var _joins: Array[Dictionary] = []
## Frame -> checksum of the state before that frame, every CHECK_INTERVAL.
var _checks: Dictionary = {}
## Per side: frame -> that side's checksum.
var _remote_checks: Array[Dictionary] = []
## Presses made while the session was waiting: they are not lost.
var _pending_presses := 0
var _pending_order := 0
## Whether a new session puts each player's own character where its own game
## had it (with a game that has places). The tests that compare a party with a
## game played with no network turn it off: with it, a player's guess at the
## others is part of the result.
static var own_places := true
## Whether this session does: `own_places` and a game with `place_of` / `put`.
var _places_on := false
## Frame -> where this player's character stood after the first play of that frame.
var _local_place: Dictionary = {}
## Per side: frame -> the place its player's game sent.
var _remote_place: Array[Dictionary] = []
## Frame -> every side's place after that frame was played.
var _used_place: Dictionary = {}
## Per side: frames of places known in a row.
var _placed: Array[int] = []
## Per side: how many of the local side's places that side says it has.
var _place_acked: Array[int] = []


## `present`: which sides have a player (all, when empty); the others are seats
## nobody sits in, whose input is nothing until someone joins.
func _init(game_to_drive, side: int, sides: int, delay := 2, predict := 8, save_interval := 1,
		present: Array = []) -> void:
	game = game_to_drive
	local_side = side
	side_count = sides
	input_delay = delay
	base_delay = delay
	max_predict = predict
	save_every = maxi(save_interval, 1)
	_places_on = own_places and game.has_method("place_of") and game.has_method("put")
	for s in sides:
		_remote.append({})
		_remote_place.append({})
		_placed.append(0)
		_place_acked.append(0)
		_known.append(0)
		_acked.append(0)
		_final.append(-1)
		_final_waited.append(0)
		_last_input.append(0)
		_from.append(0)
		_remote_checks.append({})
		_lead.append(0)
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
		if _final[s] >= 0 and _known_both(s) < _final[s]:
			_final_waited[s] += 1
			if _final_waited[s] > FINISH_WAIT_TICKS:
				_final[s] = _known_both(s)
	silent_ticks[local_side] = 0
	# Taps made while waiting still count once the session moves again.
	var held_mask := (1 << (NetInput.DIR_BITS + NetInput.BUTTONS.size() + NetInput.PICK_BITS)) - 1
	var press_mask := held_mask & ~(((1 << NetInput.DIR_BITS) - 1) | (1 << NetInput.HELD_BIT))
	_pending_presses |= local & press_mask
	# An order (Battles) is a press too, but a value: the last one given while waiting wins.
	if local & NetInput.ORDER_MASK != 0:
		_pending_order = local & NetInput.ORDER_MASK
	var advanced := false
	if _can_advance() and not _evens():
		var sampled := (local & ~press_mask & ~NetInput.ORDER_MASK) | _pending_presses | _pending_order
		_pending_presses = 0
		_pending_order = 0
		if _raise_delay > 0:
			# The frames the longer delay skips repeat what is held.
			for k in _raise_delay:
				_local[frame + input_delay + k] = sampled & ~press_mask & ~NetInput.ORDER_MASK
			input_delay += _raise_delay
			_raise_delay = 0
			delay_raises += 1
		_local[frame + input_delay] = sampled
		_apply_rollback()
		_play(frame, false)
		frame += 1
		advanced = true
	else:
		_apply_rollback()
	_consider_delay()
	_exchange_checks()
	_offer_snapshots()
	_prune()
	_send()
	return advanced


func _consider_delay() -> void:
	if heavy_step_ms <= 0:
		return
	_adapt_wait += 1
	if _adapt_wait < ADAPT_TICKS:
		return
	_adapt_wait = 0
	if step_ms_average > heavy_step_ms and input_delay + _raise_delay < max_delay and predicted_frames() > input_delay:
		_raise_delay = 1


## Frames of side `s` known in a row (everything, once it has finished).
func confirmed(s: int) -> int:
	if s == local_side or (_final[s] >= 0 and _known_both(s) >= _final[s]):
		return FOREVER
	return _known_both(s)


## Frames of side `s` whose input, and place when the game has places, are known in a row.
func _known_both(s: int) -> int:
	return mini(_known[s], _placed[s]) if _places_on else _known[s]


## The fewest frames known of any other player.
func min_confirmed() -> int:
	var low := FOREVER
	for s in side_count:
		low = mini(low, confirmed(s))
	return low


## Whether this tick passes without a frame, to let a slower player catch up.
func _evens() -> bool:
	if _even_wait > 0:
		_even_wait -= 1
		return false
	var lead := 0
	for s in side_count:
		if s == local_side or _final[s] >= 0 or _from[s] > frame or silent_ticks[s] > even_fresh_ticks:
			continue
		lead = maxi(lead, _lead[s])
	if lead <= even_slack * 2:
		return false
	_even_wait = even_every - 1
	evened += 1
	return true


func _can_advance() -> bool:
	for j in _joins:
		if not j.started and frame >= j.frame:
			return false
	return frame < min_input_confirmed() + max_predict


## The fewest frames of input known of any other player. How far the game may
## run ahead on guesses depends on this alone: a place comes a little after the
## input of its frame, and waiting for it too stalled the party on any link
## slower than about 8 ticks one way. A place that differs from the guess is a
## rollback, like an input that does.
func min_input_confirmed() -> int:
	var low := FOREVER
	for s in side_count:
		if s == local_side or (_final[s] >= 0 and _known_both(s) >= _final[s]):
			continue
		low = mini(low, _known[s])
	return low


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
	for k in base_delay:
		_remote[side][at + k] = 0
	_known[side] = at
	_last_input[side] = 0
	while _remote[side].has(_known[side]):
		_known[side] += 1
	_acked[side] = at
	_remote_place[side].clear()
	_placed[side] = at
	_place_acked[side] = at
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
			_remote_place[side].clear()
			_placed[side] = 0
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
			_placed[s] = at
			_place_acked[s] = at
		else:
			_from[s] = NEVER
			_final[s] = 0
			_known[s] = 0
			_placed[s] = 0
	for k in base_delay:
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
	var began := Time.get_ticks_usec() if heavy_step_ms > 0 else 0
	game.step(inputs)
	if heavy_step_ms > 0:
		step_ms_average += ((Time.get_ticks_usec() - began) / 1000.0 - step_ms_average) / 30.0
	if _places_on:
		_place_all(f, replay)
	if game.has_method("step_events"):
		_note_events(f, replay)


## After frame `f`, every player's character stands where its own player's game
## had it: this player's where the first play of `f` left it (a rollback never
## moves it), the others' once their place for `f` has come. A `replay` of a
## frame before the wrong one puts back what was played.
func _place_all(f: int, replay: bool) -> void:
	var places: Array[Vector3i] = []
	for s in side_count:
		var p: Variant = null
		if replay and _used_place.has(f):
			p = _used_place[f][s]
		elif s == local_side:
			p = _local_place.get(f)
		elif f >= _from[s]:
			p = _remote_place[s].get(f)
		if p != null:
			game.put(s, p)
		var now: Vector3i = game.place_of(s)
		if s == local_side and not _local_place.has(f) and f >= _from[s]:
			_local_place[f] = now
		places.append(now)
	_used_place[f] = places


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
	# A player who is gone pressed nothing from their last frame on, whatever
	# arrived: over direct links one player may hold inputs another never got.
	if _final[s] >= 0 and f >= _final[s]:
		return 0
	if _remote[s].has(f):
		return _remote[s][f]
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
		var mine := counts[local_side].split("/")
		_acked[s] = maxi(_acked[s], int(mine[0]))
		if mine.size() > 1:
			_place_acked[s] = maxi(_place_acked[s], int(mine[1]))
	if int(parts[3]) >= 0:
		_remote_checks[s][int(parts[3])] = int(parts[4])
	if parts[6] != "":
		var values := parts[6].split(",")
		for k in values.size():
			_store_remote(s, start + k, int(values[k]))
	while _remote[s].has(_known[s]):
		_last_input[s] = _remote[s][_known[s]]
		_known[s] += 1
	if counts.size() == side_count and parts[6] != "":
		# How far each end runs ahead of what it has seen of the other, in frames played.
		var their_delay := start + parts[6].count(",") + 1 - int(parts[2])
		var ahead_here := frame - (_known[s] - their_delay)
		var ahead_there := int(parts[2]) - (int(counts[local_side].split("/")[0]) - input_delay)
		_lead[s] = ahead_here - ahead_there
	if _places_on and parts.size() >= 8:
		var head := parts[7].split(":", true, 1)
		if head.size() == 2 and head[1] != "":
			var at := int(head[0])
			var entries := head[1].split(",")
			for k in entries.size():
				var xyf := entries[k].split("/")
				if xyf.size() == 3:
					_store_place(s, at + k, Vector3i(int(xyf[0]), int(xyf[1]), int(xyf[2])))
		while _remote_place[s].has(_placed[s]):
			_placed[s] += 1


func _store_place(s: int, f: int, v: Vector3i) -> void:
	if f < _placed[s] or _remote_place[s].has(f):
		return
	_remote_place[s][f] = v
	# The game already played this frame with that character somewhere else.
	if _used_place.has(f) and _used_place[f][s] != v:
		_mark_wrong(f)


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
		counts.append("%d/%d" % [_known[s], _placed[s]])
	# The newest checksum of a state that came from real inputs only.
	var check_frame := -1
	var up_to := min_confirmed()
	for f in _checks.keys():
		if f <= up_to and f > check_frame:
			check_frame = f
	outgoing.append("%d;%d;%d;%d;%d;%s;%s;%s" % [local_side, first, frame, check_frame,
		_checks.get(check_frame, 0), ",".join(counts), ",".join(values), _places_text()])


## How many frames packet `parts` (a packet split on ";") makes known in a row
## from its sender: its inputs' end, or with places the end of both (what the
## host counts for `finish`).
static func frames_sent(parts: PackedStringArray) -> int:
	var sent := int(parts[1]) + (0 if parts[6] == "" else parts[6].count(",") + 1)
	if parts.size() >= 8 and parts[7] != "":
		var head := parts[7].split(":", true, 1)
		if head.size() == 2:
			sent = mini(sent, int(head[0]) + (0 if head[1] == "" else head[1].count(",") + 1))
	return sent


## This player's places the others may not have yet: "pstart:x/y/f,...", or ""
## for a game without places.
func _places_text() -> String:
	if not _places_on:
		return ""
	var last := frame - 1
	var low_ack := FOREVER
	for s in side_count:
		if s != local_side and _final[s] < 0:
			low_ack = mini(low_ack, _place_acked[s])
	if low_ack == FOREVER:
		low_ack = maxi(last + 1 - MAX_SENT, 0)
	var first := maxi(maxi(low_ack, last + 1 - MAX_SENT), _from[local_side])
	var entries: Array[String] = []
	for f in range(first, last + 1):
		if not _local_place.has(f):
			break
		var p: Vector3i = _local_place[f]
		entries.append("%d/%d/%d" % [p.x, p.y, p.z])
	return "%d:%s" % [first, ",".join(entries)]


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
			_used_place.erase(f)
			_played_events.erase(f)
	for s in side_count:
		for f in _remote[s].keys():
			if f < base:
				_remote[s].erase(f)
		for f in _remote_place[s].keys():
			if f < base:
				_remote_place[s].erase(f)
	if _places_on:
		var placed_to := FOREVER
		for s in side_count:
			if s != local_side and _final[s] < 0:
				placed_to = mini(placed_to, _place_acked[s])
		if placed_to == FOREVER:
			placed_to = maxi(frame - MAX_SENT, 0)
		for f in _local_place.keys():
			if f < mini(placed_to, base) - 1:
				_local_place.erase(f)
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
