extends SceneTree
## Headless test for the game server's copy of the courtyard (ServerCourtyard):
## every player is a fighter in a sim of the server's, played with the inputs
## they send and put where the player reports: the client is the source of
## truth (2026-11-01), so nobody is ever corrected. No sockets: the clients are ids the gateway is told
## about, and an honest client is a sim of its own. Run with:
##   godot --headless --path . --script res://tests/test_server_courtyard.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## A client that plays its own copy of the room and reports like the game does.
class Client:
	extends RefCounted
	var id: int
	var sim: CombatSim
	var me: FighterState
	var history: Array[int] = []
	var frame := 0
	## Added to the position it reports (a made up one).
	var lie := Vector2i.ZERO

	func _init(player_id: int, sheet: CharacterSheet, presets: Array[FighterStats], base: FighterStats, at: Vector2i) -> void:
		id = player_id
		sim = CombatSim.new(Courtyard.arena_config(), 1)
		var index := sim.add_fighter(OnlineWorld.replica_stats(sheet, presets, base), Vector2i.ZERO, 0)
		sim.fighters[index].pos = at
		me = sim.fighters[index]

	## Plays `input` and returns the packet the game sends this tick, or "".
	func play(input: int) -> String:
		sim.step([NetInput.unpack(input)])
		history.append(input)
		if history.size() > WorldLink.WINDOW:
			history.pop_front()
		frame += 1
		if frame % WorldLink.SEND_EVERY != 0:
			return ""
		var at := me.pos + lie
		return "P|%d|%d|%d|%d|%s" % [frame - history.size(), at.x, at.y, me.facing, ":".join(PackedStringArray(history.map(str)))]


func _initialize() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	# Starts close enough to the east wall that player 1 walks into it, as before the castle grew.
	var spawn: Vector2i = Vector2i(LAYOUT.east_wall().position.x - 600, LAYOUT.spawn.y) * CombatSim.UNITS_PER_PX
	var gateway := Gateway.new(rules, spawn, null, LAYOUT.hall)
	gateway.courtyard_sim = true
	var room := gateway._open_room()
	var sheets := {}
	var clients := {}
	for id in [1, 2]:
		gateway._clients[id] = null
		gateway._enter(id, room)
		var sheet := CharacterSheet.new()
		sheet.name = "Hero%d" % id
		sheets[id] = sheet
		room.transport.deliver(str(id), "ctl", "H|" + sheet.to_code())
	_check(room.link.count() == 2 and room.courtyard.fighter_of(1) != null and room.courtyard.fighter_of(2) != null,
			"every player has a fighter in the server's courtyard")
	for id in [1, 2]:
		clients[id] = Client.new(id, CharacterSheet.from_code(sheets[id].to_code(), rules), CATALOG.presets, BASE, spawn)

	var east := 1  # NetInput: move_dir 0 (east) plus one
	# Honest players: one walks east, one south, the other way after a while.
	for t in 300:
		for id in clients:
			var c: Client = clients[id]
			var walk := 0 if t >= 180 else (east if id == 1 else (3 if t < 90 else 7))
			var packet := c.play(walk)
			if packet != "":
				room.transport.deliver(str(id), "inp", packet)
		gateway.tick()
	var drift := 0
	for id in clients:
		var d: Vector2i = room.courtyard.fighter_of(id).pos - clients[id].me.pos
		drift = maxi(drift, absi(d.x) + absi(d.y))
	_check(drift <= 200, "and once they stop, the server's fighters stand where theirs do (off by %d units)" % drift)
	_check(room.link.remotes[1].pos == room.courtyard.fighter_of(1).pos, "the position the room knows is the server's")
	_check(room.link.remotes[1].pos.x > spawn.x + 5000, "player 1 really walked east")

	# A player whose game puts them 500 pixels from where the server's own walk
	# would (lag, a lost packet): the server follows the player's word. West of
	# them, on the open ground they walked through.
	var laggy: Client = clients[1]
	laggy.lie = Vector2i(-50000, 0)
	for t in 120:
		var packet := laggy.play(east if t < 60 else 0)
		if packet != "":
			room.transport.deliver("1", "inp", packet)
		gateway.tick()
	var server_at: Vector2i = room.courtyard.fighter_of(1).pos
	var told: Vector2i = laggy.me.pos + laggy.lie
	_check(server_at == told, "the server's fighter stands where the player says (off by %s)" % (server_at - told))
	_check(room.link.remotes[1].pos == server_at and not room.link.remotes[1].diverged, "the room has the player's position, not marked as off")
	_check(room.link.remotes[1].entry.split(",")[2].to_int() == told.x, "and shows the others the player's position")
	_check(not room.link.remotes[2].diverged, "the other player is not marked")

	# In the pen the report is taken as it is (the dummy there is the client's own).
	var pen: Rect2i = LAYOUT.pen
	var inside := (pen.position + Vector2i(40, 40)) * CombatSim.UNITS_PER_PX
	var other := (pen.end - Vector2i(40, 40)) * CombatSim.UNITS_PER_PX
	room.courtyard.fighter_of(2).pos = inside
	room.link.remotes[2].next_frame = 0
	room.link.remotes[2].applied = 7
	room.link.remotes[2].checks[7] = Vector3i(other.x, other.y, 0)
	room.courtyard._reconcile(2, room.courtyard.fighter_of(2))
	_check(room.courtyard.fighter_of(2).pos == other and not room.link.remotes[2].diverged,
			"in the pen a far report is taken too")

	# A door or menu move: taken from anywhere (the client is trusted), only a
	# name no spot has is ignored.
	var door := Rect2i()
	for spot in LAYOUT.spots():
		if spot.id == &"gatekeeper":
			door = spot.area
	var f2 := room.courtyard.fighter_of(2)
	var nowhere := Vector2i(-1, -1)
	for x in range(LAYOUT.bounds.position.x + 20, LAYOUT.bounds.end.x - 20, 40):
		for y in range(LAYOUT.bounds.position.y + 20, LAYOUT.bounds.end.y - 20, 40):
			if nowhere.x < 0 and Courtyard.spot_at(Vector2i(x, y)).is_empty() and not LAYOUT.in_pen(Vector2i(x, y)) and not LAYOUT.in_hall(Vector2i(x, y)):
				nowhere = Vector2i(x, y)
	f2.pos = nowhere * CombatSim.UNITS_PER_PX
	room.transport.deliver("2", "ctl", "T|helper")
	_check(f2.pos == LAYOUT.spawn_helper * CombatSim.UNITS_PER_PX, "a move from open ground is taken (back from the Helper)")
	f2.pos = door.get_center() * CombatSim.UNITS_PER_PX
	room.transport.deliver("2", "ctl", "T|nowhere")
	_check(f2.pos == door.get_center() * CombatSim.UNITS_PER_PX, "a spot that doesn't exist is ignored")
	room.transport.deliver("2", "ctl", "T|hall")
	_check(f2.pos == LAYOUT.hall_arrival * CombatSim.UNITS_PER_PX and room.link.remotes[2].pos == f2.pos, "the player is put in the hall")
	room.link.remotes[2].next_frame = 0
	room.link.remotes[2].applied = 9
	room.link.remotes[2].checks[9] = Vector3i(door.get_center().x * 100, door.get_center().y * 100, 0)
	room.courtyard._reconcile(2, f2)
	_check(f2.pos == LAYOUT.hall_arrival * CombatSim.UNITS_PER_PX and not room.link.remotes[2].diverged,
			"and reports from before it don't pull them back")

	# A vault character replaces what the player declared.
	var vaulted := CharacterSheet.new()
	vaulted.name = "Vaulted"
	vaulted.level = 30
	room.courtyard.vault_sheet = func(pid: int) -> CharacterSheet: return vaulted if pid == 1 else null
	var declared_health := room.courtyard.fighter_of(1).max_health()
	room.courtyard.refresh(1)
	var vault_health := room.courtyard.fighter_of(1).max_health()
	_check(vault_health != declared_health,
			"the courtyard fighter is built from the vault's character (%d vs %d)" % [vault_health, declared_health])
	_check(room.courtyard.fighter_of(2).max_health() == declared_health, "a player with no vault character keeps what they declared")

	# Leaving takes the fighter out.
	room.transport.peer_left.emit("2")
	_check(room.courtyard.fighter_of(2) == null and room.courtyard.sim.fighters.size() == 1, "a player who leaves is out of the server's courtyard")

	# Without the server's copy (the default since 2026-11-13) the room knows what each player reports.
	var light := Gateway.new(rules, spawn, null, LAYOUT.hall)
	_check(not light.courtyard_sim, "a server walks no fighters by default")
	var plain := light._open_room()
	light._clients[1] = null
	light._enter(1, plain)
	plain.transport.deliver("1", "ctl", "H|" + sheets[1].to_code())
	var said := Vector2i(123456, 654321)
	plain.transport.deliver("1", "inp", "P|0|%d|%d|2|0:0:0" % [said.x, said.y])
	for k in 5:
		light.tick()
	_check(plain.courtyard == null and plain.link.count() == 1, "the room has no courtyard of its own")
	_check(plain.link.remotes[1].pos == said and plain.link.remotes[1].facing == 2, "and stands a player where their game says: %s" % plain.link.remotes[1].pos)

	if _failures.is_empty():
		print("test_server_courtyard: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
