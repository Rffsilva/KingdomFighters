class_name OnlineArena
extends RefCounted
## One online Arena party as this player's game sees it: the setup the host
## sent, the party's fighters built from the characters everybody sent (so every
## game is the same), the ArenaGame and the PartySession that keeps them in
## step over the room's link. The Arena party scene plays it. It is the
## co-op descent's shape (OnlineDescent) without joining in progress or kept
## games: the party that stood in the Arena's yard goes in together, a player
## who walks out (or is cut off) leaves their seat, and the run ends when the
## rest fall.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Frames between a press and the game seeing it, and the most played on a guess
## before the session waits (the same as a co-op descent's).
const INPUT_DELAY := 3
const MAX_PREDICT := 10
const SAVE_EVERY := 3

var link: WorldLink
## The players who went in together, in seat order.
var ids: Array[int] = []
## The player in each seat now, or -1, and the name of whoever sat there.
var seat_ids: Array[int] = []
var seat_names: Array[String] = []
var levels: Array[int] = []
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


## `setup`: what WorldLink.descent_started gave; `party_ids`: the players who went in.
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}) -> void:
	link = world_link
	resume = resume_info
	run_id = int(setup.get("run", 0))
	race_index = int(setup.level)
	monster_level = int(setup.monster_level)
	mode = int(setup.mode)
	seed_value = int(setup.seed)
	for id in party_ids:
		if id >= 0:
			ids.append(id)
	side = ids.find(link.my_id)
	var presets: Array[FighterStats] = []
	for id in ids:
		var sheet := sheet_of(id)
		seat_ids.append(id)
		seat_names.append(sheet.name)
		levels.append(sheet.level)
		presets.append(ArenaGame.player_stats(sheet.to_preset(CATALOG.presets, BASE)))
	game = ArenaGame.new(presets, race_index, monster_level, seed_value, mode)
	session = PartySession.new(game, side, ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY)
	link.release_listeners()
	link.descent_packet.connect(func(packet: String): session.receive(packet))
	link.descent_left.connect(_on_left)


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
	var advanced := session.update(local)
	for packet in session.outgoing:
		link.send_descent_packet(packet)
	session.outgoing.clear()
	return advanced


func _on_left(id: int, last: int) -> void:
	var s := seat_ids.find(id)
	if s < 0 or id == link.my_id:
		return
	left.append(id)
	seat_ids[s] = -1
	session.finish(s, last)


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
