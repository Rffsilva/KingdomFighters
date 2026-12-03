extends SceneTree
## Headless tests for the Open World party's game (WorldGame): a saved game resumes identically, camps and a field boss's
## yard survive a rollback, three players behind a slow lossy link end where a netcode-free game does, and a player who
## leaves ends the same everywhere. Run with:
##   godot --headless --path . --script res://tests/test_world_game.gd

const PLAY_TICKS := 300
const PLAYERS := 3

var _failures: Array[String] = []
var _current := ""
## Which camp the party stands at (a plain camp, then a boss yard).
var _camp := 0
var _region: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")


func _init() -> void:
	PartySession.own_places = false
	var tests: Array[Callable] = [
		test_a_saved_game_resumes_identically,
		test_peers_agree_at_a_camp,
		test_peers_agree_in_a_boss_yard,
		test_peers_agree_in_the_trolls_yard,
		test_peers_agree_in_ulgrims_arena,
		test_a_player_who_leaves_ends_the_same_everywhere,
		test_a_fallen_party_wakes_at_the_outpost,
		test_a_restock_is_an_in_sim_action,
		test_a_newcomer_reads_the_game_and_agrees,
		test_a_newcomer_in_a_boss_yard,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_world_game: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _sheets() -> Array:
	var out: Array = []
	for k in PLAYERS:
		out.append(SurvivorCards.sample_character([&"barbarian", &"ranger", &"cleric"][k], 5))
	return out


## A game with the party standing at camp `_camp`.
func _game() -> WorldGame:
	var g := WorldGame.new(WorldRun.new(_region, 11, maxi(5, _region.levels.x)), _sheets())
	var camp: Dictionary = g.map.camps[_camp]
	for s in PLAYERS:
		g.sim.fighters[s].pos = (camp.center + Vector2i(60 * s, 380)) * CombatSim.UNITS_PER_PX
	return g


func _script(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 25) * 7 + side * 3) % 9 - 1
	input.defense_held = (f / 15 + side) % 5 == 0
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 7 == 0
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


func _reference(frames: int, delay: int, left := {}) -> WorldGame:
	var g := _game()
	for f in frames:
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(0 if left.has(s) and f >= left[s] else _truth(s, f, delay))
		g.step(_inputs(values))
	return g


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


class Party:
	var sessions: Array[PartySession] = []
	var links := {}
	var sent_to: Array[int] = [0, 0, 0]
	var leaves := {}


func _party(delay := 2, predict := 8, save_every := 1, link_delay := 4, jitter := 3, loss := 10) -> Party:
	var p := Party.new()
	var seed := 1
	for s in PLAYERS:
		p.sessions.append(PartySession.new(_game(), s, PLAYERS, delay, predict, save_every))
		for t in PLAYERS:
			if s != t:
				p.links[[s, t]] = Link.new(link_delay + (s + t) % 3, jitter, loss, seed)
				seed += 1
	return p


func _play(p: Party, ticks: int) -> void:
	for now in ticks:
		for s in PLAYERS:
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
		for s in p.leaves:
			if now == p.leaves[s] + 40:
				for t in PLAYERS:
					if t != s:
						(p.sessions[t] as PartySession).finish(s, p.sent_to[s])


func _converged(p: Party) -> bool:
	for s in p.sessions:
		if s.frame < PLAY_TICKS + s.input_delay + 2:
			return false
	return true


func _agree(p: Party, left := {}) -> void:
	var rolled := 0
	for s in p.sessions:
		if left.has(s.local_side):
			continue
		rolled += s.rollbacks
		_check(s.desync_frame == -1, "side %d's checksums should agree (%d)" % [s.local_side, s.desync_frame])
		var ref := _reference(s.frame, s.input_delay, left)
		_check(ref.checksum() == s.game.checksum(), "side %d should end where a netcode-free game does (frame %d)" % [s.local_side, s.frame])
	_check(rolled > 0, "a slow link should make the players roll back")


func test_a_saved_game_resumes_identically() -> void:
	_camp = 0
	var g := _game()
	var saved: Dictionary
	for f in 260:
		if f == 90:
			saved = g.save()
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	var end := g.checksum()
	_check(g.runner.alive_count() > 0, "the party should have woken a camp")
	g.load(saved)
	_check(g.sim.tick == 90, "tick should go back to 90, was %d" % g.sim.tick)
	for f in range(90, 260):
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	_check(g.checksum() == end, "replaying from a saved state should end in the same state")
	_check(_reference(260, 2).checksum() == end, "a game that was rewound should match one that never was")


func test_peers_agree_at_a_camp() -> void:
	_camp = 0
	var p := _party(2, 8, 1, 4, 3, 10)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	_agree(p)


func test_peers_agree_in_a_boss_yard() -> void:
	_camp = 5
	var g := _game()
	for k in g.map.camps.size():
		if g.map.camps[k].get("boss", &"") == &"snaggle":
			_camp = k
	var p := _party(2, 8, 3, 4, 3, 8)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	_check((p.sessions[0].game as WorldGame).runner.camps[_camp].field != null, "the boss yard's mechanic is running")
	_agree(p)


## The Deepmoss's boss yard (Mossback's moss) and Ulgrim's fight run on the same rollback netcode (2026-11-07).
func test_peers_agree_in_the_trolls_yard() -> void:
	_region = preload("res://data/world/regions/deepmoss.tres")
	_camp = 5
	var g := _game()
	for k in g.map.camps.size():
		if g.map.camps[k].get("boss", &"") == &"mossback":
			_camp = k
	var p := _party(2, 8, 3, 4, 3, 8)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	_check((p.sessions[0].game as WorldGame).runner.camps[_camp].field is TrollBoss, "Mossback's mechanic is running")
	_agree(p)
	_region = preload("res://data/world/regions/scrapmoor.tres")


func test_peers_agree_in_ulgrims_arena() -> void:
	_region = preload("res://data/world/regions/ulgrim_arena.tres")
	_camp = 0
	var p := _party(2, 8, 3, 4, 3, 8)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all three should have played the whole script")
	_check((p.sessions[0].game as WorldGame).runner.god_fight() is UlgrimFight, "Ulgrim's fight is running")
	_agree(p)
	_region = preload("res://data/world/regions/scrapmoor.tres")


func test_a_player_who_leaves_ends_the_same_everywhere() -> void:
	_camp = 0
	var p := _party(2, 8, 1, 3, 2, 5)
	p.leaves[2] = 150
	_play(p, PLAY_TICKS + 500)
	var last: int = p.sent_to[2]
	for s in 2:
		var session: PartySession = p.sessions[s]
		_check(session.desync_frame == -1, "side %d agrees after the leaver" % s)
		_check(not (session.game as WorldGame).is_seated(2), "the leaver's seat is empty")
	var a: WorldGame = p.sessions[0].game
	var b: WorldGame = p.sessions[1].game
	_check(a.sim.tick == b.sim.tick and a.checksum() == b.checksum(), "the two who stayed end in one state")
	_check(last > 0, "the leaver sent something")


func test_a_fallen_party_wakes_at_the_outpost() -> void:
	_camp = 0
	var g := _game()
	var idle: Array[SimInput] = [SimInput.new(), SimInput.new(), SimInput.new(), SimInput.new()]
	for s in PLAYERS:
		g.sim.fighters[s].health_milli = 0
		g.sim.fighters[s].status = FighterState.Status.KO
	var stood := false
	for n in WorldGame.FALL_TICKS + 20:
		g.step(idle)
		for e in g.step_events():
			stood = stood or e.type == "stood_up"
	_check(stood and not g.runner.failed, "the game stands the party up after the fall")
	var at: Vector2i = g.sim.fighters[0].pos / CombatSim.UNITS_PER_PX
	_check(g.sim.fighters[0].status != FighterState.Status.KO and (at - g.map.spawn).length() < 400.0, "at the outpost")
	_check(g.sim.fighters[3].status == FighterState.Status.KO, "the empty seat stays down")


## The Quartermaster restocks from the party's coins when a seat's input asks, the same in every game.
func test_a_restock_is_an_in_sim_action() -> void:
	var packed := NetInput.pack(NetInput.unpack(1 << NetInput.RESTOCK_BIT))
	_check(NetInput.unpack(packed).restock and packed >> NetInput.RESTOCK_BIT == 1, "the restock bit travels")
	_check(not NetInput.unpack(NetInput.predict(packed)).restock, "a prediction does not repeat it")
	_camp = 0
	var g := _game()
	var f := g.sim.fighters[1]
	f.pos = g.map.quartermaster * CombatSim.UNITS_PER_PX
	f.health_milli = 1000
	var ask: Array[SimInput] = [SimInput.new(), SimInput.new(), SimInput.new(), SimInput.new()]
	ask[1].restock = true
	g.sim.gold = 0
	g.step(ask)
	_check(f.health_milli < f.max_health() * 1000, "no coins, no restock")
	var cost := g.runner.restock_cost()
	g.sim.gold = cost + 7
	g.step(ask)
	_check(f.health_milli >= f.max_health() * 1000 - 1000, "he fills Health back up")
	_check(g.sim.gold == 7, "the party's pool pays the price")
	f.health_milli = 1000
	f.pos = g.map.spawn * CombatSim.UNITS_PER_PX + Vector2i(5000, 5000) * CombatSim.UNITS_PER_PX
	g.sim.gold = cost
	g.step(ask)
	_check(g.sim.gold == cost, "away from him nothing happens")


## A fourth player joins a party that is fighting: their game reads the packed game, sits down at the same tick, and
## from then on it is the same as the party's.
func _newcomer_agrees(camp: int) -> void:
	_camp = camp
	var host := _game()
	for f in 240:
		var values: Array[int] = []
		for s in PLAYERS:
			values.append(_truth(s, f, 2))
		values.append(0)
		host.step(_inputs(values))
	_check(host.runner.alive_count() > 0, "camp %d should be awake" % camp)
	var seat_stats := {}
	for s in PLAYERS:
		seat_stats[s] = WorldGame.stats_of(_sheets()[s])
	var late := WorldGame.new(WorldRun.new(preload("res://data/world/regions/scrapmoor.tres"), 11, 5), [], PLAYERS)
	var text := host.pack(host.save())
	_check(late.unpack(text, seat_stats), "the newcomer reads the game")
	_check(late.checksum() == host.checksum(), "camp %d: the read game is the party's" % camp)
	var newcomer := WorldGame.stats_of(SurvivorCards.sample_character(&"wizard", 5))
	var at := host.sim.tick + 3
	host.sit_at(at, 3, newcomer)
	late.sit_at(at, 3, newcomer)
	for f in 200:
		var values: Array[int] = []
		for s in 4:
			values.append(_script(s, f))
		var inputs := _inputs(values)
		host.step(inputs)
		late.step(inputs)
		if host.checksum() != late.checksum():
			_check(false, "camp %d: the games parted %d ticks after the newcomer came" % [camp, f])
			return
	_check(host.is_seated(3) and late.is_seated(3), "the newcomer sits in seat 3")
	_check(host.sim.fighters[3].status != FighterState.Status.KO or host.sim.tick > at, "the newcomer is in the game")


func test_a_newcomer_reads_the_game_and_agrees() -> void:
	_newcomer_agrees(0)


func test_a_newcomer_in_a_boss_yard() -> void:
	var boss := 0
	var g := _game()
	for k in g.map.camps.size():
		if g.map.camps[k].has("boss"):
			boss = k
			break
	_newcomer_agrees(boss)

