class_name InputSetup
extends RefCounted
## Registers the input actions in code, which is easier to read than the
## input map in project.godot. The game is gamepad-only; the keyboard
## bindings are for development.

const STICK_DEADZONE := 0.3
const TRIGGER_DEADZONE := 0.5


static func register() -> void:
	_add("move_left", STICK_DEADZONE, [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", STICK_DEADZONE, [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("move_up", STICK_DEADZONE, [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add("move_down", STICK_DEADZONE, [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])

	_add("light_attack", 0.5, [_key(KEY_J), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("medium_attack", 0.5, [_key(KEY_L), _button(JOY_BUTTON_LEFT_SHOULDER)])
	_add("heavy_attack", TRIGGER_DEADZONE, [_key(KEY_I), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add("defense", TRIGGER_DEADZONE, [_key(KEY_K), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_add("dodge", 0.5, [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_add("skill_x", 0.5, [_key(KEY_1), _button(JOY_BUTTON_X)])
	_add("skill_b", 0.5, [_key(KEY_2), _button(JOY_BUTTON_B)])
	_add("skill_y", 0.5, [_key(KEY_3), _button(JOY_BUTTON_Y)])

	# Debug keys sit on F1-F7, away from the attack keys, so they aren't hit by accident.
	_add("debug_hitboxes", 0.5, [_key(KEY_F1)])
	_add("debug_dummy_rank", 0.5, [_key(KEY_F2)])
	_add("debug_pause", 0.5, [_key(KEY_F3)])
	_add("debug_step", 0.5, [_key(KEY_F4)])
	_add("debug_reset", 0.5, [_key(KEY_F5), _button(JOY_BUTTON_BACK)])
	_add("debug_opponent", 0.5, [_key(KEY_F6)])
	_add("debug_player_armor", 0.5, [_key(KEY_F7)])


static func _add(action: StringName, deadzone: float, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, deadzone)
	for e in events:
		InputMap.action_add_event(action, e)


static func _key(code: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _button(button: JoyButton) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


static func _axis(axis: JoyAxis, value: float) -> InputEvent:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
