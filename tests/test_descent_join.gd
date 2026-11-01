extends SceneTree
## Headless tests for joining a co-op descent in progress: the game with four
## seats (DungeonGame in seat mode: players sit down and get up at a tick, the
## same in every game), the game handed to a newcomer as text (StateCodec),
## and PartySessions where a player joins, leaves and comes back. Run with:
##   godot --headless --path . --script res://tests/test_descent_join.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	# These tests compare the party with a game played with no network, so a
	# player's own place (PartySession.own_places) is off: with it, a
	# player's guess at the others becomes part of the result.
	PartySession.own_places = false
	var tests: Array[Callable] = [
		test_empty_seats_are_out_of_the_way,
		test_a_player_who_sits_down_and_gets_up,
		test_the_game_handed_over_as_text_plays_on_the_same,
		test_a_player_joins_a_party_in_progress,
		test_a_player_leaves_and_another_takes_the_seat,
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

func _run(members := 2) -> DungeonRun:
	var party: Array[Dictionary] = []
	for k in members:
		party.append({"name": "P%d" % k, "level": 6})
	var run := DungeonRun.new(THEME, 2, 7, party)
	run.seats = DungeonRun.MAX_PARTY
	return run


func _preset(k: int) -> FighterStats:
	return DungeonGame.player_stats(CATALOG.presets[k].duplicate())


## A four-seat game with `members` players seated, standing in the first room
## that has monsters in it, so the play is a fight.
func _game(members := 2) -> DungeonGame:
	var presets: Array[FighterStats] = []
	for k in members:
		presets.append(_preset(k))
	var g := DungeonGame.new(_run(members), presets, true)
	_to_the_fight(g, members)
	return g


func _to_the_fight(g: DungeonGame, members: int) -> void:
	var room := -1
	for r in g.runner.rooms.size():
		if not g.runner.rooms[r].monsters.is_empty():
			room = r
			break
	var at := g.map.tile_to_px(g.map.rooms[room].rect.get_center())
	for k in members:
		g.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * CombatSim.UNITS_PER_PX


## A busy, repeatable input for `side` at frame `f`.
func _script(side: int, f: int) -> int:
	if f >= FRAMES:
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


## What the players press at frame `f`; an empty seat presses nothing.
func _inputs(g: DungeonGame, f: int) -> Array[SimInput]:
	var out: Array[SimInput] = []
	for s in g.runner.players.size():
		out.append(NetInput.unpack(_script(s, f) if g.runner.seated[s] else 0))
	return out


func _play(g: DungeonGame, from: int, frames: int) -> void:
	for f in range(from, from + frames):
		g.step(_inputs(g, f))


# --- Tests ---

func test_empty_seats_are_out_of_the_way() -> void:
	var g := _game(2)
	_check(g.sim.fighters.size() > 4, "the monsters come after the four seats")
	_check(g.runner.players.size() == 4 and str(g.runner.seated) == "[true, true, false, false]",
		"two sit, two seats are empty (%s)" % [g.runner.seated])
	_check(g.sim.fighters[2].stats.replica and g.sim.fighters[3].stats.replica, "an empty seat is harmless")
	_play(g, 0, 1)
	var parked := g.sim.fighters[2].pos
	_play(g, 1, 299)
	_check(g.sim.fighters[2].pos == parked, "an empty seat stays where it is")
	var at: Vector2i = parked / CombatSim.UNITS_PER_PX
	_check(not g.map.rooms.any(func(r): return g.map.rect_to_px(r.rect).has_point(at)), "outside every room")
	# The XP of a kill is split between the two who sit, not four.
	_check(g.runner.kill_xp[2] == 0 and g.runner.kill_xp[3] == 0, "an empty seat earns nothing")


func test_a_player_who_sits_down_and_gets_up() -> void:
	var g := _game(1)
	_play(g, 0, 60)
	g.sit_at(90, 1, _preset(1))
	_play(g, 60, 60)
	_check(g.runner.seated[1], "the player sat down at tick 90")
	_check(not g.sim.fighters[1].stats.replica and g.sim.fighters[1].stats.team == DungeonRunner.PLAYER_TEAM, "as a real fighter on the players' team")
	var near: int = (g.sim.fighters[1].pos - g.sim.fighters[0].pos).length() / CombatSim.UNITS_PER_PX
	_check(near < 200, "who appears beside the other (%d px)" % near)
	g.get_up_at(150, 1)
	_play(g, 120, 60)
	_check(not g.runner.seated[1] and g.sim.fighters[1].stats.replica, "and got up at tick 150")
	# The same two changes in another order give the same game.
	var h := _game(1)
	h.get_up_at(150, 1)
	h.sit_at(90, 1, _preset(1))
	_play(h, 0, 180)
	_check(h.checksum() == g.checksum(), "the order the changes were told in doesn't matter")


func test_the_game_handed_over_as_text_plays_on_the_same() -> void:
	var a := _game(2)
	_play(a, 0, 400)
	var saved := a.save()
	var text := a.pack(saved)
	_check(StateCodec.unnamed.is_empty(), "every resource in the state has a file: %s" % [StateCodec.unnamed])
	_check(text.length() < 400000, "the text is small enough (%d characters)" % text.length())
	# A newcomer's game: the same dungeon with nobody seated, then the text.
	var b := DungeonGame.new(_run(2), [] as Array[FighterStats], true)
	var seat_stats := {0: a.sim.fighters[0].stats, 1: a.sim.fighters[1].stats}
	_check(b.unpack(text, seat_stats), "the text fits the dungeon")
	_check(b.checksum() == a.checksum(), "the newcomer's game is the same as the party's")
	_play(a, 400, 300)
	_play(b, 400, 300)
	_check(b.checksum() == a.checksum(), "and they stay the same")


# --- Sessions ---

## One direction of a bad network (as in test_descent).
class Link:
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


const DELAY := 3
const PREDICT := 10
const SAVE_EVERY := 3
const FRAMES := 480


class Table:
	## Seat -> its PartySession (null while nobody is there).
	var sessions: Array = [null, null, null, null]
	var links := {}
	## Seat -> the tick it stops pressing, if it leaves.
	var leaves := {}
	## Side -> the last frame its packets reached the host.
	var sent_to: Array[int] = [0, 0, 0, 0]


func _table(first: int, latency := 4, jitter := 3, loss := 8) -> Table:
	var t := Table.new()
	var present: Array = []
	for s in 4:
		present.append(s < first)
	for s in first:
		t.sessions[s] = PartySession.new(_game(first), s, 4, DELAY, PREDICT, SAVE_EVERY, present)
	var seed := 1
	for s in 4:
		for o in 4:
			if s != o:
				t.links[[s, o]] = Link.new(latency + (s + o) % 3, jitter, loss, seed)
				seed += 1
	return t


func _tick_table(t: Table, now: int) -> void:
	for s in 4:
		var session: PartySession = t.sessions[s]
		if session == null:
			continue
		if t.leaves.has(s) and now >= t.leaves[s]:
			continue
		for o in 4:
			if o != s:
				for packet in (t.links[[o, s]] as Link).pop_due(now):
					session.receive(packet)
		session.update(_script(s, session.frame))
		for packet in session.outgoing:
			t.sent_to[s] = maxi(t.sent_to[s], PartySession.frames_sent(packet.split(";")))
			for o in 4:
				if o != s:
					(t.links[[s, o]] as Link).push(packet, now)
		session.outgoing.clear()


## The game a player who joins at `frame` sees: the dungeon built the same,
## the party's game handed over as text.
func _joiner(state: Dictionary, frame: int, seat: int, stats: Dictionary, donor: DungeonGame) -> PartySession:
	var g := DungeonGame.new(_run(2), [] as Array[FighterStats], true)
	var text := donor.pack(state)
	_check(g.unpack(text, stats), "the newcomer reads the game")
	g.sit_at(frame, seat, stats[seat])
	var session := PartySession.new(g, seat, 4, DELAY, PREDICT, SAVE_EVERY)
	var present := [false, false, false, false]
	for s in 4:
		present[s] = stats.has(s) or s == seat
	session.begin_joined(frame, present)
	return session


## The game with no network at all: seat 2 sits down at `join`.
func _reference(frames: int, join: int, stats: FighterStats, leave := -1, leave_frame := -1) -> DungeonGame:
	var g := _game(2)
	g.sit_at(join, 2, stats)
	if leave >= 0:
		g.get_up_at(leave_frame, leave)
	for f in frames:
		var values: Array[SimInput] = []
		for s in 4:
			var v := 0
			if s < 2:
				v = 0 if f < DELAY else _script(s, f - DELAY)
			elif s == 2 and f >= join + DELAY:
				v = _script(2, f - DELAY)
			if leave >= 0 and s == leave and f >= leave_frame:
				v = 0
			values.append(NetInput.unpack(v))
		g.step(values)
	return g


func test_a_player_joins_a_party_in_progress() -> void:
	var t := _table(2)
	var join_at := 120
	var stats2 := _preset(2)
	var donor: DungeonGame = null
	var wait := -1
	var state: Dictionary = {}
	for now in FRAMES + 200:
		if now == 60:
			for s in 2:
				t.sessions[s].game.sit_at(join_at, 2, stats2)
			t.sessions[0].join(2, join_at, true)
			# The other hears a little later.
		if now == 64:
			t.sessions[1].join(2, join_at, false)
		_tick_table(t, now)
		var session0: PartySession = t.sessions[0]
		if not session0.snapshots.is_empty() and wait < 0:
			state = session0.snapshots[0].state
			donor = session0.game
			session0.snapshots.clear()
			wait = now + 25
			_check(session0.frame == join_at, "the party stands at the newcomer's frame while the game is handed over (%d)" % session0.frame)
			# The party waits for the newcomer.
		if wait >= 0 and now == wait:
			var stats := {0: t.sessions[0].game.sim.fighters[0].stats, 1: t.sessions[0].game.sim.fighters[1].stats, 2: stats2}
			t.sessions[2] = _joiner(state, join_at, 2, stats, donor)
	_check(t.sessions[2] != null, "the newcomer got in")
	if t.sessions[2] == null:
		return
	var waited_at: int = t.sessions[0].frame
	_check(waited_at > join_at + 100, "the party played on once the newcomer was in (%d)" % waited_at)
	for s in 3:
		var session: PartySession = t.sessions[s]
		_check(session.desync_frame == -1, "side %d's checksums agree" % s)
		var ref := _reference(session.frame, join_at, stats2)
		_check(ref.checksum() == session.game.checksum(),
			"side %d ends where a game with no network does (frame %d)" % [s, session.frame])
	_check(t.sessions[2].game.runner.seated[2], "the newcomer sits in seat 2")


func test_a_player_leaves_and_another_takes_the_seat() -> void:
	var t := _table(2)
	var join_at := 360
	var stats3 := _preset(3)
	t.leaves[1] = 200
	var left_at := -1
	var donor: DungeonGame = null
	var state: Dictionary = {}
	var wait := -1
	for now in FRAMES + 300:
		if now == 240:
			# The host tells the party where the leaver's inputs end.
			left_at = t.sent_to[1]
			t.sessions[0].finish(1, left_at)
		if now == 300:
			t.sessions[0].game.sit_at(join_at, 1, stats3)
			t.sessions[0].join(1, join_at, true)
		_tick_table(t, now)
		var session0: PartySession = t.sessions[0]
		if not session0.snapshots.is_empty() and wait < 0:
			state = session0.snapshots[0].state
			donor = session0.game
			session0.snapshots.clear()
			wait = now + 20
		if wait >= 0 and now == wait:
			var stats := {0: session0.game.sim.fighters[0].stats, 1: stats3}
			t.leaves.erase(1)
			t.sessions[1] = _joiner(state, join_at, 1, stats, donor)
	_check(left_at > 150 and left_at < 220, "the leaver's inputs ended at frame %d" % left_at)
	var a: PartySession = t.sessions[0]
	var b: PartySession = t.sessions[1]
	_check(a.frame > join_at + 100 and b.frame > join_at + 100, "both play on (%d, %d)" % [a.frame, b.frame])
	for session in [a, b]:
		_check(session.desync_frame == -1, "side %d's checksums agree" % session.local_side)
		var ref := _reference_swap(session.frame, left_at, join_at, stats3)
		_check(ref.checksum() == session.game.checksum(), "side %d ends where a game with no network does (frame %d)" % [session.local_side, session.frame])
	_check(b.game.runner.seated[1] and not b.game.sim.fighters[1].stats.replica, "the new player sits in the seat the first one left")


## The game with no network: seat 1's first player is gone from `left`, and
## another sits there from `join`.
func _reference_swap(frames: int, left: int, join: int, stats: FighterStats) -> DungeonGame:
	var g := _game(2)
	g.get_up_at(left, 1)
	g.sit_at(join, 1, stats)
	for f in frames:
		var values: Array[SimInput] = []
		for s in 4:
			var v := 0
			if s == 0:
				v = 0 if f < DELAY else _script(0, f - DELAY)
			elif s == 1:
				if f < left:
					v = 0 if f < DELAY else _script(1, f - DELAY)
				elif f >= join + DELAY:
					v = _script(1, f - DELAY)
			values.append(NetInput.unpack(v))
		g.step(values)
	return g
