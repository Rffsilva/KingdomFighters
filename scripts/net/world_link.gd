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
##
## Duels (the dueling ground): a player standing on a mark says so (Y|mark,
## Y|-1 takes it back); the host keeps who stands on each mark and tells
## everybody (M|id0|id1). With a player on both it picks a seed and starts
## the duel (D|seed|id0|id1, seed unused by the ones watching). The two then
## play a real match (Duel, rollback netcode) whose packets the host passes
## from one to the other (K|packet, on inp), and to everybody else, who
## watch from the stands (V|side|packet, DuelWatcher). The first of them to see it end
## says who won (E|id), and the host tells everybody (E|winner|id0|id1; the
## winner is -1 when no one won). A duelist who leaves loses.
##
## Descents (the gate hall): a player at the Gatekeeper asks the host to go
## down (S|theme|level|monster_level|mode|daily). The host takes everyone
## standing in the hall (`hall`), picks the seed and tells everybody
## (G|seed|theme|level|monster_level|mode|id,id,...); the ones named play the
## dungeon together (PartySession, rollback netcode, DungeonGame) whose
## packets the host passes on to the others of the party (Q|packet, on inp;
## it only reads how many frames each sent). A player who leaves the dungeon
## (O, or a dropped connection) is announced to everybody with the frame their
## inputs end at (O|id|frame). N|id,id,... tells a newcomer who is down there.
## A refused start is F|reason.
##
## A dedicated host (the game server) is a room with no player of its own:
## `character` is null, there is no player 0, it passes on everybody's state
## and decides marks and duels, and calls `tick_room()` every tick. Guests
## can't tell the difference but for the missing player 0.

## What `ended` says when the connection to the server dropped (not when the
## server sent the player away): Online mode tries to get back in.
const LOST := "The server closed."

## A player who joined (not this one): read `remotes[id]`.
signal joined(id: int)
signal left(id: int)
## The character of a player changed (the chest).
signal updated(id: int)
## Guest: the host accepted this player, `my_id` is set.
signal welcomed
## The link is over: a message for the player.
signal ended(reason: String)
## Who stands on the dueling ground's marks changed (`marks`).
signal marks_changed
## A duel started: its seed and the players (ids of P1 and P2).
signal duel_started(match_seed: int, ids: Array)
## The duel is over: the winner's id (-1 for none) and the players.
signal duel_ended(winner: int, ids: Array)
## The other duelist's packet (the rollback session's).
signal duel_packet(packet: String)
## A duelist's packet (side 0 or 1), for those watching the duel.
signal duel_watch_packet(side: int, packet: String)
## A descent started: its setup ({seed, theme, level, monster_level, mode, daily})
## and the players who go (ids, in party order). Everybody gets it.
signal descent_started(setup: Dictionary, ids: Array)
## The host refused this player's start.
signal descent_refused(reason: String)
## Another player's packet of the descent this player is in.
signal descent_packet(packet: String)
## Host (the game server): a packet of a descent passed through, from player
## `from`; the server's referee follows the party's game from these.
signal descent_relayed(from: int, packet: String)
## Host: a guest wrote to the server itself ("R|..." texts, what the room's
## referee takes; the text after "R|").
signal server_asked(id: int, text: String)
## Guest: the server wrote to this player ("R|..." texts; the text after "R|").
signal server_said(text: String)
## Host: a guest says its character was put at a spot of the courtyard
## (`Courtyard.start_point`'s names); the server's courtyard decides.
signal teleport_asked(id: int, spot: String)
## A player left the dungeon: their inputs end at frame `last`.
signal descent_left(id: int, last: int)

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
## A player down a dungeon who goes silent this long is dropped: the whole
## party waits for their inputs, so it can't wait as long as the courtyard.
const DESCENT_TIMEOUT_TICKS := 240
## Missing inputs filled in with a guess at most, past that the replica jumps.
const MAX_GAP := 30
## A replica further than this (in sim units, 60 pixels) from where it should
## be jumps there; closer, it moves half of the way.
const SNAP_UNITS := 6000
## Frames of this player's own positions kept for the server's corrections.
const POS_LOG := 120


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
	## Host with a courtyard sim: their reported position is off the sim's.
	var diverged := false

	func _init(player_id: int, character: CharacterSheet, character_code: String, at: Vector2i, face: int) -> void:
		id = player_id
		sheet = character
		code = character_code
		pos = at
		facing = face


var transport: HubTransport
var is_host: bool
## A host with no player of its own: the game server's room.
var dedicated := false
var my_id := -1
var my_sheet: CharacterSheet
var my_code := ""
## Everybody else, by player id (the host is 0).
var remotes := {}
## Where a newcomer appears (sim units): set by the host.
var spawn := Vector2i.ZERO
## The player id standing on each of the dueling ground's marks, or -1.
var marks: Array[int] = [-1, -1]
## The ids of the two players in the duel under way (P1, P2), or empty.
var duelists: Array[int] = []
## The gate hall (pixels): the host takes whoever stands in it down.
var hall := Rect2i()
## The players who are down a dungeon now, by player id.
var delving := {}
## Host: the room's positions come from a sim (ServerCourtyard), which sets
## `Remote.pos` itself; what a player reports is only compared with it.
var simulated := false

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
## Host: player id -> the ids of the party they went down with, and the
## frames of input each has sent (where it ends if they leave).
var _parties := {}
var _frames := {}
## Guest: where this player's character stood after each of its latest
## frames, and the position the server asked it to go to (`C`).
var _pos_log := {}
var _own_fix: Variant = null


## `link` is open already: a host whose room is open, or a guest that is connected.
func _init(link: HubTransport, host: bool, character: CharacterSheet, stat_rules: StatRules) -> void:
	transport = link
	is_host = host
	dedicated = host and character == null
	my_sheet = character
	my_code = character.to_code() if character else ""
	_rules = stat_rules
	transport.message.connect(_on_message)
	if is_host:
		my_id = -1 if dedicated else 0
		transport.peer_joined.connect(_on_peer_joined)
		transport.peer_left.connect(_on_peer_left)
	else:
		transport.closed.connect(func(): _end(LOST))
		transport.send("", "ctl", "H|" + my_code)


func poll() -> void:
	transport.poll()


## Players in the room, this one included.
func count() -> int:
	return remotes.size() + (0 if dedicated else 1)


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


## The mark this player stands ready on, or -1.
func my_mark() -> int:
	return marks.find(my_id) if my_id >= 0 else -1


## Whether a duel is under way.
func dueling() -> bool:
	return not duelists.is_empty()


## This player stands ready on `mark` (0 or 1), or takes it back with -1.
## The host decides: a taken mark, or a duel under way, changes nothing.
func ready_at(mark: int) -> void:
	if _over:
		return
	if is_host:
		_set_mark(0, mark)
	elif my_id >= 0:
		transport.send("", "ctl", "Y|%d" % mark)


## A packet of this player's duel, for the other duelist.
func send_duel_packet(packet: String) -> void:
	if _over or duelists.size() != 2 or not duelists.has(my_id):
		return
	if is_host:
		_relay_duel(duelists[1 - duelists.find(0)], "K|" + packet)
		_to_watchers(duelists.find(0), packet)
	else:
		transport.send("", "inp", "K|" + packet)


## This player's duel is over: `winner` is a player id, or -1 for no one.
func report_duel(winner: int) -> void:
	if _over or not dueling():
		return
	if is_host:
		_finish_duel(winner)
	else:
		transport.send("", "ctl", "E|%d" % winner)


## Whether player `id` is down a dungeon.
func is_delving(id: int) -> bool:
	return delving.has(id)


## This player asks to go down with whoever stands in the hall: the dungeon
## `theme` (an index of DungeonRun.THEMES) at `level`, the monsters at
## `monster_level`, difficulty `mode`, today's seed or a fresh one.
func request_descent(theme: int, level: int, monster_level: int, mode: int, daily: bool) -> void:
	if _over:
		return
	var setup := {"theme": theme, "level": level, "monster_level": monster_level, "mode": mode, "daily": daily}
	if is_host:
		_start_descent(0, setup)
	elif my_id >= 0:
		transport.send("", "ctl", "S|%d|%d|%d|%d|%d" % [theme, level, monster_level, mode, 1 if daily else 0])


## Guest: writes to the game server itself (the referee of the descent, the
## character slot played): the host reads it as `server_asked`.
func ask_server(text: String) -> void:
	if not _over and not is_host and my_id >= 0:
		transport.send("", "ctl", "R|" + text)


## Guest: this player's character was put at the spot `name` (a door, the
## courtyard starting again after a menu): the server's courtyard follows if
## the player stood where that is allowed.
func ask_teleport(name: String) -> void:
	if not _over and not is_host and my_id >= 0:
		transport.send("", "ctl", "T|" + name)


## Host: writes to player `id` as the server (`server_said` there).
func tell(id: int, text: String) -> void:
	var peer := _peer_of(id)
	if peer != "":
		transport.send(peer, "ctl", "R|" + text)


## A packet of this player's descent, for the others of the party.
func send_descent_packet(packet: String) -> void:
	if _over or not delving.has(my_id):
		return
	if is_host:
		_relay_descent(my_id, "Q|" + packet)
	else:
		transport.send("", "inp", "Q|" + packet)


## This player leaves the dungeon (done, or giving up): the party plays on.
func leave_descent() -> void:
	if _over or not delving.has(my_id):
		return
	if is_host:
		_leave_descent(my_id)
	else:
		delving.erase(my_id)
		transport.send("", "ctl", "O")


func close() -> void:
	_over = true
	if is_host:
		for peer in _peers:
			transport.send(peer, "ctl", "X|The host closed the server.")
	transport.close()


# --- Every tick ---

## A dedicated host's tick: passes on everybody's state and times players out.
func tick_room() -> void:
	if _over:
		return
	_frame += 1
	if _frame % SEND_EVERY == 0:
		_send_state()
	_watch()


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
	_pos_log[_frame - 1] = pos
	_pos_log.erase(_frame - 1 - POS_LOG)
	if _frame % SEND_EVERY == 0 and (is_host or my_id >= 0):
		_send_state()
	_watch()


## A tick with nothing pressed, standing where the player last was: the
## dungeon scene keeps the room's link alive with it.
func idle_tick() -> void:
	tick(0, _my_pos, _my_facing)


## Lets go of everybody listening to this link (a scene that is going away);
## the next scene connects its own.
func release_listeners() -> void:
	for sig in get_signal_list():
		for c in get_signal_connection_list(sig.name):
			c.signal.disconnect(c.callable)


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
	var mine := "" if dedicated else "0," + _state_fields()
	for peer in _peers:
		var entries: Array[String] = []
		if mine != "":
			entries.append(mine)
		for id in remotes:
			if id != _peers[peer] and remotes[id].entry != "":
				entries.append(remotes[id].entry)
		if not entries.is_empty():
			transport.send(peer, "inp", "B|" + ";".join(entries))


func _watch() -> void:
	if is_host:
		for id in remotes.keys():
			var r: Remote = remotes[id]
			r.silent += 1
			if r.silent > (DESCENT_TIMEOUT_TICKS if delving.has(id) else TIMEOUT_TICKS):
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


## Host with a courtyard sim: player `id` stood at `pos` after its input
## `frame`, not where it said. Tells that player.
func correct(id: int, pos: Vector2i, facing: int, frame: int) -> void:
	var peer := _peer_of(id)
	if peer != "":
		transport.send(peer, "ctl", "C|%d|%d|%d|%d" % [frame, pos.x, pos.y, facing])


## Guest: the server's correction of this player's position, once, as
## {pos: Vector2i, facing: int, was: Variant (where this player stood then, or null)}.
func take_own_correction() -> Variant:
	var fix: Variant = _own_fix
	_own_fix = null
	return fix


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
	elif channel == "ctl" and text.begins_with("Y|"):
		_set_mark(id, int(text.substr(2)))
	elif channel == "ctl" and text.begins_with("S|"):
		var f := text.split("|")
		if f.size() >= 6:
			_start_descent(id, {"theme": int(f[1]), "level": int(f[2]), "monster_level": int(f[3]),
				"mode": int(f[4]), "daily": f[5] == "1"})
	elif channel == "ctl" and text == "O":
		_leave_descent(id)
	elif channel == "ctl" and text.begins_with("R|"):
		server_asked.emit(id, text.substr(2))
	elif channel == "ctl" and text.begins_with("T|"):
		teleport_asked.emit(id, text.substr(2))
	elif channel == "inp" and text.begins_with("Q|"):
		_relay_descent(id, text)
	elif channel == "ctl" and text.begins_with("E|"):
		if duelists.has(id):
			_finish_duel(int(text.substr(2)))
	elif channel == "inp" and text.begins_with("K|"):
		if duelists.size() == 2 and duelists.has(id):
			_relay_duel(duelists[1 - duelists.find(id)], text)
			_to_watchers(duelists.find(id), text.substr(2))
	elif channel == "inp" and text.begins_with("P|"):
		var parts := text.split("|")
		if parts.size() >= 6:
			r.entry = "%d,%s,%s,%s,%s,%s" % [id, parts[1], parts[2], parts[3], parts[4], parts[5]]
			_ingest(r, int(parts[1]), parts[5], Vector2i(int(parts[2]), int(parts[3])), int(parts[4]))
			if simulated and r.diverged:
				r.entry = "%d,%s,%d,%d,%d,%s" % [id, parts[1], r.pos.x, r.pos.y, r.facing, parts[5]]


func _guest_gets(channel: String, text: String) -> void:
	_host_silent = 0
	if channel == "inp":
		if text.begins_with("K|"):
			duel_packet.emit(text.substr(2))
		elif text.begins_with("Q|"):
			descent_packet.emit(text.substr(2))
		elif text.begins_with("V|"):
			var v := text.split("|", true, 2)
			if v.size() == 3:
				duel_watch_packet.emit(int(v[1]), v[2])
		elif text.begins_with("B|"):
			for entry in text.substr(2).split(";"):
				var f := entry.split(",")
				if f.size() >= 6 and remotes.has(int(f[0])):
					_ingest(remotes[int(f[0])], int(f[1]), f[5], Vector2i(int(f[2]), int(f[3])), int(f[4]))
		return
	var parts := text.split("|", true, 5)
	match parts[0]:
		"R":
			server_said.emit(text.substr(2))
		"C":
			if parts.size() >= 5:
				_own_fix = {"pos": Vector2i(int(parts[2]), int(parts[3])), "facing": int(parts[4]),
					"was": _pos_log.get(int(parts[1]))}
		"M":
			if parts.size() >= 3:
				marks = [int(parts[1]), int(parts[2])]
				marks_changed.emit()
		"D":
			if parts.size() >= 4:
				marks = [-1, -1]
				duelists = [int(parts[2]), int(parts[3])]
				marks_changed.emit()
				# A seed of -1: the duel began before this player came in.
				if int(parts[1]) >= 0:
					duel_started.emit(int(parts[1]), duelists)
		"E":
			if parts.size() >= 4 and dueling():
				duelists = []
				duel_ended.emit(int(parts[1]), [int(parts[2]), int(parts[3])])
		"G":
			var g := text.split("|")
			if g.size() >= 7:
				_note_descent({"seed": int(g[1]), "theme": int(g[2]), "level": int(g[3]),
					"monster_level": int(g[4]), "mode": int(g[5]), "daily": false}, _ids_of(g[6]))
		"F":
			descent_refused.emit(parts[1] if parts.size() > 1 else "")
		"O":
			if parts.size() >= 3:
				_note_left(int(parts[1]), int(parts[2]))
		"N":
			delving.clear()
			if parts.size() > 1:
				for id in _ids_of(parts[1]):
					delving[id] = true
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
	if not simulated:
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
	if not dedicated:
		transport.send(peer, "ctl", "J|0|%d|%d|%d|%s" % [_my_pos.x, _my_pos.y, _my_facing, my_code])
	for other in remotes:
		var o: Remote = remotes[other]
		transport.send(peer, "ctl", "J|%d|%d|%d|%d|%s" % [other, o.pos.x, o.pos.y, o.facing, o.code])
	transport.send(peer, "ctl", "M|%d|%d" % [marks[0], marks[1]])
	if dueling():
		transport.send(peer, "ctl", "D|-1|%d|%d" % [duelists[0], duelists[1]])
	if not delving.is_empty():
		transport.send(peer, "ctl", "N|" + ",".join(PackedStringArray(delving.keys().map(str))))
	_to_all("J|%d|%d|%d|0|%s" % [id, spawn.x, spawn.y, code], id)
	remotes[id] = Remote.new(id, sheet, code, spawn, 0)
	joined.emit(id)


func _on_peer_joined(peer: String) -> void:
	_waiting[peer] = 0


func _on_peer_left(peer: String) -> void:
	_waiting.erase(peer)
	_drop(peer)


## Host: the transport peer of player `id`, or "".
func peer_of(id: int) -> String:
	return _peer_of(id)


## Host: the player id of a transport peer, or -1.
func player_of(peer: String) -> int:
	return int(_peers.get(peer, -1))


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
	_forget_in_duels(id)
	_leave_descent(id)


## Host: player `id` stands ready on `mark` (-1 takes it back). Once both
## marks are taken the duel starts.
func _set_mark(id: int, mark: int) -> void:
	if dueling():
		return
	var changed := false
	for m in marks.size():
		if marks[m] == id and m != mark:
			marks[m] = -1
			changed = true
	if mark >= 0 and mark < marks.size() and marks[mark] == -1:
		marks[mark] = id
		changed = true
	if not changed:
		return
	if marks[0] >= 0 and marks[1] >= 0:
		var match_seed := randi()
		duelists = [marks[0], marks[1]]
		marks = [-1, -1]
		_to_all("D|%d|%d|%d" % [match_seed, duelists[0], duelists[1]])
		marks_changed.emit()
		duel_started.emit(match_seed, duelists)
		return
	_to_all("M|%d|%d" % [marks[0], marks[1]])
	marks_changed.emit()


## Host: the duel is over, `winner` is a duelist or -1.
func _finish_duel(winner: int) -> void:
	if not dueling():
		return
	var ids := duelists
	duelists = []
	if not ids.has(winner):
		winner = -1
	_to_all("E|%d|%d|%d" % [winner, ids[0], ids[1]])
	duel_ended.emit(winner, ids)


## Host: a player is gone; they leave their mark, or lose their duel.
func _forget_in_duels(id: int) -> void:
	if duelists.has(id):
		_finish_duel(duelists[1 - duelists.find(id)])
	elif marks.has(id):
		_set_mark(id, -1)


## Host: a duel packet to duelist `to` (host-side, `text` is "K|packet").
func _relay_duel(to: int, text: String) -> void:
	if to == 0:
		duel_packet.emit(text.substr(2))
	else:
		var peer := _peer_of(to)
		if peer != "":
			transport.send(peer, "inp", text)


## Host: a duelist's packet to everybody who isn't in the duel.
func _to_watchers(side: int, packet: String) -> void:
	for peer in _peers:
		if not duelists.has(_peers[peer]):
			transport.send(peer, "inp", "V|%d|%s" % [side, packet])
	if not duelists.has(my_id):
		duel_watch_packet.emit(side, packet)


# --- Descents ---

func _ids_of(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(",", false):
		out.append(int(part))
	return out


## Host: where player `id` stands (pixels), or none known.
func _stands_in_hall(id: int) -> bool:
	var at := _my_pos
	if id != 0:
		if not remotes.has(id):
			return false
		at = remotes[id].pos
	return hall.has_point(at / CombatSim.UNITS_PER_PX)


## Host: `requester` asks to go down. The party is everyone in the hall who
## isn't down a dungeon already.
func _start_descent(requester: int, setup: Dictionary) -> void:
	var refusal := _refusal(requester, setup)
	var ids: Array[int] = []
	if refusal == "":
		var everyone: Array[int] = []
		if not dedicated:
			everyone.append(0)
		var others: Array = remotes.keys()
		others.sort()
		for id in others:
			everyone.append(id)
		for id in everyone:
			if not delving.has(id) and _stands_in_hall(id):
				ids.append(id)
		if ids.size() > DungeonRun.MAX_PARTY:
			refusal = "A dungeon takes %d adventurers at most: %d are standing in the hall." % [
				DungeonRun.MAX_PARTY, ids.size()]
	if refusal != "":
		if requester == 0:
			descent_refused.emit(refusal)
		else:
			var peer := _peer_of(requester)
			if peer != "":
				transport.send(peer, "ctl", "F|" + refusal)
		return
	setup.seed = DungeonRun.todays_seed() if setup.daily else DungeonRun.random_seed()
	for id in ids:
		_parties[id] = ids
		_frames[id] = 0
	_to_all("G|%d|%d|%d|%d|%d|%s" % [setup.seed, setup.theme, setup.level, setup.monster_level, setup.mode,
		",".join(PackedStringArray(ids.map(str)))])
	_note_descent(setup, ids)


## Why the descent can't start, or "".
func _refusal(requester: int, setup: Dictionary) -> String:
	if delving.has(requester):
		return "You are down a dungeon already."
	if not _stands_in_hall(requester):
		return "Stand in the gate hall to go down."
	if setup.theme < 0 or setup.theme >= DungeonRun.THEMES.size() or setup.level < 1 or setup.level > 4:
		return "The Gatekeeper doesn't know that dungeon."
	if setup.monster_level < 1 or setup.monster_level > DungeonRun.max_level() or not setup.mode in DungeonRun.OPEN_MODES:
		return "The Gatekeeper doesn't know that difficulty."
	return ""


func _note_descent(setup: Dictionary, ids: Array) -> void:
	for id in ids:
		delving[id] = true
	descent_started.emit(setup, ids)


## Host: a passing packet of a descent goes to the rest of the sender's party
## (those still down there), and counts the frames the sender has sent.
func _relay_descent(from: int, text: String) -> void:
	if not _parties.has(from) or not delving.has(from):
		return
	var parts := text.split(";")
	if parts.size() >= 7:
		_frames[from] = maxi(_frames.get(from, 0),
			int(parts[1]) + (0 if parts[6] == "" else parts[6].count(",") + 1))
	descent_relayed.emit(from, text.substr(2))
	for id in _parties[from]:
		if id == from or not delving.has(id):
			continue
		if id == 0:
			descent_packet.emit(text.substr(2))
		else:
			var peer := _peer_of(id)
			if peer != "":
				transport.send(peer, "inp", text)


## Host: player `id` is out of the dungeon (left, or gone).
func _leave_descent(id: int) -> void:
	if not delving.has(id):
		return
	var last: int = _frames.get(id, 0)
	_parties.erase(id)
	_frames.erase(id)
	_to_all("O|%d|%d" % [id, last])
	_note_left(id, last)


func _note_left(id: int, last: int) -> void:
	delving.erase(id)
	descent_left.emit(id, last)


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
