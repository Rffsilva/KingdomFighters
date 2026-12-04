extends RefCounted
## The keep (courtyard look pass 2026-11-14, view only): thick walls with their tops showing and teeth, a tall back wall
## with three windows, roofed wings on each side of the open front, and a great arch with open doors (or one shut
## door below level 10) over the steps. The hall's floor and its red carpet are drawn on the ground. The hall's
## stations keep the throne room's old look and are drawn by the painter.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const Buildings := preload("res://scripts/game/courtyard_buildings.gd")

## The keep's side walls, back wall and the front wings: how tall each stands (screen px).
const SIDE_HEIGHT := 150.0
const BACK_HEIGHT := 204.0
const WING_HEIGHT := 76.0
const WING_ROOF := 52.0
## The back wall's windows: where (courtyard x), how big (screen px) and how high their sills are.
const WINDOW_X := [-215.0, 0.0, 215.0]
const WINDOW_W := 30.0
const WINDOW_H := 54.0
const WINDOW_SILL := 130.0
## The great arch over the steps: its pillar thickness and its height (screen px), and how far its spring is.
const ARCH_THICK := 24.0
const ARCH_SPRING := 112.0
const WALL_HEIGHT := 44.0
## The steps into the hall: treads, the riser's height and the cheek walls' width.
const KEEP_TREADS := 6
const RISER := 5.0
const CHEEK := 9.0
const CARPET_HALF := 40.0
const CARPET_TRIM := 5.0


## The hall's floor trimmed with its carpet: from the foot of the steps to the dais.
static func draw_ground(p, canvas: CanvasItem) -> void:
	var layout: CourtyardLayout = p.layout
	var style: ArtStyle = p.style
	_flight(p, canvas, Rect2(layout.keep_steps()), KEEP_TREADS, 0.0, WALL_HEIGHT * 0.6)
	var y0 := float(layout.keep.end.y) + 6.0
	var y1 := float(layout.throne.end.y) + 6.0
	var rect := Rect2(-CARPET_HALF, y1, CARPET_HALF * 2.0, y0 - y1)
	var red := style.banner.darkened(0.12)
	canvas.draw_colored_polygon(p._ground_rect(rect), red)
	canvas.draw_colored_polygon(p._ground_rect(rect.grow_individual(-CARPET_TRIM - 5.0, 0.0, -CARPET_TRIM - 5.0, 0.0)), red.lightened(0.07))
	for x in [rect.position.x + 2.5, rect.end.x - 2.5, rect.position.x + CARPET_TRIM + 5.0, rect.end.x - CARPET_TRIM - 5.0]:
		canvas.draw_line(p.at(Vector2(x, y1)), p.at(Vector2(x, y0)), style.grace_dark, 2.0 if absf(x) > CARPET_HALF - 4.0 else 1.0)
	# Gold lozenges down its middle, the floor's flagstones showing at its fringe.
	var y := y1 + 30.0
	while y < y0 - 20.0:
		var c := Vector2(0, y)
		canvas.draw_colored_polygon(PackedVector2Array([p.at(c + Vector2(0, -12)), p.at(c + Vector2(14, 0)),
			p.at(c + Vector2(0, 12)), p.at(c + Vector2(-14, 0))]), Color(style.grace_dark, 0.8))
		y += 56.0
	canvas.draw_line(p.at(Vector2(rect.position.x, y0)), p.at(Vector2(rect.end.x, y0)), style.grace_dark, 3.0)


## A flight of `treads` steps across `rect` (the wall's gap), running `extend` further south, rising toward the north.
static func _flight(p, canvas: CanvasItem, rect: Rect2, treads: int, extend: float, height: float) -> void:
	var style: ArtStyle = p.style
	var region := Rect2(rect.position.x, rect.position.y, rect.size.x, rect.size.y + extend)
	var step := region.size.y / treads
	var riser_ground := RISER / ArenaView.Y_SCALE
	# A soft shadow at the flight's foot, then the treads from the north, each a lit top over a dark riser.
	for k in treads:
		var y0 := region.position.y + step * k
		var y1 := y0 + step
		var lift := 0.05 * float(treads - k) / treads
		var top := style.stone_light.lerp(style.bone, 0.1 + lift)
		canvas.draw_colored_polygon(p._ground_rect(Rect2(region.position.x, y0, region.size.x, y1 - y0 - riser_ground)), top)
		canvas.draw_colored_polygon(p._ground_rect(Rect2(region.position.x, y1 - riser_ground, region.size.x, riser_ground)),
			style.stone_dark.lerp(style.ink, 0.25))
		canvas.draw_line(p.at(Vector2(region.position.x, y0)), p.at(Vector2(region.end.x, y0)), Color(style.bone, 0.28), 1.5)
		# Wear on the tread: a few stone joints.
		var n := int(region.size.x / 50.0)
		for j in n:
			var x: float = region.position.x + (j + 0.5 + 0.3 * (p._noise(k * 9 + j) - 0.5)) * region.size.x / n
			canvas.draw_line(p.at(Vector2(x, y0 + 2.0)), p.at(Vector2(x, y1 - riser_ground - 1.0)), Color(style.ink, 0.22), 1.0)
	var foot_left: Vector2 = p.at(Vector2(region.position.x, region.end.y))
	canvas.draw_colored_polygon(PackedVector2Array([foot_left, p.at(region.end), p.at(region.end) + Vector2(0, 10.0), foot_left + Vector2(0, 10.0)]),
		Color(style.ink, 0.22))
	# The cheek walls: a stone strip along each side of the flight, from the wall's top down to the ground.
	for side in [-1.0, 1.0]:
		var x0 := region.position.x if side < 0.0 else region.end.x - CHEEK
		var x1 := x0 + CHEEK
		var n_left: Vector2 = p.at(Vector2(x0, region.position.y)) + Vector2(0, -height)
		var n_right: Vector2 = p.at(Vector2(x1, region.position.y)) + Vector2(0, -height)
		var s_left: Vector2 = p.at(Vector2(x0, region.end.y))
		var s_right: Vector2 = p.at(Vector2(x1, region.end.y))
		p._poly(canvas, PackedVector2Array([n_left, n_right, s_right, s_left]), style.keep_light.lightened(0.12), 1.5)
		canvas.draw_colored_polygon(PackedVector2Array([n_left.lerp(n_right, 0.5), n_right, s_right, s_left.lerp(s_right, 0.5)]), Color(style.ink, 0.18))
		canvas.draw_line(n_left, s_left, Color(style.bone, 0.4), 1.5)


## The keep's masses and its arch, for the painter's props.
static func props(p) -> Array[Dictionary]:
	var layout: CourtyardLayout = p.layout
	var style: ArtStyle = p.style
	var u := CombatSim.UNITS_PER_PX
	var out: Array[Dictionary] = []
	# The back wall: tall, with a top to walk on, teeth and three lit windows.
	var keep := Rect2(layout.keep)
	var back := Rect2(keep.position.x, keep.position.y - layout.keep_wall_thickness - 4.0, keep.size.x, layout.keep_wall_thickness + 4.0)
	out.append({"y": back.end.y * u, "draw": func(c): _back_wall(p, c, back)})
	for side in layout.keep_sides():
		var r := Rect2(side)
		var west := r.position.x <= keep.position.x + 1.0
		out.append({"y": r.end.y * u, "draw": func(c): _side_wall(p, c, r, west)})
	# The wings and the arch stand over the hall's front: they are drawn before everything inside the hall, so the
	# stations and the character are never hidden behind a roof.
	var behind := (keep.position.y + 260.0) * u
	for piece in layout.keep_front():
		var r := Rect2(piece)
		out.append({"y": behind, "draw": func(c): _wing(p, c, r)})
	for corner_x in [keep.position.x + layout.keep_wall_thickness / 2.0, keep.end.x - layout.keep_wall_thickness / 2.0]:
		var foot := Vector2(corner_x, keep.end.y)
		out.append({"y": int(foot.y) * u + 1, "draw": func(c): p._draw_tower(c, p.at(foot), p.TOWER_WIDTH, p.TOWER_HEIGHT, int(foot.x))})
	var steps := Rect2(layout.keep_steps())
	out.append({"y": behind + 1, "draw": func(c): _arch(p, c, steps)})
	return out


static func _back_wall(p, canvas: CanvasItem, back: Rect2) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, back, BACK_HEIGHT, style.keep_light, style.keep_stone, 1.75)
	var a: Vector2 = p.at(back.position)
	var b: Vector2 = p.at(Vector2(back.end.x, back.position.y))
	var d: Vector2 = p.at(Vector2(back.position.x, back.end.y))
	var view_rect: Rect2 = ArenaView.screen_rect(canvas).grow(120.0)
	if not view_rect.intersects(Rect2(a.x, a.y - BACK_HEIGHT - 30.0, b.x - a.x, d.y - a.y + BACK_HEIGHT + 30.0)):
		return
	Buildings.teeth(p, canvas, a.x + 4.0, b.x - 4.0, a.y - BACK_HEIGHT, view_rect)
	# A string course under the windows, three lit arched windows with their light spilling on the wall.
	canvas.draw_rect(Rect2(d.x, d.y - WINDOW_SILL + 6.0, b.x - a.x, 5.0), Color(style.keep_light, 0.6))
	for x in WINDOW_X:
		var foot: Vector2 = p.at(Vector2(x, back.end.y)) + Vector2(0, -WINDOW_SILL)
		Buildings.window(p, canvas, foot, WINDOW_W, WINDOW_H, true, true)


static func _side_wall(p, canvas: CanvasItem, r: Rect2, west: bool) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, r, SIDE_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var a: Vector2 = p.at(r.position)
	var d: Vector2 = p.at(Vector2(r.position.x, r.end.y))
	var b: Vector2 = p.at(Vector2(r.end.x, r.position.y))
	var view_rect: Rect2 = ArenaView.screen_rect(canvas).grow(120.0)
	# Teeth along the outer edge of its top.
	var x: float = a.x + 2.0 if west else b.x - 17.0
	var y: float = maxf(a.y - SIDE_HEIGHT + 4.0, view_rect.position.y - 40.0)
	var k := 0
	while y < minf(d.y - SIDE_HEIGHT - 4.0, view_rect.end.y + 40.0):
		p._stone_rect(canvas, Rect2(x, y - 6.0, 15.0, 13.0), style.keep_stone, k)
		y += 26.0
		k += 1
	# A narrow slit in the wall's end, facing the camera.
	Buildings.window(p, canvas, Vector2((d.x + p.at(r.end).x) / 2.0, d.y - 52.0), 8.0, 30.0, false, false)


## A roofed wing of the front, beside the steps: a stone base under a red tile roof that reaches back over the hall.
static func _wing(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, r, WING_HEIGHT, style.keep_light, style.keep_stone, 1.5)
	var roof_ground := Rect2(r.position.x, r.position.y - 36.0, r.size.x, r.size.y + 36.0)
	Buildings.roof(p, canvas, roof_ground, WING_HEIGHT, WING_ROOF, Buildings.TILE, 8.0)
	# Two small lit windows on the wing's front.
	var face_y: float = p.at(Vector2(r.position.x, r.end.y)).y
	for share in [0.32, 0.68]:
		var x: float = lerpf(p.at(r.position).x, p.at(Vector2(r.end.x, r.position.y)).x, share)
		Buildings.window(p, canvas, Vector2(x, face_y - 14.0), 14.0, 34.0, true, true)


## The great arch over the steps: two piers, the arch and its keystone, doors swung open (shut below level 10).
static func _arch(p, canvas: CanvasItem, steps: Rect2) -> void:
	var style: ArtStyle = p.style
	var layout: CourtyardLayout = p.layout
	var foot: Vector2 = p.at(Vector2(steps.get_center().x, steps.end.y))
	var half := steps.size.x / 2.0 - 6.0
	var spring := ARCH_SPRING
	if not p._in_view(canvas, Rect2(foot.x - half - 40.0, foot.y - 240.0, half * 2.0 + 80.0, 260.0), 40.0):
		return
	Depth.cast(canvas, style, foot, half + ARCH_THICK, 70.0, 0.7)
	if p.hall_closed:
		# One shut pair of doors: wood in the arch, iron bands, a ring.
		var door := Buildings.arch_poly(foot, half, spring)
		TerrainArt.fill(canvas, door, "prop_wood_face", style.wood)
		var shut := door.duplicate()
		shut.append(door[0])
		canvas.draw_polyline(shut, style.ink, 2.0)
		canvas.draw_line(foot + Vector2(0, -spring - half), foot, style.ink, 2.5)
		for y in [0.3, 0.62]:
			canvas.draw_line(foot + Vector2(-half, -spring * y * 1.2), foot + Vector2(half, -spring * y * 1.2), style.iron, 4.0)
		canvas.draw_circle(foot + Vector2(-9.0, -spring * 0.55), 3.0, style.grace_dark)
		canvas.draw_circle(foot + Vector2(9.0, -spring * 0.55), 3.0, style.grace_dark)
	else:
		p._open_leaves(canvas, foot, half, spring, style.wood)
	p._gate_frame(canvas, foot, half, spring, ARCH_THICK, style.keep_light)
	# The banner of the realm on each pier and a lit lantern over the arch.
	for side in [-1.0, 1.0]:
		p._draw_banner(canvas, foot + Vector2(side * (half + ARCH_THICK + 20.0), -spring - half - 40.0))
