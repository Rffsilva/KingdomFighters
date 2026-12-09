class_name InputBindings
extends RefCounted
## Rebindable controls. Keyboard, gamepad and touch are all first-class.
##
## Each action has one binding per device (keyboard, gamepad). A binding is
## one input, or two pressed together (a chord), though no default uses one
## since the combat rework: the Skills sit on the top buttons. Touch has its
## own on-screen button for every action and reports straight to set_touch().
##
## One InputBindings reads one controller: every device together (the
## Training Room), or just the keyboard and touch, or just one gamepad (each
## side of a duel).
##
## The gamepad has two presets (GAMEPAD_PRESETS): Default and Custom, which
## starts as Default and is the one the player rebinds (the Soulslike preset
## was retired 2026-11-03). The keyboard has one layout, rebound directly.
##
## Gamepad inputs use Xbox names, or PlayStation names when a PlayStation pad
## is in use (see Gamepads).
##
## Inputs are written as codes: "k:<physical keycode>", "b:<joypad button>",
## "a:<joypad axis>:+" or "a:<axis>:-".

enum Device { KEYBOARD, GAMEPAD }

## The controllers a bindings can read: every device, the keyboard (with
## touch), or one gamepad by its device id (0 and up).
const ANY_CONTROLLER := -2
const KEYBOARD_CONTROLLER := -1
## A second player on the same keyboard (the Duel Pit): not a device of its own, it reads the keyboard with
## SECOND_KEYBOARD's keys (use_second_keyboard). Never saved or rebound.
const SECOND_KEYBOARD_CONTROLLER := -3
## An input event's device for "every gamepad" (InputMap's ALL_DEVICES).
const ALL_GAMEPADS := -1

const SAVE_PATH := "user://bindings.cfg"
## How far a stick axis must go to count as pressed.
const AXIS_THRESHOLD := 0.5
## How far a trigger must go to count as pressed: low, so LT (and
## its 5 frame Perfect parry window) answers as fast as a button (Proposed,
## 2026-11-03).
const TRIGGER_THRESHOLD := 0.2
## The left stick moves the character on any gamepad, on top of the bindings.
const STICK_DEADZONE := 0.3

## Every bindable action, in menu order: [id, label].
const ACTIONS := [
	["move_up", "Move up"], ["move_down", "Move down"],
	["move_left", "Move left"], ["move_right", "Move right"],
	["normal", "Combo attack"], ["unique", "Unique attack"],
	["dodge", "Dodge"],
	["special_1", "Special 1"], ["special_2", "Special 2"], ["special_3", "Special 3"],
	["super", "Super"],
	["interact", "Interact"],
	["order", "Battle orders"],
	["map", "Full map (Open World)"],
	["reset", "Reset positions"], ["step_frame", "Step one frame"],
]

## The keys that steer the menus on top of the arrows: [ui action, key].
const MENU_KEYS := [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]

const DEFAULTS := {
	Device.KEYBOARD: {
		"move_up": ["k:%d" % KEY_W], "move_down": ["k:%d" % KEY_S],
		"move_left": ["k:%d" % KEY_A], "move_right": ["k:%d" % KEY_D],
		"normal": ["k:%d" % KEY_J], "unique": ["k:%d" % KEY_K],
		"dodge": ["k:%d" % KEY_SPACE],
		"special_1": ["k:%d" % KEY_Q], "special_2": ["k:%d" % KEY_E], "special_3": ["k:%d" % KEY_F],
		"super": ["k:%d" % KEY_I],
		"interact": ["k:%d" % KEY_P],
		"order": ["k:%d" % KEY_R], "map": ["k:%d" % KEY_N],
		"reset": ["k:%d" % KEY_BACKSPACE], "step_frame": ["k:%d" % KEY_PERIOD],
	},
	Device.GAMEPAD: ARCADE,
}

## The second player's keys on a shared keyboard: the arrows move, the right hand fights.
const SECOND_KEYBOARD := {
	"move_up": ["k:%d" % KEY_UP], "move_down": ["k:%d" % KEY_DOWN],
	"move_left": ["k:%d" % KEY_LEFT], "move_right": ["k:%d" % KEY_RIGHT],
	"normal": ["k:%d" % KEY_M], "unique": ["k:%d" % KEY_COMMA],
	"special_3": ["k:%d" % KEY_SLASH], "dodge": ["k:%d" % KEY_SHIFT],
	"special_1": ["k:%d" % KEY_SEMICOLON], "special_2": ["k:%d" % KEY_APOSTROPHE],
	"super": ["k:%d" % KEY_BRACKETLEFT],
	"interact": ["k:%d" % KEY_BACKSLASH],
	"order": [], "map": [], "reset": [], "step_frame": [],
}

## The keyboard keys these actions had by default before (until 2026-10-28:
## Block I, Specials 1 / 2). A saved keyboard binding that still equals one of
## these was never changed by the player, so it takes the new default. The
## Ultimate (E, then R) was retired 2026-11-03: a saved binding of it is
## ignored. On 2026-11-06 the layout became Q / E Specials, I Super, P
## Interact (Enter too): the 2026-11-03 defaults migrate like the older ones.
const OLD_KEYBOARD_DEFAULTS := {
	"special_1": [["k:%d" % KEY_1], ["k:%d" % KEY_I]],
	"special_2": [["k:%d" % KEY_2], ["k:%d" % KEY_O]],
	"super": [["k:%d" % KEY_Q]],
	"interact": [["k:%d" % KEY_E]],
}

## The gamepad presets, in menu order: [id, label]. Custom is the player's.
## The default keeps the id "arcade" so saved settings still find it.
const GAMEPAD_PRESETS := [["arcade", "Default"], ["custom", "Custom"]]
const DEFAULT_GAMEPAD_PRESET := "arcade"

## Default (called Arcade until 2026-11-03, and its id still is): A
## interacts, B dodges, X Combo, Y Unique, the shoulders are the Specials, LT
## is the third Special (LT) and RT is the Super (the Ultimate, on the right
## stick's click for a day, was retired into the Supers 2026-11-03).
const ARCADE := {
	"move_up": ["b:%d" % JOY_BUTTON_DPAD_UP], "move_down": ["b:%d" % JOY_BUTTON_DPAD_DOWN],
	"move_left": ["b:%d" % JOY_BUTTON_DPAD_LEFT], "move_right": ["b:%d" % JOY_BUTTON_DPAD_RIGHT],
	"interact": ["b:%d" % JOY_BUTTON_A], "dodge": ["b:%d" % JOY_BUTTON_B],
	"normal": ["b:%d" % JOY_BUTTON_X], "unique": ["b:%d" % JOY_BUTTON_Y],
	"special_3": ["a:%d:+" % JOY_AXIS_TRIGGER_LEFT],
	"special_1": ["b:%d" % JOY_BUTTON_LEFT_SHOULDER], "special_2": ["b:%d" % JOY_BUTTON_RIGHT_SHOULDER],
	"super": ["a:%d:+" % JOY_AXIS_TRIGGER_RIGHT],
	"order": ["b:%d" % JOY_BUTTON_RIGHT_STICK], "map": ["b:%d" % JOY_BUTTON_BACK],
	"reset": ["b:%d" % JOY_BUTTON_BACK], "step_frame": [],
}

## The retired Soulslike preset (2026-11-03), kept only to read settings saved
## before the presets existed (their gamepad bindings were these, the
## Ultimate's too).
const LEGACY_SOULSLIKE := {
		"move_up": ["b:%d" % JOY_BUTTON_DPAD_UP], "move_down": ["b:%d" % JOY_BUTTON_DPAD_DOWN],
		"move_left": ["b:%d" % JOY_BUTTON_DPAD_LEFT], "move_right": ["b:%d" % JOY_BUTTON_DPAD_RIGHT],
		"normal": ["b:%d" % JOY_BUTTON_RIGHT_SHOULDER],
		"unique": ["a:%d:+" % JOY_AXIS_TRIGGER_RIGHT], "special_3": ["a:%d:+" % JOY_AXIS_TRIGGER_LEFT],
		"dodge": ["b:%d" % JOY_BUTTON_A],
		"special_1": ["b:%d" % JOY_BUTTON_X], "special_2": ["b:%d" % JOY_BUTTON_B],
		"super": ["b:%d" % JOY_BUTTON_Y], "ultimate": ["b:%d" % JOY_BUTTON_LEFT_SHOULDER],
		"reset": ["b:%d" % JOY_BUTTON_BACK], "step_frame": [],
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

## Device -> action -> Array of input codes (1 or 2; empty = unbound). The
## gamepad's are the active preset's.
var bindings := {}
## The active gamepad preset (an id of GAMEPAD_PRESETS), and the Custom
## preset's bindings.
var gamepad_preset := DEFAULT_GAMEPAD_PRESET
var custom_gamepad := {}
## The controller this reads (see ANY_CONTROLLER).
var controller := ANY_CONTROLLER
## Touch: action -> held, and the on-screen stick (length 0 to 1).
var touch_held := {}
var touch_stick := Vector2.ZERO
## Touch: where a thumb dragging off a held Skill button aims it (length 1), ZERO when it isn't aiming.
var touch_aim := Vector2.ZERO

## Per device (and "touch"): action -> whether it was active last poll.
var _was_active := {}
## Whether Enter was held last poll (it interacts, see poll()).
var _enter_was := false


func _init() -> void:
	reset_to_defaults()


## Resets the keyboard, or the Custom gamepad preset (back to Arcade), or
## both (-1).
func reset_to_defaults(device := -1) -> void:
	if device != Device.GAMEPAD:
		bindings[Device.KEYBOARD] = _copy(DEFAULTS[Device.KEYBOARD])
	if device != Device.KEYBOARD:
		custom_gamepad = _copy(ARCADE)
		set_gamepad_preset(gamepad_preset)


## Reads the keyboard as the second player on a shared keyboard (SECOND_KEYBOARD's keys; no touch).
func use_second_keyboard() -> void:
	controller = KEYBOARD_CONTROLLER
	bindings[Device.KEYBOARD] = _copy(SECOND_KEYBOARD)


static func _copy(layout: Dictionary) -> Dictionary:
	var out := {}
	for action in layout:
		out[action] = layout[action].duplicate()
	return out


## Switches the gamepad to a preset. Custom's bindings are the ones the
## player edits.
func set_gamepad_preset(id: String) -> void:
	gamepad_preset = id if preset_index(id) >= 0 else DEFAULT_GAMEPAD_PRESET
	match gamepad_preset:
		"custom":
			bindings[Device.GAMEPAD] = custom_gamepad
		_:
			bindings[Device.GAMEPAD] = _copy(ARCADE)


static func preset_index(id: String) -> int:
	for i in GAMEPAD_PRESETS.size():
		if GAMEPAD_PRESETS[i][0] == id:
			return i
	return -1


static func preset_label(id: String) -> String:
	var i := preset_index(id)
	return GAMEPAD_PRESETS[i][1] if i >= 0 else id


## Whether a device's bindings can be edited: the keyboard, and the gamepad
## on its Custom preset.
func is_editable(device: int) -> bool:
	return device == Device.KEYBOARD or gamepad_preset == "custom"


func binding(device: int, action: String) -> Array:
	return bindings[device].get(action, [])


## Rebinds an action (on the gamepad, only the Custom preset changes). When
## another action already holds exactly these inputs the two swap, so no
## input ever does two things; returns that other action's id ("" when none).
func set_binding(device: int, action: String, codes: Array) -> String:
	if not is_editable(device):
		return ""
	var other := conflict(device, action, codes)
	if other != "":
		bindings[device][other] = binding(device, action).duplicate()
	bindings[device][action] = codes.duplicate()
	return other


## The other action bound to exactly these inputs on a device ("" when none).
func conflict(device: int, action: String, codes: Array) -> String:
	if codes.is_empty():
		return ""
	for entry in ACTIONS:
		if entry[0] != action and binding(device, entry[0]) == codes:
			return entry[0]
	return ""


## An action's menu label.
static func action_label(action: String) -> String:
	for entry in ACTIONS:
		if entry[0] == action:
			return entry[1]
	return action


# --- Reading input ---

## Which actions are held and which were pressed this poll, over all devices.
## `held_codes` holds the codes of every input held right now. Returns
## action -> {"held": bool, "pressed": bool}.
##
## A chord that completes this poll swallows the single-input actions of
## its own inputs pressed in the same poll (a chord on A + X swallows the
## plain X press while A is held).
func evaluate(held_codes: Dictionary) -> Dictionary:
	var result := {}
	for entry in ACTIONS:
		result[entry[0]] = {"held": false, "pressed": false}

	for device in devices():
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
	if controller == ANY_CONTROLLER or controller == KEYBOARD_CONTROLLER:
		_evaluate_touch(result, was_touch, now_touch)
	_was_active["touch"] = now_touch
	return result


## The devices this controller reads.
func devices() -> Array:
	match controller:
		ANY_CONTROLLER:
			return [Device.KEYBOARD, Device.GAMEPAD]
		KEYBOARD_CONTROLLER:
			return [Device.KEYBOARD]
	return [Device.GAMEPAD]


func _evaluate_touch(result: Dictionary, was_touch: Dictionary, now_touch: Dictionary) -> void:
	for action in touch_held:
		var active: bool = touch_held[action]
		now_touch[action] = active
		if active and result.has(action):
			result[action].held = true
			if not was_touch.get(action, false):
				result[action].pressed = true


## Reads the keyboard and every connected gamepad (or just this
## controller's), then evaluates. Enter (and the keypad's) always interacts
## too, on top of the Interact binding, wherever the keyboard is read.
func poll() -> Dictionary:
	var held := {}
	for device in devices():
		for action in bindings[device]:
			for code in bindings[device][action]:
				if not held.has(code) and is_code_held(code, controller):
					held[code] = true
	var result := evaluate(held)
	if Device.KEYBOARD in devices():
		var enter := Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER)
		if enter:
			result.interact.held = true
			if not _enter_was:
				result.interact.pressed = true
		_enter_was = enter
	return result


## Movement from the move actions, the left stick of any gamepad and the
## touch stick, as a vector of length 0 to 1.
func move_vector(state: Dictionary) -> Vector2:
	if touch_stick != Vector2.ZERO and controller < 0:
		return touch_stick
	for pad in _pads(controller):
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


## The sim input for one tick, from a poll().
func sim_input(state: Dictionary) -> SimInput:
	var input := SimInput.new()
	input.move_dir = Facing.from_stick(move_vector(state), 0.01)
	input.normal = state.normal.pressed
	input.unique = state.unique.pressed
	# Tap Y strikes, hold Y blocks: the sim reads the hold (a shield's guard, a beam, a flurry).
	input.defense_held = state.unique.held
	input.dodge = state.dodge.pressed
	# The Skills cast when the button lets go (SimInput.special_1_held): a tap casts at once, a hold aims.
	input.special_1_held = state.special_1.held
	input.special_2_held = state.special_2.held
	input.special_3_held = state.special_3.held
	input.super_held = state.super.held
	if touch_aim != Vector2.ZERO and (input.special_1_held or input.special_2_held or input.special_3_held or input.super_held):
		input.aim_dir = Facing.from_stick(touch_aim, 0.01)
	input.auto_flags = AutoSettings.flags()
	return input


## Godot's menus confirm with Enter or Space only: add the gamepad's A to
## confirm and B to back out, on every gamepad (a new event only matches
## gamepad 0, and browsers often number a pad 1 or more). W A S D steer the
## menus too, like the arrows.
static func add_gamepad_ui_buttons() -> void:
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		event.device = ALL_GAMEPADS
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)
	for pair in MENU_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = pair[1]
		if not InputMap.action_has_event(pair[0], key):
			InputMap.action_add_event(pair[0], key)


## Whether an input is held on `on_controller` (any gamepad for
## ANY_CONTROLLER, none for KEYBOARD_CONTROLLER).
static func is_code_held(code: String, on_controller := ANY_CONTROLLER) -> bool:
	var parts := code.split(":")
	match parts[0]:
		"k":
			return Input.is_physical_key_pressed(int(parts[1]) as Key)
		"b":
			for pad in _pads(on_controller):
				if Input.is_joy_button_pressed(pad, int(parts[1]) as JoyButton):
					return true
		"a":
			var sign := 1.0 if parts[2] == "+" else -1.0
			for pad in _pads(on_controller):
				if Input.get_joy_axis(pad, int(parts[1]) as JoyAxis) * sign > axis_threshold(int(parts[1])):
					return true
	return false


## How far an axis must go to count as pressed: triggers less than sticks.
static func axis_threshold(axis: int) -> float:
	if axis == JOY_AXIS_TRIGGER_LEFT or axis == JOY_AXIS_TRIGGER_RIGHT:
		return TRIGGER_THRESHOLD
	return AXIS_THRESHOLD


## The gamepads a controller reads.
static func _pads(on_controller: int) -> Array:
	match on_controller:
		ANY_CONTROLLER:
			return Input.get_connected_joypads()
		KEYBOARD_CONTROLLER:
			return []
	return [on_controller]


## The controller an event comes from: its gamepad, or the keyboard (keys,
## mouse and touch).
static func controller_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	return KEYBOARD_CONTROLLER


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
			var ps := Gamepads.playstation_button_name(int(parts[1])) if Gamepads.playstation_names() else ""
			return ps if ps != "" else BUTTON_NAMES.get(int(parts[1]), "Button %s" % parts[1])
		"a":
			if parts[2] == "+" and Gamepads.playstation_names():
				var ps := Gamepads.playstation_trigger_name(int(parts[1]))
				if ps != "":
					return ps
			return AXIS_NAMES.get("%s:%s" % [parts[1], parts[2]], "Axis %s%s" % [parts[1], parts[2]])
	return code


## The inputs of the Open World's full map (its key, its pad button, a tap), e.g. "M / View / tap".
func map_names() -> String:
	return "%s / %s / tap" % [describe(Device.KEYBOARD, "map"), describe(Device.GAMEPAD, "map")]


## The inputs of Interact (its key, Enter, its pad button), e.g. "P / Enter / A".
func use_names() -> String:
	return "%s / Enter / %s" % [describe(Device.KEYBOARD, "interact"), describe(Device.GAMEPAD, "interact")]


func describe(device: int, action: String) -> String:
	var codes := binding(device, action)
	if codes.is_empty():
		return "—"
	return " + ".join(codes.map(func(c): return code_name(c)))


# --- Saving ---

## Saves the keyboard, the Custom gamepad preset and the preset in use.
func save() -> void:
	to_config().save(SAVE_PATH)


func to_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	for action in bindings[Device.KEYBOARD]:
		cfg.set_value("KEYBOARD", action, PackedStringArray(bindings[Device.KEYBOARD][action]))
	for action in custom_gamepad:
		cfg.set_value("GAMEPAD", action, PackedStringArray(custom_gamepad[action]))
	cfg.set_value("settings", "gamepad_preset", gamepad_preset)
	return cfg


func load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		from_config(cfg)


func from_config(cfg: ConfigFile) -> void:
	for action in bindings[Device.KEYBOARD]:
		if cfg.has_section_key("KEYBOARD", action):
			var saved := Array(cfg.get_value("KEYBOARD", action))
			if not saved in OLD_KEYBOARD_DEFAULTS.get(action, []):
				bindings[Device.KEYBOARD][action] = saved
	for action in custom_gamepad:
		if cfg.has_section_key("GAMEPAD", action):
			custom_gamepad[action] = Array(cfg.get_value("GAMEPAD", action))
	var preset: String = cfg.get_value("settings", "gamepad_preset", "")
	if preset == "":
		# Saved before the presets: the gamepad bindings were Soulslike's.
		# Changed ones become the Custom preset; untouched ones move to the
		# new default.
		preset = DEFAULT_GAMEPAD_PRESET
		var changed := false
		if cfg.has_section("GAMEPAD"):
			for action in cfg.get_section_keys("GAMEPAD"):
				if Array(cfg.get_value("GAMEPAD", action)) != LEGACY_SOULSLIKE.get(action, []):
					changed = true
		if changed:
			preset = "custom"
		else:
			custom_gamepad = _copy(ARCADE)
	set_gamepad_preset(preset)
