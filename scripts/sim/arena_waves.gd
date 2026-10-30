class_name ArenaWaves
extends RefCounted
## The Arena's wave game (docs/design/arena.md): waves of soldiers come into the
## pit one after another; every `waves_per_round` waves is a round, the last
## being the hard wave. After a round the player decides to go on or cash out.
## Plain integer math; the view only reads it. The composition of a wave is a
## pure function of the seed, the race, the wave and the party (`composition`),
## so every machine agrees. Players are on DungeonRunner.PLAYER_TEAM.

enum Phase { PAUSE, FIGHTING, DECISION, OVER }

const UNITS_DIR := "res://data/units/%s.tres"
const RACES_DIR := "res://data/races/%s.tres"
const THEMES := ["res://data/dungeons/themes/crypt.tres", "res://data/dungeons/themes/graveyard.tres",
	"res://data/dungeons/themes/warcamp.tres", "res://data/dungeons/themes/troll_caverns.tres",
	"res://data/dungeons/themes/ember_forge.tres", "res://data/dungeons/themes/dragons_roost.tres"]
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const BASE: FighterStats = preload("res://data/fighters/brigand.tres")

var config: ArenaConfig
var sim: CombatSim
var players: Array[int] = []
var race_id: StringName
var monster_level := 1
var seed_value := 1
var mode := 0

var phase := Phase.PAUSE
## The wave being fought (or just fought), counted from 1 across rounds; 0 before the first.
var wave := 0
var timer := 0
## Waves cleared and rounds cleared (a round is cleared with its hard wave).
var waves_cleared := 0
var rounds_cleared := 0
## True once the player cashed out after a round, false when they fell.
var cashed_out := false
var kills := 0
var fighters_beaten := 0
var kill_xp: Array[int] = []
## Per player: whether they are still in the run (an online player who walked
## out is not: their fighter is gone, they don't count as alive or in the XP's split).
var seated: Array[bool] = []
var events: Array[Dictionary] = []
var _wave_fighters: Array[int] = []
var _counted := {}
var _spawned := {}
var _reinforcements: Array[int] = []
var _bosses_made := 0


func _init(arena_config: ArenaConfig, game_sim: CombatSim, player_fighters: Array[int], race: StringName,
		level: int, seed_: int, difficulty := 0) -> void:
	config = arena_config
	sim = game_sim
	players = player_fighters
	race_id = race
	monster_level = level
	seed_value = seed_
	mode = difficulty
	timer = config.start_ticks
	for p in players:
		sim.fighters[p].stats.team = DungeonRunner.PLAYER_TEAM
		kill_xp.append(0)
		seated.append(true)


# --- The rules of a wave (pure) ---

func round_of(wave_number: int) -> int:
	return (wave_number - 1) / config.waves_per_round + 1


func wave_in_round(wave_number: int) -> int:
	return (wave_number - 1) % config.waves_per_round + 1


## Rounds go in cycles of `rounds_per_cycle`; the rules of a round are those of
## its place in the cycle, a new cycle is harder.
func cycle_of(round_number: int) -> int:
	return (round_number - 1) / config.rounds_per_cycle


func round_in_cycle(round_number: int) -> int:
	return (round_number - 1) % config.rounds_per_cycle + 1


func is_hard(wave_number: int) -> bool:
	return wave_in_round(wave_number) == config.waves_per_round


## What wave `wave_number` brings for `party` players: [{unit, level, count}],
## in spawn order (ordinary soldiers first, then Fighters, Elites and the boss).
## The boss of a round is picked from the seed.
func composition(wave_number: int, party: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var overall := round_of(wave_number)
	var round_number := round_in_cycle(overall)
	var cycle := cycle_of(overall)
	var in_round := wave_in_round(wave_number)
	var hard := is_hard(wave_number)
	var rng := DungeonRng.new(seed_value * 131 + wave_number * 17 + 7)
	var size := config.base_count + config.count_per_wave * (in_round - 1)
	if hard:
		size = (config.base_count + config.count_per_wave * (config.waves_per_round - 1)) * config.escort_percent / 100
	size = size * (100 + config.party_extra_percent * (party - 1)) / 100
	size = maxi(size * (100 + config.cycle_count_percent * cycle) / 100, 1)
	# The soldiers of the wave.
	var counts := {&"grunt": 0, &"champion": 0, &"elite": 0}
	for i in size:
		counts[_soldier_rank(rng, round_number, in_round)] += 1
	for unit in counts:
		if counts[unit] > 0:
			out.append(_entry(unit, counts[unit], overall))
	# Round 3 and up: Fighters in every wave.
	if round_number == config.rounds_per_cycle and not hard:
		var extra := cycle * config.extra_fighters_per_cycle
		out.append(_entry(&"fighter", (config.fighters_per_player + extra) * party, overall))
	if hard:
		match mini(round_number, 3):
			1:
				out.append(_entry(&"elite", party, overall))
			2:
				out.append(_entry(&"fighter", party, overall))
			_:
				var bosses := boss_ids()
				if not bosses.is_empty():
					var count := 1 + cycle / maxi(config.cycles_per_extra_boss, 1)
					for k in count:
						out.append({"unit": bosses[rng.range_int(0, bosses.size() - 1)], "rank": &"boss",
							"level": level_of(&"boss", overall), "count": 1})
	return out


func _soldier_rank(rng: DungeonRng, round_number: int, in_round: int) -> StringName:
	if round_number == 1:
		var percent: int = config.round1_champion_percent[clampi(in_round - 1, 0, config.round1_champion_percent.size() - 1)]
		return &"champion" if rng.chance(percent) else &"grunt"
	var at := clampi(in_round - 1, 0, config.soldier_weights.size() / 3 - 1) * 3
	return rng.pick_weighted({&"grunt": config.soldier_weights[at], &"champion": config.soldier_weights[at + 1],
		&"elite": config.soldier_weights[at + 2]})


func _entry(unit: StringName, count: int, round_number: int) -> Dictionary:
	return {"unit": unit, "rank": unit, "level": level_of(unit, round_number), "count": count}


## The level of a monster of `rank` in round `round_number`.
func level_of(rank: StringName, round_number: int) -> int:
	var level := monster_level + int(config.rank_level_offset.get(rank, 0)) + config.level_per_round * (round_number - 1) + config.level_per_cycle * cycle_of(round_number)
	return clampi(level, 1, config.max_level)


## The boss ids of the chosen race (the dungeon theme that has it).
func boss_ids() -> Array[StringName]:
	for path in THEMES:
		var theme: DungeonTheme = load(path)
		if theme.race == race_id:
			return theme.bosses
	return []


# --- Saving (the online Arena's rollback) ---

## Everything that changes while it plays.
func save() -> Dictionary:
	return {"phase": phase, "wave": wave, "timer": timer, "waves_cleared": waves_cleared, "rounds_cleared": rounds_cleared,
		"cashed_out": cashed_out, "kills": kills, "fighters_beaten": fighters_beaten, "kill_xp": kill_xp.duplicate(),
		"seated": seated.duplicate(), "wave_fighters": _wave_fighters.duplicate(), "counted": _counted.duplicate(),
		"spawned": _spawned.duplicate(), "reinforcements": _reinforcements.duplicate(), "bosses_made": _bosses_made}


func load(state: Dictionary) -> void:
	phase = state.phase
	wave = state.wave
	timer = state.timer
	waves_cleared = state.waves_cleared
	rounds_cleared = state.rounds_cleared
	cashed_out = state.cashed_out
	kills = state.kills
	fighters_beaten = state.fighters_beaten
	kill_xp.assign(state.kill_xp)
	seated.assign(state.seated)
	_wave_fighters.assign(state.wave_fighters)
	_counted = state.counted.duplicate()
	_spawned = state.spawned.duplicate()
	_reinforcements.assign(state.reinforcements)
	_bosses_made = state.bosses_made
	events.clear()


## A number that is the same everywhere when the waves' state is.
func checksum() -> int:
	return ("%d|%d|%d|%d|%d|%d|%d|%s|%s|%d|%d" % [phase, wave, timer, waves_cleared, rounds_cleared, kills, fighters_beaten,
		kill_xp, seated, _wave_fighters.size(), _counted.size()]).hash()


# --- Playing ---

## The players still in the run.
func party_size() -> int:
	var n := 0
	for k in players.size():
		if seated[k]:
			n += 1
	return maxi(n, 1)


func _alive(index: int) -> bool:
	var f := sim.fighters[index]
	return f.status != FighterState.Status.KO or f.is_bones()


## Call before each `sim.step`.
func step() -> void:
	events.clear()
	if phase == Phase.DECISION or phase == Phase.OVER:
		return
	_call_reinforcements()
	var any_alive := false
	for k in players.size():
		if seated[k] and _alive(players[k]):
			any_alive = true
	if not any_alive:
		phase = Phase.OVER
		events.append({"type": "fell", "wave": wave})
		return
	if phase == Phase.PAUSE:
		timer -= 1
		if timer <= 0:
			_spawn_wave(wave + 1)
		return
	_count_kills()
	for f in _wave_fighters:
		if _alive(f):
			return
	_wave_cleared()


func _wave_cleared() -> void:
	waves_cleared += 1
	events.append({"type": "wave_cleared", "wave": wave})
	if is_hard(wave):
		rounds_cleared += 1
		phase = Phase.DECISION
		events.append({"type": "round_cleared", "round": rounds_cleared})
	else:
		phase = Phase.PAUSE
		timer = config.pause_ticks


## After a round: go on to the next round's first wave.
func continue_run() -> void:
	if phase == Phase.DECISION:
		phase = Phase.PAUSE
		timer = config.pause_ticks
		for k in players.size():
			var p := players[k]
			if seated[k] and _alive(p):
				sim.heal(sim.fighters[p], sim.fighters[p].max_health() * 1000 * config.round_heal_percent / 100)


## After a round: take the loot and leave.
func cash_out() -> void:
	if phase == Phase.DECISION:
		cashed_out = true
		phase = Phase.OVER


func _spawn_wave(number: int) -> void:
	wave = number
	phase = Phase.FIGHTING
	_wave_fighters.clear()
	var spots := spawn_spots()
	var made := 0
	for entry in composition(number, party_size()):
		for k in entry.count:
			var spot: Vector2i = spots[(made * 5 + number) % spots.size()]
			_add_monster(entry, spot, made, true)
			made += 1
	events.append({"type": "wave", "wave": number, "round": round_of(number), "hard": is_hard(number)})


func _add_monster(entry: Dictionary, spot: Vector2i, variant: int, counts_for_wave: bool) -> int:
	# The recipe is kept with the soldier, so a game handed to a newcomer can make it again.
	var recipe := entry.duplicate()
	recipe.variant = variant
	recipe.wave = wave
	recipe.party = party_size()
	var toward := -spot
	var fighter := sim.add_fighter(monster_stats(recipe), spot, Facing.from_offset(toward.x, toward.y))
	_spawned[fighter] = recipe
	# The pit is wider than a soldier's aggro range: one that spawns in a far
	# corner would stand idle and hold the wave, so every soldier starts out
	# going after the nearest player.
	sim.fighters[fighter].provoked_by = _nearest_player(spot)
	if counts_for_wave:
		_wave_fighters.append(fighter)
	return fighter


## The fighter index of the player closest to a spot (-1 when none is in).
func _nearest_player(spot: Vector2i) -> int:
	var best := -1
	var best_gap := 0
	for k in players.size():
		if not (seated[k] and _alive(players[k])):
			continue
		var d := sim.fighters[players[k]].pos - spot * CombatSim.UNITS_PER_PX
		var gap := d.x * d.x + d.y * d.y
		if best == -1 or gap < best_gap:
			best = players[k]
			best_gap = gap
	return best


## The stats of a soldier made from a recipe ({unit, level, variant, wave}).
func monster_stats(recipe: Dictionary) -> FighterStats:
	var race: RaceData = load(RACES_DIR % race_id)
	var stats := DungeonRunner.soldier_stats(race, recipe.unit, recipe.level, recipe.variant, true)
	if recipe.unit == &"fighter":
		# The race's four named Fighters take the Fighter places in turn.
		var named := RaceFighters.pick(race_id, recipe.variant + recipe.wave)
		if named:
			stats = DungeonRunner.named_fighter_stats(named.id, race, recipe.level)
	stats.party_scale = int(recipe.get("party", 1))
	return stats


## Twelve spots along the pit's edge.
func spawn_spots() -> Array[Vector2i]:
	var x := sim.config.arena_half_width - 80
	var y := sim.config.arena_half_height - 80
	return [Vector2i(-x, -y), Vector2i(0, -y), Vector2i(x, -y), Vector2i(x, 0), Vector2i(x, y), Vector2i(0, y),
		Vector2i(-x, y), Vector2i(-x, 0), Vector2i(-x / 2, -y), Vector2i(x / 2, -y), Vector2i(x / 2, y),
		Vector2i(-x / 2, y)]


## The soldiers a boss called join the wave (they must die to clear it).
func _call_reinforcements() -> void:
	for e in sim.events:
		if e.type != "summon" or not _spawned.has(e.fighter):
			continue
		var boss: Dictionary = _spawned[e.fighter]
		var spots := spawn_spots()
		for k in e.count:
			if _living_reinforcements() >= config.max_reinforcements:
				break
			var unit: StringName = e.unit
			var entry := {"unit": unit, "rank": unit, "level": clampi(boss.level - int(config.rank_level_offset.get(&"boss", 0))
				+ int(config.rank_level_offset.get(unit, config.rank_level_offset.get(&"grunt", 0))), 1, config.max_level), "count": 1}
			_reinforcements.append(_add_monster(entry, spots[(_bosses_made * 3 + k * 3) % spots.size()], k, true))
		_bosses_made += 1


func _living_reinforcements() -> int:
	var n := 0
	for m in _reinforcements:
		if _alive(m):
			n += 1
	return n


func _count_kills() -> void:
	for fighter in _spawned:
		if _counted.has(fighter) or _alive(fighter):
			continue
		_counted[fighter] = true
		kills += 1
		var s: Dictionary = _spawned[fighter]
		if s.rank == &"fighter":
			fighters_beaten += 1
		var pool := XpRules.kill_pool(XP_CONFIG, s.rank, s.level, false, s.rank == &"fighter")
		var here := party_size()
		for i in players.size():
			if seated[i]:
				kill_xp[i] += XpRules.kill_xp(XP_CONFIG, pool, s.level, sim.fighters[players[i]].stats.level, here, mode)
		events.append({"type": "kill", "fighter": fighter, "rank": s.rank, "level": s.level})


## The dungeon level a cleared round's chest is rolled as.
func chest_level(round_number: int) -> int:
	return maxi(round_number * config.chest_level_per_round, 1)


## The XP of a round's chest (not shared), like a dungeon's.
func chest_xp(round_number: int, player_level: int) -> int:
	return XpRules.chest_xp(XP_CONFIG, level_of(&"champion", round_number), chest_level(round_number), player_level, mode)
