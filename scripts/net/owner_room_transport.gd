class_name OwnerRoomTransport
extends OwnerTransport
## OwnerSession's network in the game: the room's link (WorldLink). A datagram goes straight to the other player when
## their direct link (PeerMesh) is healthy, else through the room's host, the same road the rollback netcode's packets
## take. The link has two kinds of delivery and this uses both: `reliable` (the game as text for a newcomer, a goodbye)
## rides the room's ordered channel, in pieces when it is long; the rest rides the direct link or the room's unordered
## channel, never resent (OwnerSession resends its own events). Seats are the session's addresses, player ids the
## link's: `seat_ids` is the descent's own list (a seat that nobody sits in is -1), kept up by whoever owns it.

## Bytes of one piece of a reliable message (a text of about 8000 characters, as the game's state pieces).
const PIECE := 5500
## A datagram longer than this goes as a reliable message (a long world state): no direct link or unordered channel
## carries it safely.
const BIG := 12000

var link: WorldLink
var seat_ids: Array[int]
## While true nothing goes straight (a newcomer: the room's host must see its first datagram, WorldLink._relay_owner).
var via_room := false
## Datagrams and bytes that arrived, for the probe rows.
var received := 0
var received_bytes := 0

var _inbox: Array[Dictionary] = []
var _next_message := 1
## Sender id -> {message, count, parts: {index: bytes}}.
var _pieces := {}


func _init(world_link: WorldLink, seats: Array[int]) -> void:
	link = world_link
	seat_ids = seats
	link.owner_packet.connect(_on_packet)


func send(to: int, bytes: PackedByteArray, reliable := false) -> void:
	if to < 0 or to >= seat_ids.size() or seat_ids[to] < 0:
		return
	var id := seat_ids[to]
	if not reliable and bytes.size() <= BIG:
		link.send_owner_packet(id, "D" + Marshalls.raw_to_base64(bytes), false, not via_room)
		return
	var count := maxi(ceili(float(bytes.size()) / PIECE), 1)
	var message := _next_message
	_next_message += 1
	for k in count:
		var piece := bytes.slice(k * PIECE, mini((k + 1) * PIECE, bytes.size()))
		link.send_owner_packet(id, "C%d.%d.%d.%s" % [message, k, count, Marshalls.raw_to_base64(piece)], true)


func poll() -> Array[Dictionary]:
	var out := _inbox
	_inbox = []
	return out


func _on_packet(from_id: int, text: String) -> void:
	var seat := seat_ids.find(from_id)
	if seat < 0 or text.length() < 2:
		return
	if text[0] == "D":
		_deliver(seat, Marshalls.base64_to_raw(text.substr(1)))
	elif text[0] == "C":
		var f := text.substr(1).split(".", true, 3)
		if f.size() < 4:
			return
		var message := int(f[0])
		var count := int(f[2])
		var entry: Dictionary = _pieces.get(from_id, {})
		if entry.is_empty() or entry.message != message:
			entry = {"message": message, "count": count, "parts": {}}
			_pieces[from_id] = entry
		entry.parts[int(f[1])] = Marshalls.base64_to_raw(f[3])
		if entry.parts.size() >= count:
			var all := PackedByteArray()
			for k in count:
				all.append_array(entry.parts[k])
			_pieces.erase(from_id)
			_deliver(seat, all)


func _deliver(seat: int, bytes: PackedByteArray) -> void:
	received += 1
	received_bytes += bytes.size()
	_inbox.append({"from": seat, "bytes": bytes})
