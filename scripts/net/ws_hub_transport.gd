class_name WsHubTransport
extends HubTransport
## Online mode's rooms on the game server (docs/design/server.md): one
## WebSocket to the server, which hosts every room, so nobody's browser is the
## host. The player is always a guest of the room: `host()` asks the server
## for a new room (it answers with the code, `room_code`) and `join(code)`
## enters an existing one; both then emit `connected` and the WorldLink on top
## talks as a guest. A WebSocket is one ordered stream, so the two channels
## ("ctl", "inp") share it: a text goes out as "c" or "i" followed by the text.
## The server's address is the page's ?kf_server= (ws:// or wss://), see
## `ServerEndpoint`.

## What `failed` says when the server could not be reached at all.
const UNREACHABLE := "Could not reach the game server."

## The server's answer to host(): the new room's code, also set for join().
var room_code := ""

var _url: String
var _ws: WebSocketPeer
var _first := ""
var _open := false
var _in_room := false
var _started := 0
## A socket being closed: polled until the server has seen the goodbye.
var _dying: WebSocketPeer


func _init(url: String) -> void:
	_url = url


func is_supported() -> bool:
	return true


func host() -> void:
	_connect("G|CREATE")


func join(code: String) -> void:
	room_code = code
	_connect("G|JOIN|" + code)


## Enters a Kingdom's room as a signed-in account (`token` is the sign-in the
## account client gave); only its members get in.
func enter(kingdom: String, token: String) -> void:
	room_code = kingdom
	_connect("S|" + JSON.stringify({"op": "enter", "token": token, "kingdom": kingdom}))


func _connect(first: String) -> void:
	close()
	_first = first
	_ws = WebSocketPeer.new()
	_started = Time.get_ticks_msec()
	var err := _ws.connect_to_url(_url)
	if err != OK:
		_ws = null
		failed.emit(UNREACHABLE)


## Guest: to the host (`peer` is ignored).
func send(_peer: String, channel: String, text: String) -> void:
	if _ws and _in_room and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(("c" if channel == "ctl" else "i") + text)


func kick(_peer: String) -> void:
	pass


func poll() -> void:
	if _dying:
		_dying.poll()
		if _dying.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_dying = null
	if _ws == null:
		return
	_ws.poll()
	var state := _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _open:
		_open = true
		_ws.send_text(_first)
	# Read what arrived even when the server has closed since (a refusal is
	# its answer followed by the close).
	while _ws != null and _ws.get_available_packet_count() > 0:
		_receive(_ws.get_packet().get_string_from_utf8())
	if _ws == null:
		return
	match state:
		WebSocketPeer.STATE_CONNECTING:
			if Time.get_ticks_msec() - _started > 10000:
				_drop(UNREACHABLE)
		WebSocketPeer.STATE_CLOSED:
			var was_in := _in_room
			_ws = null
			_open = false
			_in_room = false
			if was_in:
				closed.emit()
			else:
				failed.emit(UNREACHABLE)


func _receive(text: String) -> void:
	if not _in_room:
		var parts := text.split("|", true, 2)
		if parts[0] != "G":
			return
		if parts.size() >= 3 and parts[1] == "OK":
			room_code = parts[2]
			_in_room = true
			connected.emit()
		else:
			_drop(parts[2] if parts.size() >= 3 else "The game server refused.")
		return
	if text.length() > 0:
		message.emit("", "ctl" if text[0] == "c" else "inp", text.substr(1))


func _drop(reason: String) -> void:
	close()
	failed.emit(reason)


func close() -> void:
	if _ws:
		_ws.close()
		_dying = _ws
	_ws = null
	_open = false
	_in_room = false


## The page address with the room (?world=CODE) and the same server.
func invite_link(code: String) -> String:
	if not OS.has_feature("web"):
		return ""
	return str(JavaScriptBridge.eval(
			"(function () { const q = new URLSearchParams(location.search); q.set('world', %s); return location.origin + location.pathname + '?' + q.toString(); })()"
			% JSON.stringify(code), true))
