class_name ArenaGame
extends RefCounted
## An online Arena party as one deterministic game the PartySession can save,
## load and step: the pit's CombatSim with the four seats' fighters and the
## soldiers, and the ArenaWaves that sends the waves. Every player's game builds
## the same one from the same seed and the same fighters (integers only). It has
## the co-op descent's shape (see DungeonGame): seats that players sit in and
## get up from at a given tick, a game that can be handed to a newcomer as text
## and kept as a checkpoint.
##
## Fighter `seat` of the sim is the player of that seat; the soldiers come after
## the four. After a round the party does not wait for a choice: the next round
## starts after `DECISION_TICKS`, and a player who wants their chest walks out in
## that time (the owner calls `get_up_at` for them).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const ARENA_CONFIG: ArenaConfig = preload("res://data/arena/arena_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
## A run's `theme` in a descent setup that stands for the Arena (the dungeons are
## the indexes of DungeonRun.THEMES); its `level` is then the race's index.
const ARENA_KIND := 100
const SEATS := DungeonRun.MAX_PARTY
const START_FACING := 4
## Pixels between two seats at the start, in a column along the pit's middle.
const START_STEP := 70
## How long the party has to walk out after a round before the next one starts.
const DECISION_TICKS := 900
## Where an empty seat's fighter waits (far outside the pit, replica, harmless).
const AWAY_PX := 5000

var sim: CombatSim
var waves: ArenaWaves
## Ticks the party has been deciding after a round.
var decision_ticks := 0
## Where a newcomer appears when nobody stands (a saved game's rally spot).
var rally := Vector2i(-1, -1)
var _empty: Array[FighterStats] = []
## Tick -> {seat: FighterStats} of the players who sit down at that tick, and
## tick -> [seat] of the ones who get up. Not part of the saved state: a game that
## goes back plays them again.
var _sits := {}
var _gets_up := {}


## `presets`: each player's fighter in party order (they take the first seats).
## `race_index` indexes ArenaConfig.races.
func _init(presets: Array[FighterStats], race_index: int, monster_level: int, seed_value: int, difficulty := 0) -> void:
	sim = CombatSim.new(CONFIG, seed_value)
	sim.cache_stats = true
	var players: Array[int] = []
	for i in SEATS:
		_empty.append(_empty_seat())
		if i < presets.size():
			presets[i].refill_on_ko = false
			presets[i].replica = false
			players.append(sim.add_fighter(presets[i], _start_of(i, presets.size()), START_FACING))
		else:
			players.append(sim.add_fighter(_empty[i], _away(), START_FACING))
	waves = ArenaWaves.new(ARENA_CONFIG, sim, players, ARENA_CONFIG.races[clampi(race_index, 0, ARENA_CONFIG.races.size() - 1)],
		monster_level, seed_value, difficulty)
	for i in range(presets.size(), SEATS):
		waves.seated[i] = false


## The place of player `i` of `n` at the start: a column along the middle.
static func _start_of(i: int, n: int) -> Vector2i:
	return Vector2i(0, (2 * i - (n - 1)) * START_STEP / 2)


## Stats for a seat nobody sits in: harmless, on the players' team.
func _empty_seat() -> FighterStats:
	var stats := BASE.duplicate()
	stats.replica = true
	stats.refill_on_ko = false
	return stats


func _away() -> Vector2i:
	return Vector2i(AWAY_PX, AWAY_PX)


## The fighter stats for a player of the party: a fall ends their run.
static func player_stats(preset: FighterStats) -> FighterStats:
	var stats := preset.duplicate()
	stats.refill_on_ko = false
	stats.replica = false
	return stats


## One tick: `inputs[i]` is seat i's.
func step(inputs: Array[SimInput]) -> void:
	_seat_changes()
	if waves.phase == ArenaWaves.Phase.DECISION:
		decision_ticks += 1
		if decision_ticks >= DECISION_TICKS:
			waves.continue_run()
			decision_ticks = 0
	else:
		decision_ticks = 0
	waves.step()
	sim.step(inputs)


## What the last step made: the sim's events and the waves'.
func step_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(sim.events)
	out.append_array(waves.events)
	return out


## Whether the run is over for everybody (the party fell).
func over() -> bool:
	return waves.phase == ArenaWaves.Phase.OVER


## The seats somebody sits in.
func seated_players() -> Array[int]:
	var out: Array[int] = []
	for k in waves.players.size():
		if waves.seated[k]:
			out.append(waves.players[k])
	return out


# --- What the PartySession needs ---

func save() -> Dictionary:
	return {"sim": sim.save_state(), "waves": waves.save(), "decision": decision_ticks}


func load(state: Dictionary) -> void:
	sim.load_state(state.sim)
	waves.load(state.waves)
	decision_ticks = state.decision


## A number that is the same everywhere when the game's state is.
func checksum() -> int:
	return ("%s|%d|%d" % [sim.snapshot(), waves.checksum(), decision_ticks]).hash()


# --- Players who sit down and get up ---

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
	var fighter := sim.fighters[waves.players[seat]]
	var blank := FighterState.new(_empty[seat], sim.rules)
	blank.pos = _away() * CombatSim.UNITS_PER_PX
	blank.facing = START_FACING
	StateUtil.write(fighter, StateUtil.read(blank))
	waves.seated[seat] = false


func _sit(seat: int, stats: FighterStats) -> void:
	var fighter := sim.fighters[waves.players[seat]]
	stats.team = DungeonRunner.PLAYER_TEAM
	var fresh := FighterState.new(stats, sim.rules)
	fresh.pos = _arrival(seat) * CombatSim.UNITS_PER_PX
	fresh.facing = START_FACING
	StateUtil.write(fighter, StateUtil.read(fresh))
	waves.seated[seat] = true
	waves.kill_xp[seat] = 0


## Where a newcomer in `seat` appears: beside the first fighter still standing,
## else in the middle of the pit.
func _arrival(seat: int) -> Vector2i:
	for p in seated_players():
		if p != waves.players[seat] and sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX + Vector2i(START_STEP * (seat + 1) / 2, 0)
	if rally.x >= 0:
		return rally
	return Vector2i.ZERO


# --- Handing the game to a newcomer ---

## The saved state `saved` (what `save()` made) as text for a player who joins.
func pack(saved: Dictionary) -> String:
	return StateCodec.pack({"sim": saved.sim, "waves": saved.waves, "decision": saved.decision})


## The game as it stands, as text to keep (a saved Arena the party can
## continue): like `pack`, marked as a checkpoint, with the spot the party
## stood at so the ones who come back start there.
func checkpoint(saved: Dictionary) -> String:
	return StateCodec.pack({"sim": saved.sim, "waves": saved.waves, "decision": saved.decision, "checkpoint": true,
		"rally": party_spot()})


## Where the first fighter in a seat who still stands is now (pixels), or (-1, -1).
func party_spot() -> Vector2i:
	for p in seated_players():
		if sim.fighters[p].status != FighterState.Status.KO:
			return sim.fighters[p].pos / CombatSim.UNITS_PER_PX
	return Vector2i(-1, -1)


## Puts the game of `text` (from `pack`) into this one, which was built from the
## same setup: the soldiers are made again from the waves' recipes. `seat_stats`
## has the stats of the players in their seats (seat -> FighterStats). Returns
## false when the text doesn't fit this Arena.
func unpack(text: String, seat_stats: Dictionary) -> bool:
	var blob := StateCodec.unpack(text)
	if blob.is_empty() or not blob.has("sim") or not blob.has("waves"):
		return false
	var saved: Dictionary = blob.sim
	var filled_waves: Dictionary = StateCodec.fill(blob.waves, sim.rules, null)
	waves.load(filled_waves)
	decision_ticks = int(blob.get("decision", 0))
	var total: int = saved.fighters.size()
	for i in range(sim.fighters.size(), total):
		var recipe: Dictionary = waves._spawned.get(i, {})
		if recipe.is_empty():
			return false
		sim.add_fighter(waves.monster_stats(recipe), Vector2i.ZERO, 0)
	if sim.fighters.size() != total:
		return false
	sim.tick = saved.tick
	sim.rng_state = saved.rng_state
	sim.next_action_serial = saved.next_action_serial
	for i in total:
		var own: FighterStats = sim.fighters[i].stats
		if i < waves.players.size():
			own = seat_stats.get(i, _empty[i]) if waves.seated[i] else _empty[i]
			own.team = DungeonRunner.PLAYER_TEAM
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
		for seat in waves.players.size():
			if waves.seated[seat]:
				_vacate(seat)
		rally = blob.get("rally", Vector2i(-1, -1))
	return true
