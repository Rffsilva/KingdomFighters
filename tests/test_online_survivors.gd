extends SceneTree
## Headless tests for online Survivors parties: the Warden's start through the
## host (who goes, refusals), the party's game played through the room on a slow,
## lossy link (cards picked in the input included, the hand on screen), and a newcomer joining a
## run in progress. Run with:
##   godot --headless --path . --script res://tests/test_online_survivors.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Yard := preload("res://scripts/game/online_courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_online_survivors.json"
const TEST_ACCOUNT := "user://test_online_survivors_account.json"
const Party := preload("res://scripts/game/survivors_party.gd")
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 900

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
	var descent: OnlineSurvivors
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


func _finish() -> void:
	if _failures.is_empty():
		print("test_online_survivors: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


## Whether the party scene's hand and every card in it lie inside the screen.
func _hand_on_screen(scene: Node) -> bool:
	var screen: Rect2 = scene.get_viewport().get_visible_rect()
	if not scene._hand_box.is_visible_in_tree() or not screen.encloses(scene._hand_box.get_global_rect()):
		return false
	for card in scene._hand_row.get_children():
		if not screen.encloses(card.get_global_rect()):
			return false
	return scene._hand_row.get_child_count() > 0


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _sheet(name: String, archetype := &"barbarian") -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	c.level = 6
	c.archetype = archetype
	return c


func _yard() -> Rect2i:
	return LAYOUT.yard_rect(&"arena")


func _yard_spot(k: int) -> Vector2i:
	return (_yard().get_center() + Vector2i(k * 30, 0)) * U


func _hall_spot(k: int) -> Vector2i:
	return (LAYOUT.hall.get_center() + Vector2i(k * 30, 0)) * U


func _player(net: Net, name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	return p


func _wire(p: Player) -> void:
	p.link.hall = LAYOUT.hall
	p.link.arena_yard = _yard()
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
		standing[players[k]] = _yard_spot(k)
	_tick(net, players, 6, standing)
	return {"net": net, "players": players, "standing": standing}


func _input_of(side: int, f: int) -> int:
	if f >= PLAY_TICKS:
		return 0
	var input := SimInput.new()
	input.move_dir = ((f / 20) * 7 + side * 3) % 9 - 1
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 11 == 0
	input.special_1 = h % 47 == 3
	# Cards are picked in the input whenever a hand is up.
	input.pick = (h / 7) % 3 + 1 if h % 13 == 5 else 0
	return NetInput.pack(input)


func _play_with(net: Net, party: Array, waiting: Array, standing: Dictionary, ticks: int) -> void:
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


func _go_in(room: Dictionary, requester := 0) -> Array:
	var players: Array = room.players
	players[requester].link.request_survivors()
	_tick(room.net, players, 6, room.standing)
	var party: Array = []
	for p in players:
		if p.starts.is_empty() or not p.starts[0].ids.has(p.link.my_id):
			continue
		p.descent = OnlineSurvivors.new(p.link, p.starts[0], p.starts[0].ids)
		party.append(p)
	return party


func _init() -> void:
	_main.call_deferred()


## Both netcodes (PartyNet): the rollback party first, then the owner's. The room, the Warden and the scene are the
## same; what a session proves about itself is the rollback's own, and the owner's own are the `test_owner_*` ones.
func _main() -> void:
	var shared: Array[Callable] = [
		test_the_yard_party_goes_in,
		test_refusals,
		test_a_kept_run_does_not_lock_the_dungeons,
	]
	var rollback_only: Array[Callable] = [
		test_the_party_plays_one_game,
		test_a_player_joins_a_fight_in_progress,
	]
	var owner_only: Array[Callable] = [
		test_owner_the_party_plays_through_the_room,
		test_owner_a_player_joins_and_a_player_leaves,
		test_owner_the_host_leaves,
		test_owner_a_hand_holds_the_party,
	]
	for mode in [PartyNet.ROLLBACK, PartyNet.OWNER]:
		PartyNet.forced = mode
		var label := "rollback" if mode == PartyNet.ROLLBACK else "owner"
		for t in shared + (rollback_only if mode == PartyNet.ROLLBACK else owner_only):
			_current = "%s/%s" % [label, t.get_method()]
			t.call()
		await _scenes()
		print("test_online_survivors: %s netcode done" % label)
	PartyNet.forced = -1
	_finish()


func test_the_yard_party_goes_in() -> void:
	var room := _room(3)
	room.standing[room.players[2]] = _hall_spot(0)
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_survivors()
	_tick(room.net, room.players, 6, room.standing)
	for p in room.players:
		_check(p.starts.size() == 1, "%s hears about the run" % p.name)
	var setup: Dictionary = room.players[0].starts[0]
	_check(WorldLink.is_survivor_setup(setup) and int(setup.theme) == SurvivorGame.SURVIVOR_KIND, "the setup is a Survivors party's: %s" % [setup])
	_check(setup.ids == [0, 1], "the party is the two in the yard: %s" % [setup.ids])
	_check(not room.players[0].link.live_dungeon(), "a Survivors run is not the Kingdom's live dungeon")
	_check(room.players[0].link.joinable_runs().is_empty(), "the Gatekeeper doesn't offer it")


func test_refusals() -> void:
	var room := _room(2)
	var hall_one: Player = room.players[1]
	room.standing[hall_one] = _hall_spot(0)
	_tick(room.net, room.players, 4, room.standing)
	hall_one.link.request_survivors()
	_tick(room.net, room.players, 6, room.standing)
	_check(hall_one.refusals.size() == 1 and hall_one.refusals[0].contains("Survive"), "outside the yard is refused: %s" % [hall_one.refusals])
	var host: Player = room.players[0]
	for bad in [[5, 1, 0], [0, 6, 0], [0, 1, 2]]:
		host.link.request_descent(SurvivorGame.SURVIVOR_KIND, bad[0], bad[1], bad[2], false)
	_tick(room.net, room.players, 6, room.standing)
	_check(host.starts.is_empty() and host.refusals.size() == 3, "a run the Warden doesn't know is refused: %s" % [host.refusals])
	# A dungeon can't be asked from the Survive yard.
	host.link.request_descent(0, 1, 1, 0, false)
	_tick(room.net, room.players, 6, room.standing)
	_check(host.starts.is_empty() and host.refusals.size() == 4, "the Gatekeeper's hall is not the Survive yard")


func test_a_kept_run_does_not_lock_the_dungeons() -> void:
	var room := _room(1)
	var link: WorldLink = room.players[0].link
	link.dedicated = true
	# The refusal is only about live dungeons once the asker stands in the gate hall.
	room.standing[room.players[0]] = _hall_spot(0)
	_tick(room.net, room.players, 6, room.standing)
	var run := {"id": 1, "kind": "survivor", "idle": 0, "closes_in": -1, "theme": SurvivorGame.SURVIVOR_KIND, "level": 1, "monster_level": 1, "mode": 0, "names": [], "cleared": false}
	link.set_saved([run])
	var setup := {"theme": 0, "level": 1, "monster_level": 1, "mode": 0}
	var why: String = link._refusal(0, setup)
	_check(why == "", "a kept Survivors run is not a live dungeon: %s" % why)
	var dungeon := run.duplicate()
	dungeon.theme = 0
	dungeon.id = 2
	link.set_saved([dungeon])
	_check(link._refusal(0, setup).contains("live already"), "a kept dungeon is")


func test_the_party_plays_one_game() -> void:
	# The host picks the run's seed with randi() (DungeonRun.random_seed): a
	# fixed one keeps this test from failing on a run with no shards near the
	# party (about one run in five did).
	seed(1)
	var room := _room(2)
	room.net.latency = 2
	room.net.loss = 8
	var party := _go_in(room)
	_check(party.size() == 2, "both are in")
	for p in party:
		p.link.poll()
	for k in PLAY_TICKS + 300:
		room.net.tick += 1
		for p in party:
			p.link.poll()
			p.link.idle_tick()
			p.descent.step(_input_of(p.descent.side, p.descent.frame()))
	var first: OnlineSurvivors = party[0].descent
	_check(first.game.run.party_size() == 2, "the run holds both players")
	_check(first.game.run.run_level >= 1, "the party earned a run level (%d)" % first.game.run.run_level)
	for p in party:
		var s: PartySession = p.descent.session
		_check(s.frame > PLAY_TICKS + 5, "%s played (frame %d)" % [p.name, s.frame])
		_check(s.desync_frame == -1, "%s's checksums agree" % p.name)
	_check(party[0].descent.session.frame >= 0 and party[0].descent.game.sim.tick > PLAY_TICKS, "the game advanced")


func test_a_player_joins_a_fight_in_progress() -> void:
	var room := _room(3)
	var late: Player = room.players[2]
	room.standing[late] = Vector2i(0, 0)
	_tick(room.net, room.players, 6, room.standing)
	var party := _go_in(room)
	_check(party.size() == 2, "two are in")
	_play_with(room.net, party, [late], room.standing, 90)
	room.standing[late] = _yard_spot(2)
	_play_with(room.net, party, [late], room.standing, 10)
	var open: Array = late.link.joinable_arena_runs()
	_check(open.size() == 1, "the field shows a free seat to the one in the yard: %s" % [late.link.runs])
	if open.is_empty():
		return
	_check(late.link.joinable_runs().is_empty(), "and the Gatekeeper shows none")
	late.link.request_join(open[0])
	_play_with(room.net, party, [late], room.standing, 6)
	var told := {}
	for start in late.starts:
		if start.get("join_frame", -1) >= 0:
			told = start
	_check(not told.is_empty() and told.seat == 2, "the newcomer is told the frame and the seat: %s" % [told])
	if told.is_empty():
		return
	late.descent = OnlineSurvivors.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready, "the newcomer waits for the game")
	_play_with(room.net, party, [], {}, PLAY_TICKS + 400)
	_check(late.descent.ready, "the game reached the newcomer")
	for p in party:
		var s: PartySession = p.descent.session
		_check(s.desync_frame == -1, "%s's checksums agree (desync at %d, frame %d)" % [p.name, s.desync_frame, s.frame])
		_check(s.frame > PLAY_TICKS, "%s played on (frame %d)" % [p.name, s.frame])
	_check(party[0].descent.game.checksum() == party[1].descent.game.checksum() or party[0].descent.session.frame != party[1].descent.session.frame,
		"the first two end in the same state")



## The party, played on a pretend link: every machine steps its own game with its own scripted input.
func _play_owner(net: Net, party: Array, ticks: int, mute := [], relay := []) -> void:
	for k in ticks:
		net.tick += 1
		for r in relay:
			r.link.poll()
			r.link.idle_tick()
		for p in party:
			if p.link._over:
				continue
			p.link.poll()
			p.link.idle_tick()
			var d: OnlineSurvivors = p.descent
			p.descent.step(0 if p in mute else _input_of(d.side, d.frame()))


func test_owner_the_party_plays_through_the_room() -> void:
	seed(1)
	var room := _room(2)
	room.net.latency = 2
	room.net.loss = 8
	var party := _go_in(room)
	_check(party.size() == 2, "both are in")
	for p in party:
		_check(p.descent.owner != null and p.descent.session == null, "%s plays on the owner's netcode" % p.name)
		p.link.poll()
	# The guest does not press anything for a while: nothing the host does moves its fighter.
	var guest: OnlineSurvivors = party[1].descent
	var start: Vector2i = guest.game.sim.fighters[guest.side].pos
	_play_owner(room.net, party, 50, [party[1]])
	_check(guest.game.sim.fighters[guest.side].pos == start, "the guest's own fighter is never moved by the network")
	_play_owner(room.net, party, PLAY_TICKS + 300)
	var first: OnlineSurvivors = party[0].descent
	_check(first.game.run.party_size() == 2, "the run holds both players")
	_check(first.game.run.run_level >= 1, "the party earned a run level (%d)" % first.game.run.run_level)
	for p in party:
		# (a hand of cards holds the clock of every machine, so the tick count trails the calls by the pauses)
		_check(p.descent.frame() > 300, "%s played (tick %d)" % [p.name, p.descent.frame()])
		_check(p.descent.owner_transport.received > 20, "%s heard the other (%d datagrams)" % [p.name, p.descent.owner_transport.received])
		_check(not p.descent.desynced(), "nothing to desync")
	_check(first.owner.is_host() and not guest.owner.is_host(), "the lowest seat is the host")
	var g := guest.game.run
	var h := first.game.run
	_check(g.run_level >= h.run_level - 1 and g.run_level <= h.run_level, "the guest knows the run level (%d, %d)" % [g.run_level, h.run_level])
	_check(absi(g.kills - h.kills) <= 40 and g.kills > 0, "and the kills (%d, %d)" % [g.kills, h.kills])
	_check(guest.game.sim.fighters.size() > 8, "the horde reached the guest (%d fighters)" % guest.game.sim.fighters.size())
	_check(guest.game.sim.scripted_monsters, "the guest does not think for the horde")


func test_owner_a_player_joins_and_a_player_leaves() -> void:
	seed(1)
	var room := _room(3)
	var late: Player = room.players[2]
	room.standing[late] = Vector2i(0, 0)
	_tick(room.net, room.players, 6, room.standing)
	var party := _go_in(room)
	_check(party.size() == 2, "two are in")
	room.net.latency = 2
	_play_with(room.net, party, [late], room.standing, 90)
	room.standing[late] = _yard_spot(2)
	_play_with(room.net, party, [late], room.standing, 10)
	var open: Array = late.link.joinable_arena_runs()
	_check(open.size() == 1, "the field shows a free seat to the one in the yard")
	if open.is_empty():
		return
	late.link.request_join(open[0])
	_play_with(room.net, party, [late], room.standing, 6)
	var told := {}
	for start in late.starts:
		if start.get("join_frame", -1) >= 0:
			told = start
	_check(not told.is_empty() and told.seat == 2, "the newcomer is told the seat: %s" % [told])
	if told.is_empty():
		return
	late.descent = OnlineSurvivors.new(late.link, told, told.ids)
	party.append(late)
	_check(not late.descent.ready and late.descent.owner.joining, "the newcomer waits for the game")
	_play_owner(room.net, party, 600)
	_check(late.descent.ready, "the game reached the newcomer")
	for p in party:
		_check(p.descent.game.run.seated[2] and p.descent.seat_ids[2] == late.link.my_id, "%s has the newcomer seated" % p.name)
		_check(p.descent.frame() > 300, "%s played on" % p.name)
	_check(late.descent.game.sim.fighters.size() > 8, "the newcomer has the horde")
	# The newcomer walks out again: the others free the seat.
	late.descent.leave()
	late.link.leave_descent()
	_play_owner(room.net, [party[0], party[1]], 60, [], [late])
	_check(not party[0].descent.game.run.seated[2] and party[1].descent.seat_ids[2] == -1, "the seat is free again")


func test_owner_the_host_leaves() -> void:
	seed(1)
	var room := _room(3)
	var party := _go_in(room)
	_check(party.size() == 3, "three are in")
	room.net.latency = 2
	_play_owner(room.net, party, 200)
	party[0].descent.leave()
	party[0].link.leave_descent()
	var rest: Array = [party[1], party[2]]
	var before: int = party[1].descent.frame()
	_play_owner(room.net, rest, 400, [], [party[0]])
	_check(party[1].descent.owner.is_host() and party[1].descent.owner.took_over == 1, "the next seat became the host")
	_check(not party[1].descent.game.sim.scripted_monsters and party[2].descent.game.sim.scripted_monsters, "it thinks for the horde now, the other follows (%s %s, hosts %d %d)" % [
		party[1].descent.game.sim.scripted_monsters, party[2].descent.game.sim.scripted_monsters, party[1].descent.owner.host, party[2].descent.owner.host]
		+ " present %s %s epochs %d %d took %d %d" % [party[1].descent.owner.present, party[2].descent.owner.present, party[1].descent.owner.epoch, party[2].descent.owner.epoch, party[1].descent.owner.took_over, party[2].descent.owner.took_over])
	_check(party[1].descent.frame() > before + 350 and not party[1].descent.game.over(), "the run goes on")
	_check(not party[1].descent.game.run.seated[0], "the old host's seat is free")


func test_owner_a_hand_holds_the_party() -> void:
	seed(1)
	var room := _room(2)
	var party := _go_in(room)
	_play_owner(room.net, party, 120)
	var host: OnlineSurvivors = party[0].descent
	var guest: OnlineSurvivors = party[1].descent
	host.game.run.waiting[0] = 1
	_play_owner(room.net, party, 30, [party[0]])
	_check(not host.game.hands[0].is_empty(), "the host has a hand of cards")
	var tick: int = host.game.sim.tick
	var guest_tick: int = guest.game.sim.tick
	_play_owner(room.net, party, 30, [party[0]])
	_check(host.game.sim.tick == tick and guest.game.sim.tick == guest_tick, "nobody's fight moves while it is up")
	var input := SimInput.new()
	input.pick = 2
	host.step(NetInput.pack(input))
	_check(host.game.hands[0].is_empty() and host.game.events.any(func(e): return e.type == "card"), "a pick takes the card")
	_play_owner(room.net, party, 40)
	_check(host.game.sim.tick > tick + 20 and guest.game.sim.tick > guest_tick + 20, "and the fight goes on")
	_check(guest.game.cards[0] != null, "the guest still has the host's character")


# --- The scenes ---

func _scenes() -> void:
	_current = "scenes (%s)" % ("owner" if PartyNet.use_owner() else "rollback")
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = _sheet("Una")
	roster.save()
	Courtyard.roster_path = TEST_SAVE
	Party.roster_path = TEST_SAVE
	Party.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var net := Net.new()
	var host := _player(net, "Una")
	host.transport.host()
	var link := WorldLink.new(host.transport, true, roster.slots[0], _rules())
	var yard = Yard.new()
	var opened: Array[String] = []
	yard.open_scene = func(path: String): opened.append(path)
	yard.link = link
	yard.room_code = "ROOM3"
	root.add_child(yard)
	_check(link.arena_yard == _yard(), "the courtyard tells the link where the Survive yard is")
	var guest := _player(net, "Gil")
	_join(guest)
	var world := OnlineWorld.new(guest.link, Courtyard.make_sim(guest.sheet), CATALOG.presets, BASE)
	var step := func(n: int):
		for k in n:
			net.tick += 1
			yard._physics_process(1.0 / 60.0)
			world.sim.fighters[0].pos = _yard_spot(1)
			world.step(SimInput.new())
	step.call(5)
	yard.sim.fighters[0].pos = _yard_spot(0)
	step.call(5)
	_check(yard.survivor_party().size() == 2, "the Warden's menu counts both players in the yard")
	_check(yard.staging_party().size() == 1, "and the gate hall none of them")
	yard.use_spot(&"arena")
	_check(yard.desk.visible and yard.desk.party.size() == 2, "the Warden's menu opens over the courtyard")
	yard.desk._on_start()
	step.call(8)
	_check(opened == [Yard.SURVIVORS_PARTY], "the courtyard changes to the Survivors party scene (%s)" % [opened])
	var current := OnlineSurvivors.current
	_check(current != null and current.ids == [0, 1], "the party carries the online run")
	var guest_run := OnlineSurvivors.new(guest.link, guest.starts[0], guest.starts[0].ids)
	guest.descent = guest_run
	yard.queue_free()
	await process_frame
	_check(not link._over, "leaving for the field leaves the room open")
	var scene = load("res://scenes/survivors_party.tscn").instantiate()
	var left_to: Array[String] = []
	scene.open_scene = func(path: String): left_to.append(path)
	root.add_child(scene)
	_check(scene.me == 0 and scene.sim == current.game.sim and scene.view.hud_fighter == 0, "the scene plays the party's game as player 0")
	_check(not scene.menu.pauses, "an online run never pauses behind the menu")
	for k in 200:
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_run.step(0)
		scene._physics_process(1.0 / 60.0)
	_check(current.frame() > 100, "the party's game advances (frame %d)" % current.frame())
	scene._overlay.queue_redraw()
	await process_frame
	# A hand on screen: the cards show at the bottom and a pick goes in the input.
	# Both games get the level on the same game frame (they pause from there).
	var target := 0
	var given := [false, false]
	target = maxi(current.frame(), guest_run.frame()) + 3
	for k in 16:
		if not given[0] and current.frame() == target:
			current.game.run.waiting[0] = 1
			given[0] = true
		if not given[1] and guest_run.frame() == target:
			guest_run.game.run.waiting[0] = 1
			given[1] = true
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_run.step(0)
		scene._physics_process(1.0 / 60.0)
	_check(not current.game.hands[0].is_empty() and scene._hand_box.visible, "a run level shows this player's hand")
	await process_frame
	_check(_hand_on_screen(scene), "the hand's cards are on screen: %s" % [scene._hand_box.get_global_rect()])
	scene._clicked = 1
	for k in 8:
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_run.step(0)
		scene._physics_process(1.0 / 60.0)
	_check(current.game.hands[0].is_empty() and not scene._hand_box.visible, "a click on a card picks it")
	# The next run level shows a hand again.
	# Both games get the level on the same game frame (they pause from there).
	target = maxi(current.frame(), guest_run.frame()) + 3
	given = [false, false]
	for k in 16:
		if not given[0] and current.frame() == target:
			current.game.run.waiting[0] = 1
			given[0] = true
		if not given[1] and guest_run.frame() == target:
			guest_run.game.run.waiting[0] = 1
			given[1] = true
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_run.step(0)
		scene._physics_process(1.0 / 60.0)
	await process_frame
	_check(not current.game.hands[0].is_empty() and _hand_on_screen(scene), "the next run level shows a hand on screen too")
	scene._clicked = 2
	for k in 8:
		net.tick += 1
		guest.link.poll()
		guest.link.idle_tick()
		guest_run.step(0)
		scene._physics_process(1.0 / 60.0)
	_check(current.game.hands[0].is_empty() and not scene._hand_box.visible, "the second hand is picked too")
	_check(left_to.is_empty(), "the scene stays while it plays (%s, left %s, outcome %s)" % [left_to, scene._left, scene.outcome])
	# Leaving hands the room back.
	scene._walk_out()
	_check(left_to == [Yard.ONLINE], "leaving opens the Online scene: %s" % [left_to])
	_check(OnlineMode.resume.get("link") == link and OnlineMode.resume.code == "ROOM3", "with the same room's link to resume")
	_check(Courtyard.arrive_at == &"arena" and OnlineSurvivors.current == null, "back in the Survive yard")
	_check(not link.is_delving(0), "the player is no longer on the field")
	scene.queue_free()
	await process_frame
	Screen.courtyard_slot = -1
	Courtyard.roster_path = CharacterRoster.SAVE_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
