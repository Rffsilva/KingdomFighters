class_name ColorPrompt
extends CanvasLayer
## A dialog to pick any color: a preview, a Hue, Saturation and Value slider
## (the arrows, the D-pad or a finger drag them) and the hex code (typed in
## a TextPrompt). OK keeps the color, Esc, B or Cancel drops it. Works with
## the keyboard, a gamepad and touch alike; the menu grid keeps to this box.

signal done(color: Color, accepted: bool)

const SLIDER_STEP := 0.01

var color := Color.WHITE
var _dim: ColorRect
var _preview: ColorRect
var _hex: LineEdit
var _sliders := {}
var _busy := false


## Opens a ColorPrompt under `parent`, starting on `start`; `on_done` gets the
## color and whether OK was chosen.
static func ask(parent: Node, title: String, start: Color, on_done: Callable) -> ColorPrompt:
	var prompt := ColorPrompt.new()
	parent.add_child(prompt)
	prompt.open(title, start)
	prompt.done.connect(on_done)
	return prompt


func open(title: String, start: Color) -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(start, 1.0)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.theme = UiTheme.build(preload("res://art/style/kingdom.tres"))
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size = Vector2(380, 0)
	margin.add_child(column)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_preview = ColorRect.new()
	_preview.custom_minimum_size = Vector2(0, 56)
	column.add_child(_preview)
	for channel in ["Hue", "Saturation", "Value"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		column.add_child(row)
		var name_label := Label.new()
		name_label.text = channel
		name_label.custom_minimum_size = Vector2(110, 0)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = SLIDER_STEP
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size = Vector2(0, UiTheme.touch_square(40))
		slider.value_changed.connect(func(_v): _from_sliders())
		row.add_child(slider)
		_sliders[channel] = slider
	_hex = LineEdit.new()
	_hex.custom_minimum_size = Vector2(0, 48)
	_hex.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hex.max_length = 7
	TextPrompt.attach(_hex, "Color code (like #c08040)")
	_hex.text_submitted.connect(func(text: String):
		var typed := text if text.begins_with("#") else "#" + text
		if Color.html_is_valid(typed):
			color = Color.html(typed)
			_to_sliders())
	column.add_child(_hex)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	for entry in [["OK", true], ["Cancel", false]]:
		var b := Button.new()
		b.text = entry[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, UiTheme.touch_square(44))
		b.pressed.connect(close.bind(entry[1]))
		row.add_child(b)
	_to_sliders()
	(_sliders["Hue"] as Control).grab_focus.call_deferred()


## The sliders show the color.
func _to_sliders() -> void:
	_busy = true
	_sliders["Hue"].value = color.h
	_sliders["Saturation"].value = color.s
	_sliders["Value"].value = color.v
	_busy = false
	_show()


func _from_sliders() -> void:
	if _busy:
		return
	color = Color.from_hsv(_sliders["Hue"].value, _sliders["Saturation"].value, _sliders["Value"].value)
	_show()


func _show() -> void:
	_preview.color = color
	_hex.text = "#" + color.to_html(false)


func _input(event: InputEvent) -> void:
	if _dim == null or _hex.get_child_count() > 0:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close(false)


func close(accepted: bool) -> void:
	if _dim == null:
		return
	_dim = null
	done.emit(color, accepted)
	queue_free()
