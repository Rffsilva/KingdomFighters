extends SceneTree
## Headless tests for step 7a of the party netcode: a whole dungeon floor (rooms, ambushes, spikes, kills and XP, a boss
## floor) played over OwnerSession by machines that never rewind and never wait, on a perfect link and on the bad one
## (300 ms round trip, 10% loss), with a late join, a leaver and the host leaving. Run with:
##   godot --headless --path . --script res://tests/test_owner_descent.gd
## Nothing here is in the game: OwnerFloor plays bots.

const FORGE: DungeonTheme = preload("res://data/dungeons/themes/ember_forge.tres")
const ROOST: DungeonTheme = preload("res://data/dungeons/themes/dragons_roost.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_floor_with_ambushes_on_a_perfect_link,
		test_a_floor_on_the_bad_link_ends_the_same_everywhere,
		test_a_hit_on_a_dead_monster_is_dropped,
		test_announce_ahead_puts_a_painted_hit_on_the_same_tick,
	]
	var only := OS.get_environment("ONLY")
	for t in tests:
		_current = t.get_method()
		if only != "" and only != _current:
			continue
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

## Plays until the host's run is over (or `limit` ticks), then `quiet` ticks of nobody pressing anything.
func _finish(p: OwnerFloor.Party, limit: int, quiet := 180) -> void:
	var k := 0
	while k < limit and not OwnerFloor.done(p, 0):
		OwnerFloor.play(p, 60)
		k += 60
	OwnerFloor.play(p, quiet, false)


## Every machine in `who` shows the same ending: the run's outcome, kills, XP, rooms, the fighters the host added and
## which of them are down.
func _agree(p: OwnerFloor.Party, who: Array) -> void:
	var host: DungeonGame = p.sessions[0].game
	var a := host.runner
	for s in who:
		var g: DungeonGame = p.sessions[s].game
		var r := g.runner
		_check(r.finished == a.finished and r.failed == a.failed, "machine %d: finished %s/%s, the host's %s/%s" % [s, r.finished, r.failed, a.finished, a.failed])
		_check(r.kills == a.kills, "machine %d counts %d kills, the host %d" % [s, r.kills, a.kills])
		_check(r.kill_xp == a.kill_xp, "machine %d: XP %s, the host's %s" % [s, r.kill_xp, a.kill_xp])
		_check(g.sim.fighters.size() == host.sim.fighters.size(), "machine %d has %d fighters, the host %d" % [s, g.sim.fighters.size(), host.sim.fighters.size()])
		for i in a.rooms.size():
			_check(r.rooms[i].cleared == a.rooms[i].cleared and r.rooms[i].entered == a.rooms[i].entered, "machine %d: room %d differs" % [s, i])
		for i in range(r.players.size(), mini(g.sim.fighters.size(), host.sim.fighters.size())):
			var down: bool = g.sim.fighters[i].status == FighterState.Status.KO
			var host_down: bool = host.sim.fighters[i].status == FighterState.Status.KO
			_check(down == host_down, "monster %d is down on the host %s and on machine %d %s" % [i, host_down, s, down])


## Counts the world's events and the hazard hits on each machine's game after every tick.
func _watch(p: OwnerFloor.Party) -> Dictionary:
	var seen := {"ambush": [0, 0, 0, 0, 0, 0, 0, 0], "hazard_own": [0, 0, 0, 0, 0, 0, 0, 0], "hazard_other": [0, 0, 0, 0, 0, 0, 0, 0],
		"kill": [0, 0, 0, 0, 0, 0, 0, 0]}
	p.on_tick = func(party: OwnerFloor.Party) -> void:
		for s in party.n:
			if party.gone[s] or party.sessions[s].left:
				continue
			var g: DungeonGame = party.sessions[s].game
			for e in g.runner.events:
				if e.type == "ambush":
					seen.ambush[s] += 1
				elif e.type == "kill":
					seen.kill[s] += 1
			for e in g.sim.events:
				if e.get("type", "") == "hazard" and e.target < g.runner.players.size():
					if e.target == g.runner.players[s]:
						seen.hazard_own[s] += 1
					else:
						seen.hazard_other[s] += 1
	return seen


# --- Tests ---

func test_a_floor_with_ambushes_on_a_perfect_link() -> void:
	# The Ember Forge's first floor: ambush rooms add monsters when a player steps in. Three machines, a perfect link.
	var p := OwnerFloor.party(3, 1, 5, 1, 0, 0, 0, -1, OwnerFloor.SEED, 1, FORGE)
	var seen := _watch(p)
	var base: int = p.sessions[0].game.base_fighters
	_finish(p, 9000)
	_check(p.sessions[0].game.runner.finished, "the host should have cleared the floor")
	_check(p.sessions[0].game.sim.fighters.size() > base, "the ambushes should have added fighters")
	_agree(p, [1, 2])
	for s in 3:
		_check(p.sessions[s].ticks_played == p.tick, "machine %d never waits" % s)
		_check(seen.ambush[s] > 0, "machine %d should have seen the ambush (it saw %d)" % [s, seen.ambush[s]])
		_check(seen.kill[s] == p.sessions[0].game.runner.kills, "machine %d saw %d kill events, the host counted %d" % [s, seen.kill[s], p.sessions[0].game.runner.kills])
		_check(seen.hazard_other[s] == 0, "machine %d was hurt by a hazard on someone else's fighter" % s)
	_check(p.sessions[1].world_applied > 3, "the guest applied the world state more than three times")


func test_a_floor_on_the_bad_link_ends_the_same_everywhere() -> void:
	# 150 ms one way (9 ticks), 30 ms of jitter, one packet in ten lost: four machines clear a Crypt floor.
	var p := OwnerFloor.party(4, 1, 5, 9, 2, 10)
	_finish(p, 9000, 240)
	_check(p.sessions[0].game.runner.finished, "the host should have cleared the floor")
	_agree(p, [1, 2, 3])
	for s in 4:
		_check(p.sessions[s].ticks_played == p.tick, "machine %d never waits" % s)
	_check(p.sessions[0].hits_applied > 0, "the host applied hits from guests")


func test_a_hit_on_a_dead_monster_is_dropped() -> void:
	var p := OwnerFloor.party(2, 1, 5, 1, 0, 0)
	OwnerFloor.play(p, 5, false)
	var host := p.sessions[0]
	var i := host.game.base_fighters - 1
	var m := host.game.sim.fighters[i]
	m.health_milli = 0
	host.game.sim._check_ko(m, i)
	_check(m.status == FighterState.Status.KO, "the monster is down")
	host._apply_event({"kind": OwnerSession.KIND_HIT, "idx": i, "dmg": 50000, "poise": 10, "bar": 0, "seq": 1}, 1)
	_check(host.hits_dropped_dead == 1, "a hit on a dead monster is counted as dropped")
	_check(host.hits_applied == 0 and m.health_milli == 0, "and not applied")


## A champion or elite of the floor starts its heavy attack on the host; how late its hit begins on the guest.
func _painted_hit_lateness(lead: int) -> int:
	var p := OwnerFloor.party(2, 4, 12, 9, 0, 0, lead)
	OwnerFloor.play(p, 3, false)
	var host := p.sessions[0]
	var picked := -1
	for i in range(host.game.base_fighters - 1, 1, -1):
		var m := host.game.sim.fighters[i]
		if m.stats.telegraphs() and host.game.sim.weapon_of(m).heavy_attack != null and not BossRules.is_boss(m):
			picked = i
			break
	_check(picked >= 0, "the floor has a monster that paints its attacks")
	if picked < 0:
		return 999
	for s in 2:
		p.sessions[s].game.sim.fighters[picked].dormant = false
	var m := host.game.sim.fighters[picked]
	host.game.sim._enter_action(m, host.game.sim.weapon_of(m).heavy_attack)
	_check(m.painted, "the heavy attack is painted")
	OwnerFloor.play(p, 150, false)
	var late: Array = p.sessions[1].hit_lateness(host)["announced"]
	_check(late.size() == 1, "the guest saw one painted hit begin (%d)" % late.size())
	return late[0] if late.size() == 1 else 999


func test_announce_ahead_puts_a_painted_hit_on_the_same_tick() -> void:
	# 150 ms one way. Without the lead the guest starts the whole wind-up when the news comes; with it the guest
	# joins the host's wind-up where it is.
	var before := _painted_hit_lateness(0)
	var after := _painted_hit_lateness(OwnerSession.DEFAULT_LEAD)
	_check(before >= 9, "without announcing the hit begins at least a one-way trip late (%d)" % before)
	_check(absi(after) <= 3, "with announcing it begins within 3 ticks of the host's (%d)" % after)
