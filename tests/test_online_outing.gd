extends SceneTree
## Headless tests for online Open World parties: the gate starts the outing for whoever stands at it (and refuses from
## elsewhere), the party's game is played through the room on a slow, lossy link and ends in one state everywhere, and a
## player who walks out ends the same for the rest. Run with:
##   godot --headless --path . --script res://tests/test_online_outing.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const WorldScene := preload("res://scripts/game/world.gd")
const TEST_SAVE := "user://test_online_outing.json"
const TEST_ACCOUNT := "user://test_online_outing_account.json"
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 500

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
		net.rooms["ROOM3"] = self
		open = true
		hosting.emit("ROOM3")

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
	var descent: OnlineOuting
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


func _gate(k: int) -> Vector2i:
	return (LAYOUT.open_world_spot.get_center() + Vector2i(k * 20 - 20, 0)) * U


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
	p.link.world_yard = LAYOUT.open_world_spot
	p.link.descent_started.connect(func(setup: Dictionary, ids: Array):
		setup["ids"] = ids
		p.starts.append(setup))
	p.link.descent_refused.connect(func(reason: String): p.refusals.append(reason))
	p.link.descent_left.connect(func(id: int, last: int): p.lefts.append(Vector2i(id, last)))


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
	p.transport.join("ROOM3")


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
		standing[players[k]] = _gate(k)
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
	return NetInput.pack(input)


func _go_out(room: Dictionary, requester := 0) -> Array:
	var players: Array = room.players
	players[requester].link.request_world(WorldGame.REGION_SCRAPMOOR, 3)
	_tick(room.net, players, 30, room.standing)
	var party: Array = []
	for p in players:
		if p.starts.is_empty() or not p.starts[0].ids.has(p.link.my_id):
			continue
		p.descent = OnlineOuting.new(p.link, p.starts[0], p.starts[0].ids)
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
	_run.call_deferred()


func _run() -> void:
	# Both netcodes (PartyNet): the rollback party first, then the owner's.
	var shared: Array[Callable] = [
		test_the_gate_party_goes_out,
		test_refusals,
		test_the_world_scene_plays_online,
	]
	var rollback_only: Array[Callable] = [
		test_the_party_plays_one_game,
		test_a_player_joins_an_outing_under_way,
	]
	var owner_only: Array[Callable] = [
		test_owner_the_party_plays_through_the_room,
		test_owner_a_player_joins_and_leaves_and_the_host_leaves,
	]
	for mode in [PartyNet.ROLLBACK, PartyNet.OWNER]:
		PartyNet.forced = mode
		var label := "rollback" if mode == PartyNet.ROLLBACK else "owner"
		for t in shared + (rollback_only if mode == PartyNet.ROLLBACK else owner_only):
			_current = "%s/%s" % [label, t.get_method()]
			t.call()
	PartyNet.forced = -1
	if _failures.is_empty():
		print("test_online_outing: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func test_the_gate_party_goes_out() -> void:
	var room := _room(3)
	room.standing[room.players[2]] = _hall(0)
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_world(WorldGame.REGION_SCRAPMOOR, 3)
	_tick(room.net, room.players, 6, room.standing)
	var started: Array = room.players.filter(func(p): return not p.starts.is_empty())
	_check(started.size() == 3, "every player hears the start")
	var setup: Dictionary = room.players[0].starts[0]
	_check(setup.ids.size() == 2 and setup.ids.has(room.players[0].link.my_id) and setup.ids.has(room.players[1].link.my_id),
		"the two at the gate go out, the one in the hall stays")
	_check(WorldLink.is_world_setup(setup) and int(setup.level) == WorldGame.REGION_SCRAPMOOR, "it is a world outing")
	_check(room.players[0].link.joinable_runs().is_empty() and room.players[0].link.joinable_arena_runs().is_empty(),
		"the Gatekeeper and the Warden offer nothing to join")
	_check(room.players[2].link.joinable_world_runs().size() == 1, "the gate offers the outing, two seats free")


func test_refusals() -> void:
	var room := _room(2)
	room.standing[room.players[1]] = _hall(0)
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_world(WorldGame.REGION_SCRAPMOOR, 3)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[1].refusals.size() == 1 and room.players[1].starts.is_empty(), "from the hall the gate refuses")
	room.players[0].link.request_world(99, 3)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[0].refusals.size() == 1, "an unknown road is refused")


func test_the_party_plays_one_game() -> void:
	var room := _room(3)
	var party := _go_out(room)
	_check(party.size() == 3, "all three go out")
	room.net.loss = 8
	_play(room.net, party, [], room.standing, PLAY_TICKS + 300)
	for p in party:
		_check(not p.descent.desynced(), "%s's game agrees with the others" % p.name)
		_check(p.descent.frame() >= PLAY_TICKS, "%s played the whole script (%d)" % [p.name, p.descent.frame()])
	var rolled := 0
	for p in party:
		rolled += p.descent.session.rollbacks
	_check(rolled > 0, "the slow link made the players roll back")
	# Walking out: the others carry on and agree.
	party[2].link.leave_descent()
	_play(room.net, [party[0], party[1]], [], room.standing, 200)
	_check(not party[0].descent.desynced() and not party[1].descent.desynced(), "the two who stayed still agree")
	_check(party[0].descent.game.checksum() == party[1].descent.game.checksum() or
		party[0].descent.session.frame != party[1].descent.session.frame, "and end in one state")


func test_a_player_joins_an_outing_under_way() -> void:
	var room := _room(3)
	var late: Player = room.players[2]
	room.standing[late] = _hall(0)
	_tick(room.net, room.players, 6, room.standing)
	var party := _go_out(room)
	_check(party.size() == 2 and not party.has(late), "two go out, one stays")
	if party.size() != 2:
		return
	_play(room.net, party, [late], room.standing, 150)
	room.standing[late] = _gate(2)
	_play(room.net, party, [late], room.standing, 10)
	var open: Array = late.link.joinable_world_runs()
	_check(open.size() == 1, "the gate shows a free seat to the one standing there: %s" % [late.link.runs])
	if open.is_empty():
		return
	late.link.request_join(open[0])
	_play(room.net, party, [late], room.standing, 6)
	var told := {}
	for start in late.starts:
		if start.get("join_frame", -1) >= 0:
			told = start
	_check(not told.is_empty() and told.seat == 2, "the newcomer is told the frame and the seat: %s" % [told])
	if told.is_empty():
		return
	late.descent = OnlineOuting.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready, "the newcomer waits for the game")
	_play(room.net, party, [], {}, PLAY_TICKS + 300)
	_check(late.descent.ready and not late.descent.called_off, "the game reached the newcomer")
	for p in party:
		var sess: PartySession = p.descent.session
		_check(sess.desync_frame == -1, "%s's checksums agree (desync at %d, frame %d)" % [p.name, sess.desync_frame, sess.frame])
		_check(sess.frame > PLAY_TICKS, "%s played on (frame %d)" % [p.name, sess.frame])
	_check((late.descent.game as WorldGame).is_seated(2), "the newcomer sits in seat 2")


func test_owner_the_party_plays_through_the_room() -> void:
	var room := _room(3)
	var party := _go_out(room)
	_check(party.size() == 3, "all three go out")
	room.net.loss = 8
	for p in party:
		_check(p.descent.owner != null and p.descent.session == null, "%s plays on the owner's netcode" % p.name)
	# The last seat presses nothing at first: nobody moves its fighter.
	var guest: OnlineOuting = party[2].descent
	var start: Vector2i = guest.game.sim.fighters[guest.side].pos
	for k in 40:
		room.net.tick += 1
		for p in party:
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(0 if p == party[2] else _input_of(p.descent.side, p.descent.frame()))
	_check(guest.game.sim.fighters[guest.side].pos == start, "a player's own fighter is never moved by the network")
	_play(room.net, party, [], room.standing, PLAY_TICKS + 300)
	for p in party:
		_check(not p.descent.desynced(), "%s's game agrees with the others" % p.name)
		_check(p.descent.frame() >= PLAY_TICKS, "%s played the whole script (%d)" % [p.name, p.descent.frame()])
		_check(p.descent.owner_transport.received > 20, "%s heard the others (%d datagrams)" % [p.name, p.descent.owner_transport.received])
	_check(party[0].descent.owner.is_host() and not party[1].descent.owner.is_host(), "the lowest seat is the host")
	_check(party[0].descent.game.runner.kills == party[1].descent.game.runner.kills, "every machine counts the host's kills")


func test_owner_a_player_joins_and_leaves_and_the_host_leaves() -> void:
	var room := _room(3)
	var late: Player = room.players[2]
	room.standing[late] = _hall(0)
	_tick(room.net, room.players, 6, room.standing)
	var party := _go_out(room)
	_check(party.size() == 2 and not party.has(late), "two go out, one stays")
	if party.size() != 2:
		return
	_play(room.net, party, [late], room.standing, 150)
	room.standing[late] = _gate(2)
	_play(room.net, party, [late], room.standing, 10)
	var open: Array = late.link.joinable_world_runs()
	_check(open.size() == 1, "the gate shows a free seat to the one standing there")
	if open.is_empty():
		return
	late.link.request_join(open[0])
	_play(room.net, party, [late], room.standing, 6)
	var told := {}
	for start in late.starts:
		if start.get("join_frame", -1) >= 0:
			told = start
	_check(not told.is_empty() and told.seat == 2, "the newcomer is told the seat: %s" % [told])
	if told.is_empty():
		return
	late.descent = OnlineOuting.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready and late.descent.owner.joining, "the newcomer waits for the game")
	_play(room.net, party, [], {}, PLAY_TICKS + 300)
	_check(late.descent.ready and not late.descent.called_off, "the game reached the newcomer")
	for p in party:
		_check(p.descent.game.is_seated(2) and p.descent.frame() > PLAY_TICKS, "%s has the newcomer seated and played on" % p.name)
	# The newcomer walks out; then the host does: the next seat takes over.
	late.descent.leave()
	late.link.leave_descent()
	_play(room.net, [party[0], party[1]], [late], room.standing, 60)
	_check(not party[0].descent.game.is_seated(2) and party[1].descent.seat_ids[2] == -1, "the seat is free again")
	party[0].descent.leave()
	var before: int = party[1].descent.frame()
	for k in 300:
		room.net.tick += 1
		party[0].link.poll()
		party[1].link.poll()
		party[1].link.idle_tick()
		party[1].descent.step(_input_of(1, party[1].descent.frame()))
	_check(party[1].descent.owner.is_host() and party[1].descent.owner.took_over == 1, "the guest became the host")
	_check(party[1].descent.frame() > before + 250, "and plays on")


## The world scene on a party's game: it plays, the other player's game agrees, and walking out goes back to the Online
## courtyard.
func test_the_world_scene_plays_online() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = SurvivorCards.sample_character(&"barbarian", 4)
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var room := _room(2)
	var party := _go_out(room)
	_check(party.size() == 2, "both go out")
	OnlineOuting.current = party[0].descent
	var scene: Node = load("res://scenes/world.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	_check(scene.online != null and scene.me == party[0].descent.side and scene.sim == party[0].descent.game.sim,
		"the scene plays the party's game")
	for n in 200:
		room.net.tick += 1
		scene._physics_process(0.0)
		var other: Player = party[1]
		other.link.poll()
		other.link.idle_tick()
		other.descent.step(0)
		party[0].link.poll()
	_check(scene.outcome == "" and not party[0].descent.desynced(), "the scene plays without trouble")
	scene.finish("left")
	_check(opened == [WorldScene.ONLINE], "walking out goes back to the Online courtyard")
	scene.queue_free()
	OnlineOuting.current = null
	RunLoot.pending.clear()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	WorldScene.roster_path = ""
	WorldScene.account_path = ""
	Screen.courtyard_slot = -1
