extends SceneTree
## Headless tests for the online Versus netcode: saving and loading the sim,
## and two RollbackSessions that talk through a slow, lossy, reordering link.
## Run with:
##   godot --headless --script res://tests/test_rollback.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## Frames of random play before both sides go quiet.
const PLAY_TICKS := 900

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_input_packing_roundtrip,
		test_room_codes,
		test_each_side_starts_with_its_weapon_set,
		test_prediction_keeps_only_held_inputs,
		test_sim_save_and_load_resume_identically,
		test_match_save_and_load_across_rounds,
		test_peers_agree_with_latency_and_loss,
		test_peers_agree_with_a_fast_link,
		test_a_waiting_peer_does_not_run_away,
		test_a_diverging_peer_is_detected,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


# --- Helpers ---

func _presets() -> Array[FighterStats]:
	var p: Array[FighterStats] = [CATALOG.presets[0], CATALOG.presets[1]]
	return p


## A busy, repeatable input for `side` at frame `f`: walking in changing
## directions, holding the guard now and then, tapping attacks and Skills.
func _script(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	input.defense_held = (f / 15 + side) % 5 == 0
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.light_attack = h % 23 == 0
	input.medium_attack = h % 41 == 1
	input.heavy_attack = h % 97 == 2
	input.special_x = h % 61 == 3
	input.special_b = h % 71 == 4
	input.dodge = h % 53 == 5
	input.super_1 = h % 131 == 6
	input.defense = input.defense_held and h % 7 == 0
	return NetInput.pack(input)


## What the match played at frame `g` really was for `side`, given that a
## session plays what was sampled `delay` frames earlier.
func _truth(side: int, g: int, delay: int) -> int:
	return 0 if g < delay else _script(side, g - delay)


## The match after `frames` frames of the true inputs, with no netcode.
func _reference(frames: int, delay: int, seed := 7) -> OnlineMatch:
	var m := OnlineMatch.new(seed, _presets())
	for g in frames:
		var inputs: Array[SimInput] = [NetInput.unpack(_truth(0, g, delay)), NetInput.unpack(_truth(1, g, delay))]
		m.step(inputs)
	return m


class Link:
	## One direction of a bad network: packets arrive after `delay` ticks plus
	## up to `jitter` more (so they can swap places), and some never arrive.
	var delay: int
	var jitter: int
	var loss_percent: int
	var rng := RandomNumberGenerator.new()
	var queue: Array = []

	func _init(d: int, j: int, loss: int, seed: int) -> void:
		delay = d
		jitter = j
		loss_percent = loss
		rng.seed = seed

	func push(packet: String, now: int) -> void:
		if rng.randi_range(0, 99) < loss_percent:
			return
		queue.append([now + delay + rng.randi_range(0, jitter), packet])

	func pop_due(now: int) -> Array[String]:
		var due: Array[String] = []
		var rest: Array = []
		for entry in queue:
			if entry[0] <= now:
				due.append(entry[1])
			else:
				rest.append(entry)
		queue = rest
		return due


## Runs two sessions for `ticks` physics ticks over two links. `b_start` is
## the tick the second one starts at (clocks that don't begin together).
func _run_pair(a: RollbackSession, b: RollbackSession, link_ab: Link, link_ba: Link, ticks: int,
		b_start := 0) -> void:
	var sessions := [a, b]
	var links := [link_ab, link_ba]
	for now in ticks:
		for k in 2:
			if k == 1 and now < b_start:
				continue
			var s: RollbackSession = sessions[k]
			var incoming: Array[String] = (links[1 - k] as Link).pop_due(now)
			for packet in incoming:
				s.receive(packet, 1000 + now * 16)
			s.update(_script(k, s.frame), 1000 + now * 16)
			for packet in s.outgoing:
				(links[k] as Link).push(packet, now)
			s.outgoing.clear()


func _converged(a: RollbackSession, b: RollbackSession) -> bool:
	return a._remote_known > PLAY_TICKS + a.input_delay + 2 and b._remote_known > PLAY_TICKS + b.input_delay + 2


# --- Tests ---

func test_input_packing_roundtrip() -> void:
	for f in 400:
		for side in 2:
			var v := _script(side, f)
			_check(NetInput.pack(NetInput.unpack(v)) == v, "frame %d side %d did not survive packing" % [f, side])
	var input := SimInput.new()
	input.move_dir = Facing.NONE
	_check(NetInput.pack(input) == 0, "neutral should pack to 0")
	input.move_dir = 7
	input.ultimate = true
	var back := NetInput.unpack(NetInput.pack(input))
	_check(back.move_dir == 7 and back.ultimate and not back.light_attack, "direction and Ultimate should survive")


func test_room_codes() -> void:
	for i in 50:
		var code := NetTransport.random_code()
		_check(code.length() == NetTransport.CODE_LENGTH, "a room code has %d letters" % NetTransport.CODE_LENGTH)
		_check(NetTransport.clean_code(code) == code, "a made-up code should be valid: " + code)
	_check(NetTransport.clean_code(" ab-c0o1i d2 ") == "ABCD2", "typed codes are tidied: upper case, no look-alikes")
	_check(NetTransport.clean_code("abcdefghij") == "ABCDE", "extra letters are cut")


func test_each_side_starts_with_its_weapon_set() -> void:
	var sets: Array[int] = [1, 0]
	var m := OnlineMatch.new(1, _presets(), 2, sets)
	_check(m.sim.fighters[0].weapon_set == 1 and m.sim.fighters[1].weapon_set == 0, "the picked weapon sets should be in hand")


func test_prediction_keeps_only_held_inputs() -> void:
	var input := SimInput.new()
	input.move_dir = 2
	input.defense_held = true
	input.light_attack = true
	input.special_x = true
	var guess := NetInput.unpack(NetInput.predict(NetInput.pack(input)))
	_check(guess.move_dir == 2 and guess.defense_held, "a guess should keep walking and guarding")
	_check(not guess.light_attack and not guess.special_x, "a guess should not repeat a press")


func test_sim_save_and_load_resume_identically() -> void:
	var m := OnlineMatch.new(3, _presets())
	var saved: Dictionary
	var at := 0
	for g in 500:
		if g == 200:
			saved = m.save()
			at = g
		m.step([NetInput.unpack(_truth(0, g, 2)), NetInput.unpack(_truth(1, g, 2))] as Array[SimInput])
	var end := m.checksum()
	m.load(saved)
	_check(m.sim.tick == 200, "tick should go back to 200, was %d" % m.sim.tick)
	for g in range(at, 500):
		m.step([NetInput.unpack(_truth(0, g, 2)), NetInput.unpack(_truth(1, g, 2))] as Array[SimInput])
	_check(m.checksum() == end, "replaying from a saved state should end in the same state")
	# The saved state is a copy: loading it twice gives the same thing.
	m.load(saved)
	_check(m.sim.tick == 200, "the saved state should not change when played on")


func test_match_save_and_load_across_rounds() -> void:
	# A weak preset against itself stalls rarely; play until a round ends.
	var m := OnlineMatch.new(11, _presets(), 3)
	var saves := {}
	var g := 0
	while m.round_number < 2 and g < 20000:
		var inputs: Array[SimInput] = [NetInput.unpack(NetInput.pack(_attack_all(0, g))), NetInput.unpack(0)]
		saves[g] = m.save()
		m.step(inputs)
		g += 1
	_check(m.round_number >= 2, "a round should end when one side only attacks (played %d ticks)" % g)
	if m.round_number < 2:
		return
	var end_round := m.round_number
	# Go back into round 1, then play forward to the same place.
	var back := g - OnlineMatch.END_DELAY - 5
	m.load(saves[back])
	_check(m.round_number == 1, "loading a state from round 1 should bring round 1 back")
	var replay := back
	while m.round_number < end_round:
		var inputs: Array[SimInput] = [NetInput.unpack(NetInput.pack(_attack_all(0, replay))), NetInput.unpack(0)]
		m.step(inputs)
		replay += 1
	_check(replay == g, "replaying should reach the next round on the same tick (%d vs %d)" % [replay, g])
	_check(m.wins[0] + m.wins[1] >= 1, "the round win should be counted once")


func _attack_all(_side: int, g: int) -> SimInput:
	var input := SimInput.new()
	# Walk up to the other side, then keep attacking.
	if g < 100:
		input.move_dir = 0
		return input
	input.move_dir = 0 if g % 60 < 30 else Facing.NONE
	input.light_attack = g % 12 == 0
	input.medium_attack = g % 36 == 5
	return input


func _pair(match_seed: int, delay := 2, predict := 8) -> Array[RollbackSession]:
	var a := RollbackSession.new(OnlineMatch.new(match_seed, _presets()), 0, delay, predict)
	var b := RollbackSession.new(OnlineMatch.new(match_seed, _presets()), 1, delay, predict)
	var out: Array[RollbackSession] = [a, b]
	return out


func test_peers_agree_with_latency_and_loss() -> void:
	var pair := _pair(7)
	var a := pair[0]
	var b := pair[1]
	_run_pair(a, b, Link.new(5, 3, 15, 1), Link.new(4, 3, 15, 2), PLAY_TICKS + 400, 6)
	_check(_converged(a, b), "both sides should have the whole script (%d, %d)" % [a._remote_known, b._remote_known])
	_check(a.rollbacks > 0 and b.rollbacks > 0, "a slow link should make both sides roll back")
	_check(a.desync_frame == -1 and b.desync_frame == -1, "the checksums should agree (%d, %d)" % [a.desync_frame, b.desync_frame])
	_check(a._checks.size() > 0, "checksums should have been taken")
	for s in pair:
		var ref := _reference(s.frame, s.input_delay)
		_check(ref.checksum() == s.game.checksum(), "side %d should end where a netcode-free match does (frame %d)" % [s.local_side, s.frame])
		_check(s.predicted_frames() == 0 or s.game.sim.tick == s.frame, "frames should match ticks")


func test_peers_agree_with_a_fast_link() -> void:
	var pair := _pair(21, 1, 6)
	var a := pair[0]
	var b := pair[1]
	_run_pair(a, b, Link.new(1, 0, 0, 3), Link.new(1, 0, 0, 4), PLAY_TICKS + 200)
	_check(_converged(a, b), "both sides should have the whole script")
	_check(a.desync_frame == -1 and b.desync_frame == -1, "the checksums should agree")
	for s in pair:
		var ref := _reference(s.frame, s.input_delay, 21)
		_check(ref.checksum() == s.game.checksum(), "side %d should end where a netcode-free match does" % s.local_side)


func test_a_waiting_peer_does_not_run_away() -> void:
	# The second side starts 40 ticks late over a slow link: the first one
	# must wait for it instead of playing far ahead on guesses.
	var pair := _pair(5)
	var a := pair[0]
	var b := pair[1]
	var worst := 0
	var waiting_at := 0
	var sessions := [a, b]
	var links := [Link.new(6, 0, 0, 5), Link.new(6, 0, 0, 6)]
	for now in 200:
		for k in 2:
			if k == 1 and now < 40:
				continue
			var s: RollbackSession = sessions[k]
			for packet in (links[1 - k] as Link).pop_due(now):
				s.receive(packet, 1000 + now * 16)
			s.update(_script(k, s.frame), 1000 + now * 16)
			for packet in s.outgoing:
				(links[k] as Link).push(packet, now)
			s.outgoing.clear()
		worst = maxi(worst, a.predicted_frames())
		if now == 39:
			waiting_at = a.frame
	_check(worst <= a.max_predict + a.input_delay + 1, "side A guessed %d frames ahead" % worst)
	_check(waiting_at <= a.max_predict + a.input_delay + 1, "side A should have waited while B was away (frame %d)" % waiting_at)
	_check(absi(a.frame - b.frame) <= 6, "the clocks should settle together (%d vs %d)" % [a.frame, b.frame])


## A match that quietly goes wrong after a while, like a platform whose math
## differs: the two peers must notice.
class BadMatch extends OnlineMatch:
	func step(inputs: Array[SimInput]) -> void:
		super.step(inputs)
		if sim.tick > 100:
			sim.fighters[0].health_milli -= 7


func test_a_diverging_peer_is_detected() -> void:
	var a := RollbackSession.new(OnlineMatch.new(7, _presets()), 0)
	var b := RollbackSession.new(BadMatch.new(7, _presets()), 1)
	_run_pair(a, b, Link.new(3, 1, 0, 8), Link.new(3, 1, 0, 9), 500)
	_check(a.desync_frame >= 0 or b.desync_frame >= 0, "a peer whose state drifts should be reported")
