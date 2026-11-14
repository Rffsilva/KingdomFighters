class_name EstatePlot
extends Button
## One of the estate's six plots (castle management, section 3): empty (stakes and string), an outbuilding's picture with
## its level pips, or closed (the Keep level it opens at). A scaffold mark shows while an order is on it.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(176, 132)
var building: StringName = &""
var level := 0
var max_level := 5
## The Keep level that opens the plot when it is closed (0 when open).
var opens_at := 0
var scaffold := false


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var open := opens_at <= 0
	draw_rect(Rect2(6, 6, size.x - 12, size.y - 26), Color(STYLE.stone_dark, 0.55 if open else 0.3))
	if building != &"":
		var icon := CastleArt.icon(building)
		if icon != null:
			draw_texture_rect(icon, Rect2(size.x / 2.0 - 40, 10, 80, 80), false)
		for k in max_level:
			var r := Rect2(size.x / 2.0 - max_level * 11.0 / 2.0 + k * 11.0 + 1.0, size.y - 16.0, 9.0, 6.0)
			draw_rect(r, STYLE.grace if k < level else Color(STYLE.bone, 0.2))
	elif open:
		CastleArt.draw_piece(self, Rect2(8, 8, size.x - 16, size.y - 30), &"farm", 0)
	else:
		draw_string(font, Vector2(0, size.y / 2.0 - 6), "Keep %d" % opens_at, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(STYLE.bone, 0.7))
	if scaffold:
		_draw_scaffold(Rect2(8, 8, size.x - 16, size.y - 30))
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))


## Planks crossed over `rect`: the scaffold of a building being built.
func _draw_scaffold(rect: Rect2) -> void:
	_scaffold(self, rect)


static func _scaffold(canvas: CanvasItem, rect: Rect2) -> void:
	var dark := Color(STYLE.ink, 0.9)
	var wood := Color(STYLE.grace_dark, 0.95)
	canvas.draw_line(rect.position, rect.end, dark, 6.0)
	canvas.draw_line(rect.position + Vector2(rect.size.x, 0), rect.position + Vector2(0, rect.size.y), dark, 6.0)
	canvas.draw_line(rect.position, rect.end, wood, 3.0)
	canvas.draw_line(rect.position + Vector2(rect.size.x, 0), rect.position + Vector2(0, rect.size.y), wood, 3.0)
	canvas.draw_rect(rect, wood, false, 3.0)
