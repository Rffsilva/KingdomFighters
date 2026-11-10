extends RefCounted
## Draws a dungeon (DungeonMap) around the fighters: the floor tiles, tinted
## by the kind of room and the spikes, live every frame and
## only on screen (a dungeon is far too big for one texture), and the low
## walls and chests as props drawn in depth order with the fighters. Flat
## shaded, in the ArtStyle's colors. Art only: what is solid is the map.

## How tall a wall stands, in screen pixels (art revamp 2026-11-05: 22 before,
## too flat to read as a wall). A wall a fighter stands behind is drawn
## see-through (WALL_SEE_THROUGH), so it never hides who is behind it.
const WALL_HEIGHT := 64.0
const WALL_SEE_THROUGH := 0.4
## The walls' cast shadows on the floor: how dark, in how many soft layers.
const WALL_CAST_ALPHA := 0.6
const WALL_CAST_LAYERS := 3
## Floor shading (art only): the share of a tile darkened next to a wall on
## each side and how dark (light comes from the top left, so walls to the north
## and west throw the longer shadows), the large-scale light and dark patches
## across the floor, and the screen's edges falling into the dark.
const SHADE_BANDS := {Vector2i(0, -1): Vector2(0.8, 0.75), Vector2i(-1, 0): Vector2(0.55, 0.6),
	Vector2i(1, 0): Vector2(0.3, 0.35), Vector2i(0, 1): Vector2(0.25, 0.3)}
const PATCH_STRENGTH := 0.09
## How far the wall tops sink toward the theme's void color.
## How dark a wall's face gets at its foot (a gradient from its top).
const FACE_FOOT_DARK := 0.55
## The lit rim inside a wall top's edge: how much lighter than the cap, and its alpha.
const CAP_RIM_LIGHT := 0.35
const CAP_RIM_ALPHA := 0.5
const CAP_DARK := 0.62
const EDGE_DARK := 0.3
const EDGE_INNER := 340.0
const EDGE_OUTER := 720.0
const SPIKE_HEIGHT := 22.0
## How much of a room kind's color tints its floor.
const TINT := 0.16
## The exit gate's height in screen pixels (the pillar model's), and how long its portcullis
## takes to rise once the dungeon is cleared (ticks).
const GATE_HEIGHT := 180.0
const OPEN_TICKS := 90
## Ground depth (2026-11-10): a room's floor is not one flat sheet. Rooms at least
## STEP_MIN_ROOM tiles across sink or raise the middle of their floor (STEP_INSET
## tiles in from the walls, so doors and the walk along the walls stay level) by a
## step of STEP_HEIGHT screen pixels; the biggest get a second step STEP_INSET_2
## further in. Seen at the camera's angle: the far edge of a sunken floor and the
## near edge of a raised one show a riser (`Depth.ledge`), the others a lit lip.
## Lower floors are a little darker, raised ones lighter (STEP_TINT a level).
## View only: the sim's floor is flat and nobody's feet move.
const STEP_HEIGHT := 12.0
const STEP_INSET := 2
const STEP_INSET_2 := 2
const STEP_MIN_ROOM := 7
const STEP_MIN_ROOM_2 := 11
const STEP_TINT := 0.11
const STEP_FACE_DARK := 0.22
## What each kind of room does with its floor: -1 sinks it, 1 raises it, 0 picks
## by the room's place (STEP_PICKS). Trap rooms stay flat: spikes need a level floor.
## What a room of any other kind does, picked by its place: most sink or rise, one in five stays flat.
const STEP_PICKS := [-1, 1, -1, 1, 0]
const STEP_BY_KIND := {&"start": 1, &"chest": 1, &"mini_boss": -1, &"rest": -1, &"trap": 2}
## The plinth at a wall's foot: a base course that stands out from the face
## (its height on screen and how much of that is its lit top).
const PLINTH_HEIGHT := 9.0
const PLINTH_TOP := 3.0
const PLINTH_LIGHT := 0.16
const PLINTH_DARK := 0.2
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
## Each tile's floor level (0 the corridors' and a room's rim), 8 added so a byte holds it.
var _levels := PackedByteArray()
## The sim tick the exit gate was first seen open (-1 while shut), for its opening animation.
var _open_since := -1


func _init(dungeon: DungeonMap, art: ArtStyle, arena_view: ArenaView, game_sim: CombatSim,
		theme_id := &"", low := false) -> void:
	low_detail = low
	map = dungeon
	look = LOOKS.look_of(theme_id)
	style = art
	view = arena_view
	sim = game_sim
	_walls = map.wall_rects()
	_build_levels()
	if look and not look.props.is_empty() and not low_detail:
		dressing = Dressing.new(map, look, style, view, _walls, WALL_HEIGHT)
		dressing.fit_to_levels(level_at)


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
			if not low_detail:
				base = base.lerp(style.ink, dark_at(rect.get_center()))
			TerrainArt.draw_floor(canvas, rect, t.x * 7 + t.y * 3 + (t.x * t.y) % 5, base, Vector2.ONE,
					look.floor_style if look else &"")
	if not low_detail:
		_draw_steps(canvas, seen, size, stones)
		_draw_wall_shade(canvas, seen, size)
		_draw_wall_casts(canvas)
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
		# Big soft patches of lighter and darker stone across the floor, so it doesn't read as a grid.
		var patch := sin(t.x * 0.37 + t.y * 0.21) * 0.6 + sin(t.x * 0.13 - t.y * 0.29 + 1.7) * 0.4
		base = base.lightened(patch * PATCH_STRENGTH) if patch > 0.0 else base.darkened(-patch * PATCH_STRENGTH)
		var lvl := level_at(t)
		base = base.lightened(lvl * STEP_TINT) if lvl > 0 else base.darkened(-lvl * STEP_TINT)
		_tile_colors[i] = base
	return _tile_colors[i]


## The floor levels of every room (see STEP_HEIGHT), from the map alone, so every
## player of a party sees the same steps.
func _build_levels() -> void:
	_levels.resize(map.size.x * map.size.y)
	_levels.fill(8)
	if low_detail:
		return
	for room in map.rooms:
		var r: Rect2i = room.rect
		if mini(r.size.x, r.size.y) < STEP_MIN_ROOM:
			continue
		var way: int = STEP_BY_KIND.get(room.kind, 0)
		if way == 2:
			continue
		if way == 0:
			way = STEP_PICKS[absi(r.position.x * 73856093 ^ r.position.y * 19349663 ^ map.seed_value * 83492791) % STEP_PICKS.size()]
		if way == 0:
			continue
		var inner := r.grow(-STEP_INSET)
		_raise(inner, way)
		if mini(r.size.x, r.size.y) >= STEP_MIN_ROOM_2:
			_raise(inner.grow(-STEP_INSET_2), way)


func _raise(r: Rect2i, by: int) -> void:
	if r.size.x < 2 or r.size.y < 2:
		return
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if map.is_floor(Vector2i(x, y)):
				_levels[y * map.size.x + x] += by


## A tile's floor level: 0 the corridors and a room's rim, below 0 sunken, above 0 raised.
func level_at(t: Vector2i) -> int:
	if t.x < 0 or t.y < 0 or t.x >= map.size.x or t.y >= map.size.y:
		return 0
	return _levels[t.y * map.size.x + t.x] - 8


## The steps between floor levels on screen (`Depth.steps`).
func _draw_steps(canvas: CanvasItem, seen: Rect2i, size: float, stones: Array) -> void:
	Depth.steps(canvas, style, seen, Vector2(size, size * ArenaView.Y_SCALE),
		func(t: Vector2i) -> Vector2: return at(Vector2(map.origin_px() + t * map.tile_size)),
		func(t: Vector2i) -> int: return level_at(t) if map.is_floor(t) else Depth.NO_FLOOR, STEP_HEIGHT,
		func(t: Vector2i) -> Color:
			return _tile_color(t, stones).darkened(STEP_FACE_DARK).lerp(style.ink, dark_at(at(Vector2(map.origin_px() + t * map.tile_size)))))


## How far a screen point has fallen into the dark at the screen's edges: 0 near
## the middle (where the player is) to EDGE_DARK at the corners. Fighters are
## never darkened, only the floor and walls.
func dark_at(p: Vector2) -> float:
	var d := (p - Vector2(640.0, 360.0)) * Vector2(1.0, 1.4)
	var k := clampf((d.length() - EDGE_INNER) / (EDGE_OUTER - EDGE_INNER), 0.0, 1.0)
	return EDGE_DARK * k * k * (3.0 - 2.0 * k)


## The shadow the walls throw on the floor tiles next to them: a band along the
## tile's side that fades from dark at the wall to nothing.
func _draw_wall_shade(canvas: CanvasItem, seen: Rect2i, size: float) -> void:
	var dark := Color(style.ink, 0.0)
	for y in range(seen.position.y, seen.end.y):
		for x in range(seen.position.x, seen.end.x):
			var t := Vector2i(x, y)
			if not map.is_floor(t):
				continue
			var top := at(Vector2(map.origin_px() + t * map.tile_size))
			var w := size
			var h := size * ArenaView.Y_SCALE
			for side in SHADE_BANDS:
				if map.is_floor(t + side):
					continue
				var band: Vector2 = SHADE_BANDS[side]
				var pts: PackedVector2Array
				match side:
					Vector2i(0, -1):
						pts = PackedVector2Array([top, top + Vector2(w, 0), top + Vector2(w, h * band.x), top + Vector2(0, h * band.x)])
					Vector2i(0, 1):
						pts = PackedVector2Array([top + Vector2(0, h), top + Vector2(w, h), top + Vector2(w, h * (1.0 - band.x)), top + Vector2(0, h * (1.0 - band.x))])
					Vector2i(-1, 0):
						pts = PackedVector2Array([top, top + Vector2(0, h), top + Vector2(w * band.x, h), top + Vector2(w * band.x, 0)])
					_:
						pts = PackedVector2Array([top + Vector2(w, 0), top + Vector2(w, h), top + Vector2(w * (1.0 - band.x), h), top + Vector2(w * (1.0 - band.x), 0)])
				var strong := Color(style.ink, band.y)
				canvas.draw_polygon(pts, PackedColorArray([strong, strong, dark, dark]))


## The shadows the walls cast on the floor along the world's one light (depth
## pass 2026-11-07, `Depth.swept`): soft, in a few layers.
func _draw_wall_casts(canvas: CanvasItem) -> void:
	var reach := style.shadow_dir * WALL_HEIGHT
	for w in _walls:
		var a := at(Vector2(w.position))
		var c := at(Vector2(w.end))
		if not _on_screen(a, c + reach):
			continue
		var corners := [a, Vector2(c.x, a.y), c, Vector2(a.x, c.y)]
		for k in WALL_CAST_LAYERS:
			canvas.draw_colored_polygon(Depth.swept(corners, reach * (0.7 + 0.3 * k / maxf(WALL_CAST_LAYERS - 1, 1))),
				Color(style.ink, WALL_CAST_ALPHA / WALL_CAST_LAYERS))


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


## The walls and the exit gate, for ArenaView.props.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wi in _walls.size():
		var w := _walls[wi]
		out.append({"y": w.end.y * CombatSim.UNITS_PER_PX, "draw": func(canvas):
			_draw_wall(canvas, w)
			if dressing:
				dressing.draw_wall(canvas, wi, sim.tick)})
	var feet: Array[Vector2i] = []
	for i in map.features.size():
		var f: Dictionary = map.features[i]
		var foot := map.tile_to_px(f.tile) if f.has("tile") else Vector2i.ZERO
		match f.kind:
			&"chest":
				# The seats' spots (one per player) stand along one giant gate.
				var slot: int = f.slot
				feet.append(foot)
				out.append({"y": (foot.y + 14) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_gate_spot(canvas, foot, slot)})
	if not feet.is_empty():
		var low := feet[0]
		var high := feet[0]
		for foot in feet:
			low = Vector2i(mini(low.x, foot.x), mini(low.y, foot.y))
			high = Vector2i(maxi(high.x, foot.x), maxi(high.y, foot.y))
		out.append({"y": (low.y - 40) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_gate(canvas, low, high)})
	return out


## The scene's lights for SceneLight: every torch and lantern of the dressing on screen.
func light_sources() -> Array:
	var out := []
	if dressing == null:
		return out
	var screen := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	for light in dressing.lights:
		var p: DungeonProp = light.prop
		var c := at(Vector2(light.pos))
		var reach := p.light_radius * SceneLight.SOURCE_REACH
		if screen.grow(reach).has_point(c):
			out.append({"pos": c, "radius": p.light_radius, "color": Color(p.light, 1.0), "h": light.h})
	return out


## Where no light reaches, for SceneLight: the tops of the walls on screen (the rock between rooms).
func light_occluders() -> Array:
	var out := []
	for w in _walls:
		var a := at(Vector2(w.position))
		var c := at(Vector2(w.end))
		if _on_screen(a - Vector2(0, WALL_HEIGHT), c):
			out.append(Rect2(a.x, a.y - WALL_HEIGHT, c.x - a.x, c.y - a.y))
	return out


## The scene's light with nothing lit (the theme's, or a cold default).
func ambient() -> Color:
	return look.ambient if look else DungeonLook.new().ambient


func _on_screen(a: Vector2, b: Vector2) -> bool:
	return b.x > -MARGIN and a.x < 1280.0 + MARGIN and b.y > -MARGIN - 40.0 and a.y < 720.0 + MARGIN + 40.0


## The fence's bars: gap, width, tip height, how much darker than the theme's line, and the lit edge.
const BARS_GAP := 18.0
const BARS_WIDTH := 2.5
const BARS_TIP := 6.0
const BARS_IRON_DARK := 0.55
const BARS_LIT_ALPHA := 0.55


func _draw_wall(canvas: CanvasItem, w: Rect2i) -> void:
	var a := at(Vector2(w.position))
	var c := at(Vector2(w.end))
	if not _on_screen(a - Vector2(0, WALL_HEIGHT), c):
		return
	var face: Color = look.wall_face if look else style.keep_dark
	var cap: Color = look.wall_top if look else style.keep_stone
	if not low_detail:
		var shade := dark_at((a + c) / 2.0)
		face = face.lerp(style.ink, shade)
		# The wall's top is the mass of rock between rooms: darker than the floor, so the rooms read as rooms.
		cap = cap.lerp(look.void_color if look else style.void_color, CAP_DARK).lerp(style.ink, shade)
		if _hides_a_fighter(Rect2(a.x, a.y - WALL_HEIGHT, c.x - a.x, c.y - a.y + WALL_HEIGHT)):
			face.a = WALL_SEE_THROUGH
			cap.a = WALL_SEE_THROUGH
	var face_rect := Rect2(a.x, c.y - WALL_HEIGHT, c.x - a.x, WALL_HEIGHT)
	var top_rect := Rect2(a.x, a.y - WALL_HEIGHT, c.x - a.x, c.y - a.y)
	TerrainArt.draw_face(canvas, face_rect, w.position.x / map.tile_size + w.position.y / map.tile_size, face)
	if not low_detail:
		# Light falls from above: the face darkens toward the floor (art revamp
		# 2026-11-06, for depth), and the cap's near edge catches the light.
		var lit := Color(style.ink, 0.0)
		var foot := Color(style.ink, FACE_FOOT_DARK * face.a)
		canvas.draw_polygon(PackedVector2Array([face_rect.position, face_rect.position + Vector2(face_rect.size.x, 0),
			face_rect.end, face_rect.end - Vector2(face_rect.size.x, 0)]), PackedColorArray([lit, lit, foot, foot]))
		_draw_plinth(canvas, face_rect, face)
	var size := float(map.tile_size)
	TerrainArt.draw_caps(canvas, top_rect, cap, Vector2(size, size * ArenaView.Y_SCALE),
		w.position.x / map.tile_size * 7 + w.position.y / map.tile_size * 3)
	canvas.draw_rect(face_rect, Color(style.ink, 0.8 * face.a), false, 2.0)
	canvas.draw_rect(top_rect, Color(style.ink, 0.8 * face.a), false, 2.0)
	if not low_detail:
		# A thin lit rim inside the cap's edge: the wall top reads as a block, not a hole.
		canvas.draw_rect(top_rect.grow(-2.0), Color(cap.lightened(CAP_RIM_LIGHT), CAP_RIM_ALPHA * face.a), false, 1.5)
	# A lit edge along the top of the face, where the cap meets it.
	canvas.draw_line(Vector2(a.x, c.y - WALL_HEIGHT), Vector2(c.x, c.y - WALL_HEIGHT), Color(cap.lightened(0.25), 0.6 * face.a), 2.0)
	if look and look.wall_style == &"fence":
		_draw_bars(canvas, a, c)


## The base course at a wall's foot (ground depth 2026-11-10): it stands out from
## the face, so its top catches the light and its front is a shade darker, and
## the wall meets the floor in a step instead of a line.
func _draw_plinth(canvas: CanvasItem, face_rect: Rect2, face: Color) -> void:
	if look and look.wall_style == &"fence":
		return
	var top := Rect2(face_rect.position.x, face_rect.end.y - PLINTH_HEIGHT, face_rect.size.x, PLINTH_TOP)
	var front := Rect2(face_rect.position.x, top.end.y, face_rect.size.x, PLINTH_HEIGHT - PLINTH_TOP)
	canvas.draw_rect(front, Color(face.darkened(PLINTH_DARK), face.a))
	canvas.draw_rect(top, Color(face.lightened(PLINTH_LIGHT), face.a))
	canvas.draw_line(top.position, top.position + Vector2(top.size.x, 0), Color(style.ink, 0.35 * face.a), 1.0)


## Whether a fighter's feet stand where the wall is drawn over them (behind it on screen).
func _hides_a_fighter(drawn: Rect2) -> bool:
	for f in sim.fighters:
		var foot := view.to_screen(f.pos)
		if drawn.grow_individual(18.0, 0.0, 18.0, -2.0).has_point(foot):
			return true
	return false


## A wall as an iron fence: bars along its face with pointed tips.
func _draw_bars(canvas: CanvasItem, a: Vector2, c: Vector2) -> void:
	var tall := c.y - a.y > c.x - a.x
	# Dark iron with a lit edge, not the theme's bright line: bars at a wide gap and a rail
	# across them read as a fence, a dense row of thin ticks read as a barcode (review 2026-11-06).
	var iron := look.wall_line.lerp(style.ink, BARS_IRON_DARK)
	var lit := look.wall_line.lerp(Color.WHITE, 0.1)
	lit.a = BARS_LIT_ALPHA
	var top := WALL_HEIGHT + 4.0
	var x := a.x + BARS_GAP * 0.5
	while x < c.x:
		var base := Vector2(x, c.y)
		canvas.draw_line(base, base - Vector2(0, top), iron, BARS_WIDTH)
		canvas.draw_line(base + Vector2(-1.0, 0), base + Vector2(-1.0, -top), lit, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([base - Vector2(BARS_WIDTH, top),
			base - Vector2(-BARS_WIDTH, top), base - Vector2(0, top + BARS_TIP)]), iron)
		x += BARS_GAP if not tall else 1000.0
	if not tall:
		for rail in [0.3, 0.7]:
			canvas.draw_line(Vector2(a.x, c.y - WALL_HEIGHT * rail), Vector2(c.x, c.y - WALL_HEIGHT * rail), iron, 2.0)
	else:
		canvas.draw_line(Vector2(a.x + (c.x - a.x) * 0.5, c.y), Vector2(a.x + (c.x - a.x) * 0.5, a.y - WALL_HEIGHT),
			iron, BARS_WIDTH)


## The giant exit gate of the last room: two stone pillars and a lintel (low-poly props), a
## portcullis over a doorway that stays dark and shut until the dungeon is cleared, then
## rises (OPEN_TICKS) and leaves the doorway glowing. It spans the players' spots
## (`low` to `high`, pixels), its mouth along the wall they stand by.
func _draw_gate(canvas: CanvasItem, low: Vector2i, high: Vector2i) -> void:
	var ready: bool = runner != null and runner.chests_ready()
	# The opening starts the first time the gate is seen open (a rollback to before it shuts it again).
	if not ready or _open_since > sim.tick:
		_open_since = -1
	elif _open_since < 0:
		_open_since = sim.tick
	var a := at(Vector2(low))
	var c := at(Vector2(high))
	var mid := (a + c) / 2.0 + Vector2(0, 10)
	var half := maxf(absf(c.x - a.x) / 2.0 + 70.0, 90.0)
	var height := GATE_HEIGHT
	if not _on_screen(mid - Vector2(half, height), mid + Vector2(half, 20)):
		return
	var rise := gate_rise(sim.tick - _open_since) if ready and _open_since >= 0 else 0.0
	var pulse := 0.5 + 0.5 * sin(sim.tick * 0.08)
	var left := mid.x - half
	var right := mid.x + half
	var top := mid.y - height
	var pillar_w := 34.0
	# The doorway: dark, shut by the portcullis; as it rises the dungeon's grace glows behind.
	var inner := Rect2(Vector2(left + pillar_w, top + 40.0), Vector2(half * 2.0 - pillar_w * 2.0, height - 40.0))
	canvas.draw_rect(inner, style.void_color)
	if rise > 0.0:
		var glow_strength := rise * (0.35 + 0.3 * pulse)
		canvas.draw_rect(inner, Color(style.grace, glow_strength))
		canvas.draw_rect(Rect2(inner.position + Vector2(inner.size.x * 0.2, 0), Vector2(inner.size.x * 0.6, inner.size.y)),
			Color(style.grace_pale, rise * (0.25 + 0.25 * pulse)))
	if rise < 1.0:
		# The grille slides up behind the lintel: what is left of it hangs from the top.
		var tex := TerrainArt.texture("prop_portcullis")
		var shown := 1.0 - rise
		canvas.draw_texture_rect_region(tex, Rect2(inner.position, Vector2(inner.size.x, inner.size.y * shown)),
			Rect2(0.0, tex.get_height() * rise, tex.get_width(), tex.get_height() * shown), TerrainArt.tint(style.iron))
	var stone := style.stone_light.lightened(0.15)
	for x in [left + pillar_w / 2.0, right - pillar_w / 2.0]:
		TerrainArt.draw_prop(canvas, "prop_exit_pillar", Vector2(x, mid.y), stone)
	var lintel_scale := Vector2((half * 2.0 + 12.0) / 100.0, 1.0)
	TerrainArt.draw_prop(canvas, "prop_exit_lintel", Vector2(mid.x, top + 44.0), stone, lintel_scale)
	canvas.draw_rect(Rect2(Vector2(mid.x - 5.0, top + 18.0), Vector2(10.0, 10.0)), style.grace_dark if rise >= 1.0 else style.iron)


## How far the gate has risen `ticks` after it was seen open: 0 shut to 1 open, easing out.
static func gate_rise(ticks: int) -> float:
	var t := clampf(float(ticks) / float(OPEN_TICKS), 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


## One player's spot at the gate: a ring on the floor that breathes once the way out is
## open, in the player's color in a party, with an arrow over their own.
func _draw_gate_spot(canvas: CanvasItem, foot: Vector2i, slot := 0) -> void:
	var a := at(Vector2(foot) + Vector2(-22, -14))
	var c := at(Vector2(foot) + Vector2(22, 14))
	if not _on_screen(a, c):
		return
	var opened: bool = runner != null and slot < runner.chest_opened.size() and runner.chest_opened[slot]
	var ready: bool = runner != null and runner.chests_ready() and not opened
	var center := (a + c) / 2.0 + Vector2(0, 8)
	if ready:
		var pulse := 0.5 + 0.5 * sin(sim.tick * 0.12)
		canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 44.0 + 4.0 * pulse, 0.0, TAU, 32, Color(style.grace, 0.35 + 0.35 * pulse), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	if party:
		var seat_color := DungeonMinimap.mate_color(style, slot)
		canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 24, Color(seat_color, 0.8), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	if party and slot == own_seat and not opened:
		var top := center - Vector2(0, 54.0 + 5.0 * sin(sim.tick * 0.12))
		var tri := PackedVector2Array([top + Vector2(-9, -12), top + Vector2(9, -12), top])
		canvas.draw_colored_polygon(tri, DungeonMinimap.mate_color(style, slot))
		canvas.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), style.ink, 2.0)
