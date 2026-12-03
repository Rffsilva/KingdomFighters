extends SceneTree
## Headless tests for step 7b of the party netcode (OwnerSession in the game): the switch, the room transport (pieces,
## losses, a resent event over it), a whole co-op descent of three floors on the bad link (300 ms round trip, 10% loss),
## a teammate raising a fallen player, and the host leaving in the middle of the boss fight. Run with:
##   godot --headless --path . --script res://tests/test_owner_online.gd

var _failures: Array[String] = []
var _current := ""


## A WorldLink that sends nothing anywhere: `send_owner_packet` goes to another FakeRoom after a delay, or is lost.
class FakeRoom extends WorldLink:
	var peers := {}
	var delay := 2
	var loss := 0
	var rng := RandomNumberGenerator.new()
	var inflight: Array = []
	var now := 0
	var sent := 0
	var lost := 0

	func _init(id: int) -> void:
		super(HubTransport.new(), true, null, StatRules.new())
		my_id = id
		delving[id] = true

	func send_owner_packet(to: int, text: String, reliable := false, _direct := true) -> void:
		sent += 1
		if not reliable and loss > 0 and rng.randi_range(0, 99) < loss:
			lost += 1
			return
		var other: FakeRoom = peers.get(to)
		if other != null:
			other.inflight.append([now + delay, my_id, text])

	func deliver() -> void:
		var rest: Array = []
		for m in inflight:
			if m[0] <= now:
				owner_packet.emit(m[1], m[2])
			else:
				rest.append(m)
		inflight = rest


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_switch,
		test_the_room_transport_carries_long_texts_in_pieces,
		test_a_lost_event_is_resent_over_the_room_transport,
		test_a_fallen_player_is_raised_by_a_teammate,
		test_a_descent_of_three_floors_on_the_bad_link,
		test_the_host_leaves_in_the_middle_of_the_boss_fight,
		test_every_boss_floor_ends_the_same_on_guest_machines,
		test_the_deep_clock_and_depth_follow_the_host,
	]
	var only := OS.get_environment("ONLY")
	for t in tests:
		_current = t.get_method()
		if only != "" and only != _current:
			continue
		print("running ", _current)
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


func _finish_on(p: OwnerFloor.Party, host: int, limit: int, quiet := 180) -> void:
	var k := 0
	while k < limit and not OwnerFloor.done(p, host):
		OwnerFloor.play(p, 60)
		k += 60
	OwnerFloor.play(p, quiet, false)


func _agree_with(p: OwnerFloor.Party, host: int, who: Array) -> void:
	var a := p.sessions[host].game.runner
	for s in who:
		var g: DungeonGame = p.sessions[s].game
		var r := g.runner
		_check(r.finished == a.finished and r.failed == a.failed, "machine %d: finished %s/%s, the host's %s/%s" % [s, r.finished, r.failed, a.finished, a.failed])
		_check(r.kills == a.kills, "machine %d counts %d kills, the host %d" % [s, r.kills, a.kills])
		_check(r.kill_xp == a.kill_xp, "machine %d: XP %s, the host's %s" % [s, r.kill_xp, a.kill_xp])
		for i in range(r.players.size(), mini(g.sim.fighters.size(), p.sessions[host].game.sim.fighters.size())):
			var down: bool = g.sim.fighters[i].status == FighterState.Status.KO
			var host_down: bool = p.sessions[host].game.sim.fighters[i].status == FighterState.Status.KO
			_check(down == host_down, "monster %d is down on the host %s and on machine %d %s" % [i, host_down, s, down])


## Rooms for `n` machines whose seats are players 1..n, wired to each other, and a transport on each.
func _rooms(n: int, loss: int) -> Dictionary:
	var rooms: Array[FakeRoom] = []
	var transports: Array[OwnerRoomTransport] = []
	var seats: Array[int] = [-1, -1, -1, -1]
	for k in n:
		seats[k] = k + 1
	for k in n:
		var r := FakeRoom.new(k + 1)
		r.loss = loss
		r.rng.seed = 11 + k
		rooms.append(r)
	for k in n:
		for j in n:
			rooms[k].peers[j + 1] = rooms[j]
		transports.append(OwnerRoomTransport.new(rooms[k], seats))
	return {"rooms": rooms, "transports": transports}


func test_the_switch() -> void:
	PartyNet.forced = -1
	_check(PartyNet.use_owner(), "the owner's netcode is the default")
	PartyNet.forced = PartyNet.ROLLBACK
	_check(not PartyNet.use_owner(), "?kf_net=rollback (forced) picks PartySession")
	PartyNet.forced = PartyNet.OWNER
	_check(PartyNet.use_owner(), "forced to the owner's")
	PartyNet.forced = -1


func test_the_room_transport_carries_long_texts_in_pieces() -> void:
	var w := _rooms(2, 0)
	var bytes := PackedByteArray()
	for k in 40000:
		bytes.append(k % 251)
	# Seat 0 sends seat 1 a long game (reliable: pieces) and a short datagram.
	w.transports[0].send(1, bytes, true)
	w.transports[0].send(1, PackedByteArray([1, 2, 3]), false)
	for r in w.rooms:
		r.now = 10
		r.deliver()
	var got: Array[Dictionary] = w.transports[1].poll()
	_check(got.size() == 2, "two messages arrived (%d)" % got.size())
	if got.size() == 2:
		var big: Dictionary = got[0] if got[0].bytes.size() > 3 else got[1]
		var small: Dictionary = got[1] if got[0].bytes.size() > 3 else got[0]
		_check(big.bytes == bytes and big.from == 0, "the long text is whole")
		_check(small.bytes == PackedByteArray([1, 2, 3]) and small.from == 0, "the short one too, from seat 0")
	_check(w.rooms[0].sent > 8, "the long text went in pieces (%d datagrams)" % w.rooms[0].sent)
	# A seat nobody sits in is nobody.
	var before: int = w.rooms[0].sent
	w.transports[0].send(3, PackedByteArray([1]), false)
	_check(w.rooms[0].sent == before, "nothing goes to an empty seat")
	_check(w.transports[1].poll().is_empty(), "and nothing is left over")


func test_a_lost_event_is_resent_over_the_room_transport() -> void:
	# Two machines clear a floor over the room transport with 25% of the datagrams lost: the events are resent and the
	# machines agree.
	var p := OwnerFloor.party(2, 1, 5, 2, 0, 0)
	var w := _rooms(2, 25)
	for k in 2:
		p.sessions[k].link = w.transports[k]
		p.sessions[k].silence_ticks = 2000
	p.on_tick = func(party: OwnerFloor.Party) -> void:
		for r in w.rooms:
			r.now = party.tick
			r.deliver()
	_finish_on(p, 0, 9000, 240)
	_check(w.rooms[0].lost + w.rooms[1].lost > 20, "datagrams were lost (%d)" % [w.rooms[0].lost + w.rooms[1].lost])
	_check(p.sessions[0].events_resent + p.sessions[1].events_resent > 0, "events were resent")
	_check(p.sessions[0].game.runner.finished, "the host cleared the floor")
	_agree_with(p, 0, [1])
	_check(w.transports[1].received > 50, "the guest heard the host through the room (%d)" % w.transports[1].received)


func test_a_fallen_player_is_raised_by_a_teammate() -> void:
	var p := OwnerFloor.party(2, 1, 5, 4, 0, 0)
	# Quiet game: nobody presses anything for a while so they settle.
	OwnerFloor.play(p, 60, false)
	var s0 := p.sessions[0]
	var s1 := p.sessions[1]
	var me1: int = s1.own
	# Machine 1's fighter falls where it stands, and machine 0's stands beside it.
	var f1 := s1.game.sim.fighters[me1]
	s1.game.sim.hazard_hit(me1, 100000)
	_check(f1.status == FighterState.Status.KO and f1.is_tombstone(), "the fallen player lies as a tombstone")
	var at := f1.pos
	var f0 := s0.game.sim.fighters[s0.own]
	OwnerFloor.play(p, 40, false)
	_check(s0.game.sim.fighters[me1].is_tombstone(), "and so does their picture on the other machine")
	# Machine 0 walks up and swings until the tombstone breaks.
	var up := 0
	for k in 900:
		p.net.now = p.tick
		var input0 := SimInput.new()
		var d := s0.game.sim.fighters[me1].pos - f0.pos
		if absi(d.x) + absi(d.y) > 40 * CombatSim.UNITS_PER_PX:
			input0.move_dir = Facing.from_offset(d.x, d.y)
		else:
			input0.normal = k % 2 == 0
			f0.facing = Facing.from_offset(d.x, d.y) if d != Vector2i.ZERO else f0.facing
		s0.update(input0)
		s1.update(SimInput.new())
		p.tick += 1
		if f1.status != FighterState.Status.KO:
			up = k
			break
	_check(up > 0, "the fallen player got up after the swings (%d ticks)" % up)
	_check(f1.health_milli > 0, "with Health back")
	OwnerFloor.play(p, 90, false)
	_check(s0.game.sim.fighters[me1].status != FighterState.Status.KO, "and is up on the teammate's screen too")
	_check(not s0.game.runner.failed and not s1.game.runner.failed, "the run was never lost")
	_check(at != Vector2i.ZERO, "(they fell somewhere)")


func test_a_descent_of_three_floors_on_the_bad_link() -> void:
	# Three floors of the Crypt, a party of three on 300 ms round trip and 10% loss: each floor ends the same on every
	# machine (cleared, kills, XP, rooms), and nobody waits.
	for level in [1, 2, 3]:
		var p := OwnerFloor.party(3, level, 5, 9, 2, 10, OwnerSession.DEFAULT_LEAD, -1, OwnerFloor.SEED + level)
		_finish_on(p, 0, 12000, 240)
		_check(p.sessions[0].game.runner.finished, "floor %d: the host cleared it (failed %s)" % [level, p.sessions[0].game.runner.failed])
		_agree_with(p, 0, [1, 2])
		for s in 3:
			_check(p.sessions[s].ticks_played == p.tick, "floor %d: machine %d never waits" % [level, s])
			_check(p.sessions[s].game.runner.finished == p.sessions[0].game.runner.finished, "floor %d: machine %d agrees on the end" % [level, s])
		_check(p.sessions[1].game.runner.kill_xp[1] > 0, "floor %d: a guest earned XP" % level)


func test_the_host_leaves_in_the_middle_of_the_boss_fight() -> void:
	var p := OwnerFloor.party(4, 4, 12, 9, 2, 10, OwnerSession.DEFAULT_LEAD)
	var host := p.sessions[0].game
	var boss := -1
	var k := 0
	while k < 9000 and boss < 0:
		OwnerFloor.play(p, 30)
		k += 30
		for i in range(4, host.sim.fighters.size()):
			if BossRules.is_boss(host.sim.fighters[i]) and not host.sim.fighters[i].dormant:
				boss = i
	_check(boss >= 0, "the boss woke (%d ticks)" % k)
	OwnerFloor.play(p, 120)
	p.sessions[0].leave()
	OwnerFloor.play(p, 240)
	_check(p.sessions[1].is_host() and p.sessions[1].took_over == 1, "the lowest seat took over mid-fight")
	_finish_on(p, 1, 14000, 300)
	var g := p.sessions[1].game
	_check(g.runner.finished, "the party finished the boss floor without its first host (failed %s)" % g.runner.failed)
	_check(g.sim.fighters[boss].status == FighterState.Status.KO, "the boss is down on the new host")
	_agree_with(p, 1, [2, 3])
	for s in [2, 3]:
		_check(p.sessions[s].game.sim.fighters[boss].status == FighterState.Status.KO, "the boss is down on machine %d" % s)


func test_every_boss_floor_ends_the_same_on_guest_machines() -> void:
	# The boss script of each theme (the hexmaster's ward, the bonecaller's raised dead, the forge's heat, ...) runs on the
	# host and follows on the guests: three machines on the bad link end with the boss down and the floor cleared.
	var themes: Array[DungeonTheme] = []
	for t in DungeonRun.THEMES:
		themes.append(t)
	var only := OS.get_environment("THEME")
	for theme in themes:
		if only != "" and only != str(theme.id):
			continue
		if theme.id == &"graveyard":
			# The bots cannot clear it, alone or in a party (its dead get up again and some stay out of their reach): no end
			# to compare. The bonecaller's raised dead are in the Warcamp.
			continue
		var level := theme.level_of_floor(theme.floor_count())
		var p := OwnerFloor.party(3, level, 20, 9, 2, 10, OwnerSession.DEFAULT_LEAD, -1, OwnerFloor.SEED, 1, theme)
		_finish_on(p, 0, 16000, 300)
		var host := p.sessions[0].game
		var name := str(theme.id)
		_check(host.runner.finished, "%s: the host cleared the boss floor (failed %s)" % [name, host.runner.failed])
		var boss := -1
		for i in range(host.runner.players.size(), host.sim.fighters.size()):
			if BossRules.is_boss(host.sim.fighters[i]):
				boss = i
		_check(boss >= 0 and host.sim.fighters[boss].status == FighterState.Status.KO, "%s: the boss is down on the host" % name)
		_agree_with(p, 0, [1, 2])
		for s in [1, 2]:
			var g := p.sessions[s].game
			_check(boss >= 0 and boss < g.sim.fighters.size() and g.sim.fighters[boss].status == FighterState.Status.KO, "%s: the boss is down on machine %d" % [name, s])
			var raised_host := 0
			var raised_guest := 0
			for i in range(host.runner.players.size(), mini(host.sim.fighters.size(), g.sim.fighters.size())):
				raised_host += 1 if host.sim.fighters[i].raised else 0
				raised_guest += 1 if g.sim.fighters[i].raised else 0
			_check(raised_host == raised_guest or raised_guest >= raised_host, "%s: machine %d knows the dead the boss raised (%d, the host %d)" % [name, s, raised_guest, raised_host])
		var raised := 0
		for i in range(host.runner.players.size(), host.sim.fighters.size()):
			raised += 1 if host.sim.fighters[i].raised else 0
		print("  ", name, " ticks ", p.tick, ", dead raised by the boss on the host ", raised)


func test_the_deep_clock_and_depth_follow_the_host() -> void:
	# A Deep run (Depth 3: monster level 33): the sand clock, the Depth and its curses are the host's; a guest's screen
	# shows the host's clock, and a clear in time (or late) is the same fact everywhere.
	var depth := 3
	var monster_level := DungeonRun.DEEP.monster_level(depth)
	var p := OwnerFloor.party(3, 4, monster_level, 9, 2, 10, OwnerSession.DEFAULT_LEAD)
	for s in 3:
		var r: DungeonRunner = p.sessions[s].game.runner
		_check(p.sessions[s].game.run.depth == depth and r.has_clock() and r.clock_limit == p.sessions[0].game.runner.clock_limit,
			"machine %d plays Depth %d with the host's clock limit (%d)" % [s, depth, r.clock_limit])
	var worst := 0
	for k in 20:
		OwnerFloor.play(p, 60)
		for s in [1, 2]:
			worst = maxi(worst, absi(p.sessions[s].game.runner.ticks - p.sessions[0].game.runner.ticks))
	_check(p.sessions[0].game.runner.ticks > 1000, "the clock runs (%d)" % p.sessions[0].game.runner.ticks)
	_check(worst <= 60, "a guest's clock is within %d ticks of the host's (a second: the host's report is a one way trip old, a lost one older)" % worst)
	_check(p.sessions[1].game.runner.clock_left() > 0 and p.sessions[1].game.runner.clock_left() <= p.sessions[1].game.runner.clock_limit, "and counts down")
	# The host leaves: the new host's clock goes on from where it was.
	var before: int = p.sessions[1].game.runner.ticks
	p.sessions[0].leave()
	OwnerFloor.play(p, 300)
	_check(p.sessions[1].is_host() and p.sessions[1].game.runner.ticks >= before + 250, "the new host keeps the clock (%d -> %d)" % [before, p.sessions[1].game.runner.ticks])
	_check(absi(p.sessions[2].game.runner.ticks - p.sessions[1].game.runner.ticks) <= 40, "and the other guest follows it")
