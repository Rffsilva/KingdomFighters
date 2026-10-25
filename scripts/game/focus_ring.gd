class_name FocusRing
extends RefCounted
## The highlight on the tile a gamepad, keyboard or mouse has focused: a light
## wash over the tile and a thick bright double border, drawn on top of it so an
## icon or picture can't cover it and a rarity rim can't be mistaken for it.
## The one look shared by every square tile (ItemTile, the creator's tiles).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## How much of the light colour washes over a focused tile.
const WASH_ALPHA := 0.22


static func draw_on(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(STYLE.grace_pale, WASH_ALPHA))
	canvas.draw_rect(rect.grow(-2), STYLE.ink, false, 8.0)
	canvas.draw_rect(rect.grow(-2), STYLE.grace_pale, false, 5.0)
