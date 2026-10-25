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
## Call `poll()` every frame and `tick()` once per physics tick (60 a second).

## Rooms the server holds at once.
const MAX_ROOMS := 100
## Ticks an empty room is kept before it closes (30 seconds).
const EMPTY_ROOM_TICKS := 1800
## Ticks a connection may stay without asking for a room (10 seconds).
const GREETING_TICKS := 600
## Ticks a refused connection is kept open, so its answer gets through.
const REFUSAL_TICKS := 6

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


var ws := WsServer.new()
var rooms := {}
var stat_rules: StatRules
## Where a newcomer appears in the courtyard (sim units).
var spawn := Vector2i.ZERO

## Client id -> the room it is in, or null before its first message.
var _clients := {}
var _waiting := {}
## Refused client id -> ticks left before it is dropped.
var _refused := {}


func _init(rules: StatRules, spawn_point := Vector2i.ZERO) -> void:
	stat_rules = rules
	spawn = spawn_point
	ws.client_connected.connect(_on_connected)
	ws.client_closed.connect(_on_closed)
	ws.message.connect(_on_message)


func listen(port: int, bind_address := "*") -> Error:
	return ws.listen(port, bind_address)


func poll() -> void:
	ws.poll()


func tick() -> void:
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
	for room in rooms.values().duplicate():
		_close_room(room)
	ws.close()


func _on_connected(id: int) -> void:
	_clients[id] = null
	_waiting[id] = 0


func _on_closed(id: int) -> void:
	_waiting.erase(id)
	_refused.erase(id)
	var room: Room = _clients.get(id)
	_clients.erase(id)
	if room != null and rooms.has(room.code):
		room.transport.peer_left.emit(str(id))


func _on_message(id: int, text: String) -> void:
	if not _clients.has(id):
		return
	var room: Room = _clients[id]
	if room != null:
		if text.length() > 1:
			room.transport.deliver(str(id), "ctl" if text[0] == "c" else "inp", text.substr(1))
		return
	var parts := text.split("|", true, 2)
	if parts[0] != "G" or parts.size() < 2:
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


func _open_room() -> Room:
	var room := Room.new()
	room.code = NetTransport.random_code()
	while rooms.has(room.code):
		room.code = NetTransport.random_code()
	room.transport = RoomTransport.new()
	room.transport.gateway = self
	room.link = WorldLink.new(room.transport, true, null, stat_rules)
	room.link.spawn = spawn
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


func _send_to(id: int, channel: String, text: String) -> void:
	ws.send(id, ("c" if channel == "ctl" else "i") + text)
