class_name OnlineSurvivors
extends RefCounted
## One online Survivors party as this player's game sees it: the setup the
## host sent, the party's characters (so every game is the same), the
## SurvivorGame and the PartySession that keeps them in step over the room's
## link. The Survivors party scene plays it. It is the co-op
## descent's twin (OnlineDescent): four seats, the party
## that stood in the Warden's yard sits in the first; a player can join a run
## in progress (the host picks the frame, every game seats them there, a
## provider sends the game as text) or walk out (they get up at the frame
## their inputs end at).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Frames between a press and the game seeing it, the most played on a guess
## before the session waits, and how often the game is saved (see PartySession):
## the same as a co-op descent's.
const INPUT_DELAY := 3
const MAX_PREDICT := 10
## A frame costing more than this (ms) makes the party's delay grow (PartySession).
const HEAVY_STEP_MS := 6.0
const SAVE_EVERY := 3
## OwnerSession's numbers for a horde (a hundred monsters do not fit a snapshot): the most monsters one snapshot
## lists (the nearest and the longest unheard first), how near a monster must be for its attack start to be sent, how
## often the host's world state is told (ticks) and how many of those carry every monster's recipe.
const SNAPSHOT_BUDGET := 24
const RELEVANCE_PX := 900
const WORLD_EVERY := 30
## A guest does not simulate a monster that has no action and is further than this from its own fighter (CombatSim.owner_far_px).
const FAR_PX := 420
const FULL_EVERY := 5

## The party the Survivors party scene plays (set by the Online courtyard when the host starts the run).
static var current: OnlineSurvivors

var link: WorldLink
## The players who went in together, in seat order (for a newcomer, whoever sat in
## the seats when they came).
var ids: Array[int] = []
## The player in each seat now, or -1, and the name and level of whoever sat there last.
var seat_ids: Array[int] = [-1, -1, -1, -1]
var seat_names: Array[String] = ["", "", "", ""]
var seat_levels: Array[int] = [1, 1, 1, 1]
## This player's seat.
var side := 0
var run_id := 0
## The seed.
var seed_value := 1
var game: SurvivorGame
## The rollback session (null when the owner decides, see `owner`).
var session: PartySession
## The session where the owner decides (PartyNet): null on the rollback netcode.
var owner: OwnerSession
var owner_transport: OwnerRoomTransport
## What the Online courtyard is rebuilt from when the run is left:
## {code, account, kingdom, slot}.
var resume := {}
## The ids of the players who have left the run.
var left: Array[int] = []
## For a player who joined a run in progress: the frame they sit down at, and
## whether the game has come yet. A newcomer's session does nothing until then.
var join_frame := -1
var ready := true
## The join was called off by the host.
var called_off := false

## Leaves heard before the game came: [seat, last].
var _early_lefts: Array[Vector2i] = []
var _pieces := {}
var _piece_count := 0
## Seat -> the stats of the player sitting there (so a newcomer can read the game).
var _stats := {}


## `setup`: what WorldLink.descent_started gave; `party_ids`: the player in each
## seat (a newcomer is told all four, -1 for an empty seat).
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}) -> void:
	link = world_link
	resume = resume_info
	run_id = int(setup.get("run", 0))
	join_frame = int(setup.get("join_frame", -1))
	var joining := join_frame >= 0
	seed_value = int(setup.seed)
	for k in mini(party_ids.size(), seat_ids.size()):
		seat_ids[k] = party_ids[k]
	for id in party_ids:
		if id >= 0:
			ids.append(id)
	side = int(setup.seat) if joining else ids.find(link.my_id)
	var sheets: Array = []
	for k in seat_ids.size():
		if seat_ids[k] < 0:
			sheets.append(null)
			continue
		var sheet := sheet_of(seat_ids[k])
		seat_names[k] = sheet.name
		seat_levels[k] = sheet.level
		_stats[k] = sheet
		sheets.append(null if joining else sheet)
	link.release_listeners()
	if PartyNet.use_owner():
		_start_owner(joining, sheets)
	else:
		_start_rollback(joining, sheets)
	link.descent_left.connect(_on_left)
	link.descent_joined.connect(_on_joined)
	link.descent_join_cancelled.connect(_on_join_cancelled)
	link.descent_state.connect(_on_state)


func _start_rollback(joining: bool, sheets: Array) -> void:
	var present: Array = []
	for k in seat_ids.size():
		present.append(seat_ids[k] >= 0 and not joining)
	if joining:
		# The game starts with nobody seated; the party's comes in as text.
		game = SurvivorGame.new([], seed_value)
		game.sit_at(join_frame, side, _stats[side])
		ready = false
	else:
		game = SurvivorGame.new(sheets, seed_value)
	session = PartySession.new(game, side, seat_ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY, present)
	session.heavy_step_ms = HEAVY_STEP_MS
	link.descent_packet.connect(func(packet: String): session.receive(packet))


## OwnerSession: this machine's game has its own fighter and a replica of every other; the machine of the lowest seat
## is the host (the horde, the shards, the clock). A hand of cards holds every machine's fight, as in the rollback party. A newcomer builds a game with
## nobody in it and waits for the host's (HELLO, then the game as text).
func _start_owner(joining: bool, sheets: Array) -> void:
	var members: Array = []
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			members.append(k)
	game = SurvivorGame.new([] if joining else sheets, seed_value, side)
	game.sim.owner_net = true
	game.sim.owner_lead_ticks = OwnerSession.DEFAULT_LEAD
	game.sim.owner_far_px = FAR_PX
	game.run.log_party = true
	var host_seat: int = members[0] if not members.is_empty() else 0
	if joining:
		host_seat = members[0] if members[0] != side else (members[1] if members.size() > 1 else side)
	game.sim.scripted_monsters = side != host_seat
	owner_transport = OwnerRoomTransport.new(link, seat_ids)
	if joining:
		owner_transport.via_room = true
		ready = false
	owner = OwnerSession.new(game, side, seat_ids.size(), owner_transport, members, joining, host_seat)
	owner.roster = Callable(self, "_roster")
	owner.snapshot_budget = SNAPSHOT_BUDGET
	owner.relevance_px = RELEVANCE_PX
	owner.world_every = WORLD_EVERY
	owner.full_every = FULL_EVERY


## The character in seat `slot` (OwnerSession's `roster`), or null for a seat nobody sits in.
func _roster(slot: int) -> CharacterSheet:
	if _stats.has(slot):
		return _stats[slot]
	if seat_ids[slot] >= 0:
		return sheet_of(seat_ids[slot])
	return null


## The character of player `id`. This player's own is built from the code the
## others got, so every game is the same.
func sheet_of(id: int) -> CharacterSheet:
	if id != link.my_id:
		return link.remotes[id].sheet
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var sheet := CharacterSheet.from_code(link.my_code, rules)
	return sheet if sheet != null else link.my_sheet


## One tick: `local` is this player's packed input. Returns true when the game advanced.
func step(local: int) -> bool:
	if owner != null:
		return _step_owner(local)
	if not ready:
		return false
	var advanced := session.update(local)
	for packet in session.outgoing:
		link.send_descent_packet(packet)
	session.outgoing.clear()
	for owed in session.snapshots:
		link.send_descent_state(seat_ids[owed.side], game.pack(owed.state))
	session.snapshots.clear()
	return advanced


func _step_owner(local: int) -> bool:
	if called_off:
		return false
	owner.update(NetInput.unpack(local))
	if not ready and not owner.joining:
		ready = true
		owner_transport.via_room = false
	return ready


## What a rollback's replay made that the first play of its frame didn't (nothing on the owner's netcode).
func late_events() -> Array[Dictionary]:
	if session != null:
		return session.late_events
	return [] as Array[Dictionary]


func clear_late_events() -> void:
	if session != null:
		session.late_events.clear()


## The game's tick on this machine.
func frame() -> int:
	return session.frame if session != null else game.sim.tick


## This player walks out of the run: the others are told.
func leave() -> void:
	if owner != null:
		owner.leave()


func _on_left(id: int, last: int) -> void:
	var s := seat_ids.find(id)
	if s < 0 or id == link.my_id:
		return
	left.append(id)
	seat_ids[s] = -1
	if owner != null:
		if not owner.joining:
			owner.peer_left(s)
	elif ready:
		session.finish(s, last)
	else:
		_early_lefts.append(Vector2i(s, last))


## Another player (or this one) joins the run: every game seats them at the same frame.
func _on_joined(run_number: int, seat: int, id: int, frame: int, provider: int) -> void:
	if run_number != run_id or id == link.my_id or seat_ids[seat] >= 0:
		return
	seat_ids[seat] = id
	left.erase(id)
	var sheet := sheet_of(id)
	seat_names[seat] = sheet.name
	seat_levels[seat] = sheet.level
	_stats[seat] = sheet
	if owner != null:
		return
	game.sit_at(frame, seat, sheet)
	session.join(seat, frame, provider == link.my_id)


func _on_join_cancelled(run_number: int, seat: int, id: int) -> void:
	if run_number != run_id:
		return
	if id == link.my_id:
		called_off = true
		return
	if seat_ids[seat] == id:
		seat_ids[seat] = -1
	if owner != null:
		if not owner.joining:
			owner.peer_left(seat)
		return
	session.cancel_join(seat)


## A piece of the game this newcomer is handed; with all of them the game is
## read and the session starts at the frame the newcomer sits down at.
func _on_state(index: int, count: int, text: String) -> void:
	if ready or called_off:
		return
	if count != _piece_count:
		_pieces.clear()
		_piece_count = count
	_pieces[index] = text
	if _pieces.size() < count:
		return
	var parts: Array[String] = []
	for k in count:
		parts.append(_pieces[k])
	if owner != null:
		# The kept run of a party being continued, handed over by the room's host: this machine plays it as the host.
		if not owner.start_from("".join(parts)):
			called_off = true
		else:
			ready = true
			owner_transport.via_room = false
		return
	if not game.unpack("".join(parts)):
		called_off = true
		return
	var present: Array = []
	for k in seat_ids.size():
		present.append(game.is_seated(k) or k == side)
	session.begin_joined(join_frame, present)
	ready = true
	for gone in _early_lefts:
		session.finish(gone.x, gone.y)
	_early_lefts.clear()


## The game to keep for the party to continue (the server's "CKPT" text:
## "frame|xp of each seat's kills|game"), or "" when it is not this player's
## to send (the seated player in the lowest seat sends) or nothing is settled,
## and "-" once the run is over.
func checkpoint_text() -> String:
	if not ready or called_off:
		return ""
	if game.over():
		return "-"
	if owner != null:
		# The host's picture is the truth: it sends the game to keep.
		if not owner.is_host():
			return ""
		var count := 0
		for flag in game.run.seated:
			count += 1 if flag else 0
		var each := game.run.xp / maxi(count, 1)
		var shares: Array[String] = []
		for k in seat_ids.size():
			shares.append(str(each if game.run.seated[k] else 0))
		return "%d|%s|%s" % [game.sim.tick, ",".join(PackedStringArray(shares)), game.checkpoint(game.save())]
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			if k != side:
				return ""
			break
	var settled := session.settled_state()
	if settled.is_empty():
		return ""
	var seated_count := 0
	for flag in settled.state.run.seated:
		seated_count += 1 if flag else 0
	var each := int(settled.state.run.xp) / maxi(seated_count, 1)
	var xp: Array[String] = []
	for k in seat_ids.size():
		xp.append(str(each if settled.state.run.seated[k] else 0))
	return "%d|%s|%s" % [settled.frame, ",".join(PackedStringArray(xp)), game.checkpoint(settled.state)]


## The party's players still in the pit, this one included.
func present() -> Array[int]:
	var out: Array[int] = []
	for id in seat_ids:
		if id >= 0:
			out.append(id)
	return out


## The game can't go on: the players' states differ.
func desynced() -> bool:
	return session != null and session.desync_frame >= 0
