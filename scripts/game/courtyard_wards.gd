extends RefCounted
## The three wards (courtyard look pass 2026-11-14, view only): the inner wall and the lower retaining wall with a lit
## top, a shaded face about 40 px tall toward the camera and the shadow they throw on the lower ground, and the wide
## stairs through them as real steps (treads with risers, cheek walls). The ground is flat in the sim: the steps are
## art on the ground, the heights only show in the walls.

const ArenaView := preload("res://scripts/game/arena_view.gd")

const WALL_HEIGHT := 44.0
const TREADS := 6
## How far the flight runs south of its wall (courtyard pixels), the riser's height and the cheek walls' width.
const FLIGHT_EXTEND := 54.0
const RISER := 5.0
const CHEEK := 9.0
const KEEP_TREADS := 6


## The flights of steps on the ground: through the upper wall, the lower wall and up into the keep.
static func draw_ground(p, canvas: CanvasItem) -> void:
	var layout: CourtyardLayout = p.layout
	for r in [layout.stairs_upper(), layout.stairs_lower()]:
		_flight(p, canvas, Rect2(r), TREADS, FLIGHT_EXTEND, WALL_HEIGHT)
	_flight(p, canvas, Rect2(layout.keep_steps()), KEEP_TREADS, 0.0, WALL_HEIGHT * 0.6)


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



## The inner walls (the two wall lines broken by the stairs) as props.
static func props(p) -> Array[Dictionary]:
	var layout: CourtyardLayout = p.layout
	var u := CombatSim.UNITS_PER_PX
	var out: Array[Dictionary] = []
	for wall in layout.ward_walls():
		var r := Rect2(wall)
		out.append({"y": r.end.y * u, "draw": func(c): _wall(p, c, r)})
	return out


static func _wall(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var a: Vector2 = p.at(Vector2(r.position.x, r.end.y)) + Vector2(0, -WALL_HEIGHT)
	var b: Vector2 = p.at(r.end) + Vector2(0, -WALL_HEIGHT)
	if not p._in_view(canvas, Rect2(a.x, a.y - 30.0, b.x - a.x, WALL_HEIGHT + 90.0), 120.0):
		return
	# The shadow the wall throws on the lower ground to its south, along the one light.
	Depth.ledge(canvas, style, a, b, Vector2(0, 1), WALL_HEIGHT, style.keep_stone, 1.0, false)
	p._block(canvas, r, WALL_HEIGHT, style.keep_light.lightened(0.14), style.keep_stone, 1.25)
	# The lit top: a coping along the front edge and a narrow dark line along the back.
	canvas.draw_line(a, b, Color(style.bone, 0.45), 2.0)
	canvas.draw_line(a + Vector2(0, -ArenaView.Y_SCALE * r.size.y + 2.0), b + Vector2(0, -ArenaView.Y_SCALE * r.size.y + 2.0), Color(style.ink, 0.3), 1.5)
