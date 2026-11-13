extends Node
## Checks that this build can open a direct link (`WebRtcPeerLink`, docs/design/online.md,
## "Direct links"): two links in one process trade their opening texts and a packet
## each way. Prints "direct_link_probe: ok" or what failed, and quits on desktop.
## Run: godot --headless --path . res://tools/direct_link_probe.tscn
## (in a browser: export with this scene as the main scene and read the console).

const TIMEOUT_SECONDS := 15.0

var _a: WebRtcPeerLink
var _b: WebRtcPeerLink
var _got_a := ""
var _got_b := ""
var _sent := false
var _time := 0.0
var _done := false


func _ready() -> void:
	WebRtcPeerLink.allow_headless = true
	if not WebRtcPeerLink.supported():
		_finish("not supported in this build (no WebRTC)")
		return
	_a = WebRtcPeerLink.new()
	_b = WebRtcPeerLink.new()
	_a.signal_out.connect(func(text: String): _b.take_signal(text))
	_b.signal_out.connect(func(text: String): _a.take_signal(text))
	_a.message.connect(func(text: String): _got_a = text)
	_b.message.connect(func(text: String): _got_b = text)
	_b.start(false)
	_a.start(true)


func _process(delta: float) -> void:
	if _done or _a == null:
		return
	_time += delta
	_a.poll()
	_b.poll()
	if _a.is_open() and _b.is_open():
		# Unordered and never resent: say it again until both heard.
		_a.send("Q|from a")
		_b.send("Q|from b")
		_sent = true
	if _got_a == "Q|from b" and _got_b == "Q|from a":
		_finish("ok (%.1f s)" % _time)
	elif _time > TIMEOUT_SECONDS or _a.is_dead() or _b.is_dead():
		_finish("FAILED: open %s/%s dead %s/%s sent %s got '%s' '%s'" % [_a.is_open(), _b.is_open(), _a.is_dead(), _b.is_dead(), _sent, _got_a, _got_b])


func _finish(text: String) -> void:
	_done = true
	print("direct_link_probe: " + text)
	if _a:
		_a.close()
		_b.close()
	if not OS.has_feature("web"):
		get_tree().quit(0 if text.begins_with("ok") else 1)
