class_name DungeonGenerator
extends RefCounted
## Builds a DungeonMap from a theme, a level, a seed, the party's size and its
## level. Integer math and DungeonRng only, so every machine builds the same
## dungeon from the same inputs (online co-op sends the inputs, not the map).
##
## Two random streams: the layout (rooms, corridors, kinds, gates) depends
## only on theme, level and seed, so a party of 1 and a party of 4 walk the
## same dungeon; the population (enemies, hazards, chests) also depends on the
## party.
##
## 1. Layout: rooms grow as a tree over a lattice of cells (random growth from
##    the start in the left column); the chest room is the deepest leaf on a
##    long enough path; a boss room (if the level has one) hangs off the chest
##    room; a few loops are added. Ordinary rooms get a kind, the mini-boss
##    rooms are the deepest side rooms, gates sit on the main path and their
##    levers or plates in rooms reachable before them. A layout that can't be
##    built is redrawn from the next try.
## 2. Population: enemies, spikes, springs, switches, gates and one chest per
##    player in the chest room.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const MAX_ATTEMPTS := 64
const START_KIND := &"start"
const CHEST_KIND := &"chest"
const BOSS_KIND := &"boss"
const MINI_BOSS_KIND := &"mini_boss"
## Spawn tiles keep this far (tiles) from a room's doors and each other.
const DOOR_CLEAR := 3
const SPAWN_GAP := 2
const MAX_PLAYERS := 4


## The dungeon for these inputs, or null if the theme can't make one.
static func generate(theme: DungeonTheme, level_number: int, seed_value: int, party_size := 1,
		monster_level := 1, seats := 0) -> DungeonMap:
	var lvl := theme.level_data(level_number)
	if lvl == null:
		push_error("theme %s has no level %d" % [theme.id, level_number])
		return null
	party_size = clampi(party_size, 1, MAX_PLAYERS)
	for attempt in MAX_ATTEMPTS:
		var layout := _layout(theme, lvl, DungeonRng.new(seed_value * 64 + attempt))
		if layout.is_empty():
			continue
		var map := _build(theme, lvl, layout, seed_value, attempt)
		map.party_size = party_size
		map.seats = clampi(seats, 0, MAX_PLAYERS)
		map.monster_level = monster_level
		_populate(map, theme, lvl, layout, DungeonRng.new(seed_value * 64 + attempt + 1000003))
		return map
	push_error("no dungeon for theme %s level %d seed %d" % [theme.id, level_number, seed_value])
	return null


# --- Layout ---

static func _in_lattice(theme: DungeonTheme, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < theme.cells.x and c.y < theme.cells.y


static func _layout(theme: DungeonTheme, lvl: DungeonLevel, rng: DungeonRng) -> Dictionary:
	var cells: Array[Vector2i] = [Vector2i(0, rng.range_int(0, theme.cells.y - 1))]
	var parent: Array[int] = [-1]
	var index := {cells[0]: 0}
	var count := rng.range_int(theme.rooms_min, theme.rooms_max)
	var guard := 0
	while cells.size() < count and guard < 500:
		guard += 1
		var src := cells.size() - 1 if rng.chance(60) else rng.range_int(0, cells.size() - 1)
		var free: Array[Vector2i] = []
		for d in DIRS:
			var c := cells[src] + d
			if _in_lattice(theme, c) and not index.has(c):
				free.append(c)
		if free.is_empty():
			continue
		var pick: Vector2i = rng.pick(free)
		index[pick] = cells.size()
		cells.append(pick)
		parent.append(src)
	if cells.size() < count:
		return {}
	var depth: Array[int] = [0]
	var has_child: Array[bool] = [false]
	for i in range(1, cells.size()):
		depth.append(depth[parent[i]] + 1)
		has_child.append(false)
		has_child[parent[i]] = true
	# The chest room: the deepest leaf with a long enough path (and, for a
	# boss room, a free cell beside it that isn't behind the chests).
	var chest := -1
	var boss_cell := Vector2i(-1, -1)
	var max_depth := 0
	for d in depth:
		max_depth = maxi(max_depth, d)
	var d_target := max_depth
	while chest < 0 and d_target + 1 >= theme.min_path_rooms:
		var cands: Array[int] = []
		for i in range(1, cells.size()):
			if depth[i] == d_target and not has_child[i]:
				cands.append(i)
		for i in rng.shuffled(cands):
			if not lvl.boss_room:
				chest = i
				break
			var far := cells[parent[i]] - cells[i]
			var spots: Array[Vector2i] = []
			for d in DIRS:
				var c := cells[i] + d
				if d != -far and _in_lattice(theme, c) and not index.has(c):
					spots.append(c)
			if not spots.is_empty():
				chest = i
				boss_cell = rng.pick(spots)
				break
		d_target -= 1
	if chest < 0:
		return {}
	var boss := -1
	if lvl.boss_room:
		boss = cells.size()
		index[boss_cell] = boss
		cells.append(boss_cell)
		parent.append(chest)
		depth.append(depth[chest] + 1)
	var n := cells.size()
	# Corridors: one per tree edge (edge i - 1 joins room i to its parent),
	# then loops between touching rooms that aren't linked yet.
	var edges: Array[Vector2i] = []
	for i in range(1, n):
		edges.append(Vector2i(parent[i], i))
	for i in n:
		for j in range(i + 1, n):
			if i == 0 or j == 0 or i == chest or j == chest or i == boss or j == boss:
				continue
			var delta := cells[i] - cells[j]
			if absi(delta.x) + absi(delta.y) != 1 or parent[j] == i or parent[i] == j:
				continue
			if rng.chance(theme.loop_percent):
				edges.append(Vector2i(i, j))
	var main: Array[int] = []
	var at := chest
	while at >= 0:
		main.append(at)
		at = parent[at]
	main.reverse()
	# Kinds.
	var kinds: Array[StringName] = []
	var rest_rooms := 0
	for i in n:
		if i == 0:
			kinds.append(START_KIND)
		elif i == chest:
			kinds.append(CHEST_KIND)
		elif i == boss:
			kinds.append(BOSS_KIND)
		else:
			var kind: StringName = rng.pick_weighted(theme.room_kind_weights)
			if kind == &"rest":
				rest_rooms += 1
				if rest_rooms > theme.max_rest_rooms:
					kind = &"combat"
			kinds.append(kind)
	# Mini-bosses: the deepest side rooms first, then the main path from the
	# chest back.
	var on_main := {}
	for r in main:
		on_main[r] = true
	var minis: Array[int] = []
	var side_keys: Array[int] = []
	for i in range(1, n):
		if not on_main.has(i) and i != boss:
			side_keys.append(depth[i] * 1000 + i)
	side_keys.sort()
	side_keys.reverse()
	var order: Array[int] = []
	for k in side_keys:
		order.append(k % 1000)
	for k in range(main.size() - 2, 0, -1):
		order.append(main[k])
	for r in order:
		if minis.size() >= lvl.mini_bosses:
			break
		kinds[r] = MINI_BOSS_KIND
		minis.append(r)
	# Gates on the main path, each opened by a switch before it.
	var gates: Array[Dictionary] = []
	var gate_cands: Array[int] = []
	for k in range(1, main.size() - 1):
		gate_cands.append(main[k + 1] - 1)  # edge of the tree edge into main[k + 1]
	gate_cands.append(chest - 1)
	var chosen: Array[int] = []
	for e in rng.shuffled(gate_cands):
		if chosen.size() >= lvl.gates or chosen.has(e):
			continue
		var closed := chosen.duplicate()
		closed.append(e)
		if _reach(n, edges, closed, 0).has(chest):
			continue  # a loop goes around it
		chosen.append(e)
	if chosen.size() < lvl.gates:
		return {}
	chosen.sort_custom(func(a, b): return depth[edges[a].y] < depth[edges[b].y])
	var used_switch_rooms: Array[int] = []
	for g in chosen.size():
		var closed := chosen.slice(g)
		var region := _reach(n, edges, closed, 0)
		var side: Array[int] = []
		var other: Array[int] = []
		for r in range(1, n):
			if region.has(r) and r != chest and r != boss and not used_switch_rooms.has(r):
				if on_main.has(r):
					other.append(r)
				else:
					side.append(r)
		var pool := side if not side.is_empty() else other
		if pool.is_empty():
			return {}
		var room: int = rng.pick(pool)
		used_switch_rooms.append(room)
		gates.append({"edge": chosen[g], "switch_room": room, "switch": &"lever" if rng.chance(50) else &"plate"})
	# Rooms and corridors.
	var rects: Array[Rect2i] = []
	for i in n:
		rects.append(_room_rect(theme, kinds[i], cells[i], rng))
	var corridors: Array[Dictionary] = []
	for e in edges:
		corridors.append(_corridor(theme, rects, cells, e.x, e.y, rng))
	return {
		"cells": cells, "parent": parent, "depth": depth, "edges": edges, "main": main, "kinds": kinds,
		"chest": chest, "boss": boss, "rects": rects, "corridors": corridors, "gates": gates,
	}


## The rooms reachable from `from` over the corridors that aren't closed.
static func _reach(n: int, edges: Array[Vector2i], closed: Array, from: int) -> Dictionary:
	var seen := {from: true}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_back()
		for e in edges.size():
			if closed.has(e):
				continue
			var other := -1
			if edges[e].x == at:
				other = edges[e].y
			elif edges[e].y == at:
				other = edges[e].x
			if other >= 0 and not seen.has(other):
				seen[other] = true
				queue.append(other)
	return seen


static func _room_rect(theme: DungeonTheme, kind: StringName, cell: Vector2i, rng: DungeonRng) -> Rect2i:
	var lo := theme.room_size_min
	var hi := theme.room_size_max
	if kind == CHEST_KIND or kind == BOSS_KIND:
		lo = theme.big_room_size_min
	elif kind == START_KIND:
		hi = lo + Vector2i(2, 2)
	var room_area := theme.cell_size - Vector2i(2, 2) * theme.room_margin
	hi = Vector2i(mini(hi.x, room_area.x), mini(hi.y, room_area.y))
	var s := Vector2i(rng.range_int(lo.x, hi.x), rng.range_int(lo.y, hi.y))
	var slack := room_area - s
	var o := Vector2i(rng.range_int(0, slack.x), rng.range_int(0, slack.y))
	return Rect2i(cell * theme.cell_size + Vector2i(theme.room_margin, theme.room_margin) + o, s)


## A rect from an axis (0 is x, 1 is y): `a0`/`alen` along it, `c0`/`clen` across.
static func _axis_rect(ax: int, a0: int, alen: int, c0: int, clen: int) -> Rect2i:
	if ax == 0:
		return Rect2i(a0, c0, alen, clen)
	return Rect2i(c0, a0, clen, alen)


## A corridor between two touching cells' rooms: out of the first room, over
## to the cell boundary, across, and into the second room.
static func _corridor(theme: DungeonTheme, rects: Array[Rect2i], cells: Array[Vector2i], a: int, b: int,
		rng: DungeonRng) -> Dictionary:
	var ax := 0 if cells[a].y == cells[b].y else 1
	var cr := 1 - ax
	var lo := a if cells[a][ax] < cells[b][ax] else b
	var hi := b if lo == a else a
	var w := theme.corridor_width
	var half := w / 2
	var boundary: int = maxi(cells[a][ax], cells[b][ax]) * theme.cell_size[ax]
	var lo_end: int = rects[lo].end[ax]
	var hi_start: int = rects[hi].position[ax]
	var c_lo := rng.range_int(rects[lo].position[cr] + half, rects[lo].end[cr] - 1 - half)
	var c_hi := rng.range_int(rects[hi].position[cr] + half, rects[hi].end[cr] - 1 - half)
	var corridor_rects: Array[Rect2i] = [
		_axis_rect(ax, lo_end, boundary + half + 1 - lo_end, c_lo - half, w),
		_axis_rect(ax, boundary - half, w, mini(c_lo, c_hi) - half, absi(c_lo - c_hi) + w),
		_axis_rect(ax, boundary - half, hi_start - (boundary - half), c_hi - half, w),
	]
	var door_lo := _axis_rect(ax, lo_end, 1, c_lo - half, w)
	var door_hi := _axis_rect(ax, hi_start - 1, 1, c_hi - half, w)
	return {
		"a": a, "b": b, "rects": corridor_rects,
		"door_a": door_lo if lo == a else door_hi, "door_b": door_hi if lo == a else door_lo,
		"loop": false, "optional": false,
	}


static func _build(theme: DungeonTheme, lvl: DungeonLevel, layout: Dictionary, seed_value: int,
		attempt: int) -> DungeonMap:
	var map := DungeonMap.new()
	map.theme = theme.id
	map.level = lvl.level
	map.seed_value = seed_value
	map.attempt = attempt
	map.tile_size = theme.tile_size
	map.size = theme.cells * theme.cell_size
	map.wall_thickness = theme.wall_thickness
	map.floor_tiles.resize(map.size.x * map.size.y)
	var cells: Array[Vector2i] = layout.cells
	var rects: Array[Rect2i] = layout.rects
	var kinds: Array[StringName] = layout.kinds
	var edges: Array[Vector2i] = layout.edges
	var n := cells.size()
	for i in n:
		_fill(map, rects[i])
	for e in edges.size():
		var c: Dictionary = layout.corridors[e]
		c["loop"] = e >= n - 1
		c["optional"] = layout.boss >= 0 and edges[e].y == layout.boss
		for r in c.rects:
			_fill(map, r)
		map.corridors.append(c)
	var on_main := {}
	for r in layout.main:
		on_main[r] = true
	for i in n:
		var links: Array[int] = []
		for e in edges:
			if e.x == i:
				links.append(e.y)
			elif e.y == i:
				links.append(e.x)
		map.rooms.append({
			"id": i, "kind": kinds[i], "rect": rects[i], "cell": cells[i], "depth": layout.depth[i],
			"main": on_main.has(i), "locked": false, "links": links,
		})
	map.start_room = 0
	map.chest_room = layout.chest
	map.boss_room = layout.boss
	for r in layout.main:
		map.main_path.append(r)
	return map


static func _fill(map: DungeonMap, r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			map.floor_tiles[y * map.size.x + x] = 1


# --- Population ---

static func _unit(theme: DungeonTheme, rank: StringName) -> StringName:
	return StringName("%s_%s" % [theme.race, rank])


static func _enemy_level(theme: DungeonTheme, map: DungeonMap, rank: StringName) -> int:
	return clampi(map.monster_level + int(theme.rank_level_offset.get(rank, 0)), 1, theme.max_enemy_level)


static func _spawn(map: DungeonMap, theme: DungeonTheme, room: int, tile: Vector2i, rank: StringName,
		trigger: StringName, unit := &"") -> void:
	map.spawns.append({
		"room": room, "tile": tile, "unit": unit if unit != &"" else _unit(theme, rank), "rank": rank,
		"level": _enemy_level(theme, map, rank), "trigger": trigger,
	})


## Free tiles inside a room: `count` of them, spread out, away from its doors
## and from the tiles already `taken` (which grows).
static func _scatter(map: DungeonMap, room: int, count: int, taken: Array[Vector2i], rng: DungeonRng) -> Array[Vector2i]:
	var rect: Rect2i = map.rooms[room].rect
	var doors: Array[Rect2i] = []
	for c in map.corridors:
		if c.a == room:
			doors.append(c.door_a.grow(DOOR_CLEAR))
		elif c.b == room:
			doors.append(c.door_b.grow(DOOR_CLEAR))
	var inner := rect.grow(-1)
	var cands: Array[Vector2i] = []
	for y in range(inner.position.y, inner.end.y):
		for x in range(inner.position.x, inner.end.x):
			cands.append(Vector2i(x, y))
	var out: Array[Vector2i] = []
	for t in rng.shuffled(cands):
		if out.size() >= count:
			break
		var ok := true
		for d in doors:
			if d.has_point(t):
				ok = false
				break
		if ok:
			for o in taken:
				if absi(o.x - t.x) < SPAWN_GAP and absi(o.y - t.y) < SPAWN_GAP:
					ok = false
					break
		if ok:
			out.append(t)
			taken.append(t)
	return out


## How many enemies a party brings into a room of `base` enemies.
static func _party_count(theme: DungeonTheme, map: DungeonMap, base: int) -> int:
	return base + base * (map.party_size - 1) * theme.party_extra_percent / 100


static func _room_count(theme: DungeonTheme, map: DungeonMap, kind: StringName, rng: DungeonRng) -> int:
	var range_pair: Array = theme.enemies_per_room[kind]
	return _party_count(theme, map, rng.range_int(range_pair[0], range_pair[1]))


static func _populate(map: DungeonMap, theme: DungeonTheme, lvl: DungeonLevel, layout: Dictionary,
		rng: DungeonRng) -> void:
	var n := map.rooms.size()
	var taken_by_room: Array = []
	for i in n:
		taken_by_room.append([] as Array[Vector2i])
	# Locks.
	for i in n:
		var kind: StringName = map.rooms[i].kind
		var locked := kind in [&"ambush", MINI_BOSS_KIND, CHEST_KIND, BOSS_KIND]
		if kind == &"combat":
			locked = rng.chance(theme.combat_lock_percent)
		map.rooms[i].locked = locked
	# The players' start: the middle of the start room.
	var sc: Vector2i = map.rooms[0].rect.get_center()
	for t in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		map.start_tiles.append(sc + t)
	taken_by_room[0].append_array(map.start_tiles)
	# Gates and their switches (the gate feature comes first so a switch can
	# point at it).
	for g in layout.gates:
		var corridor: Dictionary = map.corridors[g.edge]
		var into: int = layout.edges[g.edge].y
		var door: Rect2i = corridor.door_b if corridor.b == into else corridor.door_a
		var gate_index := map.features.size()
		map.features.append({"kind": &"gate", "room": into, "corridor": g.edge, "rect": door})
		var room: int = g.switch_room
		var tile := _scatter(map, room, 1, taken_by_room[room], rng)
		if not tile.is_empty():
			map.features.append({"kind": g.switch, "room": room, "tile": tile[0], "gate": gate_index})
	for i in n:
		var room: Dictionary = map.rooms[i]
		var taken: Array[Vector2i] = taken_by_room[i]
		match room.kind:
			&"combat", &"ambush":
				var trigger := &"ambush" if room.kind == &"ambush" else &"idle"
				for t in _scatter(map, i, _room_count(theme, map, room.kind, rng), taken, rng):
					_spawn(map, theme, i, t, rng.pick_weighted(lvl.rank_weights), trigger)
			&"trap":
				_add_traps(map, theme, i, taken, rng)
				for t in _scatter(map, i, _room_count(theme, map, &"trap", rng), taken, rng):
					_spawn(map, theme, i, t, rng.pick_weighted(lvl.rank_weights), &"idle")
			&"rest":
				map.features.append({"kind": &"spring", "room": i, "tile": room.rect.get_center()})
			&"mini_boss":
				var mid: Vector2i = room.rect.get_center()
				_spawn(map, theme, i, mid, lvl.mini_boss_rank, &"idle")
				# Its own stream per room: the gold doesn't change with the party.
				var gold_rng := DungeonRng.new(map.seed_value * 64 + map.attempt + 2000003 + i)
				var boss_spawn: Dictionary = map.spawns.back()
				boss_spawn["drop"] = {
					"kind": &"gold", "coins": gold_rng.range_int(theme.mini_boss_coins.x, theme.mini_boss_coins.y),
					"value": theme.coin_value_base + theme.coin_value_per_level * boss_spawn.level,
					"potions": theme.mini_boss_potions,
				}
				taken.append(mid)
				for t in _scatter(map, i, _room_count(theme, map, &"mini_boss", rng), taken, rng):
					_spawn(map, theme, i, t, rng.pick_weighted(lvl.rank_weights), &"idle")
			&"chest":
				_populate_chest_room(map, theme, lvl, layout, i, taken, rng)
			&"boss":
				var mid: Vector2i = room.rect.get_center()
				var boss: StringName = rng.pick(theme.bosses)
				_spawn(map, theme, i, mid, &"boss", &"enter", boss)
				var boss_rng := DungeonRng.new(map.seed_value * 64 + map.attempt + 3000017 + i)
				var boss_spawn: Dictionary = map.spawns.back()
				boss_spawn["drop"] = {
					"kind": &"gold", "coins": boss_rng.range_int(theme.boss_coins.x, theme.boss_coins.y),
					"value": theme.coin_value_base + theme.coin_value_per_level * boss_spawn.level,
					"potions": theme.boss_potions,
				}


## The end guard in the middle, its escorts around, and the chests along the
## wall opposite the entrance, one per player (slot = player).
static func _populate_chest_room(map: DungeonMap, theme: DungeonTheme, lvl: DungeonLevel, layout: Dictionary,
		room: int, taken: Array[Vector2i], rng: DungeonRng) -> void:
	var rect: Rect2i = map.rooms[room].rect
	var far: Vector2i = layout.cells[layout.parent[room]] - layout.cells[room]
	far = -far
	var mid := rect.get_center()
	var slots := maxi(map.party_size, map.seats)
	for slot in slots:
		var offset := slot * 2 - (slots - 1)
		var tile := Vector2i()
		if far.x != 0:
			tile = Vector2i(rect.end.x - 2 if far.x > 0 else rect.position.x + 1, mid.y + offset)
		else:
			tile = Vector2i(mid.x + offset, rect.end.y - 2 if far.y > 0 else rect.position.y + 1)
		map.features.append({"kind": &"chest", "room": room, "tile": tile, "slot": slot})
		taken.append(tile)
	_spawn(map, theme, room, mid, lvl.end_rank, &"idle")
	taken.append(mid)
	var escorts := _party_count(theme, map, lvl.end_escorts)
	for t in _scatter(map, room, escorts, taken, rng):
		_spawn(map, theme, room, t, rng.pick_weighted(lvl.rank_weights), &"idle")


## Rows of timed spikes across a trap room.
static func _add_traps(map: DungeonMap, theme: DungeonTheme, room: int, taken: Array[Vector2i],
		rng: DungeonRng) -> void:
	var inner: Rect2i = map.rooms[room].rect.grow(-1)
	var rows := rng.range_int(theme.trap_rows.x, theme.trap_rows.y)
	for k in rows:
		var y := inner.position.y + (k + 1) * inner.size.y / (rows + 1)
		for x in range(inner.position.x + 1, inner.end.x - 1):
			var t := Vector2i(x, y)
			taken.append(t)
			map.features.append({
				"kind": &"spikes", "room": room, "tile": t, "period": theme.trap_period,
				"up": theme.trap_up_frames, "phase": k * theme.trap_period / rows,
			})
