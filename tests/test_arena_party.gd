extends SceneTree
## Headless tests for the online Arena party: the pit as one deterministic game
## (ArenaGame: save, load, checksum) and PartySessions of three players over
## slow, lossy, reordering links that must end where a netcode-free game does,
## a player who walks out, and the rounds that go on by themselves. Run with:
##   godot --headless --path . --script res://tests/test_arena_party.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## Frames of random play before the players go quiet (the first wave comes at tick 120).
const PLAY_TICKS := 480
const PLAYERS := 3
const JOIN := 180

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_saved_game_resumes_identically,
		test_loading_drops_the_soldiers_that_came_later,
		test_three_peers_agree_with_latency_and_loss,
		test_a_player_who_walks_out_ends_the_same_everywhere,
		test_a_round_goes_on_by_itself,
		test_a_walked_out_player_does_not_keep_the_run_alive,
		test_a_newcomer_joins_a_game_in_progress,
		test_a_kept_game_can_be_entered_again,
		test_a_newcomer_before_the_first_wave,
		test_a_newcomer_builds_the_others_itself,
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

func _presets() -> Array[FighterStats]:
	var out: Array[FighterStats] = []
	for k in PLAYERS:
		out.append(ArenaGame.player_stats(CATALOG.presets[k]))
	return out


func _game() -> ArenaGame:
	return ArenaGame.new(_presets(), 0, 4, 11)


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


## The game after `frames` frames of the true inputs, with no netcode. A player
## in `left` (side -> frame) has no input from that frame on and gets up there.
func _reference(frames: int, delay: int, left := {}) -> ArenaGame:
	var g := _game()
	for s in left:
		g.get_up_at(left[s], s)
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
				var parts := packet.split(";")
				var values: String = parts[6]
				p.sent_to[s] = maxi(p.sent_to[s], int(parts[1]) + (0 if values == "" else values.split(",").size()))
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
	for f in 360:
		if f == 150:
			saved = g.save()
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	var end := g.checksum()
	_check(g.waves.wave >= 1 and g.sim.fighters.size() > ArenaGame.SEATS, "a wave came into the pit")
	g.load(saved)
	_check(g.sim.tick == 150, "tick should go back to 150, was %d" % g.sim.tick)
	for f in range(150, 360):
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	_check(g.checksum() == end, "replaying from a saved state should end in the same state")
	_check(_reference(360, 2).checksum() == end, "a game that was rewound should match one that never was")


func test_loading_drops_the_soldiers_that_came_later() -> void:
	var g := _game()
	var saved := g.save()
	var fresh := g.checksum()
	for f in 200:
		g.step(_inputs([0, 0, 0]))
	_check(g.sim.fighters.size() > ArenaGame.SEATS, "the first wave came")
	g.load(saved)
	_check(g.sim.fighters.size() == ArenaGame.SEATS and g.checksum() == fresh and g.waves.wave == 0, "loading puts the pit back as it was")


func _converged(p: Party) -> bool:
	for s in p.sessions:
		if s.frame < PLAY_TICKS + s.input_delay + 2:
			return false
	return true


func test_three_peers_agree_with_latency_and_loss() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 1, 4, 3, 10)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	var rolled := 0
	for s in p.sessions:
		rolled += s.rollbacks
		_check(s.desync_frame == -1, "side %d's checksums should agree (%d)" % [s.local_side, s.desync_frame])
	_check(rolled > 0, "a slow link should make the players roll back")
	for s in p.sessions:
		_check(_reference(s.frame, s.input_delay).checksum() == s.game.checksum(),
			"side %d should end where a netcode-free game does (frame %d)" % [s.local_side, s.frame])


func test_a_player_who_walks_out_ends_the_same_everywhere() -> void:
	var p := _party(func(_s): return _game(), 2, 8, 1, 3, 2, 0)
	p.leaves[2] = 300
	_play(p, PLAY_TICKS + 400)
	var last: int = p.sent_to[2]
	_check(last > 0 and last < PLAY_TICKS, "the leaver stopped at frame %d" % last)
	for t in 2:
		var s: PartySession = p.sessions[t]
		_check(s.has_finished(2) and s.frame > PLAY_TICKS, "side %d plays on without them (frame %d)" % [t, s.frame])
		_check(s.desync_frame == -1, "side %d's checksums should agree" % t)
		_check(not (s.game as ArenaGame).waves.seated[2], "the leaver is out of the run")
	var a: PartySession = p.sessions[0]
	_check(_reference(a.frame, 2, {2: last}).checksum() == a.game.checksum(), "the game ends as if the leaver left at frame %d" % last)


func test_a_round_goes_on_by_itself() -> void:
	var g := _game()
	for f in 400:
		g.step(_inputs([0, 0, 0]))
	# Clear the pit by hand so the round can end: kill every soldier.
	g.waves.phase = ArenaWaves.Phase.DECISION
	g.decision_ticks = 0
	var wave := g.waves.wave
	for f in ArenaGame.DECISION_TICKS - 1:
		g.step(_inputs([0, 0, 0]))
	_check(g.waves.phase == ArenaWaves.Phase.DECISION, "the party is still deciding")
	g.step(_inputs([0, 0, 0]))
	_check(g.waves.phase != ArenaWaves.Phase.DECISION and g.decision_ticks == 0, "the next round starts after the time is up")
	_check(wave == g.waves.wave or g.waves.phase == ArenaWaves.Phase.PAUSE, "the next wave comes after a pause")


func test_a_walked_out_player_does_not_keep_the_run_alive() -> void:
	var g := _game()
	g.get_up_at(1, 2)
	for f in 3:
		g.step(_inputs([0, 0, 0]))
	_check(not g.waves.seated[2] and g.waves.party_size() == 2, "the party is two")
	for k in 2:
		g.sim.hazard_hit(k, 1000000)
	for f in 5:
		g.step(_inputs([0, 0, 0]))
	_check(g.over(), "the others fell: the run is over though the leaver's fighter stands")


## A game that has run `frames` frames with the three players and, from tick 300,
## a fourth who sat down at seat 3. Returns [game, the fourth's stats, the others'].
func _with_newcomer(frames: int) -> Array:
	var presets := _presets()
	var g := ArenaGame.new(presets.duplicate(), 0, 4, 11)
	var fourth := ArenaGame.player_stats(CATALOG.presets[3])
	g.sit_at(300, 3, fourth)
	for f in frames:
		var values: Array[int] = []
		for s in 4:
			values.append(_truth(s, f, 2) if s < PLAYERS or f >= 300 else 0)
		g.step(_inputs(values))
	return [g, fourth, presets]


func test_a_newcomer_joins_a_game_in_progress() -> void:
	var presets := _presets()
	var a := ArenaGame.new(presets, 0, 4, 11)
	var fourth := ArenaGame.player_stats(CATALOG.presets[3])
	a.sit_at(300, 3, fourth)
	var saved: Dictionary
	var inputs_at := func(f: int) -> Array[SimInput]:
		var values: Array[int] = []
		for s in 4:
			values.append(_truth(s, f, 2))
		return _inputs(values)
	for f in 360:
		if f == 300:
			saved = a.save()
		a.step(inputs_at.call(f))
	_check(a.waves.seated[3] and a.waves.party_size() == 4, "the newcomer sat down at tick 300")
	# The newcomer's game: nobody seated, the same seat change, the party's game handed over as text.
	var b := ArenaGame.new([] as Array[FighterStats], 0, 4, 11)
	b.sit_at(300, 3, fourth)
	var text := a.pack(saved)
	_check(b.unpack(text, {0: presets[0], 1: presets[1], 2: presets[2]}), "the game was read")
	_check(b.sim.tick == 300 and b.waves.seated[0] and not b.waves.seated[3], "it stands at the frame the newcomer joins")
	for f in range(300, 360):
		b.step(inputs_at.call(f))
	_check(b.checksum() == a.checksum(), "the newcomer's game ends where the party's does")


func test_a_kept_game_can_be_entered_again() -> void:
	var made := _with_newcomer(250)
	var g: ArenaGame = made[0]
	var text := g.checkpoint(g.save())
	var h := ArenaGame.new([] as Array[FighterStats], 0, 4, 11)
	var presets: Array = made[2]
	_check(h.unpack(text, {0: presets[0], 1: presets[1], 2: presets[2]}), "the kept game was read")
	_check(h.waves.seated.count(true) == 0, "nobody sits in a kept game")
	_check(h.sim.fighters.size() == g.sim.fighters.size() and h.waves.wave == g.waves.wave, "the soldiers are made again")
	var back := ArenaGame.player_stats(CATALOG.presets[0])
	h.sit_at(h.sim.tick, 0, back)
	h.step(_inputs([0, 0, 0, 0]))
	_check(h.waves.seated[0] and h.waves.party_size() == 1, "a player sits down in the kept game")


func test_a_newcomer_before_the_first_wave() -> void:
	var presets := _presets()
	var a := ArenaGame.new(presets, 0, 4, 11)
	var fourth := ArenaGame.player_stats(CATALOG.presets[3])
	a.sit_at(JOIN, 3, fourth)
	var saved: Dictionary
	var inputs_at := func(f: int) -> Array[SimInput]:
		var values: Array[int] = []
		for s in 4:
			values.append(_truth(s, f, 2) if s < 3 or f >= JOIN else 0)
		return _inputs(values)
	var a_checks := {}
	for f in 400:
		if f == JOIN:
			saved = a.save()
		a.step(inputs_at.call(f))
		a_checks[f] = a.checksum()
	var b := ArenaGame.new([] as Array[FighterStats], 0, 4, 11)
	b.sit_at(JOIN, 3, fourth)
	_check(b.unpack(a.pack(saved), {0: presets[0], 1: presets[1], 2: presets[2]}), "the game was read")
	for f in range(JOIN, 400):
		b.step(inputs_at.call(f))
		if b.checksum() != a_checks[f]:
			_check(false, "the newcomer's game differs from frame %d" % f)
			return
	_check(b.checksum() == a.checksum(), "a newcomer in the first wave ends where the party does")


func test_a_newcomer_builds_the_others_itself() -> void:
	var sheets: Array[FighterStats] = []
	for k in 4:
		var c := CharacterSheet.new()
		c.name = "P%d" % k
		c.level = 6
		c.archetype = &"barbarian"
		sheets.append(ArenaGame.player_stats(c.to_preset(CATALOG.presets, load("res://data/fighters/player.tres"))))
	var presets: Array[FighterStats] = [sheets[0], sheets[1]]
	var a := ArenaGame.new(presets, 0, 6, 11)
	a.sit_at(JOIN, 2, sheets[2])
	var saved: Dictionary
	var inputs_at := func(f: int) -> Array[SimInput]:
		var values: Array[int] = []
		for s in 4:
			values.append(_truth(s, f, 2) if s < 2 or f >= JOIN else 0)
		return _inputs(values)
	var a_checks := {}
	for f in 400:
		if f == JOIN:
			saved = a.save()
		a.step(inputs_at.call(f))
		a_checks[f] = a.checksum()
	var b := ArenaGame.new([] as Array[FighterStats], 0, 6, 11)
	b.sit_at(JOIN, 2, sheets[2])
	# The newcomer builds the fighters of the others itself: they are other objects than the party's.
	var own_copies := {0: sheets[0].duplicate(), 1: sheets[1].duplicate()}
	_check(b.unpack(a.pack(saved), own_copies), "the game was read")
	_check(own_copies[0].team == DungeonRunner.PLAYER_TEAM, "the players read into the game are on the players' team")
	for f in range(JOIN, 400):
		b.step(inputs_at.call(f))
		if b.checksum() != a_checks[f]:
			_check(false, "real sheets: the newcomer's game differs from frame %d" % f)
			return
