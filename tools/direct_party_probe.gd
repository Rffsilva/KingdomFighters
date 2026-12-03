extends Node
## Plays a real co-op dungeon over direct links (docs/design/online.md, "Direct links"):
## this process joins a room on a running server, walks to the gate hall, and when the
## party is in it starts a descent and plays scripted inputs, printing every 5 seconds
## how many party packets came straight and how many through the server, and whether
## the games still agree. Run a server, then one host and one or more joiners:
##   godot --headless --path . res://scenes/server_main.tscn -- port=8099 accounts=0
##   godot --headless --path . res://tools/direct_party_probe.tscn -- role=host srv=ws://127.0.0.1:8099
##   godot --headless --path . res://tools/direct_party_probe.tscn -- role=join code=ABCD srv=ws://127.0.0.1:8099
## The netcode is PartyNet's (the owner's by default; `--net=rollback` after `--` picks PartySession).
## Options: party=2 (players the host waits for), seconds=60, direct=0 (no direct links),
## mute=10 (from that second of play this player's straight packets are lost on the way),
## heal=20 (the second they arrive again).
## In a browser: export with this scene as the main scene, pass the same as ?role=...&srv=...

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const U := CombatSim.UNITS_PER_PX

var _args := {}
var _transport: WsHubTransport
var _link: WorldLink
var _descent: OnlineDescent
var _tick := 0
var _asked := false
var _direct := 0
var _all := 0
var _play_ticks := 0
var _done := false


## A direct link whose packets can be lost on the way (`mute`), unknown to both ends.
class LossyLink extends WebRtcPeerLink:
	static var muted := false

	func send(text: String) -> void:
		if not muted:
			super(text)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			_args[kv[0]] = kv[1]
	if OS.has_feature("web"):
		for key in ["role", "srv", "code", "party", "seconds", "direct", "mute", "heal"]:
			var v = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s') || ''" % key)
			if str(v) != "":
				_args[key] = str(v)
	WebRtcPeerLink.allow_headless = true
	_transport = WsHubTransport.new(str(_args.get("srv", "ws://127.0.0.1:8099")))
	_transport.connected.connect(_on_connected)
	_transport.hosting.connect(func(code: String): _say("room " + code))
	_transport.failed.connect(func(why: String): _finish("FAILED: " + why))
	_transport.closed.connect(func(): _finish("FAILED: connection closed"))
	if str(_args.get("role", "host")) == "host":
		_transport.host()
	else:
		_transport.join(str(_args.get("code", "")))


func _say(text: String) -> void:
	print("direct_party_probe: " + text)


func _on_connected() -> void:
	if _link:
		return
	if _transport.room_code != "":
		_say("room " + _transport.room_code)
	var sheet := CharacterSheet.new()
	sheet.name = "Probe" + str(_args.get("role", "host"))
	sheet.level = 6
	sheet.archetype = &"barbarian"
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	_link = WorldLink.new(_transport, false, sheet, rules)
	_link.hall = LAYOUT.hall
	if str(_args.get("direct", "1")) != "0" and WebRtcPeerLink.supported():
		var mesh := PeerMesh.new(func() -> PeerLink: return LossyLink.new())
		mesh.packet.connect(func(_from: int, text: String):
			if text.begins_with("Q|") or text.begins_with("O|"):
				_direct += 1)
		_link.use_mesh(mesh)
	else:
		_say("no direct links in this run")
	_link.descent_refused.connect(func(reason: String):
		_say("refused: " + reason)
		_asked = false)
	_link.descent_started.connect(_on_started)
	_link.ended.connect(func(reason: String): _finish("FAILED: room ended: " + reason))


func _on_started(setup: Dictionary, ids: Array) -> void:
	_say("descent started, party %s, I am %d" % [ids, _link.my_id])
	_descent = OnlineDescent.new(_link, setup, ids)
	_link.descent_packet.connect(func(_packet: String): _all += 1)
	_link.owner_packet.connect(func(_from: int, _text: String): _all += 1)


func _physics_process(_delta: float) -> void:
	if _done:
		return
	_transport.poll()
	if _link == null:
		return
	_link.poll()
	_tick += 1
	if _descent == null:
		var spot := (LAYOUT.hall.get_center() + Vector2i(maxi(_link.my_id, 0) * 30, 0)) * U
		_link.tick(0, spot, 0)
		var party := int(_args.get("party", "2"))
		if str(_args.get("role", "host")) == "host" and not _asked and _link.count() >= party and _tick % 120 == 0:
			_asked = true
			_link.request_descent(0, 2, 6, 0, false)
		if _tick > 60 * 60:
			_finish("FAILED: no descent after a minute (players %d)" % _link.count())
		return
	_link.idle_tick()
	_descent.step(_scripted())
	_play_ticks += 1
	if _args.has("mute") and _play_ticks == int(_args.mute) * 60:
		LossyLink.muted = true
		_say("straight packets are lost from here")
	if _args.has("heal") and _play_ticks == int(_args.heal) * 60:
		LossyLink.muted = false
		_say("straight packets arrive again")
	if _play_ticks % 300 == 0:
		_say(_report())
	if _play_ticks >= int(_args.get("seconds", "60")) * 60:
		var ok := not _descent.desynced() and _descent.frame() > _play_ticks / 2 and _descent.ready
		_finish(("ok: " if ok else "FAILED: ") + _report())


## Walks a small square and swings now and then, differently for each player.
func _scripted() -> int:
	var phase := (_play_ticks / 45 + _link.my_id * 3) % 8
	var v := phase + 1
	if _play_ticks % 37 < 3:
		v |= 1 << NetInput.DIR_BITS
	return v


func _report() -> String:
	var healthy := 0
	if _link.mesh:
		for id in _link.mesh.peers():
			if _link.mesh.healthy(id):
				healthy += 1
	if _descent.owner != null:
		var o := _descent.owner
		var monsters_down := 0
		for i in range(o.seats, o.game.sim.fighters.size()):
			monsters_down += 1 if o.game.sim.fighters[i].status == FighterState.Status.KO else 0
		return "owner netcode tick %d host seat %d epoch %d datagrams in %d sent %d (%d bytes) events resent %d world applied %d kills %d monsters down %d packets %d straight %d links healthy %d" % [
			_play_ticks, o.host, o.epoch, _descent.owner_transport.received, o.datagrams_sent, o.bytes_sent, o.events_resent,
			o.world_applied, o.game.runner.kills, monsters_down, _all, _direct, healthy]
	var s := _descent.session
	return "tick %d frame %d desync %d rollbacks %d resimulated %d evened %d packets %d straight %d links healthy %d" % [
		_play_ticks, s.frame, s.desync_frame, s.rollbacks, s.frames_resimulated, s.evened, _all, _direct, healthy]


func _finish(text: String) -> void:
	if _done:
		return
	_done = true
	_say(text)
	if _link:
		_link.close()
	if not OS.has_feature("web"):
		get_tree().quit(0 if text.begins_with("ok") else 1)
