class_name SurvivorRun
extends RefCounted
## Plays a Kingdom Survivors run (docs/design/survivors.md) in a CombatSim:
## monsters of the act's race keep coming in a ring around the player, packs
## of Champions and Elites, a Race Fighter mid-act and the act's boss at its
## end; kills drop soul shards that buy run levels; the last boss's death wins.
## Call `step()` once a frame before CombatSim.step. Integer math only, its
## own seeded random numbers. The player is fighter 0, alone.

const PLAYER_TEAM := 1
const MONSTER_TEAM := 2
const THEMES_DIR := "res://data/dungeons/themes/%s.tres"
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")

var config: SurvivorConfig
var sim: CombatSim
## The player's fighter.
var player := 0
## Frames played.
var tick := 0
## The act being played (an index into config.acts).
var act := 0
var themes: Array[DungeonTheme] = []
## The boss picked for each act (a unit id of its theme's bosses).
var act_bosses: Array[StringName] = []
## Kills, shards held toward the next run level, the run level, and run
## levels whose card hasn't been picked yet.
var kills := 0
var shards := 0
var run_level := 0
var levels_waiting := 0
## The character XP the kills gave so far.
var xp := 0
## Bosses killed, the highest monster level met, and how it ended.
var bosses_killed := 0
var top_level := 1
var won := false
var fell := false
## The shards on the field: their spots (sim units) and worth.
var shard_pos: Array[Vector2i] = []
var shard_value: Array[int] = []
## Extra pull radius from Magnet cards (pixels).
var pull_bonus_px := 0
## What happened this frame, for the scene: {type: act | boss | fighter |
## level_up | kill | won | fell, ...}.
var events: Array[Dictionary] = []
## Fighter slot -> the recipe its stats were made from ({rank, unit, level,
## act, fighter, boss, summoned_by}).
var recipes := {}
## The last boss's fighter slot once it is out, else -1.
var last_boss := -1
var _rng := 1
var _ko_at := {}
var _counted := {}
var _stats_cache := {}
var _base_level := 1


func _init(run_config: SurvivorConfig, game_sim: CombatSim, seed_value: int) -> void:
	config = run_config
	sim = game_sim
	_rng = (seed_value & CombatSim.RNG_MASK) | 1
	for id in config.acts:
		var theme: DungeonTheme = load(THEMES_DIR % id)
		themes.append(theme)
		act_bosses.append(theme.bosses[_roll(theme.bosses.size())] if not theme.bosses.is_empty() else &"")
	var p := sim.fighters[player]
	p.stats.team = PLAYER_TEAM
	_base_level = p.stats.level
	top_level = monster_level(&"grunt")


func act_ticks() -> int:
	return config.run_ticks / maxi(config.acts.size(), 1)


func theme() -> DungeonTheme:
	return themes[act]


## The level of a monster of `rank` coming now.
func monster_level(rank: StringName) -> int:
	var offset := int(themes[act].rank_level_offset.get(rank, 0)) if not themes.is_empty() else 0
	return clampi(_base_level + config.level_offset + tick / config.level_every + offset, 1, 30)


## Shards run level `level` costs.
func shards_for(level: int) -> int:
	return config.shard_base + config.shard_step * level


func pull_px() -> int:
	return config.pull_px + pull_bonus_px


func step() -> void:
	events.clear()
	if won or fell:
		return
	var p := sim.fighters[player]
	if p.status == FighterState.Status.KO:
		fell = true
		events.append({"type": "fell"})
		return
	_next_act()
	_schedule()
	_count_kills()
	_call_summons()
	_fill_ring()
	_recycle_far()
	_move_shards()
	tick += 1


## Each act's end: its boss comes, and the next act's race takes over. At the
## end of the run, the last act's boss is the last boss.
func _next_act() -> void:
	var length := act_ticks()
	if tick == 0:
		events.append({"type": "act", "act": 0, "name": themes[0].name})
		return
	if tick % length != 0 or tick > config.run_ticks:
		return
	var ended := tick / length - 1
	if ended >= themes.size():
		return
	var boss := _spawn_boss(ended)
	if ended == themes.size() - 1:
		last_boss = boss
	elif ended + 1 < themes.size():
		act = ended + 1
		events.append({"type": "act", "act": act, "name": themes[act].name})


## Packs of Champions, Elites and the mid-act Race Fighter.
func _schedule() -> void:
	if tick >= config.packs_from and tick % config.champion_every == 0:
		for k in config.champion_pack + act / maxi(config.pack_growth_acts, 1):
			_spawn(&"champion")
	if tick >= config.packs_from and tick % config.elite_every == 0:
		_spawn(&"elite")
		if act >= config.second_elite_act:
			_spawn(&"elite")
	if tick % act_ticks() == act_ticks() / 2:
		var race_fighters := RaceFighters.of_race(theme().race)
		if not race_fighters.is_empty():
			var picked := race_fighters[_roll(race_fighters.size())]
			var slot := _spawn(&"fighter", picked.id)
			events.append({"type": "fighter", "fighter": slot, "name": sim.fighters[slot].stats.title()})


## Every monster that fell since the last frame counts once: a kill, its
## shards on the floor, its character XP. A boss's death is a boss kill, the
## last boss's the win.
func _count_kills() -> void:
	for i in range(1, sim.fighters.size()):
		var f := sim.fighters[i]
		if not recipes.has(i):
			continue
		if f.status != FighterState.Status.KO or f.is_bones():
			continue
		if not _ko_at.has(i):
			_ko_at[i] = tick
		if _counted.has(i):
			continue
		_counted[i] = true
		var r: Dictionary = recipes[i]
		kills += 1
		var rank: StringName = r.rank
		_drop_shard(f.pos, int(config.shards.get(rank, 1)))
		var pool := XpRules.kill_pool(XP_CONFIG, rank, r.level, false, rank == &"fighter")
		xp += XpRules.kill_xp(XP_CONFIG, pool, r.level, _base_level, 1, 1) * config.xp_percent / 100
		events.append({"type": "kill", "fighter": i, "rank": rank, "level": r.level})
		if rank == &"boss":
			bosses_killed += 1
			events.append({"type": "boss_down", "fighter": i})
			if i == last_boss:
				won = true
				events.append({"type": "won"})


## The soldiers a boss called last frame (its `summon` events) come in around it.
func _call_summons() -> void:
	for e in sim.events:
		if e.type != "summon":
			continue
		var boss := sim.fighters[e.fighter]
		var called := 0
		for i in recipes:
			var r: Dictionary = recipes[i]
			if r.get("summoned_by", -1) == e.fighter and _alive(i):
				called += 1
		for k in e.count:
			if called >= config.max_summons:
				break
			var at := _around(boss.pos / CombatSim.UNITS_PER_PX, 180, 60)
			var slot := _spawn(StringName(e.unit), &"", at)
			recipes[slot]["summoned_by"] = e.fighter
			called += 1


## Grunts come in until the field holds as many monsters as the run's clock asks.
func _fill_ring() -> void:
	var want := config.alive_start + (config.alive_end - config.alive_start) * mini(tick, config.run_ticks) / config.run_ticks
	var alive := 0
	for i in recipes:
		if _alive(i):
			alive += 1
	for k in config.spawns_per_tick:
		if alive >= want:
			return
		_spawn(&"grunt")
		alive += 1


## A monster left far behind (not a boss, a Fighter or a summoned one) comes
## back into the ring ahead of the player.
func _recycle_far() -> void:
	if tick % 30 != 0:
		return
	var p := sim.fighters[player]
	var limit := config.recycle_px * CombatSim.UNITS_PER_PX
	for i in recipes:
		var r: Dictionary = recipes[i]
		if r.rank == &"boss" or r.rank == &"fighter" or not _alive(i):
			continue
		var f := sim.fighters[i]
		var d := f.pos - p.pos
		if absi(d.x) > limit or absi(d.y) > limit:
			f.pos = _ring_spot() * CombatSim.UNITS_PER_PX


## Shards in reach fly to the player; those it touches are taken. A run
## level comes each time enough are held.
func _move_shards() -> void:
	var p := sim.fighters[player]
	var pull := (pull_px() + p.stats.radius()) * CombatSim.UNITS_PER_PX
	var take := (config.take_px + p.stats.radius()) * CombatSim.UNITS_PER_PX
	var speed := config.shard_speed_px * CombatSim.UNITS_PER_PX / CombatSim.TICKS_PER_SECOND
	var k := 0
	while k < shard_pos.size():
		var d := p.pos - shard_pos[k]
		var far := maxi(absi(d.x), absi(d.y))
		if far <= take and d.x * d.x + d.y * d.y <= take * take:
			_gain_shards(shard_value[k])
			shard_pos.remove_at(k)
			shard_value.remove_at(k)
			continue
		if far <= pull and d.x * d.x + d.y * d.y <= pull * pull:
			var length := CombatSim.isqrt(d.x * d.x + d.y * d.y)
			shard_pos[k] += d * mini(speed, length) / maxi(length, 1)
		k += 1


func _gain_shards(n: int) -> void:
	shards += n
	while shards >= shards_for(run_level + 1):
		shards -= shards_for(run_level + 1)
		run_level += 1
		levels_waiting += 1
		events.append({"type": "level_up", "level": run_level})


func _drop_shard(at: Vector2i, value: int) -> void:
	if shard_pos.size() >= config.max_shards:
		shard_value[shard_value.size() - 1] += value
		return
	shard_pos.append(at)
	shard_value.append(value)


## The player's stats change (a card): Health keeps its share of the max.
func set_player_stats(stats: FighterStats) -> void:
	var f := sim.fighters[player]
	var share := f.health_milli * 1000 / maxi(f.max_health() * 1000, 1)
	stats.team = PLAYER_TEAM
	f.stats = stats
	f.health_milli = clampi(f.max_health() * share, 1, f.max_health() * 1000)
	f.mana_milli = mini(f.mana_milli, f.max_mana() * 1000)
	f.stamina_milli = mini(f.stamina_milli, f.max_stamina() * 1000)


## A card was picked: one run level fewer waiting.
func card_picked() -> void:
	levels_waiting = maxi(0, levels_waiting - 1)


# --- Spawning ---

func _alive(i: int) -> bool:
	var f := sim.fighters[i]
	return f.status != FighterState.Status.KO or f.is_bones()


## A monster of `rank` (a unit id for a boss's soldiers) comes in, at `at`
## (pixels) or in the ring. It knows where the player is. Returns its slot.
func _spawn(rank: StringName, fighter_id: StringName = &"", at := Vector2i(-99999, -99999)) -> int:
	var unit := rank
	var level := monster_level(rank if rank in [&"grunt", &"champion", &"elite", &"fighter"] else &"grunt")
	if rank == &"fighter":
		level = maxi(1, level + config.fighter_level_offset)
	var recipe := {"rank": rank, "unit": unit, "tile": Vector2i(_roll(3), 0), "level": level, "party": 1,
		"act": act}
	if fighter_id != &"":
		recipe.fighter = fighter_id
	var key := "%s|%s|%d|%d|%s" % [theme().id, rank, level, recipe.tile.x, fighter_id]
	if not _stats_cache.has(key):
		_stats_cache[key] = _horde(DungeonRunner.monster_stats(theme(), recipe), rank)
	return _place(_stats_cache[key], recipe, at)


## `stats` as a horde monster: its unit type's Health and damage scaled by
## the rank's percents (a boss's soldiers count as Grunts).
func _horde(stats: FighterStats, rank: StringName) -> FighterStats:
	if stats.unit == null:
		return stats
	var key := rank if config.health_percent.has(rank) else &"grunt"
	var unit: UnitData = stats.unit.duplicate()
	unit.health_percent = unit.health_percent * int(config.health_percent[key]) / 100
	unit.damage_percent = unit.damage_percent * int(config.damage_percent[key]) / 100
	stats.unit = unit
	stats.drop_coins = int(config.coins.get(key, 0))
	stats.coin_value = config.coin_value_per_level * maxi(stats.level, 1)
	return stats


func _spawn_boss(act_index: int) -> int:
	var saved := act
	act = act_index
	var level := monster_level(&"boss")
	var recipe := {"rank": &"boss", "unit": act_bosses[act_index], "tile": Vector2i.ZERO, "level": level,
		"party": 1, "act": act_index}
	var stats := _horde(DungeonRunner.monster_stats(themes[act_index], recipe), &"boss")
	act = saved
	var slot := _place(stats, recipe, Vector2i(-99999, -99999))
	events.append({"type": "boss", "fighter": slot, "name": stats.title(), "last": act_index == themes.size() - 1})
	return slot


## Puts a monster in a fallen one's slot when one has faded, else a new slot.
func _place(stats: FighterStats, recipe: Dictionary, at: Vector2i) -> int:
	var spot := at if at.x != -99999 else _ring_spot()
	var toward := sim.fighters[player].pos / CombatSim.UNITS_PER_PX - spot
	var facing := Facing.from_offset(toward.x, toward.y)
	var slot := -1
	for i in _ko_at:
		if tick - int(_ko_at[i]) >= config.corpse_ticks and _counted.has(i) and i != last_boss:
			slot = i
			break
	if slot >= 0:
		_ko_at.erase(slot)
		_counted.erase(slot)
		sim.replace_fighter(slot, stats, spot, facing)
	else:
		slot = sim.add_fighter(stats, spot, facing)
	sim.fighters[slot].provoked_by = player
	recipes[slot] = recipe
	top_level = maxi(top_level, int(recipe.level))
	return slot


## A spot in the ring around the player, inside the field.
func _ring_spot() -> Vector2i:
	return _around(sim.fighters[player].pos / CombatSim.UNITS_PER_PX, config.ring_px, config.ring_spread_px)


## A spot `radius` to `radius + spread` pixels from `center`, inside the field.
func _around(center: Vector2i, radius: int, spread: int) -> Vector2i:
	var step := _roll(CombatSim.ORBIT_STEPS)
	var r := radius + _roll(spread + 1)
	var cos_v := CombatSim.ORBIT_COS[step]
	var sin_v := CombatSim.ORBIT_COS[(step + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS]
	var edge := config.field_half_px - 40
	return Vector2i(clampi(center.x + cos_v * r / 1000, -edge, edge), clampi(center.y + sin_v * r / 1000, -edge, edge))


## A number from 0 to n - 1 from the run's own LCG.
func _roll(n: int) -> int:
	_rng = (_rng * 1103515245 + 12345) & CombatSim.RNG_MASK
	return (_rng >> 8) % maxi(n, 1)
