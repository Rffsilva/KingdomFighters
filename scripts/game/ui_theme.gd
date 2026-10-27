class_name UiTheme
extends RefCounted
## Builds the menus' Theme from an ArtStyle: ink panels with a gold rim,
## parchment text, worn stone buttons that light up gold on focus.
## See docs/design/art-style.md.


## The text size of every menu label and button without a size of its own, and
## the room above and below a button's text (a button is about 44 px tall, enough
## for a fingertip).
const TEXT_SIZE := 18
const BUTTON_PAD := 9
## The size of a screen's title (the Settings, Info, Kingdom, Tutorial, ... pages).
const TITLE_SIZE := 26
## The button padding of crowded screens (the Gemsmith and Celestial Jeweler).
const COMPACT_PAD := 4


## `pad` is the room above and below a button's text; crowded screens (the
## Gemsmith's panels) pass a smaller one.
static func build(style: ArtStyle, pad := BUTTON_PAD) -> Theme:
	var t := Theme.new()
	t.default_font_size = TEXT_SIZE
	t.set_stylebox("panel", "PanelContainer", _box(style.ink, style.grace_dark, 2, 14))
	t.set_stylebox("panel", "TabContainer", _box(Color(style.void_color, 0.9), style.grace_dark, 1, 10))

	var normal := _padded(pad, _box(style.stone, style.ink, 2, 6))
	var hover := _padded(pad, _box(style.stone_light, style.grace_dark, 2, 6))
	var pressed := _padded(pad, _box(style.grace_dark, style.grace, 2, 6))
	# Focus must show on a plain and on a toggled (gold) button: a light wash
	# and a thick pale border.
	var focus := _padded(pad, _box(Color(style.grace_pale, 0.18), style.grace_pale, 3, 6))
	for type in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		# A toggled check stays a plain button; its switch shows the state.
		var down := hover if type.begins_with("Check") else pressed
		t.set_stylebox("pressed", type, down)
		t.set_stylebox("hover_pressed", type, down)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("disabled", type, _padded(pad, _box(style.stone_dark, style.ink, 2, 6)))
		t.set_color("font_color", type, style.bone)
		t.set_color("font_hover_color", type, style.grace_pale)
		t.set_color("font_pressed_color", type, style.grace_pale)
		t.set_color("font_focus_color", type, style.grace_pale)
		t.set_color("font_hover_pressed_color", type, style.grace_pale)

	# A text field is a sunk box that lights up gold while typing.
	t.set_stylebox("normal", "LineEdit", _box(style.stone_dark, style.grace_dark, 2, 10))
	t.set_stylebox("focus", "LineEdit", _box(style.stone_dark, style.grace, 2, 10))
	t.set_stylebox("read_only", "LineEdit", _box(style.stone_dark, style.ink, 2, 10))
	t.set_color("font_color", "LineEdit", style.bone)
	t.set_color("font_placeholder_color", "LineEdit", Color(style.bone, 0.45))
	t.set_color("caret_color", "LineEdit", style.grace_pale)

	t.set_stylebox("tab_selected", "TabContainer", _tab(style.grace_dark, style.grace))
	t.set_stylebox("tab_hovered", "TabContainer", _tab(style.stone_light, style.grace_dark))
	t.set_stylebox("tab_unselected", "TabContainer", _tab(style.stone_dark, style.ink))
	t.set_stylebox("tab_focus", "TabContainer", _box(Color.TRANSPARENT, style.grace, 2, 6))
	t.set_color("font_selected_color", "TabContainer", style.grace_pale)
	t.set_color("font_hovered_color", "TabContainer", style.bone)
	t.set_color("font_unselected_color", "TabContainer", Color(style.bone, 0.6))

	t.set_stylebox("panel", "PopupMenu", _box(style.ink, style.grace_dark, 2, 6))
	t.set_color("font_color", "PopupMenu", style.bone)
	t.set_color("font_hover_color", "PopupMenu", style.grace_pale)
	t.set_stylebox("hover", "PopupMenu", _box(style.grace_dark, style.grace_dark, 0, 4))
	t.set_color("font_color", "Label", style.bone)
	if style.title_font:
		t.set_type_variation("TitleLabel", "Label")
		t.set_font("font", "TitleLabel", style.title_font)
		t.set_color("font_color", "TitleLabel", style.grace)
	return t


static func _padded(pad: int, b: StyleBoxFlat) -> StyleBoxFlat:
	b.content_margin_top = pad
	b.content_margin_bottom = pad
	return b


static func _box(fill: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(3)
	b.set_content_margin_all(margin)
	return b


static func _tab(fill: Color, border: Color) -> StyleBoxFlat:
	var b := _box(fill, border, 2, 8)
	b.content_margin_left = 16
	b.content_margin_right = 16
	return b
