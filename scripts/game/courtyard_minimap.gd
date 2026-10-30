class_name CourtyardMinimap
extends RefCounted
## The courtyard's minimap: the castle's walls, its doors and stations, and a
## dot for every player in their color. View only: it reads the layout and
## draws.

## The box the castle is scaled into (pixels).
const BOX := Vector2(240, 150)

var layout: CourtyardLayout


func _init(courtyard: CourtyardLayout) -> void:
	layout = courtyard


## Pixels per castle pixel.
func scale_px() -> float:
	return minf(BOX.x / layout.bounds.size.x, BOX.y / layout.bounds.size.y)


## Where a castle point (pixels) lies on a map drawn with its corner at `at`.
func to_map(at: Vector2, p: Vector2) -> Vector2:
	return at + (p - Vector2(layout.bounds.position)) * scale_px()


## Draws the map with its top-left corner at `at`. `player` is the walker's
## feet (castle pixels), `own_color` its dot; `others` are
## {"pos": Vector2, "color": Color}.
func draw(canvas: CanvasItem, at: Vector2, player: Vector2, own_color: Color, style: ArtStyle, others: Array = []) -> void:
	var k := scale_px()
	var size := Vector2(layout.bounds.size) * k
	canvas.draw_rect(Rect2(at - Vector2(4, 4), size + Vector2(8, 8)), Color(style.ink, 0.75))
	canvas.draw_rect(Rect2(at, size), Color(style.stone_dark, 0.9))
	for wall in layout.walls():
		var r := Rect2(to_map(at, Vector2(wall.position)), Vector2(wall.size) * k)
		canvas.draw_rect(r, Color(style.bone, 0.45))
	for s in layout.spots():
		if s.has("area"):
			var c := to_map(at, Vector2(s.area.get_center()))
			canvas.draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), style.grace)
	for o in others:
		var c := to_map(at, o.pos)
		canvas.draw_circle(c, 3.5, style.ink)
		canvas.draw_circle(c, 2.5, o.color)
	var me := to_map(at, player)
	canvas.draw_circle(me, 5.0, style.grace_pale)
	canvas.draw_circle(me, 3.5, own_color)
