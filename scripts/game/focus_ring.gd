class_name FocusRing
extends RefCounted
## The highlight on the tile a gamepad or keyboard has focused: a bright
## double border drawn on top of the tile, so an icon or picture can't cover it.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")


static func draw_on(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect.grow(-1), STYLE.ink, false, 5.0)
	canvas.draw_rect(rect.grow(-1), STYLE.grace_pale, false, 3.0)
