extends Node
## Entry point of the dedicated server (the "Linux Server" export preset swaps
## it in as the main scene, see project.godot). Arguments after `--`:
##   mode=rooms  (default) the Kingdoms' rooms (Gateway): players sign in, list
##               their Kingdoms and enter one; the server plays the host
##   mode=echo   a WebSocket server that sends every text back, to check
##               hosting, TLS and latency
##   mode=bench  the sim load check (tools/server_bench.gd; more key=value
##               arguments go to it)
##   port=8080   where to listen
##   data=/data  where accounts and Kingdoms are saved (default: /data when
##               it exists, else user://server-data)
##   accounts=0  anonymous rooms by code, no accounts (tests, local play)
##   idle_exit=10  stop after this many minutes with nobody connected (the
##               hosted server: Fly starts it again on the next connection);
##               0 or left out: never
## Password reset mails go through Brevo when BREVO_API_KEY and MAIL_FROM (the
## verified sender address) are in the environment; without them players
## recover with their recovery key only. With no account yet the server
## prints a one-time bootstrap invite.
## Run: ./kf-server.x86_64 --headless -- port=8080

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const RULES: ServerRules = preload("res://data/server_rules.tres")
const PAGE := "https://rffsilva.github.io/KingdomFighters/"

var _server := WsServer.new()
var _gateway: Gateway
var _idle := IdleWatch.new(0)


func _ready() -> void:
	var mode := "rooms"
	var port := 8080
	var data_dir := "/data" if DirAccess.dir_exists_absolute("/data") else "user://server-data"
	var accounts := true
	for arg in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv.size() < 2:
			continue
		match kv[0]:
			"mode": mode = kv[1]
			"port": port = int(kv[1])
			"data": data_dir = kv[1]
			"accounts": accounts = kv[1] != "0"
			"idle_exit": _idle = IdleWatch.new(int(kv[1]))
	if mode == "bench":
		add_child(preload("res://tools/server_bench.gd").new())
		return
	if mode == "rooms":
		_start_rooms(port, data_dir, accounts)
		return
	var err := _server.listen(port)
	if err != OK:
		printerr("cannot listen on port %d: %s" % [port, error_string(err)])
		get_tree().quit(1)
		return
	_server.message.connect(func(id: int, text: String): _server.send(id, text))
	_server.client_connected.connect(func(id: int): _log("client %d connected" % id))
	_server.client_closed.connect(func(id: int): _log("client %d left" % id))
	_log("echo server listening on port %d" % _server.port())


func _start_rooms(port: int, data_dir: String, accounts: bool) -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var state: ServerState = null
	if accounts:
		state = ServerState.new(SaveStore.new(data_dir), RULES)
		var key := OS.get_environment("BREVO_API_KEY")
		var sender := OS.get_environment("MAIL_FROM")
		var mail := BrevoMailer.new(self, key, sender, OS.get_environment("MAIL_FROM_NAME") if OS.get_environment("MAIL_FROM_NAME") != "" else "Kingdom Fighters")
		if mail.enabled():
			state.mailer = mail
			_log("password reset mail is on (from %s)" % sender)
		else:
			_log("password reset mail is off (BREVO_API_KEY and MAIL_FROM not set): players use their recovery key")
		var bootstrap := state.ensure_bootstrap()
		if bootstrap != "":
			_log("No accounts yet. Bootstrap access link (one use): %s" % bootstrap_link(bootstrap))
		_log("saving accounts and Kingdoms in %s" % data_dir)
	_gateway = Gateway.new(rules, LAYOUT.spawn * CombatSim.UNITS_PER_PX, state, LAYOUT.hall, LAYOUT.yard_rect(LAYOUT.arena_door_x), LAYOUT.open_world_spot)
	_gateway.siege_yard = LAYOUT.marshal_yard()
	_gateway.map_yard = preload("res://data/kingdom/throne_room.tres").map_yard()
	_gateway.room_opened.connect(func(code: String): _log("room %s opened" % code))
	_gateway.room_closed.connect(func(code: String): _log("room %s closed" % code))
	var gateway_error := _gateway.listen(port)
	if gateway_error != OK:
		printerr("cannot listen on port %d: %s" % [port, error_string(gateway_error)])
		get_tree().quit(1)
		return
	_log("room server listening on port %d" % _gateway.ws.port())


## The link that makes the first account: the game's page, told where this
## server is (Fly sets FLY_APP_NAME) until the game knows its address itself.
func bootstrap_link(token: String) -> String:
	var app := OS.get_environment("FLY_APP_NAME")
	var server := "?kf_server=wss://%s.fly.dev&" % app if app != "" else "?"
	return "%s%saccess=%s" % [PAGE, server, token]


## The server's messages go to stderr: a release export doesn't flush stdout
## when it is a pipe (Fly's log), so print() lines never showed up there.
func _log(text: String) -> void:
	printerr(text)


## A release or a stop (SIGINT, SIGTERM): the rooms close first, so every
## referee keeps its dungeon and opens the chests of players who were cut off.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _gateway:
		_gateway.close()
		_gateway = null


func _process(_delta: float) -> void:
	if _gateway:
		_gateway.poll()
	_server.poll()


## 60 times a second, like the sim.
func _physics_process(_delta: float) -> void:
	if _gateway:
		_gateway.tick()
		if _idle.tick(_gateway.connections()):
			_log("nobody connected for %d minutes: stopping until the next connection" % _idle.minutes)
			_gateway.close()
			_gateway = null
			get_tree().quit(0)
