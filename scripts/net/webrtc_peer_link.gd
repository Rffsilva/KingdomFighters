class_name WebRtcPeerLink
extends PeerLink
## A direct link over a WebRTC data channel (Godot's `WebRTCPeerConnection`: built
## into the web build; on desktop it comes from the webrtc-native add-on, `addons/webrtc/`).
## The channel is unordered and never resends, like the "inp" channel: the netcode
## repeats what matters. Signals are "o|" + offer, "a|" + answer and
## "i|media|index|candidate", each part base64 so the room can carry them in its
## own text format.

## The servers that tell a player its public address (STUN). No relay (TURN): a
## pair that can't reach each other plays through the room's host as before.
static var ice_servers: Array = [{"urls": ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"]}]
const CHANNEL_ID := 1
## Set by a tool that opens real links in a headless run (`tools/direct_link_probe.gd`).
static var allow_headless := false

var _pc: WebRTCPeerConnection
var _channel: WebRTCDataChannel
var _dead := false


## Whether this build can open direct links at all, and they are not turned off
## (`?kf_direct=0` on the page, `--direct=0` on the command line).
static func supported() -> bool:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_direct') || '')", true)) != "0"
	if OS.get_cmdline_args().has("--direct=0"):
		return false
	# A headless run (the tests, the server) opens none, unless a tool asks (`allow_headless`).
	if DisplayServer.get_name() == "headless" and not allow_headless:
		return false
	return ClassDB.class_exists(&"WebRTCLibPeerConnection")


func start(offers: bool) -> void:
	_pc = WebRTCPeerConnection.new()
	if _pc.initialize({"iceServers": ice_servers}) != OK:
		_dead = true
		return
	_pc.session_description_created.connect(_on_description)
	_pc.ice_candidate_created.connect(_on_candidate)
	# Both ends make the same channel themselves, so neither waits for the other's.
	_channel = _pc.create_data_channel("kf", {"negotiated": true, "id": CHANNEL_ID, "ordered": false, "maxRetransmits": 0})
	if _channel == null:
		_dead = true
		return
	_channel.write_mode = WebRTCDataChannel.WRITE_MODE_TEXT
	if offers and _pc.create_offer() != OK:
		_dead = true


func take_signal(text: String) -> void:
	if _pc == null or _dead:
		return
	var parts := text.split("|")
	match parts[0]:
		"o", "a":
			if parts.size() == 2:
				_pc.set_remote_description("offer" if parts[0] == "o" else "answer", Marshalls.base64_to_utf8(parts[1]))
		"i":
			if parts.size() == 4:
				_pc.add_ice_candidate(Marshalls.base64_to_utf8(parts[1]), int(parts[2]), Marshalls.base64_to_utf8(parts[3]))


func _on_description(type: String, sdp: String) -> void:
	_pc.set_local_description(type, sdp)
	signal_out.emit(("o|" if type == "offer" else "a|") + Marshalls.utf8_to_base64(sdp))


func _on_candidate(media: String, index: int, candidate: String) -> void:
	signal_out.emit("i|%s|%d|%s" % [Marshalls.utf8_to_base64(media), index, Marshalls.utf8_to_base64(candidate)])


func is_open() -> bool:
	return _channel != null and _channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func is_dead() -> bool:
	if _dead or _pc == null:
		return true
	var state := _pc.get_connection_state()
	return state == WebRTCPeerConnection.STATE_FAILED or state == WebRTCPeerConnection.STATE_CLOSED


func send(text: String) -> void:
	if is_open():
		_channel.put_packet(text.to_utf8_buffer())


func poll() -> void:
	if _pc == null:
		return
	_pc.poll()
	while _channel != null and _channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN and _channel.get_available_packet_count() > 0:
		message.emit(_channel.get_packet().get_string_from_utf8())


func close() -> void:
	if _channel:
		_channel.close()
	if _pc:
		_pc.close()
	_channel = null
	_pc = null
	_dead = true
