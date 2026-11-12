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
const KEEP_CLEAR: Array[StringName] = [&"spikes", &"spring"]
const GLOW_RINGS := 3
const MIST_DRIFT := 0.006
## In the open middle of a room, only one floor piece in this many is kept: clutter gathers along the walls.
const OPEN_FLOOR_KEEP := 12
## Along the walls, one tile in this many that would get a piece keeps it (Ricardo,
## 2026-11-06: "the amount of artifacts is a bit high").
const NEAR_WALL_KEEP := 2

var map: DungeonMap
var look: DungeonLook
var style: ArtStyle
var view: ArenaView
var wall_height := 22.0
## Placed wall pieces: {wall (index), pos (sim px, foot of the face), prop, h}.
var wall_items: Array[Dictionary] = []
## Torches knocked by Skills (to-do sweep 2026-11-12, view only): a Special or bigger that lands
## near a wall torch makes its flame duck, lean away and gutter, then rise again; its light dips with it.
## The rung a blow needs (ImpactWeight: 3 Special, 4 Super, 5 big Super).
const GUST_RUNG := 3
## Px from the blow within which a torch feels it, at rung 3; each rung above adds GUST_REACH_STEP.
const GUST_REACH_PX := 200.0
const GUST_REACH_STEP := 60.0
## Ticks a knocked flame takes to stand up again.
const GUST_TICKS := 40
## How far a full gust shrinks the flame (share of its height) and dims its pool of light.
const GUST_DIP := 0.7
const GUST_LIGHT_DIP := 0.45
## Flame tip lean at full gust, in the _flame lean units (1.5 px each).
const GUST_LEAN := 7.0
## The live gusts: {pos (map px), tick, reach}.
var _gusts: Array[Dictionary] = []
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
			rugs.append({"rect": map.rect_to_px(inner), "tiles": inner, "prop": p, "h": _h(r.id, 9, i + 200)})
			break


## The smallest rug worth laying, in tiles.
const RUG_MIN := Vector2i(3, 2)


## Ground depth (2026-11-10): the floor has steps (`level_at(tile)`, the painter's). A rug
## lies on one level: it shrinks to the part of it at its middle tile's level, and is taken
## away when that is too small. A floor decal never lies on a tile beside a step, where it
## would hang over the edge.
func fit_to_levels(level_at: Callable) -> void:
	var kept: Array[Dictionary] = []
	for rug in rugs:
		var fitted := level_rect(rug.tiles, level_at)
		if fitted.size.x < RUG_MIN.x or fitted.size.y < RUG_MIN.y:
			continue
		rug.tiles = fitted
		rug.rect = map.rect_to_px(fitted)
		kept.append(rug)
	rugs = kept
	for y in map.size.y:
		for x in map.size.x:
			var t := Vector2i(x, y)
			if not map.is_floor(t):
				continue
			var here: int = level_at.call(t)
			for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if map.is_floor(t + side) and level_at.call(t + side) != here:
					_skip[t] = true
					break
	_decal.clear()


## The part of `tiles` round its middle that lies at the middle tile's level: rows and
## columns are cut from each side while any of their tiles is at another level.
static func level_rect(tiles: Rect2i, level_at: Callable) -> Rect2i:
	var mid := tiles.position + tiles.size / 2
	var level: int = level_at.call(mid)
	var flat := func(r: Rect2i) -> bool:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if level_at.call(Vector2i(x, y)) != level:
					return false
		return true
	var out := tiles
	while out.size.x > 0 and out.size.y > 0:
		if not flat.call(Rect2i(out.position, Vector2i(1, out.size.y))):
			out = out.grow_individual(-1, 0, 0, 0)
		elif not flat.call(Rect2i(out.end.x - 1, out.position.y, 1, out.size.y)):
			out = out.grow_individual(0, 0, -1, 0)
		elif not flat.call(Rect2i(out.position, Vector2i(out.size.x, 1))):
			out = out.grow_individual(0, -1, 0, 0)
		elif not flat.call(Rect2i(out.position.x, out.end.y - 1, out.size.x, 1)):
			out = out.grow_individual(0, 0, 0, -1)
		else:
			break
	return out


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
	# Clutter gathers along the walls and in corners (art revamp, 2026-11-05): in the open
	# middle of a room only one tile in OPEN_FLOOR_KEEP that would get a piece keeps it.
	var keep := NEAR_WALL_KEEP if _near_wall(t) else OPEN_FLOOR_KEEP
	if _h(t.x, t.y, 977) % keep != 0:
		return -1
	var kind := room_kind(t)
	for k in _floor.size():
		var p := _floor[k]
		if not _allowed(p, kind) or _h(t.x, t.y, _floor_index[k]) % p.every != 0:
			continue
		_decal_h[i] = _h(t.x, t.y, _floor_index[k] + 300)
		return k
	return -1


func _near_wall(t: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if not map.is_floor(t + Vector2i(dx, dy)):
				return true
	return false


func _floor_piece(canvas: CanvasItem, p: DungeonProp, c: Vector2, size: float, h: int, tick: int) -> void:
	var ys := ArenaView.Y_SCALE
	match p.kind:
		&"grave":
			canvas.draw_colored_polygon(_ring(c + Vector2(0, 4), 11.0, 11.0 * ys, h, 8), p.color)
			TerrainArt.draw_prop(canvas, "prop_headstone", c + Vector2(0, -1), p.color2)
		&"bones":
			TerrainArt.draw_prop(canvas, "prop_bone_pile" if h % 3 == 0 else "prop_bones", c, p.color)
		&"bone_pile":
			TerrainArt.draw_prop(canvas, "prop_bone_pile", c, p.color)
		&"rubble":
			TerrainArt.draw_prop(canvas, "prop_rubble", c, p.color)
		&"puddle":
			TerrainArt.draw_prop(canvas, "prop_puddle", c, p.color, Vector2.ONE * (size * 0.3 / 12.0))
		&"blood":
			TerrainArt.draw_prop(canvas, "prop_blood", c, p.color, Vector2.ONE * (size * 0.26 / 10.0))
		&"crack":
			TerrainArt.draw_prop(canvas, "prop_crack", c, p.color, Vector2.ONE * (size * 0.8 / 34.0))
		&"moss":
			TerrainArt.draw_prop(canvas, "prop_moss", c, p.color)
		&"coffin":
			TerrainArt.draw_prop(canvas, "prop_coffin", c, p.color)
		&"candles":
			for k in 3:
				var o := Vector2(float(k - 1) * 8.0, float(k % 2) * 4.0 - 2.0)
				var f := sin(float(tick) * 0.3 + float(k) * 2.0 + float(h % 7))
				TerrainArt.draw_prop(canvas, "prop_candle", c + o + Vector2(0, 2), p.color)
				canvas.draw_colored_polygon(_flame(c + o + Vector2(0, -6), 6.0 + f, 2.2, f), p.color2)
		&"flowers":
			TerrainArt.draw_prop(canvas, "prop_flowers", c + Vector2(-6, 2), p.color)
			TerrainArt.draw_prop(canvas, "prop_flowers", c + Vector2(6, -3), p.color2)
		&"weeds":
			TerrainArt.draw_prop(canvas, "prop_weeds", c + Vector2(-6, 2), p.color)
			TerrainArt.draw_prop(canvas, "prop_weeds", c + Vector2(6, -3), p.color2)
		&"mushrooms":
			TerrainArt.draw_prop(canvas, "prop_mushrooms", c + Vector2(0, 2), p.color)
		&"mist":
			var drift := Vector2(sin(float(tick) * MIST_DRIFT + float(h % 13)) * 14.0, 0.0)
			TerrainArt.draw_prop(canvas, "prop_mist", c + drift, p.color, Vector2.ONE * (size / 32.0))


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
		_wall_piece(canvas, item.prop, foot, item.h, tick, Vector2(item.pos))


func _wall_piece(canvas: CanvasItem, p: DungeonProp, foot: Vector2, h: int, tick: int, pos_px := Vector2.ZERO) -> void:
	var top := foot.y - wall_height
	var ink := Color(style.ink, 0.7)
	match p.kind:
		&"torch":
			var f := _flicker(tick, h)
			var g := gust_at(pos_px, tick)
			var tall := 1.0 - GUST_DIP * g.x
			var lean := f + GUST_LEAN * g.y
			TerrainArt.draw_prop(canvas, "prop_torch", foot + Vector2(0, -17), Color.WHITE, Vector2.ONE, false)
			canvas.draw_colored_polygon(_flame(foot + Vector2(0, -17), (20.0 + 5.0 * f) * tall, 6.5, lean), p.color)
			canvas.draw_colored_polygon(_flame(foot + Vector2(0, -17), (12.0 + 4.0 * f) * tall, 3.4, lean), p.color2)
		&"lantern":
			var f := _flicker(tick, h)
			canvas.draw_line(foot + Vector2(0, -wall_height - 6), foot + Vector2(0, -wall_height - 16), style.iron, 1.5)
			var glass := Rect2(foot + Vector2(-5, -wall_height - 16), Vector2(10, 12))
			canvas.draw_rect(glass, Color(p.color2, 0.85 + 0.1 * f))
			TerrainArt.draw_prop(canvas, "prop_lantern", glass.get_center(), Color.WHITE, Vector2.ONE, false)
		&"banner":
			var w := 8.0
			canvas.draw_line(foot + Vector2(-w - 2, top + 1), foot + Vector2(w + 2, top + 1), style.iron, 3.0)
			var cloth := PackedVector2Array([foot + Vector2(-w, top + 1), foot + Vector2(w, top + 1),
				foot + Vector2(w, top + 22), foot + Vector2(0, top + 17), foot + Vector2(-w, top + 22)])
			TerrainArt.fill(canvas, cloth, "prop_cloth", p.color)
			cloth.append(cloth[0])
			canvas.draw_polyline(cloth, style.ink, 1.0)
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
			# A carved plaque with a raised glyph (skull, rune or ringed cross).
			var box := Rect2(foot + Vector2(-8, top + 4), Vector2(16, 14))
			canvas.draw_texture_rect(TerrainArt.texture("prop_carving_%d" % (h % 3)), box, false, TerrainArt.tint(p.color))
			canvas.draw_rect(box, ink, false, 1.5)
		&"crack":
			var x := foot.x + float(h % 17) - 8.0
			TerrainArt.draw_prop(canvas, "prop_wall_crack", Vector2(x, top), p.color, Vector2(1.0, wall_height / 22.0))
		&"chains":
			for k in 2:
				TerrainArt.draw_prop(canvas, "prop_chain", Vector2(foot.x + float(k) * 14.0 - 7.0, top + 3.0),
					style.iron.lightened(0.1))
		&"vines":
			TerrainArt.draw_prop(canvas, "prop_vines_%d" % (h % 2), Vector2(foot.x - 22.0, top - 2.0), p.color2)
		&"cobweb":
			TerrainArt.draw_prop(canvas, "prop_cobweb", Vector2(foot.x - 30.0, top), p.color)


## A blow of `rung` landed at `pos_px` (map px) on `tick`: torches near it are knocked.
func gust(pos_px: Vector2, rung: int, tick: int) -> void:
	if rung < GUST_RUNG:
		return
	_gusts = _gusts.filter(func(g): return tick - int(g.tick) < GUST_TICKS)
	_gusts.append({"pos": pos_px, "tick": tick, "reach": GUST_REACH_PX + GUST_REACH_STEP * float(rung - GUST_RUNG)})


## How hard the gusts knock a flame at `at_px` now: x is the dip (0 to 1), y the lean (-1 to 1, away from the blow).
func gust_at(at_px: Vector2, tick: int) -> Vector2:
	var out := Vector2.ZERO
	for g in _gusts:
		var age := tick - int(g.tick)
		if age < 0 or age >= GUST_TICKS:
			continue
		var d: float = at_px.distance_to(g.pos)
		if d > g.reach:
			continue
		var k := (1.0 - d / float(g.reach)) * (1.0 - float(age) / GUST_TICKS)
		if k > out.x:
			out = Vector2(k, signf(at_px.x - g.pos.x) * k)
	return out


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
		var dim := 1.0 - GUST_LIGHT_DIP * gust_at(Vector2(light.pos - Vector2i(0, 44)), tick).x
		for k in GLOW_RINGS:
			var r := p.light_radius * (1.0 - 0.28 * k) * (1.0 + 0.04 * f) * dim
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
