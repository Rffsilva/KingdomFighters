extends RefCounted

const ArenaView := preload("res://scripts/game/arena_view.gd")
## What lies outside the castle's outline (courtyard look pass 2026-11-14, view only): the land past the wall, the moat
## hugging it, the curtain wall that follows the outline in steps with a tower at each corner, the timber bridge and
## the road leaving the gatehouse. Nothing here moves a spot or a wall: the wall is drawn on the sim's stepped
## cuts (`CourtyardLayout.outline_cuts`). Every function takes the painter (`CourtyardPainter`) and draws with its
## helpers; the ground part is drawn once on the floor's canvas, the wall and towers in the props' depth order.

## The curtain wall: how thick, how tall, the teeth on its outer edge.
const WALL_THICKNESS := 44.0
const WALL_HEIGHT := 86.0
const TOOTH_W := 15.0
const TOOTH_H := 13.0
const TOOTH_STEP := 26.0
## The moat: how wide it is past the outline, how far it reaches in under the wall, and how much wider it is in front
## of the gatehouse.
const MOAT_WIDTH := 96.0
const MOAT_INNER := 46.0
const MOAT_GATE_DEPTH := 95.0
## The land's grass past the moat (courtyard pixels) and how far past the ground it is drawn.
const LAND_REACH := 700.0
## Corner towers.
const TOWER_W := 84.0
const TOWER_H := 156.0
## The bridge: its deck width and the road past it.
const ROAD_HALF := 46.0
const ROAD_LENGTH := 520.0
const BRIDGE_HALF := 62.0
## Where the road, straight south from the bridge, begins to bend east (courtyard y).
const ROAD_BEND_Y := 1220.0
const TREE_SPACING := 150.0

static var _ring_cache := {}


## The outline moved outward by `d` courtyard pixels (mitered), for a clockwise outline in y-down coordinates.
static func offset(outline: PackedVector2Array, d: float) -> PackedVector2Array:
	var n := outline.size()
	var out := PackedVector2Array()
	for i in n:
		var prev := outline[(i + n - 1) % n]
		var v := outline[i]
		var next := outline[(i + 1) % n]
		var d1 := (v - prev).normalized()
		var d2 := (next - v).normalized()
		var n1 := Vector2(d1.y, -d1.x)
		var n2 := Vector2(d2.y, -d2.x)
		out.append(v + (n1 + n2) / (1.0 + n1.dot(n2)) * d)
	return out


static func _quad(p, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	return PackedVector2Array([p.at(a), p.at(b), p.at(c), p.at(d)])


## The land, the moat and the road, drawn on the ground after the castle's own ground (it covers the solid rects past
## the outline, which the wall stands on).
static func draw_land(p, canvas: CanvasItem) -> void:
	var layout: CourtyardLayout = p.layout
	var style: ArtStyle = p.style
	var b := Rect2(layout.bounds)
	var land := style.grass.darkened(0.08)
	# The solid cuts and the margin round the ground: land.
	var far := b.grow(LAND_REACH)
	for r in [Rect2(far.position, Vector2(far.size.x, b.position.y - far.position.y)),
			Rect2(far.position.x, b.end.y, far.size.x, far.end.y - b.end.y),
			Rect2(far.position.x, b.position.y, b.position.x - far.position.x, b.size.y),
			Rect2(b.end.x, b.position.y, far.end.x - b.end.x, b.size.y)]:
		canvas.draw_colored_polygon(p._ground_rect(r), land)
	for cut in layout.outline_cuts():
		var r := Rect2(cut)
		if r.size.x > 0.0 and r.size.y > 0.0:
			canvas.draw_colored_polygon(p._ground_rect(r), land)
	# Lighter and darker turf, then the tufts.
	for k in 110:
		var q := far.position + Vector2(p._noise(k * 3 + 401) * far.size.x, p._noise(k * 3 + 402) * far.size.y)
		if _inside(layout, q, 20.0):
			continue
		var tone := land.lightened(0.07) if k % 2 == 0 else land.darkened(0.12)
		canvas.draw_colored_polygon(p._blob(q, 70.0 + p._noise(k * 3 + 403) * 110.0, k + 50), Color(tone, 0.6))
	# The moat.
	var inner := offset(layout.outline, MOAT_INNER)
	var outer := offset(layout.outline, MOAT_INNER + MOAT_WIDTH)
	var n := inner.size()
	for i in n:
		var j := (i + 1) % n
		canvas.draw_colored_polygon(_quad(p, inner[i], inner[j], outer[j], outer[i]), style.water.lightened(0.16))
	# The pool in front of the gatehouse.
	var gate := Rect2(layout.open_world_gate)
	var pool := Rect2(gate.position.x - 60.0, layout.outline[7].y + 10.0, gate.size.x + 120.0, gate.end.y - layout.outline[7].y + MOAT_GATE_DEPTH - 10.0)
	canvas.draw_colored_polygon(p._ground_rect(pool), style.water.lightened(0.16))
	# Deeper water in the middle of the band, lighter bank lines, ripples.
	var mid := offset(layout.outline, MOAT_INNER + MOAT_WIDTH * 0.5)
	var mid_line := PackedVector2Array()
	for v in mid:
		mid_line.append(p.at(v))
	mid_line.append(mid_line[0])
	canvas.draw_polyline(mid_line, style.water.darkened(0.05), 26.0)
	var bank := PackedVector2Array()
	for v in outer:
		bank.append(p.at(v))
	bank.append(bank[0])
	canvas.draw_polyline(bank, style.water_light, 4.0)
	canvas.draw_polyline(bank, Color(style.grass.lightened(0.1), 0.9), 2.0)
	for i in n:
		var j := (i + 1) % n
		var a: Vector2 = mid[i]
		var c: Vector2 = mid[j]
		var len := a.distance_to(c)
		var steps := int(len / 110.0)
		for k in steps:
			var q := a.lerp(c, (k + 0.5 + 0.35 * p._noise(i * 13 + k)) / maxf(steps, 1.0))
			_ripple(p, canvas, q, 14.0 + 12.0 * p._noise(i * 7 + k), style.water_light)
	# The road past the bridge, and the bridge's deck.
	_draw_road(p, canvas, gate)
	# A bank of stones along the moat's outer edge, small and broken.
	for i in n:
		var j := (i + 1) % n
		var a: Vector2 = outer[i]
		var c: Vector2 = outer[j]
		var steps := int(a.distance_to(c) / 34.0)
		for k in steps:
			if p._noise(i * 29 + k) < 0.4:
				continue
			var q := a.lerp(c, (k + 0.5) / maxf(steps, 1.0))
			var s := Vector2(q.x, q.y)
			canvas.draw_colored_polygon(p._blob(s, 5.0 + 3.0 * p._noise(k + i), i * 5 + k, 6), style.stone.lightened(0.05))
	# Tufts and flowers on the land.
	for k in 200:
		var q := far.position + Vector2(p._noise(k * 5 + 407) * far.size.x, p._noise(k * 5 + 408) * far.size.y)
		if _inside(layout, q, MOAT_INNER + MOAT_WIDTH + 30.0) or _on_road(layout, q):
			continue
		var key: String = ["prop_weeds", "prop_moss", "prop_weeds", "prop_flowers"][k % 4]
		var tone := style.leaf if key != "prop_flowers" else style.bone
		TerrainArt.draw_prop(canvas, key, p.at(q), tone.darkened(0.1 * (k % 3)), Vector2.ONE * (0.8 + p._noise(k) * 0.5))


static func _ripple(p, canvas: CanvasItem, q: Vector2, w: float, color: Color) -> void:
	var c: Vector2 = p.at(q)
	var pts := PackedVector2Array()
	for k in 7:
		var a := PI * 0.1 + PI * 0.8 * k / 6.0
		pts.append(c + Vector2(cos(a) * w, sin(a) * w * 0.25))
	canvas.draw_polyline(pts, Color(color, 0.7), 1.6)


## Whether a point (courtyard pixels) lies inside the outline grown by `grow` (the castle and its moat).
static func _inside(layout: CourtyardLayout, q: Vector2, grow: float) -> bool:
	var poly := offset(layout.outline, grow) if grow != 0.0 else layout.outline
	var gate := Rect2(layout.open_world_gate)
	if Rect2(gate.position.x - 60.0, layout.outline[7].y, gate.size.x + 120.0, gate.end.y + MOAT_GATE_DEPTH - layout.outline[7].y).has_point(q):
		return true
	return Geometry2D.is_point_in_polygon(q, poly)


static func _on_road(layout: CourtyardLayout, q: Vector2) -> bool:
	return absf(q.x - _road_x(q.y)) < ROAD_HALF + 10.0 and q.y > layout.open_world_gate.end.y


## The road's middle (x) at courtyard y: it leaves the bridge straight south, then bends east.
static func _road_x(y: float) -> float:
	var t := clampf((y - ROAD_BEND_Y) / 260.0, 0.0, 1.0)
	return 360.0 * t * t * (3.0 - 2.0 * t) * 0.6


static func _draw_road(p, canvas: CanvasItem, gate: Rect2) -> void:
	var style: ArtStyle = p.style
	var y0 := gate.end.y + MOAT_GATE_DEPTH - 2.0
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := y0
	while y <= y0 + ROAD_LENGTH:
		var x := _road_x(y)
		var half: float = ROAD_HALF * (1.0 + 0.18 * p._noise(int(y)))
		left.append(p.at(Vector2(x - half, y)))
		right.append(p.at(Vector2(x + half, y)))
		y += 30.0
	right.reverse()
	left.append_array(right)
	canvas.draw_colored_polygon(left, style.dirt)
	var edge := left.duplicate()
	edge.append(edge[0])
	canvas.draw_polyline(edge, style.dirt_dark, 3.0)
	# Wheel ruts and pebbles.
	for rut in [-14.0, 14.0]:
		var line := PackedVector2Array()
		var yy := y0
		while yy <= y0 + ROAD_LENGTH:
			line.append(p.at(Vector2(_road_x(yy) + rut, yy)))
			yy += 30.0
		canvas.draw_polyline(line, style.dirt_dark, 3.0)
	# The bridge deck: planks across the water, from the gatehouse to the road.
	var deck := Rect2(-BRIDGE_HALF, gate.end.y - 4.0, BRIDGE_HALF * 2.0, MOAT_GATE_DEPTH + 10.0)
	var pts: PackedVector2Array = p._ground_rect(deck)
	TerrainArt.fill(canvas, pts, "prop_wood_top", style.wood_light)
	var row := deck.position.y + 8.0
	while row < deck.end.y:
		canvas.draw_line(p.at(Vector2(deck.position.x, row)), p.at(Vector2(deck.end.x, row)), Color(style.ink, 0.45), 1.5)
		row += 14.0
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, style.ink, 2.0)
	# Piles under the deck's sides, standing in the water.
	for side in [-1.0, 1.0]:
		for yy in [deck.position.y + 30.0, deck.position.y + 70.0]:
			var foot: Vector2 = p.at(Vector2(side * (BRIDGE_HALF - 4.0), yy + 6.0))
			canvas.draw_rect(Rect2(foot + Vector2(-4, -6), Vector2(8, 16)), style.wood_dark)
			canvas.draw_polyline(PackedVector2Array([foot + Vector2(-14, 12), foot + Vector2(14, 12)]), Color(style.water_light, 0.8), 1.6)


# --- Props: the wall, the towers, the bridge's rails and the trees ---

## The curtain wall's blocks on the sim's cuts, the corner towers, the bridge rails and the outside trees, as depth props.
static func props(p) -> Array[Dictionary]:
	var layout: CourtyardLayout = p.layout
	var u := CombatSim.UNITS_PER_PX
	var out: Array[Dictionary] = []
	var b := layout.bounds
	for cut in layout.outline_cuts():
		var r := Rect2(cut)
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var wall := Rect2()
		var side := &""
		if r.size.y <= layout.cut_step + 1 and r.size.x > layout.cut_step:
			if r.position.x <= b.position.x:
				wall = Rect2(r.end.x - WALL_THICKNESS, r.position.y, WALL_THICKNESS, r.size.y)
				side = &"west"
			else:
				wall = Rect2(r.position.x, r.position.y, WALL_THICKNESS, r.size.y)
				side = &"east"
		elif r.size.x <= layout.cut_step + 1 and r.size.y > layout.cut_step:
			if r.position.y <= b.position.y:
				wall = Rect2(r.position.x, r.end.y - WALL_THICKNESS, r.size.x, WALL_THICKNESS)
				side = &"north"
			else:
				wall = Rect2(r.position.x, r.position.y, r.size.x, WALL_THICKNESS)
				side = &"south"
		if side == &"":
			continue
		var w := wall
		var s := side
		out.append({"y": w.end.y * u, "draw": func(c): _wall(p, c, w, s)})
	for i in layout.outline.size():
		if i == 7 or i == 8:
			continue
		var v := layout.outline[i]
		var k := i
		out.append({"y": int(v.y + 8.0) * u + 1, "draw": func(c): _tower(p, c, v, k)})
	# The trees past the moat: a few along its far bank, thicker in the corners, none on the road.
	var ring := offset(layout.outline, MOAT_INNER + MOAT_WIDTH + 70.0)
	var seed := 0
	for i in ring.size():
		var a: Vector2 = ring[i]
		var c: Vector2 = ring[(i + 1) % ring.size()]
		var steps := int(a.distance_to(c) / TREE_SPACING)
		for k in steps:
			seed += 1
			var q: Vector2 = a.lerp(c, (k + 0.5) / steps) + (c - a).orthogonal().normalized() * (p._noise(seed) - 0.5) * 120.0
			if _on_road(layout, q) or (absf(q.x) < 130.0 and q.y > 960.0) or q.y > layout.bounds.end.y + 230.0 or absf(q.x) > layout.bounds.end.x + 260.0:
				continue
			if q.y < layout.bounds.position.y - 230.0:
				continue
			var pine := seed % 3 == 0
			var sd := seed
			out.append({"y": int(q.y) * u, "draw": func(cv):
				if p._on_screen(cv, p.at(q), 200.0):
					if pine:
						p._draw_pine(cv, p.at(q), sd)
					else:
						p._draw_tree(cv, p.at(q), sd)})
	# Thick corners: the four patches of ground between the ring and the ground's edge.
	var corners := [Vector2(1250, -900), Vector2(-1250, -900), Vector2(1300, 900), Vector2(-1300, 900), Vector2(0, -1020)]
	for corner in corners:
		for k in 5:
			seed += 1
			var q: Vector2 = corner + Vector2((p._noise(seed) - 0.5) * 260.0, (p._noise(seed + 99) - 0.5) * 200.0)
			if _inside(layout, q, MOAT_INNER + MOAT_WIDTH + 24.0):
				continue
			var sd := seed
			var pine := seed % 2 == 0
			out.append({"y": int(q.y) * u, "draw": func(cv):
				if p._on_screen(cv, p.at(q), 200.0):
					if pine:
						p._draw_pine(cv, p.at(q), sd)
					else:
						p._draw_tree(cv, p.at(q), sd)})
	# The bridge's rails and posts.
	var gate := Rect2(layout.open_world_gate)
	for side in [-1.0, 1.0]:
		var x: float = side * (BRIDGE_HALF - 3.0)
		var y0 := gate.end.y - 2.0
		var y1 := gate.end.y + MOAT_GATE_DEPTH + 8.0
		out.append({"y": int(y1) * u, "draw": func(cv): _rail(p, cv, Vector2(x, y0), Vector2(x, y1))})
	return out


static func _rail(p, canvas: CanvasItem, a: Vector2, b: Vector2) -> void:
	var style: ArtStyle = p.style
	var fa: Vector2 = p.at(a)
	var fb: Vector2 = p.at(b)
	if not p._in_view(canvas, Rect2(fa, fb - fa), 80.0):
		return
	p._beam(canvas, fa + Vector2(0, -34), fb + Vector2(0, -34), style.wood, 6.0, "prop_wood_face")
	p._beam(canvas, fa + Vector2(0, -18), fb + Vector2(0, -18), style.wood_dark, 5.0, "prop_wood_face")
	var n := 5
	for k in n + 1:
		var f := fa.lerp(fb, float(k) / n)
		p._beam(canvas, f, f + Vector2(0, -40), style.wood_dark, 7.0, "prop_wood_face")


static func _wall(p, canvas: CanvasItem, w: Rect2, side: StringName) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, w, WALL_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var a: Vector2 = p.at(w.position)
	var b: Vector2 = p.at(Vector2(w.end.x, w.position.y))
	var d: Vector2 = p.at(Vector2(w.position.x, w.end.y))
	var view_rect: Rect2 = ArenaView.screen_rect(canvas).grow(120.0)
	if not view_rect.intersects(Rect2(a.x, a.y - WALL_HEIGHT - TOOTH_H, b.x - a.x + 1.0, d.y - a.y + WALL_HEIGHT + TOOTH_H)):
		return
	# The walkway: a darker strip along the inside of the top, the parapet's teeth on the outer edge.
	match side:
		&"north":
			var top: float = a.y - WALL_HEIGHT
			p._merlons(canvas, a.x, b.x, top, view_rect)
		&"south":
			var top: float = d.y - WALL_HEIGHT
			p._merlons(canvas, a.x, b.x, top, view_rect)
		&"west", &"east":
			var x: float = a.x + 2.0 if side == &"west" else b.x - TOOTH_W - 2.0
			var y: float = a.y - WALL_HEIGHT + 4.0
			var k := 0
			while y < d.y - WALL_HEIGHT - 4.0:
				p._stone_rect(canvas, Rect2(x, y - TOOTH_H * 0.5, TOOTH_W, TOOTH_H), style.keep_stone, k)
				y += TOOTH_STEP
				k += 1


## A corner tower on an outline vertex: a round tower with a red tile roof.
static func _tower(p, canvas: CanvasItem, v: Vector2, k: int) -> void:
	var foot: Vector2 = p.at(v)
	if not p._in_view(canvas, Rect2(foot.x - 70.0, foot.y - 300.0, 140.0, 330.0), 40.0):
		return
	Depth.cast(canvas, p.style, foot, TOWER_W * 0.6, TOWER_H * 0.5)
	p._draw_tower(canvas, foot, TOWER_W, TOWER_H, k * 37)
