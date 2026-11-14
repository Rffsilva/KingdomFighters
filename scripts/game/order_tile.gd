class_name OrderTile
extends Button
## One order in the castle table's queue (castle management, section 1): the building's picture, the level it reaches, a
## ring that fills while the crew works and the time left under it. A waiting order has an empty ring and shows how long it
## will take. Colours come from ArtStyle.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(92, 104)
var icon_texture: Texture2D
var target_level := 0
## 0 to 1000 (the ring), -1 for an order that waits.
var progress := -1
var time_text := ""


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Shows `value` of 1000 on the ring and `text` under it.
func set_progress(value: int, text: String) -> void:
	progress = value
	time_text = text
	queue_redraw()


func _draw() -> void:
	var centre := Vector2(size.x / 2.0, 42.0)
	draw_circle(centre, 36.0, Color(STYLE.stone_dark, 0.8))
	draw_arc(centre, 37.0, 0.0, TAU, 48, Color(STYLE.bone, 0.2), 4.0)
	if progress > 0:
		draw_arc(centre, 37.0, -PI / 2.0, -PI / 2.0 + TAU * progress / 1000.0, 48, STYLE.grace, 5.0)
	if icon_texture != null:
		draw_texture_rect(icon_texture, Rect2(centre - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, 1.0 if progress >= 0 else 0.6))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(centre.x - 34, centre.y + 40), str(target_level), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, STYLE.grace_pale)
	draw_string(font, Vector2(0, size.y - 6), time_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, STYLE.bone)
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))
