class_name DungeonRunner
extends RefCounted
## Plays a DungeonMap in a CombatSim: puts the monsters in their rooms, wakes
## a room's monsters when a player walks in, brings an ambush's or a boss's
## monsters in when a player steps into their room. There are no doors: every
## room stays open. Call `step()` once a tick before CombatSim.step. Integer
## math only, like the sim.
##
## Kills are turned into XP as they happen (docs/design/experience.md) and each player's chest opens once the
## chest room is cleared.

const PLAYER_TEAM := 1
const MONSTER_TEAM := 2
## What a monster is built on: a Brigand, with the race and unit of its spawn.
const BASE: FighterStats = preload("res://data/fighters/brigand.tres")
const UNITS_DIR := "res://data/units/%s.tres"
const RACES_DIR := "res://data/races/%s.tres"
## A boss whose unit type isn't built yet (the Graveyard's placeholders) is an
## Elite of the race.
const BOSS_STAND_IN := &"elite"
## Soldiers a boss calls: never more than this many alive at once per boss.
const MAX_REINFORCEMENTS := 8
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const LOOT: LootConfig = preload("res://data/loot_config.tres")
const DEEP: DeepConfig = preload("res://data/dungeons/deep_config.tres")

var map: DungeonMap
var theme: DungeonTheme
var sim: CombatSim
## The players' fighters in the sim.
var players: Array[int] = []
## Whether each player's seat has someone in it. A seat with nobody (an online
## descent has four seats, whoever isn't there yet or has left) is left out of
## everything: the XP split, the spikes.
var seated: Array[bool] = []
## Per room: {entered, cleared, monsters (fighter indexes)}.
var rooms: Array[Dictionary] = []
## What happened this tick, for the view: {type: ambush | reinforcement |
## kill | chest_opened, ...}.
var events: Array[Dictionary] = []
## The chest room's monsters are dead: the dungeon is won.
var finished := false
## Every player is down.
var failed := false
## The XP each player (same order as `players`) has earned so far: their share
## of the kills, and the chest's once opened. The mode picks the XpConfig's
## percent (0 Easy, 1 Medium, 2 Hardcore).
var kill_xp: Array[int] = []
var chest_xp: Array[int] = []
var mode := 0
## Per player: whether their chest was opened.
var chest_opened: Array[bool] = []
## The kills so far, for tests and the end screen.
var kills := 0
var _spawn_of := {}
var _counted := {}
var _spikes: Array[Dictionary] = []
## The soldiers bosses called, and how many calls so far (where they land).
var _reinforcements: Array[int] = []
## Reinforcement fighter -> the spawn dictionary its stats were made from (so a
## newcomer to an online descent can rebuild them).
var _made := {}
var _called := 0
## Clutch: egg fighter -> frames before it hatches into a wyrmling (a boss's `dragon_egg` summon).
var _eggs := {}
const EGG_HATCH_TICKS := 600
## Player fighter -> the tick spikes last hurt it.
var _spiked_at := {}
## The Deep's sand clock (docs/design/the-deep.md): ticks played so far while the run is on, the tick the floor was
## cleared at (0 until it is), and the clock's length (0 for a normal dungeon: no clock).
var ticks := 0
var clear_ticks := 0
var clock_limit := 0
## The curses of this run (DeepConfig.curses): none outside the Deep.
var curses: Array[StringName] = []
## The roaming Race Fighter of a deep Depth (DeepConfig.roam_from_depth): its fighter index (-1 for none), where it
## walks (a point of `_roam_route`, pixels), the route's leg it heads for, and whether it hunts the party.
var roamer := -1
var roam_at := Vector2i.ZERO
var roam_leg := 0
var roam_hunting := false
var _roam_route: Array[Vector2i] = []


func _init(dungeon: DungeonMap, dungeon_theme: DungeonTheme, game_sim: CombatSim, player_fighters: Array[int]) -> void:
	map = dungeon
	theme = dungeon_theme
	sim = game_sim
	players = player_fighters
	curses = DEEP.curses(map.depth, map.seed_value) if map.depth > 0 else ([] as Array[StringName])
	clock_limit = DEEP.clock_for(map.depth, map.seed_value) if map.depth > 0 else 0
	for r in map.rooms:
		rooms.append({"entered": false, "cleared": false, "monsters": [] as Array[int]})
	for i in map.spawns.size():
		if map.spawns[i].trigger == &"idle":
			_spawn(i)
		elif map.spawns[i].trigger == &"roam":
			_spawn_roamer(i)
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		if f.kind == &"spikes":
			_spikes.append(f)
	for i in players.size():
		sim.fighters[players[i]].stats.team = PLAYER_TEAM
		seated.append(true)
		kill_xp.append(0)
		chest_xp.append(0)
		chest_opened.append(false)


## Everything the runner keeps that the sim doesn't, for rollback netcode
## (DungeonGame saves it with the sim's state). The chests (`chest_opened`,
## `chest_xp`) are left out: opening one is a menu of its own player and never
## changes the sim, so a rollback must not undo it.
func save() -> Dictionary:
	var room_states: Array[Dictionary] = []
	for r in rooms:
		room_states.append({"entered": r.entered, "cleared": r.cleared,
			"monsters": r.monsters.duplicate()})
	return {"rooms": room_states, "finished": finished, "failed": failed,
		"kill_xp": kill_xp.duplicate(), "kills": kills,
		"spawn_of": _spawn_of.duplicate(), "counted": _counted.duplicate(),
		"reinforcements": _reinforcements.duplicate(), "made": _made.duplicate(), "called": _called, "eggs": _eggs.duplicate(),
		"spiked_at": _spiked_at.duplicate(), "seated": seated.duplicate(), "ticks": ticks, "clear_ticks": clear_ticks,
		"roam_at": roam_at, "roam_leg": roam_leg, "roam_hunting": roam_hunting}


func load(state: Dictionary) -> void:
	for i in rooms.size():
		var saved: Dictionary = state.rooms[i]
		rooms[i].entered = saved.entered
		rooms[i].cleared = saved.cleared
		rooms[i].monsters.assign(saved.monsters)
	finished = state.finished
	failed = state.failed
	kill_xp.assign(state.kill_xp)
	kills = state.kills
	_spawn_of = state.spawn_of.duplicate()
	_counted = state.counted.duplicate()
	_reinforcements.assign(state.reinforcements)
	_made = state.made.duplicate()
	seated.assign(state.seated)
	_called = state.called
	_eggs = state.get("eggs", {}).duplicate()
	_spiked_at = state.spiked_at.duplicate()
	ticks = int(state.get("ticks", 0))
	clear_ticks = int(state.get("clear_ticks", 0))
	roam_at = state.get("roam_at", roam_at)
	roam_leg = int(state.get("roam_leg", roam_leg))
	roam_hunting = bool(state.get("roam_hunting", false))
	events.clear()


## A number that is the same everywhere when the runner's state is.
func checksum() -> int:
	var parts: Array[String] = []
	for r in rooms:
		parts.append("%s%s%s" % [r.entered, r.cleared, r.monsters])
	return ("%s|%s|%s|%d|%d|%s|%s" % [parts, finished, failed, kills, _called, kill_xp, _eggs]).hash() ^ ("%s" % [seated]).hash() ^ (ticks * 31 + clear_ticks) ^ (roam_at.x * 7 + roam_at.y * 13 + roam_leg * 17 + (1 if roam_hunting else 0))


## The monsters of spawn `index` come into the room, asleep until it is entered.
func _spawn(index: int) -> void:
	var s: Dictionary = map.spawns[index].duplicate()
	s.party = map.party_size
	var stats := monster_stats(theme, s, curses)
	var room: Rect2i = map.rooms[s.room].rect
	var toward := map.tile_to_px(room.get_center()) - map.tile_to_px(s.tile)
	var fighter := sim.add_fighter(stats, map.tile_to_px(s.tile), Facing.from_offset(toward.x, toward.y))
	sim.fighters[fighter].dormant = true
	rooms[s.room].monsters.append(fighter)
	_spawn_of[fighter] = s


## The Deep's curses on a monster of this run: it hits harder, has more Health, drops no potions.
static func _curse(stats: FighterStats, list: Array) -> void:
	stats.curse_damage_percent = DEEP.stacked_percent(list, &"fury")
	stats.curse_health_percent = DEEP.stacked_percent(list, &"thick_hide")
	stats.curse_no_potions = list.has(&"dry")


## The stats of a dungeon monster: a soldier of the theme's race in its unit
## type's gear (or a Fighter, with the Brigand's kit), at the spawn's level,
## with its drops.
static func monster_stats(dungeon_theme: DungeonTheme, spawn: Dictionary, curse_list: Array = []) -> FighterStats:
	var unit_id: StringName = spawn.rank
	if spawn.rank == &"boss":
		unit_id = spawn.unit if ResourceLoader.exists(UNITS_DIR % spawn.unit) else BOSS_STAND_IN
	var race: RaceData = load(RACES_DIR % dungeon_theme.race)
	var stats := soldier_stats(race, unit_id, spawn.level, spawn.tile.x + spawn.tile.y, true, bool(spawn.get("archer", false)))
	if spawn.get("fighter", &"") != &"":
		stats = named_fighter_stats(spawn.fighter, race, spawn.level)
	stats.party_scale = int(spawn.get("party", 1))
	if spawn.has("drop") and spawn.drop.kind == &"gold":
		stats.drop_coins = spawn.drop.coins
		stats.coin_value = spawn.drop.value
		stats.drop_potions = spawn.drop.potions
	_curse(stats, curse_list)
	return stats


## A named Fighter of a race (RaceFighters) at `level`, on the monsters' team.
static func named_fighter_stats(fighter_id: StringName, race: RaceData, level: int) -> FighterStats:
	var stats := RaceFighters.build(RaceFighters.find(fighter_id), level, BASE, race, load(UNITS_DIR % &"fighter"))
	stats.team = MONSTER_TEAM
	stats.refill_on_ko = false
	stats.drop_coins = LOOT.fighter_coins
	stats.coin_value = LOOT.fighter_coin_value_per_level * level
	stats.drop_potions = LOOT.fighter_potions
	stats.deep_levels = maxi(level - RaceFighters.stat_rules().max_level, 0)
	return stats


## A soldier (or boss) of unit type `unit_id` (data/units/) of `race`, in its
## gear, at `level`, on the monsters' team.
static func soldier_stats(race: RaceData, unit_id: StringName, level: int, variant := 0, dungeon_only := false, archer := false) -> FighterStats:
	var unit: UnitData = load(UNITS_DIR % unit_id)
	var stats := BASE.with_race(race, unit).equipped_as_soldier(variant, dungeon_only, archer)
	stats.level = level
	stats.deep_levels = maxi(level - RaceFighters.stat_rules().max_level, 0)
	stats.team = MONSTER_TEAM
	stats.refill_on_ko = false
	return stats


func _tile_of(f: FighterState) -> Vector2i:
	return (f.pos / CombatSim.UNITS_PER_PX - map.origin_px()) / map.tile_size


## The fighters of the seats someone sits in.
func seated_players() -> Array[int]:
	var out: Array[int] = []
	for i in players.size():
		if seated[i]:
			out.append(players[i])
	return out


## Someone sits in seat `slot` (their kills so far start from nothing), or the
## seat is empty.
func set_seated(slot: int, sits: bool) -> void:
	seated[slot] = sits
	if sits:
		kill_xp[slot] = 0


func _alive(index: int) -> bool:
	var f := sim.fighters[index]
	return f.status != FighterState.Status.KO or f.is_bones()


func _living_monsters(room: int) -> int:
	var n := 0
	for m in rooms[room].monsters:
		if _alive(m):
			n += 1
	return n


## Whether a living player is inside the room (not in the doorway).
func _player_inside(room: int) -> bool:
	var inner: Rect2i = map.rooms[room].rect.grow(-1)
	for p in seated_players():
		if _alive(p) and inner.has_point(_tile_of(sim.fighters[p])):
			return true
	return false


func step() -> void:
	events.clear()
	_call_reinforcements()
	_hatch_eggs()
	failed = true
	for p in seated_players():
		if _alive(p):
			failed = false
	for i in map.rooms.size():
		var state: Dictionary = rooms[i]
		_wake_pack(i)
		if not state.entered and _player_inside(i):
			state.entered = true
			_wake(i)
		if state.entered and not state.cleared:
			if _living_monsters(i) == 0:
				state.cleared = true
	finished = rooms[map.chest_room].cleared
	_run_clock()
	_roam()
	_count_kills()
	_hurt_by_spikes()


## A machine that does not decide the dungeon's shared state (party netcode, OwnerSession guests): the host's
## runner wakes, locks, spawns and counts; what is left to this machine is the spikes under its own player.
func step_victim() -> void:
	_hurt_by_spikes()
	# The Deep's sand clock keeps running on a guest's screen between the host's reports (each one sets it right).
	_run_clock()


## The roaming Fighter (a spawn with the `roam` trigger) stands asleep on its route at the start; its route is the
## floor's main path between the start and the boss room, joined tile by tile through the corridors (a 4-way walk over
## the floor), there and back. It is not one of a room's monsters: killing it clears nothing, but it pays its kill.
func _spawn_roamer(index: int) -> void:
	var s: Dictionary = map.spawns[index].duplicate()
	s.party = map.party_size
	var stats := monster_stats(theme, s, curses)
	var at := map.tile_to_px(s.tile)
	roamer = sim.add_fighter(stats, at, 0)
	sim.fighters[roamer].dormant = true
	_spawn_of[roamer] = s
	_roam_route = _route_of(s.tile)
	roam_at = at
	roam_leg = 0
	roam_hunting = false
	for k in _roam_route.size():
		if map.tile_to_px(_roam_route[k]) == at:
			roam_leg = (k + 1) % _roam_route.size()


## The tiles the roamer walks: the centres of the main path's rooms (the start and the boss room left out), each
## joined to the next by the shortest walk over floor tiles, then back the same way.
func _route_of(from_tile: Vector2i) -> Array[Vector2i]:
	var stops: Array[Vector2i] = []
	for k in range(1, map.main_path.size() - 1):
		stops.append(map.rooms[map.main_path[k]].rect.get_center())
	var there: Array[Vector2i] = [from_tile]
	var here := from_tile
	for stop in stops:
		there.append_array(_walk(here, stop))
		here = stop
	var route: Array[Vector2i] = there.duplicate()
	for k in range(there.size() - 2, 0, -1):
		route.append(there[k])
	return route


## The tiles from `a` to `b` (not counting `a`) over floor tiles, 4-way, the first shortest walk found (empty when none).
func _walk(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if a == b:
		return out
	var came := {a: a}
	var frontier: Array[Vector2i] = [a]
	var head := 0
	while head < frontier.size() and not came.has(b):
		var t: Vector2i = frontier[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n: Vector2i = t + d
			if not came.has(n) and map.is_floor(n):
				came[n] = t
				frontier.append(n)
	if not came.has(b):
		return out
	var t := b
	while t != a:
		out.push_front(t)
		t = came[t]
	return out


## The roamer walks its route until a player comes within its sight, then hunts them like any awake monster.
func _roam() -> void:
	if roamer < 0 or roam_hunting or _roam_route.is_empty() or not _alive(roamer):
		return
	var f := sim.fighters[roamer]
	var sight := DEEP.roam_sight_px
	for p in players:
		if sim.fighters[p].status == FighterState.Status.KO:
			continue
		var gap: Vector2i = sim.fighters[p].pos / CombatSim.UNITS_PER_PX - roam_at
		if gap.x * gap.x + gap.y * gap.y <= sight * sight or f.provoked_by >= 0:
			roam_hunting = true
			f.dormant = false
			f.provoked_by = p
			events.append({"type": "roamer_spotted", "fighter": roamer})
			return
	var target: Vector2i = map.tile_to_px(_roam_route[roam_leg])
	var d := target - roam_at
	var len2 := d.x * d.x + d.y * d.y
	var speed := DEEP.roam_speed_px
	if len2 <= speed * speed:
		roam_at = target
		roam_leg = (roam_leg + 1) % _roam_route.size()
	else:
		var len := CombatSim.isqrt(len2)
		roam_at += Vector2i(d.x * speed / len, d.y * speed / len)
	f.pos = roam_at * CombatSim.UNITS_PER_PX
	f.facing = Facing.from_offset(d.x, d.y)


## The sand clock of a Deep run counts the ticks until the floor is cleared or every player is down; the tick of the
## clear is kept, so a late clear is told from one in time.
func _run_clock() -> void:
	if clock_limit <= 0 or clear_ticks > 0 or failed:
		return
	ticks += 1
	if finished:
		clear_ticks = ticks


## Whether this is a Deep run (it has a clock).
func has_clock() -> bool:
	return clock_limit > 0


## Ticks left on the sand clock (0 once it ran out, and for a run without a clock).
func clock_left() -> int:
	return maxi(clock_limit - (clear_ticks if clear_ticks > 0 else ticks), 0) if clock_limit > 0 else 0


## Whether the floor was cleared before the sand ran out (false until it is cleared, and without a clock).
func cleared_in_time() -> bool:
	return clock_limit > 0 and clear_ticks > 0 and clear_ticks <= clock_limit


## Whether the sand has run out (the floor may still be cleared, late).
func clock_out() -> bool:
	return clock_limit > 0 and (clear_ticks if clear_ticks > 0 else ticks) > clock_limit


## The highest level an enemy of this run can have.
func enemy_cap() -> int:
	return DEEP.max_enemy_level if map.depth > 0 else theme.max_enemy_level


## Whether a spawn is a mini-boss for XP (three times its rank's): the guard of a side room that
## carries a gold drop. The floor's boss drops gold too but is paid as a Boss, once.
static func is_mini_boss(spawn: Dictionary) -> bool:
	return spawn.has("drop") and spawn.get("rank", &"") != &"boss"


## Every monster that fell since the last tick gives its XP, shared by the
## party (XpRules).
func _count_kills() -> void:
	for fighter in _spawn_of:
		if _counted.has(fighter) or _alive(fighter):
			continue
		_counted[fighter] = true
		kills += 1
		var s: Dictionary = _spawn_of[fighter]
		var pool := XpRules.kill_pool(XP_CONFIG, s.rank, s.level, is_mini_boss(s), s.get("fighter", &"") != &"")
		var here := seated.count(true)
		for i in players.size():
			if seated[i]:
				kill_xp[i] += XpRules.kill_xp(XP_CONFIG, pool, s.level, sim.fighters[players[i]].stats.level,
					here, mode)
		events.append({"type": "kill", "fighter": fighter, "rank": s.rank, "level": s.level})


## Whether the chests can be opened (the chest room is cleared).
func chests_ready() -> bool:
	return finished


## The tile and pixel spot of player `slot`'s chest, or none.
func chest_feature(slot: int) -> Dictionary:
	for f in map.features:
		if f.kind == &"chest" and f.slot == slot:
			return f
	return {}


## Whether player `slot` stands by their own chest.
func at_chest(slot: int) -> bool:
	var f := chest_feature(slot)
	if f.is_empty() or not _alive(players[slot]):
		return false
	var reach := theme.chest_reach_px
	var here := Vector2i(sim.fighters[players[slot]].pos / CombatSim.UNITS_PER_PX)
	return here.distance_squared_to(map.tile_to_px(f.tile)) <= reach * reach


## Opens player `slot`'s chest if the dungeon is cleared and they stand by
## it: their chest XP is theirs alone (not shared, and a level difference
## using the monster level). Returns whether it opened.
func open_chest(slot: int, anywhere := false) -> bool:
	if not chests_ready() or chest_opened[slot] or not (anywhere or at_chest(slot)):
		return false
	chest_opened[slot] = true
	chest_xp[slot] = XpRules.chest_xp(XP_CONFIG, map.monster_level, map.level,
		sim.fighters[players[slot]].stats.level, mode)
	events.append({"type": "chest_opened", "slot": slot})
	return true


## The boss room was entered and its boss is dead.
func boss_room_cleared() -> bool:
	return map.boss_room >= 0 and rooms[map.boss_room].cleared


## The unit id of the boss in the boss room (empty when there is none).
func boss_unit_id() -> StringName:
	for s in map.spawns:
		if s.rank == &"boss" and s.room == map.boss_room:
			return s.unit
	return &""


## What a player earned: the kills' share and the chest's.
func xp_of(slot: int) -> int:
	return kill_xp[slot] + chest_xp[slot]


## The soldiers a boss called on the last tick (a `summon` event of the sim)
## run in from the edges of its room, awake, one more of the room's monsters
## each. Their level follows the boss's, with their own rank's offset.
func _call_reinforcements() -> void:
	for e in sim.events:
		if e.type != "summon":
			continue
		var room := _room_of(e.fighter)
		if room < 0:
			continue
		var boss := sim.fighters[e.fighter]
		var offsets := theme.rank_level_offset
		var unit_id: StringName = e.unit
		var level := boss.stats.level - int(offsets.get(&"boss", 0)) + int(offsets.get(unit_id, offsets.get(&"grunt", 0)))
		var spots := _reinforcement_spots(room)
		for k in e.count:
			if _living_reinforcements(room) >= MAX_REINFORCEMENTS:
				break
			var spot: Vector2i = spots[(_called * 3 + k * 3) % spots.size()]
			var recipe := {"rank": unit_id, "unit": unit_id, "tile": spot,
				"level": clampi(level, 1, enemy_cap()), "party": map.party_size}
			var stats := monster_stats(theme, recipe, curses)
			var toward := boss.pos / CombatSim.UNITS_PER_PX - map.tile_to_px(spot)
			# A soldier called to a spot (a blink's double) stands there, a little apart from the next.
			var at: Vector2i = map.tile_to_px(spot)
			if e.has("at"):
				at = e.at + Vector2i(k * 48 - 24 * (e.count - 1), 0)
				toward = boss.pos / CombatSim.UNITS_PER_PX - at
			var fighter := sim.add_fighter(stats, at, Facing.from_offset(toward.x, toward.y))
			rooms[room].monsters.append(fighter)
			_reinforcements.append(fighter)
			_made[fighter] = recipe
			if unit_id == &"dragon_egg":
				_eggs[fighter] = EGG_HATCH_TICKS
			events.append({"type": "reinforcement", "room": room, "fighter": fighter})
		_called += 1


## Clutch: an egg that is not smashed in time hatches into a wyrmling where it lay.
func _hatch_eggs() -> void:
	for egg in _eggs.keys():
		if not _alive(egg):
			_eggs.erase(egg)
			continue
		_eggs[egg] -= 1
		if _eggs[egg] > 0:
			continue
		_eggs.erase(egg)
		var room := _room_of(egg)
		if room < 0:
			continue
		var at := sim.fighters[egg]
		_counted[egg] = true
		sim.hazard_hit(egg, 999999)
		var recipe: Dictionary = _made[egg].duplicate()
		recipe["rank"] = &"wyrmling"
		recipe["unit"] = &"wyrmling"
		var stats := monster_stats(theme, recipe, curses)
		var fighter := sim.add_fighter(stats, at.pos / CombatSim.UNITS_PER_PX, at.facing)
		rooms[room].monsters.append(fighter)
		_reinforcements.append(fighter)
		_made[fighter] = recipe
		events.append({"type": "egg_hatch", "room": room, "fighter": fighter, "pos": at.pos / CombatSim.UNITS_PER_PX})


## Which room's monster fighter `index` is, or -1.
func _room_of(index: int) -> int:
	for r in rooms.size():
		if rooms[r].monsters.has(index):
			return r
	return -1


func _living_reinforcements(room: int) -> int:
	var n := 0
	for m in _reinforcements:
		if rooms[room].monsters.has(m) and _alive(m):
			n += 1
	return n


## Eight spots inside a room, along its walls (corners and middles).
func _reinforcement_spots(room: int) -> Array[Vector2i]:
	var inner: Rect2i = map.rooms[room].rect.grow(-2)
	var mid := inner.get_center()
	var last := inner.end - Vector2i.ONE
	return [inner.position, Vector2i(mid.x, inner.position.y), Vector2i(last.x, inner.position.y),
		Vector2i(last.x, mid.y), last, Vector2i(mid.x, last.y), Vector2i(inner.position.x, last.y),
		Vector2i(inner.position.x, mid.y)]


## Whether the spikes at `tile` are up on tick `tick`.
static func spikes_up(spike: Dictionary, tick: int) -> bool:
	return (tick + spike.phase) % spike.period < spike.up


## A player standing on spikes that are up loses a share of its Health, and
## isn't hurt again for a moment.
func _hurt_by_spikes() -> void:
	for p in seated_players():
		if not _alive(p):
			continue
		var f := sim.fighters[p]
		if sim.tick - int(_spiked_at.get(p, -1000)) < theme.trap_hit_gap_ticks:
			continue
		var tile := _tile_of(f)
		for spike in _spikes:
			if spike.tile == tile and spikes_up(spike, sim.tick):
				_spiked_at[p] = sim.tick
				sim.hazard_hit(p, maxi(1, f.max_health() * theme.trap_damage_percent / 100))
				break


## A monster of the room was hit (a bow from the doorway, a spell): its
## sleeping room-mates wake with it, as when the room is entered. Ambushes and
## the boss's spawns wait for the room to be entered.
func _wake_pack(room: int) -> void:
	var monsters: Array = rooms[room].monsters
	var provoked := -1
	for m in monsters:
		if not sim.fighters[m].dormant and sim.fighters[m].provoked_by >= 0:
			provoked = m
			break
	if provoked == -1:
		return
	for m in monsters:
		var f := sim.fighters[m]
		if f.dormant:
			f.dormant = false
			f.provoked_by = sim.fighters[provoked].provoked_by


## A room was entered: its sleeping monsters wake, and its ambush's or boss's
## spawns arrive.
func _wake(room: int) -> void:
	if room == map.boss_room:
		events.append({"type": "boss_wakes", "room": room})
	for k in map.spawns.size():
		var s: Dictionary = map.spawns[k]
		if s.room == room and s.trigger != &"idle" and s.trigger != &"roam":
			_spawn(k)
			events.append({"type": "ambush", "room": room})
			if s.get("fighter", &"") != &"":
				events.append({"type": "fighter_wakes", "fighter": s.fighter})
	for m in rooms[room].monsters:
		sim.fighters[m].dormant = false
