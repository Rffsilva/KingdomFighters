class_name DungeonRunner
extends RefCounted
## Plays a DungeonMap in a CombatSim: puts the monsters in their rooms, wakes
## a room's monsters when a player walks in, brings an ambush's or a boss's
## monsters in when a player steps into their room, and shuts a locked room's
## doors behind the players until its monsters are dead. Call `step()` once a
## tick before CombatSim.step. Integer math only, like the sim.
##
## Not built yet: gates (levers, floor plates) and the chests.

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
## A shut door waits while a player stands this close (pixels) to it.
const DOOR_CLEAR_PX := 56

var map: DungeonMap
var theme: DungeonTheme
var sim: CombatSim
## The players' fighters in the sim.
var players: Array[int] = []
## Per room: {entered, locked, cleared, monsters (fighter indexes), doors (pixel rects)}.
var rooms: Array[Dictionary] = []
## What happened this tick, for the view: {type: room_locked | room_cleared |
## ambush, room}.
var events: Array[Dictionary] = []
## The chest room's monsters are dead: the dungeon is won.
var finished := false
## Every player is down.
var failed := false
var _spikes: Array[Dictionary] = []
## The soldiers bosses called, and how many calls so far (where they land).
var _reinforcements: Array[int] = []
var _called := 0
## Player fighter -> the tick spikes last hurt it.
var _spiked_at := {}


func _init(dungeon: DungeonMap, dungeon_theme: DungeonTheme, game_sim: CombatSim, player_fighters: Array[int]) -> void:
	map = dungeon
	theme = dungeon_theme
	sim = game_sim
	players = player_fighters
	for r in map.rooms:
		var doors: Array[Rect2i] = []
		for c in map.corridors:
			if c.a == r.id:
				doors.append(map.rect_to_px(c.door_a))
			elif c.b == r.id:
				doors.append(map.rect_to_px(c.door_b))
		rooms.append({"entered": false, "locked": false, "cleared": false, "monsters": [] as Array[int], "doors": doors})
	for i in map.spawns.size():
		if map.spawns[i].trigger == &"idle":
			_spawn(i)
	for f in map.features:
		if f.kind == &"spikes":
			_spikes.append(f)
	for i in players.size():
		sim.fighters[players[i]].stats.team = PLAYER_TEAM


## The monsters of spawn `index` come into the room, asleep until it is entered.
func _spawn(index: int) -> void:
	var s: Dictionary = map.spawns[index]
	var stats := monster_stats(theme, s)
	var room: Rect2i = map.rooms[s.room].rect
	var toward := map.tile_to_px(room.get_center()) - map.tile_to_px(s.tile)
	var fighter := sim.add_fighter(stats, map.tile_to_px(s.tile), Facing.from_offset(toward.x, toward.y))
	sim.fighters[fighter].dormant = true
	rooms[s.room].monsters.append(fighter)


## The stats of a dungeon monster: a soldier of the theme's race in its unit
## type's gear (or a Fighter, with the Brigand's kit), at the spawn's level,
## with its drops.
static func monster_stats(dungeon_theme: DungeonTheme, spawn: Dictionary) -> FighterStats:
	var unit_id: StringName = spawn.rank
	if spawn.rank == &"boss":
		unit_id = spawn.unit if ResourceLoader.exists(UNITS_DIR % spawn.unit) else BOSS_STAND_IN
	var stats := soldier_stats(load(RACES_DIR % dungeon_theme.race), unit_id, spawn.level,
		spawn.tile.x + spawn.tile.y, true)
	if spawn.has("drop") and spawn.drop.kind == &"gold":
		stats.drop_coins = spawn.drop.coins
		stats.coin_value = spawn.drop.value
		stats.drop_potions = spawn.drop.potions
	return stats


## A soldier (or boss) of unit type `unit_id` (data/units/) of `race`, in its
## gear, at `level`, on the monsters' team.
static func soldier_stats(race: RaceData, unit_id: StringName, level: int, variant := 0, dungeon_only := false) -> FighterStats:
	var unit: UnitData = load(UNITS_DIR % unit_id)
	var stats := BASE.with_race(race, unit).equipped_as_soldier(variant, dungeon_only)
	stats.level = level
	stats.team = MONSTER_TEAM
	stats.refill_on_ko = false
	return stats


func _tile_of(f: FighterState) -> Vector2i:
	return (f.pos / CombatSim.UNITS_PER_PX - map.origin_px()) / map.tile_size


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
	for p in players:
		if _alive(p) and inner.has_point(_tile_of(sim.fighters[p])):
			return true
	return false


func _player_at_door(room: int) -> bool:
	for p in players:
		if not _alive(p):
			continue
		var at: Vector2i = sim.fighters[p].pos / CombatSim.UNITS_PER_PX
		for d in rooms[room].doors:
			if d.grow(DOOR_CLEAR_PX).has_point(at):
				return true
	return false


func step() -> void:
	events.clear()
	_call_reinforcements()
	failed = true
	for p in players:
		if _alive(p):
			failed = false
	for i in map.rooms.size():
		var state: Dictionary = rooms[i]
		if not state.entered and _player_inside(i):
			state.entered = true
			_wake(i)
		if state.entered and not state.cleared:
			var alive := _living_monsters(i)
			if map.rooms[i].locked and not state.locked and alive > 0 and not _player_at_door(i):
				state.locked = true
				sim.doors.append_array(state.doors)
				events.append({"type": "room_locked", "room": i})
			if alive == 0:
				state.cleared = true
				if state.locked:
					state.locked = false
					for d in state.doors:
						sim.doors.erase(d)
					events.append({"type": "room_cleared", "room": i})
	finished = rooms[map.chest_room].cleared
	_hurt_by_spikes()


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
			var stats := monster_stats(theme, {"rank": unit_id, "unit": unit_id, "tile": spot,
				"level": clampi(level, 1, theme.max_enemy_level)})
			var toward := boss.pos / CombatSim.UNITS_PER_PX - map.tile_to_px(spot)
			var fighter := sim.add_fighter(stats, map.tile_to_px(spot), Facing.from_offset(toward.x, toward.y))
			rooms[room].monsters.append(fighter)
			_reinforcements.append(fighter)
			events.append({"type": "reinforcement", "room": room, "fighter": fighter})
		_called += 1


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
	for p in players:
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


## A room was entered: its sleeping monsters wake, and its ambush's or boss's
## spawns arrive.
func _wake(room: int) -> void:
	for k in map.spawns.size():
		var s: Dictionary = map.spawns[k]
		if s.room == room and s.trigger != &"idle":
			_spawn(k)
			events.append({"type": "ambush", "room": room})
	for m in rooms[room].monsters:
		sim.fighters[m].dormant = false
