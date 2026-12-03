class_name DungeonGame
extends RefCounted
## A co-op descent as one deterministic game the PartySession can save, load
## and step: the dungeon's map, the CombatSim with every player's fighter and
## the monsters, and the DungeonRunner that wakes, locks and counts. Every
## player's game builds the same one from the same DungeonRun and the same
## fighters, so it is the same everywhere (integers only, seeded by the run).
##
## Fighter `side` of the sim is the player `side` of the party; the monsters
## come after them. The sim has no networking and the runner no input: the
## session hands `step()` every player's input for the tick.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")

const BASE: FighterStats = preload("res://data/fighters/player.tres")
## Where an empty seat's fighter waits (pixels before the map's corner): out of
## the way of everything.
const AWAY_PX := 600
## Where a newcomer appears, when nobody stands: beside the fighter of the
## seat before.
const BESIDE_PX := 8

var run: DungeonRun
var map: DungeonMap
var sim: CombatSim
var runner: DungeonRunner
## Whether the game has a seat for every player an online descent can take
## (DungeonRun.MAX_PARTY), those that nobody sits in yet being empty.
var seat_mode := false
var _empty: Array[FighterStats] = []
## Tick -> {seat: FighterStats} of the players who sit down at that tick, and
## tick -> [seat] of the ones who get up. Not part of the saved state: a game
## that goes back plays them again.
var _sits := {}
var _gets_up := {}
## Where a newcomer appears when nobody stands: the party's last place in a
## saved dungeon (see `checkpoint`), else the seat's start tile.
var rally := Vector2i(-1, -1)
## How many fighters the game has the moment it is built: the players' seats and the monsters that stand there from the
## start. The ones after them (ambushes, a boss, its soldiers, eggs) are what the host adds as the run goes.
var base_fighters := 0


## `presets`: each player's fighter, in party order (they stand at the map's
## start tiles in that order). A fallen character stays down: the run is
## over for it, unless a teammate breaks its tombstone (a party of two or
## more; alone, a fall ends the run).
func _init(dungeon_run: DungeonRun, presets: Array[FighterStats], every_seat := false) -> void:
	run = dungeon_run
	seat_mode = every_seat
	map = run.make_map()
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	sim = CombatSim.new(config, run.seed_value)
	sim.cache_stats = true
	var players: Array[int] = []
	var seats := DungeonRun.MAX_PARTY if seat_mode else presets.size()
	for i in seats:
		_empty.append(_empty_seat())
		if i < presets.size():
			presets[i].refill_on_ko = false
			if not seat_mode:
				presets[i].tombstone = presets.size() > 1
			players.append(sim.add_fighter(presets[i], map.tile_to_px(map.start_tiles[i % map.start_tiles.size()]), 2))
		else:
			players.append(sim.add_fighter(_empty[i], _away(), 2))
	runner = DungeonRunner.new(map, run.theme, sim, players)
	runner.mode = run.mode
	for i in range(presets.size(), seats):
		runner.seated[i] = false
	base_fighters = sim.fighters.size()


## One tick: `inputs[i]` is player i's.
func step(inputs: Array[SimInput]) -> void:
	_seat_changes()
	runner.step()
	sim.step(inputs)


## Where seat `seat`'s character stands and faces: (x, y in sim units, facing).
func place_of(seat: int) -> Vector3i:
	var f := sim.fighters[runner.players[seat]]
	return Vector3i(f.pos.x, f.pos.y, f.facing)


## Puts seat `seat`'s character where its own player's game had it
## (PartySession: a player's own character never rewinds).
func put(seat: int, place: Vector3i) -> void:
	var f := sim.fighters[runner.players[seat]]
	f.pos = Vector2i(place.x, place.y)
	f.facing = place.z


## What the last step made: the sim's events and the runner's.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(runner.events)
	return out


# --- What the PartySession needs ---

func save() -> Dictionary:
	return {"sim": sim.save_state(), "runner": runner.save()}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	runner.load(state.runner)


# --- Players who sit down and get up ---

## Fighter stats for a character that joins: on the players' team, and a fall
## is the end of its run.
static func player_stats(preset: FighterStats) -> FighterStats:
	var stats := preset.duplicate()
	stats.refill_on_ko = false
	stats.replica = false
	stats.tombstone = true
	stats.team = DungeonRunner.PLAYER_TEAM
	return stats


## Stats for a seat nobody sits in: harmless, out of the way, on the players' team.
func _empty_seat() -> FighterStats:
	var stats := BASE.duplicate()
	stats.replica = true
	stats.refill_on_ko = false
	return stats


func _away() -> Vector2i:
	return map.origin_px() - Vector2i(AWAY_PX, AWAY_PX)


## The player `stats` sits in `seat` from tick `tick` on.
func sit_at(tick: int, seat: int, stats: FighterStats) -> void:
	if not _sits.has(tick):
		_sits[tick] = {}
	_sits[tick][seat] = stats


## Takes back `seat`'s arrival at `tick` (it didn't happen after all).
func cancel_sit(tick: int, seat: int) -> void:
	if _sits.has(tick):
		_sits[tick].erase(seat)


## The player in `seat` is gone from tick `tick` on.
func get_up_at(tick: int, seat: int) -> void:
	if not seat_mode:
		return
	if not _gets_up.has(tick):
		_gets_up[tick] = []
	if not seat in _gets_up[tick]:
		_gets_up[tick].append(seat)


## Applies what is due at this tick: the ones leaving first, then the ones
## arriving, each in seat order, so every game does the same.
func _seat_changes() -> void:
	var tick := sim.tick
	if _gets_up.has(tick):
		var seats: Array = _gets_up[tick]
		seats.sort()
		for seat in seats:
			_vacate(seat)
	if _sits.has(tick):
		var seats: Array = _sits[tick].keys()
		seats.sort()
		for seat in seats:
			_sit(seat, _sits[tick][seat])


func _vacate(seat: int) -> void:
	var fighter := sim.fighters[runner.players[seat]]
	var blank := FighterState.new(_empty[seat], sim.rules)
	blank.pos = _away() * CombatSim.UNITS_PER_PX
	blank.facing = 2
	StateUtil.write(fighter, StateUtil.read(blank))
	runner.set_seated(seat, false)


func _sit(seat: int, stats: FighterStats) -> void:
	var fighter := sim.fighters[runner.players[seat]]
	var fresh := FighterState.new(stats, sim.rules)
	fresh.pos = _arrival(seat) * CombatSim.UNITS_PER_PX
	fresh.facing = 2
	StateUtil.write(fighter, StateUtil.read(fresh))
	runner.set_seated(seat, true)


## Where a newcomer in `seat` appears: beside the first fighter still standing,
## else on the seat's start tile.
func _arrival(seat: int) -> Vector2i:
	for p in runner.seated_players():
		if p != runner.players[seat] and sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX + Vector2i(BESIDE_PX * (seat + 1), 0)
	if rally.x >= 0:
		return rally
	return map.tile_to_px(map.start_tiles[seat % map.start_tiles.size()])


# --- Handing the game to a newcomer ---

## The saved state `saved` (what `save()` made) as text for a player who joins.
func pack(saved: Dictionary) -> String:
	return StateCodec.pack({"sim": saved.sim, "runner": saved.runner})


## The game as it stands, as text to keep (a saved dungeon the party can
## continue): like `pack`, marked as a checkpoint, with the spot the party
## stood at so the ones who come back start there.
func checkpoint(saved: Dictionary) -> String:
	return StateCodec.pack({"sim": saved.sim, "runner": saved.runner, "checkpoint": true, "rally": party_spot()})


## Where the first fighter in a seat who still stands is now (pixels), or
## (-1, -1).
func party_spot() -> Vector2i:
	for p in runner.seated_players():
		if sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX
	return Vector2i(-1, -1)


## Puts the game of `text` (from `pack`) into this one, which was built from the
## same run: the fighters a dungeon adds as it goes (ambushes, a boss's
## soldiers) are made again from the runner's recipes. `seat_stats` has the
## stats of the players in their seats (seat -> FighterStats). Returns false
## when the text doesn't fit this dungeon.
func unpack(text: String, seat_stats: Dictionary) -> bool:
	var blob := StateCodec.unpack(text)
	if blob.is_empty() or not blob.has("sim") or not blob.has("runner"):
		return false
	var saved: Dictionary = blob.sim
	runner.load(StateCodec.fill(blob.runner, sim.rules, null))
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		var recipe: Dictionary = runner._spawn_of.get(i, runner._made.get(i, {}))
		if recipe.is_empty():
			return false
		sim.add_fighter(DungeonRunner.monster_stats(run.theme, recipe, runner.curses), Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
		if i < runner.players.size():
			own = seat_stats.get(i, _empty[i]) if runner.seated[i] else _empty[i]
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
	if blob.get("checkpoint", false):
		# A kept game: whoever sat in it is gone, the ones who come back sit down again.
		for seat in runner.players.size():
			if runner.seated[seat]:
				_vacate(seat)
		rally = blob.get("rally", Vector2i(-1, -1))
	return true


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d" % [sim.snapshot(), runner.checksum()]).hash()


# --- The world state of a party where the owner decides (OwnerSession; docs/design/online-combat.md) ---
# The host decides everything shared: which rooms are entered and cleared, the monsters an ambush, a boss or its
# soldiers add, kills and the XP they pay, whether the run is finished or lost, who sits in a seat. The guests run
# this same game for drawing and for the hits on their own fighter, and never decide any of it: they apply this.
# A monster's Health, poise, position and action are not here, they travel as snapshots and started actions.
# (This dungeon has no gates or levers: its doorways never shut. A room being entered or cleared is all a gate
# would be, and it is here.)

const _WORLD_KEYS := ["rooms", "finished", "failed", "kill_xp", "kills", "called", "eggs", "ticks", "clear_ticks",
	"roam_at", "roam_leg", "roam_hunting", "reinforcements", "seated"]


## A number that changes when something the guests must hear about changed (no tick counters in it): the host sends
## the world state at once when it moves.
func owner_world_signature() -> int:
	var sig := sim.fighters.size()
	for r in runner.rooms:
		sig = (sig * 7 + (1 if r.entered else 0) + (2 if r.cleared else 0)) & 0x3fffffff
	for k in runner.seated.size():
		sig = (sig * 3 + (1 if runner.seated[k] else 0)) & 0x3fffffff
	sig = (sig * 31 + runner.kills * 5 + runner._called * 3 + (1 if runner.finished else 0) + (2 if runner.failed else 0)) & 0x3fffffff
	return sig


## What the host tells the guests about the run, as plain values (`var_to_bytes` can carry it): the runner's state,
## and for each fighter added since the game was built the recipe it is made from and where it stood.
func owner_world_state() -> Dictionary:
	var saved := runner.save()
	var w := {}
	for key in _WORLD_KEYS:
		w[key] = saved[key]
	var counted: Array[int] = []
	for k in saved.counted:
		counted.append(k)
	w["counted"] = counted
	var added := {}
	for i in range(base_fighters, sim.fighters.size()):
		var f := sim.fighters[i]
		var spawned: bool = runner._spawn_of.has(i)
		added[i] = {"from": 0 if spawned else 1, "recipe": runner._spawn_of[i] if spawned else runner._made.get(i, {}),
			"x": f.pos.x, "y": f.pos.y, "facing": f.facing, "dormant": f.dormant}
	w["added"] = added
	return w


## Takes the host's world state in: the seats that changed, the fighters the host added, then the runner's state.
## `seat_stats` is a Callable (seat) -> FighterStats giving the character that sits there; `own_seat` is this machine's,
## every other seat is a replica. Returns false when the state does not fit this dungeon (nothing is changed then).
func owner_apply_world_state(w: Dictionary, own_seat: int, seat_stats: Callable) -> bool:
	var added: Dictionary = w.added
	var next := sim.fighters.size()
	var order: Array = added.keys()
	order.sort()
	for i in order:
		if i < next:
			continue
		if i != next or added[i].recipe.is_empty():
			return false
		next += 1
	for slot in runner.seated.size():
		var sits: bool = w.seated[slot]
		if sits == runner.seated[slot]:
			continue
		if sits:
			var stats := player_stats(seat_stats.call(slot))
			stats.replica = slot != own_seat
			_sit(slot, stats)
		else:
			_vacate(slot)
	var state := runner.save()
	for key in _WORLD_KEYS:
		state[key] = w[key]
	var counted := {}
	for k in w.counted:
		counted[k] = true
	state["counted"] = counted
	for i in order:
		var entry: Dictionary = added[i]
		if i >= sim.fighters.size():
			var stats := DungeonRunner.monster_stats(run.theme, entry.recipe, runner.curses)
			var f := sim.fighters[sim.add_fighter(stats, Vector2i.ZERO, entry.facing)]
			f.pos = Vector2i(entry.x, entry.y)
			f.dormant = entry.dormant
		if entry.from == 0:
			state.spawn_of[i] = entry.recipe
		else:
			state.made[i] = entry.recipe
	runner.load(state)
	return true


## Seat `seat` is taken by `preset` from now on (a player who joined): `own_seat` is this machine's seat.
func owner_seat(seat: int, preset: FighterStats, own_seat: int) -> void:
	var stats := player_stats(preset)
	stats.replica = seat != own_seat
	_sit(seat, stats)


## Seat `seat` is empty from now on (its player left).
func owner_unseat(seat: int) -> void:
	_vacate(seat)


## The game as text for a player who joins: the sim and the runner as they stand (`pack`).
func owner_join_text() -> String:
	return pack(save())


## Puts the host's game (`owner_join_text`) into this one, built from the same run. The fighters of the seats that
## are taken keep `seat_stats` (a Callable: seat -> FighterStats) with `own_seat` as the one this machine plays.
func owner_join(text: String, own_seat: int, seat_stats: Callable) -> bool:
	var stats := {}
	for slot in runner.seated.size():
		var s: FighterStats = player_stats(seat_stats.call(slot))
		s.replica = slot != own_seat
		stats[runner.players[slot]] = s
	return unpack(text, stats)
