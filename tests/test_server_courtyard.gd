extends SceneTree
## Headless test for the game server's copy of the courtyard (ServerCourtyard):
## every player is a fighter in a sim of the server's, played with the inputs
## they send, so an honest player is followed to the pixel and a position that
## is made up is corrected. No sockets: the clients are ids the gateway is told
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
	var spawn: Vector2i = Vector2i(LAYOUT.castle_wall.position.x - 600, LAYOUT.spawn.y) * CombatSim.UNITS_PER_PX
	var gateway := Gateway.new(rules, spawn, null, LAYOUT.hall)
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
	_check(room.courtyard.corrections == 0, "honest players are never corrected")
	_check(drift <= 200, "and once they stop, the server's fighters stand where theirs do (off by %d units)" % drift)
	_check(room.link.remotes[1].pos == room.courtyard.fighter_of(1).pos, "the position the room knows is the server's")
	_check(room.link.remotes[1].pos.x > spawn.x + 5000, "player 1 really walked east")

	# A player who says they stand 500 pixels away from where they do.
	var cheat: Client = clients[1]
	cheat.lie = Vector2i(50000, 0)
	for t in 90:
		var packet := cheat.play(east)
		if packet != "":
			room.transport.deliver("1", "inp", packet)
		gateway.tick()
	var server_at: Vector2i = room.courtyard.fighter_of(1).pos
	var off: Vector2i = server_at - cheat.me.pos
	_check(room.courtyard.corrections > 0, "a made up position is corrected")
	_check(absi(off.x) + absi(off.y) <= 2 * WorldLink.SNAP_UNITS / 10, "and the server's fighter did not follow the lie (off by %d units)" % (absi(off.x) + absi(off.y)))
	_check(room.link.remotes[1].pos == server_at and room.link.remotes[1].diverged, "the room still has the server's position, marked as off")
	_check(room.link.remotes[1].entry.split(",")[2].to_int() == server_at.x, "and shows the others the server's position")
	_check(not room.link.remotes[2].diverged, "the other player is not marked")

	# In the pen the report is taken as it is (the dummy there is the client's own).
	var pen: Rect2i = LAYOUT.pen
	var inside := (pen.position + Vector2i(40, 40)) * CombatSim.UNITS_PER_PX
	var other := (pen.end - Vector2i(40, 40)) * CombatSim.UNITS_PER_PX
	var corrected := room.courtyard.corrections
	room.courtyard.fighter_of(2).pos = inside
	room.link.remotes[2].next_frame = 0
	room.link.remotes[2].applied = 7
	room.link.remotes[2].checks[7] = Vector3i(other.x, other.y, 0)
	room.courtyard._reconcile(2, room.courtyard.fighter_of(2))
	_check(room.courtyard.corrections == corrected and room.courtyard.fighter_of(2).pos == other and not room.link.remotes[2].diverged,
			"in the pen a far report is taken, not corrected")

	# A door: allowed on a spot, ignored anywhere else.
	var door := Rect2i()
	for spot in LAYOUT.spots():
		if spot.id == &"dungeon":
			door = spot.area
	var f2 := room.courtyard.fighter_of(2)
	var nowhere := Vector2i(-1, -1)
	for x in range(LAYOUT.bounds.position.x + 20, LAYOUT.bounds.end.x - 20, 40):
		for y in range(LAYOUT.bounds.position.y + 20, LAYOUT.bounds.end.y - 20, 40):
			if nowhere.x < 0 and Courtyard.spot_at(Vector2i(x, y)).is_empty() and not LAYOUT.in_pen(Vector2i(x, y)) and not LAYOUT.in_hall(Vector2i(x, y)):
				nowhere = Vector2i(x, y)
	f2.pos = nowhere * CombatSim.UNITS_PER_PX
	room.transport.deliver("2", "ctl", "T|hall")
	_check(f2.pos == nowhere * CombatSim.UNITS_PER_PX, "a teleport from open ground is ignored")
	f2.pos = door.get_center() * CombatSim.UNITS_PER_PX
	room.transport.deliver("2", "ctl", "T|nowhere")
	_check(f2.pos == door.get_center() * CombatSim.UNITS_PER_PX, "so is a spot that doesn't exist")
	room.transport.deliver("2", "ctl", "T|hall")
	_check(f2.pos == LAYOUT.hall_arrival * CombatSim.UNITS_PER_PX and room.link.remotes[2].pos == f2.pos, "from the Dungeon door the player is put in the hall")
	corrected = room.courtyard.corrections
	room.link.remotes[2].next_frame = 0
	room.link.remotes[2].applied = 9
	room.link.remotes[2].checks[9] = Vector3i(door.get_center().x * 100, door.get_center().y * 100, 0)
	room.courtyard._reconcile(2, f2)
	_check(room.courtyard.corrections == corrected and not room.link.remotes[2].diverged, "and reports from before it are not held against them")

	# The player's own side takes the correction.
	var guest := WorldLink.new(HubTransport.new(), false, sheets[1], rules)
	guest.my_id = 1
	guest._pos_log[40] = Vector2i(1000, 2000)
	guest._guest_gets("ctl", "C|40|1500|2100|3")
	var fix: Variant = guest.take_own_correction()
	_check(fix != null and fix.pos == Vector2i(1500, 2100) and fix.was == Vector2i(1000, 2000) and fix.facing == 3, "the player's link reads the server's correction")
	_check(guest.take_own_correction() == null, "once")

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

	if _failures.is_empty():
		print("test_server_courtyard: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
