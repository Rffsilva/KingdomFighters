class_name WorldLink
extends RefCounted
## Online mode's side of the network: the people in a shared courtyard. The
## host runs the room and passes on what the others need (a star, so a guest
## never has to reach another guest). Nobody simulates anyone else's
## character for real: every player runs their own character on their own
## screen, and the others are replicas (FighterStats.replica) that press the
## buttons the player pressed, a few ticks late. Every packet also says where
## the player stood after those inputs, and the replica is eased onto it, so
## a lost packet or a crowd pushing never drifts far.
##
## Lobby (ctl, reliable): a guest says hello with its character (H|code); the
## host answers with the guest's id (W|id) and who is already there
## (J|id|x|y|facing|code), and tells the others about the newcomer. Leaving
## is L|id, a changed character U|id|code (U|code from a guest to the host).
## Walking (inp, unordered): every SEND_EVERY ticks a player sends its last
## WINDOW inputs, repeated until sure, with the frame of the first, then
## where it stood (P|start|x|y|facing|i:i:i); the host sends each guest a
## bundle of everybody else's latest (B|entry;entry, entry =
## id,start,x,y,facing,i:i:i). Positions are in sim units.

## A player who joined (not this one): read `remotes[id]`.
signal joined(id: int)
signal left(id: int)
## The character of a player changed (the chest).
signal updated(id: int)
## Guest: the host accepted this player, `my_id` is set.
signal welcomed
## The link is over: a message for the player.
signal ended(reason: String)

const MAX_PLAYERS := 8
## Ticks between packets (20 a second).
const SEND_EVERY := 3
## Inputs in a packet: a few packets' worth, so a lost one costs nothing.
const WINDOW := 9
## Inputs a replica waits for before it starts, and the most it holds; past
## that it skips ahead to the newest.
const JITTER_TICKS := 4
const MAX_QUEUE := 15
## Ticks of nothing from the sender after which a replica stops walking.
const STARVE_STOP := 12
## Ticks with no packet (10 seconds) after which a player is gone.
const TIMEOUT_TICKS := 600
## Missing inputs filled in with a guess at most, past that the replica jumps.
const MAX_GAP := 30
## A replica further than this (in sim units, 60 pixels) from where it should
## be jumps there; closer, it moves half of the way.
const SNAP_UNITS := 6000


## Another player, as this side knows them.
class Remote:
	extends RefCounted
	var id: int
	var sheet: CharacterSheet
	var code: String
	## Where they were last seen (sim units), for those who join later.
	var pos := Vector2i.ZERO
	var facing := 0
	## Inputs received and not yet played, and the frame the next one would have.
	var queue: Array[int] = []
	var next_frame := -1
	## Frame of the input played last.
	var applied := -1
	var last_input := 0
	var starved := 0
	var buffering := true
	## Frame -> where they stood after it (Vector3i x, y, facing).
	var checks := {}
	var resync := false
	var silent := 0
	## Their last packet as the host passes it on: "id,start,x,y,facing,i:i:i".
	var entry := ""

	func _init(player_id: int, character: CharacterSheet, character_code: String, at: Vector2i, face: int) -> void:
		id = player_id
		sheet = character
		code = character_code
		pos = at
		facing = face


var transport: HubTransport
var is_host: bool
var my_id := -1
var my_sheet: CharacterSheet
var my_code := ""
## Everybody else, by player id (the host is 0).
var remotes := {}
## Where a newcomer appears (sim units): set by the host.
var spawn := Vector2i.ZERO

var _rules: StatRules
## Host: transport peer -> player id, and guests that haven't said hello (ticks waited).
var _peers := {}
var _waiting := {}
var _next_id := 1
var _frame := 0
var _history: Array[int] = []
var _my_pos := Vector2i.ZERO
var _my_facing := 0
var _host_silent := 0
var _over := false


## `link` is open already: a host whose room is open, or a guest that is connected.
func _init(link: HubTransport, host: bool, character: CharacterSheet, stat_rules: StatRules) -> void:
	transport = link
	is_host = host
	my_sheet = character
	my_code = character.to_code()
	_rules = stat_rules
	transport.message.connect(_on_message)
	if is_host:
		my_id = 0
		transport.peer_joined.connect(_on_peer_joined)
		transport.peer_left.connect(_on_peer_left)
	else:
		transport.closed.connect(func(): _end("The server closed."))
		transport.send("", "ctl", "H|" + my_code)


func poll() -> void:
	transport.poll()


## Players in the room, this one included.
func count() -> int:
	return remotes.size() + 1


## Where this player stands (read by the host for newcomers).
func set_position(pos: Vector2i, facing: int) -> void:
	_my_pos = pos
	_my_facing = facing


## The character of this player changed.
func update_sheet(character: CharacterSheet) -> void:
	my_sheet = character
	my_code = character.to_code()
	if is_host:
		_to_all("U|0|" + my_code)
	else:
		transport.send("", "ctl", "U|" + my_code)


func close() -> void:
	_over = true
	if is_host:
		for peer in _peers:
			transport.send(peer, "ctl", "X|The host closed the server.")
	transport.close()


# --- Every tick ---

## Once per physics tick, after the sim stepped: `input` is what this
## player's character was given (NetInput.pack), `pos` and `facing` where it
## stands now.
func tick(input: int, pos: Vector2i, facing: int) -> void:
	if _over:
		return
	_my_pos = pos
	_my_facing = facing
	_history.append(input)
	if _history.size() > WINDOW:
		_history.pop_front()
	_frame += 1
	if _frame % SEND_EVERY == 0 and (is_host or my_id >= 0):
		_send_state()
	_watch()


## "start,x,y,facing,i:i:i": this player's last inputs and where it stands.
func _state_fields() -> String:
	return "%d,%d,%d,%d,%s" % [_frame - _history.size(), _my_pos.x, _my_pos.y, _my_facing, _inputs_text(_history)]


static func _inputs_text(values: Array) -> String:
	var parts := PackedStringArray()
	for v in values:
		parts.append(str(v))
	return ":".join(parts)


func _send_state() -> void:
	if not is_host:
		transport.send("", "inp", "P|" + _state_fields().replace(",", "|"))
		return
	var mine := "0," + _state_fields()
	for peer in _peers:
		var entries: Array[String] = [mine]
		for id in remotes:
			if id != _peers[peer] and remotes[id].entry != "":
				entries.append(remotes[id].entry)
		transport.send(peer, "inp", "B|" + ";".join(entries))


func _watch() -> void:
	if is_host:
		for id in remotes.keys():
			var r: Remote = remotes[id]
			r.silent += 1
			if r.silent > TIMEOUT_TICKS:
				_drop(_peer_of(id))
		for peer in _waiting.keys():
			_waiting[peer] += 1
			if _waiting[peer] > TIMEOUT_TICKS:
				_waiting.erase(peer)
				transport.kick(peer)
	else:
		_host_silent += 1
		if _host_silent > TIMEOUT_TICKS:
			_end("Lost the connection to the server.")


# --- What the replicas play ---

## The input replica `id` presses this tick (NetInput.pack): the next one
## received, or a guess while nothing arrives.
func pull_input(id: int) -> int:
	var r: Remote = remotes.get(id)
	if r == null:
		return 0
	if r.buffering:
		if r.queue.size() < JITTER_TICKS:
			return 0
		r.buffering = false
	if r.queue.is_empty():
		r.starved += 1
		r.buffering = r.starved > STARVE_STOP
		return NetInput.predict(r.last_input) if r.starved <= STARVE_STOP else 0
	r.starved = 0
	r.last_input = r.queue.pop_front()
	r.applied = r.next_frame - r.queue.size() - 1
	return r.last_input


## Where replica `id` should stand after the input just pulled, as
## {pos: Vector2i, facing: int, snap: bool}, or null when nothing is known for
## that frame.
func take_correction(id: int) -> Variant:
	var r: Remote = remotes.get(id)
	if r == null:
		return null
	var found: Variant = null
	if r.checks.has(r.applied):
		var c: Vector3i = r.checks[r.applied]
		found = {"pos": Vector2i(c.x, c.y), "facing": c.z, "snap": r.resync}
		r.resync = false
	for frame in r.checks.keys():
		if frame <= r.applied:
			r.checks.erase(frame)
	return found


# --- Receiving ---

func _on_message(peer: String, channel: String, text: String) -> void:
	if _over:
		return
	if is_host:
		_host_gets(peer, channel, text)
	else:
		_guest_gets(channel, text)


func _host_gets(peer: String, channel: String, text: String) -> void:
	if channel == "ctl" and text.begins_with("H|"):
		_hello(peer, text.substr(2))
		return
	var id: int = _peers.get(peer, -1)
	if id < 0:
		return
	var r: Remote = remotes[id]
	r.silent = 0
	if channel == "ctl" and text.begins_with("U|"):
		_change(id, text.substr(2))
		_to_all("U|%d|%s" % [id, text.substr(2)], id)
	elif channel == "inp" and text.begins_with("P|"):
		var parts := text.split("|")
		if parts.size() >= 6:
			r.entry = "%d,%s,%s,%s,%s,%s" % [id, parts[1], parts[2], parts[3], parts[4], parts[5]]
			_ingest(r, int(parts[1]), parts[5], Vector2i(int(parts[2]), int(parts[3])), int(parts[4]))


func _guest_gets(channel: String, text: String) -> void:
	_host_silent = 0
	if channel == "inp":
		if text.begins_with("B|"):
			for entry in text.substr(2).split(";"):
				var f := entry.split(",")
				if f.size() >= 6 and remotes.has(int(f[0])):
					_ingest(remotes[int(f[0])], int(f[1]), f[5], Vector2i(int(f[2]), int(f[3])), int(f[4]))
		return
	var parts := text.split("|", true, 5)
	match parts[0]:
		"W":
			my_id = int(parts[1])
			welcomed.emit()
		"J":
			if parts.size() == 6 and int(parts[1]) != my_id:
				_add(int(parts[1]), parts[5], Vector2i(int(parts[2]), int(parts[3])), int(parts[4]))
		"L":
			_remove(int(parts[1]))
		"U":
			if parts.size() >= 3:
				_change(int(parts[1]), text.substr(text.find("|", 2) + 1))
		"X":
			_end(parts[1] if parts.size() > 1 else "The server closed.")


func _ingest(r: Remote, start: int, values: String, pos: Vector2i, facing: int) -> void:
	var inputs := values.split(":")
	var end := start + inputs.size()
	r.pos = pos
	r.facing = facing
	if r.next_frame < 0:
		r.next_frame = start
		r.applied = start - 1
	elif start > r.next_frame:
		# Frames got lost beyond what the packet repeats: guess them, or
		# jump when it's too many.
		var gap := start - r.next_frame
		if gap > MAX_GAP:
			r.queue.clear()
			r.applied = start - 1
			r.resync = true
		else:
			for k in gap:
				r.queue.append(NetInput.predict(r.queue.back() if not r.queue.is_empty() else r.last_input))
		r.next_frame = start
	for k in inputs.size():
		if start + k >= r.next_frame:
			r.queue.append(int(inputs[k]))
			r.next_frame = start + k + 1
	if r.queue.size() > MAX_QUEUE:
		r.queue = r.queue.slice(r.queue.size() - JITTER_TICKS)
		r.applied = r.next_frame - r.queue.size() - 1
		r.resync = true
	# Where they stood after their newest input, if it's still to be played.
	if end - 1 > r.applied and end <= r.next_frame:
		r.checks[end - 1] = Vector3i(pos.x, pos.y, facing)
	while r.checks.size() > 12:
		r.checks.erase(r.checks.keys().min())


# --- The room ---

func _hello(peer: String, code: String) -> void:
	if _peers.has(peer):
		return
	_waiting.erase(peer)
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null:
		transport.kick(peer)
		return
	if count() >= MAX_PLAYERS:
		transport.send(peer, "ctl", "X|The server is full.")
		transport.kick(peer)
		return
	var id := _next_id
	_next_id += 1
	_peers[peer] = id
	transport.send(peer, "ctl", "W|%d" % id)
	transport.send(peer, "ctl", "J|0|%d|%d|%d|%s" % [_my_pos.x, _my_pos.y, _my_facing, my_code])
	for other in remotes:
		var o: Remote = remotes[other]
		transport.send(peer, "ctl", "J|%d|%d|%d|%d|%s" % [other, o.pos.x, o.pos.y, o.facing, o.code])
	_to_all("J|%d|%d|%d|0|%s" % [id, spawn.x, spawn.y, code], id)
	remotes[id] = Remote.new(id, sheet, code, spawn, 0)
	joined.emit(id)


func _on_peer_joined(peer: String) -> void:
	_waiting[peer] = 0


func _on_peer_left(peer: String) -> void:
	_waiting.erase(peer)
	_drop(peer)


func _peer_of(id: int) -> String:
	for peer in _peers:
		if _peers[peer] == id:
			return peer
	return ""


## Host: a guest is gone (left or went quiet).
func _drop(peer: String) -> void:
	if not _peers.has(peer):
		return
	var id: int = _peers[peer]
	_peers.erase(peer)
	transport.kick(peer)
	_remove(id)
	_to_all("L|%d" % id)


## Host: to every guest (but `except`, a player id).
func _to_all(text: String, except := -1) -> void:
	for peer in _peers:
		if _peers[peer] != except:
			transport.send(peer, "ctl", text)


func _add(id: int, code: String, pos: Vector2i, facing: int) -> void:
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null:
		return
	remotes[id] = Remote.new(id, sheet, code, pos, facing)
	joined.emit(id)


func _remove(id: int) -> void:
	if remotes.erase(id):
		left.emit(id)


func _change(id: int, code: String) -> void:
	var sheet := CharacterSheet.from_code(code, _rules)
	if sheet == null or not remotes.has(id):
		return
	remotes[id].sheet = sheet
	remotes[id].code = code
	updated.emit(id)


func _end(reason: String) -> void:
	if _over:
		return
	_over = true
	transport.close()
	ended.emit(reason)
