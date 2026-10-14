extends VBoxContainer
## Rebinds every action for keyboard and gamepad. A binding can be one input
## or two pressed together. Used by the Training Room menu's Controls tab and
## the Settings screen. Changes are saved at once.

var bindings: InputBindings

var _binding_buttons := {}
var _hint: Label
## While rebinding: the device and action being bound, and the inputs held
## so far (one input, or two for a chord).
var _capture_device := -1
var _capture_action := ""
var _capture_codes: Array[String] = []


func _init(with_bindings: InputBindings) -> void:
	bindings = with_bindings
	name = "Controls"
	_build()


func _ready() -> void:
	refresh()


## Whether a binding is waiting for its inputs: the page then takes every
## input, Esc included (it cancels).
func is_capturing() -> bool:
	return _capture_device != -1


func _input(event: InputEvent) -> void:
	if is_capturing():
		_capture_input(event)
		get_viewport().set_input_as_handled()


func _build() -> void:
	_hint = _label("")
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(_hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Keeps the focused binding in view when navigating with a gamepad.
	scroll.follow_focus = true
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for header in ["Action", "Keyboard", "Gamepad"]:
		var l := _label(header)
		l.add_theme_font_size_override("font_size", 16)
		grid.add_child(l)
	for entry in InputBindings.ACTIONS:
		grid.add_child(_label(entry[1]))
		for device in [InputBindings.Device.KEYBOARD, InputBindings.Device.GAMEPAD]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(220, 34)
			b.pressed.connect(_start_capture.bind(device, entry[0]))
			grid.add_child(b)
			_binding_buttons[[device, entry[0]]] = b

	var buttons := HBoxContainer.new()
	for device in [InputBindings.Device.KEYBOARD, InputBindings.Device.GAMEPAD]:
		var b := Button.new()
		b.text = "Default %s controls" % ("keyboard" if device == InputBindings.Device.KEYBOARD else "gamepad")
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func():
			bindings.reset_to_defaults(device)
			bindings.save()
			refresh())
		buttons.add_child(b)
	add_child(buttons)


## The first binding button, for gamepad focus.
func first_button() -> Control:
	return _binding_buttons[[InputBindings.Device.KEYBOARD, InputBindings.ACTIONS[0][0]]]


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func refresh() -> void:
	_hint.text = "Pick a binding, then press one input, or two together for a combination. Esc / %s cancels." % \
		Gamepads.button_name(JOY_BUTTON_START)
	for key in _binding_buttons:
		_binding_buttons[key].text = bindings.describe(key[0], key[1])


# --- Rebinding ---

func _start_capture(device: int, action: String) -> void:
	cancel_capture()
	_capture_device = device
	_capture_action = action
	_capture_codes.clear()
	var what := "a key or two" if device == InputBindings.Device.KEYBOARD else "a button or two"
	_binding_buttons[[device, action]].text = "Press %s…" % what


## Collects the inputs pressed; the binding is set when the first one is let
## go (one input) or when a second one is pressed (a combination).
func _capture_input(event: InputEvent) -> void:
	if ((event is InputEventKey and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)):
		if event.pressed:
			cancel_capture()
		return
	var code := InputBindings.code_from_event(event)
	if code != "":
		if InputBindings.device_of(code) != _capture_device:
			return
		if not _capture_codes.has(code):
			_capture_codes.append(code)
		if _capture_codes.size() == 2:
			_finish_capture()
		return
	if _capture_codes.is_empty():
		return
	# The input already held was let go: a single-input binding.
	var released := ""
	if event is InputEventKey and not event.pressed:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		released = "k:%d" % key
	elif event is InputEventJoypadButton and not event.pressed:
		released = "b:%d" % event.button_index
	elif event is InputEventJoypadMotion and absf(event.axis_value) < 0.3:
		for c in _capture_codes:
			if c.begins_with("a:%d:" % event.axis):
				released = c
	if _capture_codes.has(released):
		_finish_capture()


func _finish_capture() -> void:
	bindings.set_binding(_capture_device, _capture_action, _capture_codes)
	bindings.save()
	_capture_device = -1
	refresh()


func cancel_capture() -> void:
	_capture_device = -1
	_capture_codes.clear()
	refresh()
