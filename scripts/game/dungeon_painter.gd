extends RefCounted
## Draws a dungeon (DungeonMap) around the fighters: the floor tiles, tinted
## by the kind of room, the spikes and the shut doors, live every frame and
## only on screen (a dungeon is far too big for one texture), and the low
## walls and chests as props drawn in depth order with the fighters. Flat
## shaded, in the ArtStyle's colors. Art only: what is solid is the map.

## How tall a wall stands, in screen pixels. Low on purpose: a fighter walking
## along a wall must never be covered by it.
const WALL_HEIGHT := 22.0
const CHEST_HEIGHT := 26.0
const CHEST_LID := 9.0
const DOOR_HEIGHT := 18.0
const SPIKE_HEIGHT := 22.0
## How much of a room kind's color tints its floor.
const TINT := 0.16
## Extra screen pixels drawn past the edge, so nothing pops in.
const MARGIN := 80.0
const ArenaView := preload("res://scripts/game/arena_view.gd")

var map: DungeonMap
var style: ArtStyle
var view: ArenaView
## The sim, for the spikes' timing and the shut doors.
var sim: CombatSim
var _walls: Array[Rect2i] = []


func _init(dungeon: DungeonMap, art: ArtStyle, arena_view: ArenaView, game_sim: CombatSim) -> void:
	map = dungeon
	style = art
	view = arena_view
	sim = game_sim
	_walls = map.wall_rects()


## Dungeon pixels to screen.
func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p) * CombatSim.UNITS_PER_PX)


## The room kinds' floor tints, from the palette.
func tint_of(kind: StringName) -> Color:
	match kind:
		&"start":
			return style.grace_dark
		&"rest":
			return style.moss
		&"ambush", &"boss":
			return style.health
		&"mini_boss":
			return style.barrier
		&"chest":
			return style.grace
		&"trap":
			return style.dirt
	return style.stone


## The tiles on screen, as a Rect2i of tile coordinates (clamped to the map).
func visible_tiles() -> Rect2i:
	var screen := view.get_viewport_rect().size
	var origin := Vector2(map.origin_px())
	var top_left := _to_dungeon(Vector2(-MARGIN, -MARGIN)) - origin
	var bottom_right := _to_dungeon(screen + Vector2(MARGIN, MARGIN)) - origin
	var t0 := Vector2i((top_left / map.tile_size).floor())
	var t1 := Vector2i((bottom_right / map.tile_size).ceil())
	t0 = t0.clamp(Vector2i.ZERO, map.size)
	t1 = t1.clamp(Vector2i.ZERO, map.size)
	return Rect2i(t0, t1 - t0)


## A screen point to dungeon pixels (the inverse of `at`).
func _to_dungeon(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


## Drawn on the view's canvas before the fighters.
func draw_floor(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(-MARGIN, -MARGIN - 200.0, 1280.0 + 2.0 * MARGIN, 1200.0), style.void_color)
	var stones := [style.stone_dark, style.stone, style.stone_light]
	var outline := Color(style.ink, 0.45)
	var seen := visible_tiles()
	var size := float(map.tile_size)
	for y in range(seen.position.y, seen.end.y):
		for x in range(seen.position.x, seen.end.x):
			var t := Vector2i(x, y)
			if not map.is_floor(t):
				continue
			var kind := map.room_at(t)
			var base: Color = stones[absi(x * 73856093 ^ y * 19349663) % 3]
			if kind >= 0:
				base = base.lerp(tint_of(map.rooms[kind].kind), TINT)
			var top := at(Vector2(map.origin_px() + t * map.tile_size))
			var rect := Rect2(top, Vector2(size, size * ArenaView.Y_SCALE))
			canvas.draw_rect(rect, base)
			canvas.draw_rect(rect, outline, false, 1.5)
	_draw_stairs(canvas)
	_draw_spikes(canvas)
	_draw_doors(canvas)


## The way back up, in the start room.
func _draw_stairs(canvas: CanvasItem) -> void:
	var center := at(Vector2(map.tile_to_px(map.start_tiles[0])))
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 48, Color(style.grace, 0.35), 3.0)
	canvas.draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 48, Color(style.grace, 0.2), 1.5)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_spikes(canvas: CanvasItem) -> void:
	for f in map.features:
		if f.kind != &"spikes":
			continue
		var top := at(Vector2(map.origin_px() + f.tile * map.tile_size))
		if top.x < -MARGIN or top.x > 1280.0 + MARGIN or top.y < -MARGIN or top.y > 720.0 + MARGIN:
			continue
		var size := float(map.tile_size)
		var rect := Rect2(top, Vector2(size, size * ArenaView.Y_SCALE))
		var up := DungeonRunner.spikes_up(f, sim.tick)
		# Warns for a few ticks before the spikes rise.
		var soon := not up and DungeonRunner.spikes_up(f, sim.tick + 20)
		canvas.draw_rect(rect.grow(-6.0), Color(style.ink, 0.7))
		for k in 4:
			var base := rect.position + Vector2(size * (0.2 + 0.2 * k), rect.size.y * 0.55)
			var tip := base - Vector2(0, SPIKE_HEIGHT if up else (6.0 if soon else 0.0))
			canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-7, 0), base + Vector2(7, 0), tip]),
				style.iron.lightened(0.25) if up else style.iron.darkened(0.3))


## Shut doors: iron bars across the doorway.
func _draw_doors(canvas: CanvasItem) -> void:
	for d in sim.doors:
		var a := at(Vector2(d.position))
		var b := at(Vector2(d.end))
		var rect := Rect2(a, b - a)
		canvas.draw_rect(rect, Color(style.ink, 0.8))
		var vertical := rect.size.y > rect.size.x
		var count := int(maxf(rect.size.x, rect.size.y) / 14.0)
		for k in range(1, count):
			var along := float(k) / count
			if vertical:
				canvas.draw_line(rect.position + Vector2(0, rect.size.y * along),
					rect.position + Vector2(rect.size.x, rect.size.y * along), style.iron, 3.0)
			else:
				canvas.draw_line(rect.position + Vector2(rect.size.x * along, -DOOR_HEIGHT * 0.5),
					rect.position + Vector2(rect.size.x * along, rect.size.y), style.iron, 3.0)
		canvas.draw_rect(rect, style.health.darkened(0.2), false, 2.0)


## The walls and the chests, for ArenaView.props.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w in _walls:
		out.append({"y": w.end.y * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_wall(canvas, w)})
	for f in map.features:
		if f.kind == &"chest":
			var tile: Vector2i = f.tile
			var foot := map.tile_to_px(tile)
			out.append({"y": (foot.y + 14) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_chest(canvas, foot)})
	return out


func _on_screen(a: Vector2, b: Vector2) -> bool:
	return b.x > -MARGIN and a.x < 1280.0 + MARGIN and b.y > -MARGIN - 40.0 and a.y < 720.0 + MARGIN + 40.0


func _draw_wall(canvas: CanvasItem, w: Rect2i) -> void:
	var a := at(Vector2(w.position))
	var c := at(Vector2(w.end))
	if not _on_screen(a - Vector2(0, WALL_HEIGHT), c):
		return
	var up := Vector2(0, -WALL_HEIGHT)
	var b := Vector2(c.x, a.y)
	var d := Vector2(a.x, c.y)
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), style.keep_dark)
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), style.keep_stone)
	# Brick lines on the face.
	var line := Color(style.ink, 0.55)
	var x := a.x + 40.0
	while x < c.x:
		canvas.draw_line(Vector2(x, c.y), Vector2(x, c.y - WALL_HEIGHT), line, 1.5)
		x += 40.0
	canvas.draw_line(Vector2(a.x, c.y - WALL_HEIGHT * 0.5), Vector2(c.x, c.y - WALL_HEIGHT * 0.5), line, 1.5)


func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, style.ink, 2.0)


func _draw_chest(canvas: CanvasItem, foot: Vector2i) -> void:
	var a := at(Vector2(foot) + Vector2(-22, -14))
	var c := at(Vector2(foot) + Vector2(22, 14))
	if not _on_screen(a, c):
		return
	var up := Vector2(0, -CHEST_HEIGHT)
	var b := Vector2(c.x, a.y)
	var d := Vector2(a.x, c.y)
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), style.wood)
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), style.wood_light)
	var lid := Vector2(0, -CHEST_LID)
	_poly(canvas, PackedVector2Array([d + up, c + up, c + up + lid, d + up + lid]), style.wood_dark)
	canvas.draw_rect(Rect2(Vector2((a.x + c.x) / 2.0 - 4.0, c.y - CHEST_HEIGHT - 2.0), Vector2(8, 10)), style.grace)
