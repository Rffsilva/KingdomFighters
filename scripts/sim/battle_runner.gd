class_name BattleRunner
extends RefCounted
## Plays a siege in a CombatSim (docs/design/battles.md, Battles step 1: defend the castle): the gate of the
## Kingdom's castle at the far end of three lanes, the Kingdom's army in front of it (the players' battalions, led by a
## player or held by the garrison), and a race coming down the lanes in waves that end on a warlord with a war band.
## Soldiers are ordinary fighters run by the soldier AI with a goal (FighterState.ai_goal): a lane spot to hold,
## the enemy's end of the lane to push to, the leader to fall back to. The leader's order travels in the tick's
## input (SimInput.order). The gate is a fighter that only enemies can hurt: its Health is kept full each tick and what
## it lost is taken off the gate's strength. Call `step(inputs)` once a tick before CombatSim.step with the same inputs.
## Integer math only, its own seeded random numbers, like the other runners.
##
## Fighter slots: the players' first (as given), then the gate, then the Kingdom's soldiers, then the attackers.

const PLAYER_TEAM := 1
const MONSTER_TEAM := 2
const UNITS_DIR := "res://data/units/%s.tres"
const RACES_DIR := "res://data/races/%s.tres"
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const TRADES: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const MODE_DEFEND := &"defend"
const MODE_ATTACK := &"attack"
const HUMAN: RaceData = preload("res://data/races/human.tres")
## ArmorData.slot -> the FighterStats field it fills.
const ARMOR_SLOTS: Array[String] = ["helm", "gloves", "chest", "pants"]
## The six races an attacker is drawn from.
const RACES: Array[StringName] = [&"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]

var config: BattleConfig
var sim: CombatSim
var threat := 1
var race_id: StringName = &"goblin"
var race: RaceData
## The level of the Kingdom's soldiers (the players' average) and of the attackers.
var level := 1
var enemy_level := 1
## The players' fighters (leaders), the lane each leads and the order each last gave.
var players: Array[int] = []
var player_lane: Array[int] = []
var orders: Array[int] = []
## Ticks each leader has lain as a tombstone.
var down_ticks: Array[int] = []
## The gate's fighter slot, its strength at the start and what is left (thousandths).
var gate := -1
var gate_max := 0
var gate_milli := 0
## Kingdom soldier slot -> {kind, lane, n} (n: its place in the battalion). Attacker slot -> {rank, level, lane}.
var allies := {}
var recipes := {}
var tick := 0
var kills := 0
var won := false
var lost := false
## Why it was lost: "gate", "fallen" (a leader's tombstone not raised in time).
var lost_reason := ""
var final_push := false
## The attackers' slot of the warlord, -1 until it comes.
var warlord := -1
## What happened this tick, for the scene: {type: order | wave | warlord | ally_down | kill | gate_hit | final_push |
## rescue | won | lost, ...}.
var events: Array[Dictionary] = []
## Party netcode (OwnerSession): which of the `players` have a machine behind them (a seat nobody sits in holds a parked
## fighter that is down, so the seats and the fighters line up). Empty: every player is in, as in every other game.
var seated: Array[bool] = []
## What the host's runner shows for the end of the siege on every machine (BattleGame.owner_apply_world_state): the
## result the host made, so the outcome, the spoils and the losses are the same everywhere. Empty: `result()` works it out.
var result_override := {}
## Orders given between two ticks (player index, order): taken at the start of the next step.
var pending_orders: Array[Vector2i] = []
var _start_party := 1
var _queue: Array[Dictionary] = []
var _next := 0
var _rng := 1
var _counted := {}
var _ko_at := {}
var _rescuers: Array[int] = []
var _stats_cache := {}
var _spawned := 0
## The castle's part (docs/design/castle.md): the level soldiers fight at, the sworn fighters that lead the side lanes
## (slot -> lane) and the wall archers (slot -> spot). Neither counts in the army, so neither is ever "lost".
var soldier_level := 1
## The Armourer's siege kits this siege uses (Trades step 3): the percent they add to a defence's gate and to the damage of the
## Kingdom's archers. They change those two numbers only; no random call is made for them.
var kits := 0
var kit_gate_percent := 0
var kit_archer_percent := 0
var sworn := {}
var wall := {}
## The mode: defend (the default) or attack (docs/design/battles.md, Attack sieges). In an attack the Kingdom's army and
## the players march on the defender's gate: the gate and the defenders (`recipes`, `sworn` its leaders, `wall` its
## archers) are the monsters' team, and the siege is won when the gate falls.
var allied_leaders := {}
var mode: StringName = MODE_DEFEND
var defender := {}
## A territory's defence (docs/design/battles.md, Defending a territory): {territory, threat, race, level, soldiers, fort,
## garrison, governor_stats: Array[FighterStats]}; empty: the castle's defence. Not state: the same everywhere from the kit.
var outpost := {}


## `player_slots`: the leaders' fighters in the sim, already added (they are put in their lanes). `army`: the
## Kingdom's soldiers by kind ({"grunt": 4, ...}). `race_choice`: the attackers' race, drawn from the seed when empty.
## `castle` (optional): {gate_percent, level_bonus, wall_archers, sworn: Array[FighterStats]} read from the Kingdom's
## buildings by the scene through CastleEffects, so this class knows no building.
func _init(battle_config: BattleConfig, game_sim: CombatSim, seed_value: int, siege_threat: int, army: Dictionary,
		player_slots: Array[int], race_choice: StringName = &"", castle: Dictionary = {},
		siege_mode: StringName = MODE_DEFEND, defender_kit: Dictionary = {}, outpost_kit: Dictionary = {},
		present: Array = []) -> void:
	config = battle_config
	mode = siege_mode
	defender = defender_kit
	outpost = outpost_kit if siege_mode == MODE_DEFEND else {}
	sim = game_sim
	threat = clampi(int(defender_kit.get("threat", siege_threat)) if siege_mode == MODE_ATTACK else siege_threat, 1, config.max_threat)
	if is_outpost():
		threat = clampi(int(outpost.get("threat", siege_threat)), 1, config.max_threat)
		if str(outpost.get("race", "")) != "":
			race_choice = StringName(str(outpost.race))
	_rng = (seed_value & CombatSim.RNG_MASK) | 1
	if is_attack() and defender.get("race", "") != "":
		race_choice = StringName(str(defender.race))
	race_id = race_choice if race_choice != &"" else RACES[_roll(RACES.size())]
	race = load(RACES_DIR % race_id)
	players = player_slots.duplicate()
	var total := 0
	var here := 0
	for k in players.size():
		var f := sim.fighters[players[k]]
		var in_seat: bool = k >= present.size() or bool(present[k])
		seated.append(in_seat)
		f.stats.team = PLAYER_TEAM
		f.stats.tombstone = true
		if in_seat:
			total += f.stats.level
			here += 1
		player_lane.append(_lane_order()[k % config.lanes])
		orders.append(config.default_order)
		down_ticks.append(0 if in_seat else config.tombstone_ticks)
	_start_party = maxi(here, 1)
	level = total / _start_party
	enemy_level = config.enemy_level(level, threat)
	if is_attack():
		enemy_level = clampi(int(defender.get("level", enemy_level)), 1, config.enemy_level_cap)
	if is_outpost() and int(outpost.get("level", 0)) > 0:
		enemy_level = clampi(int(outpost.level), 1, config.enemy_level_cap)
	soldier_level = level + int(castle.get("level_bonus", 0))
	kits = clampi(int(castle.get("kits", 0)), 0, TRADES.siege_kit_cap)
	kit_gate_percent = TRADES.kits_gate(kits)
	kit_archer_percent = TRADES.kits_archers(kits)
	if is_attack():
		_start_attack(army, castle)
		return
	if is_outpost():
		_start_outpost(army, castle)
		return
	_make_gate(int(castle.get("gate_percent", 100)) + kit_gate_percent)
	_place_army(army)
	_place_wall_archers(mini(int(castle.get("wall_archers", 0)), config.max_wall_archers))
	_place_sworn(castle.get("sworn", []))
	_make_queue()


# --- Geometry (pixels; the sim holds hundredths) ---

## The lanes in the order leaders take them: the leader's lane first, then the others from the left.
func _lane_order() -> Array[int]:
	var out: Array[int] = [config.leader_lane]
	for l in config.lanes:
		if l != config.leader_lane:
			out.append(l)
	return out


func lane_x(lane: int) -> int:
	return (2 * lane - (config.lanes - 1)) * config.lane_spacing_px / 2


func gate_pos_px() -> Vector2i:
	return Vector2i(0, config.gate_y_px)


## Where the `n`th soldier of a battalion stands in `lane` on the hold line (pixels).
func hold_spot_px(lane: int, n: int) -> Vector2i:
	var col := n % 4
	var row := n / 4
	return Vector2i(lane_x(lane) + (2 * col - 3) * config.rank_spacing_px / 2,
			config.gate_y_px + config.hold_line_px + row * config.rank_spacing_px)


func push_spot_px(lane: int, n: int) -> Vector2i:
	var hold := hold_spot_px(lane, n)
	return Vector2i(hold.x, config.spawn_y_px - config.push_stop_px + (n / 4) * config.rank_spacing_px)


## Where an attacker of `lane` walks to: in front of the gate, spread by lane.
func gate_front_px(lane: int) -> Vector2i:
	return Vector2i((2 * lane - (config.lanes - 1)) * config.gate_goal_spread_px / 2, config.gate_y_px + config.gate_front_px)


## The sim configuration of a siege: the base one with the field's walls and tombstones.
static func sim_config(base: SimConfig, battle: BattleConfig) -> SimConfig:
	var c: SimConfig = base.duplicate()
	c.arena_half_width = battle.field_half_x_px
	c.arena_half_height = battle.field_half_y_px
	# The castle's wall, solid across the field from its top edge to its front face. The gate's body fills the gap in
	# it, so the gate is attacked from before it and nobody slips past it.
	var left := -battle.field_half_x_px
	var top := -battle.field_half_y_px
	var front: int = battle.gate_y_px + battle.wall_front_px
	var gap: int = battle.wall_gate_gap_px
	c.walls = [Rect2i(left, top, -gap - left, front - top), Rect2i(gap, top, battle.field_half_x_px - gap, front - top),
		Rect2i(-gap, top, gap * 2, battle.gate_y_px - gap - top)]
	return c


## The army dealt into battalions (arrays of kinds), the leader's first: the leader's battalion is filled to
## `battalion_size` before the next one gets a soldier, then the garrison's lanes in turn; inside that every kind is
## dealt round the battalions in turn so each gets its Elite and its share of the rest.
static func battalions(army: Dictionary, battle: BattleConfig) -> Array:
	var total := 0
	for kind in BattleConfig.KINDS:
		total += maxi(int(army.get(str(kind), 0)), 0)
	total = mini(total, battle.army_cap())
	var count := mini((total + battle.battalion_size - 1) / maxi(battle.battalion_size, 1), battle.max_battalions)
	var out := []
	var room: Array[int] = []
	for b in count:
		out.append([] as Array[StringName])
		room.append(mini(battle.battalion_size, total - b * battle.battalion_size))
	var at := 0
	for kind in BattleConfig.KINDS:
		for k in maxi(int(army.get(str(kind), 0)), 0):
			var tries := 0
			while tries < count and out[at % count].size() >= room[at % count]:
				at += 1
				tries += 1
			if tries >= count:
				return out
			out[at % count].append(kind)
			at += 1
	return out


# --- Attack: the mirror (docs/design/battles.md, Attack sieges) ---

## Where the `n`th soldier of an attacking battalion stands at the start (pixels): the first rank in front, ranks behind.
func attack_spot_px(lane: int, n: int) -> Vector2i:
	return Vector2i(lane_x(lane) + (2 * (n % 4) - 3) * config.rank_spacing_px / 2,
			config.spawn_y_px - config.attack_start_px + (n / 4) * config.rank_spacing_px)


## Where an attacking soldier walks to under Push: in front of the defender's gate, spread by rank.
func attack_push_spot_px(lane: int, n: int) -> Vector2i:
	return Vector2i(lane_x(lane) + (2 * (n % 4) - 3) * config.rank_spacing_px / 2,
			config.gate_y_px + config.gate_front_px + (n / 4) * config.rank_spacing_px)


func _start_attack(army: Dictionary, castle: Dictionary) -> void:
	var walls := int(defender.get("walls", 0))
	_make_gate(CastleEffects.gate_percent_at(walls, CASTLE))
	var order := _lane_order()
	var deals := battalions(army, config)
	for k in players.size():
		orders[k] = config.attack_default_order
	for b in deals.size():
		var lane: int = order[b]
		var kinds: Array = deals[b]
		for n in kinds.size():
			var spot := attack_spot_px(lane, n)
			var slot := sim.add_fighter(ally_stats(kinds[n], n), spot, 0)
			sim.fighters[slot].facing = Facing.from_offset(0, config.gate_y_px - spot.y)
			allies[slot] = {"kind": kinds[n], "lane": lane, "n": n}
			_set_goal(sim.fighters[slot], spot, config.hold_leash_px)
	for k in players.size():
		if not seated[k]:
			continue
		var spot := attack_spot_px(player_lane[k], 0) - Vector2i(0, config.rank_spacing_px * 2)
		var f := sim.fighters[players[k]]
		f.pos = spot * CombatSim.UNITS_PER_PX
		f.facing = Facing.from_offset(0, config.gate_y_px - spot.y)
	_place_sworn(castle.get("sworn", []))
	_place_garrison()
	_place_wall_archers_defender(mini(CastleEffects.wall_archers_at(int(defender.get("watchtower", 0)), CASTLE), config.max_wall_archers))
	_place_defender_leaders(defender.get("leader_stats", []))


## The soldiers who defend: the kit's count by kind, or the standard garrison of the threat, dealt into the lanes like
## an army and holding the line in front of the gate.
func _place_garrison() -> void:
	var soldiers: Variant = defender.get("soldiers", null)
	var mix: Dictionary = soldiers if soldiers is Dictionary and not soldiers.is_empty() else config.garrison_of(threat)
	var order := _lane_order()
	var deals := battalions(mix, config)
	for b in deals.size():
		var lane: int = order[b]
		var kinds: Array = deals[b]
		for n in kinds.size():
			var spot := hold_spot_px(lane, n)
			_defender_at(kinds[n], n, spot, lane, config.hold_leash_px)


func _defender_at(rank: StringName, variant: int, spot: Vector2i, lane: int, leash: int) -> int:
	_spawned += 1
	var slot := sim.add_fighter(enemy_stats(rank, variant), spot, 0)
	sim.fighters[slot].facing = Facing.from_offset(0, config.spawn_y_px - spot.y)
	recipes[slot] = {"rank": rank, "level": enemy_level, "lane": lane}
	_set_goal(sim.fighters[slot], spot, leash)
	return slot


func _place_wall_archers_defender(count: int) -> void:
	for i in count:
		var x := 0 if count == 1 else (2 * i - (count - 1)) * config.wall_archer_spread_px / (2 * (count - 1))
		var spot := Vector2i(x, config.gate_y_px + config.wall_archer_back_px)
		var slot := _defender_at(&"archer", i, spot, config.lanes / 2, config.wall_archer_leash_px)
		wall[slot] = spot


## The defence's leaders (stats built by the caller, AI profile set): up to one a lane, the middle first.
func _place_defender_leaders(list: Array) -> void:
	var order := _lane_order()
	for k in mini(mini(list.size(), order.size()), 3):
		var stats: FighterStats = list[k]
		stats.team = MONSTER_TEAM
		stats.refill_on_ko = false
		var spot := hold_spot_px(order[k], 0) - Vector2i(0, config.rank_spacing_px * config.sworn_lane_back_ranks)
		var slot := sim.add_fighter(stats, spot, 0)
		sim.fighters[slot].facing = Facing.from_offset(0, config.spawn_y_px - spot.y)
		sworn[slot] = order[k]
		_set_goal(sim.fighters[slot], spot, config.hold_leash_px)

# --- Defending a territory (docs/design/battles.md) ---

## The same siege for one of the realm's territories: its Fort sets the gate's strength and the wall archers, the
## garrison's soldiers stand in front of the Kingdom's army from the start (they are not the army, so never "lost"),
## and the governor leads a lane as a sworn fighter does. The raiders come in the waves of the threat, of the kit's race,
## level and count.
func _start_outpost(army: Dictionary, castle: Dictionary) -> void:
	var fort := clampi(int(outpost.get("fort", 0)), 0, config.max_fort)
	_make_gate(config.fort_gate_percent_of(fort) + kit_gate_percent)
	_place_army(army)
	_place_garrison_soldiers(int(outpost.get("garrison", 0)))
	_place_wall_archers(mini(CastleEffects.wall_archers_at(config.fort_watch_level_of(fort), CASTLE), config.max_wall_archers))
	var leaders: Array = []
	var governor: Variant = outpost.get("governor_stats", [])
	if governor is Array:
		leaders.append_array(governor)
	leaders.append_array(castle.get("sworn", []))
	_place_sworn(leaders)
	_make_queue()


func is_outpost() -> bool:
	return not outpost.is_empty()


## The garrison's soldiers, `count` of them by the config's split of kinds, dealt round the lanes on the ranks in front
## of the army's. They hold their places whatever the order (they live there), and are marked so no result counts them.
func _place_garrison_soldiers(count: int) -> void:
	var order := _lane_order()
	var kinds := config.garrison_kinds(mini(maxi(count, 0), config.outpost_garrison_cap))
	for i in kinds.size():
		var lane: int = order[i % order.size()]
		var n: int = config.battalion_size + i / order.size()
		var spot := hold_spot_px(lane, n)
		var slot := sim.add_fighter(ally_stats(kinds[i], n), spot, 0)
		sim.fighters[slot].facing = Facing.from_offset(0, config.spawn_y_px - spot.y)
		allies[slot] = {"kind": kinds[i], "lane": lane, "n": n, "garrison": true}
		_set_goal(sim.fighters[slot], spot, config.hold_leash_px)


# --- Making the field ---

func is_attack() -> bool:
	return mode == MODE_ATTACK


func _make_gate(percent := 100) -> void:
	var stats: FighterStats = DungeonRunner.BASE.duplicate()
	stats.display_name = "Gate"
	stats.max_health = 1000000
	stats.ai = null
	stats.ai_attack_interval = 0
	stats.team = MONSTER_TEAM if is_attack() else PLAYER_TEAM
	stats.refill_on_ko = false
	stats.helm = null
	stats.gloves = null
	stats.chest = null
	stats.pants = null
	stats.level = 1
	gate = sim.add_fighter(stats, gate_pos_px(), 4)
	gate_max = config.gate_strength(enemy_level, threat) * maxi(percent, 1) / 100
	gate_milli = gate_max * 1000


func _place_army(army: Dictionary) -> void:
	var order := _lane_order()
	var deals := battalions(army, config)
	for b in deals.size():
		var lane: int = order[b]
		var kinds: Array = deals[b]
		for n in kinds.size():
			var kind: StringName = kinds[n]
			var spot := hold_spot_px(lane, n)
			var slot := sim.add_fighter(ally_stats(kind, n), spot, 0)
			sim.fighters[slot].facing = Facing.from_offset(0, config.spawn_y_px - spot.y)
			allies[slot] = {"kind": kind, "lane": lane, "n": n}
			_set_goal(sim.fighters[slot], spot, config.hold_leash_px)
	for k in players.size():
		if not seated[k]:
			continue
		var spot := hold_spot_px(player_lane[k], 0) - Vector2i(0, config.rank_spacing_px * 2)
		var f := sim.fighters[players[k]]
		f.pos = spot * CombatSim.UNITS_PER_PX
		f.facing = Facing.from_offset(0, config.spawn_y_px - spot.y)


## The Watchtower's archers: stationary allied archers behind the gate, not part of the army.
func _place_wall_archers(count: int) -> void:
	for i in count:
		var x := 0 if count == 1 else (2 * i - (count - 1)) * config.wall_archer_spread_px / (2 * (count - 1))
		var spot := Vector2i(x, config.gate_y_px + config.wall_archer_back_px)
		var slot := sim.add_fighter(ally_stats(&"archer", i), spot, 0)
		sim.fighters[slot].facing = Facing.from_offset(0, config.spawn_y_px - spot.y)
		wall[slot] = spot
		_set_goal(sim.fighters[slot], spot, config.wall_archer_leash_px)


## The Kingdom's sworn fighters (built stats, AI profile set by the scene) lead the lanes no player leads.
func _place_sworn(list: Array) -> void:
	var lanes: Array[int] = []
	for l in _lane_order():
		var led := false
		for k in players.size():
			if player_lane[k] == l and seated[k]:
				led = true
		if not led:
			lanes.append(l)
	for k in mini(list.size(), lanes.size()):
		var stats: FighterStats = list[k]
		stats.team = PLAYER_TEAM
		stats.refill_on_ko = false
		var spot := hold_spot_px(lanes[k], 0) - Vector2i(0, config.rank_spacing_px * config.sworn_lane_back_ranks)
		if is_attack():
			spot = attack_spot_px(lanes[k], 0) - Vector2i(0, config.rank_spacing_px)
		var slot := sim.add_fighter(stats, spot, 0)
		sim.fighters[slot].facing = Facing.from_offset(0, (config.gate_y_px if is_attack() else config.spawn_y_px) - spot.y)
		allied_leaders[slot] = lanes[k]
		if not is_attack():
			sworn[slot] = lanes[k]
		_set_goal(sim.fighters[slot], spot, config.hold_leash_px)


## The stats of one of the Kingdom's soldiers: its unit type (Grunt, Champion, Elite) and weapon, at the leaders' level.
func ally_stats(kind: StringName, variant := 0) -> FighterStats:
	var key := "ally|%s" % kind
	if not _stats_cache.has(key):
		var unit: UnitData = load(UNITS_DIR % BattleConfig.unit_of(kind)).duplicate()
		unit.health_percent = unit.health_percent * config.ally_health_percent / 100
		unit.damage_percent = unit.damage_percent * config.ally_damage_percent / 100
		if kind == &"archer":
			unit.damage_percent = unit.damage_percent * (100 + kit_archer_percent) / 100
		unit.potion_drop_percent = 0
		var stats := DungeonRunner.BASE.with_race(HUMAN, unit).equipped_as_soldier(variant)
		# The Kingdom's own armor in place of the unit type's shared pieces (the same defense and weight).
		for piece in config.armor_for(unit.id):
			stats.set(ARMOR_SLOTS[piece.slot], piece)
		stats.weapon = config.weapon_of(kind)
		stats.display_name = "%s" % unit.display_name
		stats.level = clampi(soldier_level, 1, RaceFighters.stat_rules().max_level)
		stats.deep_levels = maxi(soldier_level - RaceFighters.stat_rules().max_level, 0)
		stats.team = PLAYER_TEAM
		stats.refill_on_ko = false
		_stats_cache[key] = stats
	return _stats_cache[key]


## The stats of an attacker of `rank` (grunt, archer, champion, elite) or the warlord.
func enemy_stats(rank: StringName, variant: int) -> FighterStats:
	var key := "enemy|%s|%d" % [rank, variant if rank == &"warlord" else variant % 2]
	if not _stats_cache.has(key):
		var stats: FighterStats
		if rank == &"warlord":
			var fighter := RaceFighters.pick(race_id, _rng)
			stats = DungeonRunner.named_fighter_stats(fighter.id, race, enemy_level)
		else:
			stats = DungeonRunner.soldier_stats(race, BattleConfig.unit_of(rank), enemy_level, variant, true, rank == &"archer")
		var unit: UnitData = stats.unit.duplicate()
		unit.health_percent = unit.health_percent * config.enemy_health_percent / 100
		unit.damage_percent = unit.damage_percent * config.enemy_damage_percent / 100
		unit.potion_drop_percent = 0
		stats.unit = unit
		stats.drop_coins = 0
		stats.coin_value = 0
		stats.drop_potions = 0
		stats.party_scale = _start_party
		_stats_cache[key] = stats
	return _stats_cache[key]


func _make_queue() -> void:
	if is_attack():
		return
	var waves := config.waves_of(threat)
	var last_base := 0
	for w in waves:
		var base := config.wave_first_tick + w * config.wave_interval_ticks
		last_base = base
		var mix := config.wave_mix(threat, w)
		var idx := 0
		for rank in [&"grunt", &"archer", &"champion", &"elite"]:
			for k in int(mix.get(rank, 0)):
				_queue.append({"tick": base + idx * config.wave_trickle_ticks, "rank": rank, "lane": (idx + w) % config.lanes,
						"dx": _roll(config.spawn_spread_px + 1) - config.spawn_spread_px / 2, "wave": w})
				idx += 1
	var at := last_base + config.warlord_delay_ticks
	var lane := config.lanes / 2
	_queue.append({"tick": at, "rank": &"warlord", "lane": lane, "dx": 0, "wave": waves})
	var band: Array[StringName] = []
	for k in _list_at(config.warband_elites):
		band.append(&"elite")
	for k in _list_at(config.warband_champions):
		band.append(&"champion")
	for k in band.size():
		_queue.append({"tick": at, "rank": band[k], "lane": lane, "dx": (k - band.size() / 2) * config.rank_spacing_px,
				"wave": waves, "band": true})
	if is_outpost() and int(outpost.get("soldiers", 0)) > 0:
		_queue = _scaled_to(_queue, int(outpost.soldiers))
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tick < b.tick)


## The raid's soldiers spread to exactly `count`: every standard soldier stays or is dropped or doubled in turn, so
## each wave and each kind keeps its share (the raid is the threat's waves, only of the kit's size).
func _scaled_to(entries: Array[Dictionary], count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var soldiers: Array[Dictionary] = []
	for e in entries:
		if e.rank == &"warlord":
			out.append(e)
		else:
			soldiers.append(e)
	var total := soldiers.size()
	for i in total:
		var copies := (i + 1) * count / total - i * count / total
		for c in copies:
			var e := soldiers[i].duplicate()
			e.tick = int(e.tick) + c * config.wave_trickle_ticks
			e.lane = (int(e.lane) + c) % config.lanes
			out.append(e)
	return out


func _list_at(list: Array[int]) -> int:
	return list[clampi(threat - 1, 0, list.size() - 1)] if not list.is_empty() else 0


# --- Each tick ---

func step(inputs: Array[SimInput] = []) -> void:
	events.clear()
	if won or lost:
		return
	_take_orders(inputs)
	_keep_gate()
	_count_falls()
	_spawn_due()
	_assign_goals()
	_check_end()
	tick += 1


func _take_orders(inputs: Array[SimInput]) -> void:
	for k in players.size():
		var slot := players[k]
		if slot < inputs.size() and inputs[slot] != null and inputs[slot].order != BattleConfig.ORDER_NONE:
			_set_order(k, inputs[slot].order)
	for given in pending_orders:
		_set_order(given.x, given.y)
	pending_orders.clear()


func _set_order(k: int, order: int) -> void:
	var o := clampi(order, BattleConfig.ORDER_PUSH, BattleConfig.ORDER_FALL_BACK)
	if k >= 0 and k < orders.size() and o != orders[k]:
		orders[k] = o
		events.append({"type": "order", "player": k, "order": o})


## Party netcode: player `k` gave `order` (the host's runner takes it at its next step).
func give_order(k: int, order: int) -> void:
	pending_orders.append(Vector2i(k, order))


## Party netcode, a guest's machine: the host decides the battle, nothing happens here.
func step_victim() -> void:
	pass


## The stats of an attacker made again from its recipe (a soldier the host brought in, told to a guest).
func stats_for(recipe: Dictionary) -> FighterStats:
	return enemy_stats(recipe.rank, int(recipe.get("v", 0)))


## What the gate lost since last tick comes off its strength; it is then made whole and stands where it stood.
func _keep_gate() -> void:
	var g := sim.fighters[gate]
	var full := g.max_health() * 1000
	var taken := maxi(full - g.health_milli, 0)
	if taken > 0:
		gate_milli -= taken
		events.append({"type": "gate_hit", "damage": taken / 1000})
	if final_push and not is_attack():
		gate_milli -= gate_max * config.final_push_permille_per_second / CombatSim.TICKS_PER_SECOND
	reset_gate()
	gate_milli = maxi(gate_milli, 0)


## The gate's fighter made whole again where it stands (every tick on the host; a guest's machine, which does not decide
## the gate's strength, does it after each of its own).
func reset_gate() -> void:
	var g := sim.fighters[gate]
	g.health_milli = g.max_health() * 1000
	g.barrier_milli = g.max_barrier() * 1000
	g.status = FighterState.Status.FREE
	g.clear_action()
	g.hitstop_ticks = 0
	g.stagger_milli = 0
	g.poise_milli = 0
	g.status_effect = null
	g.status_ticks = 0
	g.pos = gate_pos_px() * CombatSim.UNITS_PER_PX


func _count_falls() -> void:
	for slot in allies:
		var f := sim.fighters[slot]
		if f.status == FighterState.Status.KO and not _counted.has(slot):
			_counted[slot] = true
			events.append({"type": "ally_down", "fighter": slot, "kind": allies[slot].kind})
	for slot in recipes:
		var f := sim.fighters[slot]
		if f.status != FighterState.Status.KO or f.is_bones():
			continue
		if not _ko_at.has(slot):
			_ko_at[slot] = tick
		if _counted.has(slot):
			continue
		_counted[slot] = true
		kills += 1
		events.append({"type": "kill", "fighter": slot, "rank": recipes[slot].rank})


func _alive(slot: int) -> bool:
	if slot >= sim.fighters.size():
		return false
	var f := sim.fighters[slot]
	return f.status != FighterState.Status.KO or f.is_bones()


## Attackers alive (a pile of bones that will get up counts).
func enemies_alive() -> int:
	var n := 0
	for slot in recipes:
		if _alive(slot):
			n += 1
	return n


func _spawn_due() -> void:
	var flush := final_push
	while _next < _queue.size() and (_queue[_next].tick <= tick or flush):
		var e: Dictionary = _queue[_next]
		_next += 1
		var slot := _spawn_enemy(e)
		if e.rank == &"warlord":
			warlord = slot
			events.append({"type": "warlord", "fighter": slot, "name": sim.fighters[slot].stats.display_name})
		elif int(e.get("wave", 0)) != _wave_seen and not e.get("band", false):
			events.append({"type": "wave", "wave": e.wave})
		_wave_seen = e.wave if not e.get("band", false) else _wave_seen
var _wave_seen := -1


func _spawn_enemy(e: Dictionary) -> int:
	var rank: StringName = e.rank
	_spawned += 1
	var stats := enemy_stats(rank, _spawned)
	var at := Vector2i(lane_x(e.lane) + int(e.dx), config.spawn_y_px + (_spawned % 3) * 40)
	var facing := Facing.from_offset(0, config.gate_y_px - at.y)
	var slot := -1
	for i in _ko_at:
		if tick - int(_ko_at[i]) >= config.corpse_ticks and _counted.has(i) and recipes.has(i) and i != warlord:
			slot = i
			break
	if slot >= 0:
		_ko_at.erase(slot)
		_counted.erase(slot)
		sim.replace_fighter(slot, stats, at, facing)
	else:
		slot = sim.add_fighter(stats, at, facing)
	recipes[slot] = {"rank": rank, "level": enemy_level, "lane": e.lane, "v": _spawned}
	_set_goal(sim.fighters[slot], gate_front_px(e.lane), -1)
	return slot


func _set_goal(f: FighterState, spot_px: Vector2i, leash_px: int) -> void:
	f.ai_goal_on = true
	f.ai_goal = spot_px * CombatSim.UNITS_PER_PX
	f.ai_goal_leash = leash_px
	f.ai_goal_radius = config.goal_radius_px
	f.ai_rescue = -1


## Each Kingdom soldier's goal this tick from its battalion's order; the fallen leaders' tombstones get their rescuers.
func _assign_goals() -> void:
	_pick_rescuers()
	for slot in allies:
		var f := sim.fighters[slot]
		if f.status == FighterState.Status.KO:
			continue
		var info: Dictionary = allies[slot]
		var order := BattleConfig.ORDER_HOLD
		var leader := -1
		for k in players.size():
			if player_lane[k] == info.lane:
				order = orders[k]
				leader = players[k]
		if (leader >= 0 and sim.fighters[leader].status == FighterState.Status.KO) or info.get("garrison", false):
			order = BattleConfig.ORDER_HOLD
		match order:
			BattleConfig.ORDER_PUSH:
				_set_goal(f, attack_push_spot_px(info.lane, info.n) if is_attack() else push_spot_px(info.lane, info.n), -1)
			BattleConfig.ORDER_FALL_BACK:
				var around := Vector2i((info.n % 4 * 2 - 3) * config.rank_spacing_px / 2, (info.n / 4 + 1) * config.rank_spacing_px)
				_set_goal(f, sim.fighters[leader].pos / CombatSim.UNITS_PER_PX + around, config.fall_back_leash_px)
			_:
				_set_goal(f, attack_spot_px(info.lane, info.n) if is_attack() else hold_spot_px(info.lane, info.n), config.hold_leash_px)
		if slot in _rescuers:
			f.ai_rescue = _rescue_target
		if order == BattleConfig.ORDER_FALL_BACK:
			f.ai_goal_radius = config.goal_radius_px / 2
var _rescue_target := -1


## While a leader lies as a tombstone, the nearest standing melee soldiers of the army are sent to break it.
func _pick_rescuers() -> void:
	_rescuers.clear()
	_rescue_target = -1
	for k in players.size():
		var t := sim.fighters[players[k]]
		if not t.is_tombstone():
			continue
		_rescue_target = players[k]
		var scored: Array[Vector2i] = []
		for slot in allies:
			var f := sim.fighters[slot]
			if f.status == FighterState.Status.KO or allies[slot].kind == &"archer":
				continue
			var d := f.pos - t.pos
			scored.append(Vector2i(CombatSim.isqrt(d.x * d.x + d.y * d.y), slot))
		scored.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
		for k2 in mini(config.rescuers, scored.size()):
			_rescuers.append(scored[k2].y)
		events.append({"type": "rescue", "player": k, "soldiers": _rescuers.size()})
		return


func _check_end() -> void:
	if is_attack():
		_check_attack_end()
		return
	if gate_milli <= 0:
		lost = true
		lost_reason = "gate"
		events.append({"type": "lost", "reason": lost_reason})
		return
	var standing := 0
	for k in players.size():
		var f := sim.fighters[players[k]]
		if f.is_tombstone():
			down_ticks[k] += 1
		elif f.status == FighterState.Status.KO:
			down_ticks[k] = config.tombstone_ticks
		else:
			down_ticks[k] = 0
			standing += 1
	if standing == 0 and not players.is_empty():
		var longest := 0
		for t in down_ticks:
			longest = maxi(longest, t)
		if longest >= config.tombstone_ticks:
			lost = true
			lost_reason = "fallen"
			events.append({"type": "lost", "reason": lost_reason})
			return
	if tick >= config.clock_ticks and not final_push:
		final_push = true
		events.append({"type": "final_push"})
	if _next >= _queue.size() and enemies_alive() == 0:
		won = true
		events.append({"type": "won"})


## The attack is won when the defender's gate falls. It is lost when every leader has lain past the tombstone time, when
## the army and the leaders are spent (no soldier and no leader stands), or when the clock runs out.
func _check_attack_end() -> void:
	if gate_milli <= 0:
		won = true
		events.append({"type": "won"})
		return
	var standing := 0
	for k in players.size():
		var f := sim.fighters[players[k]]
		if f.is_tombstone():
			down_ticks[k] += 1
		elif f.status == FighterState.Status.KO:
			down_ticks[k] = config.tombstone_ticks
		else:
			down_ticks[k] = 0
			standing += 1
	var soldiers := 0
	for slot in allies:
		if sim.fighters[slot].status != FighterState.Status.KO:
			soldiers += 1
	var reason := ""
	if standing == 0 and not players.is_empty():
		var longest := 0
		for t in down_ticks:
			longest = maxi(longest, t)
		if longest >= config.tombstone_ticks:
			reason = "fallen"
		elif soldiers == 0:
			reason = "spent"
	if reason == "" and tick >= config.attack_clock_ticks:
		reason = "clock"
	if reason != "":
		lost = true
		lost_reason = reason
		events.append({"type": "lost", "reason": reason})


# --- The result ---

## What a siege came to, for KingdomState.apply_battle and the screen: {won, reason, threat, race, level, ticks, kills,
## lost: {kind: n}, survivors: {kind: n}, gate_left, gate_damage, gate_max}. The soldiers still down count as lost.
func result() -> Dictionary:
	if not result_override.is_empty():
		return result_override
	var gone := {}
	var kept := {}
	for slot in allies:
		if allies[slot].get("garrison", false):
			continue
		var kind := str(allies[slot].kind)
		if sim.fighters[slot].status == FighterState.Status.KO:
			gone[kind] = int(gone.get(kind, 0)) + 1
		else:
			kept[kind] = int(kept.get(kind, 0)) + 1
	var left := gate_milli / 1000
	var out := {"won": won, "reason": lost_reason, "threat": threat, "race": race_id, "level": enemy_level, "ticks": tick,
		"kills": kills, "lost": gone, "survivors": kept, "gate_left": left, "gate_damage": gate_max - left, "gate_max": gate_max}
	if is_attack():
		out["mode"] = MODE_ATTACK
		out["spoils"] = config.spoils_of(threat) if won else 0
	if is_outpost():
		out["territory"] = int(outpost.get("territory", -1))
		out["spoils"] = config.spoils_of(threat) if won else 0
	return out


func is_over() -> bool:
	return won or lost


# --- Saving (rollback) ---

func save() -> Dictionary:
	return {"tick": tick, "kills": kills, "won": won, "lost": lost, "reason": lost_reason, "final_push": final_push,
		"warlord": warlord, "gate_milli": gate_milli, "orders": orders.duplicate(), "down": down_ticks.duplicate(),
		"allies": allies.duplicate(true), "sworn": sworn.duplicate(), "wall": wall.duplicate(), "recipes": recipes.duplicate(true), "next": _next, "rng": _rng,
		"counted": _counted.duplicate(), "ko_at": _ko_at.duplicate(), "spawned": _spawned, "wave_seen": _wave_seen}


func load(state: Dictionary) -> void:
	tick = state.tick
	kills = state.kills
	won = state.won
	lost = state.lost
	lost_reason = state.reason
	final_push = state.final_push
	warlord = state.warlord
	gate_milli = state.gate_milli
	orders.assign(state.orders)
	down_ticks.assign(state.down)
	allies = state.allies.duplicate(true)
	sworn = state.get("sworn", {}).duplicate()
	wall = state.get("wall", {}).duplicate()
	recipes = state.recipes.duplicate(true)
	_next = state.next
	_rng = state.rng
	_counted = state.counted.duplicate()
	_ko_at = state.ko_at.duplicate()
	_spawned = state.spawned
	_wave_seen = state.wave_seen
	events.clear()


## A number that is the same everywhere when the runner's state is.
func checksum() -> int:
	return ("%d|%d|%d|%d|%s|%s|%d|%d|%s|%d|%d" % [tick, kills, gate_milli, _next, orders, down_ticks, _rng, warlord,
		final_push, recipes.size(), int(won) * 2 + int(lost)]).hash()


func _roll(n: int) -> int:
	_rng = (_rng * 1103515245 + 12345) & CombatSim.RNG_MASK
	return (_rng >> 8) % maxi(n, 1)
