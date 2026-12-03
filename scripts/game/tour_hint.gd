class_name TourHint
extends CanvasLayer
## The Kingdom tour as a side panel, for the Online courtyard (the live room can't
## pause, so no card): the current stop's emblem, its name, one short line and
## which way to walk, with one Skip button. It never takes focus and never
## reads movement: Skip is Tab, the pad's View button, or a tap on the button.
## The courtyard drives it (docs/design/tutorial.md, "The tour in the Online
## courtyard"). View only.

## Skip was asked for.
signal skipped

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## Top left corner and width, in the 1280x720 view: under the name, the level and
## the Level up chip, clear of the quest band, the minimap and the touch controls.
const AT := Vector2(24, 150)
const WIDTH := 300.0
const EMBLEM := 56
## Ticks the closing line stays up (60 per second).
const DONE_TICKS := 420
## The eight ways to walk, from east (screen angle 0) clockwise.
const WAYS: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]

var _panel: PanelContainer
var _emblem: TextureRect
var _kicker: Label
var _title: Label
var _line: Label
var _way_row: Control
var _way: Label
var _skip: Button
var _keys: Label
var _angle := 0.0
var _done_ticks := 0


func _ready() -> void:
	layer = 5
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Whether the closing line (not a stop) is up.
func is_done() -> bool:
	return _done_ticks > 0


## Shows the stop: `n` of `total`, its emblem (may be null), name and short line.
func show_stop(n: int, total: int, emblem: Texture2D, title: String, line: String, kicker := "Kingdom tour") -> void:
	_done_ticks = 0
	_kicker.text = "%s  %d / %d" % [kicker, n, total]
	_title.text = title
	_line.text = line
	_emblem.texture = emblem
	_emblem.visible = emblem != null
	_way_row.visible = true
	_skip.visible = true
	_keys.visible = true
	_panel.visible = true


## The closing line, shown for a few seconds, then it goes by itself (`tick`).
func show_done(title: String, line: String, kicker := "Kingdom tour") -> void:
	_kicker.text = kicker
	_title.text = title
	_line.text = line
	_emblem.texture = ItemIcons.menu_texture(&"kingdom")
	_emblem.visible = _emblem.texture != null
	_way_row.visible = false
	_skip.visible = false
	_keys.visible = false
	_done_ticks = DONE_TICKS
	_panel.visible = true


func hide_panel() -> void:
	_done_ticks = 0
	_panel.visible = false


## One physics tick: the closing line counts down.
func tick() -> void:
	if _done_ticks > 0:
		_done_ticks -= 1
		if _done_ticks == 0:
			_panel.visible = false


## Which way to walk, from `from` to `to` (castle pixels): sets the dial and the words.
func point(from: Vector2, to: Vector2) -> void:
	var d := to - from
	_angle = d.angle() if d.length() > 1.0 else 0.0
	_way.text = "Walk %s" % way_name(d)
	_way_row.queue_redraw()


## "north-east" for a step of (1, -1) on the screen (x right, y down).
static func way_name(d: Vector2) -> String:
	var k := int(roundf(fposmod(d.angle(), TAU) / (TAU / 8.0))) % 8
	return WAYS[k]


## Skip: Tab, or the pad's View button (the panel never takes focus).
func _input(event: InputEvent) -> void:
	if not _panel.visible or not _skip.visible:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB
	var pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK
	if key or pad:
		get_viewport().set_input_as_handled()
		skipped.emit()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.theme = UiTheme.build(STYLE)
	_panel.position = AT
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	_kicker = Label.new()
	_kicker.add_theme_font_size_override("font_size", 13)
	_kicker.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_kicker)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	column.add_child(head)
	_emblem = TextureRect.new()
	_emblem.custom_minimum_size = Vector2(EMBLEM, EMBLEM)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(_emblem)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	head.add_child(words)
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override("font_size", 19)
	_title.add_theme_color_override("font_color", STYLE.grace)
	words.add_child(_title)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override("font_size", 14)
	words.add_child(_line)
	_way_row = Control.new()
	_way_row.custom_minimum_size = Vector2(0, 28)
	_way_row.draw.connect(_draw_way)
	column.add_child(_way_row)
	_way = Label.new()
	_way.position = Vector2(34, 2)
	_way.add_theme_font_size_override("font_size", 16)
	_way.add_theme_color_override("font_color", STYLE.grace_pale)
	_way_row.add_child(_way)
	_skip = Button.new()
	_skip.text = "Skip"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.custom_minimum_size = Vector2(0, 40)
	_skip.add_theme_font_size_override("font_size", 16)
	_skip.pressed.connect(func(): skipped.emit())
	column.add_child(_skip)
	_keys = Label.new()
	_keys.text = "Skip: Tab / %s" % Gamepads.button_name(JOY_BUTTON_BACK)
	_keys.add_theme_font_size_override("font_size", 12)
	_keys.add_theme_color_override("font_color", Color(STYLE.bone, 0.7))
	column.add_child(_keys)


## The dial: an arrow turned toward the stop.
func _draw_way() -> void:
	var c := Vector2(14, 14)
	var dir := Vector2.RIGHT.rotated(_angle)
	var side := Vector2(-dir.y, dir.x)
	_way_row.draw_colored_polygon(PackedVector2Array([c + dir * 13, c - dir * 8 + side * 9, c - dir * 3, c - dir * 8 - side * 9]),
		STYLE.grace)
