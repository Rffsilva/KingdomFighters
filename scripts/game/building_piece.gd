class_name BuildingPiece
extends Button
## One building on the castle table (The castle, step 1): a piece with the building's look for its level (three looks:
## levels 1 to 3, 4 to 7, 8 to 10; an empty plot is stakes and string), level pips under it and a ring while the cursor
## is on it. It draws the model's pieces and the building's icon (`CastleArt`).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(132, 112)
var building: StringName = &""
var level := 0
var max_level := 10
## The cursor is on this piece's building and it can be built now.
var affordable := false
## An order is building this (the scaffold mark).
var scaffold := false


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## 0 for an empty plot, else the look (1 to 3) of `lvl`.
static func look_of(lvl: int) -> int:
	if lvl <= 0:
		return 0
	return 1 if lvl <= 3 else (2 if lvl <= 7 else 3)


func _draw() -> void:
	draw_rect(Rect2(8, 8, size.x - 16, size.y - 30), Color(STYLE.stone_dark, 0.55))
	# The model's piece for this level (the plot is stakes and string), on its bit of hill, and the building's icon.
	CastleArt.draw_piece(self, Rect2(8, 8, size.x - 16, size.y - 22), building, level)
	var icon := CastleArt.icon(building)
	if icon != null:
		draw_texture_rect(icon, Rect2(10, 10, 28, 28), false, Color(1, 1, 1, 0.95))
	# Level pips under the piece.
	var pip_w := 9.0
	var x0 := size.x / 2.0 - max_level * pip_w / 2.0
	for k in max_level:
		var r := Rect2(x0 + k * pip_w + 1.0, size.y - 14.0, pip_w - 2.0, 6.0)
		draw_rect(r, STYLE.grace if k < level else Color(STYLE.bone, 0.2))
	if scaffold:
		EstatePlot._scaffold(self, Rect2(8, 8, size.x - 16, size.y - 22))
	if affordable:
		draw_circle(Vector2(size.x - 14, 14), 6.0, STYLE.grace_pale)
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))
