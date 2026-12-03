class_name OwnerFakeRoom
extends WorldLink
## A WorldLink for tests and the netcode probe that carries OwnerSession's datagrams (OwnerRoomTransport) to other
## OwnerFakeRooms through a pretend room: a delay in ticks, jitter and loss per sender, from a seeded generator.
## Between two rooms the worse of the two counts (a datagram goes up one link and down the other). `reliable` ones are
## never lost, only late (the room's ordered channel resends). Counts the text it sends (what the room's wire carries:
## the base64 text and the "o|to|" framing). The test or the probe calls `deliver()` once a tick after setting `now`.

var peers := {}
var delay := 2
var jitter := 0
var loss := 0
var rng := RandomNumberGenerator.new()
var inflight: Array = []
var now := 0
var sent := 0
var lost := 0
var bytes_sent := 0


func _init(id: int) -> void:
	super(HubTransport.new(), true, null, StatRules.new())
	my_id = id
	delving[id] = true


func send_owner_packet(to: int, text: String, reliable := false, _direct := true) -> void:
	sent += 1
	bytes_sent += text.length() + 6
	var other: OwnerFakeRoom = peers.get(to)
	if other == null:
		return
	var l := maxi(loss, other.loss)
	var d := maxi(delay, other.delay)
	var j := maxi(jitter, other.jitter)
	var extra := 0
	if l > 0 and rng.randi_range(0, 99) < l:
		if not reliable:
			lost += 1
			return
		extra = 3 * d
	other.inflight.append([now + d + extra + (rng.randi_range(0, j) if j > 0 else 0), my_id, text])


func deliver() -> void:
	var rest: Array = []
	for m in inflight:
		if m[0] <= now:
			owner_packet.emit(m[1], m[2])
		else:
			rest.append(m)
	inflight = rest
