class_name WsServer
extends RefCounted
## A WebSocket server for the dedicated game server: accepts browser and
## desktop clients on a TCP port, gives each an id and passes on their text
## messages. TLS is left to the proxy in front (Fly.io, Caddy), so clients
## open wss:// and this speaks plain ws:// behind it. Call `poll()` every
## frame. Like HubTransport it only deals in text, so the protocol on top
## (WorldLink) doesn't care which one carries it.

## A client connected; `id` is how to address it.
signal client_connected(id: int)
## A client went away.
signal client_closed(id: int)
## A text from client `id`.
signal message(id: int, text: String)

## Seconds between the pings that keep an idle connection open behind the
## proxy (the browser answers them by itself).
const PING_SECONDS := 20.0
## Bytes a client may have waiting to be sent before `send_lossy` drops the
## message (a slow tab would otherwise fall further and further behind, its
## lag growing the longer a session runs) and the size of each side's buffer.
const LOSSY_LIMIT := 16 * 1024
const BUFFER_BYTES := 512 * 1024
const MAX_QUEUED := 4096

var _tcp := TCPServer.new()
var _clients := {}
var _next_id := 1
## Messages `send_lossy` dropped.
var dropped := 0


## Starts listening; returns OK or the engine's error.
func listen(port: int, bind_address := "*") -> Error:
	return _tcp.listen(port, bind_address)


func port() -> int:
	return _tcp.get_local_port()


func client_count() -> int:
	return _clients.size()


func send(id: int, text: String) -> void:
	if _clients.has(id) and _clients[id].peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_clients[id].peer.send_text(text)


## Like `send`, but drops the message when the client is already behind: for
## messages that are sent again every tick anyway (the games' inputs), where a
## fresh one is worth more than a queue of old ones.
func send_lossy(id: int, text: String) -> void:
	if _clients.has(id) and _clients[id].peer.get_current_outbound_buffered_amount() > LOSSY_LIMIT:
		dropped += 1
		return
	send(id, text)


## Pushes the messages sent this tick out to the sockets now, not at the next
## `poll`.
func flush() -> void:
	for c in _clients.values():
		if c.open:
			c.peer.poll()


## The address client `id` connected from ("" when unknown); behind a proxy it
## is the proxy's.
func address_of(id: int) -> String:
	return _clients[id].peer.get_connected_host() if _clients.has(id) else ""


func kick(id: int) -> void:
	if _clients.has(id):
		_clients[id].peer.close(1000, "kicked")


func poll() -> void:
	while _tcp.is_connection_available():
		var peer := WebSocketPeer.new()
		var stream := _tcp.take_connection()
		# Small messages go out at once: Nagle's delay would hold them back
		# for a slower client's acknowledgement.
		stream.set_no_delay(true)
		peer.outbound_buffer_size = BUFFER_BYTES
		peer.inbound_buffer_size = BUFFER_BYTES
		peer.max_queued_packets = MAX_QUEUED
		peer.accept_stream(stream)
		peer.heartbeat_interval = PING_SECONDS
		_clients[_next_id] = {"peer": peer, "open": false}
		_next_id += 1
	for id in _clients.keys():
		var c: Dictionary = _clients[id]
		var peer: WebSocketPeer = c.peer
		peer.poll()
		match peer.get_ready_state():
			WebSocketPeer.STATE_OPEN:
				if not c.open:
					c.open = true
					client_connected.emit(id)
				while peer.get_available_packet_count() > 0:
					message.emit(id, peer.get_packet().get_string_from_utf8())
			WebSocketPeer.STATE_CLOSED:
				if c.open:
					client_closed.emit(id)
				_clients.erase(id)


func close() -> void:
	for c in _clients.values():
		c.peer.close(1001, "server stopping")
	_clients.clear()
	_tcp.stop()
