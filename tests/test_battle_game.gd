extends SceneTree
## Headless tests for the online siege's game (BattleGame, docs/design/battles.md, Online lanes): a saved game resumes
## identically, two and three seats behind a slow lossy link end where a netcode-free game does, an order moves only
## its seat's lane, a player who leaves ends the same everywhere and their lane holds, the order travels in NetInput.
##   godot --headless --path . --script res://tests/test_battle_game.gd

const PLAY_TICKS := 300
const KIT := {"army": {"grunt": 20, "champion": 6, "archer": 6, "elite": 2}, "gate": 100, "bonus": 0, "archers": 0, "sworn": []}

var _failures: Array[String] = []
var _current := ""
var _players := 3


func _init() -> void:
	PartySession.own_places = false
	var tests: Array[Callable] = [
		test_the_order_travels_in_the_input,
		test_a_saved_game_resumes_identically,
		test_three_peers_agree,
		test_two_peers_agree,
		test_an_order_moves_only_its_seats_lane,
		test_a_player_who_leaves_ends_the_same_everywhere,
		test_an_empty_seat_has_no_fighter,
	]
	for t in tests:
		_current = t.get_method()
		_players = 3
		t.call()
	if _failures.is_empty():
		print("test_battle_game: all passed")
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
	for k in _players:
		out.append(SurvivorCards.sample_character([&"barbarian", &"ranger", &"cleric"][k], 8))
	return out


## The Kingdom's siege with the first wave early, so a few hundred ticks have attackers in them.
func _config() -> BattleConfig:
	var c: BattleConfig = preload("res://data/battles/battle_config.tres").duplicate()
	c.wave_first_tick = 40
	return c


func _game() -> BattleGame:
	return BattleGame.new(21, 1, &"goblin", _sheets(), KIT, _config())


## What seat `side` presses at frame `f`: a walk, some blows, and seat 1's Push at frame 12.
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
	if side == 1 and f == 12:
		input.order = BattleConfig.ORDER_PUSH
	return NetInput.pack(input)


func _truth(side: int, g: int, delay: int) -> int:
	return 0 if g < delay else _script(side, g - delay)


func _inputs(values: Array[int]) -> Array[SimInput]:
	var out: Array[SimInput] = []
	for v in values:
		out.append(NetInput.unpack(v))
	return out


func _reference(frames: int, delay: int, left := {}) -> BattleGame:
	var g := _game()
	for f in frames:
		var values: Array[int] = []
		for s in _players:
			values.append(0 if left.has(s) and f >= left[s] else _truth(s, f, delay))
		if left.has(f - 0):
			pass
		for s in left:
			if f == left[s]:
				g.get_up_at(f, s)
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
	for s in _players:
		p.sessions.append(PartySession.new(_game(), s, _players, delay, predict, save_every))
		for t in _players:
			if s != t:
				p.links[[s, t]] = Link.new(link_delay + (s + t) % 3, jitter, loss, seed)
				seed += 1
	return p


func _play(p: Party, ticks: int) -> void:
	for now in ticks:
		for s in _players:
			if p.leaves.has(s) and now >= p.leaves[s]:
				continue
			var session: PartySession = p.sessions[s]
			for t in _players:
				if t != s:
					for packet in (p.links[[t, s]] as Link).pop_due(now):
						session.receive(packet)
			session.update(_script(s, session.frame))
			for packet in session.outgoing:
				p.sent_to[s] = maxi(p.sent_to[s], PartySession.frames_sent(packet.split(";")))
				for t in _players:
					if t != s:
						(p.links[[s, t]] as Link).push(packet, now)
			session.outgoing.clear()
		for s in p.leaves:
			if now == p.leaves[s] + 40:
				for t in _players:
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


func test_the_order_travels_in_the_input() -> void:
	for o in 4:
		var input := SimInput.new()
		input.order = o
		input.restock = true
		input.pick = 2
		input.auto_flags = AutoFlags.ALL
		var back := NetInput.unpack(NetInput.pack(input))
		_check(back.order == o and back.restock and back.pick == 2 and back.auto_flags == AutoFlags.ALL, "order %d should survive packing with the other fields" % o)
	var plain := SimInput.new()
	plain.normal = true
	_check(NetInput.pack(plain) >> NetInput.ORDER_SHIFT == 0, "an input with no order has the order bits clear")
	var held := SimInput.new()
	held.order = 2
	_check(NetInput.predict(NetInput.pack(held)) & NetInput.ORDER_MASK == 0, "a guess never repeats an order")


func test_a_saved_game_resumes_identically() -> void:
	var g := _game()
	var saved: Dictionary
	for f in 260:
		if f == 90:
			saved = g.save()
		var values: Array[int] = []
		for s in _players:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	var end := g.checksum()
	_check(g.runner.enemies_alive() > 0 or g.runner.kills > 0, "the first wave should have come")
	g.load(saved)
	_check(g.sim.tick == 90, "tick should go back to 90, was %d" % g.sim.tick)
	for f in range(90, 260):
		var values: Array[int] = []
		for s in _players:
			values.append(_truth(s, f, 2))
		g.step(_inputs(values))
	_check(g.checksum() == end, "replaying from a saved state should end in the same state")
	_check(_reference(260, 2).checksum() == end, "a game that was rewound should match one that never was")


func test_three_peers_agree() -> void:
	var p := _party()
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all should have played the whole script")
	_agree(p)


func test_two_peers_agree() -> void:
	_players = 2
	var p := _party(2, 8, 3)
	_play(p, PLAY_TICKS + 500)
	_check(_converged(p), "all should have played the whole script")
	_agree(p)


func test_an_order_moves_only_its_seats_lane() -> void:
	var g := _game()
	_check(g.player_count() == 3, "three players sit")
	var lanes := [g.lane_of(0), g.lane_of(1), g.lane_of(2)]
	_check(lanes[0] == g.battle.leader_lane, "the starter takes the middle lane")
	_check(lanes[1] != lanes[0] and lanes[2] != lanes[0] and lanes[1] != lanes[2], "the three lanes are three")
	for f in 40:
		var values: Array[int] = []
		for s in _players:
			values.append(NetInput.pack(_one_order(s, f)))
		g.step(_inputs(values))
	_check(g.runner.orders[g.player_index(1)] == BattleConfig.ORDER_PUSH, "seat 1's order is Push")
	_check(g.runner.orders[g.player_index(0)] == g.battle.default_order and g.runner.orders[g.player_index(2)] == g.battle.default_order, "the other seats' orders did not move")
	var pushed := 0
	var held := 0
	for slot in g.runner.allies:
		var lane: int = g.runner.allies[slot].lane
		var f := g.sim.fighters[slot]
		var goal_px: Vector2i = f.ai_goal / CombatSim.UNITS_PER_PX if f.ai_goal_on else Vector2i.ZERO
		if lane == lanes[1]:
			pushed += 1
			_check(goal_px.y == g.runner.push_spot_px(lane, g.runner.allies[slot].n).y, "a soldier of seat 1's lane goes to the push spot")
		else:
			held += 1
			_check(goal_px.y == g.runner.hold_spot_px(lane, g.runner.allies[slot].n).y, "a soldier of another lane holds")
	_check(pushed > 0 and held > 0, "both lanes have soldiers (%d / %d)" % [pushed, held])


func _one_order(side: int, f: int) -> SimInput:
	var input := SimInput.new()
	if side == 1 and f == 5:
		input.order = BattleConfig.ORDER_PUSH
	return input


func test_a_player_who_leaves_ends_the_same_everywhere() -> void:
	var p := _party()
	p.leaves[2] = 150
	_play(p, PLAY_TICKS + 500)
	for s in [0, 1]:
		var session: PartySession = p.sessions[s]
		_check(session.desync_frame == -1, "side %d agrees after the leaver" % s)
		_check(not (session.game as BattleGame).is_seated(2), "the leaver's seat is empty")
		_check((session.game as BattleGame).sim.fighters[(session.game as BattleGame).slot_of[2]].status == FighterState.Status.KO, "the leaver lies down")
		_check(not (session.game as BattleGame).sim.fighters[(session.game as BattleGame).slot_of[2]].is_tombstone(), "the leaver is no tombstone to break")
	var a: BattleGame = p.sessions[0].game
	var b: BattleGame = p.sessions[1].game
	_check(a.sim.tick == b.sim.tick and a.checksum() == b.checksum(), "the two who stayed end in one state")
	# The leaver's lane holds: its soldiers keep the hold spot whatever its last order was.
	var g: BattleGame = p.sessions[0].game
	var lane := g.lane_of(2)
	for slot in g.runner.allies:
		if g.runner.allies[slot].lane == lane and g.sim.fighters[slot].status != FighterState.Status.KO:
			var f := g.sim.fighters[slot]
			var goal_px: Vector2i = f.ai_goal / CombatSim.UNITS_PER_PX
			_check(goal_px.y == g.runner.hold_spot_px(lane, g.runner.allies[slot].n).y, "a soldier of the leaver's lane holds")


func test_an_empty_seat_has_no_fighter() -> void:
	var sheets := _sheets()
	sheets[2] = null
	var g := BattleGame.new(21, 1, &"goblin", sheets, KIT, _config())
	_check(g.player_count() == 2 and g.slot_of[2] == -1 and not g.is_seated(2), "two players sit, the third seat is empty")
	_check(g.lane_of(2) == -1, "no lane for an empty seat")
	var seen := {}
	for slot in g.runner.allies:
		seen[g.runner.allies[slot].lane] = true
	for f in 60:
		g.step(_inputs([0, 0, 0]))
	_check(g.runner.tick == 60, "the siege goes on with two")
	_check(g.place_of(2) == Vector3i.ZERO, "an empty seat has no place")
