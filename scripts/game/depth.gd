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
	var alpha := style.shadow_alpha * strength
	var reach := style.shadow_dir * height
	for k in SOFT_LAYERS:
		var grow := 1.0 + SOFT_GROW * k
		canvas.draw_colored_polygon(_cast_shape(feet, half_width * grow, reach * (0.94 + 0.04 * k)),
			Color(style.ink, alpha / float(SOFT_LAYERS)))
	for k in SOFT_LAYERS:
		var grow := 0.7 + SOFT_GROW * k
		canvas.draw_colored_polygon(ellipse(feet, half_width * grow, half_width * BLOB_FLAT * grow),
			Color(style.ink, alpha * BLOB_DARK / float(SOFT_LAYERS)))


## The cast shadow's outline: a tapered shape from the feet to `feet + reach`,
## rounded at both ends.
static func _cast_shape(feet: Vector2, w: float, reach: Vector2) -> PackedVector2Array:
	var tip := feet + reach
	var dir := reach.normalized() if reach.length() > 0.01 else Vector2.RIGHT
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array()
	var half := ELLIPSE_SIDES / 2
	# The foot's round end, from one side round the back to the other.
	for k in half + 1:
		var t := PI * float(k) / half
		pts.append(feet + side * cos(t) * w - dir * sin(t) * w * BLOB_FLAT)
	# The tip's round end, from that side round the front and back.
	var tw := w * TIP_NARROW
	for k in half + 1:
		var t := PI * float(k) / half
		pts.append(tip - side * cos(t) * tw + dir * sin(t) * tw * BLOB_FLAT)
	return pts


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
