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
## The boss room's bosses aren't built yet: they are Elites of the race.
const BOSS_STAND_IN := &"elite"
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
	var rank: StringName = BOSS_STAND_IN if spawn.rank == &"boss" else spawn.rank
	var race: RaceData = load(RACES_DIR % dungeon_theme.race)
	var unit: UnitData = load(UNITS_DIR % rank)
	var stats := BASE.with_race(race, unit).equipped_as_soldier(spawn.tile.x + spawn.tile.y, true)
	stats.level = spawn.level
	stats.team = MONSTER_TEAM
	stats.refill_on_ko = false
	if spawn.has("drop") and spawn.drop.kind == &"gold":
		stats.drop_coins = spawn.drop.coins
		stats.coin_value = spawn.drop.value
		stats.drop_potions = spawn.drop.potions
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
