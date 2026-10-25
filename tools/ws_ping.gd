extends SceneTree
## Measures the round trip to an echo server (scripts/server/server_main.gd,
## mode=echo): sends a numbered text every 100 ms and times the answer. Use it
## against a hosted server to check latency from where the players are:
##   godot --headless --path . --script res://tools/ws_ping.gd -- url=ws://127.0.0.1:8080 count=50

var _ws := WebSocketPeer.new()
var _url := "ws://127.0.0.1:8080"
var _count := 50
var _sent := 0
var _times: Array[int] = []
var _last_send := 0
var _stamp := {}
var _started := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=", true, 1)
		if kv[0] == "url":
			_url = kv[1]
		elif kv[0] == "count":
			_count = int(kv[1])
	_started = Time.get_ticks_msec()
	var err := _ws.connect_to_url(_url)
	if err != OK:
		printerr("cannot connect to %s: %s" % [_url, error_string(err)])
		quit(1)


func _process(_delta: float) -> bool:
	_ws.poll()
	var now := Time.get_ticks_usec()
	if Time.get_ticks_msec() - _started > 20000:
		printerr("timed out (state %d)" % _ws.get_ready_state())
		quit(1)
		return true
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if _sent < _count and now - _last_send > 100000:
			_stamp[_sent] = now
			_ws.send_text(str(_sent))
			_sent += 1
			_last_send = now
		while _ws.get_available_packet_count() > 0:
			var n := int(_ws.get_packet().get_string_from_utf8())
			_times.append(now - _stamp[n])
		if _times.size() == _count:
			_times.sort()
			print("%s: %d round trips, median %.2f ms, p95 %.2f ms, worst %.2f ms" % [
				_url, _count, _times[_count / 2] / 1000.0, _times[int(_count * 0.95)] / 1000.0, _times[-1] / 1000.0])
			quit(0)
			return true
	elif _ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		printerr("connection closed")
		quit(1)
		return true
	return false
