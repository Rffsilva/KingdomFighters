class_name OnlineOuting
extends RefCounted
## One online Open World party as this player's game sees it: the setup the host sent, the party's characters (so every
## game is the same), the WorldGame and the PartySession that keeps them in step over the room's link. The world scene
## plays it. It is OnlineSurvivors' smaller twin: four seats, the party that stood at the gate takes them in order, a
## player can walk out (they get up at the frame their inputs end at). Nobody joins an outing under way yet.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The same netcode numbers as a co-op descent (see PartySession).
const INPUT_DELAY := 3
const MAX_PREDICT := 10
const HEAVY_STEP_MS := 6.0
const SAVE_EVERY := 3

## The outing the world scene plays (set by the Online courtyard when the host starts it).
static var current: OnlineOuting
## Set when the party walked through the Hoard Gate: the next press at the Open World gate goes to Skrabba's arena.
static var want_arena := false

var link: WorldLink
## The players who went out together, in seat order.
var ids: Array[int] = []
var seat_ids: Array[int] = [-1, -1, -1, -1]
var seat_names: Array[String] = ["", "", "", ""]
var seat_levels: Array[int] = [1, 1, 1, 1]
## This player's seat.
var side := 0
var run_id := 0
var region := WorldGame.REGION_SCRAPMOOR
var monster_level := 1
var seed_value := 1
var game: WorldGame
var session: PartySession
## What the Online courtyard is rebuilt from when the outing is left: {code, account, kingdom, slot}.
var resume := {}
## The ids of the players who have left the outing.
var left: Array[int] = []


## `setup`: what WorldLink.descent_started gave; `party_ids`: the player in each seat.
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}) -> void:
	link = world_link
	resume = resume_info
	run_id = int(setup.get("run", 0))
	region = int(setup.level)
	monster_level = int(setup.monster_level)
	seed_value = int(setup.seed)
	for k in mini(party_ids.size(), seat_ids.size()):
		seat_ids[k] = party_ids[k]
	for id in party_ids:
		if id >= 0:
			ids.append(id)
	side = ids.find(link.my_id)
	var sheets: Array = []
	for k in seat_ids.size():
		if seat_ids[k] < 0:
			sheets.append(null)
			continue
		var sheet := sheet_of(seat_ids[k])
		seat_names[k] = sheet.name
		seat_levels[k] = sheet.level
		sheets.append(sheet)
	var world_run := WorldRun.new(WorldRun.ARENA if region == WorldGame.REGION_ARENA else WorldRun.REGIONS[0], seed_value, monster_level)
	game = WorldGame.new(world_run, sheets)
	var present: Array = []
	for k in seat_ids.size():
		present.append(seat_ids[k] >= 0)
	session = PartySession.new(game, side, seat_ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY, present)
	session.heavy_step_ms = HEAVY_STEP_MS
	link.release_listeners()
	link.descent_packet.connect(func(packet: String): session.receive(packet))
	link.descent_left.connect(_on_left)


## The character of player `id`. This player's own is built from the code the others got, so every game is the same.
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
	session.snapshots.clear()
	return advanced


func _on_left(id: int, last: int) -> void:
	var s := seat_ids.find(id)
	if s < 0 or id == link.my_id:
		return
	left.append(id)
	seat_ids[s] = -1
	session.finish(s, last)


## The party's players still out, this one included.
func present() -> Array[int]:
	var out: Array[int] = []
	for id in seat_ids:
		if id >= 0:
			out.append(id)
	return out


## The game can't go on: the players' states differ.
func desynced() -> bool:
	return session.desync_frame >= 0
