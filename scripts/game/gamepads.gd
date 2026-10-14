class_name Gamepads
extends Node
## Gamepad support on top of Godot's, loaded as the GamepadSupport autoload:
## - Layouts for PlayStation pads (DualShock 4, DualSense) that a browser
##   reports without the standard Gamepad API mapping, so their buttons land
##   where the game expects them (Cross = A, Circle = B, Square = X,
##   Triangle = Y). Some report their D-pad as one "hat" axis, which Godot
##   can't map: it's read from the browser and sent as D-pad presses.
## - PlayStation button names (Cross, Circle, L1...) when the last gamepad
##   used is a PlayStation pad.
## - Menu navigation with the left stick: one step per push (Godot's own
##   steps on every stick movement), repeating while held.

## Sony's USB vendor id, and the product ids of the DualShock 4 (two
## revisions and the USB dongle), the DualSense and the DualSense Edge.
const SONY_VENDOR := "054c"
const SONY_PRODUCTS := ["05c4", "09cc", "0ba0", "0ce6", "0df2"]
## Words in a gamepad's name or id that mean it's a PlayStation pad.
const PLAYSTATION_WORDS := ["054c", "4c05", "sony", "playstation", "dualshock", "dualsense",
	"ps4", "ps5"]

## A browser's raw layout of a PlayStation pad, as an SDL mapping (without
## the GUID and name). Linux reports the kernel driver's order; Windows and
## macOS the pad's own (HID) order, with the D-pad on one hat axis.
const LAYOUT_LINUX := "a:b0,b:b1,y:b2,x:b3,leftshoulder:b4,rightshoulder:b5,back:b8,start:b9,guide:b10,leftstick:b11,rightstick:b12,leftx:a0,lefty:a1,lefttrigger:a2,rightx:a3,righty:a4,righttrigger:a5,dpleft:-a6,dpright:+a6,dpup:-a7,dpdown:+a7,platform:Web,"
const LAYOUT_HID := "x:b0,a:b1,b:b2,y:b3,leftshoulder:b4,rightshoulder:b5,back:b8,start:b9,leftstick:b10,rightstick:b11,guide:b12,leftx:a0,lefty:a1,rightx:a2,lefttrigger:a3,righttrigger:a4,righty:a5,platform:Web,"
## The layouts by the browser's OS name, as Godot builds web GUIDs: OS name,
## then vendor and product ids.
const LAYOUTS := {"Linux": LAYOUT_LINUX, "Windows": LAYOUT_HID, "MacOSX": LAYOUT_HID}
## The OSes whose layout puts the D-pad on a hat axis, and that axis.
const HAT_OSES := ["Windows", "MacOSX"]
const HAT_AXIS := 9
## The hat axis's value for each of its 8 directions, clockwise from up,
## and the D-pad buttons each one holds. Anything else is centered.
const HAT_STEP := 2.0 / 7.0
const HAT_BUTTONS := [
	[JOY_BUTTON_DPAD_UP], [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_DPAD_RIGHT],
	[JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT], [JOY_BUTTON_DPAD_DOWN],
	[JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT], [JOY_BUTTON_DPAD_LEFT],
	[JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT],
]
const DPAD := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]

const PLAYSTATION_BUTTON_NAMES := {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_GUIDE: "PS", JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
}
const PLAYSTATION_TRIGGER_NAMES := {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}

## How far the left stick must go to step through a menu, and the repeat
## while it's held (seconds).
const MENU_STICK := 0.5
const MENU_REPEAT_DELAY := 0.4
const MENU_REPEAT_EVERY := 0.12

## The gamepad pressed last (-1: none yet). Button names follow it.
var last_pad := -1
## Gamepad -> its browser id (web) or name and GUID, lowercase.
var _ids := {}

## Gamepads whose D-pad is a hat axis -> the D-pad buttons it holds.
var _hats := {}
## Per gamepad: the menu direction the left stick holds ("" for none) and
## the time to its next repeat.
var _stick_dir := {}
var _stick_repeat := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_layouts()
	Input.joy_connection_changed.connect(_on_connection_changed)
	for pad in Input.get_connected_joypads():
		_on_connection_changed(pad, true)


## Adds the PlayStation layouts for the browser's non-standard reports.
static func add_layouts() -> void:
	if not OS.has_feature("web"):
		return
	for os in LAYOUTS:
		for product in SONY_PRODUCTS:
			Input.add_joy_mapping("%s%s%s,PlayStation Controller,%s" % [os, SONY_VENDOR, product, LAYOUTS[os]], true)


## The GamepadSupport autoload, or null (headless tests).
static func service() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("GamepadSupport") if tree else null


func _on_connection_changed(pad: int, connected: bool) -> void:
	_ids.erase(pad)
	_hats.erase(pad)
	_stick_dir.erase(pad)
	if not connected:
		if last_pad == pad:
			last_pad = -1
		return
	var guid := Input.get_joy_guid(pad)
	for os in HAT_OSES:
		if guid.begins_with(os + SONY_VENDOR):
			_hats[pad] = []


## Whether a gamepad is a PlayStation pad.
static func is_playstation(pad: int) -> bool:
	var s := service()
	var id: String = s._ids.get(pad, "") if s else ""
	if id == "":
		id = pad_id(pad)
		if s:
			s._ids[pad] = id
	return is_playstation_id(id)


## Whether a gamepad's id (see pad_id) is a PlayStation pad's.
static func is_playstation_id(id: String) -> bool:
	for word in PLAYSTATION_WORDS:
		if id.contains(word):
			return true
	return false


## A gamepad's name, GUID and (on the web) browser id, lowercase. Godot
## names a standard-mapped pad after the mapping: the browser's id still
## names the pad.
static func pad_id(pad: int) -> String:
	var id := "%s %s" % [Input.get_joy_name(pad), Input.get_joy_guid(pad)]
	if OS.has_feature("web"):
		id += " " + browser_id(pad)
	return id.to_lower()


static func browser_id(pad: int) -> String:
	return str(JavaScriptBridge.eval("((navigator.getGamepads() || [])[%d] || {}).id || ''" % pad))


## Whether button names should be PlayStation's: the last gamepad used is a
## PlayStation pad (or, before any is used, every connected one is).
static func playstation_names() -> bool:
	var s := service()
	if s and s.last_pad >= 0 and Input.get_connected_joypads().has(s.last_pad):
		return is_playstation(s.last_pad)
	var pads := Input.get_connected_joypads()
	for pad in pads:
		if not is_playstation(pad):
			return false
	return not pads.is_empty()


## A gamepad button's name on PlayStation pads, or "" if it's the same as
## the Xbox name (the D-pad).
static func playstation_button_name(button: int) -> String:
	return PLAYSTATION_BUTTON_NAMES.get(button, "")


static func playstation_trigger_name(axis: int) -> String:
	return PLAYSTATION_TRIGGER_NAMES.get(axis, "")


## The name of a face or menu button for the gamepad in use: "B" or "Circle".
static func button_name(button: int) -> String:
	var ps := playstation_button_name(button) if playstation_names() else ""
	return ps if ps != "" else InputBindings.BUTTON_NAMES.get(button, "")


## A short description of every connected gamepad, for the Settings screen:
## its name, and whether its layout is known.
static func describe_connected() -> String:
	var lines := PackedStringArray()
	for pad in Input.get_connected_joypads():
		var name := Input.get_joy_name(pad)
		if OS.has_feature("web") and browser_id(pad) != "":
			name = browser_id(pad)
		var layout := "standard layout" if Input.get_joy_guid(pad) == "standard" \
				else ("known layout" if Input.is_joy_known(pad) else "unknown layout")
		lines.append("Gamepad %d: %s (%s, %s)" % [pad + 1, name, Input.get_joy_guid(pad), layout])
	return "\n".join(lines) if not lines.is_empty() else "No gamepad found. Press a button on it to connect it."


# --- Hat D-pads ---

func _process(delta: float) -> void:
	for pad in _hats:
		_update_hat(pad)
	_repeat_stick(delta)


func _update_hat(pad: int) -> void:
	var value = JavaScriptBridge.eval("(((navigator.getGamepads() || [])[%d] || {}).axes || [])[%d]" % [pad, HAT_AXIS])
	var held: Array = hat_buttons(float(value) if value != null else 2.0)
	var was: Array = _hats[pad]
	for button in DPAD:
		if held.has(button) != was.has(button):
			var event := InputEventJoypadButton.new()
			event.device = pad
			event.button_index = button
			event.pressed = held.has(button)
			Input.parse_input_event(event)
	_hats[pad] = held


## The D-pad buttons a hat axis value holds.
static func hat_buttons(value: float) -> Array:
	var step := roundi((value + 1.0) / HAT_STEP)
	if step < 0 or step >= HAT_BUTTONS.size() or absf(value - (-1.0 + step * HAT_STEP)) > 0.05:
		return []
	return HAT_BUTTONS[step]


# --- Menus ---

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadButton or absf(event.axis_value) > MENU_STICK:
			last_pad = event.device
	if not event is InputEventJoypadMotion:
		return
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	# Only while a menu has focus: in a fight the stick moves the fighter,
	# and screens that steer themselves (Versus select) take no focus.
	if get_viewport().gui_get_focus_owner() == null:
		_stick_dir.erase(event.device)
		return
	get_viewport().set_input_as_handled()
	var dir := menu_direction(Input.get_joy_axis(event.device, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(event.device, JOY_AXIS_LEFT_Y))
	if dir == _stick_dir.get(event.device, ""):
		return
	_stick_dir[event.device] = dir
	if dir != "":
		_stick_repeat[event.device] = MENU_REPEAT_DELAY
		_send_action(dir, event.device)


## The menu step a stick position asks for: "ui_up", "ui_down", "ui_left",
## "ui_right", or "" when it's near the center.
static func menu_direction(x: float, y: float) -> String:
	if maxf(absf(x), absf(y)) < MENU_STICK:
		return ""
	if absf(x) > absf(y):
		return "ui_right" if x > 0.0 else "ui_left"
	return "ui_down" if y > 0.0 else "ui_up"


func _repeat_stick(delta: float) -> void:
	for pad in _stick_dir:
		if _stick_dir[pad] == "":
			continue
		if get_viewport().gui_get_focus_owner() == null:
			_stick_dir[pad] = ""
			continue
		_stick_repeat[pad] -= delta
		if _stick_repeat[pad] <= 0.0:
			_stick_repeat[pad] = MENU_REPEAT_EVERY
			_send_action(_stick_dir[pad], pad)


func _send_action(action: String, pad: int) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		event.device = pad
		Input.parse_input_event(event)
