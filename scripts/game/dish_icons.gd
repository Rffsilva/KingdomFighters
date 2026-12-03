class_name DishIcons
extends RefCounted
## The four dishes' pictures (Trades step 2, view only, drawn in code with the palette: no art files): Stew a bowl with
## steam, Pie a golden dome, Roast a leg on the bone, Honey cake layers with a drip. `draw` paints on any CanvasItem.


## Draws `dish` centred on `c`, about `s` pixels across, on a small plate.
static func draw(canvas: CanvasItem, c: Vector2, s: float, dish: StringName, style: ArtStyle, alpha := 1.0) -> void:
	var r := s * 0.5
	canvas.draw_circle(c, r, Color(style.ink, 0.8 * alpha))
	canvas.draw_arc(c, r, 0.0, TAU, 20, Color(style.bone, 0.85 * alpha), maxf(s * 0.07, 1.0), true)
	match dish:
		&"stew":
			var bowl := PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.05), c + Vector2(r * 0.6, -r * 0.05), c + Vector2(r * 0.4, r * 0.5), c + Vector2(-r * 0.4, r * 0.5)])
			canvas.draw_colored_polygon(bowl, Color(style.wood_dark, alpha))
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.2), Vector2(r * 1.1, r * 0.2)), Color(style.hay.darkened(0.2), alpha))
			for k in 2:
				canvas.draw_line(c + Vector2(-r * 0.2 + k * r * 0.4, -r * 0.3), c + Vector2(-r * 0.1 + k * r * 0.4, -r * 0.7), Color(style.bone, 0.7 * alpha), maxf(s * 0.06, 1.0))
		&"pie":
			canvas.draw_circle(c + Vector2(0, r * 0.1), r * 0.62, Color(style.hay.darkened(0.1), alpha))
			canvas.draw_arc(c + Vector2(0, r * 0.1), r * 0.62, 0.0, TAU, 16, Color(style.wood, alpha), maxf(s * 0.07, 1.0), true)
			for k in 3:
				canvas.draw_line(c + Vector2(-r * 0.3 + k * r * 0.3, -r * 0.3), c + Vector2(-r * 0.3 + k * r * 0.3, r * 0.1), Color(style.wood_dark, alpha), maxf(s * 0.05, 1.0))
		&"roast":
			canvas.draw_circle(c + Vector2(-r * 0.15, -r * 0.1), r * 0.5, Color(style.wood.lightened(0.1), alpha))
			canvas.draw_line(c + Vector2(r * 0.1, r * 0.2), c + Vector2(r * 0.65, r * 0.65), Color(style.bone, alpha), maxf(s * 0.1, 1.5))
			canvas.draw_circle(c + Vector2(r * 0.7, r * 0.7), r * 0.14, Color(style.bone, alpha))
		&"honey_cake":
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.55, r * 0.1), Vector2(r * 1.1, r * 0.4)), Color(style.wood_light, alpha))
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.45, -r * 0.3), Vector2(r * 0.9, r * 0.4)), Color(style.hay, alpha))
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.4), Vector2(r * 1.0, r * 0.14)), Color(style.grace, alpha))
			canvas.draw_rect(Rect2(c + Vector2(r * 0.1, -r * 0.3), Vector2(r * 0.12, r * 0.4)), Color(style.grace, alpha))
		_:
			canvas.draw_circle(c, r * 0.4, Color(style.bone, 0.5 * alpha))
