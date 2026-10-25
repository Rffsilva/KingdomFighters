class_name AccountClient
extends RefCounted
## The client's side of the game server's accounts (ServerState): asks one
## thing and gets one answer. Each request opens its own WebSocket, sends
## "S|" and a JSON request, waits for the "S|" reply and closes, so there is
## no sign-in state on the connection: the account's token travels with each
## request. Call `poll()` every frame while requests are open.
##   client.request({"op": "kingdoms", "token": t}, func(answer): ...)
## The answer is a dictionary with "ok"; a failure to reach the server is
## {"ok": false, "error": "unreachable"}.

const TIMEOUT_MSEC := 10000

var url: String
var _pending: Array[Dictionary] = []


func _init(server_url: String) -> void:
	url = server_url


func busy() -> bool:
	return not _pending.is_empty()


func request(op: Dictionary, done: Callable) -> void:
	var ws := WebSocketPeer.new()
	if ws.connect_to_url(url) != OK:
		done.call({"ok": false, "error": "unreachable"})
		return
	_pending.append({"ws": ws, "text": "S|" + JSON.stringify(op), "sent": false, "done": done,
			"started": Time.get_ticks_msec()})


func poll() -> void:
	for p in _pending.duplicate():
		var ws: WebSocketPeer = p.ws
		ws.poll()
		var state := ws.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN and not p.sent:
			p.sent = true
			ws.send_text(p.text)
		var answer: Variant = null
		while ws.get_available_packet_count() > 0:
			var text := ws.get_packet().get_string_from_utf8()
			if text.begins_with("S|"):
				answer = JSON.parse_string(text.substr(2))
			elif text.begins_with("G|ERR|"):
				answer = {"ok": false, "error": "refused", "message": text.substr(6)}
		if answer is Dictionary:
			_finish(p, answer)
		elif state == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() - p.started > TIMEOUT_MSEC:
			_finish(p, {"ok": false, "error": "unreachable"})


func _finish(p: Dictionary, answer: Dictionary) -> void:
	_pending.erase(p)
	p.ws.close()
	p.done.call(answer)
