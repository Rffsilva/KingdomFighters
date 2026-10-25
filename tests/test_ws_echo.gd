extends SceneTree
## Headless test for the dedicated server's WebSocket layer (WsServer): a client
## connects, sends texts and gets each back; a second client is told apart;
## the server hears the client leave. Run with:
##   godot --headless --path . --script res://tests/test_ws_echo.gd

const COUNT := 100
const TIMEOUT_MSEC := 10000

var _server := WsServer.new()
var _a := WebSocketPeer.new()
var _b := WebSocketPeer.new()
var _connected: Array[int] = []
var _closed: Array[int] = []
var _got_a: Array[String] = []
var _got_b: Array[String] = []
var _sent := 0
var _started := 0
var _failures: Array[String] = []
var _closing := false


func _initialize() -> void:
	_started = Time.get_ticks_msec()
	if _server.listen(0, "127.0.0.1") != OK:
		_fail("the server could not listen")
		quit(1)
		return
	_server.message.connect(func(id: int, text: String): _server.send(id, text))
	_server.client_connected.connect(func(id: int): _connected.append(id))
	_server.client_closed.connect(func(id: int): _closed.append(id))
	_a.connect_to_url("ws://127.0.0.1:%d" % _server.port())
	_b.connect_to_url("ws://127.0.0.1:%d" % _server.port())


func _process(_delta: float) -> bool:
	_server.poll()
	_a.poll()
	_b.poll()
	if Time.get_ticks_msec() - _started > TIMEOUT_MSEC:
		_fail("timed out: sent %d, A got %d, B got %d" % [_sent, _got_a.size(), _got_b.size()])
		return _finish()
	if _a.get_ready_state() == WebSocketPeer.STATE_OPEN and _b.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if _sent < COUNT:
			_a.send_text("a%d" % _sent)
			_b.send_text("b%d" % _sent)
			_sent += 1
		while _a.get_available_packet_count() > 0:
			_got_a.append(_a.get_packet().get_string_from_utf8())
		while _b.get_available_packet_count() > 0:
			_got_b.append(_b.get_packet().get_string_from_utf8())
		if _got_a.size() == COUNT and _got_b.size() == COUNT and not _closing:
			_closing = true
			_a.close()
	if _closing and _closed.size() == 1:
		_b.close()
	if _closing and _closed.size() == 2:
		return _finish()
	return false


func _finish() -> bool:
	_check(_connected.size() == 2 and _connected[0] != _connected[1], "two clients with their own ids")
	var expect_a: Array[String] = []
	var expect_b: Array[String] = []
	for i in COUNT:
		expect_a.append("a%d" % i)
		expect_b.append("b%d" % i)
	_check(_got_a == expect_a, "client A gets its own texts back, in order")
	_check(_got_b == expect_b, "client B gets its own texts back, in order")
	_check(_closed.size() == 2, "the server hears both clients leave")
	_server.close()
	if _failures.is_empty():
		print("test_ws_echo: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail(what)


func _fail(what: String) -> void:
	_failures.append(what)
