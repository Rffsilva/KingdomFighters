extends SceneTree
## Headless test for Online presence in the throne room: players of the same place (courtyard or hall) see each
## other walk, players of different places do not, going back shows them again, the place field is backward
## compatible, and the throne room scene keeps the room's link across the scene change. Run with:
##   godot --headless --path . --script res://tests/test_throne_room_online.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Room := preload("res://scripts/game/throne_room.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ROSTER := "user://test_throne_room_online.json"

var _failures: Array[String] = []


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
		net.rooms["ROOM2"] = self
		open = true
		hosting.emit("ROOM2")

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
	var sim: CombatSim
	var world: OnlineWorld


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _sheet(name: String) -> CharacterSheet:
	var c := SurvivorCards.sample_character(&"barbarian", 12)
	c.name = name
	return c


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## A player in the courtyard or in the hall, as the scenes build them.
func _player(net: Net, name: String, host: bool, hall: bool) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	p.sim = Room.make_sim(p.sheet) if hall else Courtyard.make_sim(p.sheet)
	if host:
		p.transport.host()
		p.link = WorldLink.new(p.transport, true, p.sheet, _rules())
	else:
		p.transport.join("ROOM2")
		p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
	p.link.set_place(WorldLink.PLACE_HALL if hall else WorldLink.PLACE_COURTYARD)
	p.world = OnlineWorld.new(p.link, p.sim, CATALOG.presets, BASE)
	return p


func _run_ticks(net: Net, players: Array, ticks: int) -> void:
	for k in ticks:
		net.tick += 1
		for p in players:
			p.world.step(SimInput.new())


func _sees(a: Player, b: Player) -> bool:
	return a.link.remotes.has(b.link.my_id) and a.world.fighter_of(b.link.my_id) != null


func _run() -> void:
	var net := Net.new()
	var hana := _player(net, "Hana", true, true)
	var gil := _player(net, "Gil", false, true)
	var ivo := _player(net, "Ivo", false, false)
	var all := [hana, gil, ivo]
	_run_ticks(net, all, 12)
	_check(hana.link.remotes.size() == 2 and ivo.link.remotes.size() == 2, "all three are in the room")
	_check(_sees(hana, gil) and _sees(gil, hana), "two players in the hall see each other")
	_check(not _sees(hana, ivo) and not _sees(gil, ivo), "the hall does not see the courtyard")
	_check(not _sees(ivo, hana) and not _sees(ivo, gil), "the courtyard does not see the hall")
	_check(hana.sim.fighters.size() == 2 and ivo.sim.fighters.size() == 2, "no replica of the other place in either sim")
	# Gil walks in the hall and Hana sees him move.
	var before: Vector2i = hana.world.fighter_of(gil.link.my_id).pos
	for k in 30:
		net.tick += 1
		for p in all:
			var input := SimInput.new()
			if p == gil:
				input.move_dir = 0
			p.world.step(input)
	_check(hana.world.fighter_of(gil.link.my_id).pos != before, "a walker in the hall is seen walking")
	# Gil goes back to the courtyard: Ivo sees him, Hana no longer does.
	gil.link.set_place(WorldLink.PLACE_COURTYARD)
	gil.sim = Courtyard.make_sim(gil.sheet)
	gil.world.set_sim(gil.sim)
	_run_ticks(net, all, 12)
	_check(_sees(ivo, gil) and _sees(gil, ivo), "a player back in the courtyard is seen there again")
	_check(not _sees(hana, gil) and not _sees(gil, hana), "and no longer in the hall")
	# An old client sends no place: it is the courtyard.
	hana.link.remotes[ivo.link.my_id].place = WorldLink.PLACE_HALL
	hana.link._host_gets("Ivo", "inp", "P|0|0|0|0|")
	_check(hana.link.remotes[ivo.link.my_id].place == WorldLink.PLACE_COURTYARD, "a packet without a place is the courtyard")
	await _scene()
	if _failures.is_empty():
		print("test_throne_room_online: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## The scene takes the open link in, shows the hall's other players, and gives the same link back.
func _scene() -> void:
	var roster := CharacterRoster.new(ROSTER)
	roster.slots[0] = _sheet("Una")
	roster.save()
	Room.roster_path = ROSTER
	Screen.courtyard_slot = 0
	var net := Net.new()
	var host := Loop.new(net, "Una")
	host.host()
	var link := WorldLink.new(host, true, roster.slots[0], _rules())
	var other := _player(net, "Gil", false, true)
	other.sim.fighters[0].pos = Vector2i(40, 40) * CombatSim.UNITS_PER_PX
	Room.online = {"link": link, "back": {"code": "ROOM2", "account": true, "kingdom": {"code": "K"}, "slot": 0}}
	var left: Array[String] = []
	var room = load("res://scenes/throne_room.tscn").instantiate()
	room.open_scene = func(path: String): left.append(path)
	root.add_child(room)
	await process_frame
	_check(room.link == link and room.world != null and link.my_place == WorldLink.PLACE_HALL, "the hall takes the courtyard's link")
	for k in 12:
		net.tick += 1
		room._physics_process(1.0 / 60.0)
		other.world.step(SimInput.new())
	_check(room.world.fighter_of(other.link.my_id) != null, "the scene shows the other player in the hall")
	room.leave()
	_check(left == ["res://scenes/online.tscn"], "leaving goes back to the Online scene")
	_check(OnlineMode.resume.get("link") == link and not link._over and link.my_place == WorldLink.PLACE_COURTYARD,
		"the same open link is handed back, in the courtyard")
	OnlineMode.resume = {}
	room.queue_free()
	await process_frame
	_check(not link._over, "the link survives the scene change")
