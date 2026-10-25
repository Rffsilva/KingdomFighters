class_name Gateway
extends RefCounted
## The game server's front door (docs/design/server.md, phase 1): accepts the
## clients' WebSockets (WsServer), lets each one create a room or join one by
## its code ("G|CREATE", "G|JOIN|CODE"; answered "G|OK|CODE" or "G|ERR|why"),
## and then passes its texts to that room's WorldLink, which plays the host
## with no player of its own. After the first answer a text is "c" (the
## reliable channel) or "i" (the unordered one) followed by the message, the
## same as WsHubTransport.
##
## With a `ServerState` (accounts) the front door asks for more: a client
## first asks about its account and Kingdoms ("S|" and a JSON request, answered
## "S|" and a JSON reply, see ServerState) and enters a Kingdom's room with
## {"op": "enter", "token": ..., "kingdom": CODE}; only its members get in, and
## a kick or a deleted Kingdom drops the player from the room. Without one
## (tests, local play) anyone may create or join a room by its code.
##
## Dungeon runs (docs/design/server.md): a client in a Kingdom's room says which
## of its account's characters it plays ("R|SLOT|n") and the Gatekeeper's
## choice ("R|GO|json", the dungeon, its level and the monsters'); the server
## takes everyone standing in the gate hall into a `DungeonRoom` (their
## characters read from their accounts' vaults), which talks to them with "R|"
## texts until they go back to the courtyard.
##
## Call `poll()` every frame and `tick()` once per physics tick (60 a second).

## Rooms the server holds at once.
const MAX_ROOMS := 100
## Ticks an empty room is kept before it closes (30 seconds).
const EMPTY_ROOM_TICKS := 1800
## Ticks a connection may stay without asking for a room (10 seconds).
const GREETING_TICKS := 600
## Ticks a refused connection is kept open, so its answer gets through.
const REFUSAL_TICKS := 6
## Requests one connection may make before it enters a room.
const MAX_REQUESTS := 20
## Dungeon runs the server plays at once.
const MAX_DUNGEONS := 20
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

signal room_opened(code: String)
signal room_closed(code: String)


## What a room's WorldLink talks through: texts to a client go out over the
## gateway's WebSocket, and what clients send comes in through `deliver`.
class RoomTransport:
	extends HubTransport
	var gateway: Gateway

	func is_supported() -> bool:
		return true

	func send(peer: String, channel: String, text: String) -> void:
		gateway._send_to(int(peer), channel, text)

	func kick(peer: String) -> void:
		gateway.ws.kick(int(peer))

	func close() -> void:
		pass

	func deliver(peer: String, channel: String, text: String) -> void:
		message.emit(peer, channel, text)


class Room:
	extends RefCounted
	var code: String
	var transport: RoomTransport
	var link: WorldLink
	var empty_ticks := 0
	## A Kingdom's room (its code is the Kingdom's), else an anonymous one.
	var kingdom := false


var ws := WsServer.new()
var rooms := {}
var stat_rules: StatRules
## Accounts and Kingdoms; null for anonymous rooms.
var state: ServerState
## Where a newcomer appears in the courtyard (sim units).
var spawn := Vector2i.ZERO
## The gate hall in pixels: where the party for a descent stands.
var hall := Rect2i()

## Client id -> the room it is in, or null before its first message.
var _clients := {}
var _waiting := {}
var _requests := {}
## Client id -> the account it entered a room as.
var _account_of := {}
## Refused client id -> ticks left before it is dropped.
var _refused := {}
## Client id -> the character slot it says it plays.
var _slot_of := {}
## Client id -> the dungeon run it is in; and the runs.
var _dungeons := {}
var _runs: Array[DungeonRoom] = []


func _init(rules: StatRules, spawn_point := Vector2i.ZERO, accounts: ServerState = null, hall_rect := Rect2i()) -> void:
	stat_rules = rules
	spawn = spawn_point
	hall = hall_rect
	state = accounts
	if state:
		state.is_online = _is_online
		state.membership_ended.connect(_membership_ended)
		state.account_disabled.connect(_account_disabled)
	ws.client_connected.connect(_on_connected)
	ws.client_closed.connect(_on_closed)
	ws.message.connect(_on_message)


func listen(port: int, bind_address := "*") -> Error:
	return ws.listen(port, bind_address)


func poll() -> void:
	ws.poll()


func tick() -> void:
	for run in _runs.duplicate():
		run.tick()
	for code in rooms.keys():
		var room: Room = rooms[code]
		room.link.tick_room()
		if room.link.count() == 0:
			room.empty_ticks += 1
			if room.empty_ticks > EMPTY_ROOM_TICKS:
				_close_room(room)
		else:
			room.empty_ticks = 0
	for id in _refused.keys():
		_refused[id] -= 1
		if _refused[id] <= 0:
			_refused.erase(id)
			ws.kick(id)
	for id in _waiting.keys():
		_waiting[id] += 1
		if _waiting[id] > GREETING_TICKS:
			_waiting.erase(id)
			ws.kick(id)


func players() -> int:
	var n := 0
	for room in rooms.values():
		n += room.link.count()
	return n


func close() -> void:
	for run in _runs.duplicate():
		run.close()
	for room in rooms.values().duplicate():
		_close_room(room)
	ws.close()


func _on_connected(id: int) -> void:
	_clients[id] = null
	_waiting[id] = 0
	_requests[id] = 0


func _on_closed(id: int) -> void:
	_waiting.erase(id)
	_refused.erase(id)
	_requests.erase(id)
	_account_of.erase(id)
	_slot_of.erase(id)
	if _dungeons.has(id):
		var run: DungeonRoom = _dungeons[id]
		_dungeons.erase(id)
		run.disconnected(id)
	var room: Room = _clients.get(id)
	_clients.erase(id)
	if room != null and rooms.has(room.code):
		room.transport.peer_left.emit(str(id))


func _on_message(id: int, text: String) -> void:
	if not _clients.has(id):
		return
	var room: Room = _clients[id]
	if text.begins_with("R|"):
		_run_text(id, text.substr(2))
		return
	if room != null:
		if text.length() > 1:
			room.transport.deliver(str(id), "ctl" if text[0] == "c" else "inp", text.substr(1))
		return
	if text.begins_with("S|"):
		_request(id, text.substr(2))
		return
	var parts := text.split("|", true, 2)
	if parts[0] != "G" or parts.size() < 2:
		return
	if state != null:
		_refuse(id, "Sign in to enter a Kingdom.")
		return
	match parts[1]:
		"CREATE":
			if rooms.size() >= MAX_ROOMS:
				_refuse(id, "The game server is full. Try again later.")
			else:
				_enter(id, _open_room())
		"JOIN":
			var code := NetTransport.clean_code(parts[2] if parts.size() > 2 else "")
			if rooms.has(code):
				_enter(id, rooms[code])
			else:
				_refuse(id, "No server with that code.")


## An "R|" text: during a run it is the run's, else the courtyard's lobby
## talk about dungeons.
func _run_text(id: int, text: String) -> void:
	if _dungeons.has(id):
		_dungeons[id].handle(id, text)
		return
	var parts := text.split("|", true, 1)
	match parts[0]:
		"SLOT":
			if parts.size() > 1 and _account_of.has(id):
				_slot_of[id] = int(parts[1])
		"GO":
			_descend(id, parts[1] if parts.size() > 1 else "")


## The Gatekeeper's request: a run for everyone in the gate hall whose
## character the vault holds.
func _descend(id: int, json: String) -> void:
	var room: Room = _clients.get(id)
	var parsed := JSON.new()
	if state == null or room == null or not room.kingdom or parsed.parse(json) != OK or not parsed.data is Dictionary:
		return
	var ask: Dictionary = parsed.data
	var theme_index := int(ask.get("theme", 0))
	if _runs.size() >= MAX_DUNGEONS:
		ws.send(id, "R|NO|The game server is running as many dungeons as it can. Try again soon.")
		return
	if theme_index < 0 or theme_index >= DungeonRun.THEMES.size():
		return
	var party: Array[Dictionary] = []
	var at_hall := _in_hall(room, id)
	if not at_hall or not _slot_of.has(id):
		ws.send(id, "R|NO|Stand in the gate hall to go down.")
		return
	var ids := [id]
	for other in _clients.keys():
		if other != id and _clients[other] == room and _in_hall(room, other):
			ids.append(other)
	var members: Array[Dictionary] = []
	for cid in ids:
		if party.size() >= DungeonRun.MAX_PARTY:
			break
		var account: int = _account_of.get(cid, 0)
		var sheet := state.character_of(account, int(_slot_of.get(cid, -1))) if account > 0 else null
		if sheet == null:
			if cid == id:
				ws.send(id, "R|NO|That character is not on your account.")
				return
			continue
		party.append({"client": cid, "account": account, "slot": _slot_of[cid], "sheet": sheet})
		members.append({"name": sheet.name, "level": sheet.level})
	var top := DungeonRun.max_level()
	var monsters := clampi(int(ask.get("monster_level", 0)), 0, top)
	var run := DungeonRun.new(DungeonRun.THEMES[theme_index], clampi(int(ask.get("level", 1)), 1, DungeonRun.THEMES[theme_index].levels.size()),
			DungeonRun.random_seed(), members, monsters)
	for cid in ids:
		if _clients.get(cid) == room and cid in party.map(func(p): return p.client):
			room.transport.peer_left.emit(str(cid))
			_clients[cid] = null
	var dungeon := DungeonRoom.new(state, run, party, func(client: int, text: String): ws.send(client, text))
	_runs.append(dungeon)
	for p in party:
		_dungeons[p.client] = dungeon
	dungeon.released.connect(_back_to_greeting)
	dungeon.finished.connect(func(): _runs.erase(dungeon))


## True when client `id` stands in the gate hall of `room`.
func _in_hall(room: Room, id: int) -> bool:
	var player := room.link.player_of(str(id))
	var remote: WorldLink.Remote = room.link.remotes.get(player)
	return remote != null and LAYOUT.in_hall(remote.pos / CombatSim.UNITS_PER_PX)


## A player is out of the run: back to where a client asks for a room.
func _back_to_greeting(id: int) -> void:
	_dungeons.erase(id)
	if _clients.has(id):
		_clients[id] = null
		_waiting[id] = 0
		_requests[id] = 0


## An account request before the room: "enter" is the gateway's, the rest is
## the ServerState's.
func _request(id: int, json: String) -> void:
	_requests[id] = _requests.get(id, 0) + 1
	if state == null or _requests[id] > MAX_REQUESTS:
		_refuse(id, "The game server does not take that.")
		return
	var parsed := JSON.new()
	if parsed.parse(json) != OK or not parsed.data is Dictionary:
		return
	var op: Dictionary = parsed.data
	if str(op.get("op", "")) == "enter":
		_enter_kingdom(id, op)
		return
	# Whatever the client wrote, `_from` is where the connection really is.
	op["_from"] = ws.address_of(id)
	state.handle(op, func(answer: Dictionary): ws.send(id, "S|" + JSON.stringify(answer)))


func _enter_kingdom(id: int, op: Dictionary) -> void:
	var account := state.accounts.account_for(str(op.get("token", "")), state.rules.session_days)
	var code := NetTransport.clean_code(str(op.get("kingdom", "")))
	if account.is_empty():
		_refuse(id, "Sign in again.")
	elif state.kingdoms.role_of(code, account.id) == "":
		_refuse(id, "You are not in that Kingdom.")
	elif not rooms.has(code) and rooms.size() >= MAX_ROOMS:
		_refuse(id, "The game server is full. Try again later.")
	else:
		# The same account twice (a refreshed page): the old connection goes.
		for other in _clients.keys():
			if other != id and _account_of.get(other) == account.id and _clients[other] != null \
					and _clients[other].code == code:
				ws.kick(other)
		_account_of[id] = account.id
		_enter(id, rooms[code] if rooms.has(code) else _open_room(code))


func _open_room(code := "") -> Room:
	var room := Room.new()
	room.kingdom = code != ""
	room.code = code if room.kingdom else NetTransport.random_code()
	while not room.kingdom and rooms.has(room.code):
		room.code = NetTransport.random_code()
	room.transport = RoomTransport.new()
	room.transport.gateway = self
	room.link = WorldLink.new(room.transport, true, null, stat_rules)
	room.link.spawn = spawn
	room.link.hall = hall
	rooms[room.code] = room
	room_opened.emit(room.code)
	return room


func _enter(id: int, room: Room) -> void:
	_waiting.erase(id)
	_clients[id] = room
	ws.send(id, "G|OK|" + room.code)
	room.transport.peer_joined.emit(str(id))


func _refuse(id: int, why: String) -> void:
	ws.send(id, "G|ERR|" + why)
	_waiting.erase(id)
	_clients.erase(id)
	_refused[id] = REFUSAL_TICKS


func _close_room(room: Room) -> void:
	for id in _clients.keys():
		if _clients[id] == room:
			_clients[id] = null
	room.link.close()
	rooms.erase(room.code)
	room_closed.emit(room.code)


func _is_online(account_id: int, kingdom: String) -> bool:
	for id in _account_of:
		if _account_of[id] == account_id and _clients.get(id) != null and _clients[id].code == kingdom:
			return true
	return false


## A member was removed from a Kingdom (account 0: the Kingdom is gone).
func _membership_ended(kingdom: String, account_id: int) -> void:
	for id in _clients.keys():
		var room: Room = _clients[id]
		if room != null and room.code == kingdom and (account_id == 0 or _account_of.get(id) == account_id):
			ws.kick(id)


func _account_disabled(account_id: int) -> void:
	for id in _account_of.keys():
		if _account_of[id] == account_id:
			ws.kick(id)


func _send_to(id: int, channel: String, text: String) -> void:
	ws.send(id, ("c" if channel == "ctl" else "i") + text)
