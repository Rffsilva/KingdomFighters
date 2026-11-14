extends SceneTree
## Headless test for Online presence in the keep's great hall: the hall is part of the courtyard's one ground, so
## players in the hall and players in the yard see each other, a walker is seen walking, the map table's ground is
## inside the hall, and the hall's spots (throne, table, roll, map, tree) are the courtyard's own. Run with:
##   godot --headless --path . --script res://tests/test_great_hall_online.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const ROOM: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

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


## A player in the courtyard, as the scene builds one.
func _player(net: Net, name: String, host: bool) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	p.sim = Courtyard.make_sim(p.sheet)
	if host:
		p.transport.host()
		p.link = WorldLink.new(p.transport, true, p.sheet, _rules())
	else:
		p.transport.join("ROOM2")
		p.link = WorldLink.new(p.transport, false, p.sheet, _rules())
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
	var hana := _player(net, "Hana", true)
	var gil := _player(net, "Gil", false)
	var ivo := _player(net, "Ivo", false)
	var all := [hana, gil, ivo]
	_run_ticks(net, all, 12)
	_check(hana.link.remotes.size() == 2 and ivo.link.remotes.size() == 2, "all three are in the room")
	_check(_sees(hana, gil) and _sees(gil, hana) and _sees(ivo, hana) and _sees(ivo, gil), "everybody sees everybody on the one ground")
	var before: Vector2i = hana.world.fighter_of(gil.link.my_id).pos
	for k in 30:
		net.tick += 1
		for p in all:
			var input := SimInput.new()
			if p == gil:
				input.move_dir = 0
			p.world.step(input)
	_check(hana.world.fighter_of(gil.link.my_id).pos != before, "a walker is seen walking")
	# The hall's stations are spots of the courtyard, and the map table's ground is in the hall.
	CourtyardLayout.force_on = true
	var ids := []
	for s in ROOM.spots():
		ids.append(s.id)
	CourtyardLayout.force_on = false
	for want in [&"throne", &"table", &"roll", &"map", &"tree"]:
		_check(ids.has(want), "the hall's %s is a spot of the courtyard" % want)
	_check(ROOM.map_yard().intersects(ROOM.great_hall()), "the map table's ground is in the great hall")
	# An extra field in a state packet is harmless.
	hana.link._host_gets("Ivo", "inp", "P|0|0|0|0|0:0:0|1")
	_check(hana.link.remotes.has(ivo.link.my_id), "a state packet with an extra field still parses")
	if _failures.is_empty():
		print("test_great_hall_online: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
