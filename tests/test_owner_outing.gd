extends SceneTree
## The Open World where the owner decides (step 8a of the party netcode; docs/design/open-world.md, Online): a party of
## bots on a fake bad link (300 ms round trip, 10% loss) clears the first camp of the Scrapmoor and ends it the same on
## every machine, a boss yard's mechanic runs, its hazard hurts the victim on the victim's machine, a player's own
## fighter is never moved by the network, a fallen party wakes at the outpost, a player joins, a player leaves and the
## host leaves. Run with:
##   godot --headless --path . --script res://tests/test_owner_outing.gd

const SCRAPMOOR: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const BAD_DELAY := 9
const BAD_JITTER := 2
const BAD_LOSS := 10
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_first_camp_is_cleared_the_same_everywhere,
		test_a_fighter_is_never_moved_by_the_network,
		test_a_boss_yard_runs_and_its_hazard_hurts_the_victim,
		test_a_bounce_plate_pushes_the_victims_own_machine,
		test_field_boss_and_god_fights_end_the_same_everywhere,
		test_a_fallen_party_wakes_at_the_outpost,
		test_a_player_joins_and_a_player_leaves,
		test_the_host_leaves,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_owner_outing: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _same_count(p, players: int) -> bool:
	var h: WorldRunner = p.games[0].runner
	for s in players:
		var r: WorldRunner = p.games[s].runner
		if r.kills != h.kills or r.xp != h.xp:
			return false
	return true


func test_the_first_camp_is_cleared_the_same_everywhere() -> void:
	for players in [2, 4]:
		var p := OwnerModes.outing(players, SCRAPMOOR, 0, BAD_DELAY, BAD_JITTER, BAD_LOSS)
		var left := 5000
		while left > 0 and not OwnerModes.done(p, 0):
			OwnerModes.play(p, 30)
			left -= 30
		OwnerModes.play(p, 600)
		var h: WorldRunner = p.games[0].runner
		# The land goes on after the camp: a kill may still be on the wire at this tick, so give the news up to ten seconds to land.
		var settle := 20
		while settle > 0 and not _same_count(p, players):
			OwnerModes.play(p, 30)
			settle -= 1
		_check(h.camps[0].state == WorldRunner.Camp.CLEARED, "%d players: the host cleared the camp (kills %d)" % [players, h.kills])
		for s in players:
			var r: WorldRunner = p.games[s].runner
			_check(r.camps[0].state == WorldRunner.Camp.CLEARED, "%d players: machine %d knows it is cleared" % [players, s])
			_check(r.kills == h.kills and r.xp == h.xp, "%d players: machine %d has the same kills and XP (%d %d, host %d %d)" % [
				players, s, r.kills, r.xp, h.kills, h.xp])
			_check(r.camps[0].chest == WorldRunner.Chest.READY, "%d players: machine %d has a chest of its own to open" % [players, s])
			_check(not r.failed, "%d players: nobody fell" % players)
		_check(h.kills >= 2, "%d players: the party killed the camp (%d)" % [players, h.kills])


func test_a_fighter_is_never_moved_by_the_network() -> void:
	var p := OwnerModes.outing(3, SCRAPMOOR, 0, BAD_DELAY, BAD_JITTER, BAD_LOSS)
	var start: Vector2i = p.games[2].sim.fighters[2].pos
	for k in 150:
		p.net.now = p.tick
		for s in 3:
			p.sessions[s].update(SimInput.new() if s == 2 else OwnerModes.bot(p.games[s], s))
		p.tick += 1
	_check(p.games[2].sim.fighters[2].pos == start, "the idle machine's own fighter did not move")
	var seen: Vector2i = p.games[0].sim.fighters[2].pos
	_check(((seen - start) / U).length() < 12, "the host sees it where it stands")


func test_a_boss_yard_runs_and_its_hazard_hurts_the_victim() -> void:
	var camp := -1
	var probe := WorldGame.new(WorldRun.new(SCRAPMOOR, 11, 5), [OwnerModes.sheet(0)])
	for k in probe.map.camps.size():
		if probe.map.camps[k].get("boss", &"") == &"snaggle":
			camp = k
	_check(camp >= 0, "the Scrapmoor has Snaggle's yard")
	var p := OwnerModes.outing(2, SCRAPMOOR, camp, 4, 1, 3)
	OwnerModes.play(p, 600)
	_check(p.games[0].runner.camps[camp].field != null, "the host runs the boss's mechanic")
	_check(p.games[1].runner.camps[camp].field != null, "the guest has its picture")
	# The host's hazard on the guest's fighter reaches the guest's machine, which takes it.
	var guest: WorldGame = p.games[1]
	var f: FighterState = guest.sim.fighters[1]
	# (the one blow is looked for tick by tick, Health and Barrier together: a heal or a Barrier coming back in the
	# same half second must not hide it)
	var before: int = f.health_milli + f.barrier_milli
	var worst := 0
	p.games[0].sim.hazard_hit(1, 7)
	for _k in 30:
		OwnerModes.play(p, 1, false)
		var now: int = f.health_milli + f.barrier_milli
		worst = maxi(worst, before - now)
		before = now
	# (7000 less what the fighter regenerates in that tick)
	_check(worst >= 6500, "the guest's own machine took the hazard's damage (%d in one tick)" % worst)
	_check(p.sessions[1].notes_applied > 0, "as a note")


func test_a_fallen_party_wakes_at_the_outpost() -> void:
	var p := OwnerModes.outing(2, SCRAPMOOR, 0, 4, 1, 3)
	OwnerModes.play(p, 120)
	for s in 2:
		var g: WorldGame = p.games[s]
		var f := g.sim.fighters[s]
		f.health_milli = 0
		g.sim._check_ko(f, s)
	OwnerModes.play(p, 60, false)
	_check(p.games[0].runner.failed, "the host sees the whole party down")
	OwnerModes.play(p, WorldGame.FALL_TICKS + 200, false)
	for s in 2:
		_check(not p.games[s].runner.failed, "machine %d: the party stands again" % s)
		_check(p.games[s].sim.fighters[s].status != FighterState.Status.KO and p.games[s].sim.fighters[s].health_milli > 0,
			"machine %d: its own fighter is up" % s)
		var at: Vector2i = (p.games[s].sim.fighters[s].pos / U) - p.games[s].map.spawn
		_check(absi(at.x) < 200 and absi(at.y) < 200, "machine %d: at the outpost (%s)" % [s, at])


func test_a_player_joins_and_a_player_leaves() -> void:
	var p := OwnerModes.outing(4, SCRAPMOOR, 0, 4, 1, 5, 3)
	OwnerModes.play(p, 300)
	OwnerModes.arrive(p, 3)
	OwnerModes.play(p, 600)
	_check(not p.sessions[3].joining, "the newcomer got the game")
	for s in 4:
		_check(p.games[s].runner.seated[3], "machine %d has the newcomer seated" % s)
	_check(p.games[3].sim.fighters.size() == p.games[0].sim.fighters.size(), "the newcomer has every soldier (%d, %d)" % [
		p.games[3].sim.fighters.size(), p.games[0].sim.fighters.size()])
	p.sessions[2].leave()
	OwnerModes.play(p, 90)
	for s in [0, 1, 3]:
		_check(not p.games[s].runner.seated[2], "machine %d freed the seat of the player who left" % s)


func test_the_host_leaves() -> void:
	var p := OwnerModes.outing(3, SCRAPMOOR, 0, 4, 1, 5)
	OwnerModes.play(p, 200)
	p.sessions[0].leave()
	p.gone[0] = true
	var tick: int = p.games[1].sim.tick
	OwnerModes.play(p, 900)
	_check(p.sessions[1].is_host() and p.sessions[1].took_over == 1, "the next seat is the host")
	_check(not p.games[1].sim.scripted_monsters and p.games[2].sim.scripted_monsters, "it decides the camps, the other follows")
	_check(p.games[1].sim.tick > tick + 800, "the outing goes on")
	_check(not p.games[1].runner.seated[0] and not p.games[2].runner.seated[0], "the old host's seat is free")
	_check(p.games[1].runner.kills == p.games[2].runner.kills or absi(p.games[1].runner.kills - p.games[2].runner.kills) <= 2,
		"the two agree on the kills (%d, %d)" % [p.games[1].runner.kills, p.games[2].runner.kills])


func _boss_camp(boss: StringName) -> int:
	var probe := WorldGame.new(WorldRun.new(SCRAPMOOR, 11, 5), [OwnerModes.sheet(0)])
	for k in probe.map.camps.size():
		if probe.map.camps[k].get("boss", &"") == boss:
			return k
	return -1


## Fenwick's minefield: a bounce plate under another player's fighter pushes it on ITS machine (the host only sees a
## replica, whose place is its owner's); it is told as a note and moved once.
func test_a_bounce_plate_pushes_the_victims_own_machine() -> void:
	var camp := _boss_camp(&"fenwick")
	_check(camp >= 0, "the Scrapmoor has Fenwick's yard")
	var p := OwnerModes.outing(2, SCRAPMOOR, camp, 4, 1, 3)
	OwnerModes.play(p, 300)
	var field = p.games[0].runner.camps[camp].field
	_check(field != null and not field.plates.is_empty(), "the host runs the minefield")
	if field == null or field.plates.is_empty():
		return
	var plate: Dictionary = {}
	for pl in field.plates:
		if pl.kind == &"bounce":
			plate = pl
	_check(not plate.is_empty(), "there is a bounce plate")
	var guest: WorldGame = p.games[1]
	var f: FighterState = guest.sim.fighters[1]
	# (the guest's fighter stands on the plate: both machines' pictures of it)
	var at: Vector2i = plate.pos
	plate.rearm = 0
	# (a few pixels off its middle: a push has a direction only away from it)
	f.pos = (at + Vector2i(12, 5)) * U
	var pushed := false
	var first := Vector2i.ZERO
	for k in 120:
		OwnerModes.play(p, 1, false)
		if k == 0:
			first = f.pos / U
		if ((f.pos / U) - at).length() > 120:
			pushed = true
			break
	_check(pushed, "the guest's own fighter was pushed off the plate on its own machine (%s from %s)" % [f.pos / U, at])
	_check(p.sessions[1].notes_applied > 0, "as a note from the host")
	_check(p.games[0].sim.fighters[1].stats.replica, "the host only holds a replica of it")


## A field boss's fight (Snaggle's yard, bad link, then with the HOST on the bad link) and the god's fight in its arena end
## the same on every machine: the camp cleared (or the party fallen) and the kills; a hazard hurts only its victim's
## machine (no machine ever takes a hazard on a fighter that is not its own).
func test_field_boss_and_god_fights_end_the_same_everywhere() -> void:
	var camp := _boss_camp(&"snaggle")
	for host_bad in [false, true]:
		var p: OwnerModes.Party
		if host_bad:
			p = OwnerModes.outing(3, SCRAPMOOR, camp, 2, 0, 0)
			p.net.set_machine(0, BAD_DELAY, BAD_JITTER, BAD_LOSS)
		else:
			p = OwnerModes.outing(3, SCRAPMOOR, camp, BAD_DELAY, BAD_JITTER, BAD_LOSS)
		var own := [0, 0, 0]
		var stray := [0]
		p.on_tick = func(party: OwnerModes.Party) -> void:
			for s in 3:
				for e in party.games[s].sim.events:
					if e.type == &"hazard":
						if e.target == s:
							own[s] += 1
						else:
							stray[0] += 1
		var left := 14000
		while left > 0 and p.games[0].runner.camps[camp].state != WorldRunner.Camp.CLEARED and not p.games[0].runner.failed:
			OwnerModes.play(p, 60)
			left -= 60
		OwnerModes.play(p, 360)
		# (then nobody presses anything: a kill the host counted on the last tick has the time to reach the guests)
		OwnerModes.play(p, 600, false)
		var h: WorldRunner = p.games[0].runner
		var label := "host on the bad link" if host_bad else "bad link"
		_check(h.camps[camp].state == WorldRunner.Camp.CLEARED or h.failed, "%s: Snaggle's fight ended on the host (kills %d)" % [label, h.kills])
		for s in 3:
			var r: WorldRunner = p.games[s].runner
			_check(r.camps[camp].state == h.camps[camp].state and r.failed == h.failed, "%s: machine %d ends it as the host does" % [label, s])
			_check(r.kills == h.kills and r.xp == h.xp, "%s: machine %d has the host's kills and XP (%d %d, host %d %d)" % [label, s, r.kills, r.xp, h.kills, h.xp])
		_check(stray[0] == 0, "%s: no machine took a hazard on a fighter that is not its own" % label)
	# The god's arena: the Scrapmoor's god (Skrabba) fights the party; it ends the same everywhere (felled or a wipe).
	var arena: WorldRegion = WorldRun.ALL[WorldGame.REGION_ARENA]
	var q := OwnerModes.outing(3, arena, 0, BAD_DELAY, BAD_JITTER, BAD_LOSS)
	var seen := [0]
	q.on_tick = func(party: OwnerModes.Party) -> void:
		for s in 3:
			for e in party.games[s].sim.events:
				if e.type == &"hazard" and e.target != s:
					seen[0] += 1
	var budget := 9000
	while budget > 0 and not OwnerModes.done(q, 0):
		OwnerModes.play(q, 60)
		budget -= 60
	OwnerModes.play(q, 360)
	var g: WorldRunner = q.games[0].runner
	_check(g.god_fight() != null, "the arena has the god's fight")
	for s in 3:
		var r: WorldRunner = q.games[s].runner
		_check(r.failed == g.failed and r.kills == g.kills, "god: machine %d ends it as the host does (failed %s/%s, kills %d/%d)" % [s, r.failed, g.failed, r.kills, g.kills])
		_check(r.camps[0].state == g.camps[0].state, "god: machine %d has the camp's state" % s)
	_check(seen[0] == 0, "god: no machine took a hazard on a fighter that is not its own")
