class_name DungeonMap
extends Resource
## A generated dungeon (DungeonGenerator.generate): a tile grid of rooms joined
## by corridors, with the enemies, hazards, gates and chests in them. The same
## theme, level, seed, party size and monster level always give the same map, so
## online co-op sends only those. Tile (0, 0) is the grid's top-left; the sim
## world is centered on the origin (tile_to_px).
##
## Dictionaries (all tiles are Vector2i, all rects Rect2i in tiles):
## - rooms: {id, kind, rect, cell, depth, main (on the way to the chest),
##   locked (its doors shut until its enemies die), links (room ids)}.
##   Kinds: start, combat, ambush, trap, rest, mini_boss, chest (the end
##   guard's room, holding the chests), (on a boss level the chest room is also the boss room).
## - corridors: {a, b, rects, door_a, door_b, loop, optional}: a door is the
##   first corridor tile row outside the room (a rect across the corridor).
## - spawns: {room, tile, unit, rank, level, trigger, drop?}. Trigger: idle
##   (there from the start), ambush (appears when a player steps in), enter (a
##   boss room's boss). A mini-boss has a drop {kind: gold, coins, value,
##   potions}: a burst of coins and some potions when it dies, taken by walking over them, the gold shared
##   by the whole party.
## - features: {kind, room, tile, ...}: spikes (period, up, phase in frames),
##   lever and plate (gate = the feature index of the gate they open), gate
##   (rect, corridor), spring, chest (slot = the player it belongs to).

@export var theme := &""
@export var level := 1
@export var seed_value := 0
@export var party_size := 1
## How many chests the end room has (and so how many players the dungeon can
## take): 0 means one per player of the party. An online descent has four seats.
@export var seats := 0
@export var monster_level := 1
## Which try of the seed made the layout (a layout that fails is redrawn).
@export var attempt := 0
@export var tile_size := 64
@export var size := Vector2i.ZERO
@export var wall_thickness := 2
## One byte per tile, row by row: 1 is floor.
@export var floor_tiles := PackedByteArray()
@export var rooms: Array[Dictionary] = []
@export var corridors: Array[Dictionary] = []
@export var spawns: Array[Dictionary] = []
@export var features: Array[Dictionary] = []
## Where the players start (one tile each, up to 4).
@export var start_tiles: Array[Vector2i] = []
@export var start_room := 0
@export var chest_room := 0
## The room of the final boss (the chest room), -1 when the level has no boss.
@export var boss_room := -1
## Room ids from the start room to the chest room.
@export var main_path: Array[int] = []


## The gold the dungeon's mini-bosses and its boss drop in all.
func mini_boss_gold() -> int:
	var total := 0
	for s in spawns:
		if s.has("drop") and s.drop.kind == &"gold":
			total += s.drop.coins * s.drop.value
	return total


func is_floor(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= size.x or t.y >= size.y:
		return false
	return floor_tiles[t.y * size.x + t.x] == 1


## The room with this tile, or -1 in a corridor.
func room_at(t: Vector2i) -> int:
	for r in rooms:
		if r.rect.has_point(t):
			return r.id
	return -1


## The sim pixel at the top-left of the grid.
func origin_px() -> Vector2i:
	return -(size * tile_size) / 2


## The middle of a tile in sim pixels (the world is centered on the origin).
func tile_to_px(t: Vector2i) -> Vector2i:
	return origin_px() + t * tile_size + Vector2i(tile_size, tile_size) / 2


func rect_to_px(r: Rect2i) -> Rect2i:
	return Rect2i(origin_px() + r.position * tile_size, r.size * tile_size)


## Half the width and height of the world in pixels (SimConfig's arena size).
func half_size_px() -> Vector2i:
	return size * tile_size / 2


## The solid walls for SimConfig.walls, in sim pixels: every tile within
## wall_thickness of a floor tile that isn't floor itself, merged into as few
## rectangles as possible.
func wall_rects() -> Array[Rect2i]:
	var solid := PackedByteArray()
	solid.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			if is_floor(Vector2i(x, y)):
				continue
			for dy in range(-wall_thickness, wall_thickness + 1):
				for dx in range(-wall_thickness, wall_thickness + 1):
					if is_floor(Vector2i(x + dx, y + dy)):
						solid[y * size.x + x] = 1
	# Runs along each row, then runs with the same x and width stacked.
	var open: Dictionary = {}
	var out: Array[Rect2i] = []
	for y in size.y + 1:
		var runs: Dictionary = {}
		if y < size.y:
			var x := 0
			while x < size.x:
				if solid[y * size.x + x] == 0:
					x += 1
					continue
				var start := x
				while x < size.x and solid[y * size.x + x] == 1:
					x += 1
				runs[Vector2i(start, x - start)] = true
		for key in open.keys():
			if runs.has(key):
				runs.erase(key)
				var grown: Rect2i = open[key]
				grown.size.y += 1
				open[key] = grown
			else:
				out.append(rect_to_px(open[key]))
				open.erase(key)
		for key in runs:
			open[key] = Rect2i(key.x, y, key.y, 1)
	return out


## Plain data for tools (JSON): tiles as strings, rects and vectors as arrays.
func to_dict() -> Dictionary:
	var rows: Array = []
	for y in size.y:
		var s := ""
		for x in size.x:
			s += "#" if is_floor(Vector2i(x, y)) else "."
		rows.append(s)
	var enc := func(d: Dictionary) -> Dictionary:
		var o := {}
		for k in d:
			var v = d[k]
			if v is Rect2i:
				o[str(k)] = [v.position.x, v.position.y, v.size.x, v.size.y]
			elif v is Vector2i:
				o[str(k)] = [v.x, v.y]
			elif v is Array:
				var a := []
				for item in v:
					if item is Rect2i:
						a.append([item.position.x, item.position.y, item.size.x, item.size.y])
					else:
						a.append(item)
				o[str(k)] = a
			elif v is Dictionary:
				o[str(k)] = {"kind": str(v.kind), "coins": v.coins, "value": v.value, "potions": v.potions}
			else:
				o[str(k)] = str(v) if v is StringName else v
		return o
	var out := {
		"theme": str(theme), "level": level, "seed": seed_value, "party_size": party_size,
		"monster_level": monster_level, "attempt": attempt, "tile_size": tile_size,
		"size": [size.x, size.y], "floor": rows, "start_room": start_room, "chest_room": chest_room,
		"boss_room": boss_room, "main_path": main_path,
		"start_tiles": start_tiles.map(func(t): return [t.x, t.y]),
		"rooms": rooms.map(enc), "corridors": corridors.map(enc),
		"spawns": spawns.map(enc), "features": features.map(enc),
	}
	return out
