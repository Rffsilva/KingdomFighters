class_name DungeonRunner
extends RefCounted
## Plays a DungeonMap in a CombatSim: puts the monsters in their rooms, wakes
## a room's monsters when a player walks in, brings an ambush's or a boss's
## monsters in when a player steps into their room, and shuts a locked room's
## doors behind the players until its monsters are dead. Call `step()` once a
## tick before CombatSim.step. Integer math only, like the sim.
##
## Gates stay shut until a lever (attacked) or a floor plate (stepped on) in
## a room before them opens them for good. Kills are turned into XP as they
## happen (docs/design/experience.md) and each player's chest opens once the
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
## A shut door waits while a player stands this close (pixels) to it.
const DOOR_CLEAR_PX := 56
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")

var map: DungeonMap
var theme: DungeonTheme
var sim: CombatSim
## The players' fighters in the sim.
var players: Array[int] = []
## Whether each player's seat has someone in it. A seat with nobody (an online
## descent has four seats, whoever isn't there yet or has left) is left out of
## everything: the XP split, the rooms' locks, the switches, the spikes.
var seated: Array[bool] = []
## Per room: {entered, locked, cleared, monsters (fighter indexes), doors (pixel rects)}.
var rooms: Array[Dictionary] = []
## What happened this tick, for the view: {type: room_locked | room_cleared |
## ambush, room}.
var events: Array[Dictionary] = []
## The chest room's monsters are dead: the dungeon is won.
var finished := false
## Every player is down.
var failed := false
## Gate feature index -> whether it has been opened, and lever or plate
## feature index -> whether it was used.
var gates := {}
var switched := {}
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
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		if f.kind == &"spikes":
			_spikes.append(f)
		elif f.kind == &"gate":
			gates[i] = false
		elif f.kind == &"lever" or f.kind == &"plate":
			switched[i] = false
	for i in players.size():
		sim.fighters[players[i]].stats.team = PLAYER_TEAM
		seated.append(true)
		kill_xp.append(0)
		chest_xp.append(0)
		chest_opened.append(false)
	_sync_doors()


## Everything the runner keeps that the sim doesn't, for rollback netcode
## (DungeonGame saves it with the sim's state). The chests (`chest_opened`,
## `chest_xp`) are left out: opening one is a menu of its own player and never
## changes the sim, so a rollback must not undo it.
func save() -> Dictionary:
	var room_states: Array[Dictionary] = []
	for r in rooms:
		room_states.append({"entered": r.entered, "locked": r.locked, "cleared": r.cleared,
			"monsters": r.monsters.duplicate()})
	return {"rooms": room_states, "finished": finished, "failed": failed, "gates": gates.duplicate(),
		"switched": switched.duplicate(), "kill_xp": kill_xp.duplicate(), "kills": kills,
		"spawn_of": _spawn_of.duplicate(), "counted": _counted.duplicate(),
		"reinforcements": _reinforcements.duplicate(), "made": _made.duplicate(), "called": _called,
		"spiked_at": _spiked_at.duplicate(), "seated": seated.duplicate()}


func load(state: Dictionary) -> void:
	for i in rooms.size():
		var saved: Dictionary = state.rooms[i]
		rooms[i].entered = saved.entered
		rooms[i].locked = saved.locked
		rooms[i].cleared = saved.cleared
		rooms[i].monsters.assign(saved.monsters)
	finished = state.finished
	failed = state.failed
	gates = state.gates.duplicate()
	switched = state.switched.duplicate()
	kill_xp.assign(state.kill_xp)
	kills = state.kills
	_spawn_of = state.spawn_of.duplicate()
	_counted = state.counted.duplicate()
	_reinforcements.assign(state.reinforcements)
	_made = state.made.duplicate()
	seated.assign(state.seated)
	_called = state.called
	_spiked_at = state.spiked_at.duplicate()
	events.clear()


## A number that is the same everywhere when the runner's state is.
func checksum() -> int:
	var parts: Array[String] = []
	for r in rooms:
		parts.append("%s%s%s%s" % [r.entered, r.locked, r.cleared, r.monsters])
	return ("%s|%s|%s|%s|%s|%d|%d|%s" % [parts, finished, failed, gates, switched, kills, _called, kill_xp]).hash() ^ ("%s" % [seated]).hash()


## The monsters of spawn `index` come into the room, asleep until it is entered.
func _spawn(index: int) -> void:
	var s: Dictionary = map.spawns[index]
	var stats := monster_stats(theme, s)
	var room: Rect2i = map.rooms[s.room].rect
	var toward := map.tile_to_px(room.get_center()) - map.tile_to_px(s.tile)
	var fighter := sim.add_fighter(stats, map.tile_to_px(s.tile), Facing.from_offset(toward.x, toward.y))
	sim.fighters[fighter].dormant = true
	rooms[s.room].monsters.append(fighter)
	_spawn_of[fighter] = s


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


func _player_at_door(room: int) -> bool:
	for p in seated_players():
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
	for p in seated_players():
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
				events.append({"type": "room_locked", "room": i})
			if alive == 0:
				state.cleared = true
				if state.locked:
					state.locked = false
					events.append({"type": "room_cleared", "room": i})
	finished = rooms[map.chest_room].cleared
	_count_kills()
	_use_switches()
	_sync_doors()
	_hurt_by_spikes()


## The sim's shut doors: the locked rooms' and the gates not opened yet.
func _sync_doors() -> void:
	var shut: Array[Rect2i] = []
	for state in rooms:
		if state.locked:
			shut.append_array(state.doors)
	for g in gates:
		if not gates[g]:
			shut.append(gate_rect(g))
	if shut != sim.doors:
		sim.doors.assign(shut)


## The pixel rectangle of gate feature `index`.
func gate_rect(index: int) -> Rect2i:
	return map.rect_to_px(map.features[index].rect)


## A plate under a living player, or a lever a living player's attack or
## projectile reaches, opens its gate for good.
func _use_switches() -> void:
	for i in switched:
		var f: Dictionary = map.features[i]
		if gates[f.gate]:
			continue
		var at := map.tile_to_px(f.tile)
		for p in seated_players():
			if not _alive(p):
				continue
			var fighter := sim.fighters[p]
			var used := false
			if f.kind == &"plate":
				used = _tile_of(fighter) == f.tile
			else:
				var reach := theme.lever_reach_px
				used = (fighter.is_in(ActionData.Kind.ATTACK, FighterState.Phase.ACTIVE)
					and Vector2i(fighter.pos / CombatSim.UNITS_PER_PX).distance_squared_to(at) <= reach * reach)
				used = used or _projectile_reaches(p, at, reach)
			if used:
				switched[i] = true
				gates[f.gate] = true
				events.append({"type": "gate_opened", "gate": f.gate, "switch": i, "kind": f.kind})
				break


## Whether a projectile fired by fighter `owner` is within `reach` pixels of `at`.
func _projectile_reaches(owner: int, at: Vector2i, reach: int) -> bool:
	for shot in sim.projectiles:
		if shot.owner == owner and Vector2i(shot.pos / CombatSim.UNITS_PER_PX).distance_squared_to(at) <= reach * reach:
			return true
	return false


## Every monster that fell since the last tick gives its XP, shared by the
## party (XpRules).
func _count_kills() -> void:
	for fighter in _spawn_of:
		if _counted.has(fighter) or _alive(fighter):
			continue
		_counted[fighter] = true
		kills += 1
		var s: Dictionary = _spawn_of[fighter]
		var pool := XpRules.kill_pool(XP_CONFIG, s.rank, s.level, s.has("drop"))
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
func open_chest(slot: int) -> bool:
	if not chests_ready() or chest_opened[slot] or not at_chest(slot):
		return false
	chest_opened[slot] = true
	chest_xp[slot] = XpRules.chest_xp(XP_CONFIG, map.monster_level, map.level,
		sim.fighters[players[slot]].stats.level, mode)
	events.append({"type": "chest_opened", "slot": slot})
	return true


## The boss room was entered and its boss is dead.
func boss_room_cleared() -> bool:
	return map.boss_room >= 0 and rooms[map.boss_room].cleared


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
				"level": clampi(level, 1, theme.max_enemy_level)}
			var stats := monster_stats(theme, recipe)
			var toward := boss.pos / CombatSim.UNITS_PER_PX - map.tile_to_px(spot)
			var fighter := sim.add_fighter(stats, map.tile_to_px(spot), Facing.from_offset(toward.x, toward.y))
			rooms[room].monsters.append(fighter)
			_reinforcements.append(fighter)
			_made[fighter] = recipe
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
