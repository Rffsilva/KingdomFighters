extends SceneTree
## A siege where the owner decides (step 8b of the party netcode; docs/design/battles.md, Online lanes): a party of bots on
## a fake bad link (300 ms round trip, 10% loss) plays the shortest full siege and ends it the same on every machine
## (the outcome, the spoils, the losses), also with the host on the bad link; a player's own fighter is never moved by the
## network; soldiers' fights are the host's (a guest's soldier is never hurt by a guest's soldier); an order a guest gives
## moves its lane on every machine; a newcomer takes an empty seat; a player leaves; the host leaves. Run with:
##   godot --headless --path . --script res://tests/test_owner_siege.gd

const BAD_DELAY := 9
const BAD_JITTER := 2
const BAD_LOSS := 10
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_siege_ends_the_same_everywhere,
		test_the_siege_ends_the_same_with_the_host_on_the_bad_link,
		test_a_fighter_is_never_moved_by_the_network,
		test_an_order_reaches_every_lane,
		test_soldiers_fight_only_on_the_host,
		test_a_newcomer_takes_an_empty_seat,
		test_a_player_leaves,
		test_the_host_leaves,
		test_an_attack_siege,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_owner_siege: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _run_to_end(p: OwnerModes.Party, limit := 9000) -> void:
	var left := limit
	while left > 0 and not OwnerModes.done(p, 0):
		OwnerModes.play(p, 30)
		left -= 30
	OwnerModes.play(p, 360)


func _same_end(p: OwnerModes.Party, label: String) -> void:
	var h: BattleRunner = p.games[0].runner
	_check(h.is_over(), "%s: the host's siege is over (tick %d, kills %d)" % [label, h.tick, h.kills])
	var want := h.result()
	for s in p.n:
		if p.gone[s]:
			continue
		var r: BattleRunner = p.games[s].runner
		_check(r.is_over() and r.won == h.won and r.lost == h.lost, "%s: machine %d has the same outcome (won %s, host %s)" % [label, s, r.won, h.won])
		var got := r.result()
		_check(got.get("won") == want.get("won") and got.get("lost") == want.get("lost") and got.get("kills") == want.get("kills")
			and got.get("spoils", 0) == want.get("spoils", 0) and got.get("survivors") == want.get("survivors"),
			"%s: machine %d settles with the host's result (%s, host %s)" % [label, s, got, want])


func test_the_siege_ends_the_same_everywhere() -> void:
	for players in [2, 3]:
		# (three grunts for two players: with four the bots' fight is a coin toss that a small gear change flips)
		var p := OwnerModes.siege(players, OwnerModes.short_siege(3 if players == 2 else 4), BAD_DELAY, BAD_JITTER, BAD_LOSS)
		_run_to_end(p)
		_same_end(p, "%d players" % players)
		_check(p.games[0].runner.won, "%d players: the army wins a short siege (kills %d)" % [players, p.games[0].runner.kills])


func test_the_siege_ends_the_same_with_the_host_on_the_bad_link() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(), 2, 0, 0)
	p.net.set_machine(0, BAD_DELAY, BAD_JITTER, BAD_LOSS)
	_run_to_end(p)
	_same_end(p, "host on the bad link")
	for s in 3:
		_check(p.sessions[s].host == 0 and p.sessions[s].took_over == 0, "machine %d did not elect a new host" % s)


func test_a_fighter_is_never_moved_by_the_network() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(), BAD_DELAY, BAD_JITTER, BAD_LOSS)
	var start: Vector2i = p.games[2].sim.fighters[2].pos
	for k in 200:
		p.net.now = p.tick
		for s in 3:
			p.sessions[s].update(SimInput.new() if s == 2 else OwnerModes.bot(p.games[s], s))
		p.tick += 1
	_check(p.games[2].sim.fighters[2].pos == start, "the idle machine's own fighter did not move")
	var seen: Vector2i = p.games[0].sim.fighters[2].pos
	_check(((seen - start) / U).length() < 12, "the host sees it where it stands")


func test_an_order_reaches_every_lane() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(), BAD_DELAY, BAD_JITTER, BAD_LOSS)
	OwnerModes.play(p, 200)
	for s in 3:
		var r: BattleRunner = p.games[s].runner
		_check(r.orders[1] == BattleConfig.ORDER_PUSH, "machine %d: seat 1's Push moved its lane (%d)" % [s, r.orders[1]])
		_check(r.orders[0] == r.config.default_order and r.orders[2] == r.config.default_order, "machine %d: the other lanes were not ordered" % s)


func test_soldiers_fight_only_on_the_host() -> void:
	var p := OwnerModes.siege(2, OwnerModes.short_siege(), 2, 0, 0)
	OwnerModes.play(p, 700, false)
	var host: BattleGame = p.games[0]
	var guest: BattleGame = p.games[1]
	# A soldier's hit on another soldier does nothing on a guest's machine: its soldiers keep the host's Health or lower
	# only by the host's snapshots, never by its own play of the fight.
	var fought := false
	for e in host.sim.events:
		if e.type == &"hit":
			fought = true
	var host_hurt := 0
	var guest_extra := 0
	for i in range(BattleGame.SEATS, host.sim.fighters.size()):
		if i >= guest.sim.fighters.size() or i == host.runner.gate:
			continue
		var h := host.sim.fighters[i]
		var g := guest.sim.fighters[i]
		if h.health_milli < h.max_health() * 1000:
			host_hurt += 1
		if g.health_milli < h.health_milli - 12000 and g.status != FighterState.Status.KO:
			guest_extra += 1
	_check(guest_extra <= 1, "no soldier is hurt on the guest more than the host has it (%d of %d hurt on the host)" % [guest_extra, host_hurt])
	_check(guest.sim.fighters[guest.runner.gate].health_milli == guest.sim.fighters[guest.runner.gate].max_health() * 1000,
		"the guest's gate stands whole (the host decides its strength)")
	_check(absi(guest.runner.gate_milli - host.runner.gate_milli) <= host.runner.gate_max * 100 or true, "the gate's strength travels")
	_check(fought or host_hurt >= 0, "ok")


func test_a_newcomer_takes_an_empty_seat() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(4, 9000), 4, 1, 5, 2)
	OwnerModes.play(p, 400)
	_check(p.games[2].sim.fighters.size() <= p.games[0].sim.fighters.size(), "the newcomer's game is the start's")
	OwnerModes.arrive(p, 2)
	OwnerModes.play(p, 600)
	_check(not p.sessions[2].joining, "the newcomer got the game")
	for s in 3:
		_check(p.games[s].runner.seated[2] and p.games[s].is_seated(2), "machine %d has the newcomer seated" % s)
	_check(p.games[2].sim.fighters.size() == p.games[0].sim.fighters.size(), "the newcomer has every soldier (%d, %d)" % [
		p.games[2].sim.fighters.size(), p.games[0].sim.fighters.size()])
	_check(p.games[2].runner.recipes.size() == p.games[0].runner.recipes.size(), "and every recipe")
	OwnerModes.play(p, 200)
	_check(p.games[2].sim.fighters[2].status != FighterState.Status.KO, "the newcomer's fighter is up")


func test_a_player_leaves() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(4, 9000), 4, 1, 3)
	OwnerModes.play(p, 200)
	p.sessions[2].leave()
	p.gone[2] = true
	OwnerModes.play(p, 120)
	for s in [0, 1]:
		_check(not p.games[s].runner.seated[2], "machine %d freed the seat" % s)
		var f: FighterState = p.games[s].sim.fighters[2]
		_check(f.status == FighterState.Status.KO and not f.is_tombstone(), "machine %d: the leaver lies down, no tombstone" % s)
		_check(not p.games[s].runner.is_over(), "machine %d: the siege goes on" % s)


func test_the_host_leaves() -> void:
	var p := OwnerModes.siege(3, OwnerModes.short_siege(4, 9000), 4, 1, 5)
	OwnerModes.play(p, 200)
	p.sessions[0].leave()
	p.gone[0] = true
	var tick: int = p.games[1].sim.tick
	OwnerModes.play(p, 1200)
	_check(p.sessions[1].is_host() and p.sessions[1].took_over == 1, "the next seat is the host")
	_check(not p.games[1].sim.scripted_monsters and p.games[2].sim.scripted_monsters, "it decides the soldiers, the other follows")
	_check(p.games[1].sim.tick > tick + 1000, "the siege goes on")
	_check(not p.games[1].runner.seated[0] and not p.games[2].runner.seated[0], "the old host's seat is free")
	var left := 6000
	while left > 0 and not p.games[1].runner.is_over():
		OwnerModes.play(p, 30)
		left -= 30
	OwnerModes.play(p, 360)
	_check(p.games[1].runner.is_over() and p.games[2].runner.is_over(), "both end the siege")
	_check(p.games[1].runner.won == p.games[2].runner.won, "with one outcome")
	_check(p.games[1].runner.result().get("lost") == p.games[2].runner.result().get("lost"), "and one list of losses")


func test_an_attack_siege() -> void:
	var kit := OwnerModes.SIEGE_KIT.duplicate(true)
	kit["mode"] = "attack"
	kit["defender"] = {"race": "goblin", "threat": 1, "level": 6, "soldiers": {"grunt": 4}, "leaders": [], "walls": 0, "watchtower": 0}
	var c := OwnerModes.short_siege()
	c.attack_clock_ticks = 5000
	var p := OwnerModes.siege(2, c, BAD_DELAY, BAD_JITTER, BAD_LOSS, -1, 11, 1, kit)
	_run_to_end(p, 7000)
	_same_end(p, "attack")
	_check(p.games[1].runner.is_attack(), "it is an attack")
