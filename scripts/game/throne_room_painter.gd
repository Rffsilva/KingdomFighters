extends RefCounted
## The throne room, drawn (The castle, step 1). A PLACEHOLDER: flat shapes in the game's palette so the room is playable
## and its three stations read from the door; the final low-poly art replaces what is drawn here and keeps the same
## calls (`draw_ground`, `props`, `highlight`). Every colour comes from ArtStyle.

const ArenaView := preload("res://scripts/game/arena_view.gd")

var layout: ThroneRoomLayout
var style: ArtStyle
var view: ArenaView
## The station the character stands at (its id), lit while it is.
var highlight: StringName = &""
const STONE := 48
const WALL_HEIGHT := 60.0


func _init(room: ThroneRoomLayout, art: ArtStyle, arena_view: ArenaView) -> void:
	layout = room
	style = art
	view = arena_view


func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p * CombatSim.UNITS_PER_PX))


func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color, line := 1.5) -> void:
	canvas.draw_colored_polygon(pts, fill)
	if line > 0.0:
		canvas.draw_polyline(PackedVector2Array(pts) + PackedVector2Array([pts[0]]), style.ink, line)


## A box standing on the floor: its top, its front and its right side.
func _box(canvas: CanvasItem, r: Rect2, height: float, top: Color, front: Color) -> void:
	var a := at(r.position)
	var b := at(Vector2(r.end.x, r.position.y))
	var c := at(r.end)
	var d := at(Vector2(r.position.x, r.end.y))
	var up := Vector2(0, -height)
	_poly(canvas, PackedVector2Array([d, c, c + up, d + up]), front)
	_poly(canvas, PackedVector2Array([b, c, c + up, b + up]), front.darkened(0.25))
	_poly(canvas, PackedVector2Array([a + up, b + up, c + up, d + up]), top)


func draw_ground(canvas: CanvasItem) -> void:
	var b := Rect2(layout.bounds)
	var shades := [style.stone_dark, style.stone, style.stone_light]
	var step := float(STONE)
	var y := b.position.y
	var row := 0
	while y < b.end.y:
		var x := b.position.x
		var col := 0
		while x < b.end.x:
			var w := minf(step, b.end.x - x)
			var h := minf(step, b.end.y - y)
			canvas.draw_colored_polygon(PackedVector2Array([at(Vector2(x, y)), at(Vector2(x + w, y)), at(Vector2(x + w, y + h)), at(Vector2(x, y + h))]),
				shades[(row * 2 + col * 3 + (row * col) % 2) % 3])
			x += step
			col += 1
		y += step
		row += 1
	# A rug from the door to the dais.
	var rug := Rect2(-34, layout.throne.end.y, 68, layout.door.position.y - layout.throne.end.y)
	canvas.draw_colored_polygon(PackedVector2Array([at(rug.position), at(Vector2(rug.end.x, rug.position.y)), at(rug.end), at(Vector2(rug.position.x, rug.end.y))]),
		style.banner.darkened(0.2))
	# The door in the south wall.
	var d := Rect2(layout.door)
	canvas.draw_colored_polygon(PackedVector2Array([at(d.position), at(Vector2(d.end.x, d.position.y)), at(d.end), at(Vector2(d.position.x, d.end.y))]), style.ink)


func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var north := layout.bounds.position.y
	out.append({"y": north * CombatSim.UNITS_PER_PX, "draw": _draw_back_wall})
	out.append({"y": layout.throne.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_dais})
	out.append({"y": layout.steward.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_steward})
	out.append({"y": layout.table.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_table})
	out.append({"y": layout.roll.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_lectern})
	return out


func _lit(id: StringName) -> Color:
	return style.grace if highlight == id else style.ink


func _draw_back_wall(canvas: CanvasItem) -> void:
	var b := Rect2(layout.bounds)
	_box(canvas, Rect2(b.position.x, b.position.y - 24, b.size.x, 24), WALL_HEIGHT, style.keep_stone, style.stone_light)
	# Two braziers answering the windows' light.
	for x in [b.position.x + 60.0, b.end.x - 60.0]:
		var p := at(Vector2(x, b.position.y + 8))
		canvas.draw_circle(p + Vector2(0, -8), 8.0, style.grace)
		view.note_light(canvas, p, 120.0, style.grace)


func _draw_dais(canvas: CanvasItem) -> void:
	var t := Rect2(layout.throne)
	_box(canvas, t, float(layout.dais_rise), style.stone_light, style.keep_stone)
	var seat := Rect2(t.get_center().x - 16, t.position.y + 8, 32, 22)
	_box(canvas, seat, 26.0, style.wood_light, style.wood)
	var back := at(Vector2(seat.get_center().x, seat.position.y)) + Vector2(0, -float(layout.dais_rise) - 26.0)
	canvas.draw_rect(Rect2(back + Vector2(-18, -34), Vector2(36, 40)), style.wood_dark)
	# The family's banner behind it.
	canvas.draw_rect(Rect2(back + Vector2(-12, -70), Vector2(24, 40)), style.banner)
	if highlight == &"throne":
		canvas.draw_rect(Rect2(at(t.position) + Vector2(-2, -float(layout.dais_rise) - 2), at(t.end) - at(t.position) + Vector2(4, 4)), style.grace, false, 2.5)


func _draw_steward(canvas: CanvasItem) -> void:
	var p := at(Vector2(layout.steward.get_center().x, layout.steward.end.y))
	canvas.draw_circle(p + Vector2(0, -44), 8.0, style.bone)
	canvas.draw_rect(Rect2(p + Vector2(-9, -36), Vector2(18, 32)), style.wood_dark)
	canvas.draw_rect(Rect2(p + Vector2(8, -30), Vector2(7, 12)), style.bone.darkened(0.2))


func _draw_table(canvas: CanvasItem) -> void:
	var t := Rect2(layout.table)
	_box(canvas, t, 28.0, style.stone_light, style.wood)
	# The castle model: a keep and two towers on the table's top.
	var c := at(t.get_center()) + Vector2(0, -28)
	canvas.draw_rect(Rect2(c + Vector2(-16, -22), Vector2(32, 22)), style.keep_stone)
	for dx in [-26.0, 20.0]:
		canvas.draw_rect(Rect2(c + Vector2(dx, -16), Vector2(8, 16)), style.stone_light)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -22), c + Vector2(8, -22), c + Vector2(0, -34)]), style.banner)
	view.note_light(canvas, c, 90.0, style.grace_pale)
	if highlight == &"table":
		canvas.draw_rect(Rect2(at(t.position) + Vector2(-3, -31), at(t.end) - at(t.position) + Vector2(6, 6)), style.grace, false, 2.5)


func _draw_lectern(canvas: CanvasItem) -> void:
	var r := Rect2(layout.roll)
	_box(canvas, r, 30.0, style.bone, style.wood)
	if highlight == &"roll":
		canvas.draw_rect(Rect2(at(r.position) + Vector2(-3, -33), at(r.end) - at(r.position) + Vector2(6, 6)), style.grace, false, 2.5)
