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
## The hosted server stops when nobody is connected and starts on the next
## connection, which can take longer than the host's proxy waits: a connection
## that fails before it opens is tried again every `RETRY_MSEC` for up to
## `wake_msec` (0: a failed connection is final, as tests of a dead server want).
static var wake_msec := 30000
const RETRY_MSEC := 2000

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
			"started": Time.get_ticks_msec(), "first": Time.get_ticks_msec(), "retry_at": -1})


func poll() -> void:
	for p in _pending.duplicate():
		var ws: WebSocketPeer = p.ws
		if int(p.retry_at) >= 0:
			# Waiting to try a server that may be starting.
			if Time.get_ticks_msec() < int(p.retry_at):
				continue
			p.retry_at = -1
			p.started = Time.get_ticks_msec()
			ws = WebSocketPeer.new()
			p.ws = ws
			if ws.connect_to_url(url) != OK:
				_finish(p, {"ok": false, "error": "unreachable"})
				continue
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
			if not p.sent and Time.get_ticks_msec() - int(p.first) + RETRY_MSEC < wake_msec:
				ws.close()
				p.retry_at = Time.get_ticks_msec() + RETRY_MSEC
			else:
				_finish(p, {"ok": false, "error": "unreachable"})


func _finish(p: Dictionary, answer: Dictionary) -> void:
	_pending.erase(p)
	p.ws.close()
	p.done.call(answer)
