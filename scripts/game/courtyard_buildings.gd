extends RefCounted
## The castle's building parts (courtyard look pass 2026-11-14, view only): hipped roofs in the castle's three roof
## colors (red tile for the keep and the towers, slate for the stone buildings, thatch for the timber ones, all from
## the ArtStyle), doors, lit windows and arches. Every function takes the painter (`CourtyardPainter`) and draws with
## its helpers on screen points; callers stand things in depth order.

const TILE := &"tile"
const SLATE := &"slate"
const THATCH := &"thatch"


static func roof_color(style: ArtStyle, kind: StringName) -> Color:
	match kind:
		SLATE:
			return style.roof_slate
		THATCH:
			return style.roof_thatch
	return style.roof_tile


## A hipped roof over `ground` (courtyard pixels) whose walls are `wall_h` screen pixels tall: the south slope with its
## courses, the two hips and a shadow under the eave. The ridge runs along x and rises `rise` over the walls.
static func roof(p, canvas: CanvasItem, ground: Rect2, wall_h: float, rise: float, kind: StringName, overhang := 10.0) -> void:
	var style: ArtStyle = p.style
	var col := roof_color(style, kind)
	var f0: Vector2 = p.at(Vector2(ground.position.x, ground.end.y)) + Vector2(-overhang, -wall_h + overhang * 0.7)
	var f1: Vector2 = p.at(ground.end) + Vector2(overhang, -wall_h + overhang * 0.7)
	var b0: Vector2 = p.at(ground.position) + Vector2(-overhang, -wall_h - overhang * 0.2)
	var b1: Vector2 = p.at(Vector2(ground.end.x, ground.position.y)) + Vector2(overhang, -wall_h - overhang * 0.2)
	if not p._in_view(canvas, Rect2(b0.x, b0.y - rise, b1.x - b0.x, f0.y - b0.y + rise + 20.0), 60.0):
		return
	var mid := (f0.y + b0.y) / 2.0 - rise
	var inset := minf((f0.y - b0.y) * 0.5, (f1.x - f0.x) * 0.3)
	var r0 := Vector2(f0.x + inset, mid)
	var r1 := Vector2(f1.x - inset, mid)
	# The shadow the eave throws on the wall.
	canvas.draw_colored_polygon(PackedVector2Array([f0 + Vector2(overhang, 0), f1 + Vector2(-overhang, 0),
		f1 + Vector2(-overhang, 14.0), f0 + Vector2(overhang, 14.0)]), Color(style.ink, 0.35))
	p._poly(canvas, PackedVector2Array([f0, b0, r0]), col.lightened(0.1), 1.5)
	p._poly(canvas, PackedVector2Array([f1, r1, b1]), col.darkened(0.22), 1.5)
	var slope := PackedVector2Array([f0, f1, r1, r0])
	p._poly(canvas, slope, col, 1.5)
	# The lit left part of the slope, then the courses.
	canvas.draw_colored_polygon(PackedVector2Array([f0, f0.lerp(f1, 0.22), r0.lerp(r1, 0.22), r0]), Color(style.bone, 0.07))
	var courses := maxi(3, int(rise / 9.0))
	var line := Color(col.darkened(0.45), 0.55)
	for k in range(1, courses):
		var t := float(k) / courses
		var a := f0.lerp(r0, t)
		var c := f1.lerp(r1, t)
		canvas.draw_line(a, c, line, 1.4)
		if kind == THATCH:
			continue
		# Tile and slate joints between the courses, staggered.
		var t2 := float(k - 1) / courses
		var a2 := f0.lerp(r0, t2)
		var c2 := f1.lerp(r1, t2)
		var n := int(absf(c.x - a.x) / (14.0 if kind == TILE else 18.0))
		for j in n:
			var s := (float(j) + (0.5 if k % 2 == 0 else 0.0)) / maxf(n, 1.0)
			canvas.draw_line(a.lerp(c, s), a2.lerp(c2, s), Color(line, 0.35), 1.0)
	if kind == THATCH:
		# Thick straw: a ragged eave and a few long strokes down the slope.
		var n := int((f1.x - f0.x) / 12.0)
		for j in n:
			var s := (float(j) + 0.5) / n
			var top := r0.lerp(r1, s)
			var foot := f0.lerp(f1, s)
			canvas.draw_line(top.lerp(foot, 0.15), foot + Vector2(0, 3.0 + 4.0 * p._noise(j * 7)), Color(col.darkened(0.28), 0.5), 1.2)
		for j in n:
			var s := (float(j) + 0.5) / n
			canvas.draw_rect(Rect2(f0.lerp(f1, s) + Vector2(-5.0, 0), Vector2(10.0, 4.0 + 4.0 * p._noise(j * 11))), col.darkened(0.12))
	canvas.draw_line(r0, r1, col.lightened(0.28), 3.0)
	canvas.draw_line(r0, r1, style.ink, 1.0)


## A pitched gable end (the front of a building whose ridge runs toward the camera): the triangle over a wall.
static func gable(p, canvas: CanvasItem, ground: Rect2, wall_h: float, rise: float, kind: StringName, overhang := 8.0) -> void:
	var style: ArtStyle = p.style
	var col := roof_color(style, kind)
	var l: Vector2 = p.at(Vector2(ground.position.x, ground.end.y)) + Vector2(-overhang, -wall_h)
	var r: Vector2 = p.at(ground.end) + Vector2(overhang, -wall_h)
	var apex := Vector2((l.x + r.x) / 2.0, l.y - rise)
	if not p._in_view(canvas, Rect2(l.x, apex.y, r.x - l.x, rise + 20.0), 60.0):
		return
	# The side slope seen past the gable (the roof's far side goes back), then the gable's own triangle.
	var back: float = (ground.size.y * 0.8) * 0.9
	p._poly(canvas, PackedVector2Array([l, apex, apex + Vector2(0, -back * 0.3), l + Vector2(0, -back * 0.3)]), col.lightened(0.08), 1.5)
	p._poly(canvas, PackedVector2Array([l, r, apex]), col.darkened(0.12), 1.5)
	for k in range(1, 4):
		var t := float(k) / 4.0
		canvas.draw_line(l.lerp(apex, t), r.lerp(apex, t), Color(col.darkened(0.45), 0.5), 1.3)
	canvas.draw_line(l, apex, col.lightened(0.25), 2.5)
	canvas.draw_line(r, apex, col.lightened(0.1), 2.5)


## A lit window with an arched top, `c` the middle of its foot (screen).
static func window(p, canvas: CanvasItem, c: Vector2, w: float, h: float, lit := true, arched := true) -> void:
	var style: ArtStyle = p.style
	var pts := PackedVector2Array([c + Vector2(-w / 2.0, 0), c + Vector2(-w / 2.0, -h + (w / 2.0 if arched else 0.0))])
	if arched:
		for k in range(1, 6):
			var a := PI + PI * k / 6.0
			pts.append(c + Vector2(cos(a) * w / 2.0, -h + w / 2.0 + sin(a) * w / 2.0))
	else:
		pts.append(c + Vector2(-w / 2.0, -h))
		pts.append(c + Vector2(w / 2.0, -h))
	pts.append(c + Vector2(w / 2.0, -h + (w / 2.0 if arched else 0.0)))
	pts.append(c + Vector2(w / 2.0, 0))
	var glow := style.grace.darkened(0.1) if lit else style.void_color
	var frame := PackedVector2Array()
	for q in pts:
		frame.append(c + (q - c) * Vector2(1.28, 1.08))
	p._poly(canvas, frame, style.keep_light, 1.5)
	p._poly(canvas, pts, glow, 1.0)
	if lit:
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.3, -2.0), c + Vector2(-w * 0.3, -h * 0.55), c + Vector2(w * 0.3, -h * 0.55), c + Vector2(w * 0.3, -2.0)]),
			Color(style.grace_pale, 0.45))
	canvas.draw_line(c + Vector2(0, 0), c + Vector2(0, -h + 2.0), style.ink, 1.5)
	canvas.draw_line(c + Vector2(-w / 2.0, -h * 0.45), c + Vector2(w / 2.0, -h * 0.45), style.ink, 1.5)


## A door in a wall: `foot` the middle of its sill (screen), a plank door, iron straps and a stone lintel.
static func door(p, canvas: CanvasItem, foot: Vector2, w: float, h: float, open := false) -> void:
	var style: ArtStyle = p.style
	var r := Rect2(foot.x - w / 2.0, foot.y - h, w, h)
	p._poly(canvas, p._rect(r.grow_individual(5.0, 5.0, 5.0, 0.0)), style.keep_light, 1.5)
	if open:
		p._poly(canvas, p._rect(r), style.void_color, 1.0)
		var lit := Rect2(r.position + Vector2(4.0, h * 0.45), Vector2(w - 8.0, h * 0.55))
		canvas.draw_rect(lit, Color(style.grace_dark, 0.35))
		return
	p._textured(canvas, p._rect(r), "prop_wood_face", style.wood, 1.0)
	canvas.draw_line(Vector2(foot.x, r.position.y), Vector2(foot.x, foot.y), style.ink, 1.5)
	for y in [0.25, 0.7]:
		canvas.draw_line(Vector2(r.position.x, r.position.y + h * y), Vector2(r.end.x, r.position.y + h * y), style.iron, 3.0)
	canvas.draw_circle(Vector2(foot.x - 5.0, foot.y - h * 0.45), 1.8, style.grace)
	canvas.draw_circle(Vector2(foot.x + 5.0, foot.y - h * 0.45), 1.8, style.grace)


## A stone arch's opening filled by `fill` (a shut double door when it is wood): used by the keep's front.
static func arch_poly(foot: Vector2, half: float, spring: float) -> PackedVector2Array:
	var pts := PackedVector2Array([foot + Vector2(-half, 0)])
	for k in 13:
		var a := PI + PI * k / 12.0
		pts.append(foot + Vector2(cos(a) * half, -spring + sin(a) * half))
	pts.append(foot + Vector2(half, 0))
	return pts


## Teeth along a stretch of wall top on the screen (`x0` to `x1`), standing on `top`.
static func teeth(p, canvas: CanvasItem, x0: float, x1: float, top: float, view_rect: Rect2) -> void:
	p._merlons(canvas, x0, x1, top, view_rect)
