class_name WorldGame
extends RefCounted
## An online Open World party as one deterministic game the PartySession can save and step (docs/design/goblin-lands.md,
## Online): the outing's map, the CombatSim with the four seats' fighters and the soldiers the WorldRunner brings in,
## and the runner itself (camps, patrols, field bosses, the god's fight). It has the shape of DungeonGame: seats the
## party's players sit in, a player who leaves gets up at the frame their inputs end at. Every player's game builds the
## same one from the same WorldRun and the same characters, so it is the same everywhere (integers only).
##
## Fighter `seat` of the sim is the player of that seat; the soldiers come after the four. A player can join an outing
## under way: the game is sent to them as text (`pack`, `unpack`, the soldiers' stats made again from the runner's
## recipes) and everybody sits them down at the same frame (`sit_at`).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const SEATS := DungeonRun.MAX_PARTY
## A run's `theme` in a descent setup that stands for the Open World (the dungeons are the indexes of
## DungeonRun.THEMES, 101 is Survivors).
const WORLD_KIND := 102
## The setup's `level` says which region: an index of WorldRun.ALL (0 the Scrapmoor, 1 its god's arena; a new
## region adds its zone and its arena at the end of ALL, nothing here changes).
const REGION_SCRAPMOOR := 0
const REGION_ARENA := 1
## Where an empty seat's fighter waits (pixels past the map's corner).
const AWAY_PX := 9000
## How long a fallen party lies before the game stands it up at the outpost.
const FALL_TICKS := 150

var run: WorldRun
var map: WorldMap
var sim: CombatSim
var runner: WorldRunner
var _empty: Array[FighterStats] = []
## Tick -> [seat] of the players who get up at that tick. Not part of the saved state: a game that goes back plays
## them again.
var _gets_up := {}
## Tick -> {seat: stats} of the players who sit down at that tick.
var _sits := {}
## Ticks left of a fall (0: the party stands).
var fall_left := 0
## Events of the game itself (the party stood up) for the scene.
var events: Array[Dictionary] = []
## Party netcode (OwnerSession): this machine's seat (-1: the rollback netcode or a solo game).
var owner_own := -1
## The slot of each fighter the host last told about (the object it was in then): a new object is a new fighter.
var _ids := {}
var _slot_ver := {}
var _slot_count := 0


## The stats a player's character plays the outing with.
static func stats_of(sheet: CharacterSheet) -> FighterStats:
	var stats: FighterStats = sheet.to_preset(CATALOG.presets, BASE)
	stats.refill_on_ko = false
	stats.replica = false
	return stats


## `sheets`: each player's character in seat order (null leaves a seat empty). `made_for`: how many the map is made for
## (a newcomer's game has no sheets yet but must make the same map).
func _init(world_run: WorldRun, sheets: Array, made_for := 0, own_seat := -1) -> void:
	run = world_run
	owner_own = own_seat
	var count := 0
	var lead: CharacterSheet = null
	for sheet in sheets:
		if sheet != null:
			count += 1
			if lead == null:
				lead = sheet
	map = run.make_map(maxi(made_for if made_for > 0 else count, 1), lead)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	sim = CombatSim.new(config, run.seed_value)
	sim.cache_stats = true
	var players: Array[int] = []
	var level := 1
	for i in SEATS:
		_empty.append(_empty_seat())
		if i < sheets.size() and sheets[i] != null:
			var stats := stats_of(sheets[i])
			stats.replica = own_seat >= 0 and i != own_seat
			level = maxi(level, sheets[i].level)
			players.append(sim.add_fighter(stats, map.spawn + Vector2i(60 * players.size(), 0), 2))
		else:
			players.append(sim.add_fighter(_empty[i], Vector2i(AWAY_PX, AWAY_PX), 2))
			_stand_down(players[i])
	runner = WorldRunner.new(map, sim, players, level)
	for i in SEATS:
		runner.seated[i] = i < sheets.size() and sheets[i] != null


## An empty seat's fighter: harmless, down, out of the way.
func _empty_seat() -> FighterStats:
	var stats := BASE.duplicate()
	stats.replica = true
	stats.refill_on_ko = false
	return stats


func _stand_down(slot: int) -> void:
	var f := sim.fighters[slot]
	f.health_milli = 0
	f.status = FighterState.Status.KO


## One tick: `inputs[i]` is seat i's.
func step(inputs: Array[SimInput]) -> void:
	events.clear()
	_seat_changes()
	for seat in SEATS:
		if seat < inputs.size() and inputs[seat] != null and inputs[seat].restock and runner.seated[seat]:
			runner.restock_from_pool(runner.players[seat])
		if seat < inputs.size() and inputs[seat] != null and inputs[seat].flame and runner.seated[seat]:
			runner.ride_flame(runner.players[seat])
	runner.step()
	_fall()
	sim.step(inputs)


## A whole party down on the moor lies a while, then wakes at the outpost (the god's arena ends the outing instead).
func _fall() -> void:
	if not runner.failed or map.arena:
		return
	if fall_left == 0:
		fall_left = FALL_TICKS
	fall_left -= 1
	if fall_left == 0:
		runner.respawn_party()
		events.append({"type": "stood_up"})


func place_of(seat: int) -> Vector3i:
	var f := sim.fighters[runner.players[seat]]
	return Vector3i(f.pos.x, f.pos.y, f.facing)


## Puts seat `seat`'s character where its own player's game had it (PartySession: a player's own character never
## rewinds).
func put(seat: int, place: Vector3i) -> void:
	var f := sim.fighters[runner.players[seat]]
	f.pos = Vector2i(place.x, place.y)
	f.facing = place.z


## What the last step made: the sim's events and the runner's.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(runner.events)
	out.append_array(events)
	return out


func save() -> Dictionary:
	# The sim's events are the last step's: a yard's mechanic reads them (a hit on a moss patch), so a rollback must
	# bring back the events of the frame it returns to, not those of the frame it came from.
	return {"sim": sim.save_state(), "runner": runner.save(), "fall": fall_left, "events": sim.events.duplicate(true)}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	runner.load(state.runner)
	fall_left = state.fall
	sim.events.clear()
	sim.events.append_array(state.get("events", []))


## The player in `seat` is gone from tick `tick` on.
func get_up_at(tick: int, seat: int) -> void:
	if not _gets_up.has(tick):
		_gets_up[tick] = []
	if not seat in _gets_up[tick]:
		_gets_up[tick].append(seat)


func _seat_changes() -> void:
	if _gets_up.has(sim.tick):
		var seats: Array = _gets_up[sim.tick]
		seats.sort()
		for seat in seats:
			_vacate(seat)
	if _sits.has(sim.tick):
		var seats: Array = _sits[sim.tick].keys()
		seats.sort()
		for seat in seats:
			_sit(seat, _sits[sim.tick][seat])


func _vacate(seat: int) -> void:
	var slot := runner.players[seat]
	var blank := FighterState.new(_empty[seat], sim.rules)
	blank.pos = Vector2i(AWAY_PX, AWAY_PX) * CombatSim.UNITS_PER_PX
	blank.facing = 2
	StateUtil.write(sim.fighters[slot], StateUtil.read(blank))
	_stand_down(slot)
	runner.seated[seat] = false


## The player with `stats` sits in `seat` from tick `tick` on.
func sit_at(tick: int, seat: int, stats: FighterStats) -> void:
	if not _sits.has(tick):
		_sits[tick] = {}
	_sits[tick][seat] = stats


## Takes back `seat`'s arrival at `tick`.
func cancel_sit(tick: int, seat: int) -> void:
	if _sits.has(tick):
		_sits[tick].erase(seat)


func _sit(seat: int, stats: FighterStats) -> void:
	var slot := runner.players[seat]
	stats.team = WorldRunner.PLAYER_TEAM
	var fresh := FighterState.new(stats, sim.rules)
	fresh.pos = _arrival(seat) * CombatSim.UNITS_PER_PX
	fresh.facing = 2
	StateUtil.write(sim.fighters[slot], StateUtil.read(fresh))
	runner.seated[seat] = true


## Where a newcomer appears: beside the first fighter still standing, else at the outpost.
func _arrival(seat: int) -> Vector2i:
	for p in seated_players():
		var f := sim.fighters[runner.players[p]]
		if p != seat and f.status != FighterState.Status.KO:
			return f.pos / CombatSim.UNITS_PER_PX + Vector2i(60 * (seat + 1), 0)
	return map.spawn + Vector2i(60 * seat, 0)


func is_seated(seat: int) -> bool:
	return runner.seated[seat]


func seated_players() -> Array[int]:
	var out: Array[int] = []
	for i in SEATS:
		if runner.seated[i]:
			out.append(i)
	return out


## The saved state `saved` (what `save()` made) as text for a player who joins.
func pack(saved: Dictionary) -> String:
	return StateCodec.pack({"sim": saved.sim, "runner": WorldRunner.packable(saved.runner), "fall": saved.fall})


## Puts the game of `text` (from `pack`) into this one, built from the same run: the soldiers are made again from the
## runner's recipes. `seat_stats`: seat -> the stats of the players in their seats. False when the text doesn't fit.
func unpack(text: String, seat_stats: Dictionary) -> bool:
	var blob := StateCodec.unpack(text)
	if blob.is_empty() or not blob.has("sim") or not blob.has("runner"):
		return false
	var saved: Dictionary = blob.sim
	var packed: Dictionary = StateCodec.fill(blob.runner, sim.rules, null)
	var recipes: Dictionary = packed.vars.recipes
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		# A parked slot has no recipe: any stats do, the next soldier replaces them.
		var stats: FighterStats = runner.stats_for(recipes[i]) if recipes.has(i) else _empty_seat()
		sim.add_fighter(stats, Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	runner.load(packed)
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
		if i < SEATS:
			own = seat_stats.get(i, _empty[i]) if runner.seated[i] else _empty[i]
			own.team = WorldRunner.PLAYER_TEAM
			sim.fighters[i].stats = own
		StateCodec.write(sim.fighters[i], StateCodec.fill(saved.fighters[i], sim.rules, own))
	sim.projectiles.clear()
	for entry in saved.projectiles:
		var p := ProjectileState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.projectiles.append(p)
	sim.pickups.clear()
	for entry in saved.pickups:
		var p := PickupState.new()
		StateCodec.write(p, StateCodec.fill(entry, sim.rules, null))
		sim.pickups.append(p)
	sim.gold = saved.gold
	sim.events.clear()
	fall_left = int(blob.fall)
	return true


## Whether the outing is over for the whole party (everyone fell in the arena, or the runner failed).
func over() -> bool:
	return runner.failed


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d|%d" % [sim.snapshot(), runner.checksum(), fall_left]).hash()


# --- The party where the owner decides (OwnerSession; docs/design/online-combat.md, docs/design/open-world.md) ---
# The host decides what is shared: the camps and patrols and the ambush, the field bosses' and gods' scripts, every
# soldier (its Health, its AI), kills, XP, the fall and the standing up. Each player's machine decides its own fighter,
# the hits it takes (a soldier's painted attack is played here from the host's start), its own chests, its own restock
# and the Soak Spring. A hazard of a yard (mud, a trap plate, a field) is worked out by the host, who tells the victim's
# machine (CombatSim.owner_hazard_sink); a displacement (a bounce plate) is not told.

const _SLOT_PARKED := Vector2i(90000, 90000)


## One tick, before the runner and the sim: this machine's own restock at the Quartermaster.
func owner_before_step(_is_host: bool, own_seat: int, input: SimInput) -> void:
	events.clear()
	if own_seat >= 0 and input.restock and runner.seated[own_seat]:
		runner.restock_from_pool(runner.players[own_seat])
	if own_seat >= 0 and input.flame and runner.seated[own_seat]:
		runner.ride_flame(runner.players[own_seat])


## The host: a whole party down on the moor lies a while, then wakes at the outpost.
func owner_after_step(is_host: bool, _own_seat: int) -> void:
	if is_host:
		_fall()


## A number that changes when something the guests must hear about changed: camps, patrols, the ambush, the kills,
## the fall, who sits.
func owner_world_signature() -> int:
	var sig := runner.kills * 7 + runner.fighters_beaten * 5 + runner.beaten.size() * 3 + (1 if runner.failed else 0) \
		+ (2 if fall_left > 0 else 0) + runner.patrols_cleared
	for c in runner.camps:
		sig = (sig * 5 + int(c.state) * 3 + int(c.chest) + (1 if c.woke else 0)) & 0x3fffffff
	for pt in runner.patrols:
		sig = (sig * 5 + int(pt.state) + (1 if pt.hunting else 0)) & 0x3fffffff
	sig = (sig * 5 + int(runner.ambush.state)) & 0x3fffffff
	for k in SEATS:
		sig = (sig * 3 + (1 if runner.seated[k] else 0)) & 0x3fffffff
	return sig


## What the host tells the guests: the runner's state as it travels to a newcomer (text), where the chests stand, who
## sits.
func owner_world_state() -> Dictionary:
	var chests: Array[int] = []
	for c in runner.camps:
		chests.append(int(c.chest))
	return {"text": StateCodec.pack({"runner": WorldRunner.packable(runner.save()), "fall": fall_left}),
		"chests": chests, "failed": runner.failed, "seated": runner.seated.duplicate()}


## Takes the host's world state in. `seat_stats` is a Callable (seat) -> FighterStats (null for an unknown seat).
func owner_apply_world_state(w: Dictionary, own_seat: int, seat_stats: Callable) -> bool:
	owner_own = own_seat
	var blob := StateCodec.unpack(w.text)
	if blob.is_empty() or not blob.has("runner"):
		return false
	var stats_of_seat := {}
	for k in SEATS:
		if w.seated[k] and not runner.seated[k]:
			var s: FighterStats = seat_stats.call(k)
			if s == null:
				return false
			stats_of_seat[k] = s
	var was_failed := runner.failed
	var packed: Dictionary = StateCodec.fill(blob.runner, sim.rules, null)
	# A boss's controller is made from the state at once, and wants its fighters: the soldiers' own news may come later.
	var top := -1
	for c in packed.camps:
		for slot in c.slots:
			top = maxi(top, int(slot))
	_fill_holes(top)
	for k in SEATS:
		if bool(w.seated[k]) == runner.seated[k]:
			continue
		if w.seated[k]:
			_sit_owner(k, stats_of_seat[k])
		else:
			_vacate(k)
	var chests: Array = []
	for c in runner.camps:
		chests.append(c.chest)
	runner.load(packed)
	# (a chest is each player's own: a ready one is told, one this player opened stays opened)
	for k in runner.camps.size():
		if chests[k] != WorldRunner.Chest.NONE:
			runner.camps[k].chest = chests[k]
		elif int(w.chests[k]) != WorldRunner.Chest.NONE:
			runner.camps[k].chest = WorldRunner.Chest.READY
	fall_left = int(blob.fall)
	if was_failed and not runner.failed and own_seat >= 0 and runner.seated[own_seat]:
		# The party stood up at the outpost: this player's fighter does too.
		var f := sim.fighters[runner.players[own_seat]]
		sim.replace_fighter(runner.players[own_seat], f.stats, map.spawn + Vector2i(60 * own_seat, 0), 6)
		runner.events.append({"type": "stood_up"})
	return true


## Parked, down fighters up to slot `upto`, where the host has a soldier this machine has not heard of yet.
func _fill_holes(upto: int) -> void:
	while sim.fighters.size() <= upto:
		var hole := sim.fighters[sim.add_fighter(_empty_seat(), _SLOT_PARKED, 0)]
		hole.health_milli = 0
		hole.status = FighterState.Status.KO
		hole.dormant = true
		_ids[sim.fighters.size() - 1] = hole.get_instance_id()


func _sit_owner(seat: int, stats: FighterStats) -> void:
	var s: FighterStats = stats.duplicate()
	s.replica = seat != owner_own
	_sit(seat, s)


## The fighters this machine's host replaced, put in a slot, parked or added since the last time: each is a note.
func owner_drain_notes(is_host: bool) -> Array:
	var out: Array = []
	for i in range(SEATS, sim.fighters.size()):
		var f := sim.fighters[i]
		var id := f.get_instance_id()
		if _ids.get(i, 0) == id:
			continue
		_ids[i] = id
		if not is_host:
			continue
		_slot_count += 1
		var recipe: Dictionary = runner.recipes.get(i, {})
		out.append({"k": "slot", "slot": i, "v": sim.tick * 8 + (_slot_count & 7), "recipe": recipe.duplicate(true),
			"x": f.pos.x / CombatSim.UNITS_PER_PX, "y": f.pos.y / CombatSim.UNITS_PER_PX, "facing": f.facing,
			"dormant": f.dormant, "ko": f.status == FighterState.Status.KO, "hp": f.health_milli})
	return out


## A note from the host. Returns the fighter slots it made again (their old news is void), or null.
func owner_apply_note(_from: int, n: Dictionary) -> Variant:
	if n.k != "slot":
		return null
	var slot: int = n.slot
	if _slot_ver.get(slot, -1) >= int(n.v):
		return [] as Array[int]
	_slot_ver[slot] = int(n.v)
	var stats: FighterStats = runner.stats_for(n.recipe) if not n.recipe.is_empty() else _empty_seat()
	_fill_holes(slot - 1)
	if sim.fighters.size() == slot:
		sim.add_fighter(stats, Vector2i(n.x, n.y), n.facing)
	else:
		sim.replace_fighter(slot, stats, Vector2i(n.x, n.y), n.facing)
	var f := sim.fighters[slot]
	f.dormant = n.dormant
	if n.ko:
		f.health_milli = 0
		f.status = FighterState.Status.KO
	else:
		f.health_milli = n.hp
	if n.recipe.is_empty():
		runner.recipes.erase(slot)
	else:
		runner.recipes[slot] = n.recipe
	_ids[slot] = f.get_instance_id()
	return [slot] as Array[int]


## Seat `seat` is taken by `stats` from now on (a player who joined).
func owner_seat(seat: int, stats: FighterStats, own_seat: int) -> void:
	owner_own = own_seat
	_sit_owner(seat, stats)


func owner_unseat(seat: int) -> void:
	_vacate(seat)


## The game as text for a player who joins.
func owner_join_text() -> String:
	return pack(save())


## Puts the host's game into this one (built from the same run); `own_seat` is this machine's.
func owner_join(text: String, own_seat: int, seat_stats: Callable) -> bool:
	owner_own = own_seat
	var stats := {}
	for slot in SEATS:
		var s: FighterStats = seat_stats.call(slot)
		if s == null:
			continue
		var c: FighterStats = s.duplicate()
		c.replica = slot != own_seat
		stats[slot] = c
	if not unpack(text, stats):
		return false
	for i in range(SEATS, sim.fighters.size()):
		_ids[i] = sim.fighters[i].get_instance_id()
	return true
