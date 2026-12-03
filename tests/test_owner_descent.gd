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
		test_a_boss_floor_on_the_bad_link,
		test_a_boss_hazard_hurts_only_on_the_victims_machine,
		test_a_player_joins_a_floor_in_progress,
		test_a_player_leaves_and_the_floor_goes_on,
		test_a_silent_player_loses_the_seat,
		test_the_host_leaves_and_the_lowest_seat_takes_over,
		test_the_host_goes_silent,
		test_a_bad_link_to_the_host_does_not_unseat_it,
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


func test_a_boss_floor_on_the_bad_link() -> void:
	# The Crypt's boss floor: the hexmaster wakes when the room is entered, calls acolytes and keeps a ward; four
	# machines on the bad link end with the boss and its soldiers down everywhere.
	var p := OwnerFloor.party(4, 4, 12, 9, 2, 10, OwnerSession.DEFAULT_LEAD)
	_finish(p, 14000, 300)
	var host := p.sessions[0].game
	_check(host.runner.finished, "the host should have cleared the boss floor (failed %s)" % host.runner.failed)
	_check(host.runner.boss_room_cleared(), "the boss room is cleared")
	var boss := -1
	for i in range(4, host.sim.fighters.size()):
		if BossRules.is_boss(host.sim.fighters[i]):
			boss = i
	_check(boss >= 0, "there is a boss")
	_check(host.runner._reinforcements.size() > 0, "the boss called soldiers")
	_agree(p, [1, 2, 3])
	for s in range(1, 4):
		var g := p.sessions[s].game
		_check(boss >= 0 and g.sim.fighters[boss].status == FighterState.Status.KO, "the boss is down on machine %d" % s)
		_check(g.runner._reinforcements.size() == host.runner._reinforcements.size(), "machine %d knows the soldiers the boss called" % s)
		_check(g.runner.boss_room_cleared(), "machine %d shows the boss room cleared" % s)
		_check(g.runner.finished, "machine %d shows the floor cleared" % s)


func test_a_boss_hazard_hurts_only_on_the_victims_machine() -> void:
	# The Dragons Roost's boss lights the floor in its last phase: whoever stands off the islands burns every second.
	# Each machine decides for its own fighter only; the others' are replicas there.
	var p := OwnerFloor.party(3, 4, 12, 4, 0, 0, OwnerSession.DEFAULT_LEAD, -1, OwnerFloor.SEED, 1, ROOST)
	var seen := _watch(p)
	var host := p.sessions[0].game
	var room: int = host.map.boss_room
	var at := host.map.tile_to_px(host.map.rooms[room].rect.get_center())
	for s in 3:
		var g := p.sessions[s].game
		for k in 3:
			g.sim.fighters[k].pos = (at + Vector2i(k * 60 - 60, 120)) * CombatSim.UNITS_PER_PX
	OwnerFloor.play(p, 200)
	var boss := -1
	for i in range(3, host.sim.fighters.size()):
		if BossRules.is_boss(host.sim.fighters[i]):
			boss = i
	_check(boss >= 0 and not host.sim.fighters[boss].dormant, "the boss woke when the party came in")
	if boss < 0:
		return
	# The floor's own boss has no burning floor: every machine's boss gets the Ember drake's unit (the same data
	# everywhere) so the last phase lights one.
	var ember: UnitData = load("res://data/units/dragonkin_ember.tres")
	for s in 3:
		p.sessions[s].game.sim.fighters[boss].stats.unit = ember
	var f := host.sim.fighters[boss]
	# The host's boss reaches its last phase; the guests hear of it in the boss's snapshot.
	f.boss_phase = 3
	for s in 3:
		for k in 3:
			p.sessions[s].game.sim.fighters[k].health_milli = 50000000
	OwnerFloor.play(p, 900)
	_check(f.floor_on, "the host's boss lit the floor (phase %d)" % f.boss_phase)
	var own_total := 0
	for s in 3:
		var gf := p.sessions[s].game.sim.fighters[boss]
		if s > 0:
			_check(gf.floor_on, "the floor is lit on guest %d too" % s)
		_check(seen.hazard_other[s] == 0, "machine %d hurt someone else's fighter with a hazard" % s)
		own_total += seen.hazard_own[s]
	_check(own_total > 0, "the burning floor hurt somebody on their own machine")


## `n` machines with the first `present` in the game, on the bad link, the Ember Forge's first floor.
func _forge_party(n: int, present: int) -> OwnerFloor.Party:
	return OwnerFloor.party(n, 1, 5, 9, 2, 10, 0, present, OwnerFloor.SEED, 1, FORGE)


func test_a_player_joins_a_floor_in_progress() -> void:
	var p := _forge_party(4, 2)
	OwnerFloor.play(p, 480)
	var host := p.sessions[0].game
	_check(not host.runner.seated[2] and not host.runner.seated[3], "two empty seats at the start")
	var cleared_before := 0
	for r in host.runner.rooms:
		if r.cleared:
			cleared_before += 1
	var kills_before: int = host.runner.kills
	OwnerFloor.arrive(p, 2)
	var waited := 0
	while p.sessions[2].joining and waited < 600:
		OwnerFloor.play(p, 1)
		waited += 1
	_check(not p.sessions[2].joining, "the newcomer got the game")
	_check(waited < 200, "and within a few seconds of a 300 ms round trip (%d ticks)" % waited)
	OwnerFloor.play(p, 120)
	var news := p.sessions[2].game
	_check(news.runner.seated[2] and host.runner.seated[2] and p.sessions[1].game.runner.seated[2], "everybody has seated the newcomer")
	_check(news.runner.kills >= kills_before, "the newcomer arrived with the kills so far (%d, %d before)" % [news.runner.kills, kills_before])
	_check(news.sim.fighters.size() == host.sim.fighters.size(), "the same fighters")
	_check(not news.sim.fighters[2].stats.replica, "its own fighter is its own")
	_check(host.sim.fighters[2].stats.replica and p.sessions[1].game.sim.fighters[2].stats.replica, "and a replica on the others")
	_check(host.runner.seated.count(true) == 3, "three players sit now")
	_finish(p, 9000, 240)
	_check(host.runner.finished, "the party with the newcomer cleared the floor")
	_agree(p, [1, 2])
	_check(host.runner.kill_xp[2] > 0 and host.runner.kill_xp[2] < host.runner.kill_xp[0], "the newcomer earned XP from the kills after it came (%s)" % [host.runner.kill_xp])
	for s in 2:
		_check(p.sessions[s].ticks_played == p.tick, "machine %d never waits" % s)


func test_a_player_leaves_and_the_floor_goes_on() -> void:
	var p := _forge_party(4, 4)
	OwnerFloor.play(p, 600)
	p.sessions[3].leave()
	OwnerFloor.play(p, 200)
	for s in 3:
		_check(not p.sessions[s].game.runner.seated[3], "machine %d has freed seat 3" % s)
		_check(not p.sessions[s].present[3], "machine %d no longer expects machine 3" % s)
	_check((p.sessions[0]._out[3] as Array).is_empty(), "nothing is kept to send to the leaver")
	_finish(p, 9000, 240)
	_check(p.sessions[0].game.runner.finished, "the three who are left cleared the floor")
	_agree(p, [1, 2])


func test_a_silent_player_loses_the_seat() -> void:
	var p := _forge_party(4, 4)
	OwnerFloor.play(p, 600)
	# The cable is cut both ways: no goodbye.
	for q in 4:
		if q != 2:
			p.net.direction(2, q).cut = true
			p.net.direction(q, 2).cut = true
	var cut_at := p.tick
	var freed := -1
	while p.tick < cut_at + 900:
		OwnerFloor.play(p, 1)
		if freed < 0 and not p.sessions[0].game.runner.seated[2]:
			freed = p.tick - cut_at
	_check(freed > 0 and freed <= p.sessions[0].silence_ticks + 20, "the host freed the seat after the silence (%d ticks)" % freed)
	for s in [1, 3]:
		_check(not p.sessions[s].game.runner.seated[2], "machine %d follows the host: seat 2 is empty" % s)
	_check(p.sessions[0].game.runner.seated.count(true) == 3, "three players sit")
	_finish(p, 9000, 240)
	_check(p.sessions[0].game.runner.finished, "the rest cleared the floor")
	_agree(p, [1, 3])


## The party after the host (machine 0) is gone: the lowest seat left is the host on every machine still here, with
## one more epoch, and its own picture of the monsters is the truth.
func _check_new_host(p: OwnerFloor.Party, who: Array) -> void:
	_check(p.sessions[1].is_host() and p.sessions[1].took_over == 1, "machine 1 (the lowest seat left) is the host now")
	for s in who:
		_check(p.sessions[s].host == 1, "machine %d follows machine 1 (it thinks %d)" % [s, p.sessions[s].host])
		_check(p.sessions[s].epoch == 1, "machine %d is in epoch %d" % [s, p.sessions[s].epoch])
		_check(not p.sessions[s].game.runner.seated[0], "machine %d has freed the old host's seat" % s)
	_check(not p.sessions[1].game.sim.scripted_monsters, "the new host thinks for the monsters")
	_check(p.sessions[2].game.sim.scripted_monsters and p.sessions[3].game.sim.scripted_monsters, "the others still do not")


func test_the_host_leaves_and_the_lowest_seat_takes_over() -> void:
	var p := _forge_party(4, 4)
	OwnerFloor.play(p, 700)
	var kills_then: int = p.sessions[1].game.runner.kills
	p.sessions[0].leave()
	OwnerFloor.play(p, 240)
	_check_new_host(p, [2, 3])
	_finish_on(p, 1, 9000, 300)
	var g := p.sessions[1].game
	_check(g.runner.finished, "the party cleared the floor without its first host (failed %s)" % g.runner.failed)
	_check(g.runner.kills > kills_then, "kills went on counting")
	_agree_with(p, 1, [2, 3])


func test_the_host_goes_silent() -> void:
	# No goodbye: the cable is cut. The guests wait the silence out, then agree on the lowest seat.
	var p := _forge_party(4, 4)
	OwnerFloor.play(p, 700)
	for q in 4:
		if q != 0:
			p.net.direction(0, q).cut = true
			p.net.direction(q, 0).cut = true
	p.gone[0] = true
	OwnerFloor.play(p, 400)
	_check_new_host(p, [2, 3])
	_finish_on(p, 1, 9000, 300)
	_check(p.sessions[1].game.runner.finished, "the party cleared the floor without its first host")
	_agree_with(p, 1, [2, 3])


func test_a_bad_link_to_the_host_does_not_unseat_it() -> void:
	# The host's own link is the bad one (150 ms, jitter, 10% loss) and the others' links among themselves are good.
	var p := _forge_party(4, 4)
	p.net.set_machine(0, 9, 2, 10)
	for a in range(1, 4):
		for b in range(1, 4):
			if a != b:
				var d := p.net.direction(a, b)
				d.delay = 2
				d.jitter = 0
				d.loss_percent = 0
	_finish(p, 9000, 240)
	_check(p.sessions[0].game.runner.finished, "the floor was cleared")
	for s in 4:
		_check(p.sessions[s].took_over == 0 and p.sessions[s].host == 0 and p.sessions[s].epoch == 0, "machine %d never changed host" % s)
		_check(p.sessions[s].game.runner.seated.count(true) == 4, "machine %d still sees four players" % s)
	_agree(p, [1, 2, 3])


## Like `_finish`, the run being the one machine `host` shows.
func _finish_on(p: OwnerFloor.Party, host: int, limit: int, quiet := 180) -> void:
	var k := 0
	while k < limit and not OwnerFloor.done(p, host):
		OwnerFloor.play(p, 60)
		k += 60
	OwnerFloor.play(p, quiet, false)


## `_agree` against machine `host`'s game.
func _agree_with(p: OwnerFloor.Party, host: int, who: Array) -> void:
	var a := p.sessions[host].game.runner
	for s in who:
		var g: DungeonGame = p.sessions[s].game
		var r := g.runner
		_check(r.finished == a.finished and r.failed == a.failed, "machine %d: finished %s/%s, the host's %s/%s" % [s, r.finished, r.failed, a.finished, a.failed])
		_check(r.kills == a.kills, "machine %d counts %d kills, the host %d" % [s, r.kills, a.kills])
		_check(r.kill_xp == a.kill_xp, "machine %d: XP %s, the host's %s" % [s, r.kill_xp, a.kill_xp])
		_check(g.sim.fighters.size() == p.sessions[host].game.sim.fighters.size(), "machine %d has %d fighters, the host %d" % [s, g.sim.fighters.size(), p.sessions[host].game.sim.fighters.size()])
		for i in range(r.players.size(), g.sim.fighters.size()):
			var down: bool = g.sim.fighters[i].status == FighterState.Status.KO
			var host_down: bool = p.sessions[host].game.sim.fighters[i].status == FighterState.Status.KO
			_check(down == host_down, "monster %d is down on the host %s and on machine %d %s" % [i, host_down, s, down])
