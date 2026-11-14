class_name YardTile
extends Button
## One courtyard building on the castle table's Courtyard page (castle management, section 4): the stop's picture, its
## level as five pips and its perk as one number (YardBadge says what it reads). A scaffold shows while a level is ordered.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(176, 132)
var building: StringName = &""
var level := 1
var scaffold := false
var affordable := false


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
	draw_rect(Rect2(6, 6, size.x - 12, size.y - 12), Color(STYLE.stone_dark, 0.55))
	var icon := YardBadge.icon(building)
	if icon != null:
		draw_texture_rect(icon, Rect2(size.x / 2.0 - 30, 10, 60, 60), false)
	draw_string(font, Vector2(0, 86), YardBadge.perk_text(building, level) if level > 1 else "Lv 1", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20,
		STYLE.grace if level > 1 else Color(STYLE.bone, 0.6))
	for k in CastleConfig.MAX_YARD_LEVEL:
		var r := Rect2(size.x / 2.0 - CastleConfig.MAX_YARD_LEVEL * 11.0 / 2.0 + k * 11.0 + 1.0, size.y - 22.0, 9.0, 6.0)
		draw_rect(r, STYLE.grace if k < level else Color(STYLE.bone, 0.2))
	if affordable:
		draw_circle(Vector2(size.x - 16, 18), 5.0, STYLE.grace_pale)
	if scaffold:
		EstatePlot._scaffold(self, Rect2(8, 8, size.x - 16, size.y - 30))
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))
