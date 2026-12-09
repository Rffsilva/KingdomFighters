extends SceneTree
## Headless tests for the party netcode probe (OwnerSession, step 6 of Combat for online play): machines that
## never rewind and never wait, on a perfect and on a bad fake link. Run with:
##   godot --headless --path . --script res://tests/test_owner_session.gd

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_two_machines_on_a_perfect_link_clear_the_room,
		test_four_machines_on_a_bad_link_clear_the_room,
		test_nobody_moves_your_own_fighter,
		test_a_monsters_hit_lands_only_on_its_victims_machine,
		test_a_lost_event_is_sent_again,
		test_bytes_are_counted,
		test_solo_behaviour_is_unchanged,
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


class Party:
	var net: OwnerFakeNet
	var sessions: Array[OwnerSession] = []
	var n := 0
	var tick := 0


func _party(n: int, delay: int, jitter: int, loss: int, seed := 1) -> Party:
	var p := Party.new()
	p.n = n
	p.net = OwnerFakeNet.new(n, seed, delay, jitter, loss)
	for s in n:
		var g := OwnerSession.make_game(OwnerScenario.run(n), OwnerScenario.presets(n), s)
		OwnerScenario.enter_room(g, n)
		p.sessions.append(OwnerSession.new(g, s, n, p.net.endpoint(s)))
	return p


func _play(p: Party, ticks: int, idle := false) -> void:
	for k in ticks:
		p.net.now = p.tick
		for s in p.n:
			var input := SimInput.new() if idle else OwnerScenario.bot(p.sessions[s].game, s, p.n, p.tick)
			p.sessions[s].update(input)
		p.tick += 1


func _alive(p: Party, s: int) -> int:
	return OwnerScenario.living_monsters(p.sessions[s].game, p.n)


func _all_dead(p: Party) -> bool:
	for s in p.n:
		if _alive(p, s) != 0:
			return false
	return true


func test_two_machines_on_a_perfect_link_clear_the_room() -> void:
	var p := _party(2, 1, 0, 0)
	_play(p, 2400)
	_check(_all_dead(p), "every monster should be dead on both machines")
	_check(p.sessions[0].game.runner.rooms.size() > 0, "a room was played")
	for s in 2:
		_check(p.sessions[s].ticks_played == 2400, "machine %d played every tick, it never waits" % s)


func test_four_machines_on_a_bad_link_clear_the_room() -> void:
	# 150 ms one way (9 ticks), 30 ms of jitter, one packet in ten lost.
	var p := _party(4, 9, 2, 10)
	_play(p, 3600)
	_play(p, 120, true)
	for s in 4:
		_check(_alive(p, s) == 0, "machine %d still shows %d monsters alive" % [s, _alive(p, s)])
		_check(p.sessions[s].ticks_played == 3720, "machine %d never waits" % s)
	# Alive or dead is the same on every machine, monster by monster.
	var host := p.sessions[0].game.sim
	for s in range(1, 4):
		var sim := p.sessions[s].game.sim
		for i in range(4, host.fighters.size()):
			var a: bool = host.fighters[i].status == FighterState.Status.KO
			var b: bool = sim.fighters[i].status == FighterState.Status.KO
			_check(a == b, "monster %d is dead on the host %s and on machine %d %s" % [i, a, s, b])


func test_nobody_moves_your_own_fighter() -> void:
	var p := _party(2, 2, 0, 0)
	_play(p, 60)
	var mine := p.sessions[1]
	var at := mine.game.sim.fighters[mine.own].pos
	# A datagram that claims to come from this machine itself, saying its fighter stands far away.
	var b := StreamPeerBuffer.new()
	b.put_u8(1)
	b.put_u32(9999)
	b.put_u32(0)
	b.put_u8(OwnerSession.SNAP)
	b.put_32(123456789)
	b.put_32(-5)
	b.put_u8(0)
	b.put_u8(0)
	b.put_32(1)
	b.put_u16(0)
	mine._read(b.data_array)
	mine._show_remote()
	_check(mine.game.sim.fighters[mine.own].pos == at, "the network moved the machine's own fighter")
	_check(mine.game.sim.fighters[mine.own].health_milli > 1, "the network changed the machine's own Health")
	# And in play: a fighter's own position after a tick comes from its own sim, never a snapshot (the host's
	# replica of it is somewhere else, the machine's own is not the replica's).
	_check(not mine.game.sim.fighters[mine.own].stats.replica, "own fighter is not a replica")
	_check(mine.game.sim.fighters[0].stats.replica, "the others are replicas")


func test_a_monsters_hit_lands_only_on_its_victims_machine() -> void:
	# Each machine counts the hits on each player in its own sim. Machine 1 never reaches machine 0.
	var p := _party(2, 1, 0, 0)
	p.net.direction(1, 0).cut = true
	var hits := {}
	for k in 900:
		_play(p, 1)
		for s in 2:
			for e in p.sessions[s].game.sim.events:
				if e.get("type", "") == "hit" and e.target < 2:
					var key := Vector2i(s, e.target)
					hits[key] = hits.get(key, 0) + 1
	_check(hits.get(Vector2i(0, 0), 0) > 0, "machine 0 should be hit on its own fighter")
	_check(hits.get(Vector2i(1, 1), 0) > 0, "machine 1 should be hit on its own fighter")
	_check(hits.get(Vector2i(0, 1), 0) == 0, "machine 0 must not hit machine 1's fighter (a replica there)")
	_check(hits.get(Vector2i(1, 0), 0) == 0, "machine 1 must not hit machine 0's fighter (a replica there)")


func test_a_lost_event_is_sent_again() -> void:
	var p := _party(3, 4, 1, 35)
	_play(p, 1500)
	var resent := 0
	for s in 3:
		resent += p.sessions[s].events_resent
	_check(resent > 0, "a third of the packets were lost, some event should have gone out again")
	# The link heals: everything still waiting for an ack gets one.
	for key in p.net.directions:
		p.net.directions[key].loss_percent = 0
	_play(p, 600, true)
	for s in 3:
		for q in 3:
			if q != s:
				_check((p.sessions[s]._out[q] as Array).is_empty(), "machine %d still waits for acks from %d" % [s, q])
	var reported := 0
	for s in range(1, 3):
		reported += p.sessions[s].hits_reported
	_check(reported > 0 and p.sessions[0].hits_applied > 0, "guests reported hits and the host applied them")


func test_bytes_are_counted() -> void:
	var p := _party(3, 2, 0, 0)
	_play(p, 600)
	for s in 3:
		_check(p.sessions[s].bytes_sent > 0, "machine %d counted no bytes" % s)
		_check(p.sessions[s].bytes_sent == p.net.bytes_sent[s], "machine %d counts %d, the link saw %d" % [s, p.sessions[s].bytes_sent, p.net.bytes_sent[s]])
	_check(p.sessions[0].bytes_sent > p.sessions[1].bytes_sent, "the host sends the monsters too")


func test_solo_behaviour_is_unchanged() -> void:
	# The sim hook is off in an ordinary game, and two games stepped the same way end the same.
	var checks: Array[int] = []
	for k in 2:
		var g := DungeonGame.new(OwnerScenario.run(2), OwnerScenario.presets(2))
		_check(not g.sim.scripted_monsters, "scripted_monsters must be off in an ordinary game")
		OwnerScenario.enter_room(g, 2)
		for t in 400:
			var inputs: Array[SimInput] = [OwnerScenario.bot(g, 0, 2, t), OwnerScenario.bot(g, 1, 2, t)]
			g.step(inputs)
		checks.append(g.checksum())
	_check(checks[0] == checks[1], "the same inputs must give the same game")
	var g := DungeonGame.new(OwnerScenario.run(2), OwnerScenario.presets(2))
	for f in g.sim.fighters:
		_check(not f.stats.replica, "an ordinary game has no replicas")
