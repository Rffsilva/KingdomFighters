extends SceneTree
## Headless tests for online sieges (docs/design/battles.md, Online lanes): the Marshal's map table starts the siege for
## whoever stands at it (the one who pressed Defend takes the middle lane; refusals from elsewhere, a second siege, a late
## join), the party's game is played through the room on a slow, lossy link and ends in one state everywhere, a player
## who walks out leaves their lane to its soldiers, and the Kingdom is settled by one game only, once. Run with:
##   godot --headless --path . --script res://tests/test_online_siege.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_online_siege.json"
const TEST_ACCOUNT := "user://test_online_siege_account.json"
const BattleScene := preload("res://scripts/game/battle.gd")
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 400
const KIT := {"army": {"grunt": 20, "champion": 6, "archer": 6, "elite": 2}, "gate": 100, "bonus": 0, "archers": 0, "sworn": []}

var _failures: Array[String] = []
var _current := ""


## A pretend internet: texts are delivered after `latency` ticks, and the
## unordered channel loses `loss` percent of them.
class Net:
	extends RefCounted
	var tick := 0
	var latency := 0
	var loss := 0
	var rng := RandomNumberGenerator.new()
	var rooms := {}
	var in_flight: Array[Dictionary] = []

	func _init() -> void:
		rng.seed = 7

	func post(to, from: String, channel: String, text: String) -> void:
		if channel == "inp" and loss > 0 and rng.randi_range(0, 99) < loss:
			return
		in_flight.append({"at": tick + latency, "to": to, "from": from, "channel": channel, "text": text})


class Loop:
	extends HubTransport
	var net: Net
	var id: String
	var upstream: Loop
	var guests := {}
	var open := false

	func _init(network: Net, name: String) -> void:
		net = network
		id = name

	func is_supported() -> bool:
		return true

	func host() -> void:
		net.rooms["ROOM4"] = self
		open = true
		hosting.emit("ROOM4")

	func join(code: String) -> void:
		var room: Loop = net.rooms.get(code)
		if room == null:
			failed.emit("No server with that code.")
			return
		upstream = room
		room.guests[id] = self
		open = true
		room.peer_joined.emit(id)
		connected.emit()

	func send(peer: String, channel: String, text: String) -> void:
		var target: Loop = guests.get(peer) if upstream == null else upstream
		if target and target.open:
			net.post(target, id if upstream else "", channel, text)

	func kick(peer: String) -> void:
		var g: Loop = guests.get(peer)
		if g:
			guests.erase(peer)
			net.post(g, "", "close", "")

	func poll() -> void:
		for m in net.in_flight.duplicate():
			if m.to == self and m.at <= net.tick:
				net.in_flight.erase(m)
				if m.channel == "close":
					open = false
					closed.emit()
				elif open:
					message.emit(m.from if upstream == null else "", m.channel, m.text)

	func close() -> void:
		if not open:
			return
		open = false
		if upstream:
			upstream.guests.erase(id)
			upstream.peer_left.emit(id)
		else:
			for g in guests.values():
				net.post(g, "", "close", "")
			guests.clear()


class Player:
	extends RefCounted
	var name: String
	var sheet: CharacterSheet
	var transport: Loop
	var link: WorldLink
	var descent: OnlineSiege
	var asked: Array[String] = []
	## What the room told this player: the starts, the refusals, who left (id, frame).
	var starts: Array[Dictionary] = []
	var refusals: Array[String] = []
	var lefts: Array[Vector2i] = []
	var script_ticks := 0
	## Why the connection ended, "" while it holds.
	var ended := ""




func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _sheet(name: String, archetype := &"barbarian") -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	c.level = 6
	c.archetype = archetype
	return c


func _table(k: int) -> Vector2i:
	return (LAYOUT.marshal_yard().get_center() + Vector2i(k * 20 - 20, 0)) * U


func _hall(k: int) -> Vector2i:
	return (LAYOUT.hall.get_center() + Vector2i(k * 20 - 20, 0)) * U


func _player(net: Net, name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	return p


func _wire(p: Player) -> void:
	p.link.hall = LAYOUT.hall
	p.link.siege_yard = LAYOUT.marshal_yard()
	p.link.descent_started.connect(func(setup: Dictionary, ids: Array):
		setup["ids"] = ids
		p.starts.append(setup))
	p.link.descent_refused.connect(func(reason: String): p.refusals.append(reason))
	p.link.descent_left.connect(func(id: int, last: int): p.lefts.append(Vector2i(id, last)))
	p.link.server_asked.connect(func(_id: int, text: String): p.asked.append(text))
	p.link.siege_kit = func(_requester: int, threat: int) -> Dictionary:
		return {"ok": true, "kit": KIT.duplicate(true)} if threat <= 2 else {"ok": false, "error": "locked"}


func _host(p: Player) -> void:
	p.transport.hosting.connect(func(_code):
		p.link = WorldLink.new(p.transport, true, p.sheet, _rules())
		_wire(p))
	p.transport.host()


func _join(p: Player) -> void:
	p.transport.connected.connect(func():
		p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
		p.link.ended.connect(func(reason): p.ended = reason)
		_wire(p))
	p.transport.join("ROOM4")


func _tick(net: Net, players: Array, ticks: int, standing := {}) -> void:
	for k in ticks:
		net.tick += 1
		for p in players:
			if p.link == null or p.link._over:
				continue
			p.link.poll()
			if p.descent == null:
				var at: Vector2i = standing.get(p, Vector2i(-9000, 9000) * U)
				p.link.tick(0, at, 0)


func _room(count: int) -> Dictionary:
	var net := Net.new()
	net.latency = 2
	var players: Array = []
	var host := _player(net, "Hana")
	_host(host)
	players.append(host)
	for k in count - 1:
		var g := _player(net, "G%d" % k)
		_join(g)
		players.append(g)
	var standing := {}
	for k in players.size():
		standing[players[k]] = _table(k)
	_tick(net, players, 30, standing)
	return {"net": net, "players": players, "standing": standing}


func _input_of(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 7 == 0
	input.special_1 = h % 47 == 3
	if side == 1 and f == 20:
		input.order = BattleConfig.ORDER_PUSH
	return NetInput.pack(input)


func _config() -> BattleConfig:
	var c: BattleConfig = preload("res://data/battles/battle_config.tres").duplicate()
	c.wave_first_tick = 40
	return c


## `requester` asks for a siege at `threat`; the party that hears its start builds the games.
func _ride_out(room: Dictionary, requester := 0, threat := 1) -> Array:
	var players: Array = room.players
	players[requester].link.request_siege(threat)
	_tick(room.net, players, 30, room.standing)
	var party: Array = []
	for p in players:
		if p.starts.is_empty() or not p.starts[0].ids.has(p.link.my_id):
			continue
		p.descent = OnlineSiege.new(p.link, p.starts[0], p.starts[0].ids, {}, _config())
		# The siege took the link's listeners; the test listens to what the server is asked again.
		p.link.server_asked.connect(func(_id: int, text: String): p.asked.append(text))
		party.append(p)
	return party


func _play(net: Net, party: Array, waiting: Array, standing: Dictionary, ticks: int) -> void:
	for k in ticks:
		net.tick += 1
		for p in party:
			if p.link._over:
				continue
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(_input_of(p.descent.side, p.descent.frame()))
		for p in waiting:
			if p.link._over:
				continue
			p.link.poll()
			p.link.tick(0, standing.get(p, Vector2i(-9000, 9000) * U), 0)


func _init() -> void:
	PartySession.own_places = false
	_run.call_deferred()


func _run() -> void:
	# Both netcodes (PartyNet): the rollback party first, then the owner's.
	var shared: Array[Callable] = [
		test_the_table_party_rides_out,
		test_refusals,
		test_a_leavers_lane_holds_and_the_siege_goes_on,
		test_one_game_settles_once,
		test_the_battle_scene_plays_online,
	]
	for mode in [PartyNet.ROLLBACK, PartyNet.OWNER]:
		PartyNet.forced = mode
		var label := "rollback" if mode == PartyNet.ROLLBACK else "owner"
		var own: Array[Callable] = [test_the_party_plays_one_game if mode == PartyNet.ROLLBACK else test_owner_the_party_plays_one_game]
		for t in own + shared:
			_current = "%s/%s" % [label, t.get_method()]
			t.call()
	PartyNet.forced = -1
	if _failures.is_empty():
		print("test_online_siege: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func test_the_table_party_rides_out() -> void:
	var room := _room(3)
	room.standing[room.players[2]] = (LAYOUT.hall.get_center()) * U
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_siege(1)
	_tick(room.net, room.players, 6, room.standing)
	var started: Array = room.players.filter(func(p): return not p.starts.is_empty())
	_check(started.size() == 3, "every player hears the start")
	var setup: Dictionary = room.players[0].starts[0]
	_check(setup.ids.size() == 2 and setup.ids[0] == room.players[1].link.my_id and setup.ids[1] == room.players[0].link.my_id,
		"the two at the table go out, the one who pressed Defend first (the middle lane): %s" % [setup.ids])
	_check(WorldLink.is_siege_setup(setup) and int(setup.monster_level) == 1, "it is a siege at threat 1")
	for p in room.players:
		_check(p.starts[0].get("kit", {}).get("army", {}).get("grunt", 0) == 20, "%s got the Kingdom's army with the start" % p.name)
	_check(room.players[2].link.joinable_world_runs().is_empty() and room.players[2].link.joinable_runs().is_empty()
		and room.players[2].link.joinable_arena_runs().is_empty(), "no door offers the siege to join")
	room.players[2].link.request_join(room.players[2].link.runs.keys()[0])
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[2].refusals.size() == 1, "a siege cannot be joined late")


func test_refusals() -> void:
	var room := _room(3)
	room.standing[room.players[1]] = (LAYOUT.hall.get_center()) * U
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_siege(1)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[1].refusals.size() == 1 and room.players[1].starts.is_empty(), "from the hall the Marshal refuses")
	room.players[0].link.request_siege(3)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[0].refusals.size() == 1 and room.players[0].starts.is_empty(), "a locked threat is refused")
	room.players[0].link.request_siege(99)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[0].refusals.size() == 2, "an unknown threat is refused")
	room.players[0].link.request_siege(1)
	_tick(room.net, room.players, 6, room.standing)
	_check(not room.players[0].starts.is_empty(), "then the siege starts")
	room.standing[room.players[2]] = _table(2)
	room.players[2].descent = null
	_tick(room.net, room.players, 6, room.standing)
	room.players[2].link.request_siege(1)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[2].refusals.size() == 1, "the Kingdom has one army: a second siege is refused")


func test_the_party_plays_one_game() -> void:
	var room := _room(3)
	var party := _ride_out(room, 1)
	_check(party.size() == 3, "all three ride out")
	if party.size() != 3:
		return
	_check(party[0].descent.side == 1 or party[0].descent.side == 0, "seats are assigned")
	var starter: Player = room.players[1]
	_check(starter.descent.side == 0 and starter.descent.game.lane_of(0) == starter.descent.game.battle.leader_lane, "the starter leads the middle lane")
	room.net.loss = 8
	_play(room.net, party, [], room.standing, PLAY_TICKS + 300)
	for p in party:
		_check(not p.descent.desynced(), "%s's game agrees with the others" % p.name)
		_check(p.descent.session.frame >= PLAY_TICKS, "%s played the whole script (%d)" % [p.name, p.descent.session.frame])
	var rolled := 0
	for p in party:
		rolled += p.descent.session.rollbacks
	_check(rolled > 0, "the slow link made the players roll back")
	var g: BattleGame = party[0].descent.game
	_check(g.runner.orders[g.player_index(1)] == BattleConfig.ORDER_PUSH, "seat 1's Push reached every game")
	_check(g.runner.orders[g.player_index(0)] == g.battle.default_order and g.runner.orders[g.player_index(2)] == g.battle.default_order,
		"the other lanes were not ordered")
	var sums := {}
	for p in party:
		if p.descent.session.frame == party[0].descent.session.frame:
			sums[p.descent.game.checksum()] = true
	_check(sums.size() == 1, "and the games end in one state")


## The owner's netcode: nobody waits and nobody rewinds. The games are not in one state at every tick (each decides its own
## fighter), but the siege's shared things are: the orders, and the end.
func test_owner_the_party_plays_one_game() -> void:
	var room := _room(3)
	var party := _ride_out(room, 1)
	_check(party.size() == 3, "all three ride out")
	if party.size() != 3:
		return
	var starter: Player = room.players[1]
	_check(starter.descent.side == 0 and starter.descent.owner != null and starter.descent.session == null, "the starter sits in seat 0 on the owner's netcode")
	_check(starter.descent.game.lane_of(0) == starter.descent.game.battle.leader_lane, "the starter leads the middle lane")
	room.net.loss = 8
	_play(room.net, party, [], room.standing, PLAY_TICKS + 300)
	for p in party:
		_check(not p.descent.desynced(), "%s's game goes on" % p.name)
		_check(p.descent.frame() >= PLAY_TICKS, "%s played the whole script (%d)" % [p.name, p.descent.frame()])
		_check(p.descent.owner.ticks_played >= PLAY_TICKS, "%s was never made to wait" % p.name)
	var g: BattleGame = party[0].descent.game
	_check(g.runner.orders[g.player_index(1)] == BattleConfig.ORDER_PUSH, "seat 1's Push reached every game")
	_check(g.runner.orders[g.player_index(0)] == g.battle.default_order and g.runner.orders[g.player_index(2)] == g.battle.default_order,
		"the other lanes were not ordered")
	for p in party:
		_check(p.descent.game.runner.orders == g.runner.orders, "%s has the same orders" % p.name)


func test_a_leavers_lane_holds_and_the_siege_goes_on() -> void:
	var room := _room(3)
	var party := _ride_out(room, 0)
	_play(room.net, party, [], room.standing, 200)
	var leaver: Player = party[2]
	leaver.link.leave_descent()
	_play(room.net, [party[0], party[1]], [], room.standing, 300)
	_check(not party[0].descent.desynced() and not party[1].descent.desynced(), "the two who stayed still agree")
	var g: BattleGame = party[0].descent.game
	_check(not g.is_seated(2), "the leaver's seat is empty")
	_check(g.sim.fighters[g.slot_of[2]].status == FighterState.Status.KO and not g.sim.fighters[g.slot_of[2]].is_tombstone(),
		"the leaver lies down and is no tombstone")
	_check(party[0].descent.present().size() == 2 and not party[0].descent.settler() or party[0].descent.present().size() == 2,
		"two are left in the siege")
	if not PartyNet.use_owner():
		_check(party[1].descent.game.checksum() == g.checksum() or party[1].descent.frame() != party[0].descent.frame(),
			"and end in one state")
	else:
		_check(party[1].descent.game.runner.orders == g.runner.orders, "and hold the same orders")
	_check(not g.runner.is_over(), "the siege is not over for one leaver")


func test_one_game_settles_once() -> void:
	var room := _room(3)
	var party := _ride_out(room, 1)
	var starter: Player = room.players[1]
	var other: Player = room.players[2]
	_check(starter.descent.settler() and not other.descent.settler() and not room.players[0].descent.settler(), "the starter's game settles")
	_check(not other.descent.report(true, {}), "another game does not report")
	_check(starter.descent.report(true, {"grunt": 2}), "the starter's game reports")
	_check(not starter.descent.report(true, {"grunt": 2}), "and only once")
	_tick(room.net, room.players, 6, {})
	var asks: Array = room.players[0].asked.filter(func(t): return t.begins_with("SIEGE|"))
	_check(asks.size() == 1 and asks[0] == "SIEGE|1|grunt:2", "the server heard one settling: %s %s" % [asks, room.players[0].asked])
	# The starter leaves: the lowest seat still in the siege settles.
	var room2 := _room(3)
	var party2 := _ride_out(room2, 1)
	_play(room2.net, party2, [], room2.standing, 40)
	room2.players[1].link.leave_descent()
	_play(room2.net, [room2.players[0], room2.players[2]], [], room2.standing, 40)
	var next_up: Array = [room2.players[0], room2.players[2]].filter(func(p): return p.descent.settler())
	_check(next_up.size() == 1 and next_up[0].descent.seat_ids[0] == -1 and next_up[0].descent.side == 1,
		"after the starter left, the next seat settles (seat %d)" % (next_up[0].descent.side if not next_up.is_empty() else -1))


## The siege scene on a party's game: it plays, an order reaches only this player's lane, the other player's game agrees,
## the end is reported by the starter's game and leaving goes back to the Online courtyard.
func test_the_battle_scene_plays_online() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = SurvivorCards.sample_character(&"barbarian", 6)
	roster.save()
	BattleScene.roster_path = TEST_SAVE
	BattleScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var room := _room(2)
	var party := _ride_out(room, 1)
	_check(party.size() == 2, "both ride out")
	if party.size() != 2:
		return
	var mine: Player = room.players[1]
	var other: Player = room.players[0]
	OnlineSiege.current = mine.descent
	var scene: Node = load("res://scenes/battle.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	_check(scene.online != null and scene._me == mine.descent.game.slot_of[0] and scene.sim == mine.descent.game.sim,
		"the scene plays the party's game")
	_check(scene._pk == 0 and scene.run.player_lane[0] == scene.battle.leader_lane, "the starter's marker is the middle lane")
	for n in 120:
		room.net.tick += 1
		scene._physics_process(0.0)
		other.link.poll()
		other.link.idle_tick()
		other.descent.step(0)
		mine.link.poll()
	_check(scene.outcome == "" and not mine.descent.desynced(), "the scene plays without trouble")
	scene._touch_order = BattleConfig.ORDER_PUSH
	for n in 30:
		room.net.tick += 1
		scene._physics_process(0.0)
		other.link.poll()
		other.link.idle_tick()
		other.descent.step(0)
		mine.link.poll()
	_check(scene.run.orders[0] == BattleConfig.ORDER_PUSH and scene.run.orders[1] == scene.battle.default_order,
		"this player's order moves their lane and not the friend's")
	_check(other.descent.game.runner.orders[0] == BattleConfig.ORDER_PUSH, "and the friend's game heard it")
	# The watcher view: standing, the camera is this player's; down, it follows the friend who still stands.
	var friend_slot: int = mine.descent.game.slot_of[1]
	_check(scene._watched() == scene._me and scene._watch_text() == "", "a standing leader watches nobody")
	var my_fighter: FighterState = scene.sim.fighters[scene._me]
	var health := my_fighter.health_milli
	my_fighter.health_milli = 0
	_check(scene._watched() == friend_slot and scene._watch_text().begins_with("Watching "), "a fallen leader watches the friend who stands")
	scene._watch_switch(Vector2(1, 0))
	_check(scene._watched() == friend_slot, "with one friend, switching stays on them")
	my_fighter.health_milli = health
	_check(scene._watched() == scene._me and scene._watch == -1, "raised again, the camera comes back")
	scene._overlay.queue_redraw()
	await process_frame
	scene.finish(false)
	_check(scene.outcome == "fell", "a siege that is not won ends lost")
	_check(not other.asked.is_empty() and other.asked.any(func(t): return t.begins_with("SIEGE|0")), "the starter's game reported to the server")
	scene.leave()
	_check(opened == [BattleScene.ONLINE], "leaving goes back to the Online courtyard")
	scene.queue_free()
	OnlineSiege.current = null
	OnlineMode.resume = {}
	RunLoot.pending.clear()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BattleScene.roster_path = ""
	BattleScene.account_path = ""
	Screen.courtyard_slot = -1
