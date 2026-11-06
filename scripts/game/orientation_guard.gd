extends CanvasLayer
## Phones are played sideways (Ricardo, 2026-11-06): the game is a 16:9 view, so
## held upright it shrank to a strip nobody could read. Autoload `OrientationGuard`:
## on a touch screen whose window is taller than wide it covers the game with a
## card asking to turn the phone, and takes no input until it is turned. On the
## web, going full screen also asks the browser to lock landscape
## (DisplaySettings.set_fullscreen). Native exports lock it in project.godot
## (window/handheld/orientation).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## How much taller than wide the window must be before the card shows, so a
## nearly square window (a tablet split screen) is left alone.
const PORTRAIT_RATIO := 1.15

var _cover: ColorRect
var _icon: Control


func _ready() -> void:
	layer = 127
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = STYLE.void_color
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.visible = false
	add_child(_cover)
	# The view keeps its 16:9 shape, so upright it is a thin band of the screen:
	# the card fills that band with big type.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 36)
	center.add_child(box)
	_icon = Control.new()
	_icon.custom_minimum_size = Vector2(240, 240)
	_icon.draw.connect(_draw_phone)
	box.add_child(_icon)
	var label := Label.new()
	label.text = "Turn your phone sideways"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if STYLE.title_font:
		label.add_theme_font_override("font", STYLE.title_font)
	label.add_theme_font_size_override("font_size", 72)
	label.add_theme_color_override("font_color", STYLE.grace)
	box.add_child(label)
	get_viewport().size_changed.connect(_check)
	_check()


## Whether the card should cover the game for a window of `size` (pixels).
static func wants_cover(size: Vector2, touch: bool) -> bool:
	return touch and size.y > size.x * PORTRAIT_RATIO


func _check() -> void:
	var size := Vector2(DisplayServer.window_get_size())
	var cover := wants_cover(size, DisplayServer.is_touchscreen_available())
	if cover != _cover.visible:
		_cover.visible = cover
	_icon.queue_redraw()


## A phone outline turning a quarter turn, with an arrow.
func _draw_phone() -> void:
	var c := _icon.size / 2.0
	var a := -PI / 2.0 * fposmod(Time.get_ticks_msec() / 1400.0, 1.0) if _cover.visible else 0.0
	_icon.draw_set_transform(c, a, Vector2(1.5, 1.5))
	_icon.draw_rect(Rect2(-34, -60, 68, 120), STYLE.grace, false, 5.0)
	_icon.draw_rect(Rect2(-12, 46, 24, 5), STYLE.grace)
	_icon.draw_set_transform(Vector2.ZERO)
	_icon.draw_arc(c, 114.0, -PI * 0.15, PI * 0.35, 24, STYLE.grace_pale, 8.0)


func _process(_delta: float) -> void:
	if _cover.visible:
		_icon.queue_redraw()
