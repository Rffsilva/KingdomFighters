extends VBoxContainer
## Rebinds every action for keyboard and gamepad. A binding can be one input
## or two pressed together. Used by the Training Room menu's Controls tab and
## the Settings screen. Changes are saved at once. The gamepad picks a preset
## (Arcade, Soulslike or Custom); only Custom can be rebound.
##
## On the web, "Set up gamepad" learns the layout of a pad the browser reports
## in an unknown order (GamepadSetup): it asks for each button in turn.

var bindings: InputBindings

var _binding_buttons := {}
var _hint: Label
## A line of news under the hint (a swap or a reset), until the next rebind.
var _notice := ""
var _preset: OptionButton
## The gamepad setup in progress (null when none), its pad, and its prompt.
var _setup: GamepadSetup
var _setup_pad := -1
var _setup_row: Control
var _setup_label: Label
var _setup_button: Button
var _reset_layout_button: Button
## The connected gamepads, to tell whether a pad's layout is known.
var _pads: Label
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
	return _capture_device != -1 or _setup != null


func _input(event: InputEvent) -> void:
	if _setup:
		# The pad being set up must not steer the menus. Esc cancels, mouse
		# and touch still reach Skip and Cancel.
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			cancel_setup()
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction:
			get_viewport().set_input_as_handled()
		return
	if is_capturing():
		_capture_input(event)
		get_viewport().set_input_as_handled()


func _build() -> void:
	_hint = _label("")
	_hint.add_theme_font_size_override("font_size", 14)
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
			b.custom_minimum_size = Vector2(220, 44)
			b.pressed.connect(_start_capture.bind(device, entry[0]))
			grid.add_child(b)
			_binding_buttons[[device, entry[0]]] = b

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	var preset_label := Label.new()
	preset_label.text = "Gamepad preset"
	buttons.add_child(preset_label)
	_preset = OptionButton.new()
	for preset in InputBindings.GAMEPAD_PRESETS:
		_preset.add_item(preset[1])
	_preset.custom_minimum_size = Vector2(150, 44)
	_preset.item_selected.connect(func(i):
		bindings.set_gamepad_preset(InputBindings.GAMEPAD_PRESETS[i][0])
		bindings.save()
		refresh())
	buttons.add_child(_preset)
	for device in [InputBindings.Device.KEYBOARD, InputBindings.Device.GAMEPAD]:
		var b := Button.new()
		b.text = "Reset keys" if device == InputBindings.Device.KEYBOARD else "Reset pad"
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func():
			bindings.reset_to_defaults(device)
			bindings.save()
			_notice = "Keyboard keys reset to the defaults." if device == InputBindings.Device.KEYBOARD \
				else "Gamepad buttons reset to the defaults."
			refresh())
		buttons.add_child(b)
	add_child(buttons)

	# Learning a gamepad's layout reads the browser's raw state: web only.
	var setup := HBoxContainer.new()
	setup.add_theme_constant_override("separation", 8)
	setup.visible = OS.has_feature("web")
	_setup_button = Button.new()
	_setup_button.text = "Fix gamepad buttons"
	_setup_button.custom_minimum_size = Vector2(0, 44)
	_setup_button.pressed.connect(start_setup)
	setup.add_child(_setup_button)
	_reset_layout_button = Button.new()
	_reset_layout_button.text = "Forget fix"
	_reset_layout_button.custom_minimum_size = Vector2(0, 44)
	_reset_layout_button.pressed.connect(func():
		var pad := _pad_to_set_up()
		if pad >= 0:
			Gamepads.reset_layout(Input.get_joy_guid(pad))
		refresh())
	setup.add_child(_reset_layout_button)
	add_child(setup)

	_setup_row = HBoxContainer.new()
	_setup_row.add_theme_constant_override("separation", 8)
	_setup_row.visible = false
	_setup_label = _label("")
	_setup_label.add_theme_font_size_override("font_size", 18)
	_setup_row.add_child(_setup_label)
	for pair in [["Skip", func(): if _setup: _setup.skip()], ["Cancel", cancel_setup]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(100, 44)
		b.pressed.connect(pair[1])
		_setup_row.add_child(b)
	add_child(_setup_row)

	_pads = _label("")
	_pads.add_theme_font_size_override("font_size", 13)
	_pads.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(_pads)
	Input.joy_connection_changed.connect(func(_pad, _connected): refresh())


## The first binding button, for gamepad focus.
func first_button() -> Control:
	return _binding_buttons[[InputBindings.Device.KEYBOARD, InputBindings.ACTIONS[0][0]]]


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func refresh() -> void:
	_preset.selected = InputBindings.preset_index(bindings.gamepad_preset)
	_pads.text = Gamepads.describe_connected()
	if _reset_layout_button:
		var pad := _pad_to_set_up()
		_reset_layout_button.visible = pad >= 0 and Gamepads.has_learned_layout(Input.get_joy_guid(pad))
	_hint.text = "Pick a binding, then press a key or button. Esc / %s cancels." % Gamepads.button_name(JOY_BUTTON_START)
	if not bindings.is_editable(InputBindings.Device.GAMEPAD):
		_hint.text += "  Pad rebinding: Custom preset."
	if _notice != "":
		_hint.text += "\n" + _notice
	for key in _binding_buttons:
		_binding_buttons[key].text = bindings.describe(key[0], key[1])
		# Only the Custom gamepad preset is rebound.
		_binding_buttons[key].disabled = not bindings.is_editable(key[0])


# --- Rebinding ---

func _start_capture(device: int, action: String) -> void:
	cancel_capture()
	_notice = ""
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
	var swapped := bindings.set_binding(_capture_device, _capture_action, _capture_codes)
	if swapped != "":
		_notice = "%s was on that too: it now has %s's old input." % [
			InputBindings.action_label(swapped), InputBindings.action_label(_capture_action)]
	bindings.save()
	_capture_device = -1
	refresh()


## Stops a rebind or a gamepad setup in progress.
func cancel_capture() -> void:
	_capture_device = -1
	_capture_codes.clear()
	if _setup:
		_setup = null
		_setup_row.visible = false
	refresh()


# --- Gamepad setup ---

## The gamepad to set up: the last one used, or the first connected (-1:
## none).
func _pad_to_set_up() -> int:
	var pads := Input.get_connected_joypads()
	var s := Gamepads.service()
	if s and pads.has(s.last_pad):
		return s.last_pad
	return pads[0] if not pads.is_empty() else -1


func start_setup() -> void:
	cancel_capture()
	_setup_pad = _pad_to_set_up()
	if _setup_pad < 0:
		_setup_label.text = "No gamepad found: press a button on it, then try again."
		_setup_row.visible = true
		return
	_setup = GamepadSetup.new()
	_setup.standard = Gamepads.raw_state(_setup_pad).get("standard", false)
	_setup_row.visible = true
	_update_setup_label()


func cancel_setup() -> void:
	_setup_row.visible = false
	cancel_capture()


func _process(_delta: float) -> void:
	if not _setup:
		return
	var state := Gamepads.raw_state(_setup_pad)
	if state.is_empty():
		cancel_setup()
		return
	_setup.update(state.buttons, state.axes)
	if _setup.is_done():
		var guid := Input.get_joy_guid(_setup_pad)
		Gamepads.save_layout(guid, _setup.mapping(guid), _setup.hat_axis)
		_setup = null
		_setup_label.text = "Gamepad set up."
		refresh()
		_setup_button.grab_focus()
		return
	_update_setup_label()


func _update_setup_label() -> void:
	_setup_label.text = "Gamepad %d, %s" % [_setup_pad + 1, _setup.prompt(Gamepads.is_playstation(_setup_pad))]
