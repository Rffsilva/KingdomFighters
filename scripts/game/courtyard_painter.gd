extends RefCounted
## Draws the castle courtyard (Kingdom mode) around the fighters: the ground
## (flagstones, the pen's packed earth) on the view's floor, and the props
## (the keep's wall with the Arena and Dungeon doors, the pen's fence, the
## well and the Armory), each drawn in depth order with the fighters.
## Flat shaded, faceted shapes in the ArtStyle's colors, like the arena's
## effects. Art only: where things stand is the CourtyardLayout.

## How tall things stand, in screen pixels.
## The Wardrobe cabinet's height in pixels.
const WARDROBE_HEIGHT := 112.0
const KEEP_HEIGHT := 160.0
const KEEP_LOW_HEIGHT := 56.0
const TOWER_HEIGHT := 206.0
const TOWER_WIDTH := 90
const MERLON_WIDTH := 30.0
const MERLON_HEIGHT := 20.0
const DOOR_HEIGHT := 84.0
const FENCE_HEIGHT := 40.0
const RAIL_HEIGHTS := [16.0, 32.0]
const POST_SIZE := 10
const WELL_HEIGHT := 26.0
const WELL_ROOF_HEIGHT := 78.0
const BANK_HEIGHT := 78.0
const BANK_GABLE := 22.0
const ARMORY_PLINTH := 12.0
const ARMORY_HEIGHT := 120.0
const ARMORY_CHEST := 22.0
## How far off screen (px) an NPC still draws.
const NPC_CULL := 160.0
const GEMSMITH_SCALE := 1.35
const BLACKSMITH_SCALE := 1.35
## How far the Celestial Blacksmith's jewel floats up and down, and how fast.
const JEWEL_BOB := 3.0
const JEWEL_BOB_SPEED := 0.06
## The gate hall: its north wall (with the great gate), the low south wall,
## the castle's wall, the great gate and the Gatekeeper.
const HALL_WALL_HEIGHT := 128.0
const GREAT_GATE_HEIGHT := 104.0
const GATEKEEPER_SCALE := 1.35
const LECTERN_HEIGHT := 34.0
const SIGN_HEIGHT := 58.0
## The stands' tiers: how many, and how tall the lowest one is and each next.
const STAND_TIERS := 3
const STAND_FIRST_HEIGHT := 18.0
const STAND_TIER_RISE := 20.0
## Flagstones, in courtyard pixels.
const STONE_SIZE := 40
## The castle's look (2026-10-31): the paved King's Road, the roofed towers,
## the curtain wall around the ground, the pilasters at the gates.
const ROAD_HALF_WIDTH := 150
const ROAD_STONE := 30
const RUNNER_HALF_WIDTH := 34
const CROSS_ROAD_DEPTH := 90
const ROOF_HEIGHT := 78.0
const CURTAIN_HEIGHT := 74.0
const CURTAIN_THICKNESS := 30
const CURTAIN_TOWER_STEP := 620
const CURTAIN_TOWER_WIDTH := 84.0
const CURTAIN_TOWER_HEIGHT := 150.0
const PILASTER_WIDTH := 34.0
const PILASTER_HEIGHT := 96.0
const MERLON_GAP := 1.0
const OUTLINE := 2.0
const ArenaView := preload("res://scripts/game/arena_view.gd")

var layout: CourtyardLayout
var style: ArtStyle
## The ArenaView: its to_screen maps the courtyard onto the screen and its
## sim's tick makes the torches flicker.
var view: ArenaView
## The spot to light up (the one the character stands at), or &"".
var highlight := &""
## Whether a player stands ready on each duel mark (it stays lit).
var marks_taken: Array[bool] = [false, false]
var _font: Font
var _title_font: Font


func _init(courtyard: CourtyardLayout, art: ArtStyle, arena_view: ArenaView) -> void:
	layout = courtyard
	style = art
	view = arena_view
	_font = ThemeDB.fallback_font
	_title_font = style.title_font if style.title_font else _font


func _tick() -> int:
	return view.sim.tick if view and view.sim else 0


## Starts an NPC's figure at `origin` (courtyard pixels): the transform, scaled
## and breathing. False when it is off screen, so the caller skips drawing it.
func _npc_begin(canvas: CanvasItem, id: StringName, origin: Vector2, scale: float) -> bool:
	var p := at(origin)
	if not ArenaView.screen_rect(canvas).grow(NPC_CULL).has_point(p):
		return false
	var b := NpcMotion.breath(id, _tick())
	canvas.draw_set_transform(p, 0.0, Vector2(scale, scale * (1.0 + b)))
	return true


## Courtyard pixels to screen.
func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p * CombatSim.UNITS_PER_PX))


func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color, outline := OUTLINE) -> void:
	canvas.draw_colored_polygon(pts, fill)
	if outline > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		canvas.draw_polyline(closed, style.ink, outline)


## `pts` filled with a low-poly prop texture (wood planks, cloth) tinted
## `color`, outlined.
func _textured(canvas: CanvasItem, pts: PackedVector2Array, key: String, color: Color, outline := OUTLINE) -> void:
	TerrainArt.fill(canvas, pts, key, color)
	if outline > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		canvas.draw_polyline(closed, style.ink, outline)


## A wooden beam from `a` to `b` (screen points), `thick` wide: a rail, a
## pole, a post. `key` is the plank texture (along x, or upright).
func _beam(canvas: CanvasItem, a: Vector2, b: Vector2, color: Color, thick := 5.0, key := "prop_wood_top") -> void:
	var n := (b - a).orthogonal().normalized() * thick / 2.0
	_textured(canvas, PackedVector2Array([a + n, b + n, b - n, a - n]), key, color, 1.5)


## A screen rectangle of cut stone (a merlon, a tower), outlined.
func _stone_rect(canvas: CanvasItem, r: Rect2, color: Color, variant: int) -> void:
	TerrainArt.draw_face(canvas, r, variant, color)
	canvas.draw_rect(r, style.ink, false, OUTLINE)


## A box standing on `ground` (courtyard pixels), `height` screen pixels
## tall: its top and its face toward the camera.
func _block(canvas: CanvasItem, ground: Rect2, height: float, top: Color, front: Color, stone := 0.0,
		wood := false) -> void:
	var up := Vector2(0, -height)
	var a := at(ground.position)
	var b := at(Vector2(ground.end.x, ground.position.y))
	var c := at(ground.end)
	var d := at(Vector2(ground.position.x, ground.end.y))
	if stone > 0.0:
		# Cut stone: the low-poly face and cap textures, outlined.
		var face := Rect2(d.x, d.y - height, c.x - d.x, height)
		var cap := Rect2(a.x, a.y - height, b.x - a.x, d.y - a.y)
		TerrainArt.draw_face(canvas, face, int(ground.position.x / 64.0), front, stone)
		TerrainArt.draw_caps(canvas, cap, top, Vector2(TerrainArt.TILE, TerrainArt.TILE * ArenaView.Y_SCALE),
			int(ground.position.y / 64.0))
		canvas.draw_rect(face, style.ink, false, OUTLINE)
		canvas.draw_rect(cap, style.ink, false, OUTLINE)
		return
	if wood:
		# Planks: the low-poly wood textures, outlined.
		var face := Rect2(d.x, d.y - height, c.x - d.x, height)
		var cap := Rect2(a.x, a.y - height, b.x - a.x, d.y - a.y)
		TerrainArt.draw_wood_face(canvas, face, front, 0.5 if face.size.x < 40.0 else 1.0)
		TerrainArt.draw_wood_top(canvas, cap, top)
		canvas.draw_rect(face, style.ink, false, OUTLINE)
		canvas.draw_rect(cap, style.ink, false, OUTLINE)
		return
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), front)
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), top)


# --- Ground ---

## Flagstones over the courtyard, moss between some, the pen's packed earth
## and the keep's shadow. Drawn once on the floor's canvas.
func draw_ground(canvas: CanvasItem) -> void:
	var left := layout.bounds.position.x
	var right := layout.bounds.end.x
	var top := layout.bounds.position.y
	var hh := layout.bounds.end.y
	var stones := [style.stone_dark, style.stone, style.stone_light]
	var step := STONE_SIZE
	for y in range(top, hh, step):
		var shift := step / 2 if ((y - top) / step) % 2 == 1 else 0
		for xs in range(left - shift, right, step):
			var x := maxi(xs, left)
			var x1 := mini(xs + step, right)
			var y1 := mini(y + step, hh)
			var from := at(Vector2(x, y))
			var rect := Rect2(from, at(Vector2(x1, y1)) - from)
			var pick := absi(xs * 73856093 ^ y * 19349663) % 11
			var tone: Color = style.moss.lerp(style.stone, 0.6) if pick == 10 else stones[mini(pick, 2)]
			TerrainArt.draw_floor(canvas, rect, pick + xs / step, tone, Vector2(float(x1 - x) / step, float(y1 - y) / step))
	_draw_roads(canvas)
	# The pen: packed earth, scuffed.
	var pen := Rect2(layout.pen.grow(layout.fence_thickness))
	_earth(canvas, pen, style.dirt)
	for k in 40:
		var p := pen.position + Vector2(fmod(k * 97.0, pen.size.x), fmod(k * 61.0 + 13.0, pen.size.y))
		var r := 4.0 + fmod(k * 7.0, 9.0)
		TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), at(p), style.dirt_dark, Vector2.ONE * (r / 9.0))
	_draw_duel_ground(canvas)
	for door in layout.yard_doors():
		_draw_yard_floor(canvas, door.id, layout.yard_rect(door.x))
	# The keep's shadow on the ground in front of it.
	var foot := float(layout.keep_wall.end.y)
	for k in 4:
		var band := Rect2(left, foot, right - left, 14 + k * 10)
		canvas.draw_colored_polygon(_ground_rect(band), Color(style.ink, 0.12))
	# Mist at the courtyard's sides and front.
	var edge := [at(Vector2(left, foot)), at(Vector2(left, hh)), at(Vector2(right, hh)), at(Vector2(right, foot))]
	for k in 4:
		canvas.draw_polyline(PackedVector2Array(edge), Color(style.void_color, 0.35), 40.0 - k * 9.0)


## The paved roads: the King's Road from the Duel Pit's gate south to the
## Bank's yard, with a red runner down its middle, and a cross road in front
## of the keep joining the four gates. Paler, smaller stones than the rest.
func _draw_roads(canvas: CanvasItem) -> void:
	var foot := layout.keep_wall.end.y
	var road_x := layout.duel_pit_door_x
	var cross := Rect2(layout.bounds.position.x, foot, layout.bounds.size.x, CROSS_ROAD_DEPTH)
	var avenue := Rect2(road_x - ROAD_HALF_WIDTH, foot, ROAD_HALF_WIDTH * 2, layout.kingdom_bank.position.y - foot - 10)
	for r in [cross, avenue]:
		_paving(canvas, r)
		var edge := PackedVector2Array([at(r.position), at(Vector2(r.end.x, r.position.y)), at(r.end),
			at(Vector2(r.position.x, r.end.y))])
		var closed := edge.duplicate()
		closed.append(edge[0])
		canvas.draw_polyline(closed, Color(style.grace_dark, 0.55), 2.0)
	# The red runner down the middle of the avenue, with gold edges.
	var runner := Rect2(road_x - RUNNER_HALF_WIDTH, foot + CROSS_ROAD_DEPTH, RUNNER_HALF_WIDTH * 2,
		avenue.end.y - foot - CROSS_ROAD_DEPTH)
	var pts := _ground_rect(runner)
	TerrainArt.fill(canvas, pts, "prop_cloth", style.banner.darkened(0.15))
	for side in [0, 1]:
		var x: float = runner.position.x + side * runner.size.x
		canvas.draw_line(at(Vector2(x, runner.position.y)), at(Vector2(x, runner.end.y)), style.grace_dark, 2.5)


## Pale, small flagstones over a courtyard rectangle.
func _paving(canvas: CanvasItem, r: Rect2) -> void:
	var tones := [style.stone_light.lightened(0.3), style.stone_light.lightened(0.34), style.stone_light.lightened(0.27)]
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var y1 := minf(y + ROAD_STONE, r.end.y)
		var x := r.position.x - (ROAD_STONE * 0.5 if row % 2 == 1 else 0.0)
		while x < r.end.x:
			var x0 := maxf(x, r.position.x)
			var x1 := minf(x + ROAD_STONE * 1.6, r.end.x)
			var pick := absi(int(x * 73856093.0) ^ int(y * 19349663.0)) % 7
			var from := at(Vector2(x0, y))
			var rect := Rect2(from, at(Vector2(x1, y1)) - from)
			if rect.size.x > 1.0 and rect.size.y > 1.0:
				TerrainArt.draw_floor(canvas, rect, pick + row, tones[mini(pick, 2)],
					Vector2((x1 - x0) / ROAD_STONE, (y1 - y) / ROAD_STONE))
			x += ROAD_STONE * 1.6
		y = y1
		row += 1


## A yard's floor, the staging area behind a door, with its own ground: the
## Arena's raked sand, the Duel Pit's dark earth with a chalk circle, the
## Dungeon's dressed stone with a ring of runes, Online's pale flagstones with
## a compass rose. The party gathers in the middle.
func _draw_yard_floor(canvas: CanvasItem, id: StringName, yard: Rect2) -> void:
	var step := 56.0
	var cols := int(yard.size.x / step) + 1
	var rows := int(yard.size.y / step) + 1
	for row in rows:
		for col in cols:
			var tile := Rect2(yard.position + Vector2(col, row) * step, Vector2(step, step)).intersection(yard)
			var pick := absi(col * 73856093 ^ row * 19349663) % 7
			var tone: Color
			match id:
				&"arena":
					tone = style.grace_dark.lerp(style.dirt, 0.55 + 0.05 * (pick % 3))
				&"duel_pit":
					tone = style.dirt_dark.lerp(style.void_color, 0.2 + 0.1 * (pick % 3))
				&"online":
					tone = style.keep_light.lerp(Color("a8b4c8"), 0.35 + 0.08 * (pick % 3))
				_:
					tone = style.keep_dark.lerp(style.void_color, 0.35 + 0.1 * (pick % 3))
			var from := at(tile.position)
			TerrainArt.draw_floor(canvas, Rect2(from, at(tile.end) - from), pick + col, tone, tile.size / step)
	var center := Vector2(yard.get_center().x, yard.position.y + yard.size.y * 0.62)
	var ring_color: Color = style.grace_dark
	match id:
		&"duel_pit":
			ring_color = Color("e8e0d0")
		&"online":
			ring_color = Color("2f5f9a")
	for k in 3:
		var radius := 40.0 + k * 22.0
		var ring := PackedVector2Array()
		for a in 40:
			var angle := TAU * a / 40.0
			ring.append(at(center + Vector2(cos(angle), sin(angle)) * radius))
		ring.append(ring[0])
		canvas.draw_polyline(ring, Color(ring_color, 0.6 if k == 1 else 0.3), 2.5 if k == 1 else 1.5)
	for a in 12:
		var angle := TAU * a / 12.0 + 0.2
		canvas.draw_line(at(center + Vector2(cos(angle), sin(angle)) * 40.0), at(center + Vector2(cos(angle), sin(angle)) * 84.0),
			Color(ring_color, 0.3), 1.5)
	if id == &"online":
		# The compass rose's four points.
		for a in 4:
			var angle := TAU * a / 4.0
			canvas.draw_line(at(center), at(center + Vector2(cos(angle), sin(angle)) * 100.0), Color(ring_color, 0.7), 3.0)
	_centered(canvas, at(center) + Vector2(0, 5), YARD_LABELS[id], 15, Color(style.grace, 0.55))
	# The edge of the keep's gate, a worn path to the lectern.
	var path := Rect2(yard.get_center().x - 34, yard.position.y + 190, 68, yard.size.y - 190)
	canvas.draw_colored_polygon(_ground_rect(path), Color(style.ink, 0.12))


## The dueling ground: sand, raked in rings, with a circle of grace around
## the middle (the marks are props, they light up).
func _draw_duel_ground(canvas: CanvasItem) -> void:
	var ground := Rect2(layout.duel_ground.grow(layout.fence_thickness))
	_earth(canvas, ground, style.grace_dark.lerp(style.dirt, 0.55))
	var center := ground.get_center()
	var gold := Color(style.grace, 0.22)
	for k in 3:
		var radius := 110.0 + k * 52.0
		var ring := PackedVector2Array()
		for a in 64:
			var angle := TAU * a / 64.0
			ring.append(at(center + Vector2(cos(angle), sin(angle)) * radius))
		ring.append(ring[0])
		canvas.draw_polyline(ring, gold if k == 1 else Color(style.dirt_dark, 0.5), 3.0 if k == 1 else 2.0)
	for k in 36:
		var p := ground.position + Vector2(fmod(k * 83.0, ground.size.x), fmod(k * 59.0 + 11.0, ground.size.y))
		TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), at(p), Color(style.dirt_dark, 0.7),
			Vector2.ONE * ((4.0 + fmod(k * 5.0, 8.0)) / 9.0))


## Packed earth (or sand) over a courtyard rectangle, from the earth texture.
func _earth(canvas: CanvasItem, r: Rect2, color: Color) -> void:
	var a := at(r.position)
	TerrainArt.draw_earth(canvas, Rect2(a, at(r.end) - a), color)


func _ground_rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([at(r.position), at(Vector2(r.end.x, r.position.y)), at(r.end),
		at(Vector2(r.position.x, r.end.y))])


# --- Props ---

## Everything standing in the courtyard, for ArenaView.props.
func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"y": layout.keep_wall.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_keep})
	out.append({"y": layout.well.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_well})
	out.append({"y": layout.armory.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_armory})
	out.append({"y": layout.kingdom_bank.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_kingdom_bank})
	# The Gemsmith stands behind the counter, so is drawn first.
	out.append({"y": (layout.gemsmith.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_gemsmith})
	out.append({"y": layout.gemsmith.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_gemsmith_counter})
	out.append({"y": (layout.blacksmith.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_blacksmith})
	out.append({"y": layout.blacksmith.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_blacksmith_counter})
	out.append({"y": layout.helper.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_helper})
	out.append({"y": layout.combat_master.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_combat_master})
	out.append({"y": layout.wardrobe.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_wardrobe})
	out.append({"y": (layout.trainer.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_trainer})
	out.append({"y": layout.trainer.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_trainer_rack})
	for piece in fence_pieces() + duel_fence_pieces():
		out.append({"y": int(piece[1].y) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_fence_piece(canvas, piece[0], piece[1])})
	for gate_y in [layout.pen_gate_top, layout.pen_gate_bottom]:
		var post := Vector2(layout.pen.position.x - layout.fence_thickness / 2.0, gate_y)
		out.append({"y": int(post.y) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_gate_post(canvas, post)})
	var sign_at := Vector2(layout.pen.position.x - layout.fence_thickness - 30, layout.pen_gate_top - 6)
	out.append({"y": int(sign_at.y) * CombatSim.UNITS_PER_PX,
		"draw": func(canvas): _draw_sign(canvas, sign_at, "TRAINING")})
	var duel_sign := Vector2(layout.duel_ground.end.x + layout.fence_thickness + 34, layout.duel_gate_top - 6)
	out.append({"y": int(duel_sign.y) * CombatSim.UNITS_PER_PX,
		"draw": func(canvas): _draw_sign(canvas, duel_sign, "DUELS")})
	for k in layout.duel_marks.size():
		var mark := Vector2(layout.duel_marks[k])
		out.append({"y": int(mark.y - 40) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_duel_mark(canvas, mark, k)})
	for k in layout.pit_marks.size():
		var mark := Vector2(layout.pit_marks[k])
		out.append({"y": int(mark.y - 40) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_duel_mark(canvas, mark, k)})
	out.append({"y": layout.stands.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_stands})
	out.append({"y": layout.east_wall().end.y * CombatSim.UNITS_PER_PX, "draw": _draw_east_wall})
	out.append({"y": (layout.bounds.end.y + CURTAIN_THICKNESS) * CombatSim.UNITS_PER_PX, "draw": _draw_south_wall})
	out.append({"y": layout.hall_north().end.y * CombatSim.UNITS_PER_PX, "draw": _draw_yards_back})
	# The walls between the yards, drawn at their front edge.
	for divider in layout.yard_dividers():
		out.append({"y": divider.end.y * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _block(canvas, Rect2(divider), YARD_WALL_HEIGHT, style.keep_light, style.keep_stone, 1.25)})
	# Each handler stands behind a lectern, so is drawn first.
	for door in layout.yard_doors():
		var id: StringName = door.id
		var lectern := layout.lectern_of(id)
		out.append({"y": (lectern.position.y + 2) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_handler(canvas, lectern, id)})
		out.append({"y": lectern.end.y * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_lectern(canvas, lectern, id if id != &"dungeon" else &"gatekeeper")})
	return out


## The fence as pieces, each from one post to the next ([from, to], in
## courtyard pixels), so each sorts in depth on its own.
func fence_pieces() -> Array:
	var out := []
	var t := layout.fence_thickness / 2.0
	var r := Rect2(layout.pen).grow(t)
	var top := r.position.y
	var bottom := r.end.y
	var left := r.position.x
	var right := r.end.x
	for row in [top, bottom]:
		_fence_line(out, Vector2(left, row), Vector2(right, row))
	_fence_line(out, Vector2(right, top), Vector2(right, bottom))
	_fence_line(out, Vector2(left, top), Vector2(left, layout.pen_gate_top))
	_fence_line(out, Vector2(left, layout.pen_gate_bottom), Vector2(left, bottom))
	return out


## The dueling ground's fence, its gate on the right.
func duel_fence_pieces() -> Array:
	var out := []
	var r := Rect2(layout.duel_ground).grow(layout.fence_thickness / 2.0)
	for row in [r.position.y, r.end.y]:
		_fence_line(out, Vector2(r.position.x, row), Vector2(r.end.x, row))
	_fence_line(out, Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y))
	_fence_line(out, Vector2(r.end.x, r.position.y), Vector2(r.end.x, layout.duel_gate_top))
	_fence_line(out, Vector2(r.end.x, layout.duel_gate_bottom), Vector2(r.end.x, r.end.y))
	return out


func _fence_line(out: Array, from: Vector2, to: Vector2) -> void:
	var count := maxi(1, roundi(from.distance_to(to) / layout.fence_post_step))
	for k in count:
		out.append([from.lerp(to, float(k) / count), from.lerp(to, float(k + 1) / count)])


func _draw_fence_piece(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	for h in RAIL_HEIGHTS:
		var up := Vector2(0, -h)
		_beam(canvas, at(from) + up, at(to) + up, style.wood, 5.0)
	# Posts at both ends; the farther one first.
	var ends := [from, to]
	ends.sort_custom(func(a, b): return a.y < b.y)
	for p in ends:
		var s := POST_SIZE / 2.0
		_block(canvas, Rect2(p - Vector2(s, s), Vector2(POST_SIZE, POST_SIZE)), FENCE_HEIGHT, style.wood_light,
			style.wood_dark, 0.0, true)


## A tall gate post at one end of the pen's gap, capped with a lantern-ish
## knob, so the gate reads as a gate.
func _draw_gate_post(canvas: CanvasItem, foot: Vector2) -> void:
	var s := POST_SIZE * 0.7
	var height := FENCE_HEIGHT + layout.pen_gate_post_extra
	_block(canvas, Rect2(foot - Vector2(s, s), Vector2(s * 2, s * 2)), height, style.wood_light, style.wood_dark, 0.0, true)
	canvas.draw_circle(at(foot) + Vector2(0, -height - 4), 4.0, style.grace)


## A sign by a gate.
func _draw_sign(canvas: CanvasItem, foot: Vector2, text: String) -> void:
	var base := at(foot)
	_block(canvas, Rect2(foot - Vector2(3, 3), Vector2(6, 6)), SIGN_HEIGHT, style.wood_light, style.wood_dark, 0.0, true)
	var board := Rect2(base + Vector2(-56, -SIGN_HEIGHT - 4), Vector2(112, 26))
	_textured(canvas, _rect(board), "prop_wood_top", style.wood)
	_centered(canvas, board.get_center() + Vector2(0, 5), text, 12, style.bone)


## A duelist's mark: a ring in the sand that lights up while a player stands
## on it ("duel0", "duel1", "pit0" or "pit1" is the highlight), with P1 or P2 in it.
func _draw_duel_mark(canvas: CanvasItem, mark: Vector2, index: int) -> void:
	var lit := highlight in CourtyardLayout.mark_ids(index) or (index < marks_taken.size() and marks_taken[index])
	var radius := float(layout.duel_mark_radius)
	var ring := PackedVector2Array()
	for a in 24:
		var angle := TAU * a / 24.0
		ring.append(at(mark + Vector2(cos(angle), sin(angle)) * radius))
	canvas.draw_colored_polygon(ring, Color(style.grace if lit else style.dirt_dark, 0.35 if lit else 0.55))
	ring.append(ring[0])
	canvas.draw_polyline(ring, style.grace if lit else style.grace_dark, 3.0)
	_centered(canvas, at(mark) + Vector2(0, 5), "P%d" % (index + 1), 14, style.grace if lit else style.bone)


## The spectator stands: wooden tiers rising toward the keep's wall, each
## with a row of seat marks, a red cloth along the front and a pole with a
## banner at each end. Lit gold while the character stands at them.
func _draw_stands(canvas: CanvasItem) -> void:
	var r := Rect2(layout.stands)
	var depth := r.size.y / STAND_TIERS
	for tier in STAND_TIERS:
		# The back tier (against the wall) first, so the lower ones stand in
		# front of it.
		var ground := Rect2(r.position.x, r.position.y + tier * depth, r.size.x, depth)
		var height := STAND_FIRST_HEIGHT + (STAND_TIERS - 1 - tier) * STAND_TIER_RISE
		_block(canvas, ground, height, style.wood_light, style.wood_dark, 0.0, true)
		var seats := roundi(r.size.x / 40.0)
		for s in seats:
			var x := r.position.x + (s + 0.5) * r.size.x / seats
			var seat := at(Vector2(x, ground.position.y + depth * 0.5)) + Vector2(0, -height)
			_textured(canvas, PackedVector2Array([seat + Vector2(-11, -3), seat + Vector2(11, -3), seat + Vector2(9, 5),
				seat + Vector2(-9, 5)]), "prop_wood_top", style.wood.lerp(style.grace, 0.35) if highlight == &"stands" else style.wood, 1.0)
	var front_left := at(Vector2(r.position.x, r.end.y))
	var front_right := at(Vector2(r.end.x, r.end.y))
	var cloth := PackedVector2Array([front_left + Vector2(0, -STAND_FIRST_HEIGHT + 2), front_right + Vector2(0, -STAND_FIRST_HEIGHT + 2),
		front_right + Vector2(0, -2), front_left + Vector2(0, -2)])
	_textured(canvas, cloth, "prop_cloth", style.banner)
	for x in [r.position.x + 12.0, r.end.x - 12.0]:
		var foot := at(Vector2(x, r.end.y))
		_beam(canvas, foot, foot + Vector2(0, -96), style.wood_dark, 5.0, "prop_wood_face")
		_draw_banner(canvas, foot + Vector2(0, -96))


## The castle's east wall, a low run of stone along the edge of the ground.
func _draw_east_wall(canvas: CanvasItem) -> void:
	var wall := Rect2(layout.bounds.end.x, layout.bounds.position.y, CURTAIN_THICKNESS, layout.bounds.size.y)
	_block(canvas, wall, KEEP_HEIGHT * 0.7, style.keep_light, style.keep_stone, 1.5)
	# Merlons along the top, as a staggered run of teeth on the wall's face.
	var view_rect := ArenaView.screen_rect(canvas).grow(120.0)
	var y := wall.position.y + 40.0
	var k := 0
	var x := at(Vector2(wall.end.x, 0)).x
	while y < wall.end.y - 20.0:
		var p := at(Vector2(wall.position.x, y))
		if view_rect.has_point(p):
			var top := p.y - KEEP_HEIGHT * 0.7
			_stone_rect(canvas, Rect2(p.x - 2.0, top - MERLON_HEIGHT * 0.9, 16.0, MERLON_HEIGHT * 0.9), style.keep_stone, k)
		y += 40.0
		k += 1
	# Towers along the wall.
	var ty := wall.position.y + 300.0
	while ty < wall.end.y:
		var foot := at(Vector2(wall.position.x + CURTAIN_THICKNESS / 2.0, ty))
		if view_rect.has_point(foot):
			_draw_tower(canvas, foot, CURTAIN_TOWER_WIDTH, CURTAIN_TOWER_HEIGHT, int(ty))
		ty += CURTAIN_TOWER_STEP


## The curtain wall along the south edge of the ground, with a tower at each
## corner and a few between, so the courtyard is walled in all round. A low
## battlement: it stays out of the way of the buttons at the screen's foot.
func _draw_south_wall(canvas: CanvasItem) -> void:
	var b := layout.bounds
	var wall := Rect2(b.position.x - CURTAIN_THICKNESS, b.end.y, b.size.x + CURTAIN_THICKNESS * 2, CURTAIN_THICKNESS)
	var view_rect := ArenaView.screen_rect(canvas).grow(160.0)
	var left := at(wall.position).x
	var right := at(Vector2(wall.end.x, wall.position.y)).x
	if right < view_rect.position.x or left > view_rect.end.x:
		return
	_block(canvas, wall, CURTAIN_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var top := at(Vector2(0, wall.end.y)).y - CURTAIN_HEIGHT
	_merlons(canvas, left, right, top, view_rect)
	var tx := b.position.x
	while tx <= b.end.x:
		var foot := at(Vector2(tx, wall.position.y + CURTAIN_THICKNESS / 2.0))
		if foot.x > view_rect.position.x and foot.x < view_rect.end.x:
			_draw_tower(canvas, foot, CURTAIN_TOWER_WIDTH, CURTAIN_TOWER_HEIGHT, int(tx))
		tx += CURTAIN_TOWER_STEP
	var foot_e := at(Vector2(b.end.x + CURTAIN_THICKNESS / 2.0, wall.position.y + CURTAIN_THICKNESS / 2.0))
	if foot_e.x > view_rect.position.x and foot_e.x < view_rect.end.x:
		_draw_tower(canvas, foot_e, CURTAIN_TOWER_WIDTH, CURTAIN_TOWER_HEIGHT, 7)


func _centered(canvas: CanvasItem, center: Vector2, text: String, size: int, color: Color) -> void:
	var width := _title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	canvas.draw_string(_title_font, center - Vector2(width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		size, color)


## The keep's wall across the back: low where the yards lie behind it (so
## they can be seen over it), tall stone to the west and east of them, corner
## towers, and a gate for each yard.
func _draw_keep(canvas: CanvasItem) -> void:
	var wall := Rect2(layout.keep_wall)
	for seg in layout.keep_segments():
		_block(canvas, Rect2(seg), KEEP_LOW_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	for mass in [layout.keep_west(), layout.keep_east()]:
		_block(canvas, Rect2(mass), KEEP_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var foot_y := at(Vector2(0, wall.end.y)).y
	var left := at(Vector2(wall.position.x, wall.end.y)).x
	var right := at(Vector2(wall.end.x, wall.end.y)).x
	# Merlons along the top of the two masses.
	var top := foot_y - KEEP_HEIGHT
	for mass in [layout.keep_west(), layout.keep_east()]:
		var x0 := at(Vector2(mass.position.x, wall.end.y)).x + (TOWER_WIDTH if mass.position.x == layout.bounds.position.x else 8)
		var x1 := at(Vector2(mass.end.x, wall.end.y)).x - (TOWER_WIDTH if mass.end.x == layout.bounds.end.x else 8)
		while x0 + MERLON_WIDTH < x1:
			_stone_rect(canvas, Rect2(x0, top - MERLON_HEIGHT, MERLON_WIDTH, MERLON_HEIGHT), style.keep_stone, int(x0 / 30.0))
			x0 += MERLON_WIDTH * 2.0
	_draw_keep_dressing(canvas, foot_y)
	for door in layout.yard_doors():
		_draw_door(canvas, door.x, door.id)
		_draw_pilasters(canvas, door.x, foot_y)
	for side in [left, right - TOWER_WIDTH]:
		_draw_tower(canvas, Vector2(side + TOWER_WIDTH / 2.0, foot_y), TOWER_WIDTH, TOWER_HEIGHT, int(side))


## What makes the keep's wall read as a castle: merlons along the low runs
## too, a string course of lighter stone, arrow slits, buttresses and banners
## on the tall masses. Art only, culled to the screen.
func _draw_keep_dressing(canvas: CanvasItem, foot_y: float) -> void:
	var view_rect := ArenaView.screen_rect(canvas).grow(120.0)
	var low_top := foot_y - KEEP_LOW_HEIGHT
	for seg in layout.keep_segments():
		_merlons(canvas, at(Vector2(seg.position.x, layout.keep_wall.end.y)).x + 4.0,
			at(Vector2(seg.end.x, layout.keep_wall.end.y)).x - 4.0, low_top, view_rect)
		# A string course along the low run.
		var a := at(Vector2(seg.position.x, layout.keep_wall.end.y)).x
		var b := at(Vector2(seg.end.x, layout.keep_wall.end.y)).x
		if b > view_rect.position.x and a < view_rect.end.x:
			canvas.draw_rect(Rect2(a, low_top + 10.0, b - a, 5.0), style.keep_light.lightened(0.15))
	var top := foot_y - KEEP_HEIGHT
	for mass in [layout.keep_west(), layout.keep_east()]:
		var x0 := at(Vector2(mass.position.x, layout.keep_wall.end.y)).x
		var x1 := at(Vector2(mass.end.x, layout.keep_wall.end.y)).x
		if x1 < view_rect.position.x or x0 > view_rect.end.x:
			continue
		canvas.draw_rect(Rect2(x0, top + 26.0, x1 - x0, 6.0), style.keep_light.lightened(0.12))
		var step := 150.0
		var x := x0 + TOWER_WIDTH * 1.2
		var k := 0
		while x < x1 - TOWER_WIDTH * 1.2:
			if x > view_rect.position.x and x < view_rect.end.x:
				if k % 2 == 0:
					# An arrow slit with a pale sill.
					_poly(canvas, _rect(Rect2(x - 4.0, top + 52.0, 8.0, 44.0)), style.void_color, 1.0)
					canvas.draw_rect(Rect2(x - 9.0, top + 96.0, 18.0, 4.0), style.keep_light.lightened(0.2))
				else:
					# A buttress: a pier from the ground to the string course.
					_stone_rect(canvas, Rect2(x - 12.0, top + 20.0, 24.0, KEEP_HEIGHT - 20.0), style.keep_light, k)
					_poly(canvas, PackedVector2Array([Vector2(x - 15.0, top + 20.0), Vector2(x + 15.0, top + 20.0),
						Vector2(x, top + 6.0)]), style.keep_light.lightened(0.1), 1.5)
			x += step / 2.0
			k += 1
		for bx in [x0 + 220.0, x1 - 220.0]:
			if bx > x0 + TOWER_WIDTH * 1.5 and bx < x1 - TOWER_WIDTH * 1.5 and bx > view_rect.position.x and bx < view_rect.end.x:
				_beam(canvas, Vector2(bx, top + 30.0), Vector2(bx, top + 34.0), style.iron, 3.0)
				_draw_banner(canvas, Vector2(bx, top + 34.0))


## Merlons (the teeth of a battlement) along a stretch of wall top.
func _merlons(canvas: CanvasItem, x0: float, x1: float, top: float, view_rect: Rect2) -> void:
	var x := x0
	var k := 0
	while x + MERLON_WIDTH * 0.6 < x1:
		if x > view_rect.position.x - MERLON_WIDTH and x < view_rect.end.x:
			var w := minf(MERLON_WIDTH * 0.6, x1 - x)
			_stone_rect(canvas, Rect2(x, top - MERLON_HEIGHT * 0.9, w, MERLON_HEIGHT * 0.9), style.keep_stone, k)
		x += MERLON_WIDTH * 1.2 * MERLON_GAP
		k += 1


## A round tower standing on `foot` (screen): faceted shafts lit from the left,
## a slit and a lit window, a ring of corbels and a conical roof with a
## pennant. The corner towers of the keep and the curtain wall's use it.
func _draw_tower(canvas: CanvasItem, foot: Vector2, width: float, height: float, variant: int) -> void:
	var body := Rect2(foot.x - width / 2.0, foot.y - height, width, height)
	_stone_rect(canvas, body, style.keep_dark.lightened(0.05), variant)
	# Facets: the lit left third, the shaded right third.
	canvas.draw_rect(Rect2(body.position.x, body.position.y, width * 0.3, height), Color(style.keep_light, 0.28))
	canvas.draw_rect(Rect2(body.end.x - width * 0.3, body.position.y, width * 0.3, height), Color(style.ink, 0.28))
	canvas.draw_rect(body, style.ink, false, OUTLINE)
	# Stone bands.
	for k in 3:
		canvas.draw_rect(Rect2(body.position.x, body.position.y + height * (0.3 + 0.25 * k), width, 4.0),
			Color(style.keep_light, 0.35))
	# A slit and a window glowing gold.
	_poly(canvas, _rect(Rect2(foot.x - 4.0, body.position.y + height * 0.5, 8.0, 34.0)), style.void_color, 1.0)
	_poly(canvas, _rect(Rect2(foot.x - 7.0, body.position.y + height * 0.2, 14.0, 22.0)),
		style.grace_dark.darkened(0.2), 1.0)
	_poly(canvas, _rect(Rect2(foot.x - 3.0, body.position.y + height * 0.2 + 4.0, 6.0, 14.0)), style.grace, 0.0)
	# The roof: a cone of two facets over a ring of corbels.
	var eave_y := body.position.y
	var ov := 10.0
	canvas.draw_rect(Rect2(body.position.x - ov, eave_y - 8.0, width + ov * 2.0, 10.0), style.keep_stone)
	canvas.draw_rect(Rect2(body.position.x - ov, eave_y - 8.0, width + ov * 2.0, 10.0), style.ink, false, 1.5)
	var peak := Vector2(foot.x, eave_y - 8.0 - ROOF_HEIGHT)
	var left := Vector2(body.position.x - ov, eave_y - 8.0)
	var right := Vector2(body.end.x + ov, eave_y - 8.0)
	var roof := style.banner.darkened(0.25)
	_poly(canvas, PackedVector2Array([left, peak, Vector2(foot.x, eave_y - 8.0)]), roof.lightened(0.15))
	_poly(canvas, PackedVector2Array([Vector2(foot.x, eave_y - 8.0), peak, right]), roof.darkened(0.15))
	# Pennant.
	canvas.draw_line(peak, peak + Vector2(0, -34.0), style.iron, 2.5)
	var wave := sin(_tick() * 0.08 + variant) * 3.0
	_poly(canvas, PackedVector2Array([peak + Vector2(0, -34.0), peak + Vector2(26.0, -28.0 + wave),
		peak + Vector2(0, -20.0)]), style.grace, 1.0)


## Two pilasters flanking a gate, topped with a pyramid cap and a lamp, so
## each gate reads as a gatehouse.
func _draw_pilasters(canvas: CanvasItem, door_x: int, foot_y: float) -> void:
	var view_rect := ArenaView.screen_rect(canvas).grow(120.0)
	var half := layout.door_width / 2.0
	for side in [-1.0, 1.0]:
		var x := at(Vector2(door_x + side * (half + PILASTER_WIDTH * 0.5 + 2.0), 0)).x
		if x < view_rect.position.x or x > view_rect.end.x:
			continue
		var r := Rect2(x - PILASTER_WIDTH / 2.0, foot_y - PILASTER_HEIGHT, PILASTER_WIDTH, PILASTER_HEIGHT)
		_stone_rect(canvas, r, style.keep_light, int(door_x) + int(side))
		_poly(canvas, PackedVector2Array([Vector2(r.position.x - 5.0, r.position.y), Vector2(r.end.x + 5.0, r.position.y),
			Vector2(x, r.position.y - 22.0)]), style.keep_light.lightened(0.12))
		canvas.draw_circle(Vector2(x, r.position.y - 28.0), 4.0, style.grace)


func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _draw_banner(canvas: CanvasItem, top_mid: Vector2) -> void:
	var w := 26.0
	var h := 58.0
	var cloth := PackedVector2Array([top_mid + Vector2(-w / 2, 0), top_mid + Vector2(w / 2, 0),
		top_mid + Vector2(w / 2, h), top_mid + Vector2(0, h - 10), top_mid + Vector2(-w / 2, h)])
	_textured(canvas, cloth, "prop_cloth", style.banner)
	var c := top_mid + Vector2(0, h * 0.42)
	_poly(canvas, PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 0), c + Vector2(0, 9),
		c + Vector2(-7, 0)]), style.grace, 1.0)
	canvas.draw_line(top_mid + Vector2(-w / 2 - 4, 0), top_mid + Vector2(w / 2 + 4, 0), style.iron, 3.0)


## The four doors' looks, so nobody mixes them up: the frame's stone, the
## sign board and its trim, the flame of the lights beside the door and the
## icon on the sign. Colors are the ArtStyle's, tinted here.
const DOOR_LOOKS := {
	&"arena": {"label": "SURVIVE", "frame": Color("8a7050"), "board": Color("7a2a2c"), "trim": Color("e8b84a"),
		"flame": Color("e8b84a"), "icon": &"swords"},
	&"duel_pit": {"label": "DUEL PIT", "frame": Color("5b6678"), "board": Color("2c3a52"), "trim": Color("8fd3e8"),
		"flame": Color("6fb4e8"), "icon": &"fists"},
	&"dungeon": {"label": "DUNGEON", "frame": Color("3a3341"), "board": Color("1f1c24"), "trim": Color("6f9a4a"),
		"flame": Color("7bc65a"), "icon": &"skull"},
	&"online": {"label": "ONLINE", "frame": Color("a8b4c8"), "board": Color("2f5f9a"), "trim": Color("ecdfc4"),
		"flame": Color("8fd3e8"), "icon": &"globe"},
}
const SIGN_SIZE := Vector2(176, 38)
## The gate arch model's half width and height (opening plus frame), in pixels.
const GATE_ARCH_HALF := 82.0
const GATE_ARCH_HEIGHT := 106.0
const YARD_WALL_HEIGHT := 128.0
const YARD_LABELS := {&"online": "ONLINE STAGING", &"arena": "SURVIVE STAGING", &"duel_pit": "DUEL PIT STAGING",
	&"dungeon": "STAGING AREA"}
const SIGN_FONT := 24


## A gate in the keep's wall, each one built differently: the Arena's
## sandstone arch with red banners, the Duel Pit's iron gate with chains and
## cold braziers, the Dungeon's dark arch with a raised portcullis and green
## lights, Online's pale gate with a lantern and pennants. It is open: the
## character walks through to the yard behind. A big sign hangs over it.
func _draw_door(canvas: CanvasItem, x: int, id: StringName) -> void:
	var look: Dictionary = DOOR_LOOKS[id]
	var foot := at(Vector2(x, layout.keep_wall.end.y))
	var half := layout.door_width / 2.0
	var spring := DOOR_HEIGHT - half
	var thick := 22.0
	var lit := highlight == id or (highlight == &"gatekeeper" and id == &"dungeon")
	_gate_frame(canvas, foot, half, spring, thick, look.frame)
	match id:
		&"arena":
			_open_leaves(canvas, foot, half, spring, style.wood)
			for side in [-1.0, 1.0]:
				_draw_banner(canvas, foot + Vector2(side * (half + thick + 18), -DOOR_HEIGHT - 6))
		&"duel_pit":
			_open_leaves(canvas, foot, half, spring, style.iron.darkened(0.2))
			for side in [-1.0, 1.0]:
				var top := foot + Vector2(side * (half - 6.0), -DOOR_HEIGHT * 0.92)
				for k in 5:
					canvas.draw_arc(top + Vector2(0, k * 9.0), 4.0, 0.0, TAU, 8, style.iron.lightened(0.2), 2.0)
		&"dungeon":
			# The portcullis raised into the arch.
			var gate_bottom := foot.y - DOOR_HEIGHT * 0.62
			TerrainArt.draw_portcullis(canvas, Rect2(foot.x - half + 4.0, foot.y - DOOR_HEIGHT + 4.0, half * 2.0 - 8.0,
				gate_bottom + 6.0 - (foot.y - DOOR_HEIGHT + 4.0)), style.iron)
		&"online":
			canvas.draw_line(foot + Vector2(0, -DOOR_HEIGHT + 4), foot + Vector2(0, -DOOR_HEIGHT + 24), style.iron, 2.0)
			var lamp := foot + Vector2(0, -DOOR_HEIGHT + 36)
			canvas.draw_circle(lamp, 5.0, look.flame)
			TerrainArt.draw_prop(canvas, "prop_lantern", lamp, Color.WHITE, Vector2.ONE, false)
			for side in [-1.0, 1.0]:
				_draw_pennant(canvas, foot + Vector2(side * (half + thick + 14), -DOOR_HEIGHT - 6), look.board)
	if lit:
		canvas.draw_arc(foot + Vector2(0, -spring), half + thick, PI, TAU, 24, style.grace, 3.0)
	_draw_door_sign(canvas, foot + Vector2(0, -DOOR_HEIGHT - thick - SIGN_SIZE.y / 2.0 - 8.0), look, lit)
	if id == &"dungeon" or id == &"duel_pit":
		for side in [-1.0, 1.0]:
			_draw_torch(canvas, foot + Vector2(side * (half + thick + 18), -DOOR_HEIGHT * 0.45), int(side * 7 + x), look.flame)


## The gate's frame: two pillars and an arch over them, thick `t`, with the
## opening left empty.
func _gate_frame(canvas: CanvasItem, foot: Vector2, half: float, spring: float, t: float, color: Color) -> void:
	# The cut-stone arch model, stretched when the door is not the model's size.
	var scale := Vector2((half + t) / GATE_ARCH_HALF, (spring + half + t) / GATE_ARCH_HEIGHT)
	TerrainArt.draw_prop(canvas, "prop_gate_arch", foot, color, scale)


## The two leaves of a double door swung open against the wall.
func _open_leaves(canvas: CanvasItem, foot: Vector2, half: float, spring: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		var hinge := foot + Vector2(side * half, 0)
		var leaf := PackedVector2Array([hinge, hinge + Vector2(side * 14, 4), hinge + Vector2(side * 14, -spring + 4),
			hinge + Vector2(0, -spring)])
		_textured(canvas, leaf, "prop_wood_face", color)


func _draw_pennant(canvas: CanvasItem, top: Vector2, color: Color) -> void:
	canvas.draw_line(top, top + Vector2(0, 60), style.iron, 3.0)
	_poly(canvas, PackedVector2Array([top + Vector2(0, 2), top + Vector2(26, 12), top + Vector2(0, 24)]), color, 1.0)


## The sign: a wide board with a trim, an icon on the left and the name in
## big letters (it stays readable on a phone). It lights up with the door.
func _draw_door_sign(canvas: CanvasItem, center: Vector2, look: Dictionary, lit: bool) -> void:
	var board := Rect2(center - SIGN_SIZE / 2.0, SIGN_SIZE)
	_textured(canvas, _rect(board), "prop_wood_top", look.board)
	var trim: Color = style.grace if lit else look.trim
	canvas.draw_rect(board.grow(-3), trim, false, 2.0)
	for corner in [board.position, Vector2(board.end.x, board.position.y), board.end, Vector2(board.position.x, board.end.y)]:
		canvas.draw_circle(corner + (board.get_center() - corner).normalized() * 5.0, 2.0, trim)
	_draw_door_icon(canvas, Vector2(board.position.x + 22, center.y), look.icon, trim)
	_centered(canvas, Vector2(center.x + 14, center.y + 8), look.label, SIGN_FONT, style.bone if not lit else style.grace_pale)


## The sign's icon, in a few strokes: crossed swords, two fists, a skull or a globe.
func _draw_door_icon(canvas: CanvasItem, c: Vector2, kind: StringName, color: Color) -> void:
	match kind:
		&"swords":
			for side in [-1.0, 1.0]:
				canvas.draw_line(c + Vector2(-9 * side, 11), c + Vector2(10 * side, -11), color, 3.0)
				canvas.draw_line(c + Vector2(-6 * side - 4, 5), c + Vector2(-6 * side + 4, 5) + Vector2(0, 0), color, 2.0)
		&"fists":
			for side in [-1.0, 1.0]:
				var f := c + Vector2(side * 8, 0)
				canvas.draw_circle(f, 7.0, color)
				canvas.draw_rect(Rect2(f + Vector2(-5 if side < 0 else -2, -9), Vector2(7, 4)), style.ink)
		&"skull":
			canvas.draw_circle(c + Vector2(0, -3), 10.0, color)
			canvas.draw_rect(Rect2(c + Vector2(-6, 4), Vector2(12, 8)), color)
			for side in [-1.0, 1.0]:
				canvas.draw_circle(c + Vector2(side * 4, -3), 2.6, style.ink)
			canvas.draw_line(c + Vector2(-2, 7), c + Vector2(-2, 12), style.ink, 1.0)
			canvas.draw_line(c + Vector2(2, 7), c + Vector2(2, 12), style.ink, 1.0)
		&"globe":
			canvas.draw_arc(c, 11.0, 0.0, TAU, 20, color, 2.5)
			canvas.draw_line(c + Vector2(-11, 0), c + Vector2(11, 0), color, 2.0)
			canvas.draw_arc(c, 11.0, -PI / 2.0, PI / 2.0, 10, color, 0.0)
			canvas.draw_arc(c + Vector2(-5, 0), 8.0, -PI / 2.0, PI / 2.0, 10, color, 2.0)
			canvas.draw_arc(c + Vector2(5, 0), 8.0, PI / 2.0, 3.0 * PI / 2.0, 10, color, 2.0)


func _draw_torch(canvas: CanvasItem, at_point: Vector2, seed: int, flame_color := Color.TRANSPARENT) -> void:
	TerrainArt.draw_prop(canvas, "prop_torch", at_point, Color.WHITE, Vector2.ONE, false)
	var t: int = view.sim.tick if view.sim else 0
	var flicker := sin(t * 0.3 + seed) * 2.0
	var flame := PackedVector2Array([at_point + Vector2(-6, 0), at_point + Vector2(-3, -10 - flicker),
		at_point + Vector2(0, -20 - flicker), at_point + Vector2(4, -9), at_point + Vector2(6, 0)])
	var fire := style.grace if flame_color.a == 0.0 else flame_color
	canvas.draw_circle(at_point - Vector2(0, 8), 18.0, Color(fire, 0.12))
	_poly(canvas, flame, fire, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([at_point + Vector2(-3, 0), at_point + Vector2(0, -10 - flicker),
		at_point + Vector2(3, 0)]), style.grace_pale)


## The well: a ring of stones, dark water, two posts and a little roof.
func _draw_well(canvas: CanvasItem) -> void:
	var r := Rect2(layout.well)
	var c := at(r.get_center())
	var rx := r.size.x / 2.0
	var ry := r.size.y / 2.0 * ArenaView.Y_SCALE
	var up := Vector2(0, -WELL_HEIGHT)
	# The stone ring is a low-poly model; the water lies in its hollow.
	TerrainArt.draw_prop(canvas, "prop_well_ring", c, style.keep_stone.lightened(0.1), Vector2(rx / 55.0, ry / 27.5))
	var water := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		water.append(c + up + Vector2(cos(a) * rx * 0.72, sin(a) * ry * 0.72))
	_poly(canvas, water, style.water, 1.0)
	# Posts and roof.
	for side in [-1.0, 1.0]:
		var foot := c + up + Vector2(side * rx * 0.86, 0)
		_beam(canvas, foot, foot - Vector2(0, WELL_ROOF_HEIGHT - WELL_HEIGHT), style.wood, 5.0, "prop_wood_face")
	var peak := c - Vector2(0, WELL_ROOF_HEIGHT + 22)
	var eave := c.y - WELL_ROOF_HEIGHT
	_textured(canvas, PackedVector2Array([Vector2(c.x - rx - 10, eave + 6), peak, Vector2(c.x + rx + 10, eave + 6)]),
		"prop_wood_top", style.wood_dark)
	_beam(canvas, Vector2(c.x - rx * 0.86, eave + 16), Vector2(c.x + rx * 0.86, eave + 16), style.wood_light, 4.0)


## The Armory: a timber pavilion on a stone plinth, open to the front. A
## weapon rack of swords and a spear leans on the back wall to the left, an
## armor stand (helm and breastplate on a post) stands to the right, the
## account's chest sits between them, and a crossed-swords plaque is on the
## roof's fascia. The roof is drawn last, over the rest; the
## whole building glows while the character stands at it.
func _draw_armory(canvas: CanvasItem) -> void:
	var r := Rect2(layout.armory)
	_block(canvas, r, ARMORY_PLINTH, style.keep_light, style.keep_stone, 0.5)
	var fl := at(Vector2(r.position.x, r.end.y)) - Vector2(0, ARMORY_PLINTH)
	var fr := at(r.end) - Vector2(0, ARMORY_PLINTH)
	var bl := at(r.position) - Vector2(0, ARMORY_PLINTH)
	var br := at(Vector2(r.end.x, r.position.y)) - Vector2(0, ARMORY_PLINTH)
	var up := Vector2(0, -ARMORY_HEIGHT)
	# The back wall (dark planks) and the side walls' shadows.
	TerrainArt.draw_wood_face(canvas, Rect2(bl.x, bl.y - ARMORY_HEIGHT, br.x - bl.x, ARMORY_HEIGHT), style.wood_dark)
	canvas.draw_rect(Rect2(bl.x, bl.y - ARMORY_HEIGHT, br.x - bl.x, ARMORY_HEIGHT), style.ink, false, OUTLINE)
	var width := br.x - bl.x
	# The weapon rack on the left (swords and a spear) and, on the right, the
	# armor stand with a breastplate and a helm and a round shield: low-poly models.
	TerrainArt.draw_prop(canvas, "prop_weapon_rack", Vector2(bl.x + width * 0.08 + 30.0, bl.y - 2.0), Color.WHITE,
		Vector2.ONE, false)
	var stand := Vector2(br.x - width * 0.2, bl.y - 2.0)
	TerrainArt.draw_prop(canvas, "prop_armor_stand", stand, Color.WHITE, Vector2.ONE, false)
	TerrainArt.draw_prop(canvas, "prop_round_shield", stand + Vector2(34, -22), Color.WHITE, Vector2.ONE, false)
	# The account's chest in the middle, on the plinth: the low-poly chest.
	TerrainArt.draw_chest(canvas, Vector2((fl.x + fr.x) / 2.0, fl.y - 14.0), false)
	# The front posts and the roof: a slab of shingles over the whole
	# footprint (its far edge reads as the ridge), a fascia along the front
	# and a plaque.
	for corner in [fl, fr]:
		_beam(canvas, corner, corner + up, style.wood, 8.0, "prop_wood_face")
	var over := Vector2(14, 0)
	var roof := PackedVector2Array([fl + up - over, fr + up + over, br + up + over - Vector2(0, 14), bl + up - over - Vector2(0, 14)])
	_textured(canvas, roof, "prop_wood_top", style.wood_dark)
	_textured(canvas, PackedVector2Array([fl + up - over, fr + up + over, fr + up + over + Vector2(0, 10), fl + up - over + Vector2(0, 10)]),
		"prop_wood_top", style.wood)
	# A red plaque with crossed swords on the fascia.
	var mid := (fl.x + fr.x) / 2.0
	var plaque := Rect2(Vector2(mid - 16, fl.y - ARMORY_HEIGHT - 1), Vector2(32, 18))
	_textured(canvas, _rect(plaque), "prop_cloth", style.health.darkened(0.25), 1.5)
	TerrainArt.draw_prop(canvas, "prop_crossed_swords", Vector2(plaque.get_center().x, plaque.end.y - 1.0), Color.WHITE,
		Vector2.ONE, false)
	if highlight == &"armory":
		var outline := PackedVector2Array([fl, fr, fr + up, br + up, bl + up, fl + up, fl])
		canvas.draw_polyline(outline, style.grace, 2.5)


## The Kingdom Bank (2026-10-25, new art: it was a chest): a stone strongroom
## with a gabled slate roof, a teller's window behind an iron grille on the
## left, a round iron vault door on the right and a gold coin on a hanging
## sign. Nothing like the Armory's timber pavilion: this one is the Kingdom's,
## the Armory is the account's. The whole building glows while the character
## stands at it.
func _draw_kingdom_bank(canvas: CanvasItem) -> void:
	var r := Rect2(layout.kingdom_bank)
	_block(canvas, r, BANK_HEIGHT, style.keep_light, style.keep_stone, 1.25)
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var w := fr.x - fl.x
	var up := Vector2(0, -BANK_HEIGHT)
	# Stone courses on the front.
	for k in range(1, 6):
		var y := fl.y - BANK_HEIGHT * k / 6.0
		canvas.draw_line(Vector2(fl.x, y), Vector2(fr.x, y), Color(style.ink, 0.28), 1.5)
	# A gable of slate over the front, and a cornice under it.
	var peak := Vector2((fl.x + fr.x) / 2.0, fl.y - BANK_HEIGHT - BANK_GABLE)
	_textured(canvas, PackedVector2Array([fl + up - Vector2(6, 0), fr + up + Vector2(6, 0), peak]), "prop_slate",
		style.keep_stone.darkened(0.45))
	_textured(canvas, PackedVector2Array([fl + up - Vector2(6, 0), fr + up + Vector2(6, 0), fr + up + Vector2(6, 8),
		fl + up + Vector2(-6, 8)]), "prop_slate", style.keep_stone.darkened(0.25))
	# Two pale columns at the corners.
	for x in [fl.x + 6.0, fr.x - 6.0]:
		canvas.draw_line(Vector2(x, fl.y), Vector2(x, fl.y + up.y), style.ink, 11.0)
		canvas.draw_line(Vector2(x, fl.y), Vector2(x, fl.y + up.y), style.bone.darkened(0.1), 8.0)
	# The teller's window: an arch of dark with an iron grille, a ledge below.
	var win := Rect2(Vector2(fl.x + w * 0.14, fl.y - 56.0), Vector2(w * 0.3, 38.0))
	_poly(canvas, _rect(win), style.ink.lightened(0.05), 2.0)
	# The teller behind the grille, flipping a coin from hand to hand.
	_draw_teller(canvas, win)
	TerrainArt.draw_stretched(canvas, "prop_grille", win, style.iron)
	_textured(canvas, _rect(Rect2(win.position + Vector2(-4, win.size.y), Vector2(win.size.x + 8, 6))), "prop_wood_top",
		style.wood_light, 1.5)
	# The vault door: a round iron door with a gold ring, three spokes and a hub.
	var door := Vector2(fl.x + w * 0.74, fl.y - 36.0)
	TerrainArt.draw_prop(canvas, "prop_vault_door", door, Color.WHITE, Vector2.ONE, false)
	# The sign: a gold coin on a hanging board.
	var sign_c := Vector2((fl.x + fr.x) / 2.0, fl.y - BANK_HEIGHT - 8.0)
	_textured(canvas, _rect(Rect2(sign_c + Vector2(-17, -6), Vector2(34, 22))), "prop_wood_top", style.wood_dark, 1.5)
	canvas.draw_circle(sign_c + Vector2(0, 5), 8.0, style.grace)
	canvas.draw_arc(sign_c + Vector2(0, 5), 8.0, 0.0, TAU, 14, style.ink, 1.5)
	canvas.draw_line(sign_c + Vector2(0, 0), sign_c + Vector2(0, 10), style.ink, 1.5)
	if highlight == &"kingdom_bank":
		var outline := PackedVector2Array([fl, fr, fr + up, peak, fl + up, fl])
		canvas.draw_polyline(outline, style.grace, 2.5)


## The bank's teller in the window: a green visor, and a coin tossed in an arc.
func _draw_teller(canvas: CanvasItem, win: Rect2) -> void:
	if not ArenaView.screen_rect(canvas).grow(NPC_CULL).has_point(win.get_center()):
		return
	var t := _tick()
	var mid := win.get_center().x
	var base := win.end.y
	canvas.draw_circle(Vector2(mid, base - 24), 7.0, style.bone.darkened(0.15))
	canvas.draw_rect(Rect2(Vector2(mid - 8, base - 28), Vector2(16, 4)), style.grace_dark, true)
	canvas.draw_rect(Rect2(Vector2(mid - 10, base - 16), Vector2(20, 16)), style.banner.darkened(0.3), true)
	var n := float(t % 60) / 60.0
	var flip := Vector2(lerpf(-9.0, 9.0, n), -sin(PI * n) * 12.0)
	var coin := Vector2(mid, base - 8) + flip
	canvas.draw_circle(coin, 3.0, style.grace)
	canvas.draw_circle(coin, 1.2, style.grace_pale)


## The Gemsmith: a hooded figure in a deep violet robe holding up a glowing
## gem, behind the counter.
func _draw_gemsmith(canvas: CanvasItem) -> void:
	var r := Rect2(layout.gemsmith)
	# Drawn a third bigger than a plain figure, so he shows over the counter.
	if not _npc_begin(canvas, &"gemsmith", Vector2(r.get_center().x, r.position.y - 4), GEMSMITH_SCALE):
		return
	var t := _tick()
	var feet := Vector2.ZERO
	var robe := style.parry_magic.darkened(0.55)
	var lit := highlight == &"gemsmith"
	# He turns the gem to the light now and then and leans in to look at it.
	var look := NpcMotion.act(&"gemsmith", t)
	_poly(canvas, PackedVector2Array([feet + Vector2(-26, 0), feet + Vector2(-16, -62), feet + Vector2(16, -62),
		feet + Vector2(26, 0)]), robe)
	canvas.draw_line(feet + Vector2(0, -2), feet + Vector2(0, -60), robe.darkened(0.35), 2.0)
	# The hood, a dark face in it and two glinting eyes that follow the gem.
	var head := feet + Vector2(2.0 * look, -78 + NpcMotion.greet(t, lit) + 2.0 * look)
	_poly(canvas, PackedVector2Array([head + Vector2(-17, 12), head + Vector2(-12, -10), head + Vector2(0, -22),
		head + Vector2(12, -10), head + Vector2(17, 12)]), robe.lightened(0.1))
	canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(-9, 8), head + Vector2(-8, -6), head + Vector2(8, -6),
		head + Vector2(9, 8)]), style.ink)
	var glance := Vector2(1.5 * look, 0.0)
	canvas.draw_circle(head + Vector2(-4, 0) + glance, 1.8, style.grace_pale)
	canvas.draw_circle(head + Vector2(4, 0) + glance, 1.8, style.grace_pale)
	# A gem held up in the right hand, faceted and glowing; it floats, turns and
	# pulses, and glints when he inspects it.
	var hand := feet + Vector2(30 - 6.0 * look, -52 + sin(t * 0.04) * 2.0 - 4.0 * look)
	canvas.draw_line(feet + Vector2(16, -56), hand, robe.lightened(0.1), 5.0)
	var gem := hand + Vector2(0, -16)
	var pulse := 0.5 + 0.5 * sin(t * 0.08)
	var glow := Color(style.mana, (0.35 if lit else 0.18) + 0.1 * pulse + 0.15 * look)
	canvas.draw_circle(gem, (17.0 if lit else 13.0) + 2.0 * pulse + 3.0 * look, glow)
	var half := 2.0 + 6.0 * absf(cos(t * 0.045))
	_poly(canvas, PackedVector2Array([gem + Vector2(0, -10), gem + Vector2(half, 0), gem + Vector2(0, 10),
		gem + Vector2(-half, 0)]), style.mana.lightened(0.2), 1.5)
	canvas.draw_line(gem + Vector2(0, -10), gem + Vector2(0, 10), style.parry, 1.0)
	canvas.draw_line(gem + Vector2(-half, 0), gem + Vector2(half, 0), style.parry, 1.0)
	if look > 0.2:
		_star(canvas, gem + Vector2(7, -9), 2.0 + 4.0 * look, style.grace_pale)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Gemsmith's counter: wood, with a few gems on show and a lit rim while
## the character stands at it.
func _draw_gemsmith_counter(canvas: CanvasItem) -> void:
	var r := Rect2(layout.gemsmith)
	_block(canvas, r, 34.0, style.wood_light, style.wood, 0.0, true)
	var front_left := at(Vector2(r.position.x, r.end.y))
	var front_right := at(r.end)
	var top_y := front_left.y - 34.0
	var gems := [style.health, style.stamina, style.mana, style.grace, style.parry_magic]
	for k in gems.size():
		var x: float = lerpf(front_left.x + 14.0, front_right.x - 14.0, k / float(gems.size() - 1))
		var g := Vector2(x, top_y - 6.0)
		_poly(canvas, PackedVector2Array([g + Vector2(0, -6), g + Vector2(5, 0), g + Vector2(0, 5), g + Vector2(-5, 0)]),
			gems[k], 1.2)
	if highlight == &"gemsmith":
		var back_left := at(r.position) - Vector2(0, 34.0)
		var back_right := at(Vector2(r.end.x, r.position.y)) - Vector2(0, 34.0)
		canvas.draw_polyline(PackedVector2Array([front_left, front_left - Vector2(0, 34.0), back_left, back_right,
			front_right - Vector2(0, 34.0), front_right]), style.grace, 2.5)


## The Celestial Blacksmith: a broad smith in a leather apron over a soot
## grey tunic, a headband and a short beard, bare forearms, a hammer raised in
## one hand and swinging down every 90 ticks, behind his counter.
func _draw_blacksmith(canvas: CanvasItem) -> void:
	var r := Rect2(layout.blacksmith)
	if not _npc_begin(canvas, &"blacksmith", Vector2(r.get_center().x, r.position.y - 4), BLACKSMITH_SCALE):
		return
	var feet := Vector2.ZERO
	var tunic := style.iron.darkened(0.25)
	var skin := style.bone.darkened(0.2)
	var lit := highlight == &"blacksmith"
	var t := _tick()
	_poly(canvas, PackedVector2Array([feet + Vector2(-25, 0), feet + Vector2(-22, -62), feet + Vector2(22, -62),
		feet + Vector2(25, 0)]), tunic)
	# The leather apron from the chest down, with its neck strap and a belt.
	_poly(canvas, PackedVector2Array([feet + Vector2(-16, 0), feet + Vector2(-14, -52), feet + Vector2(14, -52),
		feet + Vector2(16, 0)]), style.wood_dark)
	canvas.draw_line(feet + Vector2(-9, -52), feet + Vector2(-5, -62), style.wood_dark, 2.5)
	canvas.draw_line(feet + Vector2(9, -52), feet + Vector2(5, -62), style.wood_dark, 2.5)
	canvas.draw_line(feet + Vector2(-17, -24), feet + Vector2(17, -24), style.wood_light, 3.0)
	canvas.draw_rect(Rect2(feet + Vector2(-4, -35), Vector2(8, 7)), style.wood, true)
	# The head: a headband, eyes and a short beard; it dips with each blow.
	var head := feet + Vector2(0, -74 + NpcMotion.greet(t, lit) + (2.0 if t % 90 >= 76 and t % 90 < 80 else 0.0))
	canvas.draw_circle(head, 11.0, skin)
	canvas.draw_arc(head, 11.0, 0.0, TAU, 20, style.ink, OUTLINE)
	canvas.draw_line(head + Vector2(-11, -4), head + Vector2(11, -4), style.banner, 3.5)
	canvas.draw_circle(head + Vector2(-4, 0), 1.6, style.ink)
	canvas.draw_circle(head + Vector2(4, 0), 1.6, style.ink)
	_poly(canvas, PackedVector2Array([head + Vector2(-9, 3), head + Vector2(9, 3), head + Vector2(6, 12),
		head + Vector2(0, 15), head + Vector2(-6, 12)]), style.wood_dark, 1.5)
	# The tongs arm rests on the anvil; the hammer arm swings: up for most of the
	# beat, then down onto the anvil, where the sparks fly.
	var beat := t % 90
	var swing := 1.0 if beat < 70 else 1.0 - (beat - 70) / 6.0 if beat < 76 else 0.0
	swing = clampf(swing, 0.0, 1.0)
	canvas.draw_line(feet + Vector2(-18, -56), feet + Vector2(-12, -38), skin, 6.0)
	var hand := feet + Vector2(20, -58).lerp(feet + Vector2(12, -38), 1.0 - swing)
	canvas.draw_line(feet + Vector2(19, -58), hand, skin, 6.0)
	var head_end := hand + Vector2(10.0 * swing + 4.0, -18.0 * swing + 4.0)
	canvas.draw_line(hand, head_end, style.wood_light, 4.0)
	canvas.draw_rect(Rect2(head_end - Vector2(7, 5), Vector2(14, 10)), style.iron.lightened(0.2), true)
	if beat >= 76 and beat < 84:
		for k in 4:
			var a: float = -PI * (0.15 + 0.2 * k) - (beat - 76) * 0.05
			var spark := feet + Vector2(-4, -36) + Vector2(cos(a), sin(a)) * (4.0 + (beat - 76) * 2.5)
			canvas.draw_circle(spark, 1.6, style.grace_pale)
	if lit:
		canvas.draw_arc(head, 16.0, 0.0, TAU, 24, Color(style.grace, 0.8), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A small four-pointed star at `c`.
func _star(canvas: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.3, -r * 0.3), c + Vector2(r, 0),
		c + Vector2(r * 0.3, r * 0.3), c + Vector2(0, r), c + Vector2(-r * 0.3, r * 0.3), c + Vector2(-r, 0),
		c + Vector2(-r * 0.3, -r * 0.3)]), color)


## The Celestial Blacksmith's counter: pale stone with a gold rim, an anvil
## between a Jewel of Power and one of Chaos, and a lit edge while the character
## stands at it.
func _draw_blacksmith_counter(canvas: CanvasItem) -> void:
	var r := Rect2(layout.blacksmith)
	_block(canvas, r, 34.0, style.bone.darkened(0.12), style.bone.darkened(0.42), 0.5)
	var front_left := at(Vector2(r.position.x, r.end.y))
	var front_right := at(r.end)
	var top_y := front_left.y - 34.0
	canvas.draw_line(Vector2(front_left.x, top_y + 3.0), Vector2(front_right.x, top_y + 3.0), style.grace, 2.0)
	var jewels := [style.grace, style.parry, style.parry_magic]
	# The anvil at the counter's heart: a block base, a waist and a horned top.
	var middle: float = (front_left.x + front_right.x) / 2.0
	var steel := style.iron.lightened(0.1)
	_poly(canvas, PackedVector2Array([Vector2(middle - 11, top_y), Vector2(middle - 8, top_y - 7), Vector2(middle + 8, top_y - 7),
		Vector2(middle + 11, top_y)]), steel.darkened(0.2))
	_poly(canvas, PackedVector2Array([Vector2(middle - 5, top_y - 7), Vector2(middle - 4, top_y - 11), Vector2(middle + 4, top_y - 11),
		Vector2(middle + 5, top_y - 7)]), steel.darkened(0.1))
	_poly(canvas, PackedVector2Array([Vector2(middle - 17, top_y - 11), Vector2(middle - 17, top_y - 15), Vector2(middle + 11, top_y - 15),
		Vector2(middle + 14, top_y - 11)]), steel.lightened(0.12))
	for k in [0, 2]:
		var x: float = lerpf(front_left.x + 20.0, front_right.x - 20.0, k / float(jewels.size() - 1))
		var g := Vector2(x, top_y - 6.0)
		canvas.draw_circle(g + Vector2(0, 3), 7.0, Color(style.banner, 0.9))
		_poly(canvas, PackedVector2Array([g + Vector2(0, -7), g + Vector2(5, -2), g + Vector2(3, 4), g + Vector2(-3, 4),
			g + Vector2(-5, -2)]), jewels[k], 1.2)
	if highlight == &"blacksmith":
		var back_left := at(r.position) - Vector2(0, 34.0)
		var back_right := at(Vector2(r.end.x, r.position.y)) - Vector2(0, 34.0)
		canvas.draw_polyline(PackedVector2Array([front_left, front_left - Vector2(0, 34.0), back_left, back_right,
			front_right - Vector2(0, 34.0), front_right]), style.grace, 2.5)


## The Trainer: a broad figure in a red tunic with a headband and a scar,
## arms crossed, a wooden practice sword at his belt, behind his rack.
func _draw_trainer(canvas: CanvasItem) -> void:
	var r := Rect2(layout.trainer)
	if not _npc_begin(canvas, &"trainer", Vector2(r.get_center().x, r.position.y - 4), BLACKSMITH_SCALE):
		return
	var t := _tick()
	var swing := NpcMotion.act(&"trainer", t)
	var lit := highlight == &"trainer"
	var feet := Vector2.ZERO
	var tunic := style.banner
	_poly(canvas, PackedVector2Array([feet + Vector2(-24, 0), feet + Vector2(-20, -62), feet + Vector2(20, -62),
		feet + Vector2(24, 0)]), tunic)
	canvas.draw_line(feet + Vector2(-23, -24), feet + Vector2(23, -24), style.wood_dark, 4.0)
	# Arms crossed over the chest.
	canvas.draw_line(feet + Vector2(-19, -50), feet + Vector2(8, -38), style.bone.darkened(0.15), 6.0)
	canvas.draw_line(feet + Vector2(19, -50), feet + Vector2(-8, -38), style.bone.darkened(0.15), 6.0)
	var head := feet + Vector2(0, -74 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 11.0, style.bone.darkened(0.1))
	canvas.draw_arc(head, 11.0, 0.0, TAU, 20, style.ink, OUTLINE)
	canvas.draw_line(head + Vector2(-11, -4), head + Vector2(11, -4), style.grace, 3.5)
	# The headband's tail flutters.
	canvas.draw_line(head + Vector2(8, -4), head + Vector2(16, 2 + 2.0 * sin(t * 0.12)), style.grace, 2.5)
	canvas.draw_circle(head + Vector2(-4, 1), 1.6, style.ink)
	canvas.draw_circle(head + Vector2(4, 1), 1.6, style.ink)
	canvas.draw_line(head + Vector2(-6, 6), head + Vector2(6, 6), style.ink, 1.5)
	# The practice sword at his belt; now and then he draws it and cuts the air.
	var grip := feet + Vector2(24, -22)
	var tip := grip + Vector2(10, -36).rotated(swing * 1.5 - 0.3 * swing * swing)
	canvas.draw_line(grip, tip, style.wood_light, 5.0)
	canvas.draw_line(grip + Vector2(-4, -6), grip + Vector2(6, -4), style.wood_dark, 4.0)
	if swing > 0.5:
		canvas.draw_arc(grip, 38.0, -PI * 0.5, -PI * 0.5 + swing * 1.2, 8, Color(style.bone, 0.5), 2.0)
	if lit:
		canvas.draw_arc(head, 16.0, 0.0, TAU, 24, Color(style.grace, 0.8), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Combat Master: a lean, scarred fighter in a pale gi with a black belt
## and a red sash, hands wrapped, hair in a topknot, in a low fighting stance
## beside a wooden striking post. He sways on his feet; now and then he
## throws a punch, the post shudders and a ring of force rolls out. While the
## character stands by him he raises a fist in greeting.
func _draw_combat_master(canvas: CanvasItem) -> void:
	var r := Rect2(layout.combat_master)
	if not _npc_begin(canvas, &"combat_master", Vector2(r.get_center().x, r.end.y), BLACKSMITH_SCALE):
		return
	var t := _tick()
	var lit := highlight == &"combat_master"
	var punch := NpcMotion.act(&"combat_master", t)
	var sway := NpcMotion.sway(&"combat_master", t, 0.04)
	var feet := Vector2.ZERO
	var gi := style.bone.lightened(0.18)
	var gi_shade := style.bone.darkened(0.12)
	var skin := style.bone.darkened(0.1)
	# The striking post to his right: a thick wooden pole on a stone foot, with a
	# padded rope wrap. It shudders when he hits it.
	var shake := punch * 2.5 * sin(t * 1.4)
	var post := feet + Vector2(46, 0)
	_poly(canvas, PackedVector2Array([post + Vector2(-9, 0), post + Vector2(-7, -8), post + Vector2(7, -8), post + Vector2(9, 0)]),
		style.iron)
	_poly(canvas, PackedVector2Array([post + Vector2(-5 + shake, -8), post + Vector2(-4 + shake * 1.4, -62),
		post + Vector2(4 + shake * 1.4, -62), post + Vector2(5 + shake, -8)]), style.wood)
	for k in 3:
		var wy := -26.0 - k * 9.0
		canvas.draw_line(post + Vector2(-5 + shake * 1.1, wy), post + Vector2(5 + shake * 1.1, wy), style.bone.darkened(0.3), 3.0)
	# Legs: a wide stance, the knees bent, the weight moving a little.
	var hip := feet + Vector2(sway * 1.5, -26)
	_poly(canvas, PackedVector2Array([hip + Vector2(-6, 0), feet + Vector2(-22, -3), feet + Vector2(-14, 0), hip + Vector2(-1, 3)]), gi_shade)
	_poly(canvas, PackedVector2Array([hip + Vector2(6, 0), feet + Vector2(20, -3), feet + Vector2(12, 0), hip + Vector2(1, 3)]), gi_shade)
	canvas.draw_line(feet + Vector2(-24, -1), feet + Vector2(-12, -1), style.ink, 3.0)
	canvas.draw_line(feet + Vector2(10, -1), feet + Vector2(22, -1), style.ink, 3.0)
	# Torso: a wrap-over gi, the black belt and the red sash with its tails.
	var chest := feet + Vector2(sway * 1.5 + punch * 4.0, -40)
	_poly(canvas, PackedVector2Array([hip + Vector2(-11, 0), chest + Vector2(-13, -16), chest + Vector2(13, -16), hip + Vector2(11, 0)]), gi)
	canvas.draw_line(chest + Vector2(-9, -16), hip + Vector2(5, 0), gi_shade, 2.5)
	canvas.draw_line(chest + Vector2(9, -16), hip + Vector2(-5, 0), gi_shade, 2.5)
	canvas.draw_line(hip + Vector2(-12, -2), hip + Vector2(12, -2), style.ink, 5.0)
	canvas.draw_line(hip + Vector2(10, -1), hip + Vector2(16 + 2.0 * sin(t * 0.1), 11), style.banner, 3.0)
	canvas.draw_line(hip + Vector2(8, -1), hip + Vector2(11 + 2.0 * sin(t * 0.1 + 1.0), 12), style.banner, 3.0)
	canvas.draw_line(hip + Vector2(-12, -7), hip + Vector2(12, -7), style.banner, 3.5)
	# The head with its topknot, scar and a calm face.
	var head := chest + Vector2(sway * 0.5 + punch * 3.0, -26 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 10.0, skin)
	canvas.draw_arc(head, 10.0, 0.0, TAU, 20, style.ink, OUTLINE)
	canvas.draw_circle(head + Vector2(0, -12), 4.5, style.ink)
	canvas.draw_arc(head, 10.5, PI * 1.05, PI * 1.95, 12, style.ink, 3.5)
	canvas.draw_line(head + Vector2(-9, -3), head + Vector2(9, -3), style.banner, 3.0)
	canvas.draw_line(head + Vector2(-8, -3), head + Vector2(-13 - 2.0 * sin(t * 0.12), 2), style.banner, 2.5)
	canvas.draw_line(head + Vector2(3, -2), head + Vector2(6, 5), style.banner.darkened(0.3), 1.5)
	var blink := 0.4 if t % 170 < 6 else 1.5
	canvas.draw_circle(head + Vector2(-4, 1), blink, style.ink)
	canvas.draw_circle(head + Vector2(4, 1), blink, style.ink)
	canvas.draw_line(head + Vector2(-4, 6), head + Vector2(4, 6), style.ink, 1.5)
	# Arms. Guard up when idle; the front fist drives toward the post on the punch;
	# raised in greeting while the character is at him.
	var shoulder_front := chest + Vector2(12, -12)
	var shoulder_back := chest + Vector2(-12, -12)
	var guard_back := shoulder_back + Vector2(-8, 6 - sway * 2.0)
	var fist_front := shoulder_front + Vector2(10 + punch * 24.0, 8 - punch * 8.0 + sway * 2.0)
	if lit:
		fist_front = shoulder_front + Vector2(6, -22 + sin(t * 0.3) * 3.0)
	canvas.draw_line(shoulder_back, guard_back, gi, 6.5)
	canvas.draw_line(shoulder_back, guard_back, style.ink, 1.0)
	canvas.draw_circle(guard_back, 4.5, style.bone.darkened(0.35))
	canvas.draw_line(shoulder_front, fist_front, gi, 6.5)
	canvas.draw_circle(fist_front, 4.8, style.bone.darkened(0.35))
	canvas.draw_arc(fist_front, 4.8, 0.0, TAU, 10, style.ink, 1.5)
	# The punch's ring of force and the post's impact flash.
	if punch > 0.35:
		var ring := (punch - 0.35) * 26.0
		canvas.draw_arc(post + Vector2(-5, -42), 6.0 + ring, -PI * 0.65, PI * 0.65, 12, Color(style.grace, 0.7 * punch), 2.5)
		canvas.draw_arc(post + Vector2(-5, -42), 3.0 + ring * 0.5, -PI * 0.65, PI * 0.65, 8, Color(style.bone, 0.6 * punch), 1.5)
	if lit:
		canvas.draw_arc(head, 15.0, 0.0, TAU, 24, Color(style.grace, 0.8), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Helper: a small, friendly figure in a green hooded robe holding an open
## book, standing on his own (nothing is solid).
func _draw_helper(canvas: CanvasItem) -> void:
	var r := Rect2(layout.helper)
	if not _npc_begin(canvas, &"helper", Vector2(r.get_center().x, r.end.y), BLACKSMITH_SCALE):
		return
	var t := _tick()
	var lit := highlight == &"helper"
	var feet := Vector2.ZERO
	var robe := style.grace_dark
	_poly(canvas, PackedVector2Array([feet + Vector2(-20, 0), feet + Vector2(-14, -56), feet + Vector2(14, -56),
		feet + Vector2(20, 0)]), robe)
	canvas.draw_line(feet + Vector2(-19, -22), feet + Vector2(19, -22), style.wood_dark, 4.0)
	var head := feet + Vector2(0, -68 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 11.0, style.bone.darkened(0.1))
	canvas.draw_arc(head, 11.0, 0.0, TAU, 20, style.ink, OUTLINE)
	# The hood over the head.
	canvas.draw_arc(head, 13.0, PI, TAU, 16, robe, 6.0)
	# His eyes drift along the page, and he blinks.
	var read := NpcMotion.sway(&"helper", t, 0.05) * 2.0
	var eye_h := 0.4 if t % 150 < 6 else 1.6
	canvas.draw_circle(head + Vector2(-4 + read, 1), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(4 + read, 1), eye_h, style.ink)
	canvas.draw_arc(head + Vector2(0, 3), 5.0, 0.2, PI - 0.2, 8, style.ink, 1.5)
	# The open book in his hands.
	var book := feet + Vector2(0, -38)
	_poly(canvas, PackedVector2Array([book + Vector2(-16, 0), book + Vector2(0, -5), book + Vector2(16, 0),
		book + Vector2(16, 12), book + Vector2(0, 7), book + Vector2(-16, 12)]), style.bone)
	canvas.draw_line(book + Vector2(0, -5), book + Vector2(0, 7), style.wood_dark, 2.0)
	# Every so often he turns a page: it swings over from the right.
	var turn := NpcMotion.act_progress(&"helper", t)
	if turn > 0.0:
		var lift := sin(PI * turn) * 9.0
		var x := 16.0 * cos(PI * turn)
		_poly(canvas, PackedVector2Array([book + Vector2(0, -5), book + Vector2(x, -5 - lift * 0.4), book + Vector2(x, 12 - lift),
			book + Vector2(0, 7)]), style.bone.lightened(0.15), 1.0)
	if lit:
		# He waves with his free hand.
		var wave := feet + Vector2(24, -50 - 8.0 + sin(t * 0.3) * 4.0)
		canvas.draw_line(feet + Vector2(14, -40), wave, robe.lightened(0.1), 5.0)
		canvas.draw_circle(wave, 3.5, style.bone.darkened(0.1))
		canvas.draw_arc(head, 17.0, 0.0, TAU, 24, Color(style.grace, 0.8), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Trainer's rack: a low wooden bench with three practice swords and a
## shield leaning on it, and a lit edge while the character stands at it.
func _draw_trainer_rack(canvas: CanvasItem) -> void:
	var r := Rect2(layout.trainer)
	_block(canvas, r, 30.0, style.wood_light, style.wood, 0.0, true)
	var front_left := at(Vector2(r.position.x, r.end.y))
	var front_right := at(r.end)
	var top_y := front_left.y - 30.0
	for k in 3:
		var x: float = lerpf(front_left.x + 22.0, front_right.x - 40.0, k / 2.0)
		canvas.draw_line(Vector2(x, top_y + 2.0), Vector2(x + 6.0, top_y - 26.0), style.wood_dark, 4.0)
		canvas.draw_line(Vector2(x - 4.0, top_y - 4.0), Vector2(x + 10.0, top_y - 3.0), style.iron, 3.0)
	var shield := Vector2(front_right.x - 18.0, top_y - 8.0)
	canvas.draw_circle(shield, 12.0, style.wood)
	canvas.draw_arc(shield, 12.0, 0.0, TAU, 20, style.iron, 2.5)
	canvas.draw_circle(shield, 3.5, style.iron)
	if highlight == &"trainer":
		var back_left := at(r.position) - Vector2(0, 30.0)
		var back_right := at(Vector2(r.end.x, r.position.y)) - Vector2(0, 30.0)
		canvas.draw_polyline(PackedVector2Array([front_left, front_left - Vector2(0, 30.0), back_left, back_right,
			front_right - Vector2(0, 30.0), front_right]), style.grace, 2.5)


## The Wardrobe: a tall wooden cabinet with two doors, a standing mirror
## beside it, and a lit edge while the character stands at it.
func _draw_wardrobe(canvas: CanvasItem) -> void:
	var r := Rect2(layout.wardrobe)
	var cab := Rect2(r.position, Vector2(r.size.x * 0.68, r.size.y))
	_block(canvas, cab, WARDROBE_HEIGHT, style.wood_light, style.wood, 0.0, true)
	var fl := at(Vector2(cab.position.x, cab.end.y))
	var fr := at(cab.end)
	var mid := (fl.x + fr.x) / 2.0
	canvas.draw_line(Vector2(mid, fl.y - 8.0), Vector2(mid, fl.y - WARDROBE_HEIGHT + 8.0), style.wood_dark, 3.0)
	for dx in [-9.0, 9.0]:
		canvas.draw_circle(Vector2(mid + dx, fl.y - WARDROBE_HEIGHT * 0.45), 4.0, style.iron)
	var mirror := at(Vector2(r.end.x - 12.0, r.end.y))
	canvas.draw_rect(Rect2(mirror + Vector2(-17.0, -92.0), Vector2(34.0, 88.0)), style.wood_dark)
	canvas.draw_rect(Rect2(mirror + Vector2(-12.0, -87.0), Vector2(24.0, 78.0)), style.bone.darkened(0.2))
	if highlight == &"wardrobe":
		var top := fl - Vector2(0, WARDROBE_HEIGHT)
		canvas.draw_polyline(PackedVector2Array([fl, top, Vector2(fr.x, top.y), fr]), style.grace, 3.0)


# --- The gate hall ---

## The tall wall along the back of the four yards: dressed stone with a
## feature behind each yard's handler: the Dungeon's great gate, the Arena's
## crossed swords on a shield, the Duel Pit's weapon rack, Online's globe.
func _draw_yards_back(canvas: CanvasItem) -> void:
	var wall := Rect2(layout.hall_north())
	_block(canvas, wall, HALL_WALL_HEIGHT, style.keep_light, style.keep_stone, 1.75)
	var foot_y := at(Vector2(0, wall.end.y)).y
	for door in layout.yard_doors():
		var foot := at(Vector2(door.x, wall.end.y))
		match door.id:
			&"dungeon":
				_draw_great_gate(canvas, wall)
			&"arena":
				_wall_emblem(canvas, foot, &"swords", DOOR_LOOKS[&"arena"])
			&"duel_pit":
				_wall_emblem(canvas, foot, &"fists", DOOR_LOOKS[&"duel_pit"])
				# A rack of spears and shields either side.
				for side in [-1.0, 1.0]:
					for k in 3:
						var base := foot + Vector2(side * (96.0 + k * 14.0), -10.0)
						canvas.draw_line(base, base + Vector2(0, -78.0 + k * 6.0), style.wood_light, 3.0)
						canvas.draw_line(base + Vector2(0, -78.0 + k * 6.0), base + Vector2(0, -92.0 + k * 6.0), style.iron.lightened(0.2), 3.0)
			&"online":
				_wall_emblem(canvas, foot, &"globe", DOOR_LOOKS[&"online"])
		var yard := layout.yard_rect(door.x)
		for x in [yard.position.x + 22.0, yard.end.x - 22.0]:
			_draw_banner(canvas, Vector2(at(Vector2(x, wall.end.y)).x, foot_y - HALL_WALL_HEIGHT + 14))


## A round shield on the back wall with a big icon of the yard's kind.
func _wall_emblem(canvas: CanvasItem, foot: Vector2, kind: StringName, look: Dictionary) -> void:
	var c := foot + Vector2(0, -HALL_WALL_HEIGHT * 0.5)
	canvas.draw_circle(c, 40.0, look.board)
	canvas.draw_arc(c, 40.0, 0.0, TAU, 28, look.trim, 3.0)
	canvas.draw_set_transform(c, 0.0, Vector2(2.6, 2.6))
	_draw_door_icon(canvas, Vector2.ZERO, kind, look.trim)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Dungeon yard's great gate: tall dressed stone with a torch either
## side, shut on the dark stairs down to the dungeon.
func _draw_great_gate(canvas: CanvasItem, wall: Rect2) -> void:
	var foot := at(Vector2(layout.great_gate_x, wall.end.y))
	var half := layout.great_gate_width / 2.0 - 10.0
	var spring := GREAT_GATE_HEIGHT - half
	var arch := PackedVector2Array([foot + Vector2(-half, 0)])
	for k in 9:
		var a := PI + PI * k / 8.0
		arch.append(foot + Vector2(cos(a) * half, -spring + sin(a) * half))
	arch.append(foot + Vector2(half, 0))
	var frame := PackedVector2Array()
	for p in arch:
		frame.append(foot + (p - foot) * Vector2(1.14, 1.08))
	_poly(canvas, frame, style.keep_light)
	_poly(canvas, arch, style.void_color)
	# Stairs going down into the dark, then the portcullis, shut.
	for k in 5:
		var y := foot.y - 3.0 - k * 8.0
		var w := half * (0.92 - k * 0.14)
		canvas.draw_line(Vector2(foot.x - w, y), Vector2(foot.x + w, y), style.keep_stone, 4.0)
	TerrainArt.draw_portcullis(canvas, Rect2(foot.x - half + 3.0, foot.y - GREAT_GATE_HEIGHT + 6.0, half * 2.0 - 6.0,
		GREAT_GATE_HEIGHT - 6.0), style.iron)
	if highlight == &"gatekeeper":
		var glow := frame.duplicate()
		glow.append(frame[0])
		canvas.draw_polyline(glow, style.grace, 3.0)
	var plaque := Rect2(foot + Vector2(-70, -GREAT_GATE_HEIGHT - 38), Vector2(140, 26))
	_poly(canvas, _rect(plaque), style.keep_dark)
	canvas.draw_rect(plaque.grow(-3), style.grace_dark, false, 1.5)
	_centered(canvas, plaque.get_center() + Vector2(0, 6), "THE DESCENT", 16,
		style.grace if highlight == &"gatekeeper" else style.bone)
	for side in [-1.0, 1.0]:
		_draw_torch(canvas, foot + Vector2(side * (half + 34), -GREAT_GATE_HEIGHT * 0.55), int(side * 5) + 3)


## The Gatekeeper's lectern: wood, with a ledger open on it.
func _draw_lectern(canvas: CanvasItem, lectern: Rect2i, spot: StringName) -> void:
	var r := Rect2(lectern)
	_block(canvas, r, LECTERN_HEIGHT, style.wood_light, style.wood, 0.0, true)
	var top_y := at(Vector2(r.get_center().x, r.end.y)).y - LECTERN_HEIGHT
	var page := Vector2(at(r.get_center()).x, top_y - 4.0)
	_poly(canvas, PackedVector2Array([page + Vector2(-20, 4), page + Vector2(-1, -4), page + Vector2(-1, 6),
		page + Vector2(-20, 14)]), style.bone, 1.2)
	_poly(canvas, PackedVector2Array([page + Vector2(1, -4), page + Vector2(20, 4), page + Vector2(20, 14),
		page + Vector2(1, 6)]), style.bone.darkened(0.08), 1.2)
	if highlight == spot:
		var front_left := at(Vector2(r.position.x, r.end.y))
		var front_right := at(r.end)
		var back_left := at(r.position) - Vector2(0, LECTERN_HEIGHT)
		var back_right := at(Vector2(r.end.x, r.position.y)) - Vector2(0, LECTERN_HEIGHT)
		canvas.draw_polyline(PackedVector2Array([front_left, front_left - Vector2(0, LECTERN_HEIGHT), back_left,
			back_right, front_right - Vector2(0, LECTERN_HEIGHT), front_right]), style.grace, 2.5)


## The handler behind a yard's lectern: the Gatekeeper, the Arena Master, the
## Pit Marshal or the Herald.
func _draw_handler(canvas: CanvasItem, lectern: Rect2i, id: StringName) -> void:
	var r := Rect2(lectern)
	if id == &"dungeon":
		_draw_gatekeeper(canvas, r)
		return
	var look: Dictionary = DOOR_LOOKS[id]
	var lit := highlight == id
	if not _npc_begin(canvas, id, Vector2(r.get_center().x, r.position.y - 4), GATEKEEPER_SCALE):
		return
	var t := _tick()
	var act := NpcMotion.act(id, t)
	var feet := Vector2.ZERO
	var cloak: Color = look.board
	_poly(canvas, PackedVector2Array([feet + Vector2(-24, 0), feet + Vector2(-15, -60), feet + Vector2(15, -60),
		feet + Vector2(24, 0)]), cloak)
	canvas.draw_line(feet + Vector2(-15, -30), feet + Vector2(15, -30), look.trim, 3.0)
	var head := feet + Vector2(0, -74 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 12.0, style.bone.darkened(0.12))
	canvas.draw_arc(head, 12.0, 0.0, TAU, 20, style.ink, OUTLINE)
	var eye_h := 0.4 if t % 170 < 6 else 1.6
	var glance := NpcMotion.sway(id, t, 0.02) * 1.5
	canvas.draw_circle(head + Vector2(-4 + glance, 1), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(4 + glance, 1), eye_h, style.ink)
	match id:
		&"arena":
			# The Arena Master: a laurel crown, a sword held up that sways, and
			# now and then a flourish: the blade sweeps over his head.
			canvas.draw_arc(head + Vector2(0, -2), 13.0, PI, TAU, 16, Color("6f9a4a"), 4.0)
			var lean := NpcMotion.sway(id, t, 0.04) * 0.06 + act * 0.9
			var hilt := feet + Vector2(16, -44)
			var blade := hilt + Vector2(14, -48).rotated(lean)
			canvas.draw_line(hilt, blade, style.iron.lightened(0.3), 4.0)
			canvas.draw_line(hilt + Vector2(6, -6), hilt + Vector2(22, -6), look.trim, 3.0)
			if act > 0.4:
				canvas.draw_circle(blade, 3.0 + 3.0 * act, Color(style.grace_pale, 0.7))
		&"duel_pit":
			# The Pit Marshal: a steel cap and a whistle on a cord that swings,
			# a fist that pumps now and then.
			_poly(canvas, PackedVector2Array([head + Vector2(-13, -2), head + Vector2(-9, -15), head + Vector2(9, -15),
				head + Vector2(13, -2)]), style.iron.lightened(0.15))
			var whistle := feet + Vector2(NpcMotion.sway(id, t, 0.05) * 3.0, -50)
			canvas.draw_line(head + Vector2(0, 12), whistle, look.trim, 1.5)
			canvas.draw_circle(whistle, 3.0, look.trim)
			var fist := feet + Vector2(24, -70 - 14.0 * act)
			canvas.draw_circle(fist, 7.0, style.bone.darkened(0.12))
			canvas.draw_line(feet + Vector2(15, -52), fist + Vector2(0, 4), cloak.lightened(0.1), 5.0)
			if act > 0.5:
				canvas.draw_arc(fist, 11.0, -PI * 0.9, -PI * 0.1, 8, Color(style.grace_pale, 0.6), 2.0)
		&"online":
			# The Herald: a feathered cap that nods and a long horn he lifts to
			# his lips now and then, with a few notes drifting out of it.
			_poly(canvas, PackedVector2Array([head + Vector2(-12, -4), head + Vector2(-6, -14), head + Vector2(8, -14),
				head + Vector2(12, -4)]), cloak.lightened(0.2))
			canvas.draw_line(head + Vector2(6, -12), head + Vector2(16 + 2.0 * sin(t * 0.07), -26), style.bone, 2.0)
			var mouth := head + Vector2(8, 6)
			var rest := feet + Vector2(14, -48)
			var hand := rest.lerp(mouth, act)
			var tip := hand + Vector2(26, -14).rotated(-0.5 * act)
			canvas.draw_line(feet + Vector2(14, -50), hand, cloak.lightened(0.1), 5.0)
			canvas.draw_line(hand, tip, style.grace, 4.0)
			_poly(canvas, PackedVector2Array([tip + Vector2(-2, -4), tip + Vector2(10, -12), tip + Vector2(8, 8)]),
				style.grace, 1.0)
			if act > 0.3:
				for k in 3:
					var n := fmod(t * 0.04 + k * 0.33, 1.0)
					canvas.draw_circle(tip + Vector2(14 + n * 26, -10 - n * 22 + sin(n * 9.0) * 3.0), 3.6 * (1.0 - n), Color(style.grace_pale, 0.9 * (1.0 - n)))
	if lit:
		canvas.draw_arc(head, 18.0, 0.0, TAU, 24, Color(style.grace, 0.8), 2.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Gatekeeper: a warden in a dark cloak and a round iron helm, a ring of
## keys at his belt and a lit lantern held up.
func _draw_gatekeeper(canvas: CanvasItem, r: Rect2) -> void:
	if not _npc_begin(canvas, &"gatekeeper", Vector2(r.get_center().x, r.position.y - 4), GATEKEEPER_SCALE):
		return
	var t := _tick()
	var check := NpcMotion.act(&"gatekeeper", t)
	var feet := Vector2.ZERO
	var cloak := style.keep_stone.lerp(style.banner, 0.35)
	var lit := highlight == &"gatekeeper"
	_poly(canvas, PackedVector2Array([feet + Vector2(-24, 0), feet + Vector2(-15, -60), feet + Vector2(15, -60),
		feet + Vector2(24, 0)]), cloak)
	canvas.draw_line(feet + Vector2(0, -2), feet + Vector2(0, -58), cloak.darkened(0.4), 2.0)
	# The belt and its keys.
	canvas.draw_line(feet + Vector2(-15, -30), feet + Vector2(15, -30), style.wood_dark, 4.0)
	for k in 3:
		# The keys sway, and jangle when he checks the gate.
		var key := feet + Vector2(-8 + k * 8, -26)
		var jig := sin(t * 0.07 + k * 2.0) * (1.0 + 3.0 * check)
		canvas.draw_line(key, key + Vector2(jig, 10), style.grace_dark, 2.0)
		canvas.draw_circle(key + Vector2(jig * 1.2, 12), 2.5, style.grace)
	# The helm: a dome with a visor slit and a crest.
	var head := feet + Vector2(0, -76 + NpcMotion.greet(t, lit))
	_poly(canvas, PackedVector2Array([head + Vector2(-14, 12), head + Vector2(-14, -4), head + Vector2(-8, -16),
		head + Vector2(8, -16), head + Vector2(14, -4), head + Vector2(14, 12)]), style.iron.lightened(0.1))
	canvas.draw_rect(Rect2(head + Vector2(-10, -2), Vector2(20, 5)), style.ink)
	_poly(canvas, PackedVector2Array([head + Vector2(-3, -16), head + Vector2(0, -26), head + Vector2(3, -16)]),
		style.banner, 1.0)
	# The lantern in the right hand.
	# The lantern in the right hand: it swings on its ring, flickers, and he
	# lifts it to look down the hall now and then.
	var hand := feet + Vector2(30, -50 - 10.0 * check)
	canvas.draw_line(feet + Vector2(15, -54), hand, cloak.lightened(0.1), 5.0)
	var lantern := hand + Vector2(0, -2)
	var swing := NpcMotion.sway(&"gatekeeper", t, 0.045) * 3.0
	var flicker := 0.03 * sin(t * 0.7) + 0.02 * sin(t * 1.9)
	canvas.draw_line(lantern, lantern + Vector2(swing * 0.4, 8), style.iron, 2.0)
	canvas.draw_circle(lantern + Vector2(swing, 16), (18.0 if lit else 14.0) + 3.0 * check, Color(style.grace, (0.3 if lit else 0.16) + flicker))
	_poly(canvas, PackedVector2Array([lantern + Vector2(swing - 5, 8), lantern + Vector2(swing + 5, 8), lantern + Vector2(swing + 6, 24),
		lantern + Vector2(swing - 6, 24)]), style.grace.lightened(flicker * 3.0), 1.2)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
