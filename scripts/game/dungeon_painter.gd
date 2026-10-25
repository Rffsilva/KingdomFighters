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
const LEVER_HEIGHT := 48.0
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
## The sim, for the spikes' timing and the shut doors.
var sim: CombatSim
## The run's rules, for the gates and switches (set after it is built).
var runner: DungeonRunner
var look: DungeonLook
## The theme's set dressing (null when its look has none).
var dressing: Dressing
## Plain floor and walls: no set dressing and no tile outlines, for a co-op
## descent where every millisecond goes to the fight.
var low_detail := false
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
	var void_color: Color = look.void_color if look else style.void_color
	canvas.draw_rect(Rect2(-MARGIN, -MARGIN - 200.0, 1280.0 + 2.0 * MARGIN, 1200.0), void_color)
	var stones := [style.stone_dark, style.stone, style.stone_light]
	if look and look.floor_colors.size() == 3:
		stones = look.floor_colors
	var outline := Color(style.ink, 0.45)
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
			canvas.draw_rect(rect, base)
			if not low_detail:
				canvas.draw_rect(rect, outline, false, 1.5)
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
	_draw_plates(canvas)
	_draw_doors(canvas)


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
		for k in 4:
			var base := rect.position + Vector2(size * (0.2 + 0.2 * k), rect.size.y * 0.55)
			var tip := base - Vector2(0, SPIKE_HEIGHT if up else (6.0 if soon else 0.0))
			canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-7, 0), base + Vector2(7, 0), tip]),
				style.iron.lightened(0.25) if up else style.iron.darkened(0.3))


## Floor plates: a stone slab set in the floor, sunk once stepped on.
func _draw_plates(canvas: CanvasItem) -> void:
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		if f.kind != &"plate":
			continue
		var top := at(Vector2(map.origin_px() + f.tile * map.tile_size))
		if top.x < -MARGIN or top.x > 1280.0 + MARGIN or top.y < -MARGIN or top.y > 720.0 + MARGIN:
			continue
		var size := float(map.tile_size)
		var rect := Rect2(top, Vector2(size, size * ArenaView.Y_SCALE)).grow(-8.0)
		var used: bool = runner != null and runner.switched.get(i, false)
		canvas.draw_rect(rect, Color(style.ink, 0.8))
		canvas.draw_rect(rect.grow(-3.0), style.grace if used else style.grace_dark)
		canvas.draw_rect(rect.grow(-3.0), Color(style.ink, 0.5), false, 2.0)


## Whether `rect` (a shut door) is a gate that hasn't been opened.
func _is_gate(rect: Rect2i) -> bool:
	return runner != null and runner.gates.keys().any(func(g): return not runner.gates[g] and runner.gate_rect(g) == rect)


## Shut doors: iron bars across the doorway. A gate's bars are gold-trimmed
## and thick: it opens with a lever or a plate, not by clearing a room.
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
					rect.position + Vector2(rect.size.x, rect.size.y * along), style.iron, 6.0 if _is_gate(d) else 3.0)
			else:
				canvas.draw_line(rect.position + Vector2(rect.size.x * along, -DOOR_HEIGHT * 0.5),
					rect.position + Vector2(rect.size.x * along, rect.size.y), style.iron, 6.0 if _is_gate(d) else 3.0)
		var gate := _is_gate(d)
		canvas.draw_rect(rect, style.grace_dark if gate else style.health.darkened(0.2), false, 4.0 if gate else 2.0)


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
			&"lever":
				out.append({"y": (foot.y + 10) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_lever(canvas, foot, i)})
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
	var face: Color = look.wall_face if look else style.keep_dark
	var cap: Color = look.wall_top if look else style.keep_stone
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), face)
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), cap)
	if look and look.wall_style == &"fence":
		_draw_bars(canvas, a, c)
		return
	# Brick lines on the face.
	var line := Color(style.ink, 0.55)
	var x := a.x + 40.0
	while x < c.x:
		canvas.draw_line(Vector2(x, c.y), Vector2(x, c.y - WALL_HEIGHT), line, 1.5)
		x += 40.0
	canvas.draw_line(Vector2(a.x, c.y - WALL_HEIGHT * 0.5), Vector2(c.x, c.y - WALL_HEIGHT * 0.5), line, 1.5)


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


func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, style.ink, 2.0)


## A lever: a stone post with a handle that swings over once it is pulled.
func _draw_lever(canvas: CanvasItem, foot: Vector2i, index: int) -> void:
	var a := at(Vector2(foot) + Vector2(-24, -12))
	var c := at(Vector2(foot) + Vector2(24, 12))
	if not _on_screen(a, c):
		return
	var base := Rect2(Vector2(a.x, c.y - 18.0), Vector2(c.x - a.x, 18.0))
	canvas.draw_rect(base, style.stone_light)
	canvas.draw_rect(base, style.ink, false, 2.0)
	var pivot := Vector2((a.x + c.x) / 2.0, c.y - 18.0)
	var pulled: bool = runner != null and runner.switched.get(index, false)
	var tip := pivot + Vector2(24.0 if pulled else -24.0, -LEVER_HEIGHT * 0.8)
	canvas.draw_line(pivot, tip, style.ink, 9.0)
	canvas.draw_line(pivot, tip, style.iron.lightened(0.2), 5.0)
	canvas.draw_circle(tip, 8.0, style.grace if pulled else style.health)
	canvas.draw_circle(tip, 8.0, style.ink, false, 2.0)


## A chest; its owner's slot picks the color of its clasp, and a chest that
## was opened stands with its lid up.
func _draw_chest(canvas: CanvasItem, foot: Vector2i, slot := 0) -> void:
	var a := at(Vector2(foot) + Vector2(-22, -14))
	var c := at(Vector2(foot) + Vector2(22, 14))
	if not _on_screen(a, c):
		return
	var up := Vector2(0, -CHEST_HEIGHT)
	var b := Vector2(c.x, a.y)
	var d := Vector2(a.x, c.y)
	var opened: bool = runner != null and slot < runner.chest_opened.size() and runner.chest_opened[slot]
	var ready: bool = runner != null and runner.chests_ready() and not opened
	if ready:
		# The chest waits: a ring of light on the floor that breathes.
		var pulse := 0.5 + 0.5 * sin(sim.tick * 0.12)
		canvas.draw_set_transform((a + c) / 2.0 + Vector2(0, 8), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 44.0 + 4.0 * pulse, 0.0, TAU, 32, Color(style.grace, 0.35 + 0.35 * pulse), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), style.wood)
	if opened:
		# Open: the dark inside with a glint of gold, the lid propped behind.
		_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), Color(style.ink, 0.95))
		canvas.draw_circle((a + c) / 2.0 + up, 6.0, style.grace)
		var lid_up := Vector2(0, -CHEST_LID * 2.4)
		_poly(canvas, PackedVector2Array([a + up, b + up, b + up + lid_up, a + up + lid_up]), style.wood_dark)
		return
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), style.wood_light)
	var lid := Vector2(0, -CHEST_LID)
	_poly(canvas, PackedVector2Array([d + up, c + up, c + up + lid, d + up + lid]), style.wood_dark)
	canvas.draw_rect(Rect2(Vector2((a.x + c.x) / 2.0 - 4.0, c.y - CHEST_HEIGHT - 2.0), Vector2(8, 10)), style.grace)
