extends SceneTree
## Headless tests for the dungeon generator: the crypt's and the graveyard's four levels as
## designed, determinism from the seed, connected rooms, solvable gates, one
## chest per player, walls the sim keeps fighters inside. Run with:
##   godot --headless --path . --script res://tests/test_dungeons.gd

const THEMES: Array[DungeonTheme] = [preload("res://data/dungeons/themes/crypt.tres"),
		preload("res://data/dungeons/themes/graveyard.tres")]
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const SEEDS := 40

var THEME: DungeonTheme  # the theme under test
var _failures: Array[String] = []


func _init() -> void:
	_test_rng()
	for theme in THEMES:
		THEME = theme
		_test_levels()
		_test_determinism()
		_test_structure()
		_test_gates()
		_test_walls()
		_test_sim_walls()
		_test_party()
		_test_gold()
		_test_races()
		_test_samples()
	if _failures.is_empty():
		print("test_dungeons: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _maps(level: int, count := SEEDS) -> Array[DungeonMap]:
	var out: Array[DungeonMap] = []
	for s in count:
		out.append(DungeonGenerator.generate(THEME, level, s + 1, s % 4 + 1, 1 + s % 30))
	return out


## The random numbers don't depend on the engine's generator: fixed values.
func _test_rng() -> void:
	var r := DungeonRng.new(1)
	var got := [r.next_int(), r.next_int(), r.next_int()]
	_check(got == [GOLDEN[0], GOLDEN[1], GOLDEN[2]], "the dungeon rng gives its known numbers, got %s" % [got])
	var r2 := DungeonRng.new(5)
	for k in 200:
		var v := r2.range_int(-3, 4)
		_check(v >= -3 and v <= 4, "range_int stays in range")
	_check(DungeonRng.new(0).next_int() != 0, "seed 0 is not a stuck state")


const GOLDEN := [3996352248, 3161194446, 2983829223]


## What each level holds (Ricardo's design, 2026-10-24).
func _test_levels() -> void:
	for level in range(1, 5):
		for m in _maps(level):
			var ranks := {}
			for s in m.spawns:
				ranks[s.rank] = true
				_check(s.unit.begins_with("%s_" % THEME.race), "enemies are of the theme's race")
			var guard: Dictionary = _guard(m)
			match level:
				1:
					_check(not ranks.has(&"elite") and not ranks.has(&"fighter") and not ranks.has(&"boss"),
						"level 1 holds grunts and a champion only")
					_check(guard.rank == &"champion", "level 1 ends with a champion")
					for s in m.spawns:
						_check(s.rank == &"grunt" or s == guard, "level 1: grunts, and the champion at the end")
					_check(m.boss_room == -1, "level 1 has no boss room")
				2:
					_check(not ranks.has(&"fighter") and not ranks.has(&"boss"), "level 2 has no fighter or boss")
					_check(guard.rank == &"elite", "level 2 ends with an elite")
					for s in m.spawns:
						_check(s.rank in [&"grunt", &"champion"] or s == guard or s.room in _mini_rooms(m),
							"level 2: grunts and champions (an elite only at the end or as a mini-boss)")
					_check(m.boss_room == -1, "level 2 has no boss room")
				3, 4:
					_check(guard.rank == &"fighter", "level %d ends with a fighter" % level)
					_check(guard.level == m.monster_level, "the fighter is the monster level")
					_check(not ranks.has(&"boss") or level == 4, "only level 4 has a boss")
					if level == 3:
						_check(m.boss_room == -1, "level 3 has no boss room")
			if level == 4:
				_check(m.boss_room >= 0 and m.rooms[m.boss_room].kind == &"boss", "level 4 has a boss room")
				var bosses := m.spawns.filter(func(s): return s.room == m.boss_room)
				_check(bosses.size() == 1 and bosses[0].unit in THEME.bosses and bosses[0].trigger == &"enter",
					"the boss room holds one boss of the race")
				var c := m.corridors.filter(func(c): return c.optional)
				_check(c.size() == 1 and (c[0].a == m.chest_room or c[0].b == m.chest_room),
					"the boss room opens off the chest room, and is optional")
				_check(m.main_path.back() == m.chest_room and not m.main_path.has(m.boss_room),
					"the way to the chest doesn't go through the boss room")
	# Ranks appear across seeds (the pools aren't dead).
	var seen := {}
	for m in _maps(3, 80):
		for s in m.spawns:
			seen[s.rank] = true
	_check(seen.has(&"grunt") and seen.has(&"champion") and seen.has(&"elite"), "level 3 uses all soldier types")
	# Mini-bosses: none on level 1.
	for m in _maps(1):
		_check(_mini_rooms(m).is_empty(), "level 1 has no mini-boss")
	var some := false
	for m in _maps(3):
		some = some or not _mini_rooms(m).is_empty()
	_check(some, "level 3 has mini-bosses")


func _mini_rooms(m: DungeonMap) -> Array:
	return m.rooms.filter(func(r): return r.kind == &"mini_boss").map(func(r): return r.id)


## The end guard: the enemy standing in the middle of the chest room.
func _guard(m: DungeonMap) -> Dictionary:
	var mid: Vector2i = m.rooms[m.chest_room].rect.get_center()
	for s in m.spawns:
		if s.room == m.chest_room and s.tile == mid:
			return s
	return {"rank": &"none", "level": 0}


func _test_determinism() -> void:
	for level in range(1, 5):
		for s in [3, 11, 29]:
			var a := DungeonGenerator.generate(THEME, level, s, 3, 12)
			var b := DungeonGenerator.generate(THEME, level, s, 3, 12)
			_check(var_to_str(a.to_dict()) == var_to_str(b.to_dict()), "the same inputs give the same dungeon")
			var c := DungeonGenerator.generate(THEME, level, s + 1, 3, 12)
			_check(a.floor_tiles != c.floor_tiles or a.rooms.size() != c.rooms.size(),
				"another seed gives another dungeon")
	# The layout doesn't depend on the party.
	for s in range(1, 20):
		var solo := DungeonGenerator.generate(THEME, 3, s, 1, 1)
		var four := DungeonGenerator.generate(THEME, 3, s, 4, 25)
		_check(solo.floor_tiles == four.floor_tiles and var_to_str(solo.rooms) == var_to_str(four.rooms)
			and var_to_str(solo.corridors) == var_to_str(four.corridors), "a party of 4 walks the solo dungeon's layout")
	# Different levels aren't the same dungeon.
	_check(DungeonGenerator.generate(THEME, 1, 5).floor_tiles != DungeonGenerator.generate(THEME, 4, 5).floor_tiles,
		"levels differ")


func _flood(m: DungeonMap, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for d in DungeonGenerator.DIRS:
			var t := at + d
			if m.is_floor(t) and not seen.has(t):
				seen[t] = true
				queue.append(t)
	return seen


func _test_structure() -> void:
	for level in range(1, 5):
		for m in _maps(level):
			var n := m.rooms.size()
			_check(n >= THEME.rooms_min and n <= THEME.rooms_max + 1, "room count in range")
			_check(m.main_path.size() >= THEME.min_path_rooms, "the main path is long enough")
			_check(m.main_path[0] == m.start_room and m.main_path.back() == m.chest_room, "the path runs start to chest")
			# Rooms don't overlap and sit inside the grid.
			for i in n:
				var ri: Rect2i = m.rooms[i].rect
				_check(Rect2i(Vector2i.ZERO, m.size).encloses(ri), "a room is inside the grid")
				for j in range(i + 1, n):
					_check(not ri.grow(1).intersects(m.rooms[j].rect), "rooms don't touch")
			# Everything is reachable on foot (gates open).
			var reach := _flood(m, m.start_tiles[0])
			var floor_count := 0
			for y in m.size.y:
				for x in m.size.x:
					if m.is_floor(Vector2i(x, y)):
						floor_count += 1
			_check(reach.size() == floor_count, "every floor tile is connected to the start")
			for s in m.spawns:
				_check(m.is_floor(s.tile) and m.rooms[s.room].rect.has_point(s.tile), "a spawn stands in its room")
			var seen := {}
			for s in m.spawns:
				_check(not seen.has(s.tile), "no two enemies share a tile")
				seen[s.tile] = true
			for t in m.start_tiles:
				_check(m.rooms[m.start_room].rect.has_point(t) and not seen.has(t), "players start in the start room")
			for s in m.spawns:
				_check(s.room != m.start_room, "the start room has no enemies")
				_check(s.level >= 1 and s.level <= THEME.max_enemy_level, "enemy levels stay in range")
			for f in m.features:
				if f.has("tile"):
					_check(m.is_floor(f.tile) and m.rooms[f.room].rect.has_point(f.tile), "a %s is on the floor of its room" % f.kind)
			# Doors are corridor tiles next to their rooms.
			for c in m.corridors:
				_check(m.rooms[c.a].links.has(c.b) and m.rooms[c.b].links.has(c.a), "linked rooms list each other")
				for k in [["door_a", c.a], ["door_b", c.b]]:
					var door: Rect2i = c[k[0]]
					_check(m.rooms[k[1]].rect.grow(1).encloses(door) and not m.rooms[k[1]].rect.intersects(door),
						"a door is just outside its room")
			_check(not m.rooms[m.start_room].locked, "the start room never locks")
			for r in m.rooms:
				if r.kind in [&"ambush", &"mini_boss", &"chest", &"boss"]:
					_check(r.locked, "%s rooms lock" % r.kind)
				if r.kind in [&"rest", &"trap", &"start"]:
					_check(not r.locked, "%s rooms don't lock" % r.kind)
				if r.kind == &"rest" or r.kind == &"trap":
					_check(m.spawns.filter(func(s): return s.room == r.id and s.trigger == &"ambush").is_empty(),
						"no ambush in a %s room" % r.kind)
			var rest := m.rooms.filter(func(r): return r.kind == &"rest").size()
			_check(rest <= THEME.max_rest_rooms, "at most %d rest room" % THEME.max_rest_rooms)
			# Loops never touch the start, chest or boss room.
			for c in m.corridors:
				if c.loop:
					for r in [c.a, c.b]:
						_check(r != m.start_room and r != m.chest_room and r != m.boss_room, "loops skip the key rooms")
			# The chest room: one chest per player, in their slot.
			var chests := m.features.filter(func(f): return f.kind == &"chest")
			_check(chests.size() == m.party_size, "one chest per player")
			var tiles := {}
			for i in chests.size():
				_check(chests[i].room == m.chest_room and chests[i].slot == i, "chest %d is in the chest room, slot %d" % [i, i])
				_check(not tiles.has(chests[i].tile), "chests stand apart")
				tiles[chests[i].tile] = true
			_check(m.rooms[m.chest_room].kind == &"chest", "the end room is the chest room")


func _test_gates() -> void:
	var want := {1: 0, 2: 1, 3: 1, 4: 2}
	for level in range(1, 5):
		for m in _maps(level):
			var gates := m.features.filter(func(f): return f.kind == &"gate")
			_check(gates.size() == want[level], "level %d has %d gate(s), got %d" % [level, want[level], gates.size()])
			# Close every gate: the chest is cut off; each switch is still reachable,
			# in rooms before its own gate.
			var blocked := {}
			for g in gates:
				for y in range(g.rect.position.y, g.rect.end.y):
					for x in range(g.rect.position.x, g.rect.end.x):
						blocked[Vector2i(x, y)] = true
			var reach := _flood_blocked(m, m.start_tiles[0], blocked)
			if not gates.is_empty():
				var chest_tile: Vector2i = m.features.filter(func(f): return f.kind == &"chest")[0].tile
				_check(not reach.has(chest_tile), "closed gates cut the chest off")
			for f in m.features:
				if f.kind in [&"lever", &"plate"]:
					_check(f.gate >= 0 and m.features[f.gate].kind == &"gate", "a switch points at a gate")
			for i in gates.size():
				var sw := m.features.filter(func(f): return f.kind in [&"lever", &"plate"] and f.gate == m.features.find(gates[i]))
				_check(sw.size() == 1, "every gate has one switch")
				if sw.size() == 1:
					# With only this gate and the ones after it closed, the switch is reachable:
					# approximated by all gates closed (the earliest gate's switch) or reachable
					# once earlier gates are open.
					var later := {}
					for k in range(i, gates.size()):
						for y in range(gates[k].rect.position.y, gates[k].rect.end.y):
							for x in range(gates[k].rect.position.x, gates[k].rect.end.x):
								later[Vector2i(x, y)] = true
					_check(_flood_blocked(m, m.start_tiles[0], later).has(sw[0].tile),
						"a gate's switch is reachable before the gate")


func _flood_blocked(m: DungeonMap, from: Vector2i, blocked: Dictionary) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for d in DungeonGenerator.DIRS:
			var t := at + d
			if m.is_floor(t) and not blocked.has(t) and not seen.has(t):
				seen[t] = true
				queue.append(t)
	return seen


## Walls cover every tile touching the floor and never the floor itself.
func _test_walls() -> void:
	for level in [1, 4]:
		for s in range(1, 6):
			var m := DungeonGenerator.generate(THEME, level, s)
			var walls := m.wall_rects()
			var ts := m.tile_size
			for y in m.size.y:
				for x in m.size.x:
					var t := Vector2i(x, y)
					var centre := m.tile_to_px(t)
					var covered := false
					for w in walls:
						if w.has_point(centre):
							covered = true
							break
					if m.is_floor(t):
						_check(not covered, "walls never cover the floor")
					else:
						var next_to_floor := false
						for d in DungeonGenerator.DIRS:
							next_to_floor = next_to_floor or m.is_floor(t + d)
						_check(covered or not next_to_floor, "a tile beside the floor is a wall")
			_check(walls.size() < 400, "walls merge into few rectangles (%d)" % walls.size())


## A fighter walking in every direction stays on the floor.
func _test_sim_walls() -> void:
	var m := DungeonGenerator.generate(THEME, 2, 9)
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = m.half_size_px().x
	config.arena_half_height = m.half_size_px().y
	config.walls = m.wall_rects()
	for dir in 8:
		var sim := CombatSim.new(config)
		sim.add_fighter(PLAYER.duplicate(), m.tile_to_px(m.start_tiles[0]), 0)
		for k in 600:
			var input := SimInput.new()
			input.move_dir = dir
			var inputs: Array[SimInput] = [input]
			sim.step(inputs)
		var tile: Vector2i = (sim.fighters[0].pos / CombatSim.UNITS_PER_PX - m.origin_px()) / m.tile_size
		_check(m.is_floor(tile), "walking direction %d never leaves the dungeon (at %s)" % [dir, tile])


## More players bring more enemies and one chest each; the fighter and the
## bosses scale with the party's level.
func _test_party() -> void:
	for level in [2, 3]:
		for s in range(1, 15):
			var solo := DungeonGenerator.generate(THEME, level, s, 1, 10)
			var four := DungeonGenerator.generate(THEME, level, s, 4, 10)
			_check(four.spawns.size() > solo.spawns.size(), "four players face more enemies")
			_check(four.features.filter(func(f): return f.kind == &"chest").size() == 4, "four chests")
			_check(four.start_tiles.size() == 4, "four start tiles")
	var low := DungeonGenerator.generate(THEME, 3, 4, 1, 3)
	var high := DungeonGenerator.generate(THEME, 3, 4, 1, 28)
	_check(_guard(low).level == 3 and _guard(high).level == 28, "the fighter matches the party level")
	for s in high.spawns:
		_check(s.level <= THEME.max_enemy_level, "levels capped")
	for s in low.spawns:
		_check(s.level >= 1, "levels floored at 1")


## Mini-bosses drop gold coins (and nothing else does).
func _test_gold() -> void:
	for level in range(1, 5):
		for m in _maps(level):
			var minis := _mini_rooms(m)
			var drops := m.spawns.filter(func(s): return s.has("drop"))
			_check(drops.size() == minis.size() + (1 if m.boss_room >= 0 else 0),
				"only the mini-bosses and the boss drop gold")
			for d in drops:
				var from_boss: bool = d.rank == &"boss"
				_check(from_boss if m.rooms[d.room].kind == &"boss" else (m.rooms[d.room].kind == &"mini_boss"
					and d.rank == THEME.level_data(level).mini_boss_rank),
					"the gold comes from the mini-boss or the boss itself")
				var coins: Vector2i = THEME.boss_coins if from_boss else THEME.mini_boss_coins
				_check(d.drop.kind == &"gold" and d.drop.coins >= coins.x and d.drop.coins <= coins.y,
					"a drop has a few coins")
				_check(d.drop.value == THEME.coin_value_base + THEME.coin_value_per_level * d.level,
					"a coin is worth more from a higher level mini-boss")
			_check((m.mini_boss_gold() > 0) == (not minis.is_empty() or m.boss_room >= 0), "levels with mini-bosses or a boss have gold, level 1 has none")
	# The party doesn't change the gold: it is one shared pool.
	var solo := DungeonGenerator.generate(THEME, 4, 5, 1, 10)
	var four := DungeonGenerator.generate(THEME, 4, 5, 4, 10)
	_check(solo.mini_boss_gold() == four.mini_boss_gold(), "gold doesn't scale with the party")


## The theme's race and the ranks its levels use exist in the Races data
## (data/races/<race>.tres, data/units/<rank>.tres); bosses are not built yet.
func _test_races() -> void:
	_check(ResourceLoader.exists("res://data/races/%s.tres" % THEME.race), "the theme's race exists")
	for lvl in THEME.levels:
		var ranks: Array = lvl.rank_weights.keys()
		ranks.append(lvl.end_rank)
		if lvl.mini_boss_rank != &"":
			ranks.append(lvl.mini_boss_rank)
		for rank in ranks:
			var unit: UnitData = load("res://data/units/%s.tres" % rank) if ResourceLoader.exists("res://data/units/%s.tres" % rank) else null
			_check(unit != null and unit.id == rank, "level %d's rank %s is a unit type" % [lvl.level, rank])


## The sample dungeons in data/dungeons/samples are what the generator makes
## now (rerun tools/dungeon_preview.py ... --save after changing it).
func _test_samples() -> void:
	for lvl in range(1, 5):
		var name := "%s_%d_seed7" % [THEME.id, lvl]
		var saved: DungeonMap = load("res://data/dungeons/samples/%s.tres" % name)
		_check(saved != null, "sample %s loads" % name)
		if saved == null:
			continue
		var fresh := DungeonGenerator.generate(THEME, saved.level, saved.seed_value, saved.party_size, saved.monster_level)
		_check(var_to_str(fresh.to_dict()) == var_to_str(saved.to_dict()), "sample %s still matches the generator" % name)
