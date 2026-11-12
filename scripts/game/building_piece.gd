class_name BuildingPiece
extends Button
## One building on the castle table (The castle, step 1): a piece with the building's look for its level (three looks:
## levels 1 to 3, 4 to 7, 8 to 10; an empty plot is stakes and string), level pips under it and a ring while the cursor
## is on it. PLACEHOLDER shapes in ArtStyle colours, named in `MARKS` in one place; the final models replace `_draw`.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const SIZE := Vector2(132, 112)
## Per building: the colour of its piece and the short mark on it.
const MARKS := {
	"keep": {"color": "keep_stone", "mark": "K"}, "farm": {"color": "grace_dark", "mark": "F"},
	"lumber_camp": {"color": "wood", "mark": "L"}, "quarry": {"color": "iron", "mark": "Q"},
	"storehouse": {"color": "wood_dark", "mark": "S"}, "barracks": {"color": "health", "mark": "B"},
	"walls": {"color": "stone_light", "mark": "W"}, "watchtower": {"color": "mana", "mark": "T"},
}

var building: StringName = &""
var level := 0
var max_level := 10
## The cursor is on this piece's building and it can be built now.
var affordable := false


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## 0 for an empty plot, else the look (1 to 3) of `lvl`.
static func look_of(lvl: int) -> int:
	if lvl <= 0:
		return 0
	return 1 if lvl <= 3 else (2 if lvl <= 7 else 3)


func _draw() -> void:
	var mark: Dictionary = MARKS.get(str(building), {"color": "stone", "mark": "?"})
	var color: Color = STYLE.get(mark.color)
	var base := Vector2(size.x / 2.0, size.y - 26.0)
	draw_rect(Rect2(8, 8, size.x - 16, size.y - 30), Color(STYLE.stone_dark, 0.55))
	var look := look_of(level)
	if look == 0:
		for dx in [-30.0, 30.0]:
			draw_line(base + Vector2(dx, 0), base + Vector2(dx, -26), STYLE.wood, 3.0)
		draw_line(base + Vector2(-30, -20), base + Vector2(30, -20), STYLE.bone, 1.5)
	else:
		var w := 30.0 + 14.0 * look
		var h := 16.0 + 16.0 * look
		draw_rect(Rect2(base + Vector2(-w / 2.0, -h), Vector2(w, h)), color)
		draw_rect(Rect2(base + Vector2(-w / 2.0, -h), Vector2(w, h)), STYLE.ink, false, 2.0)
		if look >= 2:
			draw_colored_polygon(PackedVector2Array([base + Vector2(-w / 2.0 - 4, -h), base + Vector2(w / 2.0 + 4, -h), base + Vector2(0, -h - 14)]), STYLE.banner)
		if look == 3:
			draw_rect(Rect2(base + Vector2(-w / 2.0 - 10, -h + 6), Vector2(8, h - 6)), color.lightened(0.15))
			draw_rect(Rect2(base + Vector2(w / 2.0 + 2, -h + 6), Vector2(8, h - 6)), color.lightened(0.15))
		var font := ThemeDB.fallback_font
		draw_string(font, base + Vector2(-5, -h / 2.0 + 6), str(mark.mark), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.bone)
	# Level pips under the piece.
	var pip_w := 9.0
	var x0 := size.x / 2.0 - max_level * pip_w / 2.0
	for k in max_level:
		var r := Rect2(x0 + k * pip_w + 1.0, size.y - 14.0, pip_w - 2.0, 6.0)
		draw_rect(r, STYLE.grace if k < level else Color(STYLE.bone, 0.2))
	if affordable:
		draw_circle(Vector2(size.x - 14, 14), 6.0, STYLE.grace_pale)
	if has_focus():
		FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))
