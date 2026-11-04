class_name TourCard
extends CanvasLayer
## The card the Kingdom tour shows when the player reaches a stop: the place's
## name, what it is for, and Continue. The game waits while it is open.
## Gamepad: A (or the button) continues. Keyboard: Enter.

signal continued
## The second button (an offer turned down).
signal skipped

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## Presses in the card's first moments don't count, so a button still held
## from walking doesn't skip it.
const GUARD_MSEC := 350

var _panel: Control
var _kicker: Label
var _title: Label
var _text: Label
var _go: Button
var _skip: Button
var _opened := 0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Shows a card: a small line above the title, the title, the text and the
## button's label.
func open(kicker: String, title: String, text: String, go := "Continue", skip := "") -> void:
	_kicker.text = kicker
	_title.text = title
	_text.text = text
	_go.text = go
	_skip.text = skip
	_skip.visible = skip != ""
	_opened = Time.get_ticks_msec()
	_panel.visible = true
	_go.grab_focus()


func close() -> void:
	_panel.visible = false


func _on_go() -> void:
	if Time.get_ticks_msec() - _opened < GUARD_MSEC:
		return
	close()
	continued.emit()


func _on_skip() -> void:
	if Time.get_ticks_msec() - _opened < GUARD_MSEC:
		return
	close()
	skipped.emit()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.SELECT])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_kicker = Label.new()
	_kicker.add_theme_font_size_override("font_size", 15)
	_kicker.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_kicker)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 17)
	column.add_child(_text)
	_go = Button.new()
	_go.custom_minimum_size = Vector2(0, 44)
	_go.add_theme_font_size_override("font_size", 19)
	_go.pressed.connect(_on_go)
	column.add_child(_go)
	_skip = Button.new()
	_skip.custom_minimum_size = Vector2(0, 44)
	_skip.add_theme_font_size_override("font_size", 19)
	_skip.pressed.connect(_on_skip)
	_skip.visible = false
	column.add_child(_skip)
