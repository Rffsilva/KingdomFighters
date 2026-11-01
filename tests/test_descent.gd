extends SceneTree
## Headless tests for co-op descents: the dungeon as one deterministic game
## (DungeonGame: save, load, checksum, fighters that joined after a save), and
## PartySessions of three players that talk through slow, lossy, reordering
## links and must end where a netcode-free game does. Run with:
##   godot --headless --path . --script res://tests/test_descent.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
## Frames of random play before the players go quiet.
const PLAY_TICKS := 360
const PLAYERS := 3

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# These tests check the rollback against a game with no network, so a
	# player's own place is off; test_own_character_never_rewinds turns it on.
	PartySession.own_places = false
	var tests: Array[Callable] = [
		test_a_saved_game_resumes_identically,
		test_loading_drops_the_fighters_that_joined_later,
		test_the_runner_state_survives_a_rollback,
		test_three_peers_agree_with_latency_and_loss,
		test_peers_agree_when_saving_every_few_frames,
		test_a_player_who_leaves_ends_the_same_everywhere,
		test_a_heavy_game_lengthens_the_delay_and_stays_in_step,
		test_a_diverging_peer_is_detected,
		test_the_party_waits_for_a_late_player,
		test_a_rollback_hands_on_the_events_it_replays,
		test_own_character_never_rewinds,
		test_own_places_with_a_leaver,
		test_places_do_not_stall_a_slow_link,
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
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


# --- Helpers ---

func _run() -> DungeonRun:
	var party: Array[Dictionary] = []
	for k in PLAYERS:
		party.append({"name": "P%d" % k, "level": 6})
	return DungeonRun.new(THEME, 2, 7, party)


func _presets() -> Array[FighterStats]:
	var out: Array[FighterStats] = []
	for k in PLAYERS:
		out.append(CATALOG.presets[k].duplicate())
	return out


## A game with the party standing in the first room that has monsters in it,
## so the play is a fight and not a walk through empty corridors.
func _game(game_class := DungeonGame) -> DungeonGame:
	var g: DungeonGame = game_class.new(_run(), _presets())
	var room := -1
	for r in g.runner.rooms.size():
		if not g.runner.rooms[r].monsters.is_empty():
			room = r
			break
	var at := g.map.tile_to_px(g.map.rooms[room].rect.get_center())
	for k in PLAYERS:
		g.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * CombatSim.UNITS_PER_PX
	return g


## A busy, repeatable input for `side` at frame `f`.
func _script(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	input.defense_held = (f / 15 + side) % 5 == 0
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 11 == 0
	input.unique = h % 61 == 2
	input.special_1 = h % 47 == 3
	input.dodge = h % 53 == 5
	return NetInput.pack(input)


func _truth(side: int, g: int, delay: int) -> int:
	return 0 if g < delay else _script(side, g - delay)


func _inputs(values: Array[int]) -> Array[SimInput]:
	var out: Array[SimInput] = []
	for v in values:
		out.append(NetInput.unpack(v))
	return out


## The game after `frames` frames of the true inputs, with no netcode. A
## player in `left` (side -> frame) has no input from that frame on.
func _reference(frames: int, delay: int, left := {}) -> DungeonGame:
	var g := _game()
	for f in frames:
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(0 if left.has(s) and f >= left[s] else _truth(s, f, delay))
		g.step(_inputs(values))
	return g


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


## Sessions for the three players, a link for every ordered pair.
class Party:
	var sessions: Array[PartySession] = []
	var links := {}
	## Side -> the last frame its packets reached the host (what finish() takes).
	var sent_to: Array[int] = [0, 0, 0]
	## Side -> the tick it stops playing, if it leaves.
	var leaves := {}
	## Side -> the tick it starts at.
	var starts := {}


func _party(make_game: Callable, delay := 2, predict := 8, save_every := 1, link_delay := 4, jitter := 3,
		loss := 10) -> Party:
	var p := Party.new()
	var seed := 1
	for s in PLAYERS:
		p.sessions.append(PartySession.new(make_game.call(s), s, PLAYERS, delay, predict, save_every))
		for t in PLAYERS:
			if s != t:
				p.links[[s, t]] = Link.new(link_delay + (s + t) % 3, jitter, loss, seed)
				seed += 1
	return p


func _play(p: Party, ticks: int) -> void:
	for now in ticks:
		for s in PLAYERS:
			if p.starts.has(s) and now < p.starts[s]:
				continue
			if p.leaves.has(s) and now >= p.leaves[s]:
				continue
			var session: PartySession = p.sessions[s]
			for t in PLAYERS:
				if t != s:
					for packet in (p.links[[t, s]] as Link).pop_due(now):
						session.receive(packet)
			session.update(_script(s, session.frame))
			for packet in session.outgoing:
				p.sent_to[s] = maxi(p.sent_to[s], PartySession.frames_sent(packet.split(";")))
				for t in PLAYERS:
					if t != s:
						(p.links[[s, t]] as Link).push(packet, now)
			session.outgoing.clear()
		# A leaver's last frames are told to the others a little later.
		for s in p.leaves:
			if now == p.leaves[s] + 40:
				for t in PLAYERS:
					if t != s:
						(p.sessions[t] as PartySession).finish(s, p.sent_to[s])


# --- Tests ---

func test_a_saved_game_resumes_identically() -> void:
	var g := _game()
	var saved: Dictionary
	for f in 300:
		if f == 120:
			saved = g.save()
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	var end := g.checksum()
	_check(g.runner.rooms.any(func(r): return r.entered), "the party should have woken a room")
	g.load(saved)
	_check(g.sim.tick == 120, "tick should go back to 120, was %d" % g.sim.tick)
	for f in range(120, 300):
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	_check(g.checksum() == end, "replaying from a saved state should end in the same state")
	var ref := _reference(300, 2)
	_check(ref.checksum() == end, "a game that was rewound should match one that never was")


func test_loading_drops_the_fighters_that_joined_later() -> void:
	var g := _game()
	var saved := g.save()
	var before := g.sim.fighters.size()
	g.sim.add_fighter(DungeonRunner.soldier_stats(load("res://data/races/goblin.tres"), &"grunt", 3),
		Vector2i.ZERO, 0)
	_check(g.sim.fighters.size() == before + 1, "a fighter was added")
	g.load(saved)
	_check(g.sim.fighters.size() == before, "loading an older state drops the newcomer")


func test_the_runner_state_survives_a_rollback() -> void:
	# Rooms entered and kills counted after the save are undone.
	var g := _game()
	var saved := g.save()
	var fresh := g.checksum()
	for f in 240:
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	_check(g.checksum() != fresh, "the game moved on")
	g.load(saved)
	_check(g.checksum() == fresh, "loading puts the runner back (rooms, kills, XP)")
	_check(g.runner.kills == 0 and not g.runner.rooms.any(func(r): return r.cleared), "nothing counted yet")


func _converged(p: Party) -> bool:
	for s in p.sessions:
		if s.frame < PLAY_TICKS + s.input_delay + 2:
			return false
	return true


func test_three_peers_agree_with_latency_and_loss() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 1, 4, 3, 10)
	p.starts[2] = 6
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	var rolled := 0
	for s in p.sessions:
		rolled += s.rollbacks
		_check(s.desync_frame == -1, "side %d's checksums should agree (%d)" % [s.local_side, s.desync_frame])
		_check(s.game.sim.tick == s.frame, "frames should match ticks")
	_check(rolled > 0, "a slow link should make the players roll back")
	var ends := {}
	for s in p.sessions:
		ends[s.frame] = true
	for s in p.sessions:
		var ref := _reference(s.frame, s.input_delay)
		_check(ref.checksum() == s.game.checksum(), "side %d should end where a netcode-free game does (frame %d)" % [s.local_side, s.frame])


func test_peers_agree_when_saving_every_few_frames() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 4, 3, 2, 8)
	_play(p, PLAY_TICKS + 400)
	_check(_converged(p), "all three should have played the whole script")
	var rolled := 0
	for s in p.sessions:
		rolled += s.rollbacks
		_check(s.desync_frame == -1, "side %d's checksums should agree" % s.local_side)
		var ref := _reference(s.frame, s.input_delay)
		_check(ref.checksum() == s.game.checksum(), "side %d should end where a netcode-free game does" % s.local_side)
	_check(rolled > 0, "the players should have rolled back")


func test_a_player_who_leaves_ends_the_same_everywhere() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 1, 3, 2, 0)
	p.leaves[2] = 200
	_play(p, PLAY_TICKS + 400)
	var last: int = p.sent_to[2]
	_check(last > 0 and last < PLAY_TICKS, "the leaver stopped at frame %d" % last)
	for t in 2:
		var s: PartySession = p.sessions[t]
		_check(s.has_finished(2), "side %d knows side 2 left" % t)
		_check(s.frame > PLAY_TICKS, "side %d plays on without them (frame %d)" % [t, s.frame])
		_check(s.desync_frame == -1, "side %d's checksums should agree" % t)
	var a: PartySession = p.sessions[0]
	var b: PartySession = p.sessions[1]
	var frames := mini(a.frame, b.frame)
	var left := {2: last}
	_check(a.frame == b.frame or absi(a.frame - b.frame) < 4, "the two stay together")
	var ref := _reference(a.frame, 2, left)
	_check(ref.checksum() == a.game.checksum(), "the game ends as if the leaver stopped pressing at frame %d" % last)
	_check(frames > 0, "played")


func test_a_heavy_game_lengthens_the_delay_and_stays_in_step() -> void:
	var p := _party(func(_s): return _game(), 2, 10, 1, 7, 2, 0)
	for s in p.sessions:
		s.heavy_step_ms = 0.000001
	_play(p, PLAY_TICKS + 500)
	var raised := 0
	for s in p.sessions:
		raised += s.delay_raises
		_check(s.input_delay <= s.max_delay, "the delay stops at %d" % s.max_delay)
		_check(s.desync_frame == -1, "side %d's checksums should agree after the delay grew" % s.local_side)
	_check(raised > 0, "a slow link under a heavy game should lengthen someone's delay")
	_check(_converged(p), "all three should have played the whole script")


## A game that quietly goes wrong after a while, like a platform whose math
## differs: the players must notice.
class BadGame extends DungeonGame:
	func step(inputs: Array[SimInput]) -> void:
		super.step(inputs)
		if sim.tick > 100:
			sim.fighters[0].health_milli -= 7


func test_a_diverging_peer_is_detected() -> void:
	var p := _party(func(s): return _game(BadGame) if s == 1 else _game(), 2, 8, 1, 3, 1, 0)
	_play(p, 400)
	var seen := false
	for s in p.sessions:
		seen = seen or s.desync_frame >= 0
	_check(seen, "a peer whose state drifts should be reported")


func test_the_party_waits_for_a_late_player() -> void:
	# Player 2 starts 60 ticks late: the others must wait for them instead of
	# playing far ahead on guesses.
	var p := _party(func(_s): return _game(), 2, 8, 1, 4, 0, 0)
	p.starts[2] = 60
	var worst := 0
	var waiting_at := 0
	for now in 100:
		_play_one(p, now)
		for t in 2:
			worst = maxi(worst, (p.sessions[t] as PartySession).predicted_frames())
		if now == 59:
			waiting_at = (p.sessions[0] as PartySession).frame
	_check(worst <= 8 + 2 + 1, "a player guessed %d frames ahead" % worst)
	_check(waiting_at <= 8 + 2 + 1, "the others should have waited (frame %d)" % waiting_at)


func _play_one(p: Party, now: int) -> void:
	for s in PLAYERS:
		if p.starts.has(s) and now < p.starts[s]:
			continue
		var session: PartySession = p.sessions[s]
		for t in PLAYERS:
			if t != s:
				for packet in (p.links[[t, s]] as Link).pop_due(now):
					session.receive(packet)
		session.update(_script(s, session.frame))
		for packet in session.outgoing:
			for t in PLAYERS:
				if t != s:
					(p.links[[s, t]] as Link).push(packet, now)
		session.outgoing.clear()


func test_a_rollback_hands_on_the_events_it_replays() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 1, 4, 3, 10)
	var late := 0
	for now in PLAY_TICKS + 300:
		_play_one(p, now)
		for s in p.sessions:
			late += s.late_events.size()
			s.late_events.clear()
	var rolled := 0
	for s in p.sessions:
		rolled += s.rollbacks
	_check(rolled > 0, "the players rolled back")
	_check(late > 0, "a rollback's replay made events the first play did not (%d)" % late)
	# With no rollback nothing is late.
	var calm := _party(func(_s): return _game(), 2, 8, 1, 0, 0, 0)
	var calm_late := 0
	for now in PLAY_TICKS:
		_play_one(calm, now)
		for s in calm.sessions:
			calm_late += s.late_events.size()
			s.late_events.clear()
	_check(calm_late == 0, "with no rollback nothing is late (%d)" % calm_late)


## A player's own character never rewinds (PartySession.own_places): on a slow,
## lossy network the players roll back, yet after every tick each one's own
## character stands where the first play of that frame put it, and the games
## still agree.
func test_own_character_never_rewinds() -> void:
	PartySession.own_places = true
	var p := _party(func(_s): return _game(), 2, 8, 1, 4, 3, 10)
	var first: Array[Dictionary] = [{}, {}, {}]
	var moved := 0
	for now in PLAY_TICKS + 500:
		_play_one(p, now)
		for s in PLAYERS:
			var session: PartySession = p.sessions[s]
			var f := session.frame - 1
			if f < 0:
				continue
			var here: Vector3i = session.game.place_of(s)
			if not first[s].has(f):
				first[s][f] = here
			elif first[s][f] != here:
				moved += 1
	PartySession.own_places = false
	_check(_converged(p), "all three should have played the whole script")
	var rolled := 0
	for s in p.sessions:
		rolled += s.rollbacks
		_check(s.desync_frame == -1, "side %d's checksums should agree (%d)" % [s.local_side, s.desync_frame])
	_check(rolled > 0, "a slow link should make the players roll back")
	_check(moved == 0, "nobody's own character moved in a rollback (%d times)" % moved)
	# Where each character stands is its own player's word on every screen.
	var low := PLAY_TICKS + 2
	for s in PLAYERS:
		var own: Vector3i = first[s][low]
		for t in PLAYERS:
			var used: Dictionary = (p.sessions[t] as PartySession)._used_place
			if used.has(low):
				_check(used[low][s] == own, "side %d stands where its own game had it on side %d's screen" % [s, t])


## With own places a player who leaves still ends the same everywhere, and the
## others don't wait long for their last frames.
func test_own_places_with_a_leaver() -> void:
	PartySession.own_places = true
	var p := _party(func(_s): return _game(), 2, 8, 1, 3, 2, 0)
	p.leaves[2] = 200
	_play(p, PLAY_TICKS + 400)
	PartySession.own_places = false
	for t in 2:
		var s: PartySession = p.sessions[t]
		_check(s.has_finished(2), "side %d knows side 2 left" % t)
		_check(s.frame > PLAY_TICKS, "side %d plays on without them (frame %d)" % [t, s.frame])
		_check(s.desync_frame == -1, "side %d's checksums should agree" % t)
	var a: PartySession = p.sessions[0]
	var b: PartySession = p.sessions[1]
	_check(absi(a.frame - b.frame) < 4, "the two stay together")


## Places must not shorten how far a party may guess ahead: on a link of 10
## ticks one way (a long way to a server) the game still runs near full speed.
func test_places_do_not_stall_a_slow_link() -> void:
	PartySession.own_places = true
	var p := _party(func(_s): return _game(), 3, 10, 3, 10, 0, 0)
	_play(p, 600)
	PartySession.own_places = false
	for s in p.sessions:
		_check(s.frame >= 540, "side %d played %d of 600 frames" % [s.local_side, s.frame])
		_check(s.desync_frame == -1, "side %d's checksums agree" % s.local_side)
