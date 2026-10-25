extends Node
## Entry point of the dedicated server (the "Linux Server" export preset swaps
## it in as the main scene, see project.godot). Arguments after `--`:
##   mode=echo   (default) a WebSocket server that sends every text back, to
##               check hosting, TLS and latency before the game runs on it
##   mode=bench  the sim load check (tools/server_bench.gd; more key=value
##               arguments go to it)
##   port=8080   where to listen
## Run: ./kf-server.x86_64 --headless -- mode=echo port=8080

var _server := WsServer.new()


func _ready() -> void:
	var mode := "echo"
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
	_server.poll()
