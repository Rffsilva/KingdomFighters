extends RefCounted
## Set dressing for a dungeon (art only): the decals on the floor, the art on
## the walls, torches and their glow, rugs. A theme's look lists what it has
## (DungeonLook.props, data in art/style/dungeon_looks.tres); this decides
## where each piece goes and draws it. Placement is a pure function of the
## dungeon's seed and the tile, so every player sees the same dungeon, and it
## is computed once; nothing here is solid, and the sim never reads it.
## Everything is flat, chunky and small enough that a fight stays readable.

const ArenaView := preload("res://scripts/game/arena_view.gd")

const FLOOR_KINDS: Array[StringName] = [&"grave", &"bones", &"bone_pile", &"rubble", &"puddle", &"blood",
		&"crack", &"moss", &"coffin", &"candles", &"flowers", &"weeds", &"mushrooms", &"mist"]
const WALL_KINDS: Array[StringName] = [&"torch", &"banner", &"carving", &"crack", &"chains", &"vines",
		&"lantern", &"cobweb"]
const ROOM_KINDS: Array[StringName] = [&"rug"]
## Room kinds a prop's `rooms` may name (besides `corridor`).
const ROOMS: Array[StringName] = [&"start", &"combat", &"ambush", &"trap", &"rest", &"mini_boss", &"chest",
		&"boss", &"corridor"]
## Features a rug must not hide.
const KEEP_CLEAR: Array[StringName] = [&"spikes", &"lever", &"plate", &"spring", &"gate"]
const GLOW_RINGS := 3
const MIST_DRIFT := 0.006

var map: DungeonMap
var look: DungeonLook
var style: ArtStyle
var view: ArenaView
var wall_height := 22.0
## Placed wall pieces: {wall (index), pos (sim px, foot of the face), prop, h}.
var wall_items: Array[Dictionary] = []
## Light sources on the floor: {pos (sim px), prop, h}.
var lights: Array[Dictionary] = []
## Rugs: {rect (sim px), prop, h}.
var rugs: Array[Dictionary] = []
var _floor: Array[DungeonProp] = []
var _floor_index: Array[int] = []
var _by_wall: Dictionary = {}
var _room_of := PackedInt32Array()
var _skip: Dictionary = {}
## Each tile's floor decal (an index into _floor, -1 for none) and its hash, found on first draw.
const UNSET := -2
var _decal := PackedInt32Array()
var _decal_h := PackedInt32Array()
var _ring_unit := PackedVector2Array()


func _init(dungeon: DungeonMap, dungeon_look: DungeonLook, art: ArtStyle, arena_view: ArenaView,
		walls: Array[Rect2i], face_height: float) -> void:
	map = dungeon
	look = dungeon_look
	style = art
	view = arena_view
	wall_height = face_height
	_index_rooms()
	for i in look.props.size():
		var p := look.props[i]
		if p.placement == "floor":
			_floor.append(p)
			_floor_index.append(i)
	_place_walls(walls)
	_place_rugs()


## Hash of two numbers, a salt and the dungeon's seed (no engine random, no floats).
func _h(a: int, b: int, salt: int) -> int:
	var x := ((a * 73856093) ^ (b * 19349663) ^ (salt * 83492791) ^ (map.seed_value * 2654435761)) & 0x7fffffff
	x = ((x ^ (x >> 15)) * 2246822519) & 0x7fffffff
	return x ^ (x >> 13)


func _index_rooms() -> void:
	_room_of.resize(map.size.x * map.size.y)
	_room_of.fill(-1)
	for r in map.rooms:
		for y in range(r.rect.position.y, r.rect.end.y):
			for x in range(r.rect.position.x, r.rect.end.x):
				_room_of[y * map.size.x + x] = r.id
	for f in map.features:
		if f.has("tile"):
			_skip[f.tile] = true
	for t in map.start_tiles:
		_skip[t] = true


func room_kind(t: Vector2i) -> StringName:
	if t.x < 0 or t.y < 0 or t.x >= map.size.x or t.y >= map.size.y:
		return &"corridor"
	var r := _room_of[t.y * map.size.x + t.x]
	return &"corridor" if r < 0 else map.rooms[r].kind


func _allowed(p: DungeonProp, kind: StringName) -> bool:
	if p.rooms.is_empty():
		return kind != &"start" and kind != &"corridor"
	return p.rooms.has(kind)


func _place_walls(walls: Array[Rect2i]) -> void:
	var origin := map.origin_px()
	for wi in walls.size():
		var w := walls[wi]
		# Only the face looking south onto the floor shows anything.
		var ty := (w.end.y - origin.y) / map.tile_size
		var last_lit := -10
		for tx in range((w.position.x - origin.x) / map.tile_size, (w.end.x - origin.x) / map.tile_size):
			if not map.is_floor(Vector2i(tx, ty)):
				continue
			var kind := room_kind(Vector2i(tx, ty))
			for i in look.props.size():
				var p := look.props[i]
				if p.placement != "wall" or not _allowed(p, kind) or _h(tx, ty, i + 50) % p.every != 0:
					continue
				var lit := p.light.a > 0.0
				if lit and tx - last_lit < 3:
					continue
				var item := {"wall": wi, "pos": Vector2i(origin.x + tx * map.tile_size + map.tile_size / 2, w.end.y),
					"prop": p, "h": _h(tx, ty, i + 80)}
				wall_items.append(item)
				if not _by_wall.has(wi):
					_by_wall[wi] = []
				_by_wall[wi].append(item)
				if lit:
					last_lit = tx
					lights.append({"pos": item.pos + Vector2i(0, 44), "prop": p, "h": item.h})
				break


func _place_rugs() -> void:
	for r in map.rooms:
		var busy := false
		for f in map.features:
			if f.room == r.id and KEEP_CLEAR.has(f.kind):
				busy = true
		if busy:
			continue
		for i in look.props.size():
			var p := look.props[i]
			if p.placement != "room" or not _allowed(p, r.kind) or _h(r.id, 7, i + 200) % p.every != 0:
				continue
			var inner: Rect2i = r.rect.grow(-1)
			if inner.size.x < 3 or inner.size.y < 2:
				continue
			# A runner along the room's long side, at most 3 tiles across.
			if inner.size.y > 3:
				inner = Rect2i(inner.position + Vector2i(0, (inner.size.y - 3) / 2), Vector2i(inner.size.x, 3))
			rugs.append({"rect": map.rect_to_px(inner), "prop": p, "h": _h(r.id, 9, i + 200)})
			break


func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p) * CombatSim.UNITS_PER_PX)


# ---- the floor ----

## The rugs, drawn over the floor tiles and under the decals.
func draw_rugs(canvas: CanvasItem, screen: Rect2) -> void:
	for rug in rugs:
		var r: Rect2i = rug.rect
		var a := at(Vector2(r.position))
		var c := at(Vector2(r.end))
		if not screen.intersects(Rect2(a, c - a)):
			continue
		var p: DungeonProp = rug.prop
		var pts := PackedVector2Array([a, Vector2(c.x, a.y), c, Vector2(a.x, c.y)])
		canvas.draw_colored_polygon(pts, p.color)
		var inset := Vector2(10.0, 10.0 * ArenaView.Y_SCALE)
		var border := PackedVector2Array([a + inset, Vector2(c.x - inset.x, a.y + inset.y), c - inset,
			Vector2(a.x + inset.x, c.y - inset.y), a + inset])
		canvas.draw_polyline(border, p.color2, 2.0)
		var mid := (a + c) / 2.0
		var rx := minf((c.x - a.x) * 0.16, 36.0)
		var ry := rx * ArenaView.Y_SCALE * 1.4
		canvas.draw_colored_polygon(PackedVector2Array([mid + Vector2(-rx, 0), mid + Vector2(0, -ry),
			mid + Vector2(rx, 0), mid + Vector2(0, ry)]), Color(p.color2, 0.55))
		for k in range(1, int((c.y - a.y) / 9.0)):
			var y := a.y + 9.0 * k
			canvas.draw_line(Vector2(a.x - 4, y), Vector2(a.x, y), p.color2, 1.5)
			canvas.draw_line(Vector2(c.x, y), Vector2(c.x + 4, y), p.color2, 1.5)
		canvas.draw_polyline(PackedVector2Array([a, Vector2(c.x, a.y), c, Vector2(a.x, c.y), a]),
			Color(style.ink, 0.6), 1.5)


## A floor tile's decal, if it has one: the first prop in the look's list whose
## room and density rule the tile meets.
func draw_floor_tile(canvas: CanvasItem, t: Vector2i, top: Vector2, size: float, tick: int) -> void:
	if _decal.is_empty():
		_decal.resize(map.size.x * map.size.y)
		_decal.fill(UNSET)
		_decal_h.resize(map.size.x * map.size.y)
	var i := t.y * map.size.x + t.x
	if _decal[i] == UNSET:
		_decal[i] = _decal_of(t, i)
	var k := _decal[i]
	if k < 0:
		return
	var p := _floor[k]
	var h := _decal_h[i]
	var half := Vector2(size, size * ArenaView.Y_SCALE) * 0.5
	var c := top + half + Vector2((float(h % 100) / 100.0 - 0.5) * size * 0.4,
		(float(h / 100 % 100) / 100.0 - 0.5) * half.y * 0.8)
	_floor_piece(canvas, p, c, size, h, tick)


## Which floor prop tile `t` (index `i`) gets, or -1: found once, the map doesn't change.
func _decal_of(t: Vector2i, i: int) -> int:
	if _skip.has(t):
		return -1
	var kind := room_kind(t)
	for k in _floor.size():
		var p := _floor[k]
		if not _allowed(p, kind) or _h(t.x, t.y, _floor_index[k]) % p.every != 0:
			continue
		_decal_h[i] = _h(t.x, t.y, _floor_index[k] + 300)
		return k
	return -1


func _floor_piece(canvas: CanvasItem, p: DungeonProp, c: Vector2, size: float, h: int, tick: int) -> void:
	var ys := ArenaView.Y_SCALE
	var ink := Color(style.ink, 0.7)
	match p.kind:
		&"grave":
			canvas.draw_colored_polygon(_ring(c + Vector2(0, 4), 11.0, 11.0 * ys, h, 8), p.color)
			var base := c + Vector2(0, -1)
			_poly(canvas, PackedVector2Array([base + Vector2(-4.5, 0), base + Vector2(4.5, 0),
				base + Vector2(4.5, -8.4), base + Vector2(0, -12), base + Vector2(-4.5, -8.4)]), p.color2)
		&"bones":
			canvas.draw_line(c + Vector2(-9, -2), c + Vector2(8, 3), p.color, 3.0)
			canvas.draw_line(c + Vector2(-7, 4), c + Vector2(9, -3), p.color.darkened(0.15), 3.0)
			for e in [Vector2(-9, -2), Vector2(8, 3), Vector2(-7, 4), Vector2(9, -3)]:
				canvas.draw_circle(c + e, 2.2, p.color)
			if h % 3 == 0:
				canvas.draw_circle(c + Vector2(1, -2), 5.0, p.color2)
				canvas.draw_circle(c + Vector2(-1.5, -3), 1.3, ink)
				canvas.draw_circle(c + Vector2(3.5, -3), 1.3, ink)
		&"bone_pile":
			for k in 6:
				var a := TAU * float((h >> (k * 4)) & 15) / 16.0
				var o := Vector2(cos(a), sin(a) * ys) * float(2 + k * 2 % 7)
				var d := Vector2(cos(a + 1.1), sin(a + 1.1)) * 6.0
				canvas.draw_line(c + o - d, c + o + d, p.color if k % 2 == 0 else p.color.darkened(0.18), 3.0)
			canvas.draw_circle(c + Vector2(2, -4), 4.5, p.color2)
			canvas.draw_circle(c + Vector2(0.5, -5), 1.2, ink)
			canvas.draw_circle(c + Vector2(4, -5), 1.2, ink)
		&"rubble":
			for k in 4:
				var o := Vector2(float((h >> (k * 5)) & 31) - 15.0, float((h >> (k * 5 + 2)) & 15) - 7.0) * 0.8
				var s := 3.0 + float((h >> (k * 3)) & 3) * 1.6
				_poly(canvas, _ring(c + o, s * 1.3, s * 0.9, h + k, 5), p.color if k % 2 == 0 else p.color2)
		&"puddle":
			canvas.draw_colored_polygon(_ring(c, size * 0.3, size * 0.3 * ys, h, 9), p.color)
			canvas.draw_line(c + Vector2(-9, -2), c + Vector2(-2, -3), p.color2, 1.5)
			canvas.draw_line(c + Vector2(3, 3), c + Vector2(9, 2), p.color2, 1.5)
		&"blood":
			canvas.draw_colored_polygon(_ring(c, size * 0.26, size * 0.26 * ys, h, 8), p.color)
			for k in 3:
				canvas.draw_circle(c + Vector2(float((h >> (k * 6)) & 31) - 15.0, float((h >> (k * 6 + 3)) & 15) - 7.0),
					1.8, p.color2)
		&"crack":
			var pts := PackedVector2Array()
			for k in 6:
				pts.append(c + Vector2(-size * 0.4 + size * 0.16 * k, float((h >> (k * 3)) & 7) * 1.4 - 5.0))
			canvas.draw_polyline(pts, p.color, 2.0)
			canvas.draw_line(pts[2], pts[2] + Vector2(5, 7), p.color, 1.5)
		&"moss":
			for k in 3:
				var o := Vector2(float((h >> (k * 5)) & 31) - 15.0, float((h >> (k * 5 + 1)) & 15) - 7.0) * 0.9
				canvas.draw_colored_polygon(_ring(c + o, 8.0, 5.0, h + k, 6), p.color)
				canvas.draw_circle(c + o + Vector2(1, -1), 1.6, p.color2)
		&"coffin":
			var s := PackedVector2Array([Vector2(-30, 0), Vector2(-21, -9), Vector2(21, -9), Vector2(30, 0),
				Vector2(21, 9), Vector2(-21, 9)])
			var flat := PackedVector2Array()
			for v in s:
				flat.append(c + Vector2(v.x, v.y * ys * 1.6))
			var drop := PackedVector2Array()
			for v in flat:
				drop.append(v + Vector2(0, 5))
			canvas.draw_colored_polygon(drop, p.color.darkened(0.45))
			_poly(canvas, flat, p.color)
			canvas.draw_line(c + Vector2(-18, 0), c + Vector2(20, 0), p.color2, 2.0)
			canvas.draw_line(c + Vector2(-8, -4), c + Vector2(-8, 4), p.color2, 2.0)
		&"candles":
			for k in 3:
				var o := Vector2(float(k - 1) * 8.0, float(k % 2) * 4.0 - 2.0)
				var f := sin(float(tick) * 0.3 + float(k) * 2.0 + float(h % 7))
				canvas.draw_rect(Rect2(c + o + Vector2(-2, -6), Vector2(4, 8)), p.color)
				canvas.draw_rect(Rect2(c + o + Vector2(-2, -6), Vector2(4, 8)), ink, false, 1.0)
				canvas.draw_colored_polygon(_flame(c + o + Vector2(0, -6), 6.0 + f, 2.2, f), p.color2)
		&"flowers":
			for k in 5:
				var o := Vector2(float((h >> (k * 4)) & 31) - 15.0, float((h >> (k * 4 + 2)) & 15) - 7.0) * 0.8
				canvas.draw_line(c + o, c + o + Vector2(0, -4), Color(style.stamina, 0.8), 1.5)
				canvas.draw_circle(c + o + Vector2(0, -5), 2.0, p.color if k % 2 == 0 else p.color2)
		&"weeds":
			for k in 5:
				var o := Vector2(float((h >> (k * 4)) & 31) - 15.0, float((h >> (k * 4 + 2)) & 15) - 7.0) * 0.8
				var lean := float(k - 2) * 1.6
				canvas.draw_line(c + o, c + o + Vector2(lean, -7), p.color if k % 2 == 0 else p.color2, 2.0)
		&"mushrooms":
			for k in 2:
				var o := Vector2(float(k) * 9.0 - 4.0, float(k) * 3.0 - 2.0)
				canvas.draw_rect(Rect2(c + o + Vector2(-1.5, -5), Vector2(3, 6)), p.color2)
				canvas.draw_colored_polygon(PackedVector2Array([c + o + Vector2(-6, -4), c + o + Vector2(-3, -9),
					c + o + Vector2(3, -9), c + o + Vector2(6, -4)]), p.color)
		&"mist":
			var drift := Vector2(sin(float(tick) * MIST_DRIFT + float(h % 13)) * 14.0, 0.0)
			canvas.draw_colored_polygon(_ring(c + drift, size * 1.0, size * 1.0 * ys, h, 10), p.color)


## A faceted blob around `c` with `sides` corners, each pulled in or out by `h`.
func _ring(c: Vector2, rx: float, ry: float, h: int, sides: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in sides:
		var a := TAU * float(k) / float(sides)
		var r := 0.78 + 0.22 * float((h >> (k * 2)) & 3) / 3.0
		pts.append(c + Vector2(cos(a) * rx * r, sin(a) * ry * r))
	return pts


## A flame: a teardrop of `height` and `width` at `base`, leaning with `lean`.
func _flame(base: Vector2, height: float, width: float, lean: float) -> PackedVector2Array:
	return PackedVector2Array([base + Vector2(-width, 0), base + Vector2(-width * 0.7, -height * 0.5),
		base + Vector2(lean * 1.5, -height), base + Vector2(width * 0.7, -height * 0.5), base + Vector2(width, 0)])


func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, style.ink, 1.5)


# ---- the walls ----

## The art on one wall's face, drawn with the wall.
func draw_wall(canvas: CanvasItem, wall_index: int, tick: int) -> void:
	if not _by_wall.has(wall_index):
		return
	for item in _by_wall[wall_index]:
		var foot := at(Vector2(item.pos))
		if foot.x < -80.0 or foot.x > 1360.0 or foot.y < -60.0 or foot.y > 800.0:
			continue
		_wall_piece(canvas, item.prop, foot, item.h, tick)


func _wall_piece(canvas: CanvasItem, p: DungeonProp, foot: Vector2, h: int, tick: int) -> void:
	var top := foot.y - wall_height
	var ink := Color(style.ink, 0.7)
	match p.kind:
		&"torch":
			var f := _flicker(tick, h)
			canvas.draw_rect(Rect2(foot + Vector2(-2, -15), Vector2(4, 11)), style.iron.darkened(0.2))
			_poly(canvas, PackedVector2Array([foot + Vector2(-6, -17), foot + Vector2(6, -17),
				foot + Vector2(3, -12), foot + Vector2(-3, -12)]), style.iron)
			canvas.draw_colored_polygon(_flame(foot + Vector2(0, -17), 20.0 + 5.0 * f, 6.5, f), p.color)
			canvas.draw_colored_polygon(_flame(foot + Vector2(0, -17), 12.0 + 4.0 * f, 3.4, f), p.color2)
		&"lantern":
			var f := _flicker(tick, h)
			canvas.draw_line(foot + Vector2(0, -wall_height - 6), foot + Vector2(0, -wall_height - 16), style.iron, 1.5)
			var box := Rect2(foot + Vector2(-5, -wall_height - 16), Vector2(10, 12))
			canvas.draw_rect(box, Color(p.color2, 0.85 + 0.1 * f))
			canvas.draw_rect(box, p.color, false, 2.0)
			canvas.draw_line(box.position + Vector2(5, 0), box.position + Vector2(5, 12), p.color, 1.5)
		&"banner":
			var w := 8.0
			canvas.draw_line(foot + Vector2(-w - 2, top + 1), foot + Vector2(w + 2, top + 1), style.iron, 3.0)
			_poly(canvas, PackedVector2Array([foot + Vector2(-w, top + 1), foot + Vector2(w, top + 1),
				foot + Vector2(w, top + 22), foot + Vector2(0, top + 17), foot + Vector2(-w, top + 22)]), p.color)
			match h % 3:
				0:
					canvas.draw_circle(foot + Vector2(0, top + 9), 3.5, p.color2)
				1:
					canvas.draw_colored_polygon(PackedVector2Array([foot + Vector2(0, top + 4), foot + Vector2(4, top + 10),
						foot + Vector2(0, top + 15), foot + Vector2(-4, top + 10)]), p.color2)
				_:
					canvas.draw_line(foot + Vector2(0, top + 4), foot + Vector2(0, top + 15), p.color2, 2.5)
					canvas.draw_line(foot + Vector2(-4, top + 8), foot + Vector2(4, top + 8), p.color2, 2.5)
		&"carving":
			var box := Rect2(foot + Vector2(-8, top + 4), Vector2(16, 14))
			canvas.draw_rect(box, p.color)
			canvas.draw_rect(box, ink, false, 1.5)
			var m := box.get_center()
			match h % 3:
				0:
					canvas.draw_circle(m + Vector2(0, -1), 3.8, p.color2)
					canvas.draw_rect(Rect2(m + Vector2(-2.5, 2), Vector2(5, 2.5)), p.color2)
					canvas.draw_circle(m + Vector2(-1.5, -1.5), 1.0, p.color)
					canvas.draw_circle(m + Vector2(1.5, -1.5), 1.0, p.color)
				1:
					canvas.draw_polyline(PackedVector2Array([m + Vector2(-4, 4), m + Vector2(0, -5), m + Vector2(4, 4),
						m + Vector2(-5, -1), m + Vector2(5, -1), m + Vector2(-4, 4)]), p.color2, 1.5)
				_:
					canvas.draw_line(m + Vector2(-4, 0), m + Vector2(4, 0), p.color2, 2.0)
					canvas.draw_line(m + Vector2(0, -4), m + Vector2(0, 4), p.color2, 2.0)
					canvas.draw_arc(m, 5.0, 0.0, TAU, 8, p.color2, 1.2)
		&"crack":
			var x := foot.x + float(h % 17) - 8.0
			var pts := PackedVector2Array([Vector2(x, top), Vector2(x - 3, top + 6), Vector2(x + 2, top + 11),
				Vector2(x - 2, top + 17), Vector2(x, foot.y)])
			canvas.draw_polyline(pts, p.color, 2.5)
			canvas.draw_polyline(pts, p.color2, 1.0)
		&"chains":
			for k in 2:
				var x := foot.x + float(k) * 14.0 - 7.0
				for j in 5:
					canvas.draw_circle(Vector2(x, top + 2.0 + float(j) * 3.6), 2.0, style.iron.lightened(0.1 * (j % 2)))
				canvas.draw_rect(Rect2(Vector2(x - 3.5, top + 18.0), Vector2(7, 4)), style.iron.darkened(0.2))
		&"vines":
			for k in 4:
				var x := foot.x - 18.0 + float(k) * 11.0 + float((h >> (k * 3)) & 3)
				var len := 8.0 + float((h >> (k * 2 + 5)) & 7) * 1.6
				canvas.draw_line(Vector2(x, top - 2), Vector2(x + 1, top + len), p.color, 2.0)
				canvas.draw_circle(Vector2(x + 2, top + len * 0.6), 2.2, p.color2)
				canvas.draw_circle(Vector2(x - 1, top + len), 2.0, p.color2)
		&"cobweb":
			var o := Vector2(foot.x - 30.0, top)
			for d in [Vector2(20, 0), Vector2(15, 12), Vector2(6, 19)]:
				canvas.draw_line(o, o + d, p.color, 1.0)
			canvas.draw_polyline(PackedVector2Array([o + Vector2(10, 0), o + Vector2(8, 6), o + Vector2(3, 10)]), p.color, 1.0)
			canvas.draw_polyline(PackedVector2Array([o + Vector2(16, 0), o + Vector2(12, 9), o + Vector2(5, 15)]), p.color, 1.0)


func _flicker(tick: int, h: int) -> float:
	var phase := float(h % 628) / 100.0
	return 0.5 * sin(float(tick) * 0.31 + phase) + 0.5 * sin(float(tick) * 0.17 + phase * 2.0)


# ---- light ----

## The pools of light the torches and lanterns throw on the floor: soft, low
## and faceted, never dark enough to hide a fighter or a move's telegraph.
func draw_lights(canvas: CanvasItem, tick: int, screen: Rect2) -> void:
	for light in lights:
		var p: DungeonProp = light.prop
		var c := at(Vector2(light.pos))
		if not screen.grow(p.light_radius).has_point(c):
			continue
		var f := _flicker(tick, light.h)
		for k in GLOW_RINGS:
			var r := p.light_radius * (1.0 - 0.28 * k) * (1.0 + 0.04 * f)
			canvas.draw_colored_polygon(_ring_even(c, r, r * ArenaView.Y_SCALE), p.light)


func _ring_even(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	if _ring_unit.is_empty():
		for k in 14:
			var a := TAU * float(k) / 14.0
			_ring_unit.append(Vector2(cos(a), sin(a)))
	var pts := PackedVector2Array()
	pts.resize(14)
	for k in 14:
		pts[k] = c + Vector2(_ring_unit[k].x * rx, _ring_unit[k].y * ry)
	return pts
