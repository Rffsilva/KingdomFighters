class_name OnlineDescent
extends RefCounted
## One co-op descent as this player's game sees it: the dungeon the host
## started (DungeonRun from the setup it sent), the party's fighters built
## from the characters everybody sent (so every game is the same), the
## DungeonGame and the session that keeps them in step over the room's link:
## OwnerSession (the default: every machine plays its own fighter and the host
## the monsters, nothing rewinds) or PartySession (rollback, `?kf_net=rollback`,
## see PartyNet). Both sit behind the same small surface (`step`, `ready`,
## `desynced`, `late_events`, `checkpoint_text`, `leave`) so the scene has no
## branch of its own. The dungeon scene plays it; `DungeonRun.online` hands it over, with
## what the Online courtyard needs to be put back when the party is done.
##
## The game has four seats (DungeonRun.MAX_PARTY). The party that went down
## sits in the first seats; the others are empty until someone joins. A player
## can join a run in progress, or come back to it after a disconnect: the host
## picks the frame the newcomer sits down at, every game applies it there, the
## party waits at that frame, and one of them (the provider) sends the
## newcomer the game as text. A player who leaves gets up at the frame their
## inputs end at.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Frames between a press and the game seeing it, and the most played on a
## guess before the session waits. A little more than a duel's: the packets go
## through the host, and a rollback of a dungeon is dear.
const INPUT_DELAY := 3
const MAX_PREDICT := 10
## A frame costing more than this (ms) makes the party's delay grow (PartySession).
const HEAVY_STEP_MS := 6.0
## The game is saved every this many frames (see PartySession).
const SAVE_EVERY := 3

var link: WorldLink
var run: DungeonRun
## The players who went down together, in seat order (the party at the start;
## for a newcomer, whoever sat in the seats when they came).
var ids: Array[int] = []
## The player in each seat now, or -1, and the name of whoever sat there last.
var seat_ids: Array[int] = [-1, -1, -1, -1]
var seat_names: Array[String] = ["", "", "", ""]
## This player's seat.
var side := 0
## The room's number for this run.
var run_id := 0
var game: DungeonGame
## The rollback session (null when the owner decides, see `owner`).
var session: PartySession
## The session where the owner decides (null on rollback netcode).
var owner: OwnerSession
var owner_transport: OwnerRoomTransport
## What the Online courtyard is rebuilt from when the dungeon is left:
## {code, account, kingdom, slot}.
var resume := {}
## The ids of the players who have left the dungeon.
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


## `setup`: what WorldLink.descent_started gave; `party_ids`: the player in
## each seat (a newcomer is told all four, -1 for an empty seat).
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}) -> void:
	link = world_link
	resume = resume_info
	run_id = int(setup.get("run", 0))
	join_frame = int(setup.get("join_frame", -1))
	var joining := join_frame >= 0
	for k in mini(party_ids.size(), seat_ids.size()):
		seat_ids[k] = party_ids[k]
	for id in party_ids:
		if id >= 0:
			ids.append(id)
	side = int(setup.seat) if joining else ids.find(link.my_id)
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for k in seat_ids.size():
		if seat_ids[k] < 0:
			continue
		var sheet := sheet_of(seat_ids[k])
		seat_names[k] = sheet.name
		members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		var stats := DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE))
		_stats[k] = stats
		if not joining or seat_ids[k] != link.my_id:
			presets.append(stats)
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, members, setup.monster_level)
	run.mode = setup.mode
	run.seats = DungeonRun.MAX_PARTY
	run.made_for = int(setup.get("made_for", 0))
	run.online = self
	link.release_listeners()
	if PartyNet.use_owner():
		_start_owner(joining)
	else:
		_start_rollback(joining, presets)
	link.descent_left.connect(_on_left)


func _start_rollback(joining: bool, presets: Array[FighterStats]) -> void:
	var present: Array = []
	for k in seat_ids.size():
		present.append(seat_ids[k] >= 0 and not joining)
	if joining:
		# The game starts with nobody seated; the party's comes in as text.
		game = DungeonGame.new(run, [] as Array[FighterStats], true)
		game.sit_at(join_frame, side, _stats[side])
		ready = false
	else:
		game = DungeonGame.new(run, presets, true)
	session = PartySession.new(game, side, seat_ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY, present)
	session.heavy_step_ms = HEAVY_STEP_MS
	link.descent_packet.connect(func(packet: String): session.receive(packet))
	link.descent_joined.connect(_on_joined)
	link.descent_join_cancelled.connect(_on_join_cancelled)
	link.descent_state.connect(_on_state)


## OwnerSession: this machine's game has its own fighter and a replica of every other; the machine of the lowest seat
## is the host. A newcomer builds a game with nobody in it and waits for the host's (HELLO, then the game as text).
func _start_owner(joining: bool) -> void:
	var presets: Array[FighterStats] = []
	var members: Array = []
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			members.append(k)
			if not joining:
				presets.append(_stats[k])
	game = OwnerSession.make_game(run, presets, side, true, OwnerSession.DEFAULT_LEAD)
	owner_transport = OwnerRoomTransport.new(link, seat_ids)
	var host_seat: int = members[0] if not members.is_empty() else 0
	if joining:
		host_seat = members[0] if members[0] != side else (members[1] if members.size() > 1 else side)
		owner_transport.via_room = true
		ready = false
	owner = OwnerSession.new(game, side, seat_ids.size(), owner_transport, members, joining, host_seat)
	owner.roster = Callable(self, "_roster")
	link.descent_joined.connect(_on_joined)
	link.descent_join_cancelled.connect(_on_join_cancelled)
	link.descent_state.connect(_on_state)


## The character in seat `slot` (OwnerSession's `roster`): the player's own, or the plain fighter of an empty seat.
func _roster(slot: int) -> FighterStats:
	if _stats.has(slot):
		return _stats[slot]
	return DungeonGame.player_stats(BASE.duplicate())


## The character of player `id`. This player's own is built from the code the
## others got, so every game is the same.
func sheet_of(id: int) -> CharacterSheet:
	if id != link.my_id:
		return link.remotes[id].sheet
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var sheet := CharacterSheet.from_code(link.my_code, rules)
	return sheet if sheet != null else link.my_sheet


## One tick: `local` is this player's packed input. Returns true when the
## game advanced.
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


## What a rollback's replay made that the first play of its frame didn't (nothing on the owner's netcode: nothing replays).
func late_events() -> Array[Dictionary]:
	if session != null:
		return session.late_events
	return [] as Array[Dictionary]


func clear_late_events() -> void:
	if session != null:
		session.late_events.clear()


## The game's tick (frame) on this machine.
func frame() -> int:
	return session.frame if session != null else game.sim.tick


## This player walks out of the dungeon: the others are told (the room's goodbye does the same for the rollback netcode).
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


## Another player (or this one) joins the run: every game seats them at the
## same frame (the owner's netcode: the host seats them when their HELLO comes).
func _on_joined(run_number: int, seat: int, id: int, frame: int, provider: int) -> void:
	if run_number != run_id or id == link.my_id or seat_ids[seat] >= 0:
		return
	seat_ids[seat] = id
	left.erase(id)
	var sheet := sheet_of(id)
	seat_names[seat] = sheet.name
	_stats[seat] = DungeonGame.player_stats(sheet.to_preset(CATALOG.presets, BASE))
	if owner != null:
		return
	game.sit_at(frame, seat, _stats[seat])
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
		# The kept game of a dungeon being continued, handed over by the room's host: this machine is where it goes on.
		if not owner.start_from("".join(parts)):
			called_off = true
		else:
			ready = true
			owner_transport.via_room = false
		return
	var seat_stats := {}
	for k in seat_ids.size():
		if k != side and seat_ids[k] >= 0:
			seat_stats[k] = _stats[k]
	if not game.unpack("".join(parts), seat_stats):
		called_off = true
		return
	var present: Array = []
	for k in seat_ids.size():
		present.append(game.runner.seated[k] or k == side)
	session.begin_joined(join_frame, present)
	ready = true
	for gone in _early_lefts:
		session.finish(gone.x, gone.y)
	_early_lefts.clear()


## The game to keep for the party to continue (the server's "CKPT" text:
## "frame|xp of each seat's kills|game"), or "" when it is not this player's
## to send (the seated player in the lowest seat sends) or nothing is settled,
## and "-" once the dungeon is lost (a won one is kept, for its chests).
func checkpoint_text() -> String:
	if not ready or called_off:
		return ""
	if owner != null:
		# The host's picture is the truth: it sends the game to keep.
		if game.runner.failed:
			return "-"
		if not owner.is_host():
			return ""
		var kills: Array[String] = []
		for k in seat_ids.size():
			kills.append(str(int(game.runner.kill_xp[k])))
		return "%d|%s|%s" % [game.sim.tick, ",".join(PackedStringArray(kills)), game.checkpoint(game.save())]
	# Lost: nothing to enter. Won: the game is kept like any other (the live
	# dungeon waits for the chests of the members who haven't opened theirs).
	if game.runner.failed:
		return "-"
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			if k != side:
				return ""
			break
	var settled := session.settled_state()
	if settled.is_empty() or (game.runner.finished and not settled.state.runner.finished):
		return ""
	var xp: Array[String] = []
	for k in seat_ids.size():
		xp.append(str(int(settled.state.runner.kill_xp[k])))
	return "%d|%s|%s" % [settled.frame, ",".join(PackedStringArray(xp)), game.checkpoint(settled.state)]


## The party's players still down there, this one included.
func present() -> Array[int]:
	var out: Array[int] = []
	for id in seat_ids:
		if id >= 0:
			out.append(id)
	return out


## The game can't go on: the players' states differ.
func desynced() -> bool:
	return session != null and session.desync_frame >= 0
