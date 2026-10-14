class_name GamepadSetup
extends RefCounted
## Learns a gamepad's layout by asking for each button in turn, for pads a
## browser reports in an unknown order. It reads the pad's raw state (the
## browser's buttons and axes, before any mapping) and builds an SDL mapping
## (see Gamepads.save_layout).
##
## Feed it raw snapshots with update(); it moves through STEPS on its own,
## waiting for everything to be let go between two steps.

## Each step: [mapping output, Xbox name, PlayStation name, kind].
## Kinds: "button", "dpad", "stick" (push the stick right or down).
const STEPS := [
	["a", "A (bottom)", "Cross (bottom)", "button"],
	["b", "B (right)", "Circle (right)", "button"],
	["x", "X (left)", "Square (left)", "button"],
	["y", "Y (top)", "Triangle (top)", "button"],
	["leftshoulder", "LB", "L1", "button"],
	["rightshoulder", "RB", "R1", "button"],
	["lefttrigger", "LT", "L2", "button"],
	["righttrigger", "RT", "R2", "button"],
	["back", "View", "Share / Create", "button"],
	["start", "Menu", "Options", "button"],
	["leftstick", "the left stick (click it)", "L3 (click the left stick)", "button"],
	["rightstick", "the right stick (click it)", "R3 (click the right stick)", "button"],
	["dpup", "D-pad Up", "D-pad Up", "dpad"],
	["dpdown", "D-pad Down", "D-pad Down", "dpad"],
	["dpleft", "D-pad Left", "D-pad Left", "dpad"],
	["dpright", "D-pad Right", "D-pad Right", "dpad"],
	["leftx", "the left stick to the right", "the left stick to the right", "stick"],
	["lefty", "the left stick down", "the left stick down", "stick"],
	["rightx", "the right stick to the right", "the right stick to the right", "stick"],
	["righty", "the right stick down", "the right stick down", "stick"],
]
## Godot's web build reads at most this many buttons and axes.
const MAX_BUTTONS := 16
const MAX_AXES := 10
## How far a button or axis must go to count, and how close to rest it must
## come back before the next step.
const PRESSED := 0.6
const RELEASED := 0.3
const HAT_PRESSED := 0.2
## With the standard mapping, Godot's web build turns buttons 6 and 7 (the
## triggers) into axes 4 and 5 before mapping.
const STANDARD_TRIGGERS := {6: "+a4", 7: "+a5"}

## Whether the browser reports the pad with the standard mapping.
var standard := false
var step := 0
## Mapping output -> input ("b1", "+a6", "a2~"...).
var entries := {}
## The axis the D-pad sits on as a hat (-1: none).
var hat_axis := -1

## The axes at rest, from the first snapshot.
var _rest_axes := []
## Waiting for everything to be let go before the next step.
var _waiting_release := true


func is_done() -> bool:
	return step >= STEPS.size()


## What to press now.
func prompt(playstation: bool) -> String:
	if is_done():
		return "Done."
	var s: Array = STEPS[step]
	var name: String = s[2] if playstation else s[1]
	var verb := "Push" if s[3] == "stick" else "Press"
	return "%d / %d: %s %s" % [step + 1, STEPS.size(), verb, name]


func skip() -> void:
	if not is_done():
		step += 1
		_waiting_release = true


## Takes one raw snapshot: button values (0 to 1) and axis values (-1 to 1).
## Returns true when it recognised the current step's input.
func update(buttons: Array, axes: Array) -> bool:
	buttons = buttons.slice(0, MAX_BUTTONS)
	axes = axes.slice(0, MAX_AXES)
	if _rest_axes.is_empty():
		_rest_axes = axes.duplicate()
	if is_done():
		return false
	if _waiting_release:
		if _all_released(buttons, axes):
			_waiting_release = false
		return false
	var kind: String = STEPS[step][3]
	var input := ""
	if kind != "stick":
		for i in buttons.size():
			if buttons[i] > PRESSED:
				input = STANDARD_TRIGGERS.get(i, "b%d" % i) if standard else "b%d" % i
				break
	if input == "":
		for i in mini(axes.size(), _rest_axes.size()):
			var v: float = axes[i]
			if absf(v - _rest_axes[i]) > _threshold(i):
				input = _axis_input(kind, i, v)
				break
	if input == "" or _used(input):
		return false
	if input != "hat":
		entries[STEPS[step][0]] = input
	step += 1
	_waiting_release = true
	return true


## The mapping input for an axis that moved to `value` on a step of `kind`.
func _axis_input(kind: String, axis: int, value: float) -> String:
	var rest: float = _rest_axes[axis]
	match kind:
		"stick":
			return "a%d%s" % [axis, "~" if value < 0.0 else ""]
		"dpad":
			# A D-pad axis rests at 0 and goes to -1 or 1; a hat axis jumps
			# between in-between values (Gamepads.hat_buttons).
			if absf(rest) < RELEASED and absf(absf(value) - 1.0) < 0.05:
				return "%sa%d" % ["+" if value > 0.0 else "-", axis]
			hat_axis = axis
			return "hat"
	# A trigger axis rests at -1 and goes to 1: the full axis.
	if rest < -0.5:
		return "a%d" % axis
	return "%sa%d" % ["+" if value > 0.0 else "-", axis]


## How far an axis must move to count. A hat axis rests outside -1 to 1
## and its neighbouring directions sit close to rest (Gamepads.HAT_STEP).
func _threshold(axis: int) -> float:
	return HAT_PRESSED if absf(_rest_axes[axis]) > 1.05 else PRESSED


func _used(input: String) -> bool:
	if input == "hat":
		return false
	for output in entries:
		if entries[output] == input:
			return true
	return false


func _all_released(buttons: Array, axes: Array) -> bool:
	for v in buttons:
		if v > RELEASED:
			return false
	for i in mini(axes.size(), _rest_axes.size()):
		if absf(axes[i] - _rest_axes[i]) > minf(RELEASED, _threshold(i) / 2.0):
			return false
	return true


## The SDL mapping for a pad's GUID.
func mapping(guid: String) -> String:
	var parts := PackedStringArray([guid, "Custom Gamepad"])
	for s in STEPS:
		if entries.has(s[0]):
			parts.append("%s:%s" % [s[0], entries[s[0]]])
	parts.append("platform:Web")
	return ",".join(parts) + ","
