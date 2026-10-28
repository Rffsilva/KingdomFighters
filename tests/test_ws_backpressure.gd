extends SceneTree
## Headless test for the server's WebSocket backpressure: a client that never
## reads falls behind, and `send_lossy` then drops messages instead of queueing
## them for ever, while `send` still queues. Run with:
##   godot --headless --path . --script res://tests/test_ws_backpressure.gd

var _failures: Array[String] = []


func _initialize() -> void:
	var server := WsServer.new()
	if server.listen(0, "127.0.0.1") != OK:
		print("test_ws_backpressure: FAILED: cannot listen")
		quit(1)
		return
	var ids: Array[int] = []
	server.client_connected.connect(func(id: int): ids.append(id))
	var client := WebSocketPeer.new()
	client.connect_to_url("ws://127.0.0.1:%d" % server.port())
	var deadline := Time.get_ticks_msec() + 5000
	while ids.is_empty() and Time.get_ticks_msec() < deadline:
		server.poll()
		client.poll()
		OS.delay_msec(5)
	_check(not ids.is_empty(), "the client connected")
	if ids.is_empty():
		_finish(server)
		return
	# The client stops polling: nothing it is sent is ever read.
	var chunk := "x".repeat(16384)
	for i in 2000:
		server.send_lossy(ids[0], chunk)
		server.poll()
	_check(server.dropped > 0, "a client that is behind loses lossy messages (dropped %d)" % server.dropped)
	var before := server.dropped
	server.send(ids[0], "kept")
	_check(server.dropped == before, "send never drops")
	_finish(server)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _finish(server: WsServer) -> void:
	server.close()
	if _failures.is_empty():
		print("test_ws_backpressure: all passed")
		quit(0)
	else:
		for f in _failures:
			print("test_ws_backpressure: FAILED: " + f)
		quit(1)
