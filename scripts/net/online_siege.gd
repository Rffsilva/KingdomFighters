class_name OnlineSiege
extends RefCounted
## One online siege as this player's game sees it (docs/design/battles.md, Online lanes): the setup the host sent (the
## threat, the seed and the kit: the Kingdom's soldiers and the castle's effects from the server), the party's
## characters (so every game is the same), the BattleGame and the PartySession that keeps them in step over the room's
## link. The battle scene plays it. It is OnlineOuting's twin with three seats and no late joining: the player who
## pressed Defend sits in seat 0 (the middle lane), the others in the order the host listed them; a player who walks out
## lies down at the frame their inputs end at and their lane holds.
##
## Two netcodes (PartyNet): where the owner decides (the default) every machine plays its own game with its own
## fighter and a replica of every other, and the machine of the lowest seat decides the soldiers of both sides, the
## gate, the orders taken, the clock and the end (`OwnerSession`, BattleGame's owner_* calls); on the rollback netcode
## (`?kf_net=rollback`) the party's games are kept in step by inputs (`PartySession`).
##
## The Kingdom is settled once on the server: `settler()` says whether it is this player's game that reports (the
## starter, or the lowest seat still in the siege if the starter left); `report` sends it, once.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The same netcode numbers as the other parties (see PartySession).
const INPUT_DELAY := 3
const MAX_PREDICT := 10
const HEAVY_STEP_MS := 6.0
const SAVE_EVERY := 3
## OwnerSession's numbers for a siege: how often the host tells the world (ticks), the most soldiers one snapshot lists
## (the army and the attackers do not fit; the nearest and the longest unheard first), how near a soldier must be for its
## attack start to be sent, and how far from this player's fighter a free soldier is not played here.
const WORLD_EVERY := 60
const SNAPSHOT_BUDGET := 32
const RELEVANCE_PX := 900
const FAR_PX := 600

## The siege the battle scene plays (set by the Online courtyard when the host starts it).
static var current: OnlineSiege

var link: WorldLink
## The players who went out together, in seat order.
var ids: Array[int] = []
var seat_ids: Array[int] = [-1, -1, -1]
var seat_names: Array[String] = ["", "", ""]
var seat_levels: Array[int] = [1, 1, 1]
## This player's seat.
var side := 0
var run_id := 0
var threat := 1
var seed_value := 1
var kit := {}
## "defend" or "attack": the kit's mode, a defence when it says none.
var mode: StringName = BattleRunner.MODE_DEFEND
## A territory's defence: the kit's `outpost` (see BattleGame.outpost_of), empty for the castle's.
var outpost := {}
var game: BattleGame
## The rollback session (null when the owner decides, see `owner`).
var session: PartySession
## The session where the owner decides (PartyNet): null on the rollback netcode.
var owner: OwnerSession
var owner_transport: OwnerRoomTransport
## What the Online courtyard is rebuilt from when the siege is left: {code, account, kingdom, slot}.
var resume := {}
## The siege marched from the throne room's map table: leaving it brings the player back there.
var from_throne := false
## The ids of the players who have left the siege.
var left: Array[int] = []
## The Kingdom's settling was sent (by this game), once.
var reported := false

var _stats := {}


## `setup`: what WorldLink.descent_started gave; `party_ids`: the player in each seat. `config`: a siege config of its
## own (tests); the Kingdom's by default.
func _init(world_link: WorldLink, setup: Dictionary, party_ids: Array, resume_info := {}, config: BattleConfig = null) -> void:
	link = world_link
	resume = resume_info
	run_id = int(setup.get("run", 0))
	threat = int(setup.monster_level)
	seed_value = int(setup.seed)
	kit = setup.get("kit", {})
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
	link.release_listeners()
	if PartyNet.use_owner():
		_start_owner(sheets, config)
	else:
		_start_rollback(sheets, config)
	mode = game.mode
	outpost = game.outpost
	threat = game.threat
	link.descent_left.connect(_on_left)


func _start_rollback(sheets: Array, config: BattleConfig) -> void:
	game = BattleGame.new(seed_value, threat, &"", sheets, kit, config)
	var present: Array = []
	for k in seat_ids.size():
		present.append(seat_ids[k] >= 0)
	session = PartySession.new(game, side, seat_ids.size(), INPUT_DELAY, MAX_PREDICT, SAVE_EVERY, present)
	session.heavy_step_ms = HEAVY_STEP_MS
	link.descent_packet.connect(func(packet: String): session.receive(packet))


## OwnerSession: this machine's game has its own fighter and a replica of every other; the machine of the lowest seat is
## the host (soldiers, gate, orders, end).
func _start_owner(sheets: Array, config: BattleConfig) -> void:
	var members: Array = []
	for k in seat_ids.size():
		if seat_ids[k] >= 0:
			members.append(k)
	game = BattleGame.new(seed_value, threat, &"", sheets, kit, config, side)
	var host_seat: int = members[0] if not members.is_empty() else 0
	game.sim.scripted_monsters = side != host_seat
	game.sim.owner_far_px = FAR_PX
	owner_transport = OwnerRoomTransport.new(link, seat_ids)
	owner = OwnerSession.new(game, side, seat_ids.size(), owner_transport, members, false, host_seat)
	owner.roster = Callable(self, "_roster")
	owner.world_every = WORLD_EVERY
	owner.snapshot_budget = SNAPSHOT_BUDGET
	owner.relevance_px = RELEVANCE_PX


## The character in seat `slot` (OwnerSession's `roster`), or null for a seat nobody sits in.
func _roster(slot: int) -> FighterStats:
	return WorldGame.stats_of(sheet_of(seat_ids[slot])) if seat_ids[slot] >= 0 else null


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


## This player walks out of the siege: the others are told.
func leave() -> void:
	if owner != null:
		owner.leave()


## The character of player `id`. This player's own is built from the code the others got, so every game is the same.
func sheet_of(id: int) -> CharacterSheet:
	if id != link.my_id:
		return link.remotes[id].sheet
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var sheet := CharacterSheet.from_code(link.my_code, rules)
	return sheet if sheet != null else link.my_sheet


## One tick: `local` is this player's packed input. Returns true when the game advanced.
func step(local: int) -> bool:
	if owner != null:
		owner.update(NetInput.unpack(local))
		return not owner.left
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
	if owner != null:
		owner.peer_left(s)
	else:
		session.finish(s, last)


## The party's players still in the siege, this one included.
func present() -> Array[int]:
	var out: Array[int] = []
	for id in seat_ids:
		if id >= 0:
			out.append(id)
	return out


## Whether this player's game settles the Kingdom: the starter's, or the lowest seat still in the siege.
func settler() -> bool:
	for id in seat_ids:
		if id >= 0:
			return id == link.my_id
	return false


## The settling goes to the server (once, only from the settler): the Kingdom's `won` and the soldiers `lost` by kind.
## Returns whether it was sent.
func report(won: bool, lost: Dictionary) -> bool:
	if reported or not settler():
		return false
	reported = true
	var parts: Array[String] = []
	for kind in lost:
		parts.append("%s:%d" % [kind, int(lost[kind])])
	link.ask_server("SIEGE|%d|%s" % [1 if won else 0, ",".join(PackedStringArray(parts))])
	return true


## The game can't go on: the players' states differ.
func desynced() -> bool:
	return session != null and session.desync_frame >= 0
