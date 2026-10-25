extends Node
## Entry point of the dedicated server (the "Linux Server" export preset swaps
## it in as the main scene, see project.godot). Arguments after `--`:
##   mode=rooms  (default) the Online mode rooms (Gateway): clients create or
##               join a room by its code and the server plays the host
##   mode=echo   a WebSocket server that sends every text back, to check
##               hosting, TLS and latency
##   mode=bench  the sim load check (tools/server_bench.gd; more key=value
##               arguments go to it)
##   port=8080   where to listen
## Run: ./kf-server.x86_64 --headless -- port=8080

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

var _server := WsServer.new()
var _gateway: Gateway


func _ready() -> void:
	var mode := "rooms"
	var port := 8080
	for arg in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv[0] == "mode" and kv.size() > 1:
			mode = kv[1]
		elif kv[0] == "port" and kv.size() > 1:
			port = int(kv[1])
	if mode == "bench":
		add_child(preload("res://tools/server_bench.gd").new())
		return
	if mode == "rooms":
		var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
		_gateway = Gateway.new(rules, LAYOUT.spawn * CombatSim.UNITS_PER_PX)
		_gateway.room_opened.connect(func(code: String): print("room %s opened" % code))
		_gateway.room_closed.connect(func(code: String): print("room %s closed" % code))
		var gateway_error := _gateway.listen(port)
		if gateway_error != OK:
			printerr("cannot listen on port %d: %s" % [port, error_string(gateway_error)])
			get_tree().quit(1)
			return
		print("room server listening on port %d" % _gateway.ws.port())
		return
	var err := _server.listen(port)
	if err != OK:
		printerr("cannot listen on port %d: %s" % [port, error_string(err)])
		get_tree().quit(1)
		return
	_server.message.connect(func(id: int, text: String): _server.send(id, text))
	_server.client_connected.connect(func(id: int): print("client %d connected" % id))
	_server.client_closed.connect(func(id: int): print("client %d left" % id))
	print("echo server listening on port %d" % _server.port())


func _process(_delta: float) -> void:
	if _gateway:
		_gateway.poll()
	_server.poll()


## 60 times a second, like the sim.
func _physics_process(_delta: float) -> void:
	if _gateway:
		_gateway.tick()
