class_name Depth
extends RefCounted
## The depth cues every painter shares (art revamp, depth pass 2026-11-07):
## one light, soft cast shadows that fall the same way everywhere, lit and
## shaded sides on boxes and posts, and ambient occlusion where things meet
## the floor. Ricardo, 2026-11-07: "Environments and NPCs still feel very 2D".
## View only: reads an ArtStyle and screen points, never the sim.
##
## Draw a shadow before the thing that casts it, in screen space (no transform
## set on the canvas). See the `depth-pass` skill.

## Layers a soft shadow is drawn in (each a little bigger and fainter), so its
## edge fades instead of ending in a hard line.
const SOFT_LAYERS := 4
## How much each soft layer grows (times the shadow's width).
const SOFT_GROW := 0.14
## The contact blob under the feet: its height over its width (the floor is
## squashed by the camera) and how much darker than the cast shadow it is.
const BLOB_FLAT := 0.34
const BLOB_DARK := 0.5
## A cast shadow's width at its tip, over its width at the foot.
const TIP_NARROW := 0.7
## Sides of a soft ellipse.
const ELLIPSE_SIDES := 18
## Ambient occlusion: the dark band where a wall or block meets the floor.
const AO_ALPHA := 0.32
const AO_LAYERS := 4


## A soft shadow for something standing at `feet`: a dark contact blob
## `half_width` wide and a cast shadow `height` tall laid on the floor along
## the light. `strength` scales how dark it is (a hop, a ghost, a far prop).
static func cast(canvas: CanvasItem, style: ArtStyle, feet: Vector2, half_width: float, height: float,
		strength := 1.0) -> void:
	if half_width <= 0.0 or strength <= 0.0:
		return
	var built := _cast_build(style, feet, half_width, height, strength)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _cast_indices, built[0], built[1])


## A soft shadow worked out once for a prop that never changes size (the Open World's clutter):
## `cast_kept` builds it around the origin, `draw_kept` lays it at `feet` with one native
## transform, so a frame pays no script loop for it (performance pass 2026-11-13).
static func cast_kept(style: ArtStyle, half_width: float, height: float, strength := 1.0) -> Array:
	return _cast_build(style, Vector2.ZERO, half_width, height, strength)


static func draw_kept(canvas: CanvasItem, kept: Array, feet: Vector2) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _cast_indices,
		Transform2D(Vector2.RIGHT, Vector2.DOWN, feet) * (kept[0] as PackedVector2Array), kept[1])


## The points and colors of a soft shadow at `feet`: [PackedVector2Array, PackedColorArray].
static func _cast_build(style: ArtStyle, feet: Vector2, half_width: float, height: float, strength: float) -> Array:
	if _cast_indices.is_empty():
		_build_cast()
	var alpha := style.shadow_alpha * strength
	var reach := style.shadow_dir * height
	var dir := reach.normalized() if reach.length() > 0.01 else Vector2.RIGHT
	var side := Vector2(-dir.y, dir.x)
	# Every layer of the shadow goes to the renderer as one list of triangles (it used to be
	# eight polygons, each cut into triangles again on every frame): the unit shapes are
	# built once and only stretched and moved here.
	var points := PackedVector2Array()
	for k in SOFT_LAYERS:
		var w := half_width * (1.0 + SOFT_GROW * k)
		var tw := w * TIP_NARROW
		points.append_array(Transform2D(side * w, dir * w, feet) * _cast_foot)
		points.append_array(Transform2D(side * tw, dir * tw, feet + reach * (0.94 + 0.04 * k)) * _cast_tip)
	for k in SOFT_LAYERS:
		var w := half_width * (0.7 + SOFT_GROW * k)
		points.append_array(Transform2D(Vector2(w, 0.0), Vector2(0.0, w * BLOB_FLAT), feet) * _cast_blob)
	var colors := PackedColorArray()
	colors.resize(_cast_points)
	colors.fill(Color(style.ink, alpha / float(SOFT_LAYERS)))
	var blob := PackedColorArray()
	blob.resize(points.size() - _cast_points)
	blob.fill(Color(style.ink, alpha * BLOB_DARK / float(SOFT_LAYERS)))
	colors.append_array(blob)
	return [points, colors]


## The unit shapes of a soft shadow and the triangles that fill its layers, built once:
## the round end at the foot and the narrower one at the tip of a tapered shape laid from the
## feet along the light, and the contact blob's circle.
static var _cast_foot := PackedVector2Array()
static var _cast_tip := PackedVector2Array()
static var _cast_blob := PackedVector2Array()
static var _cast_indices := PackedInt32Array()
static var _cast_points := 0

static func _build_cast() -> void:
	var half := ELLIPSE_SIDES / 2
	for k in half + 1:
		var t := PI * float(k) / half
		_cast_foot.append(Vector2(cos(t), -sin(t) * BLOB_FLAT))
		_cast_tip.append(Vector2(-cos(t), sin(t) * BLOB_FLAT))
	for k in ELLIPSE_SIDES:
		var a := TAU * float(k) / ELLIPSE_SIDES
		_cast_blob.append(Vector2(cos(a), sin(a)))
	# Each layer is a convex outline: a fan of triangles from its first point.
	var first := 0
	for sizes in [(half + 1) * 2, ELLIPSE_SIDES]:
		for layer in SOFT_LAYERS:
			for k in range(1, sizes - 1):
				_cast_indices.append_array([first, first + k, first + k + 1])
			first += sizes
		if sizes == (half + 1) * 2:
			_cast_points = first


## The shadow of a box's footprint `corners` (screen) cast by `reach`: the hull
## of the footprint and the footprint moved by `reach`.
static func swept(corners: Array, reach: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in corners:
		pts.append(p)
		pts.append(p + reach)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull


## A flat ellipse on the floor.
static func ellipse(c: Vector2, rx: float, ry: float, sides := ELLIPSE_SIDES) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in sides:
		var a := TAU * float(k) / sides
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## The front face of a box from `rect` (screen), shaded by the light: the left
## edge lit, the right side in shade, darker toward the floor. Draw it over the
## face's fill.
static func shade_face(canvas: CanvasItem, style: ArtStyle, rect: Rect2) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	# The shaded right part: a wedge that grows toward the right edge.
	var bands := 5
	for k in bands:
		var f := float(k) / bands
		var x := rect.position.x + rect.size.x * (0.55 + 0.45 * f)
		canvas.draw_rect(Rect2(x, rect.position.y, rect.end.x - x, rect.size.y),
			Color(style.ink, style.shade_side / bands))
	# The lit left edge.
	canvas.draw_rect(Rect2(rect.position, Vector2(minf(4.0, rect.size.x * 0.12), rect.size.y)),
		Color(style.bone, style.lit_side))
	# Darker toward the floor (light comes from above).
	occlusion_up(canvas, style, Vector2(rect.position.x, rect.end.y), rect.size.x, minf(rect.size.y * 0.5, 26.0))


## Ambient occlusion: a dark band rising `height` from the floor line that
## starts at `left` and is `width` wide (fading upward).
static func occlusion_up(canvas: CanvasItem, style: ArtStyle, left: Vector2, width: float, height: float) -> void:
	for k in AO_LAYERS:
		var h := height * float(k + 1) / AO_LAYERS
		canvas.draw_rect(Rect2(left.x, left.y - h, width, h), Color(style.ink, AO_ALPHA / AO_LAYERS * 0.8))


## Ambient occlusion on the floor at the foot of a wall or block: a dark band
## from the floor line at `left`, `width` wide, `reach` toward the camera.
static func occlusion_floor(canvas: CanvasItem, style: ArtStyle, left: Vector2, width: float, reach: float) -> void:
	for k in AO_LAYERS:
		var h := reach * float(k + 1) / AO_LAYERS
		canvas.draw_rect(Rect2(left.x, left.y, width, h), Color(style.ink, AO_ALPHA / AO_LAYERS))


## A pole or post's two sides from `foot` up `height`, `width` wide: the left
## half lit, the right half shaded. Draw it over the post.
static func shade_post(canvas: CanvasItem, style: ArtStyle, foot: Vector2, width: float, height: float) -> void:
	canvas.draw_rect(Rect2(foot.x, foot.y - height, width / 2.0, height), Color(style.ink, style.shade_side * 0.8))
	canvas.draw_rect(Rect2(foot.x - width / 2.0, foot.y - height, minf(2.0, width / 3.0), height),
		Color(style.bone, style.lit_side))


# --- Ground relief (ground depth 2026-11-10) ---
# The ground was drawn flat, looked at straight down, while everything on it is
# seen at 3/4. A change of ground height is drawn the way that camera shows it:
# a drop toward the camera shows its front face (a riser), a drop away from it
# only the lit lip of the upper edge, and either throws a shadow on the lower
# ground when the light comes over it. View only: nothing here moves a fighter.

## The lit lip along the upper edge of a ledge (bone, this alpha) and its width.
const LEDGE_LIP := 0.42
const LEDGE_LIP_WIDTH := 1.5
## How much a riser darkens from its top to its foot, and the dark line at its foot.
const LEDGE_FOOT_DARK := 0.5
const LEDGE_FOOT_LINE := 0.55
## The shadow a ledge throws on the lower ground, over the world's shadow_alpha.
const LEDGE_CAST := 0.8
## How far that shadow reaches, in ledge heights along the light.
const LEDGE_CAST_REACH := 2.2
## The far side of a ledge: how far the dark band past its lip reaches (in ledge heights) and how dark.
const LEDGE_FALL := 1.1
const LEDGE_FALL_DARK := 0.42
## Below this much of `low` pointing down the screen, the riser faces away and isn't seen.
const LEDGE_FACING := 0.2


## A change of ground height along the screen segment `a` to `b`. `low` is the
## screen direction (unit) from the edge toward the lower ground, `height` the
## drop in screen pixels and `face` the riser's color (the ground's, a little
## darker; with `fill` false the caller has drawn the riser and only its shading is added). Draw it over the ground, before anything standing on it.
static func ledge(canvas: CanvasItem, style: ArtStyle, a: Vector2, b: Vector2, low: Vector2, height: float,
		face: Color, strength := 1.0, fill := true) -> void:
	if height <= 0.0 or a.distance_squared_to(b) < 1.0:
		return
	var foot_a := a
	var foot_b := b
	var seen := low.y > LEDGE_FACING and absf(b.x - a.x) > 1.0
	if seen:
		foot_a = a + Vector2(0, height)
		foot_b = b + Vector2(0, height)
	# The shadow on the lower ground: along the one light, and a contact shade under a riser.
	var light := style.shadow_dir.normalized()
	var over := low.dot(light)
	var none := Color(style.ink, 0.0)
	if over > 0.1:
		var reach := style.shadow_dir * height * LEDGE_CAST_REACH * over
		_quad(canvas, foot_a, foot_b, foot_b + reach, foot_a + reach,
			Color(style.ink, style.shadow_alpha * LEDGE_CAST * strength * face.a), none)
	if seen:
		_quad(canvas, foot_a, foot_b, foot_b + Vector2(0, height * 0.8), foot_a + Vector2(0, height * 0.8),
			Color(style.ink, AO_ALPHA * strength * face.a), none)
		if fill:
			_quad(canvas, a, b, foot_b, foot_a, Color(face.lightened(0.06), face.a), Color(face.lerp(style.ink, LEDGE_FOOT_DARK), face.a))
		else:
			_quad(canvas, a, b, foot_b, foot_a, none, Color(style.ink, LEDGE_FOOT_DARK * face.a))
		canvas.draw_line(foot_a, foot_b, Color(style.ink, LEDGE_FOOT_LINE * strength * face.a), 1.5)
		canvas.draw_line(a, b, Color(style.bone, LEDGE_LIP * strength * face.a), LEDGE_LIP_WIDTH)
		return
	# The far or side edge: the ground falls out of sight behind its own lip. A soft
	# dark band past the edge (never a hard line, which reads as a crack), and the lip
	# lit where it faces the light.
	var fall := low * height * LEDGE_FALL
	_quad(canvas, a, b, b + fall, a + fall, Color(style.ink, LEDGE_FALL_DARK * strength * face.a), none)
	canvas.draw_line(a, b, Color(style.bone, LEDGE_LIP * (0.3 + 0.7 * maxf(-over, 0.0)) * strength * face.a), LEDGE_LIP_WIDTH)


## A four-cornered polygon shaded from `from` (its first two corners) to `to`.
static func _quad(canvas: CanvasItem, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, from: Color, to: Color) -> void:
	# Every quad here is a parallelogram: one with no area can't be triangulated.
	if absf((p1 - p0).cross(p3 - p0)) < 1.0:
		return
	canvas.draw_polygon(PackedVector2Array([p0, p1, p2, p3]), PackedColorArray([from, from, to, to]))


## A ledge along a bent line of screen points (a contour, a bank, a ring's
## arc), all of it dropping toward `low`.
static func ledge_line(canvas: CanvasItem, style: ArtStyle, pts: PackedVector2Array, low: Vector2, height: float,
		face: Color, strength := 1.0, fill := true) -> void:
	for k in pts.size() - 1:
		ledge(canvas, style, pts[k], pts[k + 1], low, height, face, strength, fill)


## A smooth height field of long crossing waves at (x, y): each wave is
## [direction and frequency (Vector2), height, phase].
static func rolling(x: float, y: float, waves: Array) -> float:
	var h := 0.0
	for w in waves:
		var k: Vector2 = w[0]
		h += sin(k.dot(Vector2(x, y)) + float(w[2])) * float(w[1])
	return h


## Terraces: a height field cut into shelves at `levels`, a ledge along each
## shelf's edge. This finds the ledges through one cell (x, y) of `cell` world
## pixels: the contour of each level (marching squares over the corners'
## `height_at(x, y)`), its crossings nudged by a fixed `wobble` per cell edge, so
## the line wanders the same way seen from either cell. Returns the pieces as
## [from, to (world pixels), low (the screen direction the ground drops in)],
## the same every time: a painter keeps them per cell and draws them with
## `ledge`. `y_scale` is the camera's squash.
static func cell_ledges(x: int, y: int, cell: float, height_at: Callable, levels: Array, wobble := 0.3,
		y_scale := 0.8) -> Array:
	var out := []
	var h := [height_at.call(x, y), height_at.call(x + 1, y), height_at.call(x + 1, y + 1), height_at.call(x, y + 1)]
	for li in levels.size():
		var level: float = levels[li]
		var cross := PackedVector2Array()
		# The cell's four edges as corner pairs (top, right, bottom, left) and where each starts, along x (0) or y (1).
		for e in [[0, 1, Vector3i(0, 0, 0)], [1, 2, Vector3i(1, 0, 1)], [3, 2, Vector3i(0, 1, 0)], [0, 3, Vector3i(0, 0, 1)]]:
			var ha: float = h[e[0]]
			var hb: float = h[e[1]]
			if (ha > level) == (hb > level):
				continue
			var id: Vector3i = e[2] + Vector3i(x, y, 0)
			var seed := id.x * 131 + id.y * 71 + id.z * 7 + li * 3
			var t := (level - ha) / (hb - ha) + (fposmod(sin(float(seed) * 12.9898) * 43758.5453, 1.0) - 0.5) * wobble
			t = clampf(t, 0.08, 0.92)
			cross.append((Vector2(id.x, id.y) + (Vector2(t, 0) if id.z == 0 else Vector2(0, t))) * cell)
		var down := Vector2(h[0] + h[3] - h[1] - h[2], (h[0] + h[1] - h[2] - h[3]) * y_scale)
		if cross.size() < 2 or down.length_squared() < 0.0001:
			continue
		for k in range(0, cross.size() - 1, 2):
			out.append([cross[k], cross[k + 1], down.normalized()])
	return out


## A level for `steps` that means "no floor here": no step is drawn against it.
const NO_FLOOR := -99


## Steps between the tiles of a paved floor whose tiles stand at whole levels:
## for each tile of `seen`, its far and left edges where the neighbor's level
## differs (the other two edges are a neighbor's). `corner(tile)` is the tile's
## top left on screen, `size` a tile's size there, `level_at(tile)` its level
## (NO_FLOOR off the floor), `drop` a level's height in screen pixels and
## `face_at(tile)` the color of the riser under that tile's edge. With `masonry`
## a riser is drawn in the wall's stone courses.
static func steps(canvas: CanvasItem, style: ArtStyle, seen: Rect2i, size: Vector2, corner: Callable, level_at: Callable,
		drop: float, face_at: Callable, masonry := true) -> void:
	for y in range(seen.position.y, seen.end.y):
		for x in range(seen.position.x, seen.end.x):
			var t := Vector2i(x, y)
			var here: int = level_at.call(t)
			if here == NO_FLOOR:
				continue
			for side in [Vector2i(0, -1), Vector2i(-1, 0)]:
				var there: int = level_at.call(t + side)
				if there == NO_FLOOR or there == here:
					continue
				var top: Vector2 = corner.call(t)
				var b := top + (Vector2(size.x, 0) if side.y != 0 else Vector2(0, size.y))
				# From the edge toward the lower tile: this one when the neighbor is higher.
				var low := -Vector2(side) if there > here else Vector2(side)
				var face: Color = face_at.call(t + side if there > here else t)
				var fall := drop * absi(there - here)
				if masonry and low.y > 0.0:
					TerrainArt.draw_face(canvas, Rect2(top, Vector2(size.x, fall)), x + y, face)
				ledge(canvas, style, top, b, low, fall, face, 1.0, not (masonry and low.y > 0.0))
