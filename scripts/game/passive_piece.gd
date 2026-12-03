class_name PassivePiece
extends Button
## One passive on the Great Tree's screen (docs/design/castle-management.md, section 5): a round seal in its branch's
## colour with the passive's glyph drawn from shapes (no art file), five pips for its ranks and, once it has a rank, the
## one number it gives. Dim while locked. Colours come from ArtStyle.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(78, 78)
## The glyph each passive wears.
const GLYPHS := {
	"delver_rare": "star", "delver_jewel": "jewel", "delver_gold": "coin", "delver_potion": "cart", "delver_sand": "hourglass", "delver_study": "scroll",
	"wanderer_camp": "tent", "wanderer_renown": "crown", "wanderer_unique": "sword", "wanderer_cart": "cart", "wanderer_boss_jewel": "jewel",
	"survivor_coins": "coin", "survivor_lump": "coin", "survivor_rarity": "star", "survivor_quest": "scroll", "survivor_chest": "clock",
	"warlord_gold": "sword", "warlord_food": "loaf", "warlord_repair": "wall", "warlord_spoils": "cart", "warlord_fallen": "cross", "warlord_drill": "sword",
	"artisan_success": "anvil", "artisan_insure": "wall", "artisan_gamble": "dice", "artisan_price": "coin", "artisan_salvage": "anvil", "artisan_vault": "wall",
}
var passive: StringName = &""
var color := Color.WHITE
var rank := 0
var max_rank := PassiveTreeConfig.MAX_RANK
## The value now, as written ("+15%"), "" at rank 0.
var value_text := ""
var locked := false
var can_buy := false


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var c := Vector2(size.x / 2.0, 33.0)
	var dim := 0.35 if locked else 1.0
	draw_circle(c, 29.0, Color(STYLE.stone_dark, 0.85))
	draw_arc(c, 27.0, 0.0, TAU, 40, Color(color, dim * (1.0 if rank > 0 else 0.7)), 3.5 if rank > 0 else 2.0)
	draw_circle(c, 23.0, Color(color.darkened(0.55), dim))
	draw_glyph(self, str(GLYPHS.get(str(passive), "star")), c, 15.0, Color(STYLE.bone, dim))
	var pip_w := 12.0
	var x0 := size.x / 2.0 - max_rank * pip_w / 2.0
	for k in max_rank:
		draw_rect(Rect2(x0 + k * pip_w + 1.0, size.y - 11.0, pip_w - 3.0, 6.0), color if k < rank else Color(STYLE.bone, 0.2))
	if value_text != "":
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_rect(Rect2(size.x - w - 6.0, 0.0, w + 6.0, 16.0), Color(STYLE.ink, 0.85))
		draw_string(font, Vector2(size.x - w - 3.0, 13.0), value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, STYLE.grace_pale)
	if can_buy:
		draw_circle(Vector2(9, 9), 5.0, STYLE.grace_pale)
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))


## A leaf, for the points waiting (also the throne room door's mark).
static func draw_leaf(ci: CanvasItem, c: Vector2, r: float, tint: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.65, -r * 0.2), c + Vector2(r * 0.5, r * 0.55),
		c + Vector2(0, r), c + Vector2(-r * 0.5, r * 0.55), c + Vector2(-r * 0.65, -r * 0.2)])
	ci.draw_colored_polygon(pts, tint)
	ci.draw_line(c + Vector2(0, r), c + Vector2(0, -r * 0.6), tint.darkened(0.45), maxf(r * 0.12, 1.0))


## One of the glyph shapes, centred on `c`, about `r` across from the middle.
static func draw_glyph(ci: CanvasItem, kind: String, c: Vector2, r: float, tint: Color) -> void:
	match kind:
		"star":
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + k * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
			ci.draw_colored_polygon(pts, tint)
		"jewel":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, -r * 0.2), c + Vector2(0, r), c + Vector2(-r * 0.8, -r * 0.2)]), tint)
			ci.draw_line(c + Vector2(-r * 0.8, -r * 0.2), c + Vector2(r * 0.8, -r * 0.2), tint.darkened(0.4), 1.5)
		"coin":
			ci.draw_circle(c, r * 0.85, tint)
			ci.draw_arc(c, r * 0.55, 0.0, TAU, 24, tint.darkened(0.45), 2.0)
		"flask":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.25, -r), c + Vector2(r * 0.25, -r), c + Vector2(r * 0.25, -r * 0.3),
				c + Vector2(r * 0.8, r * 0.8), c + Vector2(-r * 0.8, r * 0.8), c + Vector2(-r * 0.25, -r * 0.3)]), tint)
		"hourglass":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r), c + Vector2(r * 0.7, -r), c + Vector2(0, 0)]), tint)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, r), c + Vector2(r * 0.7, r), c + Vector2(0, 0)]), tint)
		"tent":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), tint)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.1), c + Vector2(r * 0.25, r * 0.8), c + Vector2(-r * 0.25, r * 0.8)]), tint.darkened(0.5))
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.6), c + Vector2(-r * 0.4, 0), c + Vector2(0, -r * 0.8),
				c + Vector2(r * 0.4, 0), c + Vector2(r, -r * 0.6), c + Vector2(r, r * 0.7)]), tint)
		"sword":
			ci.draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(r * 0.7, -r * 0.7), tint, 4.0)
			ci.draw_line(c + Vector2(-r * 0.1, r * 0.1) + Vector2(-r * 0.4, -r * 0.4), c + Vector2(-r * 0.1, r * 0.1) + Vector2(r * 0.4, r * 0.4), tint, 3.0)
		"cart":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.5), Vector2(r * 2.0, r)), tint)
			ci.draw_circle(c + Vector2(-r * 0.55, r * 0.75), r * 0.25, tint)
			ci.draw_circle(c + Vector2(r * 0.55, r * 0.75), r * 0.25, tint)
		"scroll":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.7, -r), Vector2(r * 1.4, r * 2.0)), tint)
			for k in 3:
				ci.draw_line(c + Vector2(-r * 0.4, -r * 0.5 + k * r * 0.45), c + Vector2(r * 0.4, -r * 0.5 + k * r * 0.45), tint.darkened(0.5), 1.5)
		"clock":
			ci.draw_arc(c, r * 0.9, 0.0, TAU, 28, tint, 3.0)
			ci.draw_line(c, c + Vector2(0, -r * 0.6), tint, 2.5)
			ci.draw_line(c, c + Vector2(r * 0.4, 0), tint, 2.5)
		"loaf":
			ci.draw_circle(c + Vector2(0, r * 0.1), r * 0.8, tint)
			ci.draw_line(c + Vector2(-r * 0.4, -r * 0.2), c + Vector2(r * 0.4, -r * 0.2), tint.darkened(0.5), 1.5)
		"wall":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.2), Vector2(r * 2.0, r * 1.2)), tint)
			for k in 3:
				ci.draw_rect(Rect2(c + Vector2(-r + k * r * 0.8, -r * 0.7), Vector2(r * 0.4, r * 0.5)), tint)
		"cross":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.25, -r), Vector2(r * 0.5, r * 2.0)), tint)
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.25), Vector2(r * 2.0, r * 0.5)), tint)
		"anvil":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.6), c + Vector2(r, -r * 0.6), c + Vector2(r * 0.4, -r * 0.1),
				c + Vector2(r * 0.4, r * 0.4), c + Vector2(r * 0.8, r * 0.8), c + Vector2(-r * 0.8, r * 0.8), c + Vector2(-r * 0.4, r * 0.4), c + Vector2(-r * 0.4, -r * 0.1)]), tint)
		"dice":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.8), Vector2(r * 1.6, r * 1.6)), tint)
			for p in [Vector2(-0.4, -0.4), Vector2(0.4, 0.4), Vector2(0, 0)]:
				ci.draw_circle(c + p * r, r * 0.14, tint.darkened(0.6))
		_:
			ci.draw_circle(c, r * 0.8, tint)
