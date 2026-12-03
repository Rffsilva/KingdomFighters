extends SceneTree
## Headless tests for the direct links of a party (docs/design/online.md, "Direct
## links"): `PeerMesh` on fake links (opening through the room's texts, a pair
## that can't connect, a link gone quiet, a new try), a party on the game
## server's room whose packets go straight except for the pair that can't, a
## leaver, and a duel. Run with:
##   godot --headless --path . --script res://tests/test_direct_links.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 240

var _failures: Array[String] = []
var _current := ""


## A direct link that needs no network: the offer carries a token, the answer
## pairs the two ends, and packets take the net's direct latency and loss.
class FakeLink:
	extends PeerLink
	var net: Net
	var owner: String
	var other: FakeLink
	var open := false
	var dead := false
	var inbox: Array[Dictionary] = []
	var offered_to := ""

	func _init(network: Net, who: String) -> void:
		net = network
		owner = who

	func start(offers: bool) -> void:
		if offers:
			var token := net.next_token
			net.next_token += 1
			net.offers[token] = self
			signal_out.emit("o|%d|%s" % [token, owner])

	func take_signal(text: String) -> void:
		var parts := text.split("|")
		if parts[0] == "o":
			var far: FakeLink = net.offers.get(int(parts[1]))
			if far == null or far.dead or dead:
				return
			if net.blocked.has(parts[2] + "+" + owner) or net.blocked.has(owner + "+" + parts[2]):
				return
			other = far
			far.other = self
			open = true
			signal_out.emit("a|" + parts[1])
		elif parts[0] == "a" and other != null:
			open = true

	func is_open() -> bool:
		return open and not dead and other != null and not other.dead

	func is_dead() -> bool:
		return dead

	func send(text: String) -> void:
		if not is_open():
			return
		if net.mute.has(owner):
			return
		if net.direct_loss > 0 and net.rng.randi_range(0, 99) < net.direct_loss:
			return
		other.inbox.append({"at": net.tick + net.direct_latency, "text": text})

	func poll() -> void:
		while not inbox.is_empty() and inbox[0].at <= net.tick:
			var m: Dictionary = inbox.pop_front()
			if open and not dead:
				message.emit(m.text)

	func close() -> void:
		dead = true
		open = false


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
	## Descent packets the host passed on.
	var relayed := 0
	## Descent packets the players sent to the host.
	var to_server := 0
	## Pairs of player names that can't reach each other straight ("G0+G2").
	var blocked := {}
	## The fake links waiting for their other end, by the offer's token.
	var offers := {}
	var next_token := 1
	## Ticks a packet takes straight, and the share lost.
	var direct_latency := 1
	var direct_loss := 0
	## Players whose straight packets never arrive, though their links look open ("G1").
	var mute := {}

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
		if upstream != null and channel == "inp" and (text.begins_with("q|") or text.begins_with("Q|") or text.begins_with("o|")):
			net.to_server += 1
		if upstream == null and channel == "inp" and (text.begins_with("Q|") or text.begins_with("n|") or text.begins_with("o|")):
			net.relayed += 1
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
	var descent: OnlineDescent
	## What the room told this player: the starts, the refusals, who left (id, frame).
	var starts: Array[Dictionary] = []
	var refusals: Array[String] = []
	var lefts: Array[Vector2i] = []
	var script_ticks := 0
	## Why the connection ended, "" while it holds.
	var ended := ""



func _init() -> void:
	PartySession.own_places = false
	# The party tests below are about PartySession's packets; the owner's has its own (test_owner_datagrams_...).
	PartyNet.forced = PartyNet.ROLLBACK
	var tests: Array[Callable] = [
		test_two_meshes_open_a_link_through_the_room,
		test_a_pair_that_cannot_connect_tries_again_later,
		test_a_quiet_link_is_not_trusted_alone,
		test_the_party_plays_straight_and_the_room_carries_the_rest,
		test_a_room_that_passes_no_texts_plays_as_before,
		test_owner_datagrams_go_straight_and_the_room_carries_the_rest,
		test_a_link_that_loses_packets_one_way_is_carried_by_the_room,
		test_a_leaver_ends_at_a_frame_everybody_holds,
		test_a_duel_goes_straight_and_the_stands_still_watch,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_direct_links: all passed")
	else:
		for f in _failures:
			print("FAIL: " + f)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _sheet(name: String) -> CharacterSheet:
	var sheet := CharacterSheet.new()
	sheet.name = name
	sheet.archetype = &"barbarian"
	sheet.level = 5
	return sheet


func _mesh(net: Net, who: String) -> PeerMesh:
	return PeerMesh.new(func() -> PeerLink: return FakeLink.new(net, who))


## Two meshes whose opening texts are handed over at once (the room's job).
func _pair(net: Net) -> Array:
	var a := _mesh(net, "A")
	var b := _mesh(net, "B")
	a.signal_out.connect(func(to: int, text: String): if to == 2: b.take_signal(1, text))
	b.signal_out.connect(func(to: int, text: String): if to == 1: a.take_signal(2, text))
	return [a, b]


func _spin(net: Net, meshes: Array, ticks: int) -> void:
	for k in ticks:
		net.tick += 1
		for m in meshes:
			m.poll()


func test_two_meshes_open_a_link_through_the_room() -> void:
	var net := Net.new()
	var pair := _pair(net)
	var a: PeerMesh = pair[0]
	var b: PeerMesh = pair[1]
	var got: Array[String] = []
	b.packet.connect(func(from: int, text: String): got.append("%d:%s" % [from, text]))
	_check(not a.send(2, "x"), "nothing goes straight before the players are known")
	b.set_peers(2, [1, 2])
	a.set_peers(1, [1, 2])
	_spin(net, pair, 2)
	_check(a.ever_open and b.ever_open, "the link opens on both ends")
	_check(a.send(2, "hello") and a.healthy(2), "a packet goes straight")
	_spin(net, pair, 3)
	_check(got == ["1:hello"], "and arrives with who sent it: %s" % [got])
	a.set_peers(1, [])
	_spin(net, pair, 2)
	_check(not a.send(2, "x") and not b.send(1, "x"), "a player out of the party is not linked any more")


func test_a_pair_that_cannot_connect_tries_again_later() -> void:
	var net := Net.new()
	net.blocked["A+B"] = true
	var pair := _pair(net)
	var a: PeerMesh = pair[0]
	var b: PeerMesh = pair[1]
	a.open_timeout_ticks = 20
	b.open_timeout_ticks = 20
	a.retry_ticks = 50
	b.retry_ticks = 50
	a.set_peers(1, [2])
	b.set_peers(2, [1])
	_spin(net, pair, 30)
	_check(not a.send(2, "x") and not a.healthy(2) and not a.ever_open, "a pair that can't connect sends nothing straight")
	net.blocked.clear()
	_spin(net, pair, 60)
	_check(a.send(2, "x") and b.send(1, "y"), "a later try opens it")


func test_a_quiet_link_is_not_trusted_alone() -> void:
	var net := Net.new()
	var pair := _pair(net)
	var a: PeerMesh = pair[0]
	var b: PeerMesh = pair[1]
	a.set_peers(1, [2])
	b.set_peers(2, [1])
	_spin(net, pair, 2)
	_check(a.healthy(2), "a fresh link is trusted")
	_spin(net, pair, a.quiet_ticks + 2)
	_check(a.send(2, "x") and not a.healthy(2), "after a silence it still sends, but the room carries the packets too")
	b.send(1, "pong")
	_spin(net, pair, 3)
	_check(a.healthy(2), "a packet from the other end makes it trusted again")


## The game server's room with `count` guests standing in the hall, each with a mesh when `direct`.
func _server_room(count: int, direct: bool, blocked := {}) -> Dictionary:
	var net := Net.new()
	net.blocked = blocked
	var server := Loop.new(net, "server")
	var room := WorldLink.new(server, true, null, _rules())
	room.hall = LAYOUT.hall
	net.rooms["ROOM3"] = server
	server.open = true
	var players: Array = []
	for k in count:
		var p := Player.new()
		p.name = "G%d" % k
		p.sheet = _sheet(p.name)
		p.transport = Loop.new(net, p.name)
		p.transport.connected.connect(func():
			p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
			p.link.hall = LAYOUT.hall
			p.link.descent_started.connect(func(setup: Dictionary, ids: Array):
				setup["ids"] = ids
				p.starts.append(setup))
			p.link.descent_left.connect(func(id: int, last: int): p.lefts.append(Vector2i(id, last)))
			if direct:
				p.link.use_mesh(_mesh(net, p.name)))
		p.transport.join("ROOM3")
		players.append(p)
	var out := {"net": net, "room": room, "players": players}
	_walk(out, 8)
	return out


func _hall_spot(k: int) -> Vector2i:
	return (LAYOUT.hall.position + Vector2i(60 + k * 50, 60)) * U


## Everybody takes a tick, the server too.
func _walk(r: Dictionary, ticks: int) -> void:
	for n in ticks:
		r.net.tick += 1
		r.room.poll()
		r.room.tick_room()
		for k in r.players.size():
			var p: Player = r.players[k]
			if p.link == null or p.link._over:
				continue
			p.link.poll()
			if p.descent == null:
				p.link.tick(0, _hall_spot(k), 0)


func _input_of(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 11 == 0
	input.special_1 = h % 47 == 3
	return NetInput.pack(input)


func _go_down(r: Dictionary) -> Array:
	r.players[0].link.request_descent(0, 2, 6, 0, false)
	_walk(r, 8)
	var party: Array = []
	for p in r.players:
		if p.starts.is_empty() or not p.starts[0].ids.has(p.link.my_id):
			continue
		p.descent = OnlineDescent.new(p.link, p.starts[0], p.starts[0].ids)
		party.append(p)
	return party


func _play(r: Dictionary, party: Array, ticks: int) -> void:
	for k in ticks:
		r.net.tick += 1
		r.room.poll()
		r.room.tick_room()
		for p in party:
			if p.link._over:
				continue
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(_input_of(p.descent.side, p.descent.frame()))


func _first_monster_room(g: DungeonGame) -> int:
	for k in g.runner.rooms.size():
		if not g.runner.rooms[k].monsters.is_empty():
			return k
	return 0


func _stand_in_a_fight(party: Array) -> void:
	for p in party:
		var g: DungeonGame = p.descent.game
		var at := g.map.tile_to_px(g.map.rooms[_first_monster_room(g)].rect.get_center())
		for k in party.size():
			g.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U


## Whether every game of the party ends where one game with no network ends.
func _check_against_reference(party: Array) -> void:
	var first: OnlineDescent = party[0].descent
	for p in party:
		var s: PartySession = p.descent.session
		_check(s.desync_frame == -1, "%s's checksums agree" % p.name)
		var presets: Array[FighterStats] = []
		for id in first.ids:
			presets.append(DungeonGame.player_stats(first.sheet_of(id).to_preset(CATALOG.presets, BASE)))
		var ref := DungeonGame.new(first.run, presets, true)
		var at := ref.map.tile_to_px(ref.map.rooms[_first_monster_room(ref)].rect.get_center())
		for k in party.size():
			ref.sim.fighters[k].pos = (at + Vector2i(k * 40, 0)) * U
		for f in s.frame:
			var values: Array[SimInput] = []
			for side in party.size():
				values.append(NetInput.unpack(0 if f < s.input_delay else _input_of(side, f - s.input_delay)))
			while values.size() < 4:
				values.append(NetInput.unpack(0))
			ref.step(values)
		_check(ref.checksum() == p.descent.game.checksum(), "%s ends where a netcode-free game does (frame %d)" % [p.name, s.frame])


func test_the_party_plays_straight_and_the_room_carries_the_rest() -> void:
	# G0 and G2 can't reach each other: their packets go through the server, the other pairs' go straight.
	var r := _server_room(3, true, {"G0+G2": true})
	var net: Net = r.net
	net.latency = 3
	net.loss = 5
	net.direct_latency = 1
	net.direct_loss = 8
	var party := _go_down(r)
	_check(party.size() == 3, "all three are down")
	_stand_in_a_fight(party)
	_play(r, party, 60)
	var m0: PeerMesh = party[0].link.mesh
	var m1: PeerMesh = party[1].link.mesh
	_check(m0.healthy(2) and m1.healthy(1) and m1.healthy(3), "the pairs that can connect do")
	_check(not m0.healthy(3) and not party[2].link.mesh.healthy(1), "the blocked pair does not")
	net.relayed = 0
	var before: int = party[0].descent.session.frame
	_play(r, party, 100)
	var frames: int = party[0].descent.session.frame - before
	# Only G0 -> G2 and G2 -> G0 pass through the server: about two packets a frame, not six.
	_check(net.relayed > frames and net.relayed < frames * 3, "the server carries only the blocked pair's packets (%d over %d frames)" % [net.relayed, frames])
	_play(r, party, PLAY_TICKS + 400)
	for p in party:
		_check(p.descent.session.frame > PLAY_TICKS + 5, "%s played the whole script (frame %d)" % [p.name, p.descent.session.frame])
	_check_against_reference(party)


func test_a_room_that_passes_no_texts_plays_as_before() -> void:
	# Every pair blocked (an older server would pass no opening text either): nothing opens, the old packets are used.
	var r := _server_room(2, true, {"G0+G1": true})
	var party := _go_down(r)
	_stand_in_a_fight(party)
	r.net.relayed = 0
	_play(r, party, PLAY_TICKS + 200)
	_check(not party[0].link.mesh.ever_open, "no link opened")
	_check(r.net.relayed > PLAY_TICKS, "every packet went through the server (%d)" % r.net.relayed)
	_check_against_reference(party)


func test_owner_datagrams_go_straight_and_the_room_carries_the_rest() -> void:
	# The owner's netcode over the same links: G0 and G2 cannot reach each other, so their datagrams ride the server's
	# room; the other pairs' go straight. Nobody waits, everybody sees the others.
	PartyNet.forced = PartyNet.OWNER
	var r := _server_room(3, true, {"G0+G2": true})
	var net: Net = r.net
	net.latency = 3
	net.loss = 5
	net.direct_latency = 1
	net.direct_loss = 8
	var party := _go_down(r)
	_check(party.size() == 3 and party[0].descent.owner != null, "all three are down on the owner's netcode")
	_stand_in_a_fight(party)
	_play(r, party, 60)
	_check(party[0].link.mesh.healthy(2) and party[1].link.mesh.healthy(1) and not party[0].link.mesh.healthy(3), "the pairs that can connect do")
	net.relayed = 0
	net.to_server = 0
	var before: int = party[0].descent.frame()
	_play(r, party, 120)
	_check(party[0].descent.frame() == before + 120, "nobody waits")
	# All six directions send a snapshot every third tick (40 in 120 ticks): the blocked pair's two go through the server,
	# the rest straight.
	_check(net.relayed > 40 and net.relayed < 160, "the server carries only the blocked pair's datagrams (%d in 120 ticks)" % net.relayed)
	_play(r, party, PLAY_TICKS + 200)
	for p in party:
		for k in 3:
			var seen: Vector2i = p.descent.game.sim.fighters[k].pos / U
			var truth: Vector2i = party[k].descent.game.sim.fighters[k].pos / U
			_check((seen - truth).length() < 60, "%s sees player %d close to where their machine has them (%d px)" % [p.name, k, (seen - truth).length()])
	PartyNet.forced = PartyNet.ROLLBACK


func test_a_link_that_loses_packets_one_way_is_carried_by_the_room() -> void:
	# G1's straight packets stop arriving, but G1 still hears G0: only G0 can tell, and says so through the room.
	var r := _server_room(2, true)
	var net: Net = r.net
	var party := _go_down(r)
	_stand_in_a_fight(party)
	_play(r, party, 60)
	net.mute["G1"] = true
	var before: int = party[0].descent.session.frame
	_play(r, party, 200)
	_check(party[1].link.mesh.healthy(party[0].link.my_id), "G1 still hears G0 straight")
	_check(party[0].descent.session.frame > before + 140, "G0 plays on (%d frames in 200 ticks)" % (party[0].descent.session.frame - before))
	# G1 ran ahead while G0 waited: it lets a few ticks pass until the two are even again.
	var gap: int = absi(party[0].descent.session.frame - party[1].descent.session.frame)
	_check(party[1].descent.session.evened > 0 and gap <= party[1].descent.session.even_slack + 1, "the clocks are even again (%d frames apart, %d ticks given)" % [gap, party[1].descent.session.evened])
	# The link heals: both go back to it and the room carries nothing.
	net.mute.clear()
	_play(r, party, WorldLink.UNHEARD_TICKS + 40)
	net.relayed = 0
	_play(r, party, PLAY_TICKS)
	_check(net.relayed == 0, "healed, the packets go straight again (%d through the room)" % net.relayed)
	# With everybody reached straight the server gets one packet in `thin_every` from each player.
	net.to_server = 0
	before = party[0].descent.session.frame
	_play(r, party, 120)
	var played: int = party[0].descent.session.frame - before
	_check(net.to_server > 0 and net.to_server <= 2 * played / party[0].link.thin_every + 4, "the server reads a few of the packets only (%d over %d frames)" % [net.to_server, played])
	_check_against_reference(party)
	# A duel: the side that hears nothing says so, and the other answers through the room.
	var d := _server_room(2, true)
	var a: Player = d.players[0]
	var b: Player = d.players[1]
	a.link.ready_at(0)
	b.link.ready_at(1)
	_walk(d, 12)
	_check(a.link.mesh.healthy(b.link.my_id), "the duelists hold a link")
	var got: Array[String] = []
	b.link.duel_packet.connect(func(packet: String): got.append(packet))
	d.net.mute["G0"] = true
	_walk(d, a.link.mesh.quiet_ticks + 4)
	b.link.send_duel_packet("from b")
	_walk(d, 6)
	a.link.send_duel_packet("from a")
	_walk(d, 6)
	_check(got == ["from a"], "the muted side's packet comes through the room: %s" % [got])


func test_a_leaver_ends_at_a_frame_everybody_holds() -> void:
	var r := _server_room(3, true)
	r.net.latency = 2
	r.net.direct_loss = 10
	var party := _go_down(r)
	_stand_in_a_fight(party)
	_play(r, party, 120)
	var leaver: Player = party[2]
	var sent: int = leaver.descent.session.frame
	leaver.link.leave_descent()
	_check(leaver.link.mesh.peers().is_empty(), "the leaver drops its links")
	var rest: Array = [party[0], party[1]]
	_play(r, rest, 200)
	var a: PartySession = party[0].descent.session
	var b: PartySession = party[1].descent.session
	_check(a._final[2] > 0 and a._final[2] == b._final[2], "both hear the same last frame (%d, %d)" % [a._final[2], b._final[2]])
	_check(a._final[2] <= sent - WorldLink.DIRECT_LEAVE_MARGIN + a.input_delay + 1, "a little before the last one sent (%d of %d)" % [a._final[2], sent])
	_check(a.has_finished(2) and b.has_finished(2), "nobody waits for the leaver")
	_check(a.desync_frame == -1 and b.desync_frame == -1, "and the two games agree")
	_check(a.frame > 250 and b.frame > 250, "the others play on (%d, %d)" % [a.frame, b.frame])
	_check(party[0].link.mesh.peers() == [2], "and keep only each other's link: %s" % [party[0].link.mesh.peers()])


func test_a_duel_goes_straight_and_the_stands_still_watch() -> void:
	var r := _server_room(3, true)
	var a: Player = r.players[0]
	var b: Player = r.players[1]
	var watcher: Player = r.players[2]
	a.link.ready_at(0)
	b.link.ready_at(1)
	_walk(r, 8)
	_check(a.link.dueling() and b.link.dueling(), "the duel starts")
	var got: Array[String] = []
	var watched: Array[String] = []
	b.link.duel_packet.connect(func(packet: String): got.append(packet))
	watcher.link.duel_watch_packet.connect(func(_side: int, packet: String): watched.append(packet))
	# The first packet opens nothing yet: it goes through the server, like every one before the link is trusted.
	_walk(r, 4)
	_check(a.link.mesh.healthy(b.link.my_id), "the duelists hold a link")
	a.link.send_duel_packet("p1")
	_walk(r, 6)
	_check(got == ["p1"], "the other side gets the packet once: %s" % [got])
	_check(watched == ["p1"], "and the stands get it from the server: %s" % [watched])
	a.link.report_duel(a.link.my_id)
	_walk(r, 6)
	_check(a.link.mesh.peers().is_empty(), "the link closes with the duel")
