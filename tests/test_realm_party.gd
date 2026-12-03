extends SceneTree
## Headless tests for a party's attack on the realm map (docs/design/realm.md, Friends in an attack): the members at the
## throne room's map table march together on a territory (refusals from elsewhere, a second siege), two seats play one
## attack through the room on a slow, lossy link, one game settles it, and the siege scene brings the player back to
## the throne room. Run with:
##   godot --headless --path . --script res://tests/test_realm_party.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const HALL: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_realm_party.json"
const TEST_ACCOUNT := "user://test_realm_party_account.json"
const BattleScene := preload("res://scripts/game/battle.gd")
const U := CombatSim.UNITS_PER_PX
const PLAY_TICKS := 400
const LAND := 3
const KIT := {"army": {"grunt": 20, "champion": 6, "archer": 6, "elite": 2}, "gate": 100, "bonus": 0, "archers": 0, "sworn": [], "mode": "attack"}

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
	return (HALL.map_yard().get_center() + Vector2i(k * 20 - 20, 0)) * U


func _kit() -> Dictionary:
	var kit: Dictionary = KIT.duplicate(true)
	kit["defender"] = REALM.defender_kit(LAND)
	return kit


func _player(net: Net, name: String) -> Player:
	var p := Player.new()
	p.name = name
	p.sheet = _sheet(name)
	p.transport = Loop.new(net, name)
	return p


func _wire(p: Player) -> void:
	p.link.siege_yard = Rect2i(-5000, -5000, 10, 10)
	p.link.map_yard = HALL.map_yard()
	p.link.descent_started.connect(func(setup: Dictionary, ids: Array):
		setup["ids"] = ids
		p.starts.append(setup))
	p.link.descent_refused.connect(func(reason: String): p.refusals.append(reason))
	p.link.descent_left.connect(func(id: int, last: int): p.lefts.append(Vector2i(id, last)))
	p.link.server_asked.connect(func(_id: int, text: String): p.asked.append(text))
	p.link.attack_kit = func(_requester: int, territory: int) -> Dictionary:
		if territory == LAND:
			return {"ok": true, "kit": _kit(), "threat": REALM.threat_of(LAND)}
		return {"ok": false, "error": "not_adjacent"}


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


## `requester` asks to march on `land`; the party that hears its start builds the games.
func _ride_out(room: Dictionary, requester := 0, land := LAND) -> Array:
	var players: Array = room.players
	players[requester].link.request_attack(land)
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
	var tests: Array[Callable] = [
		test_the_map_table_party_marches,
		test_refusals,
		test_two_seats_play_one_attack,
		test_the_attack_settles_once,
		test_the_battle_scene_returns_to_the_map_table,
	]
	for mode in [PartyNet.ROLLBACK, PartyNet.OWNER]:
		PartyNet.forced = mode
		var label := "rollback" if mode == PartyNet.ROLLBACK else "owner"
		for t in tests:
			_current = "%s/%s" % [label, t.get_method()]
			t.call()
	PartyNet.forced = -1
	if _failures.is_empty():
		print("test_realm_party: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func test_the_map_table_party_marches() -> void:
	var room := _room(3)
	# The third stands in the throne room but away from the table; the starter is the second player.
	room.standing[room.players[2]] = Vector2i(0, 230) * U
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_attack(LAND)
	_tick(room.net, room.players, 6, room.standing)
	var started: Array = room.players.filter(func(p): return not p.starts.is_empty())
	_check(started.size() == 3, "every player hears the start")
	var setup: Dictionary = room.players[0].starts[0]
	_check(setup.ids.size() == 2 and setup.ids[0] == room.players[1].link.my_id and setup.ids[1] == room.players[0].link.my_id,
		"the two at the map table march, the one who asked first: %s" % [setup.ids])
	_check(WorldLink.is_siege_setup(setup) and int(setup.monster_level) == REALM.threat_of(LAND), "it is a siege at the land's threat")
	for p in room.players:
		var kit: Dictionary = p.starts[0].get("kit", {})
		_check(kit.get("mode", "") == "attack" and kit.get("defender", {}).get("race", "") == REALM.defender_kit(LAND).race,
			"%s got the attack with the start" % p.name)


func test_refusals() -> void:
	var room := _room(3)
	# Away from the table in the throne room.
	room.standing[room.players[1]] = Vector2i(0, 230) * U
	_tick(room.net, room.players, 6, room.standing)
	room.players[1].link.request_attack(LAND)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[1].refusals.size() == 1 and room.players[1].starts.is_empty(), "off the map table the march is refused")
	room.players[0].link.request_attack(LAND + 1)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[0].refusals.size() == 1 and room.players[0].refusals[0].begins_with("Too far"), "land out of reach says why: %s" % [room.players[0].refusals])
	room.players[0].link.request_attack(LAND)
	_tick(room.net, room.players, 6, room.standing)
	_check(not room.players[0].starts.is_empty(), "then the march starts")
	room.players[0].link.request_attack(LAND)
	_tick(room.net, room.players, 6, room.standing)
	_check(room.players[0].refusals.size() == 2, "one army, one siege: a second march is refused")


func test_two_seats_play_one_attack() -> void:
	var room := _room(2)
	var party := _ride_out(room, 1)
	_check(party.size() == 2, "both march")
	if party.size() != 2:
		return
	for p in party:
		_check(p.descent.mode == BattleRunner.MODE_ATTACK and p.descent.game.runner.mode == BattleRunner.MODE_ATTACK, "%s plays an attack" % p.name)
		_check(p.descent.game.runner.defender.get("race", "") == REALM.defender_kit(LAND).race, "against the land's defender")
	_check(party[0].descent.side == 1 and party[1].descent.side == 0, "the starter has seat 0")
	room.net.loss = 8
	_play(room.net, party, [], room.standing, PLAY_TICKS + 300)
	for p in party:
		_check(not p.descent.desynced(), "%s's game agrees with the friend's" % p.name)
		_check(p.descent.frame() >= PLAY_TICKS, "%s played the whole script (%d)" % [p.name, p.descent.frame()])
	if PartyNet.use_owner():
		_check(party[0].descent.game.runner.orders == party[1].descent.game.runner.orders, "and the games hold the same orders")
		return
	var sums := {}
	for p in party:
		if p.descent.frame() == party[0].descent.frame():
			sums[p.descent.game.checksum()] = true
	_check(sums.size() == 1, "and the games end in one state")


func test_the_attack_settles_once() -> void:
	var room := _room(2)
	var party := _ride_out(room, 1)
	var starter: Player = room.players[1]
	var other: Player = room.players[0]
	_check(starter.descent.settler() and not other.descent.settler(), "the starter's game settles")
	_check(starter.descent.report(true, {"grunt": 2}), "the starter's game reports")
	_check(not starter.descent.report(true, {"grunt": 2}), "and only once")
	_tick(room.net, room.players, 6, {})
	var asks: Array = other.asked.filter(func(t): return t.begins_with("SIEGE|"))
	_check(asks.size() == 1 and asks[0] == "SIEGE|1|grunt:2", "the server heard one settling: %s" % [asks])
	_check(party.size() == 2, "both were in the march")


## The siege scene on a marched attack: it plays as an attack and leaving goes back to the courtyard's map table with the room's link.
func test_the_battle_scene_returns_to_the_map_table() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	roster.slots[0] = SurvivorCards.sample_character(&"barbarian", 6)
	roster.save()
	BattleScene.roster_path = TEST_SAVE
	BattleScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var room := _room(2)
	var party := _ride_out(room, 1)
	_check(party.size() == 2, "both march")
	if party.size() != 2:
		return
	var mine: Player = room.players[1]
	var other: Player = room.players[0]
	mine.descent.from_throne = true
	mine.descent.resume = {"code": "KING1", "kingdom": {}}
	OnlineSiege.current = mine.descent
	var scene: Node = load("res://scenes/battle.tscn").instantiate()
	var opened := []
	scene.open_scene = func(path): opened.append(path)
	root.add_child(scene)
	_check(scene.online != null and scene.attack, "the scene plays the party's attack")
	for n in 60:
		room.net.tick += 1
		scene._physics_process(0.0)
		other.link.poll()
		other.link.idle_tick()
		other.descent.step(0)
		mine.link.poll()
	await process_frame
	scene.finish(false)
	_check(scene.outcome == "fell", "an attack that is not won ends lost")
	_check(other.asked.any(func(t): return t.begins_with("SIEGE|0")), "the starter's game reported to the server")
	scene.leave()
	_check(opened == ["res://scenes/online.tscn"] and load("res://scripts/game/courtyard.gd").arrive_at == &"map", "leaving goes back to the courtyard at the map table: %s" % [opened])
	_check(OnlineMode.resume.get("link") == mine.link and OnlineMode.resume.get("code", "") == "KING1", "with the room's link")
	load("res://scripts/game/courtyard.gd").arrive_at = &""
	scene.queue_free()
	OnlineSiege.current = null
	OnlineMode.resume = {}
	RunLoot.pending.clear()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BattleScene.roster_path = ""
	BattleScene.account_path = ""
	Screen.courtyard_slot = -1
