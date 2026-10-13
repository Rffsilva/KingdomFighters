class_name InputBindings
extends RefCounted
## Rebindable controls. Keyboard, gamepad and touch are all first-class.
##
## Each action has one binding per device (keyboard, gamepad). A binding is
## one input, or two pressed together (a chord): that's how Supers and the
## Ultimate work on a gamepad (A + X, B + Y, RB + LB), and the keyboard can
## use chords too. Touch has its own on-screen button for every action and
## reports straight to set_touch().
##
## Inputs are written as codes: "k:<physical keycode>", "b:<joypad button>",
## "a:<joypad axis>:+" or "a:<axis>:-".

enum Device { KEYBOARD, GAMEPAD }

const SAVE_PATH := "user://bindings.cfg"
## How far a trigger or stick axis must go to count as pressed.
const AXIS_THRESHOLD := 0.5
## The left stick moves the character on any gamepad, on top of the bindings.
const STICK_DEADZONE := 0.3

## Every bindable action, in menu order: [id, label].
const ACTIONS := [
	["move_up", "Move up"], ["move_down", "Move down"],
	["move_left", "Move left"], ["move_right", "Move right"],
	["light_attack", "Light attack"], ["medium_attack", "Medium attack"],
	["heavy_attack", "Heavy attack"], ["defense", "Parry / block"], ["dodge", "Dodge"],
	["weapon_swap", "Switch weapon set"],
	["special_x", "Special 1"], ["special_b", "Special 2"], ["special_y", "Special 3"],
	["super_1", "Super 1"], ["super_2", "Super 2"], ["ultimate", "Ultimate"],
	["reset", "Reset positions"], ["step_frame", "Step one frame"],
]

const DEFAULTS := {
	Device.KEYBOARD: {
		"move_up": ["k:%d" % KEY_W], "move_down": ["k:%d" % KEY_S],
		"move_left": ["k:%d" % KEY_A], "move_right": ["k:%d" % KEY_D],
		"light_attack": ["k:%d" % KEY_J], "medium_attack": ["k:%d" % KEY_L],
		"heavy_attack": ["k:%d" % KEY_I], "defense": ["k:%d" % KEY_K],
		"dodge": ["k:%d" % KEY_SPACE],
		# Same shape as the gamepad's RT + LT: heavy + defense.
		"weapon_swap": ["k:%d" % KEY_I, "k:%d" % KEY_K],
		"special_x": ["k:%d" % KEY_1], "special_b": ["k:%d" % KEY_2], "special_y": ["k:%d" % KEY_3],
		# Same shapes as the gamepad: dodge + special 1, special 2 + special 3, light + medium.
		"super_1": ["k:%d" % KEY_SPACE, "k:%d" % KEY_1],
		"super_2": ["k:%d" % KEY_2, "k:%d" % KEY_3],
		"ultimate": ["k:%d" % KEY_J, "k:%d" % KEY_L],
		"reset": ["k:%d" % KEY_BACKSPACE], "step_frame": ["k:%d" % KEY_PERIOD],
	},
	Device.GAMEPAD: {
		"move_up": ["b:%d" % JOY_BUTTON_DPAD_UP], "move_down": ["b:%d" % JOY_BUTTON_DPAD_DOWN],
		"move_left": ["b:%d" % JOY_BUTTON_DPAD_LEFT], "move_right": ["b:%d" % JOY_BUTTON_DPAD_RIGHT],
		"light_attack": ["b:%d" % JOY_BUTTON_RIGHT_SHOULDER],
		"medium_attack": ["b:%d" % JOY_BUTTON_LEFT_SHOULDER],
		"heavy_attack": ["a:%d:+" % JOY_AXIS_TRIGGER_RIGHT], "defense": ["a:%d:+" % JOY_AXIS_TRIGGER_LEFT],
		"dodge": ["b:%d" % JOY_BUTTON_A],
		"weapon_swap": ["a:%d:+" % JOY_AXIS_TRIGGER_RIGHT, "a:%d:+" % JOY_AXIS_TRIGGER_LEFT],
		"special_x": ["b:%d" % JOY_BUTTON_X], "special_b": ["b:%d" % JOY_BUTTON_B], "special_y": ["b:%d" % JOY_BUTTON_Y],
		"super_1": ["b:%d" % JOY_BUTTON_A, "b:%d" % JOY_BUTTON_X],
		"super_2": ["b:%d" % JOY_BUTTON_B, "b:%d" % JOY_BUTTON_Y],
		"ultimate": ["b:%d" % JOY_BUTTON_RIGHT_SHOULDER, "b:%d" % JOY_BUTTON_LEFT_SHOULDER],
		"reset": ["b:%d" % JOY_BUTTON_BACK], "step_frame": [],
	},
}

const BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_GUIDE: "Xbox", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad Up", JOY_BUTTON_DPAD_DOWN: "D-pad Down",
	JOY_BUTTON_DPAD_LEFT: "D-pad Left", JOY_BUTTON_DPAD_RIGHT: "D-pad Right",
}
const AXIS_NAMES := {
	"%d:+" % JOY_AXIS_TRIGGER_LEFT: "LT", "%d:+" % JOY_AXIS_TRIGGER_RIGHT: "RT",
	"%d:-" % JOY_AXIS_LEFT_X: "Left stick Left", "%d:+" % JOY_AXIS_LEFT_X: "Left stick Right",
	"%d:-" % JOY_AXIS_LEFT_Y: "Left stick Up", "%d:+" % JOY_AXIS_LEFT_Y: "Left stick Down",
	"%d:-" % JOY_AXIS_RIGHT_X: "Right stick Left", "%d:+" % JOY_AXIS_RIGHT_X: "Right stick Right",
	"%d:-" % JOY_AXIS_RIGHT_Y: "Right stick Up", "%d:+" % JOY_AXIS_RIGHT_Y: "Right stick Down",
}

## Device -> action -> Array of input codes (1 or 2; empty = unbound).
var bindings := {}
## Touch: action -> held, and the on-screen stick (length 0 to 1).
var touch_held := {}
var touch_stick := Vector2.ZERO

## Per device (and "touch"): action -> whether it was active last poll.
var _was_active := {}


func _init() -> void:
	reset_to_defaults()


func reset_to_defaults(device := -1) -> void:
	for d in [Device.KEYBOARD, Device.GAMEPAD]:
		if device != -1 and d != device:
			continue
		bindings[d] = {}
		for action in DEFAULTS[d]:
			bindings[d][action] = DEFAULTS[d][action].duplicate()


func binding(device: int, action: String) -> Array:
	return bindings[device].get(action, [])


func set_binding(device: int, action: String, codes: Array) -> void:
	bindings[device][action] = codes.duplicate()


# --- Reading input ---

## Which actions are held and which were pressed this poll, over all devices.
## `held_codes` holds the codes of every input held right now. Returns
## action -> {"held": bool, "pressed": bool}.
##
## A chord that completes this poll swallows the single-input actions of
## its own inputs pressed in the same poll: with Super 1 on A + X, pressing X
## while holding A gives Super 1, not Special 1.
func evaluate(held_codes: Dictionary) -> Dictionary:
	var result := {}
	for entry in ACTIONS:
		result[entry[0]] = {"held": false, "pressed": false}

	for device in [Device.KEYBOARD, Device.GAMEPAD]:
		var was: Dictionary = _was_active.get(device, {})
		var now := {}
		var pressed := {}
		var swallowed := {}
		for action in bindings[device]:
			var codes: Array = bindings[device][action]
			var active := not codes.is_empty() and codes.all(func(c): return held_codes.has(c))
			now[action] = active
			if active and not was.get(action, false):
				pressed[action] = true
				if codes.size() > 1:
					for c in codes:
						swallowed[c] = true
		for action in now:
			if not now[action]:
				continue
			result[action].held = true
			var codes: Array = bindings[device][action]
			var swallow: bool = codes.size() == 1 and swallowed.has(codes[0])
			if pressed.has(action) and not swallow:
				result[action].pressed = true
		_was_active[device] = now

	var was_touch: Dictionary = _was_active.get("touch", {})
	var now_touch := {}
	for action in touch_held:
		var active: bool = touch_held[action]
		now_touch[action] = active
		if active and result.has(action):
			result[action].held = true
			if not was_touch.get(action, false):
				result[action].pressed = true
	_was_active["touch"] = now_touch
	return result


## Reads the keyboard and every connected gamepad, then evaluates.
func poll() -> Dictionary:
	var held := {}
	for device in bindings:
		for action in bindings[device]:
			for code in bindings[device][action]:
				if not held.has(code) and is_code_held(code):
					held[code] = true
	return evaluate(held)


## Movement from the move actions, the left stick of any gamepad and the
## touch stick, as a vector of length 0 to 1.
func move_vector(state: Dictionary) -> Vector2:
	if touch_stick != Vector2.ZERO:
		return touch_stick
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() >= STICK_DEADZONE:
			return stick
	var v := Vector2.ZERO
	if state.move_left.held:
		v.x -= 1
	if state.move_right.held:
		v.x += 1
	if state.move_up.held:
		v.y -= 1
	if state.move_down.held:
		v.y += 1
	return v


static func is_code_held(code: String) -> bool:
	var parts := code.split(":")
	match parts[0]:
		"k":
			return Input.is_physical_key_pressed(int(parts[1]) as Key)
		"b":
			for pad in Input.get_connected_joypads():
				if Input.is_joy_button_pressed(pad, int(parts[1]) as JoyButton):
					return true
		"a":
			var sign := 1.0 if parts[2] == "+" else -1.0
			for pad in Input.get_connected_joypads():
				if Input.get_joy_axis(pad, int(parts[1]) as JoyAxis) * sign > AXIS_THRESHOLD:
					return true
	return false


## The input code an event presses, or "" if it doesn't press anything
## bindable. Used when rebinding.
static func code_from_event(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return "k:%d" % key
	if event is InputEventJoypadButton and event.pressed:
		return "b:%d" % event.button_index
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
		return "a:%d:%s" % [event.axis, "+" if event.axis_value > 0.0 else "-"]
	return ""


static func device_of(code: String) -> int:
	return Device.KEYBOARD if code.begins_with("k:") else Device.GAMEPAD


# --- Names ---

static func code_name(code: String) -> String:
	var parts := code.split(":")
	match parts[0]:
		"k":
			return OS.get_keycode_string(int(parts[1]) as Key)
		"b":
			return BUTTON_NAMES.get(int(parts[1]), "Button %s" % parts[1])
		"a":
			return AXIS_NAMES.get("%s:%s" % [parts[1], parts[2]], "Axis %s%s" % [parts[1], parts[2]])
	return code


func describe(device: int, action: String) -> String:
	var codes := binding(device, action)
	if codes.is_empty():
		return "—"
	return " + ".join(codes.map(func(c): return code_name(c)))


# --- Saving ---

func save() -> void:
	var cfg := ConfigFile.new()
	for device in bindings:
		for action in bindings[device]:
			cfg.set_value(Device.keys()[device], action, PackedStringArray(bindings[device][action]))
	cfg.save(SAVE_PATH)


func load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for device in bindings:
		var section: String = Device.keys()[device]
		if not cfg.has_section(section):
			continue
		for action in bindings[device]:
			if cfg.has_section_key(section, action):
				bindings[device][action] = Array(cfg.get_value(section, action))
