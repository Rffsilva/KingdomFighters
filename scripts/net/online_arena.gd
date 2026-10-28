class_name OnlineArena
extends RefCounted
## One online Arena party as this player's game sees it: the setup the host
## sent, the party's fighters built from the characters everybody sent (so every
## game is the same), the ArenaGame and the PartySession that keeps them in
## step over the room's link. The Arena party scene plays it. It is the co-op
## descent's twin (OnlineDescent): four seats, the party that stood in the
## Arena's yard sits in the first; a player can join a run in progress (the host
## picks the frame, every game seats them there, a provider sends the game as
## text) or walk out (they get up at the frame their inputs end at).

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Frames between a press and the game seeing it, the most played on a guess
## before the session waits, and how often the game is saved (see PartySession):
## the same as a co-op descent's.
const INPUT_DELAY := 3
const MAX_PREDICT := 10
const SAVE_EVERY := 3

## The party the Arena scene plays (set by the Online courtyard when the host starts the run).
static var current: OnlineArena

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
## The race (an index of ArenaConfig.races), the monsters' level, the difficulty and the seed.
var race_index := 0
var monster_level := 1
var mode := 0
var seed_value := 1
var game: ArenaGame
var session: PartySession
## What the Online courtyard is rebuilt from when the Arena is left:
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
	race_index = int(setup.level)
	monster_level = int(setup.monster_level)
	mode = int(setup.mode)
	seed_value = int(setup.seed)
	for k in mini(party_ids.size(), seat_ids.size()):
		seat_ids[k] = party_ids[k]
	for id in party_ids:
		if id >= 0:
			ids.append(id)
	side = int(setup.seat) if joining else ids.find(link.my_id)
	var presets: Array[FighterStats] = []
	for k in seat_ids.size():
		if seat_ids[k] < 0:
			continue
		var sheet := sheet_of(seat_ids[k])
		seat_names[k] = sheet.name
		seat_levels[k] = sheet.level
		var stats := ArenaGame.player_stats(sheet.to_preset(CATALOG.presets, BASE))
		_stats[k] = stats
		if not joining or seat_ids[k] != link.my_id:
			presets.append(stats)
	var present: Array = []
	for k in seat_ids.size():
		present.append(seat_ids[k] >= 0 and not joining)
	if joining:
		# The game starts with nobody seated; the party's comes in as text.
		game = ArenaGame.new([] as Array[FighterStats], race_index, monster_level, seed_value, mode)
		game.sit_at(join_frame, side, _stats[side])
		ready = false
	else:
		game = ArenaGame.new(presets, race_index, monster_level, seed_value, mode)
	session = PartySession.new(game, side, seat_ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY, present)
	link.release_listeners()
	link.descent_packet.connect(func(packet: String): session.receive(packet))
	link.descent_left.connect(_on_left)
	link.descent_joined.connect(_on_joined)
	link.descent_join_cancelled.connect(_on_join_cancelled)
	link.descent_state.connect(_on_state)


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


func _on_left(id: int, last: int) -> void:
	var s := seat_ids.find(id)
	if s < 0 or id == link.my_id:
		return
	left.append(id)
	seat_ids[s] = -1
	if ready:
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
	_stats[seat] = ArenaGame.player_stats(sheet.to_preset(CATALOG.presets, BASE))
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
	var seat_stats := {}
	for k in seat_ids.size():
		if k != side and seat_ids[k] >= 0:
			seat_stats[k] = _stats[k]
	if not game.unpack("".join(parts), seat_stats):
		called_off = true
		return
	var present: Array = []
	for k in seat_ids.size():
		present.append(game.waves.seated[k] or k == side)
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
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			if k != side:
				return ""
			break
	var settled := session.settled_state()
	if settled.is_empty():
		return ""
	var xp: Array[String] = []
	for k in seat_ids.size():
		xp.append(str(int(settled.state.waves.kill_xp[k])))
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
	return session.desync_frame >= 0
