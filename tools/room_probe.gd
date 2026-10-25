extends SceneTree
## Checks a running game server end to end: creates a room, enters it as a
## player and joins it again with a second connection, then prints the room
## code and the time it took. Use it against the hosted server:
##   godot --headless --path . --script res://tools/room_probe.gd -- url=ws://127.0.0.1:8080

var _url := "ws://127.0.0.1:8080"
var _first: WsHubTransport
var _second: WsHubTransport
var _link_a: WorldLink
var _link_b: WorldLink
var _started := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("url="):
			_url = arg.substr(4)
	_started = Time.get_ticks_msec()
	_first = WsHubTransport.new(_url)
	_first.failed.connect(func(why: String): _stop("failed: " + why, 1))
	_first.connected.connect(func():
		_link_a = WorldLink.new(_first, false, _sheet("Probe A"), _rules())
		_second = WsHubTransport.new(_url)
		_second.failed.connect(func(why: String): _stop("second failed: " + why, 1))
		_second.connected.connect(func(): _link_b = WorldLink.new(_second, false, _sheet("Probe B"), _rules()))
		_second.join(_first.room_code))
	_first.host()


func _sheet(name: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	return c


func _rules() -> StatRules:
	var config: SimConfig = load("res://data/sim_config.tres")
	return config.stat_rules if config.stat_rules else StatRules.new()


func _process(_delta: float) -> bool:
	_first.poll()
	if _second:
		_second.poll()
	if _link_a and _link_b and _link_a.remotes.has(_link_b.my_id) and _link_b.remotes.has(_link_a.my_id):
		_stop("ok: room %s, two players see each other (%d ms)" % [_first.room_code, Time.get_ticks_msec() - _started], 0)
	elif Time.get_ticks_msec() - _started > 15000:
		_stop("timed out", 1)
	return false


func _stop(text: String, code: int) -> void:
	print(text)
	quit(code)
