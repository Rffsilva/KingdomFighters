class_name OnlineDescent
extends RefCounted
## One co-op descent as this player's game sees it: the dungeon the host
## started (DungeonRun from the setup it sent), the party's fighters built
## from the characters everybody sent (so every game is the same), the
## DungeonGame and the PartySession that keeps them in step over the room's
## link. The dungeon scene plays it; `DungeonRun.online` hands it over, with
## what the Online courtyard needs to be put back when the party is done.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## Frames between a press and the game seeing it, and the most played on a
## guess before the session waits. A little more than a duel's: the packets go
## through the host, and a rollback of a dungeon is dear.
const INPUT_DELAY := 3
const MAX_PREDICT := 10
## The game is saved every this many frames (see PartySession).
const SAVE_EVERY := 3

var link: WorldLink
var run: DungeonRun
## Player ids in party order; this player's side is the index of `my_id`.
var ids: Array[int] = []
var side := 0
var game: DungeonGame
var session: PartySession
## What the Online courtyard is rebuilt from when the dungeon is left:
## {code, account, kingdom, slot}.
var resume := {}
## The ids of the players who have left the dungeon.
var left: Array[int] = []


## `setup`: what WorldLink.descent_started gave; `party_ids`: who goes.
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}) -> void:
	link = world_link
	ids.assign(party_ids)
	side = ids.find(link.my_id)
	resume = resume_info
	var members: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for id in ids:
		var sheet := sheet_of(id)
		members.append({"name": sheet.name, "level": sheet.level, "archetype": sheet.archetype})
		presets.append(sheet.to_preset(CATALOG.presets, BASE))
	run = DungeonRun.new(DungeonRun.THEMES[setup.theme], setup.level, setup.seed, members, setup.monster_level)
	run.mode = setup.mode
	run.online = self
	game = DungeonGame.new(run, presets)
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


## One tick: `local` is this player's packed input. Returns true when the
## game advanced.
func step(local: int) -> bool:
	var advanced := session.update(local)
	for packet in session.outgoing:
		link.send_descent_packet(packet)
	session.outgoing.clear()
	return advanced


func _on_left(id: int, last: int) -> void:
	var s := ids.find(id)
	if s < 0 or id == link.my_id:
		return
	left.append(id)
	session.finish(s, last)


## The party's players still down there, this one included.
func present() -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		if id == link.my_id or not left.has(id):
			out.append(id)
	return out


## The game can't go on: the players' states differ.
func desynced() -> bool:
	return session.desync_frame >= 0
