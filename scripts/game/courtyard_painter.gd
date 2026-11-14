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
## The Skill book's lectern, to the top of its desk.
const BOOK_HEIGHT := 46.0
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
const BANK_GABLE := 46.0
const ARMORY_PLINTH := 12.0
const ARMORY_HEIGHT := 120.0
const ARMORY_CHEST := 22.0
## How far off screen (px) an NPC still draws.
const NPC_CULL := 160.0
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
## The castle's look (2026-10-31): the roofed towers, the curtain wall
## around the ground, the pilasters at the gates. The worn paths (2026-11-04,
## the King's Road before them): half their width and the cobbles' size.
const PATH_HALF_WIDTH := 34.0
const PATH_COBBLE := 16.0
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
## The scene light: the courtyard's ambient light (a haven at dusk, warm lights in a cool evening), and how far
## a torch's, a lamp's and the forge's light reaches (the drawn glow SceneLight widens).
const AMBIENT := Color(0.84, 0.82, 0.88)
const TORCH_LIGHT := 80.0
const LAMP_LIGHT := 95.0
const FORGE_LIGHT := 120.0
## The spot to light up (the one the character stands at), or &"".
var highlight := &""
## Where the character stands (courtyard pixels) and whether to look at it:
## the NPCs turn their heads toward it in 8 directions (`NpcMotion.facing`).
var watch_at := Vector2.ZERO
var watching := false
## The current NPC's gaze, one of 8 unit steps or zero (set by `_npc_begin`).
var _gaze := Vector2.ZERO
## The NPCs drawn as low-poly figures (`data/kingdom/npc_cast.json`).
var figures := NpcFigures.new()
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
	if figures.has(id):
		_draw_figure(canvas, id, origin, p)
		return false
	# A soft cast shadow on the ground, along the world's one light (depth pass 2026-11-07).
	Depth.cast(canvas, style, p, NPC_SHADOW_HALF_WIDTH * scale, NPC_SHADOW_HEIGHT * scale)
	var b := NpcMotion.breath(id, _tick())
	_gaze = NpcMotion.facing(origin, watch_at) if watching else Vector2.ZERO
	canvas.draw_set_transform(p, 0.0, Vector2(scale, scale * (1.0 + b)))
	return true


## An NPC drawn as a low-poly figure (`NpcFigures`, depth pass 2026-11-07):
## its shadow, the figure turned toward the character when it is near, its
## act played as a weapon move, and a gold ring at its feet while lit.
func _draw_figure(canvas: CanvasItem, id: StringName, origin: Vector2, p: Vector2) -> void:
	var t := _tick()
	var life := figures.live(id, origin, watch_at, watching, highlight == id, t)
	p = at(origin + life.offset)
	var height := figures.height(id)
	Depth.cast(canvas, style, p, NPC_SHADOW_HALF_WIDTH, height * NPC_FIGURE_SHADOW)
	if highlight == id:
		canvas.draw_set_transform(p, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, NPC_RING, 0.0, TAU, 32, Color(style.grace, 0.85), 2.5)
		canvas.draw_set_transform(Vector2.ZERO)
	figures.draw(canvas, id, p, life.toward, life.act, t, life.walk)


## How far the eyes and head slide toward the gaze (pixels, in figure space).
func _look(eyes := true) -> Vector2:
	return _gaze * (Vector2(2.2, 1.2) if eyes else Vector2(1.5, 0.6))


## Courtyard pixels to screen.
func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p * CombatSim.UNITS_PER_PX))


## Whether a screen rect, grown by `margin`, touches what the live view shows. Always true on
## another canvas (the ground's texture, a menu's picture of the castle), where nothing is culled.
func _in_view(canvas: CanvasItem, rect: Rect2, margin: float) -> bool:
	return canvas != view or Rect2(Vector2.ZERO, view.view_size()).grow(margin).intersects(rect.abs())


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
	if not _in_view(canvas, Rect2(a, b - a), thick + BEAM_CULL):
		return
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
	if not _in_view(canvas, Rect2(a.x, a.y - height, c.x - a.x, c.y - a.y + height), BLOCK_CULL):
		return
	# A contact shadow on the ground beside and in front of the block, so it stands on the
	# floor instead of being stuck on it (review 2026-11-06).
	# Cast along the world's one light (depth pass 2026-11-07), soft at its edge.
	var reach := style.shadow_dir * minf(height, BLOCK_SHADOW_MAX)
	for k in BLOCK_SHADOW_LAYERS:
		var r := reach * (1.0 + 0.18 * k)
		canvas.draw_colored_polygon(Depth.swept([a, b, c, d], r), Color(style.ink, BLOCK_SHADOW_ALPHA / BLOCK_SHADOW_LAYERS))
	Depth.occlusion_floor(canvas, style, d, c.x - d.x, BLOCK_AO_REACH)
	if stone > 0.0:
		# Cut stone: the low-poly face and cap textures, outlined.
		var face := Rect2(d.x, d.y - height, c.x - d.x, height)
		var cap := Rect2(a.x, a.y - height, b.x - a.x, d.y - a.y)
		TerrainArt.draw_face(canvas, face, int(ground.position.x / 64.0), front, stone)
		Depth.shade_face(canvas, style, face)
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
		Depth.shade_face(canvas, style, face)
		TerrainArt.draw_wood_top(canvas, cap, top)
		canvas.draw_rect(face, style.ink, false, OUTLINE)
		canvas.draw_rect(cap, style.ink, false, OUTLINE)
		return
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), front)
	Depth.shade_face(canvas, style, Rect2(d + up, Vector2(c.x - d.x, height)))
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), top)


## A block's contact shadow: its reach (times the block's height, at most), and its strength.
const BLOCK_SHADOW_MAX := 90.0
## How far past the screen's edge a block (its shadow with it) or a beam must lie to be left
## undrawn (screen px): the castle has some 200 of them and the screen shows a handful.
const BLOCK_CULL := 150.0
const BEAM_CULL := 24.0
const BLOCK_SHADOW_ALPHA := 0.34
const BLOCK_SHADOW_LAYERS := 3
## The dark band on the ground in front of a block's foot (ambient occlusion).
const BLOCK_AO_REACH := 7.0

# --- Ground ---

## Flagstones over the courtyard, moss between some, the pen's packed earth
## and the keep's shadow. Drawn once on the floor's canvas.
## Kerbs (ground depth, 2026-11-10, view only): the paved squares, the keep's apron and the
## gate's passage stand a kerb above the turf, stone by stone, with a front face toward the
## camera; a path runs up onto them without a step. The kerb's height in screen pixels and
## how much darker its face is than the paving. Each yard's staging circle is a low dais of
## its own slabs: its half size (courtyard pixels), slab size, height and how much lighter.
const KERB_HEIGHT := 7.0
const KERB_FACE_DARK := 0.3
const KERB_PROBE := 5.0
const DAIS_HALF := 104.0
const DAIS_SLAB := 52.0
const DAIS_HEIGHT := 10.0
const DAIS_TINT := 0.1
const DAIS_FACE_DARK := 0.25
## The paved stones (courtyard pixels) and the smoothed paths, noted while the ground is drawn.
var _paved: Array[Rect2] = []
var _path_curves: Array[PackedVector2Array] = []


func draw_ground(canvas: CanvasItem) -> void:
	_paved.clear()
	_path_curves.clear()
	var left := layout.bounds.position.x
	var right := layout.bounds.end.x
	var top := layout.bounds.position.y
	var hh := layout.bounds.end.y
	var stones := [style.stone_dark, style.stone, style.stone_light]
	var step := STONE_SIZE
	# Flagstones under the keep and the yards; the bailey below the keep's
	# wall is turf, with paved squares, worn paths and earth yards on it.
	var foot_y := layout.keep_wall.end.y
	for y in range(top, foot_y, step):
		var shift := step / 2 if ((y - top) / step) % 2 == 1 else 0
		for xs in range(left - shift, right, step):
			var x := maxi(xs, left)
			var x1 := mini(xs + step, right)
			var y1 := mini(y + step, foot_y)
			var from := at(Vector2(x, y))
			var rect := Rect2(from, at(Vector2(x1, y1)) - from)
			var pick := absi(xs * 73856093 ^ y * 19349663) % 11
			var tone: Color = style.moss.lerp(style.stone, 0.6) if pick == 10 else stones[mini(pick, 2)]
			TerrainArt.draw_floor(canvas, rect, pick + xs / step, tone, Vector2(float(x1 - x) / step, float(y1 - y) / step))
	_draw_bailey(canvas, Rect2(left, foot_y, right - left, hh - foot_y))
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


## The bailey's ground below the keep's wall (2026-11-04, the organic
## courtyard): turf with tufts of weeds and flowers, the crafting quarter's
## packed earth, the worn paths between the quarters, the paved squares and
## an uneven apron of flagstones along the keep's foot.
func _draw_bailey(canvas: CanvasItem, area: Rect2) -> void:
	_earth(canvas, area, style.grass)
	# Patches of lighter and darker turf, so the green isn't one flat sheet.
	for k in 70:
		var p := area.position + Vector2(_noise(k * 3 + 1) * area.size.x, _noise(k * 3 + 2) * area.size.y)
		var radius := 60.0 + _noise(k * 3 + 3) * 90.0
		var tone := style.grass.lightened(0.06) if k % 2 == 0 else style.grass.darkened(0.12)
		canvas.draw_colored_polygon(_blob(p, radius, k), Color(tone, 0.55))
	for yard in layout.earth_yards:
		_draw_patch(canvas, Vector2(yard.x, yard.y), yard.z, style.dirt, style.dirt_dark, 11 + yard.x)
	for path in layout.paths:
		_draw_path(canvas, path)
	_draw_keep_apron(canvas, area)
	for plaza in layout.plazas:
		_draw_plaza(canvas, Vector2(plaza.x, plaza.y), plaza.z)
	# The Open World gate's passage is paved up to its portcullis.
	_draw_stones(canvas, Rect2(layout.open_world_lane()), [style.stone, style.stone_light, style.stone_light.lightened(0.08)])
	_paved.append(Rect2(layout.open_world_lane()))
	_draw_kerbs(canvas)
	# Tufts on the turf (not on the stone).
	for k in 240:
		var p := area.position + Vector2(_noise(k * 5 + 7) * area.size.x, _noise(k * 5 + 8) * area.size.y)
		if _on_stone(p):
			continue
		var key: String = ["prop_weeds", "prop_moss", "prop_weeds", "prop_flowers"][k % 4]
		var tone := style.leaf if key != "prop_flowers" else style.bone
		TerrainArt.draw_prop(canvas, key, at(p), tone.darkened(0.1 * (k % 3)), Vector2.ONE * (0.8 + _noise(k) * 0.5))


## A number from 0 to 1 picked by `k`, the same every time (the ground is
## drawn once; no randomness in the art).
static func _noise(k: int) -> float:
	return fposmod(sin(k * 12.9898 + 78.233) * 43758.5453, 1.0)


## A wobbly closed outline round `center` (courtyard pixels), on screen.
func _blob(center: Vector2, radius: float, seed: int, points := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in points:
		var a := TAU * k / points
		var r := radius * (0.78 + 0.3 * _noise(seed * 31 + k))
		out.append(at(center + Vector2(cos(a), sin(a)) * r))
	return out


## The radius of a wobbly circle at angle `a`: the paved squares' and the
## earth yards' uneven edges.
static func _wobble(radius: float, a: float, seed: int) -> float:
	return radius * (1.0 + 0.07 * sin(3.0 * a + seed) + 0.05 * sin(7.0 * a + seed * 2.0))


## Whether `p` (courtyard pixels) lies on a paved square or the keep's apron.
func _on_stone(p: Vector2) -> bool:
	for plaza in layout.plazas:
		var d := p - Vector2(plaza.x, plaza.y)
		if d.length() < _wobble(plaza.z, d.angle(), plaza.x) + 10.0:
			return true
	for yard in layout.earth_yards:
		if p.distance_to(Vector2(yard.x, yard.y)) < yard.z:
			return true
	if p.y < layout.keep_wall.end.y + 80:
		return true
	return Rect2(layout.pen.grow(20)).has_point(p) or Rect2(layout.duel_ground.grow(20)).has_point(p)


## A round square of flagstones with an uneven, stone by stone edge.
func _draw_plaza(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var stones := [style.stone_light.lightened(0.1), style.stone_light.lightened(0.16), style.stone_light.lightened(0.06), style.stone_light.lightened(0.13)]
	var step := STONE_SIZE
	var seed := int(center.x)
	var top := int(center.y - radius * 1.2)
	for row in int(radius * 2.4 / step) + 1:
		var y := top + row * step
		var shift := step / 2 if row % 2 == 1 else 0
		var x := int(center.x - radius * 1.2) - shift
		while x < center.x + radius * 1.2:
			var mid := Vector2(x + step / 2.0, y + step / 2.0)
			var d := mid - center
			if d.length() < _wobble(radius, d.angle(), seed):
				var from := at(Vector2(x, y))
				var pick := absi(x * 73856093 ^ y * 19349663) % 7
				TerrainArt.draw_floor(canvas, Rect2(from, at(Vector2(x + step, y + step)) - from), pick + row,
					stones[pick % 4])
				_paved.append(Rect2(x, y, step, step))
			x += step


## Whether `p` (courtyard pixels) is at the paving's height: on a paved stone, under the
## keep, or on a path (which runs up onto the paving without a step).
func _at_paving(p: Vector2) -> bool:
	if p.y < layout.keep_wall.end.y or p.y > layout.bounds.end.y:
		return true
	for r in _paved:
		if r.has_point(p):
			return true
	for curve in _path_curves:
		for i in curve.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, curve[i], curve[i + 1]).distance_to(p) < PATH_HALF_WIDTH:
				return true
	return false


## The kerbs: every half of a paved stone's side with turf beyond it is a ledge
## (`Depth.ledge`): a front face on the sides toward the camera, a soft shade on the others.
func _draw_kerbs(canvas: CanvasItem) -> void:
	var face := style.stone_light.darkened(KERB_FACE_DARK)
	for r in _paved:
		var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for side in 4:
			var from: Vector2 = c[side]
			var to: Vector2 = c[(side + 1) % 4]
			var out := (to - from).normalized().orthogonal()
			out = out if out.dot((from + to) / 2.0 - r.get_center()) > 0.0 else -out
			var parts := maxi(1, roundi(from.distance_to(to) / (STONE_SIZE / 2.0)))
			for k in parts:
				var a := from.lerp(to, float(k) / parts)
				var b := from.lerp(to, float(k + 1) / parts)
				if _at_paving((a + b) / 2.0 + out * KERB_PROBE):
					continue
				var sa := at(a)
				var sb := at(b)
				Depth.ledge(canvas, style, sa if sa.x <= sb.x else sb, sb if sa.x <= sb.x else sa, out, KERB_HEIGHT, face)


## Flagstones over a courtyard rectangle (the gate's passage).
func _draw_stones(canvas: CanvasItem, r: Rect2, tones: Array) -> void:
	var step := 30.0
	var row := 0
	var y := r.position.y
	while y < r.end.y:
		var y1 := minf(y + step, r.end.y)
		var x := r.position.x
		while x < r.end.x:
			var x1 := minf(x + step, r.end.x)
			var from := at(Vector2(x, y))
			TerrainArt.draw_floor(canvas, Rect2(from, at(Vector2(x1, y1)) - from), row + int(x), tones[(row + int(x / step)) % tones.size()],
				Vector2((x1 - x) / step, (y1 - y) / step))
			x = x1
		y = y1
		row += 1


## An earth yard: packed earth in a wobbly circle, scuffed, darker at the middle.
func _draw_patch(canvas: CanvasItem, center: Vector2, radius: float, color: Color, dark: Color, seed: int) -> void:
	var outline := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		outline.append(at(center + Vector2(cos(a), sin(a)) * _wobble(radius, a, seed)))
	TerrainArt.fill(canvas, outline, "earth_0", color)
	canvas.draw_colored_polygon(_blob(center, radius * 0.55, seed), Color(dark, 0.45))
	for k in 30:
		var a := TAU * _noise(seed + k * 2)
		var p := center + Vector2(cos(a), sin(a)) * radius * 0.9 * _noise(seed + k * 2 + 1)
		TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), at(p), dark, Vector2.ONE * (0.6 + _noise(k)))


## A worn path along `points` (courtyard pixels): a band of trodden earth
## with cobbles laid along it, some missing, the line smoothed into a curve.
func _draw_path(canvas: CanvasItem, points: PackedVector2Array) -> void:
	var curve := _smooth(points)
	_path_curves.append(curve)
	var screen := PackedVector2Array()
	for p in curve:
		screen.append(at(p))
	canvas.draw_polyline(screen, Color(style.dirt, 0.9), PATH_HALF_WIDTH * 2.0 * ArenaView.Y_SCALE + 10.0)
	canvas.draw_polyline(screen, style.dirt.lightened(0.04), PATH_HALF_WIDTH * 2.0 * ArenaView.Y_SCALE)
	var tones := [style.stone_light.lightened(0.18), style.stone_light.lightened(0.26), style.stone_light.lightened(0.12)]
	var walked := 0.0
	var k := 0
	for i in curve.size() - 1:
		var a := curve[i]
		var b := curve[i + 1]
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(length, 0.001)
		var side := dir.orthogonal()
		var t := 0.0
		while t < length:
			var p := a + dir * t
			for lane: float in [-1.5, -0.5, 0.5, 1.5]:
				k += 1
				if _noise(k + int(walked)) < 0.28:
					continue
				var c := p + side * (lane * PATH_COBBLE * 1.05 + (_noise(k * 7) - 0.5) * 5.0)
				var half := Vector2(PATH_COBBLE * 0.48, PATH_COBBLE * 0.4)
				var from := at(c - half)
				TerrainArt.draw_floor(canvas, Rect2(from, at(c + half) - from), k, tones[k % 3], Vector2(0.45, 0.4))
			t += PATH_COBBLE
			walked += PATH_COBBLE


## A line of points smoothed into a curve through them (Catmull-Rom).
static func _smooth(points: PackedVector2Array, steps := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var p0 := points[maxi(i - 1, 0)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(i + 2, points.size() - 1)]
		for s in steps:
			var t := float(s) / steps
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(points[points.size() - 1])
	return out


## Flagstones along the keep's foot, deeper in front of the gates, ragged
## where they meet the turf.
func _draw_keep_apron(canvas: CanvasItem, area: Rect2) -> void:
	var stones := [style.stone, style.stone_light, style.stone_light.lightened(0.08)]
	var step := STONE_SIZE
	var foot := int(layout.keep_wall.end.y)
	var x := int(area.position.x)
	while x < area.end.x:
		var depth := 50.0 + 22.0 * sin(x * 0.011) + 14.0 * sin(x * 0.037 + 1.0)
		for door in layout.yard_doors():
			depth = maxf(depth, 120.0 - absf(x + step / 2.0 - door.x) * 0.6)
		var rows := int(depth / step) + 1
		for row in rows:
			var y := foot + row * step
			if row == rows - 1 and _noise(x + row) < 0.5:
				continue
			var from := at(Vector2(x, y))
			var pick := absi(x * 73856093 ^ y * 19349663) % 11
			TerrainArt.draw_floor(canvas, Rect2(from, at(Vector2(x + step, y + step)) - from), pick, stones[pick % 3])
			_paved.append(Rect2(x, y, step, step))
		x += step


## A yard's floor, the staging area behind a door, with its own ground: the
## Arena's raked sand, the Duel Pit's dark earth with a chalk circle, the
## Dungeon's dressed stone with a ring of runes, Online's pale flagstones with
## a compass rose. The party gathers in the middle.
func _draw_yard_floor(canvas: CanvasItem, id: StringName, yard: Rect2) -> void:
	var step := 56.0
	var cols := int(yard.size.x / step) + 1
	var rows := int(yard.size.y / step) + 1
	var tone_of := func(pick: int) -> Color:
		match id:
			&"arena":
				return style.grace_dark.lerp(style.dirt, 0.55 + 0.05 * (pick % 3))
			&"duel_pit":
				return style.dirt_dark.lerp(style.void_color, 0.2 + 0.1 * (pick % 3))
			&"online":
				return style.keep_light.lerp(Color("a8b4c8"), 0.35 + 0.08 * (pick % 3))
		return style.keep_dark.lerp(style.void_color, 0.35 + 0.1 * (pick % 3))
	for row in rows:
		for col in cols:
			var tile := Rect2(yard.position + Vector2(col, row) * step, Vector2(step, step)).intersection(yard)
			var pick := absi(col * 73856093 ^ row * 19349663) % 7
			var from := at(tile.position)
			TerrainArt.draw_floor(canvas, Rect2(from, at(tile.end) - from), pick + col, tone_of.call(pick), tile.size / step)
	var center := Vector2(yard.get_center().x, yard.position.y + yard.size.y * 0.62)
	_draw_dais(canvas, center, tone_of)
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


## A yard's staging dais: slabs of the yard's own ground, a little lighter, a step above the
## floor round them, with a front face of masonry (`Depth.ledge`).
func _draw_dais(canvas: CanvasItem, center: Vector2, tone_of: Callable) -> void:
	var dais := Rect2(center - Vector2.ONE * DAIS_HALF, Vector2.ONE * DAIS_HALF * 2.0)
	var n := int(dais.size.x / DAIS_SLAB)
	for row in n:
		for col in n:
			var from := at(dais.position + Vector2(col, row) * DAIS_SLAB)
			var pick := absi(col * 19349663 ^ row * 73856093) % 7
			var tone: Color = tone_of.call(pick)
			TerrainArt.draw_floor(canvas, Rect2(from, at(dais.position + Vector2(col + 1, row + 1) * DAIS_SLAB) - from),
				pick + row, tone.lightened(DAIS_TINT))
	var tl := at(dais.position)
	var br := at(dais.end)
	var face: Color = (tone_of.call(1) as Color).lightened(DAIS_TINT).darkened(DAIS_FACE_DARK)
	TerrainArt.draw_face(canvas, Rect2(tl.x, br.y, br.x - tl.x, DAIS_HEIGHT), int(center.x), face)
	Depth.ledge(canvas, style, Vector2(tl.x, br.y), br, Vector2.DOWN, DAIS_HEIGHT, face, 1.0, false)
	Depth.ledge(canvas, style, tl, Vector2(br.x, tl.y), Vector2.UP, DAIS_HEIGHT, face)
	Depth.ledge(canvas, style, tl, Vector2(tl.x, br.y), Vector2.LEFT, DAIS_HEIGHT, face)
	Depth.ledge(canvas, style, Vector2(br.x, tl.y), br, Vector2.RIGHT, DAIS_HEIGHT, face)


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
	out.append({"y": (layout.blacksmith.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_blacksmith})
	out.append({"y": layout.blacksmith.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_blacksmith_counter})
	out.append({"y": layout.helper.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_helper})
	out.append({"y": layout.wardrobe.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_wardrobe})
	out.append({"y": layout.weapon_master.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_weapon_master})
	# The Timeline Manager stands behind his counter, beside his great clock.
	out.append({"y": layout.timeline_clock.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_great_clock})
	out.append({"y": (layout.timeline.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_timeline})
	out.append({"y": layout.timeline.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_timeline_counter})
	# The Gambler stands behind her dice table.
	out.append({"y": (layout.gambler.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_gambler})
	out.append({"y": layout.gambler.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_gambler_table})
	out.append({"y": layout.book.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_book})
	# The throne room's door on the keep's steps (The castle, step 1; a plain arch until the art pass).
	if ThroneRoomLayout.available():
		out.append({"y": layout.throne_door.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_throne_door})
	# The Marshal at his map table, his banner and his war horn on its stand (Battles step 1; hidden while the mode
	# is, Marshal.available()).
	if Marshal.available():
		var pole := Vector2(layout.marshal.position) + MARSHAL_POLE
		var horn := Vector2(layout.marshal.end.x, layout.marshal.position.y) + MARSHAL_HORN
		out.append({"y": int(pole.y) * CombatSim.UNITS_PER_PX, "draw": func(c): _draw_dressing(c, &"banner_pole", pole)})
		out.append({"y": int(horn.y) * CombatSim.UNITS_PER_PX, "draw": func(c): _draw_horn_stand(c, horn)})
		out.append({"y": (layout.marshal.position.y + 2) * CombatSim.UNITS_PER_PX, "draw": _draw_marshal})
		out.append({"y": layout.marshal.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_marshal_table})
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
	out.append_array(_organic_props())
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
	var a := at(from)
	var b := at(to)
	for h in RAIL_HEIGHTS:
		var up := Vector2(0, -h)
		_beam(canvas, a + up, b + up, style.wood, 5.0)
	# Posts at both ends; the farther one first.
	var s := POST_SIZE / 2.0
	var far := from if from.y < to.y or from.y == to.y else to
	var near := to if far == from else from
	for p in [far, near]:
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
	# The wall in two runs, either side of the Open World gate (its towers
	# stand in the gap).
	var gate := Rect2(layout.open_world_gate)
	var top := at(Vector2(0, wall.end.y)).y - CURTAIN_HEIGHT
	for run in [Rect2(wall.position.x, wall.position.y, gate.position.x + 8.0 - wall.position.x, wall.size.y),
			Rect2(gate.end.x - 8.0, wall.position.y, wall.end.x - gate.end.x + 8.0, wall.size.y)]:
		_block(canvas, run, CURTAIN_HEIGHT, style.keep_light, style.keep_stone, 1.5)
		_merlons(canvas, at(run.position).x, at(Vector2(run.end.x, run.position.y)).x, top, view_rect)
	var tx := b.position.x
	while tx <= b.end.x:
		var foot := at(Vector2(tx, wall.position.y + CURTAIN_THICKNESS / 2.0))
		var near_gate := tx > gate.position.x - CURTAIN_TOWER_WIDTH and tx < gate.end.x + CURTAIN_TOWER_WIDTH
		var in_bastion := false
		for bastion in layout.bastions:
			in_bastion = in_bastion or (tx >= bastion.position.x and tx <= bastion.end.x)
		if foot.x > view_rect.position.x and foot.x < view_rect.end.x and not near_gate and not in_bastion:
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
			Vector2(x, r.position.y - PILASTER_PEDIMENT)]), style.keep_light.lightened(0.12))
		canvas.draw_circle(Vector2(x, r.position.y - PILASTER_PEDIMENT - 6.0), 4.0, style.grace)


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
## The throne room's door (a taller block, a wider arched doorway with its light) and its hanging sign: its post's offset from
## the door's left edge and ground line, the post's height, the board's drop under the arm, its size and font (px).
const THRONE_DOOR_HEIGHT := 56.0
const THRONE_DOOR_INSET := 6.0
const THRONE_OPENING := 46.0
const THRONE_DOOR_LIGHT := 90.0
const THRONE_SIGN_POST := Vector2(-30, 6)
const THRONE_SIGN_POST_HEIGHT := 78.0
const THRONE_SIGN_DROP := 14.0
const THRONE_SIGN_SIZE := Vector2(172, 34)
const THRONE_SIGN_FONT := 16
## How much of a gate's height its cast shadow takes.
const GATE_CAST_SHARE := 0.6
## How tall the gate pilasters' pointed caps are, px.
const PILASTER_PEDIMENT := 30.0
## The bank's front: shaded by the light over its details, and its gable's right half darker.
const BANK_GABLE_SHADE := 0.28
## The band of shade under the Armory's roof on its back wall, px.
const ARMORY_ROOF_SHADE := 26.0
## How far the Armory's roof climbs toward its ridge, px, and how dark its shaded half is.
const ARMORY_ROOF_RISE := 40.0
const ROOF_SHADE_HALF := 0.3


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
	# Round 2 (2026-11-07): the gate stands on the ground, with a soft cast shadow and a dark band at its foot.
	Depth.cast(canvas, style, foot, half + thick, DOOR_HEIGHT * GATE_CAST_SHARE)
	Depth.occlusion_floor(canvas, style, foot - Vector2(half + thick, 0), (half + thick) * 2.0, BLOCK_AO_REACH)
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
func _draw_door_sign(canvas: CanvasItem, center: Vector2, look: Dictionary, lit: bool, size := SIGN_SIZE, font := SIGN_FONT) -> void:
	var board := Rect2(center - size / 2.0, size)
	_textured(canvas, _rect(board), "prop_wood_top", look.board)
	var trim: Color = style.grace if lit else look.trim
	canvas.draw_rect(board.grow(-3), trim, false, 2.0)
	for corner in [board.position, Vector2(board.end.x, board.position.y), board.end, Vector2(board.position.x, board.end.y)]:
		canvas.draw_circle(corner + (board.get_center() - corner).normalized() * 5.0, 2.0, trim)
	_draw_door_icon(canvas, Vector2(board.position.x + 22, center.y), look.icon, trim)
	_centered(canvas, Vector2(center.x + 14, center.y + font / 3), look.label, font, style.bone if not lit else style.grace_pale)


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
		&"road":
			# Two hills and the road winding between them.
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 9), c + Vector2(-5, -8), c + Vector2(3, 9)]), color)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-2, 9), c + Vector2(7, -11), c + Vector2(14, 9)]), color)
			canvas.draw_polyline(PackedVector2Array([c + Vector2(-2, 12), c + Vector2(2, 6), c + Vector2(-1, 1), c + Vector2(3, -3)]),
				style.ink, 2.0)
		&"crown":
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 8), c + Vector2(-11, -6), c + Vector2(-5, 0), c + Vector2(0, -9),
				c + Vector2(5, 0), c + Vector2(11, -6), c + Vector2(10, 8)]), color)
			canvas.draw_line(c + Vector2(-10, 5), c + Vector2(10, 5), style.ink, 1.5)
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
	view.note_light(canvas, at_point + Vector2(0, 50), TORCH_LIGHT, fire)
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
	_draw_armory_keeper(canvas, r)
	# The front posts and the roof: a slab of shingles over the whole
	# footprint (its far edge reads as the ridge), a fascia along the front
	# and a plaque.
	for corner in [fl, fr]:
		_beam(canvas, corner, corner + up, style.wood, 8.0, "prop_wood_face")
	var over := Vector2(14, 0)
	var roof := PackedVector2Array([fl + up - over, fr + up + over, br + up + over - Vector2(0, ARMORY_ROOF_RISE),
		bl + up - over - Vector2(0, ARMORY_ROOF_RISE)])
	_textured(canvas, roof, "prop_wood_top", style.wood_dark)
	_textured(canvas, PackedVector2Array([fl + up - over, fr + up + over, fr + up + over + Vector2(0, 10), fl + up - over + Vector2(0, 10)]),
		"prop_wood_top", style.wood)
	# The roof's shade falls on the pavilion's back wall and the floor in front of it (round 2).
	canvas.draw_rect(Rect2(bl.x, bl.y - ARMORY_HEIGHT, br.x - bl.x, ARMORY_ROOF_SHADE), Color(style.ink, 0.35))
	Depth.shade_face(canvas, style, Rect2(bl.x, bl.y - ARMORY_HEIGHT, br.x - bl.x, ARMORY_HEIGHT))
	# The roof pitches: its right half in shade and a lit ridge line, and it throws a shadow on the ground (round 2).
	var ridge := (fl.y + bl.y) / 2.0 - ARMORY_HEIGHT - ARMORY_ROOF_RISE * 0.5
	canvas.draw_colored_polygon(PackedVector2Array([Vector2((fl.x + fr.x) / 2.0, fl.y + up.y), fr + up + over,
		br + up + over - Vector2(0, ARMORY_ROOF_RISE), Vector2((bl.x + br.x) / 2.0, bl.y + up.y - ARMORY_ROOF_RISE)]),
		Color(style.ink, ROOF_SHADE_HALF))
	canvas.draw_line(Vector2(bl.x - over.x, bl.y + up.y - ARMORY_ROOF_RISE), Vector2(br.x + over.x, br.y + up.y - ARMORY_ROOF_RISE),
		Color(style.bone, 0.5), 2.0)
	Depth.cast(canvas, style, Vector2((fl.x + fr.x) / 2.0, fl.y), (fr.x - fl.x) * 0.5, ARMORY_HEIGHT * 0.45, 0.4)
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
	# Painted over the details above, so the front is lit on its left and shaded on its right.
	Depth.shade_face(canvas, style, Rect2(fl + up, Vector2(w, BANK_HEIGHT)))
	canvas.draw_colored_polygon(PackedVector2Array([peak, fr + up + Vector2(6, 0), Vector2(peak.x, fl.y - BANK_HEIGHT)]),
		Color(style.ink, BANK_GABLE_SHADE))
	if highlight == &"kingdom_bank":
		var outline := PackedVector2Array([fl, fr, fr + up, peak, fl + up, fl])
		canvas.draw_polyline(outline, style.grace, 2.5)


## The bank's teller in the window: a green eyeshade, and a coin tossed in an arc.
func _draw_teller(canvas: CanvasItem, win: Rect2) -> void:
	if not ArenaView.screen_rect(canvas).grow(NPC_CULL).has_point(win.get_center()):
		return
	var t := _tick()
	var mid := win.get_center().x
	var base := win.end.y
	# A little low-poly teller in the window (no vector person: create-npc), looking about and
	# glancing at the character at the counter now and then.
	var life := figures.live(&"banker", Vector2(layout.kingdom_bank.get_center()), watch_at, watching, highlight == &"kingdom_bank", t)
	figures.draw(canvas, &"banker", Vector2(mid, base + 2.0), life.toward, 0.0, t)
	# The coin is tossed in the teller's act and rests on the counter between tosses.
	var n := NpcMotion.act_progress(&"banker", t)
	var flip := Vector2(lerpf(-9.0, 9.0, n), -sin(PI * n) * 12.0)
	var coin := Vector2(mid, base - 8) + flip
	canvas.draw_circle(coin, 3.0, style.grace)
	canvas.draw_circle(coin, 1.2, style.grace_pale)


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
	canvas.draw_circle(head + Vector2(-4, 0) + _look(), 1.6, style.ink)
	canvas.draw_circle(head + Vector2(4, 0) + _look(), 1.6, style.ink)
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


## The Timeline Manager (2026-11-07, after the old Gemsmith): a hooded keeper
## in a violet robe with an orbit-ringed hood and an astrolabe staff, behind
## his counter. Where the Gemsmith held up a gem, he holds up an hourglass:
## it floats by his hand, its sand running down, and in his act he turns it
## over (the sand runs back) with a glint.
func _draw_timeline(canvas: CanvasItem) -> void:
	var r := Rect2(layout.timeline)
	var origin := Vector2(r.get_center().x + 6.0, r.position.y - 4)
	_npc_begin(canvas, &"timeline", origin, BLACKSMITH_SCALE)
	var p := at(origin)
	if not ArenaView.screen_rect(canvas).grow(NPC_CULL).has_point(p):
		return
	var t := _tick()
	var lit := highlight == &"timeline"
	var flip := NpcMotion.act_progress(&"timeline", t)
	var glass := p + Vector2(32.0, -74.0 + sin(t * 0.04) * 2.5 - 6.0 * NpcMotion.act(&"timeline", t))
	var pulse := 0.5 + 0.5 * sin(t * 0.08)
	canvas.draw_circle(glass, (19.0 if lit else 15.0) + 2.0 * pulse, Color(style.parry_magic, 0.16 + 0.1 * pulse + (0.12 if lit else 0.0)))
	var d: Array = NpcMotion.DEFS[&"timeline"]
	var at_tick := posmod(t + int(d[4]), int(d[1]))
	var in_act := at_tick >= int(d[2]) and at_tick < int(d[2]) + int(d[3])
	if in_act:
		# Turned over: the full bottom bulb swings up to the top.
		_hourglass(canvas, glass, 12.0, PI * flip, 1.0)
	else:
		# The sand runs down from one turn to the next.
		var since := posmod(at_tick - int(d[2]) - int(d[3]), int(d[1]))
		_hourglass(canvas, glass, 12.0, 0.0, float(since) / float(int(d[1]) - int(d[3])))
	if flip > 0.4 and flip < 0.9:
		_star(canvas, glass + Vector2(9, -13), 2.0 + 5.0 * sin((flip - 0.4) / 0.5 * PI), style.grace_pale)


## An hourglass at `c`, `h` from its middle to a cap, turned by `angle`: two
## glass bulbs between brass caps and posts, the sand `run` (0 to 1) of the
## way down.
func _hourglass(canvas: CanvasItem, c: Vector2, h: float, angle: float, run: float) -> void:
	canvas.draw_set_transform(c, angle, Vector2.ONE)
	var w := h * 0.62
	var glass := Color(style.parry, 0.35)
	var sand := style.grace
	_poly(canvas, PackedVector2Array([Vector2(-w, -h + 2), Vector2(w, -h + 2), Vector2(1.5, -1), Vector2(-1.5, -1)]), glass, 1.0)
	_poly(canvas, PackedVector2Array([Vector2(-1.5, 1), Vector2(1.5, 1), Vector2(w, h - 2), Vector2(-w, h - 2)]), glass, 1.0)
	var top := clampf(1.0 - run, 0.0, 1.0)
	if top > 0.02:
		var y := -1.0 - (h - 3.0) * top
		var half := 1.5 + (w - 1.5) * top
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-half, y), Vector2(half, y), Vector2(1.2, -1), Vector2(-1.2, -1)]), sand)
		canvas.draw_line(Vector2(0, -1), Vector2(0, h - 3), Color(sand, 0.8), 1.0)
	if run > 0.02:
		var hill := (h - 3.0) * clampf(run, 0.0, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.9, h - 2), Vector2(w * 0.9, h - 2),
			Vector2(0, h - 2 - hill)]), sand)
	var brass := style.grace_dark
	canvas.draw_rect(Rect2(-w - 3, -h - 2, 2 * w + 6, 4), brass)
	canvas.draw_rect(Rect2(-w - 3, h - 2, 2 * w + 6, 4), brass)
	canvas.draw_line(Vector2(-w - 2, -h), Vector2(-w - 2, h), brass.darkened(0.2), 1.5)
	canvas.draw_line(Vector2(w + 2, -h), Vector2(w + 2, h), brass.darkened(0.2), 1.5)
	canvas.draw_set_transform(Vector2.ZERO)


## A clock face at `c`, radius `r`: a pale dial, twelve marks and two hands
## at `minutes` (0 to 60, any number: the hands wrap).
func _clock_face(canvas: CanvasItem, c: Vector2, r: float, minutes: float) -> void:
	canvas.draw_circle(c, r + 2.0, style.grace_dark)
	canvas.draw_circle(c, r, style.bone)
	for k in 12:
		var a := TAU * k / 12.0
		canvas.draw_line(c + Vector2(sin(a), -cos(a)) * r * 0.78, c + Vector2(sin(a), -cos(a)) * r * 0.95, style.ink, 1.0)
	var m := TAU * minutes / 60.0
	var hr := TAU * minutes / 720.0
	canvas.draw_line(c, c + Vector2(sin(hr), -cos(hr)) * r * 0.5, style.ink, 2.0)
	canvas.draw_line(c, c + Vector2(sin(m), -cos(m)) * r * 0.82, style.ink, 1.2)
	canvas.draw_circle(c, 1.5, style.grace_dark)


## The great clock behind the Timeline Manager's counter: a tall dark wood
## case with a brass dial whose hands run backward (fast while the character
## stands at the counter) and a pendulum swinging in its window.
func _draw_great_clock(canvas: CanvasItem) -> void:
	var r := Rect2(layout.timeline_clock)
	var foot := at(Vector2(r.get_center().x, r.end.y))
	if not ArenaView.screen_rect(canvas).grow(NPC_CULL + GREAT_CLOCK_HEIGHT).has_point(foot):
		return
	var t := _tick()
	var lit := highlight == &"timeline"
	_block(canvas, r, GREAT_CLOCK_HEIGHT, style.wood_dark.lightened(0.1), style.wood_dark, 0.0, true)
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var cx := (fl.x + fr.x) / 2.0
	var w := fr.x - fl.x
	# A crown on top and the dial under it.
	_poly(canvas, PackedVector2Array([Vector2(fl.x - 2, fl.y - GREAT_CLOCK_HEIGHT), Vector2(cx, fl.y - GREAT_CLOCK_HEIGHT - 12),
		Vector2(fr.x + 2, fl.y - GREAT_CLOCK_HEIGHT)]), style.wood_dark.darkened(0.15), 1.5)
	var dial := Vector2(cx, fl.y - GREAT_CLOCK_HEIGHT + w * 0.5)
	_clock_face(canvas, dial, w * 0.36, 600.0 - t * (0.6 if lit else 0.05))
	# The pendulum's window and its swinging bob.
	var win := Rect2(fl.x + w * 0.22, fl.y - GREAT_CLOCK_HEIGHT * 0.62, w * 0.56, GREAT_CLOCK_HEIGHT * 0.42)
	canvas.draw_rect(win, style.ink.lightened(0.05))
	var swing := sin(t * TAU / GREAT_CLOCK_SWING) * 0.35
	var pivot := Vector2(cx, win.position.y + 2.0)
	var bob := pivot + Vector2(sin(swing), cos(swing)) * (win.size.y - 9.0)
	canvas.draw_line(pivot, bob, style.grace_dark, 1.5)
	canvas.draw_circle(bob, 4.0, style.grace)
	canvas.draw_rect(win, style.ink, false, OUTLINE)
	if lit:
		canvas.draw_rect(Rect2(fl.x, fl.y - GREAT_CLOCK_HEIGHT, w, GREAT_CLOCK_HEIGHT), Color(style.grace, 0.7), false, 2.0)


const GREAT_CLOCK_HEIGHT := 112.0
## Ticks a full swing of the great clock's pendulum takes.
const GREAT_CLOCK_SWING := 120.0


## The Timeline Manager's counter: dark wood under a violet runner, with his
## time tools on it: a pocket watch on its chain, a sundial whose gnomon casts
## along the world's light, and two small hourglasses. A lit rim while the
## character stands at it.
func _draw_timeline_counter(canvas: CanvasItem) -> void:
	var r := Rect2(layout.timeline)
	_block(canvas, r, 34.0, style.wood_light, style.wood, 0.0, true)
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var top_y := fl.y - 34.0
	var t := _tick()
	# The violet runner hanging over the front.
	var robe := style.parry_magic.darkened(0.45)
	var mid := (fl.x + fr.x) / 2.0
	_poly(canvas, PackedVector2Array([Vector2(mid - 20, top_y - 1), Vector2(mid + 20, top_y - 1), Vector2(mid + 18, top_y + 16),
		Vector2(mid, top_y + 21), Vector2(mid - 18, top_y + 16)]), robe, 1.2)
	canvas.draw_circle(Vector2(mid, top_y + 11), 3.0, style.grace)
	# A pocket watch, open, on its chain (left).
	var watch := Vector2(fl.x + 16.0, top_y - 6.0)
	canvas.draw_polyline(PackedVector2Array([watch + Vector2(6, 2), watch + Vector2(12, 6), watch + Vector2(18, 5)]), style.grace_dark, 1.2)
	_clock_face(canvas, watch, 5.0, -t * 0.2)
	# A sundial (middle left): a pale disc, its gnomon and the gnomon's shadow along the one light.
	var sun := Vector2(fl.x + 36.0, top_y - 5.0)
	canvas.draw_set_transform(sun, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 8.0, style.bone.darkened(0.15))
	canvas.draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 20, style.ink, 1.0)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_line(sun, sun + style.shadow_dir.normalized() * 7.0, Color(style.ink, 0.55), 1.5)
	_poly(canvas, PackedVector2Array([sun, sun + Vector2(-1, -9), sun + Vector2(3, 0)]), style.grace_dark, 1.0)
	# Two small hourglasses (right): one running, one just turned.
	_hourglass(canvas, Vector2(fr.x - 30.0, top_y - 9.0), 7.0, 0.0, fposmod(t / 600.0, 1.0))
	_hourglass(canvas, Vector2(fr.x - 14.0, top_y - 9.0), 7.0, 0.0, fposmod(t / 900.0 + 0.5, 1.0))
	if highlight == &"timeline":
		var back_left := at(r.position) - Vector2(0, 34.0)
		var back_right := at(Vector2(r.end.x, r.position.y)) - Vector2(0, 34.0)
		canvas.draw_polyline(PackedVector2Array([fl, fl - Vector2(0, 34.0), back_left, back_right,
			fr - Vector2(0, 34.0), fr]), style.grace, 2.5)


## The Gambler (2026-11-11): a figure in a plum top hat behind her table, shaking her dice cup in her act.
func _draw_gambler(canvas: CanvasItem) -> void:
	var r := Rect2(layout.gambler)
	_npc_begin(canvas, &"gambler", Vector2(r.get_center().x + 4.0, r.position.y - 4), BLACKSMITH_SCALE)


## Her table: dark wood under a green baize top, a pile of coins, two dice that tumble in her act and land on a new
## face each time, three face-down cards. A lit rim while the character stands at it.
func _draw_gambler_table(canvas: CanvasItem) -> void:
	var r := Rect2(layout.gambler)
	_block(canvas, r, 32.0, style.wood, style.wood_dark, 0.0, true)
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var bl := at(r.position)
	var br := at(Vector2(r.end.x, r.position.y))
	var up := Vector2(0, 32.0)
	var t := _tick()
	var baize := style.stamina.darkened(0.45)
	_poly(canvas, PackedVector2Array([fl - up + Vector2(3, -2), bl - up + Vector2(3, 2), br - up + Vector2(-3, 2), fr - up + Vector2(-3, -2)]), baize, 1.2)
	var top_mid := (fl + fr + bl + br) / 4.0 - up
	# The coins: three short stacks at the left.
	for k in 3:
		var base := Vector2(fl.x + 14.0 + k * 9.0, top_mid.y + 3.0 - (k % 2) * 4.0)
		for c in 2 + (k * 2) % 3:
			canvas.draw_set_transform(base - Vector2(0, c * 2.2), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			canvas.draw_circle(Vector2.ZERO, 4.2, style.grace_dark)
			canvas.draw_circle(Vector2.ZERO, 3.2, style.grace)
			canvas.draw_set_transform(Vector2.ZERO)
	# Two dice: they hop in her act and show a new face after each throw.
	var d: Array = NpcMotion.DEFS[&"gambler"]
	var throw_no := (t + int(d[4])) / int(d[1])
	var hop := NpcMotion.act(&"gambler", t)
	for k in 2:
		var at_die := Vector2(top_mid.x - 4.0 + k * 13.0, top_mid.y + 1.0 - k * 3.0) - Vector2(0, 9.0 * hop * (1.0 if k == 0 else 0.7))
		var size := 7.0
		var rect := Rect2(at_die - Vector2(size, size) / 2.0, Vector2(size, size))
		canvas.draw_rect(rect, style.bone)
		canvas.draw_rect(rect, style.ink, false, 1.0)
		var face := 1 + posmod(throw_no * (3 + k * 2) + k * 4, 6)
		if hop > 0.05:
			face = 1 + posmod(t / 4 + k * 3, 6)
		for pip in _pips(face):
			canvas.draw_circle(at_die + pip * 2.0, 0.9, style.ink)
	# Three cards, face down, fanned at the right.
	for k in 3:
		var card := Vector2(fr.x - 30.0 + k * 8.0, top_mid.y + 2.0 - k * 1.5)
		_poly(canvas, PackedVector2Array([card + Vector2(-4, -3), card + Vector2(4, -4), card + Vector2(5, 3), card + Vector2(-3, 4)]),
			style.parry_magic.darkened(0.3), 1.0)
		canvas.draw_circle(card, 1.3, style.grace)
	if highlight == &"gambler":
		canvas.draw_polyline(PackedVector2Array([fl, fl - up, bl - up, br - up, fr - up, fr]), style.grace, 2.5)


## Where the pips of a die's `face` (1 to 6) sit, in units of a third of the face.
static func _pips(face: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if face % 2 == 1:
		out.append(Vector2.ZERO)
	if face >= 2:
		out.append(Vector2(-1, -1))
		out.append(Vector2(1, 1))
	if face >= 4:
		out.append(Vector2(1, -1))
		out.append(Vector2(-1, 1))
	if face == 6:
		out.append(Vector2(-1, 0))
		out.append(Vector2(1, 0))
	return out


## The throne room's door: a stone frame with a dark arch and the family's banner above it, lit while the character
## stands at it. PLACEHOLDER (the castle's art pass replaces it).
func _draw_throne_door(canvas: CanvasItem) -> void:
	var r := Rect2(layout.throne_door)
	var lit := highlight == &"throne"
	_block(canvas, r, THRONE_DOOR_HEIGHT, style.keep_stone, style.keep_stone.lightened(0.1))
	# The doorway: taller and wider than the block's face used to hold, arched, with a warm light inside that spills a little
	# onto the step, and a torch each side. The interact rect is the layout's, untouched.
	var a := at(Vector2(r.position.x + THRONE_DOOR_INSET, r.end.y))
	var b := at(Vector2(r.end.x - THRONE_DOOR_INSET, r.end.y))
	var w := b.x - a.x
	var arch := PackedVector2Array([a, a + Vector2(0, -THRONE_OPENING + w * 0.25), a + Vector2(w * 0.25, -THRONE_OPENING),
		a + Vector2(w * 0.75, -THRONE_OPENING), b + Vector2(0, -THRONE_OPENING + w * 0.25), b])
	_poly(canvas, arch, style.ink, 2.0)
	var mid := (a + b) / 2.0
	var glow := style.grace_pale if lit else style.grace
	canvas.draw_colored_polygon(PackedVector2Array([a + Vector2(5, -2), a + Vector2(5, -THRONE_OPENING * 0.55), mid + Vector2(0, -THRONE_OPENING + 6),
		b + Vector2(-5, -THRONE_OPENING * 0.55), b + Vector2(-5, -2)]), Color(glow, 0.55 if lit else 0.38))
	canvas.draw_circle(mid + Vector2(0, 6), w * 0.7, Color(style.grace, 0.10))
	view.note_light(canvas, mid + Vector2(0, -8), THRONE_DOOR_LIGHT, style.grace)
	canvas.draw_rect(Rect2(mid + Vector2(-w * 0.62, 1), Vector2(w * 1.24, 4)), style.keep_light)
	for side in [-1.0, 1.0]:
		_draw_torch(canvas, mid + Vector2(side * (w / 2.0 + 14.0), -THRONE_OPENING * 0.62), int(r.position.x) + int(side), style.grace)
	if lit:
		canvas.draw_rect(Rect2(a + Vector2(-14, -THRONE_OPENING - 12), Vector2(w + 28, THRONE_OPENING + 12)), style.grace, false, 2.5)
	_draw_throne_sign(canvas, r, lit)


## The throne room's hanging sign: a post beside the door with an arm and the board on two chains, a crown and "THRONE ROOM",
## the way the gates' signs read. It hangs to the left, clear of the Duel Pit's sign above and the CLOSED board over the door.
func _draw_throne_sign(canvas: CanvasItem, r: Rect2, lit: bool) -> void:
	var foot := at(Vector2(r.position.x + THRONE_SIGN_POST.x, r.end.y + THRONE_SIGN_POST.y))
	var top := foot + Vector2(0, -THRONE_SIGN_POST_HEIGHT)
	var arm_end := top + Vector2(-THRONE_SIGN_SIZE.x - 16.0, 0)
	if not _in_view(canvas, Rect2(arm_end, Vector2(THRONE_SIGN_SIZE.x + 40.0, THRONE_SIGN_POST_HEIGHT + 20.0)), 0.0):
		return
	Depth.cast(canvas, style, foot, POST_SHADOW_HALF_WIDTH, THRONE_SIGN_POST_HEIGHT, POST_SHADOW_STRENGTH)
	_beam(canvas, foot, top, style.wood, 5.0, "prop_wood_face")
	_beam(canvas, top, arm_end, style.wood, 4.0, "prop_wood_face")
	canvas.draw_line(top + Vector2(0, 20), top + Vector2(-20, 0), style.iron, 3.0)
	var board_center := top + Vector2(-8.0 - THRONE_SIGN_SIZE.x / 2.0, THRONE_SIGN_DROP + THRONE_SIGN_SIZE.y / 2.0)
	for x in [board_center.x - THRONE_SIGN_SIZE.x / 2.0 + 10.0, board_center.x + THRONE_SIGN_SIZE.x / 2.0 - 10.0]:
		canvas.draw_line(Vector2(x, top.y), Vector2(x, top.y + THRONE_SIGN_DROP), style.iron, 2.0)
	var look := {"board": style.banner.darkened(0.45), "trim": style.grace, "icon": &"crown", "label": "THRONE ROOM"}
	_draw_door_sign(canvas, board_center, look, lit, THRONE_SIGN_SIZE, THRONE_SIGN_FONT)


## The Marshal (Battles, 2026-11-12): an old campaigner, bare headed and grey, in a crimson war coat, behind his map
## table (his figure is the cast's `marshal`).
func _draw_marshal(canvas: CanvasItem) -> void:
	var r := Rect2(layout.marshal)
	_npc_begin(canvas, &"marshal", Vector2(r.get_center().x, r.position.y - 4), BLACKSMITH_SCALE)


## The Marshal's stop: where his banner pole and his horn stand sit from his table (courtyard pixels), the table's
## height and the map's inset (screen pixels), the candle's light.
const MARSHAL_POLE := Vector2(-26, -18)
const MARSHAL_HORN := Vector2(24, -8)
const MARSHAL_TABLE_HEIGHT := 28.0
const MARSHAL_MAP_INSET := Vector2(5, 4)
const MARSHAL_CANDLE_LIGHT := 70.0


## His map table: a trestle table with the field's map on it (the wall along the top, three lanes, the camp at the
## bottom), the Kingdom's gold tokens and the enemy's red ones on the lanes, a candle and a dagger pinning a corner;
## a lit rim while the character stands at it.
func _draw_marshal_table(canvas: CanvasItem) -> void:
	var r := Rect2(layout.marshal)
	var h := MARSHAL_TABLE_HEIGHT
	for x in [r.position.x + 6.0, r.end.x - 8.0]:
		var leg := at(Vector2(x, r.end.y - 2.0))
		_beam(canvas, leg, leg + Vector2(0, -h), style.wood_dark, 5.0, "prop_wood_face")
	_block(canvas, r, h, style.wood_light, style.wood, 0.0, true)
	var a := at(r.position) + Vector2(0, -h) + MARSHAL_MAP_INSET
	var b := at(r.end) + Vector2(0, -h) - MARSHAL_MAP_INSET
	var map := Rect2(a, b - a)
	_poly(canvas, PackedVector2Array([map.position, Vector2(map.end.x, map.position.y + 2), map.end, Vector2(map.position.x + 2, map.end.y)]),
		style.bone.darkened(0.08), 1.5)
	canvas.draw_line(map.position + Vector2(4, 3), Vector2(map.end.x - 4, map.position.y + 3), style.keep_stone, 2.5)
	for k in 3:
		var x0 := map.position.x + map.size.x * (0.25 + 0.25 * k)
		canvas.draw_line(Vector2(map.get_center().x + (k - 1) * 4, map.position.y + 4), Vector2(x0, map.end.y - 3), Color(style.dirt_dark, 0.8), 1.5)
		canvas.draw_circle(Vector2(lerpf(map.get_center().x, x0, 0.4), map.position.y + map.size.y * 0.4), 2.2, style.grace)
		canvas.draw_circle(Vector2(x0, map.end.y - 4), 2.2, style.health)
	var cd := Vector2(map.end.x + 2, map.position.y + 2)
	TerrainArt.draw_prop(canvas, "prop_candle", cd, Color.WHITE, Vector2.ONE * 0.7, false)
	view.note_light(canvas, cd + Vector2(0, 30), MARSHAL_CANDLE_LIGHT, style.grace)
	canvas.draw_line(map.position + Vector2(-2, map.size.y - 1), map.position + Vector2(12, map.size.y - 8), style.iron, 2.5)
	if highlight == &"marshal":
		var fl := at(Vector2(r.position.x, r.end.y))
		var fr := at(r.end)
		var up := Vector2(0, h)
		canvas.draw_polyline(PackedVector2Array([fl, fl - up, at(r.position) - up, at(Vector2(r.end.x, r.position.y)) - up, fr - up, fr]),
			style.grace, 2.5)


## The Marshal's great war horn on a stand: the horn that calls the siege, bone with brass bands.
func _draw_horn_stand(canvas: CanvasItem, foot: Vector2) -> void:
	var s := at(foot)
	if not _on_screen(canvas, s):
		return
	Depth.cast(canvas, style, s, 14.0, 50.0, 0.7)
	for side in [-1.0, 1.0]:
		_beam(canvas, s + Vector2(side * 12, 0), s + Vector2(side * 4, -44), style.wood_dark, 4.0, "prop_wood_face")
	_beam(canvas, s + Vector2(-14, -40), s + Vector2(14, -40), style.wood, 4.0)
	var pts := PackedVector2Array()
	var widths: Array[float] = []
	for k in 9:
		var t := k / 8.0
		pts.append(s + Vector2(-26 + t * 52, -48 - sin(t * PI) * 18 + t * 6))
		widths.append(2.0 + t * t * 11.0)
	for k in 8:
		var n := (pts[k + 1] - pts[k]).normalized().orthogonal()
		canvas.draw_colored_polygon(PackedVector2Array([pts[k] + n * widths[k], pts[k + 1] + n * widths[k + 1],
			pts[k + 1] - n * widths[k + 1], pts[k] - n * widths[k]]), style.bone.darkened(0.05 + 0.08 * (k % 2)))
	canvas.draw_polyline(pts, Color(style.ink, 0.3), 1.0)
	for k in [3, 6]:
		var n := (pts[k + 1] - pts[k]).normalized().orthogonal()
		canvas.draw_line(pts[k] + n * (widths[k] + 1), pts[k] - n * (widths[k] + 1), style.grace_dark, 3.0)
	canvas.draw_circle(pts[8], widths[8] * 0.7, style.ink)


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
	canvas.draw_circle(head + Vector2(-4, 1) + _look(), 1.6, style.ink)
	canvas.draw_circle(head + Vector2(4, 1) + _look(), 1.6, style.ink)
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
	canvas.draw_circle(head + Vector2(-4 + read, 1) + _look(), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(4 + read, 1) + _look(), eye_h, style.ink)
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


## The Armory's keeper (2026-11-06): a quartermaster in a grey tunic beside the
## chest who polishes a helm now and then and turns his eyes to the character.
func _draw_armory_keeper(canvas: CanvasItem, r: Rect2) -> void:
	if not _npc_begin(canvas, &"armory", Vector2(r.get_center().x + 46.0, r.end.y - 6.0), 1.0):
		return
	var t := _tick()
	var lit := highlight == &"armory"
	var feet := Vector2(0, -ARMORY_PLINTH)
	var tunic := style.iron.darkened(0.25)
	_poly(canvas, PackedVector2Array([feet + Vector2(-17, 0), feet + Vector2(-12, -48), feet + Vector2(12, -48),
		feet + Vector2(17, 0)]), tunic)
	canvas.draw_line(feet + Vector2(-14, -22), feet + Vector2(14, -22), style.wood_dark, 3.0)
	var head := feet + Vector2(0, -58 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 10.0, style.bone.darkened(0.1))
	canvas.draw_arc(head, 10.0, 0.0, TAU, 20, style.ink, OUTLINE)
	canvas.draw_arc(head, 10.5, PI, TAU, 14, style.iron, 4.0)
	var eye_h := 0.4 if t % 160 < 6 else 1.6
	canvas.draw_circle(head + Vector2(-3.5, 1) + _look(), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(3.5, 1) + _look(), eye_h, style.ink)
	# A helm held out in front that he rubs with a rag: it shakes while he polishes.
	var rub := NpcMotion.act(&"armory", t)
	var helm := feet + Vector2(-16, -30) + Vector2(sin(t * 0.7) * 3.0 * rub, 0)
	canvas.draw_arc(helm, 7.0, PI, TAU, 10, style.iron, 5.0)
	canvas.draw_line(helm + Vector2(-7, 0), helm + Vector2(7, 0), style.iron, 3.0)
	canvas.draw_line(feet + Vector2(-10, -40), helm, tunic.lightened(0.1), 4.0)
	if rub > 0.0:
		canvas.draw_circle(helm + Vector2(5, -6), 1.6, Color(style.bone, 0.9 * rub))
	if lit:
		var wave := feet + Vector2(22, -44 - 6.0 + sin(t * 0.3) * 4.0)
		canvas.draw_line(feet + Vector2(11, -38), wave, tunic.lightened(0.1), 4.0)
		canvas.draw_circle(wave, 3.0, style.bone.darkened(0.1))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The Weapon Master: a broad figure in a leather apron beside a standing rack
## of three weapons (a hammer, a bow, a staff), standing on his own (nothing
## is solid). He tests an edge with his thumb now and then.
func _draw_weapon_master(canvas: CanvasItem) -> void:
	var r := Rect2(layout.weapon_master)
	# The stand, to his left.
	var stand_foot := at(Vector2(r.position.x + 12.0, r.end.y))
	var lit := highlight == &"weapon_master"
	canvas.draw_line(stand_foot + Vector2(-16, 0), stand_foot + Vector2(-16, -62), style.wood_dark, 4.0)
	canvas.draw_line(stand_foot + Vector2(16, 0), stand_foot + Vector2(16, -62), style.wood_dark, 4.0)
	canvas.draw_line(stand_foot + Vector2(-20, -58), stand_foot + Vector2(20, -58), style.wood, 4.0)
	canvas.draw_line(stand_foot + Vector2(-10, -54), stand_foot + Vector2(-10, -8), style.wood_dark, 3.0)
	canvas.draw_rect(Rect2(stand_foot + Vector2(-17, -60), Vector2(14, 10)), style.iron)
	canvas.draw_arc(stand_foot + Vector2(1, -32), 20.0, -PI / 2.4, PI / 2.4, 10, style.wood_light, 2.5)
	canvas.draw_line(stand_foot + Vector2(10, -56), stand_foot + Vector2(10, -6), style.wood, 3.0)
	canvas.draw_circle(stand_foot + Vector2(10, -58), 4.0, style.grace)
	if lit:
		canvas.draw_polyline(PackedVector2Array([stand_foot + Vector2(-22, 0), stand_foot + Vector2(-22, -64),
			stand_foot + Vector2(22, -64), stand_foot + Vector2(22, 0)]), style.grace, 2.5)
	if not _npc_begin(canvas, &"weapon_master", Vector2(r.end.x - 18.0, r.end.y), BLACKSMITH_SCALE):
		return
	var t := _tick()
	var feet := Vector2.ZERO
	var apron := style.wood
	_poly(canvas, PackedVector2Array([feet + Vector2(-20, 0), feet + Vector2(-18, -58), feet + Vector2(18, -58),
		feet + Vector2(20, 0)]), style.iron.darkened(0.25))
	_poly(canvas, PackedVector2Array([feet + Vector2(-12, -6), feet + Vector2(-11, -50), feet + Vector2(11, -50),
		feet + Vector2(12, -6)]), apron)
	var head := feet + Vector2(0, -70 + NpcMotion.greet(t, lit))
	canvas.draw_circle(head, 11.0, style.bone.darkened(0.2))
	canvas.draw_arc(head, 11.0, 0.0, TAU, 20, style.ink, OUTLINE)
	# A short beard.
	_poly(canvas, PackedVector2Array([head + Vector2(-8, 3), head + Vector2(8, 3), head + Vector2(0, 14)]),
		style.wood_dark, 1.0)
	var eye_h := 0.4 if t % 170 < 6 else 1.6
	canvas.draw_circle(head + Vector2(-4, -1) + _look(), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(4, -1) + _look(), eye_h, style.ink)
	# The blade he checks: raised to his face now and then.
	var act := NpcMotion.act_progress(&"weapon_master", t)
	var lift := sin(PI * act) * 14.0
	var hand := feet + Vector2(16, -34 - lift)
	canvas.draw_line(feet + Vector2(14, -50), hand, style.iron.darkened(0.25), 5.0)
	canvas.draw_line(hand, hand + Vector2(4, -26), style.bone, 3.0)
	canvas.draw_line(hand + Vector2(-5, 0), hand + Vector2(5, 0), style.iron, 3.0)
	if lit:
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


## The Skill book: a big open book on a wooden lectern, gold edged, lit while
## the character stands at it.
func _draw_book(canvas: CanvasItem) -> void:
	var r := Rect2(layout.book)
	var foot := at(Vector2(r.get_center().x, r.end.y))
	var top := foot - Vector2(0, BOOK_HEIGHT)
	canvas.draw_rect(Rect2(foot + Vector2(-6.0, -BOOK_HEIGHT), Vector2(12.0, BOOK_HEIGHT)), style.wood_dark)
	canvas.draw_rect(Rect2(foot + Vector2(-18.0, -6.0), Vector2(36.0, 6.0)), style.wood)
	var desk := PackedVector2Array([top + Vector2(-30.0, 4.0), top + Vector2(30.0, 4.0), top + Vector2(24.0, -12.0), top + Vector2(-24.0, -12.0)])
	canvas.draw_colored_polygon(desk, style.wood)
	var left := PackedVector2Array([top + Vector2(-26.0, 0.0), top + Vector2(-1.0, 2.0), top + Vector2(-1.0, -16.0), top + Vector2(-22.0, -18.0)])
	var right := PackedVector2Array([top + Vector2(1.0, 2.0), top + Vector2(26.0, 0.0), top + Vector2(22.0, -18.0), top + Vector2(1.0, -16.0)])
	canvas.draw_colored_polygon(left, style.bone)
	canvas.draw_colored_polygon(right, style.bone.darkened(0.08))
	for k in 3:
		var y := -12.0 + k * 4.0
		canvas.draw_line(top + Vector2(-20.0, y), top + Vector2(-5.0, y + 1.0), style.wood_dark, 1.0)
		canvas.draw_line(top + Vector2(5.0, y + 1.0), top + Vector2(20.0, y), style.wood_dark, 1.0)
	canvas.draw_polyline(PackedVector2Array([left[0], left[3], top + Vector2(0.0, -17.0), right[2], right[1]]), style.grace, 2.0)
	if highlight == &"book":
		canvas.draw_polyline(desk + PackedVector2Array([desk[0]]), style.grace, 3.0)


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
	canvas.draw_circle(head + Vector2(-4 + glance, 1) + _look(), eye_h, style.ink)
	canvas.draw_circle(head + Vector2(4 + glance, 1) + _look(), eye_h, style.ink)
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


# --- The organic courtyard (2026-11-04): the forge, the set dressing, the
# bastions and the Open World gate ---

## How tall the dressing and the new buildings stand, in screen pixels.
const FORGE_HEIGHT := 64.0
const CHIMNEY_HEIGHT := 150.0
## Cast shadows (depth pass 2026-11-07, `Depth.cast`): how wide each thing's
## shadow is at its foot, and how dark a thin post's is.
const NPC_SHADOW_HALF_WIDTH := 22.0
const NPC_SHADOW_HEIGHT := 78.0
## A figure NPC's cast shadow's length, times its height, and its lit ring's radius.
const NPC_FIGURE_SHADOW := 0.55
const NPC_RING := 26.0
const TREE_SHADOW_HALF_WIDTH := 30.0
const PINE_SHADOW_HALF_WIDTH := 24.0
const POST_SHADOW_HALF_WIDTH := 7.0
const POST_SHADOW_STRENGTH := 0.7
const TREE_HEIGHT := 128.0
const PINE_HEIGHT := 150.0
const LAMP_HEIGHT := 86.0
const BASTION_HEIGHT := 96.0
const GATE_TOWER_HEIGHT := 214.0
const GATE_LINTEL_LOW := 128.0
const GATE_LINTEL_HIGH := 168.0
## The Open World gate's sign (its board, trim and lights) and its "coming soon" plank.
const OPEN_WORLD_LOOK := {"label": "OPEN WORLD", "frame": Color("8a7a5a"), "board": Color("3a5a32"),
	"trim": Color("e8d08a"), "flame": Color("e8b84a"), "icon": &"road"}
const OPEN_WORLD_SOON := "COMING SOON"
const OPEN_WORLD_SIGN := Vector2(236, 40)


## The props of the organic courtyard, for props().
func _organic_props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"y": layout.forge.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_forge})
	for d in layout.dressing:
		var kind: StringName = d.kind
		var spot: Vector2i = d.at
		var depth: int = CourtyardLayout.DRESSING_FOOTPRINTS.get(kind, Vector2i(0, 0)).y / 2
		out.append({"y": (spot.y + depth) * CombatSim.UNITS_PER_PX,
			"draw": func(canvas): _draw_dressing(canvas, kind, Vector2(spot))})
	# The stops that grew into buildings (castle management, section 4): their look by level, drawn beside them.
	for id in GROWTH_STOPS:
		if id == &"barracks" and not Marshal.available():
			continue
		var stop: Rect2i = layout.get(GROWTH_STOPS[id])
		var ground := Rect2(stop)
		out.append({"y": int(ground.end.y + 6.0) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_growth(canvas, id, ground)})
		# What stands behind the stop's figure (wall, roof, work pieces) draws before it.
		if id != &"vault" and id != &"barracks" and id != &"walls":
			out.append({"y": int(ground.position.y - GROWTH_BACK - 2.0) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_growth_back(canvas, id, ground)})
	for bastion in layout.bastions:
		out.append({"y": bastion.end.y * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_bastion(canvas, Rect2(bastion))})
	out.append({"y": layout.open_world_gate.end.y * CombatSim.UNITS_PER_PX + 1, "draw": _draw_open_world_gate})
	return out


## Whether a screen point is near enough the screen to draw something there.
func _on_screen(canvas: CanvasItem, p: Vector2, margin := 220.0) -> bool:
	return ArenaView.screen_rect(canvas).grow(margin).has_point(p)


## One piece of set dressing standing on `foot` (courtyard pixels).
func _draw_dressing(canvas: CanvasItem, kind: StringName, foot: Vector2) -> void:
	var p := at(foot)
	if not _on_screen(canvas, p):
		return
	match kind:
		&"tree":
			_draw_tree(canvas, p, int(foot.x + foot.y))
		&"pine":
			_draw_pine(canvas, p, int(foot.x - foot.y))
		&"lamp":
			_draw_lamp(canvas, p, int(foot.x))
		&"banner_pole":
			Depth.cast(canvas, style, p, POST_SHADOW_HALF_WIDTH, 108.0, POST_SHADOW_STRENGTH)
			_beam(canvas, p, p + Vector2(0, -108), style.wood_dark, 5.0, "prop_wood_face")
			canvas.draw_circle(p + Vector2(0, -110), 4.0, style.grace)
			_draw_banner(canvas, p + Vector2(0, -100))
		&"flowers":
			for k in 4:
				TerrainArt.draw_prop(canvas, "prop_flowers", p + Vector2(-16 + k * 11, (k % 2) * 6), style.bone, Vector2.ONE * 1.1)
		&"weeds":
			for k in 4:
				TerrainArt.draw_prop(canvas, "prop_weeds", p + Vector2(-16 + k * 11, (k % 2) * 5), style.leaf, Vector2.ONE * 1.2)


## A broadleaf tree: a shadow, a forked trunk and a crown of faceted leaf
## clumps, lit from the left.
func _draw_tree(canvas: CanvasItem, p: Vector2, seed: int) -> void:
	Depth.cast(canvas, style, p, TREE_SHADOW_HALF_WIDTH, TREE_HEIGHT)
	var lean := (_noise(seed) - 0.5) * 12.0
	var fork := p + Vector2(lean, -TREE_HEIGHT * 0.45)
	_poly(canvas, PackedVector2Array([p + Vector2(-9, 0), p + Vector2(9, 0), fork + Vector2(6, 0), fork + Vector2(-6, 0)]),
		style.wood_dark)
	_beam(canvas, fork, fork + Vector2(-22, -26), style.wood_dark, 6.0, "prop_wood_face")
	_beam(canvas, fork, fork + Vector2(20, -30), style.wood_dark, 6.0, "prop_wood_face")
	var crown := p + Vector2(lean, -TREE_HEIGHT * 0.72)
	var clumps := [Vector3(-30, 8, 30), Vector3(28, 6, 30), Vector3(0, -22, 36), Vector3(-6, 14, 30), Vector3(16, -6, 28)]
	for k in clumps.size():
		var c: Vector3 = clumps[k]
		var center := crown + Vector2(c.x, c.y)
		var pts := _facets(center, c.z, seed + k, 7)
		_poly(canvas, pts, style.leaf_dark if k < 2 else style.leaf, 1.5)
		# The lit facet: the clump's upper left.
		var lit := PackedVector2Array([center, pts[4], pts[5], pts[6]])
		canvas.draw_colored_polygon(lit, style.leaf.lightened(0.12))


## A pine: a shadow, a short trunk and three tiers of needles.
func _draw_pine(canvas: CanvasItem, p: Vector2, seed: int) -> void:
	Depth.cast(canvas, style, p, PINE_SHADOW_HALF_WIDTH, PINE_HEIGHT)
	_poly(canvas, _rect(Rect2(p + Vector2(-5, -24), Vector2(10, 24))), style.wood_dark)
	for tier in 3:
		var base := p.y - 20.0 - tier * PINE_HEIGHT * 0.24
		var half := 34.0 - tier * 8.0
		var tip := Vector2(p.x + (_noise(seed + tier) - 0.5) * 4.0, base - PINE_HEIGHT * 0.42)
		_poly(canvas, PackedVector2Array([Vector2(p.x - half, base), tip, Vector2(p.x + half, base)]), style.needle, 1.5)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x - half + 3, base - 1), tip, Vector2(p.x - 2, base - 1)]),
			style.needle.lightened(0.14))


## A lamp post: an iron post, a lantern and its glow.
func _draw_lamp(canvas: CanvasItem, p: Vector2, seed: int) -> void:
	Depth.cast(canvas, style, p, POST_SHADOW_HALF_WIDTH, LAMP_HEIGHT, POST_SHADOW_STRENGTH)
	_poly(canvas, _rect(Rect2(p + Vector2(-6, -6), Vector2(12, 6))), style.keep_stone)
	_beam(canvas, p + Vector2(0, -4), p + Vector2(0, -LAMP_HEIGHT), style.iron, 4.0, "prop_wood_face")
	canvas.draw_line(p + Vector2(0, -LAMP_HEIGHT), p + Vector2(10, -LAMP_HEIGHT), style.iron, 3.0)
	var lamp := p + Vector2(10, -LAMP_HEIGHT + 20)
	var flicker := 0.03 * sin(_tick() * 0.6 + seed)
	canvas.draw_circle(lamp + Vector2(0, -6), 22.0, Color(style.grace, 0.12 + flicker))
	view.note_light(canvas, p + Vector2(8, 0), LAMP_LIGHT, style.grace)
	canvas.draw_circle(lamp + Vector2(0, -6), 5.0, style.grace_pale)
	TerrainArt.draw_prop(canvas, "prop_lantern", lamp, Color.WHITE, Vector2.ONE, false)


## The forge: a stone hearth glowing at its mouth, a chimney with a wisp of
## smoke, an anvil and a quench tub in front.
func _draw_forge(canvas: CanvasItem) -> void:
	var r := Rect2(layout.forge)
	if not _on_screen(canvas, at(r.get_center())):
		return
	_block(canvas, r, FORGE_HEIGHT, style.keep_light, style.keep_stone, 1.25)
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var mid := (fl.x + fr.x) / 2.0
	# The hearth's mouth: an arch full of fire.
	var flicker := sin(_tick() * 0.35) * 2.0
	var mouth := PackedVector2Array([Vector2(mid - 28, fl.y - 6), Vector2(mid - 28, fl.y - 30), Vector2(mid - 16, fl.y - 42),
		Vector2(mid + 16, fl.y - 42), Vector2(mid + 28, fl.y - 30), Vector2(mid + 28, fl.y - 6)])
	_poly(canvas, mouth, style.void_color)
	canvas.draw_circle(Vector2(mid, fl.y - 18), 34.0, Color(style.parry_aura, 0.12))
	view.note_light(canvas, Vector2(mid, fl.y + 20), FORGE_LIGHT, style.hyperarmor_rim)
	_poly(canvas, PackedVector2Array([Vector2(mid - 22, fl.y - 8), Vector2(mid - 10, fl.y - 30 - flicker), Vector2(mid, fl.y - 22),
		Vector2(mid + 8, fl.y - 34 + flicker), Vector2(mid + 22, fl.y - 8)]), style.hyperarmor_rim, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(mid - 12, fl.y - 8), Vector2(mid, fl.y - 24 - flicker),
		Vector2(mid + 12, fl.y - 8)]), style.grace_pale)
	# The chimney, at the back right, and its smoke.
	var cx := fr.x - 34.0
	var top := fl.y - CHIMNEY_HEIGHT
	_stone_rect(canvas, Rect2(cx - 16, top, 32, CHIMNEY_HEIGHT - FORGE_HEIGHT + 4), style.keep_stone, 3)
	canvas.draw_rect(Rect2(cx - 20, top - 6, 40, 8), style.keep_light)
	canvas.draw_rect(Rect2(cx - 20, top - 6, 40, 8), style.ink, false, 1.5)
	for k in 4:
		var n := fmod(_tick() * 0.006 + k * 0.25, 1.0)
		canvas.draw_circle(Vector2(cx + sin(n * 6.0 + k) * 8.0 + n * 18.0, top - 10 - n * 70.0), 7.0 + n * 10.0,
			Color(style.staggered, 0.35 * (1.0 - n)))
	# The bellows on the left side.
	_poly(canvas, PackedVector2Array([Vector2(fl.x - 4, fl.y - 30), Vector2(fl.x - 30, fl.y - 22), Vector2(fl.x - 30, fl.y - 12),
		Vector2(fl.x - 4, fl.y - 16)]), style.wood_dark)
	if highlight == &"blacksmith":
		canvas.draw_rect(Rect2(fl.x, fl.y - FORGE_HEIGHT, fr.x - fl.x, FORGE_HEIGHT), Color(style.grace, 0.5), false, 2.0)


## A bastion: a stout stone mass standing into the ground off the curtain
## wall, merlons along its top and a turret on its inner corner.
func _draw_bastion(canvas: CanvasItem, r: Rect2) -> void:
	var fl := at(Vector2(r.position.x, r.end.y))
	var fr := at(r.end)
	var view_rect := ArenaView.screen_rect(canvas).grow(200.0)
	if fr.x < view_rect.position.x or fl.x > view_rect.end.x or fl.y - 300 > view_rect.end.y or fl.y < view_rect.position.y - 300:
		return
	_block(canvas, r, BASTION_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var back := at(r.position)
	_merlons(canvas, fl.x + 4.0, fr.x - 4.0, back.y - BASTION_HEIGHT, view_rect)
	# A turret on the corner that faces the courtyard.
	var inner_x := r.end.x if r.position.x <= layout.bounds.position.x else r.position.x
	var corner := at(Vector2(inner_x, r.end.y))
	_draw_tower(canvas, corner, CURTAIN_TOWER_WIDTH * 0.8, BASTION_HEIGHT + 60.0, int(r.position.x))
	# Moss and vines on the old stone.
	TerrainArt.draw_prop(canvas, "prop_vines_%d" % (absi(int(r.position.x)) % 2), Vector2(lerpf(fl.x, fr.x, 0.3), fl.y - BASTION_HEIGHT),
		style.leaf, Vector2.ONE)
	TerrainArt.draw_prop(canvas, "prop_moss", Vector2(lerpf(fl.x, fr.x, 0.6), fl.y - 4.0), style.leaf_dark, Vector2.ONE * 1.4)


## The Open World gate in the south wall: two round towers flanking a
## passage, a lintel with battlements across it, a portcullis shut at the
## wall's face, the big sign over it and a "coming soon" plank hung under
## the sign. It lights up while the character stands at it.
func _draw_open_world_gate(canvas: CanvasItem) -> void:
	var g := Rect2(layout.open_world_gate)
	var lane := Rect2(layout.open_world_lane())
	var foot := at(Vector2(g.get_center().x, g.end.y))
	if not _on_screen(canvas, foot, 320.0):
		return
	var lit := highlight == &"open_world"
	var lx0 := at(Vector2(lane.position.x, g.end.y)).x
	var lx1 := at(Vector2(lane.end.x, g.end.y)).x
	# The passage's side walls, seen past the portcullis, in shadow.
	for side in [Rect2(lx0, foot.y - GATE_LINTEL_LOW, 10, GATE_LINTEL_LOW), Rect2(lx1 - 10, foot.y - GATE_LINTEL_LOW, 10, GATE_LINTEL_LOW)]:
		canvas.draw_rect(side, style.keep_dark)
	# The lintel over the passage, with merlons, and its arch underneath.
	var lintel := Rect2(lx0 - 6, foot.y - GATE_LINTEL_HIGH, lx1 - lx0 + 12, GATE_LINTEL_HIGH - GATE_LINTEL_LOW)
	_stone_rect(canvas, lintel, style.keep_light, 5)
	var view_rect := ArenaView.screen_rect(canvas).grow(120.0)
	_merlons(canvas, lintel.position.x + 4, lintel.end.x - 4, lintel.position.y, view_rect)
	var half := (lx1 - lx0) / 2.0
	var arch := PackedVector2Array([Vector2(lx0, foot.y - GATE_LINTEL_LOW)])
	for k in 9:
		var a := PI + PI * k / 8.0
		arch.append(Vector2(foot.x + cos(a) * half, foot.y - GATE_LINTEL_LOW + 18.0 + sin(a) * 18.0))
	arch.append(Vector2(lx1, foot.y - GATE_LINTEL_LOW))
	_poly(canvas, arch, style.keep_stone, 1.5)
	# The portcullis: shut down to the ground, or raised into the arch.
	var grille_top := foot.y - GATE_LINTEL_LOW + 4.0
	var grille_bottom := foot.y if not layout.open_world_open else grille_top + 26.0
	TerrainArt.draw_portcullis(canvas, Rect2(lx0 + 2, grille_top, lx1 - lx0 - 4, grille_bottom - grille_top), style.iron)
	# The towers.
	for x in [(g.position.x + lane.position.x) / 2.0, (lane.end.x + g.end.x) / 2.0]:
		var tower_foot := at(Vector2(x, g.end.y))
		_draw_tower(canvas, tower_foot, lane.position.x - g.position.x - 8.0, GATE_TOWER_HEIGHT, int(x))
		_draw_banner(canvas, tower_foot + Vector2(0, -GATE_TOWER_HEIGHT * 0.62))
	for side in [-1.0, 1.0]:
		_draw_torch(canvas, Vector2(foot.x + side * (half + 18.0), foot.y - GATE_LINTEL_LOW * 0.55), int(side * 9) + 4,
			OPEN_WORLD_LOOK.flame)
	# The sign over the lintel and the plank hung under it.
	var sign_center := Vector2(foot.x, lintel.position.y - MERLON_HEIGHT - OPEN_WORLD_SIGN.y / 2.0 - 4.0)
	_draw_door_sign(canvas, sign_center, OPEN_WORLD_LOOK, lit, OPEN_WORLD_SIGN)
	if not layout.open_world_open:
		# The plank is nailed to the lintel's face, over the passage.
		var plank := Rect2(Vector2(foot.x - 62, lintel.position.y + 8.0), Vector2(124, 24))
		_textured(canvas, _rect(plank), "prop_wood_top", style.wood_light, 1.5)
		for x in [plank.position.x + 6, plank.end.x - 6]:
			canvas.draw_circle(Vector2(x, plank.get_center().y), 2.0, style.iron)
		var width := _title_font.get_string_size(OPEN_WORLD_SOON, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		canvas.draw_string(_title_font, Vector2(plank.get_center().x - width / 2.0, plank.end.y - 7.0), OPEN_WORLD_SOON,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, style.ink)
	if lit:
		canvas.draw_polyline(arch, style.grace, 3.0)
		canvas.draw_rect(lintel.grow(2), style.grace, false, 2.5)


## A low-poly clump: `n` points round `center` (screen) at about `radius`.
func _facets(center: Vector2, radius: float, seed: int, n := 7) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n + 0.3
		out.append(center + Vector2(cos(a), sin(a) * 0.82) * radius * (0.82 + 0.3 * _noise(seed * 17 + k)))
	return out


## A flat ellipse on the ground round `c` (screen), `rx` wide and `ry` tall.
func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return _ellipse_screen(c, rx, ry)


static func _ellipse_screen(c: Vector2, rx: float, ry: float, n := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


# --- The courtyard's buildings grow (castle management, section 4) ---

## Which stop each building stands for (its CourtyardLayout rect): the six courtyard buildings, then the Barracks at the
## Marshal's yard and the Walls and gate at the Gatekeeper's gate (their castle levels, three looks like the castle's).
const GROWTH_STOPS := {&"forge": "blacksmith", &"vault": "kingdom_bank", &"training_yard": "trainer", &"school_of_arms": "weapon_master",
	&"library": "book", &"dice_table": "gambler", &"barracks": "marshal", &"walls": "gatekeeper"}
## The grown stops' structure (look 2 timber, look 3 stone and tile), px: the wall's margin past the footprint, its distance behind
## the footprint, its height by look (2, 3), the roof's rise above it, its reach toward the viewer and the stone base course.
const GROWTH_PAD := 26.0
const GROWTH_BACK := 6.0
const GROWTH_WALL := {2: 88.0, 3: 104.0}
const GROWTH_ROOF_RISE := 12.0
const GROWTH_ROOF_REACH := 24.0
const GROWTH_BASE_COURSE := 14.0
## The Vault's annex beside the building (width, height), its strongbox stack's offset from the building's right edge.
const GROWTH_ANNEX := Vector2(56.0, 48.0)
const GROWTH_STACK_OFFSET := 84.0
## The levels the painter draws, set by the courtyard: {courtyard building id: 1 to 5} and {castle building id: 0 to 10}.
var yard_levels: Dictionary = {}
var castle_levels: Dictionary = {}


## The look (1 to 3) of growth stop `id`: a courtyard building's level 1-2, 3-4, 5; a castle building's CastleArt.stage_of.
func growth_look(id: StringName) -> int:
	if id == &"barracks" or id == &"walls":
		return CastleArt.stage_of(int(castle_levels.get(str(id), 0)))
	var level := int(yard_levels.get(str(id), 1))
	return 1 if level <= 2 else (2 if level <= 4 else 3)


## What a grown stop adds beside itself, from what the painter already draws: look 2 a stone plinth either side with a
## banner on the right and a sign of the stop's trade on it; look 3 a second banner, a lamp and a gilded plinth. Colours
## are the ArtStyle's.
func _draw_growth(canvas: CanvasItem, id: StringName, r: Rect2) -> void:
	var look := growth_look(id)
	if look <= 1 or not _on_screen(canvas, at(r.get_center())):
		return
	var gap := 22.0
	var plinths := [Rect2(r.position.x - gap - 30.0, r.end.y - 14.0, 30.0, 16.0), Rect2(r.end.x + gap, r.end.y - 14.0, 30.0, 16.0)]
	for k in plinths.size():
		if id == &"vault" and k == 0:
			continue
		var top: Color = style.grace.darkened(0.25) if look >= 3 else style.keep_light
		_block(canvas, plinths[k], 10.0 if look == 2 else 14.0, top, style.keep_stone, 0.5)
	var right_top := at(Vector2(plinths[1].get_center().x, plinths[1].position.y + 8.0)) - Vector2(0, 10.0 if look == 2 else 14.0)
	_draw_trade_sign(canvas, id, right_top)
	_draw_dressing(canvas, &"banner_pole", Vector2(plinths[1].end.x + 8.0, r.end.y))
	if look >= 3 and id != &"vault":
		_draw_dressing(canvas, &"banner_pole", Vector2(plinths[0].position.x - 8.0, r.end.y))
		_draw_lamp(canvas, at(Vector2(plinths[0].get_center().x, r.end.y - 2.0)), int(r.position.x))
		var left_top := at(Vector2(plinths[0].get_center().x, plinths[0].position.y + 8.0)) - Vector2(0, 14.0)
		_draw_trade_sign(canvas, id, left_top)
	if id == &"vault":
		_draw_vault_growth(canvas, r, look)


## What stands behind a grown stop's figure. Look 2 (levels 3 and 4): a timber wall on a stone base course, a shingled lean-to
## roof on two posts and the stop's second work piece. Look 3 (level 5): stone, a tiled roof with gold trim, two banners.
## The footprint, the figure and the interact area stay clear: everything stands behind the footprint's back edge.
func _draw_growth_back(canvas: CanvasItem, id: StringName, r: Rect2) -> void:
	var look := growth_look(id)
	if look <= 1 or not _on_screen(canvas, at(r.get_center())):
		return
	var x0 := r.position.x - GROWTH_PAD
	var x1 := r.end.x + GROWTH_PAD
	var yb := r.position.y - GROWTH_BACK
	var h: float = GROWTH_WALL[look]
	var stone := look >= 3
	_block(canvas, Rect2(x0, yb - 8.0, x1 - x0, 8.0), h, style.keep_light if stone else style.wood_light,
		style.keep_stone if stone else style.wood, 0.5 if stone else 0.0, not stone)
	_block(canvas, Rect2(x0 - 2.0, yb - 8.0, x1 - x0 + 4.0, 10.0), GROWTH_BASE_COURSE, style.keep_light, style.keep_stone, 0.5)
	var ba := at(Vector2(x0, yb))
	var bb := at(Vector2(x1, yb))
	var face := Rect2(ba.x, ba.y - h, bb.x - ba.x, h)
	_draw_growth_piece(canvas, id, face, look)
	_draw_growth_roof(canvas, id, face, look)
	if look >= 3:
		for end in [face.position.x + 16.0, face.end.x - 16.0]:
			_draw_banner(canvas, Vector2(end, face.position.y + 8.0))


## The lean-to roof over the wall's face: a slab whose far edge sits above the wall and whose near edge reaches toward the
## viewer, on two posts at the wall's ends. Shingles of wood at look 2, red tiles and a gold fascia at look 3. The Dice table's
## roof is its striped awning at look 2.
func _draw_growth_roof(canvas: CanvasItem, id: StringName, face: Rect2, look: int) -> void:
	var back_y := face.position.y - GROWTH_ROOF_RISE
	var front_y := back_y + GROWTH_ROOF_REACH
	var over := 10.0
	var left := face.position.x - over
	var right := face.end.x + over
	var slab := PackedVector2Array([Vector2(left, back_y), Vector2(right, back_y), Vector2(right + 5.0, front_y), Vector2(left - 5.0, front_y)])
	for x in [face.position.x + 1.0, face.end.x - 1.0]:
		_beam(canvas, Vector2(x, face.end.y + 4.0), Vector2(x, front_y + 4.0), style.wood_dark, 6.0, "prop_wood_face")
	if look >= 3:
		var tile := style.banner.darkened(0.2)
		_poly(canvas, slab, tile)
		var rows := 3
		for k in rows:
			var y := lerpf(back_y, front_y, float(k + 1) / float(rows + 1))
			canvas.draw_line(Vector2(left - 2.0, y), Vector2(right + 2.0, y), style.ink, 1.0)
			var x := left + (8.0 if k % 2 == 0 else 0.0)
			while x < right:
				canvas.draw_line(Vector2(x, y), Vector2(x, lerpf(back_y, front_y, float(k + 2) / float(rows + 1))), Color(style.ink, 0.6), 1.0)
				x += 16.0
		canvas.draw_rect(Rect2(left - 5.0, front_y, right - left + 10.0, 4.0), style.grace)
		for x in [face.position.x + 1.0, face.end.x - 1.0]:
			canvas.draw_circle(Vector2(x, front_y + 4.0), 4.0, style.grace)
	elif id == &"dice_table":
		var stripes := 8
		var span := (right - left + 10.0) / stripes
		for k in stripes:
			var xa := left - 5.0 + k * span
			_poly(canvas, PackedVector2Array([Vector2(xa + 5.0 * k / stripes, back_y), Vector2(xa + span + 5.0 * (k + 1) / stripes, back_y),
				Vector2(xa + span, front_y + 8.0), Vector2(xa, front_y + 8.0)]), style.bone if k % 2 == 0 else style.banner, 1.0)
	else:
		_textured(canvas, slab, "prop_wood_top", style.wood_light)
		canvas.draw_rect(Rect2(left - 5.0, front_y, right - left + 10.0, 4.0), style.wood_dark)


## The stop's second work piece on the wall's face (`face`, screen px): the Forge's second anvil and chimney, the Training
## yard's straw dummies and weapon rack, the School of arms' practice weapons and pennant line, the Library's shelves and
## reading lamp, the Dice table's lantern string.
func _draw_growth_piece(canvas: CanvasItem, id: StringName, face: Rect2, look: int) -> void:
	var fy := face.end.y
	var left := face.position.x
	var right := face.end.x
	match str(id):
		"forge":
			# A second anvil on a stump, and a stone chimney through the roof with a hearth's glow and a little smoke.
			canvas.draw_rect(Rect2(left + 8.0, fy - 12.0, 16.0, 12.0), style.wood_dark)
			_draw_trade_sign(canvas, id, Vector2(left + 16.0, fy - 12.0))
			var chim := Rect2(right - 34.0, face.position.y - 34.0, 18.0, 40.0)
			_poly(canvas, _rect(chim), style.keep_stone, 1.5)
			canvas.draw_rect(Rect2(chim.position + Vector2(-3, -4), Vector2(24, 6)), style.keep_light)
			canvas.draw_circle(Vector2(right - 25.0, fy - 8.0), 12.0, Color(style.hyperarmor_rim, 0.28))
			for k in 3:
				var rise := fmod(_tick() * 0.4 + k * 14.0, 42.0)
				canvas.draw_circle(chim.position + Vector2(9.0 + sin(rise * 0.2 + k) * 4.0, -8.0 - rise), 4.0 + rise * 0.08, Color(style.stone_light, 0.5 - rise * 0.01))
		"training_yard":
			# Two straw dummies on posts, and a weapon rack.
			for dx in [left + 18.0, right - 20.0]:
				_beam(canvas, Vector2(dx, fy), Vector2(dx, fy - 52.0), style.wood_dark, 4.0, "prop_wood_face")
				canvas.draw_line(Vector2(dx - 15.0, fy - 38.0), Vector2(dx + 15.0, fy - 38.0), style.wood_dark, 4.0)
				canvas.draw_circle(Vector2(dx, fy - 30.0), 10.0, style.grace_pale.darkened(0.25))
				canvas.draw_circle(Vector2(dx, fy - 54.0), 7.0, style.grace_pale.darkened(0.2))
				canvas.draw_line(Vector2(dx - 8.0, fy - 31.0), Vector2(dx + 8.0, fy - 31.0), style.banner, 3.0)
			var rack := right - 52.0
			canvas.draw_line(Vector2(rack - 14.0, fy), Vector2(rack - 14.0, fy - 36.0), style.wood_dark, 3.0)
			canvas.draw_line(Vector2(rack + 14.0, fy), Vector2(rack + 14.0, fy - 36.0), style.wood_dark, 3.0)
			canvas.draw_line(Vector2(rack - 16.0, fy - 24.0), Vector2(rack + 16.0, fy - 24.0), style.wood_dark, 3.0)
			for k in 3:
				canvas.draw_line(Vector2(rack - 9.0 + k * 9.0, fy - 22.0), Vector2(rack - 6.0 + k * 9.0, fy - 46.0), style.bone if k != 1 else style.iron, 3.0)
		"school_of_arms":
			# Racks of practice weapons each side of the figure, and a pennant line under the roof.
			for k in 2:
				var bx := left + 22.0 + k * (right - left - 44.0)
				canvas.draw_line(Vector2(bx - 14.0, fy - 22.0), Vector2(bx + 14.0, fy - 22.0), style.wood_dark, 3.0)
				for j in 3:
					canvas.draw_line(Vector2(bx - 10.0 + j * 10.0, fy - 24.0), Vector2(bx - 8.0 + j * 10.0, fy - 52.0), style.bone if j != 1 else style.wood_light, 3.0)
					canvas.draw_line(Vector2(bx - 13.0 + j * 10.0, fy - 36.0), Vector2(bx - 5.0 + j * 10.0, fy - 36.0), style.grace_dark, 2.0)
			var ly := face.position.y + 6.0
			canvas.draw_line(Vector2(left, ly), Vector2(right, ly + 6.0), style.wood_dark, 1.5)
			for k in 6:
				var px := lerpf(left + 6.0, right - 12.0, k / 5.0)
				var py := ly + 6.0 * (px - left) / (right - left)
				_poly(canvas, PackedVector2Array([Vector2(px, py), Vector2(px + 10.0, py), Vector2(px + 5.0, py + 13.0)]), style.banner if k % 2 == 0 else style.grace, 1.0)
		"library":
			# Shelves of books each side of the figure, and a reading lamp.
			var tones := [style.banner, style.wood_light, style.parry_magic, style.grace_dark, style.moss]
			for row in 2:
				var sy := fy - 26.0 - row * 26.0
				for side in 2:
					var sx := left + 6.0 if side == 0 else right - 40.0
					canvas.draw_line(Vector2(sx, sy), Vector2(sx + 34.0, sy), style.wood_dark, 3.0)
					for k in 5:
						var bh := 14.0 + float((k * 7 + row * 3 + side) % 5)
						_poly(canvas, _rect(Rect2(Vector2(sx + 1.0 + k * 6.6, sy - bh), Vector2(6.0, bh))), tones[(k + row + side) % tones.size()], 1.0)
			var lamp := Vector2(right - 6.0, fy - 4.0)
			canvas.draw_line(lamp, lamp + Vector2(0, -26.0), style.iron, 3.0)
			_poly(canvas, PackedVector2Array([lamp + Vector2(-8, -26), lamp + Vector2(8, -26), lamp + Vector2(4, -36), lamp + Vector2(-4, -36)]), style.grace_dark, 1.0)
			canvas.draw_circle(lamp + Vector2(0, -22.0), 14.0, Color(style.grace, 0.2))
		"dice_table":
			# A string of lanterns across the front of the roof.
			var ly := face.position.y + GROWTH_ROOF_REACH - GROWTH_ROOF_RISE + 4.0
			canvas.draw_line(Vector2(left - 6.0, ly), Vector2(right + 6.0, ly), style.iron, 1.5)
			for k in 6:
				var px := lerpf(left, right, (k + 0.5) / 6.0)
				var py := ly + 8.0 + 3.0 * sin(k * 1.2 + _tick() * 0.05)
				canvas.draw_line(Vector2(px, ly), Vector2(px, py - 4.0), style.iron, 1.0)
				canvas.draw_circle(Vector2(px, py + 2.0), 11.0, Color(style.grace, 0.14))
				canvas.draw_circle(Vector2(px, py + 2.0), 4.5, style.grace if k % 2 == 0 else style.grace_pale)


## The Vault's growth: a stone annex with a barred window and a roof on its left, an iron-bound strongbox stack on its right.
func _draw_vault_growth(canvas: CanvasItem, r: Rect2, look: int) -> void:
	var annex := Rect2(r.position.x - GROWTH_ANNEX.x - 6.0, r.end.y - 22.0, GROWTH_ANNEX.x, 22.0)
	_block(canvas, annex, GROWTH_ANNEX.y + (16.0 if look >= 3 else 0.0), style.keep_light, style.keep_stone, 0.5)
	var a := at(Vector2(annex.position.x, annex.end.y))
	var b := at(Vector2(annex.end.x, annex.end.y))
	var h := GROWTH_ANNEX.y + (16.0 if look >= 3 else 0.0)
	var window := Rect2(a.x + 14.0, a.y - h + 12.0, b.x - a.x - 28.0, 22.0)
	canvas.draw_rect(window, style.ink)
	canvas.draw_rect(window.grow(2.0), style.iron, false, 2.0)
	for k in 4:
		canvas.draw_line(Vector2(window.position.x + 4.0 + k * (window.size.x - 8.0) / 3.0, window.position.y), Vector2(window.position.x + 4.0 + k * (window.size.x - 8.0) / 3.0, window.end.y), style.iron, 2.0)
	var top := a.y - h
	_draw_growth_roof(canvas, &"vault", Rect2(a.x, top, b.x - a.x, h), look)
	for k in 3:
		var w := 30.0 - k * 4.0
		var base := at(Vector2(r.end.x + GROWTH_STACK_OFFSET, r.end.y - 4.0)) + Vector2(0, -k * 17.0)
		_poly(canvas, _rect(Rect2(base + Vector2(-w / 2.0, -17.0), Vector2(w, 17.0))), style.wood, 1.5)
		canvas.draw_rect(Rect2(base + Vector2(-w / 2.0, -17.0), Vector2(w, 4.0)), style.iron)
		for dx in [-w * 0.3, w * 0.3]:
			canvas.draw_line(base + Vector2(dx, -17.0), base + Vector2(dx, 0.0), style.iron, 3.0)
		canvas.draw_circle(base + Vector2(0, -9.0), 2.5, style.grace)



## A small sign of the stop's trade standing on a plinth at screen point `p`.
func _draw_trade_sign(canvas: CanvasItem, id: StringName, p: Vector2) -> void:
	match str(id):
		"forge", "barracks":
			# An anvil.
			_poly(canvas, PackedVector2Array([p + Vector2(-9, 0), p + Vector2(-6, -6), p + Vector2(6, -6), p + Vector2(9, 0)]), style.iron.darkened(0.2), 1.2)
			_poly(canvas, PackedVector2Array([p + Vector2(-13, -6), p + Vector2(-13, -10), p + Vector2(9, -10), p + Vector2(12, -6)]), style.iron.lightened(0.1), 1.2)
		"vault":
			# Coin stacks.
			for k in 3:
				for j in 2 + k % 2:
					canvas.draw_circle(p + Vector2(-8.0 + k * 8.0, -3.0 - j * 4.0), 4.0, style.grace)
					canvas.draw_arc(p + Vector2(-8.0 + k * 8.0, -3.0 - j * 4.0), 4.0, 0.0, TAU, 10, style.ink, 1.0)
		"training_yard":
			# A target.
			canvas.draw_line(p, p + Vector2(0, -12), style.wood_dark, 3.0)
			canvas.draw_circle(p + Vector2(0, -17), 8.0, style.bone)
			canvas.draw_circle(p + Vector2(0, -17), 5.0, style.banner)
			canvas.draw_circle(p + Vector2(0, -17), 2.0, style.bone)
		"school_of_arms", "walls":
			# Crossed blades.
			canvas.draw_line(p + Vector2(-8, 0), p + Vector2(8, -18), style.bone, 2.5)
			canvas.draw_line(p + Vector2(8, 0), p + Vector2(-8, -18), style.bone, 2.5)
			canvas.draw_line(p + Vector2(-10, -4), p + Vector2(-4, -6), style.grace, 2.5)
			canvas.draw_line(p + Vector2(10, -4), p + Vector2(4, -6), style.grace, 2.5)
		"library":
			# A stack of books.
			for k in 3:
				var w := 20.0 - k * 3.0
				_poly(canvas, _rect(Rect2(p + Vector2(-w / 2.0, -5.0 * (k + 1)), Vector2(w, 5.0))), [style.banner, style.wood, style.parry_magic][k], 1.0)
		"dice_table":
			# Two dice.
			for k in 2:
				var d := p + Vector2(-8.0 + k * 14.0, -2.0 - k * 2.0)
				_poly(canvas, _rect(Rect2(d + Vector2(-6, -12), Vector2(12, 12))), style.bone, 1.2)
				canvas.draw_circle(d + Vector2(-2, -8), 1.3, style.ink)
				canvas.draw_circle(d + Vector2(2, -4), 1.3, style.ink)
