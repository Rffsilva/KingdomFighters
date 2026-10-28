extends RefCounted
## Draws a dungeon (DungeonMap) around the fighters: the floor tiles, tinted
## by the kind of room and the spikes, live every frame and
## only on screen (a dungeon is far too big for one texture), and the low
## walls and chests as props drawn in depth order with the fighters. Flat
## shaded, in the ArtStyle's colors. Art only: what is solid is the map.

## How tall a wall stands, in screen pixels. Low on purpose: a fighter walking
## along a wall must never be covered by it.
const WALL_HEIGHT := 22.0
const SPIKE_HEIGHT := 22.0
## How much of a room kind's color tints its floor.
const TINT := 0.16
## Extra screen pixels drawn past the edge, so nothing pops in.
const MARGIN := 80.0
const ArenaView := preload("res://scripts/game/arena_view.gd")
## What each theme looks like (art/style/dungeon_looks.tres); a theme with
## none is drawn in the ArtStyle's keep stones.
const LOOKS: DungeonLooks = preload("res://art/style/dungeon_looks.tres")
const Dressing := preload("res://scripts/game/dungeon_dressing.gd")

var map: DungeonMap
var style: ArtStyle
var view: ArenaView
## The sim, for the spikes' timing.
var sim: CombatSim
## The run's rules, for the chests (set after it is built).
var runner: DungeonRunner
var look: DungeonLook
## The theme's set dressing (null when its look has none).
var dressing: Dressing
## Plain floor and walls: no set dressing and no tile outlines, for a co-op
## descent where every millisecond goes to the fight.
var low_detail := false
## An Online party: each seat's chest wears its player's color.
var party := false
## This player's seat in the party (-1 when alone): their chest gets an arrow.
var own_seat := -1
var _walls: Array[Rect2i] = []
var _tile_colors := PackedColorArray()


func _init(dungeon: DungeonMap, art: ArtStyle, arena_view: ArenaView, game_sim: CombatSim,
		theme_id := &"", low := false) -> void:
	low_detail = low
	map = dungeon
	look = LOOKS.look_of(theme_id)
	style = art
	view = arena_view
	sim = game_sim
	_walls = map.wall_rects()
	if look and not look.props.is_empty() and not low_detail:
		dressing = Dressing.new(map, look, style, view, _walls, WALL_HEIGHT)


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
	var screen := ArenaView.screen_rect(view).size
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
	var void_color: Color = look.void_color if look else style.void_color
	canvas.draw_rect(Rect2(-MARGIN, -MARGIN - 200.0, 1280.0 + 2.0 * MARGIN, 1200.0), void_color)
	var stones := [style.stone_dark, style.stone, style.stone_light]
	if look and look.floor_colors.size() == 3:
		stones = look.floor_colors
	var seen := visible_tiles()
	var size := float(map.tile_size)
	for y in range(seen.position.y, seen.end.y):
		for x in range(seen.position.x, seen.end.x):
			var t := Vector2i(x, y)
			if not map.is_floor(t):
				continue
			var base := _tile_color(t, stones)
			var top := at(Vector2(map.origin_px() + t * map.tile_size))
			var rect := Rect2(top, Vector2(size, size * ArenaView.Y_SCALE))
			TerrainArt.draw_floor(canvas, rect, t.x * 7 + t.y * 3 + (t.x * t.y) % 5, base)
	if dressing:
		var screen := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)).grow(MARGIN)
		dressing.draw_rugs(canvas, screen)
		for y in range(seen.position.y, seen.end.y):
			for x in range(seen.position.x, seen.end.x):
				var t := Vector2i(x, y)
				if map.is_floor(t):
					dressing.draw_floor_tile(canvas, t, at(Vector2(map.origin_px() + t * map.tile_size)), size, sim.tick)
		dressing.draw_lights(canvas, sim.tick, screen)
	_draw_stairs(canvas)
	_draw_spikes(canvas)


## A floor tile's color (its stone, tinted by its room): found once.
func _tile_color(t: Vector2i, stones: Array) -> Color:
	if _tile_colors.is_empty():
		_tile_colors.resize(map.size.x * map.size.y)
		_tile_colors.fill(Color(0, 0, 0, 0))
	var i := t.y * map.size.x + t.x
	if _tile_colors[i].a == 0.0:
		var kind := map.room_at(t)
		var base: Color = stones[absi(t.x * 73856093 ^ t.y * 19349663) % 3]
		if kind >= 0:
			base = base.lerp(tint_of(map.rooms[kind].kind), TINT)
		_tile_colors[i] = base
	return _tile_colors[i]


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
		var lift := SPIKE_HEIGHT if up else (6.0 if soon else 0.0)
		for k in 4:
			var base := rect.position + Vector2(size * (0.2 + 0.2 * k), rect.size.y * 0.55)
			# The spike model is 24 tall; it grows from its collar.
			TerrainArt.draw_prop(canvas, "prop_spike", base, style.iron.lightened(0.25) if up else style.iron.darkened(0.3),
				Vector2(1.0, maxf(lift, 3.0) / 24.0))


## The walls and the chests, for ArenaView.props.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wi in _walls.size():
		var w := _walls[wi]
		out.append({"y": w.end.y * CombatSim.UNITS_PER_PX, "draw": func(canvas):
			_draw_wall(canvas, w)
			if dressing:
				dressing.draw_wall(canvas, wi, sim.tick)})
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		var foot := map.tile_to_px(f.tile) if f.has("tile") else Vector2i.ZERO
		match f.kind:
			&"chest":
				var slot: int = f.slot
				out.append({"y": (foot.y + 14) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_chest(canvas, foot, slot)})
	return out


func _on_screen(a: Vector2, b: Vector2) -> bool:
	return b.x > -MARGIN and a.x < 1280.0 + MARGIN and b.y > -MARGIN - 40.0 and a.y < 720.0 + MARGIN + 40.0


func _draw_wall(canvas: CanvasItem, w: Rect2i) -> void:
	var a := at(Vector2(w.position))
	var c := at(Vector2(w.end))
	if not _on_screen(a - Vector2(0, WALL_HEIGHT), c):
		return
	var face: Color = look.wall_face if look else style.keep_dark
	var cap: Color = look.wall_top if look else style.keep_stone
	var face_rect := Rect2(a.x, c.y - WALL_HEIGHT, c.x - a.x, WALL_HEIGHT)
	var top_rect := Rect2(a.x, a.y - WALL_HEIGHT, c.x - a.x, c.y - a.y)
	TerrainArt.draw_face(canvas, face_rect, w.position.x / map.tile_size + w.position.y / map.tile_size, face)
	var size := float(map.tile_size)
	TerrainArt.draw_caps(canvas, top_rect, cap, Vector2(size, size * ArenaView.Y_SCALE),
		w.position.x / map.tile_size * 7 + w.position.y / map.tile_size * 3)
	canvas.draw_rect(face_rect, Color(style.ink, 0.8), false, 2.0)
	canvas.draw_rect(top_rect, Color(style.ink, 0.8), false, 2.0)
	if look and look.wall_style == &"fence":
		_draw_bars(canvas, a, c)


## A wall as an iron fence: bars along its face with pointed tips.
func _draw_bars(canvas: CanvasItem, a: Vector2, c: Vector2) -> void:
	var tall := c.y - a.y > c.x - a.x
	var x := a.x + 8.0
	while x < c.x:
		var base := Vector2(x, c.y)
		canvas.draw_line(base, base - Vector2(0, WALL_HEIGHT + 4.0), look.wall_line, 2.0)
		canvas.draw_colored_polygon(PackedVector2Array([base - Vector2(3, WALL_HEIGHT + 4.0),
			base - Vector2(-3, WALL_HEIGHT + 4.0), base - Vector2(0, WALL_HEIGHT + 10.0)]), look.wall_line)
		x += 11.0 if not tall else 1000.0
	if tall:
		canvas.draw_line(Vector2(a.x + (c.x - a.x) * 0.5, c.y), Vector2(a.x + (c.x - a.x) * 0.5, a.y - WALL_HEIGHT),
			look.wall_line, 2.0)


## A chest, a low-poly sprite; a chest that was opened stands with its lid up.
func _draw_chest(canvas: CanvasItem, foot: Vector2i, slot := 0) -> void:
	var a := at(Vector2(foot) + Vector2(-22, -14))
	var c := at(Vector2(foot) + Vector2(22, 14))
	if not _on_screen(a, c):
		return
	var opened: bool = runner != null and slot < runner.chest_opened.size() and runner.chest_opened[slot]
	var ready: bool = runner != null and runner.chests_ready() and not opened
	if ready:
		# The chest waits: a ring of light on the floor that breathes.
		var pulse := 0.5 + 0.5 * sin(sim.tick * 0.12)
		canvas.draw_set_transform((a + c) / 2.0 + Vector2(0, 8), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 44.0 + 4.0 * pulse, 0.0, TAU, 32, Color(style.grace, 0.35 + 0.35 * pulse), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	var tint := Color.WHITE
	if party:
		# Each seat's chest wears its player's color.
		var seat_color := DungeonMinimap.mate_color(style, slot)
		tint = Color.WHITE.lerp(seat_color, 0.55)
		canvas.draw_set_transform((a + c) / 2.0 + Vector2(0, 8), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 24, Color(seat_color, 0.8), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	TerrainArt.draw_chest(canvas, (a + c) / 2.0, opened, tint)
	if party and slot == own_seat and not opened:
		# Yours: a bobbing arrow in your color over the lid.
		var top := (a + c) / 2.0 - Vector2(0, 54.0 + 5.0 * sin(sim.tick * 0.12))
		var tri := PackedVector2Array([top + Vector2(-9, -12), top + Vector2(9, -12), top])
		canvas.draw_colored_polygon(tri, DungeonMinimap.mate_color(style, slot))
		canvas.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), style.ink, 2.0)
