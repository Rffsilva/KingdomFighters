extends Node2D
## On-screen stick and buttons for testing on a phone. A development tool:
## the game is designed for a gamepad. Touches are turned into the same input
## actions the gamepad and keyboard use, so nothing else needs to know about
## them. Only shown on touch screens (or after the first touch).

const STICK_RADIUS := 90.0
const KNOB_RADIUS := 38.0
## Touches starting left of this x control the stick.
const STICK_ZONE_X := 560.0
const STICK_HOME := Vector2(170, 560)

const FILL := Color(1, 1, 1, 0.14)
const FILL_PRESSED := Color(1, 1, 1, 0.42)
const OUTLINE := Color(1, 1, 1, 0.45)
const LABEL := Color(1, 1, 1, 0.85)

## Each button: action it presses, label, center (in the 1280×720 view), radius.
const BUTTONS := [
	{"action": "light_attack", "label": "RB\nLight", "pos": Vector2(930, 640), "r": 44.0},
	{"action": "medium_attack", "label": "LB\nHook", "pos": Vector2(950, 525), "r": 38.0},
	{"action": "heavy_attack", "label": "RT\nHeavy", "pos": Vector2(1000, 420), "r": 38.0},
	{"action": "defense", "label": "LT\nParry", "pos": Vector2(1225, 420), "r": 38.0},
	{"action": "dodge", "label": "A\nDodge", "pos": Vector2(1130, 655), "r": 40.0},
	{"action": "skill_x", "label": "X\nFire", "pos": Vector2(1040, 565), "r": 38.0},
	{"action": "skill_b", "label": "B\nDash", "pos": Vector2(1220, 565), "r": 38.0},
	{"action": "skill_y", "label": "Y\nDP", "pos": Vector2(1130, 475), "r": 38.0},
	{"action": "debug_reset", "label": "Reset", "pos": Vector2(1240, 160), "r": 26.0},
	{"action": "debug_opponent", "label": "Foe", "pos": Vector2(1240, 220), "r": 26.0},
]
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var _font: Font
## Touch index -> button index, for touches holding a button.
var _held := {}
## Touch index steering the stick, or -1.
var _stick_touch := -1
var _stick_center := STICK_HOME
var _stick_offset := Vector2.ZERO


func _ready() -> void:
	_font = ThemeDB.fallback_font
	visible = DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		visible = true
		var pos := _to_view(event.position)
		if event.pressed:
			_touch_down(event.index, pos)
		else:
			_touch_up(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_set_stick(_to_view(event.position) - _stick_center)
		queue_redraw()


func _touch_down(index: int, pos: Vector2) -> void:
	for b in BUTTONS.size():
		var button: Dictionary = BUTTONS[b]
		if pos.distance_to(button.pos) <= button.r * 1.15:
			_held[index] = b
			_send(button.action, true)
			return
	if pos.x < STICK_ZONE_X and _stick_touch == -1:
		# The stick is centered wherever the thumb lands.
		_stick_touch = index
		_stick_center = pos
		_set_stick(Vector2.ZERO)


func _touch_up(index: int) -> void:
	if _held.has(index):
		_send(BUTTONS[_held[index]].action, false)
		_held.erase(index)
	elif index == _stick_touch:
		_stick_touch = -1
		_stick_center = STICK_HOME
		_set_stick(Vector2.ZERO)


## Turns the thumb's offset into the 4 move actions, like an analog stick.
func _set_stick(offset: Vector2) -> void:
	_stick_offset = offset.limit_length(STICK_RADIUS)
	var v := _stick_offset / STICK_RADIUS
	var strengths := [maxf(0.0, -v.x), maxf(0.0, v.x), maxf(0.0, -v.y), maxf(0.0, v.y)]
	for k in MOVE_ACTIONS.size():
		_send(MOVE_ACTIONS[k], strengths[k] > 0.0, strengths[k])


func _send(action: String, pressed: bool, strength := 1.0) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	e.strength = strength if pressed else 0.0
	Input.parse_input_event(e)


## Screen position to the 1280×720 view the game is laid out in.
func _to_view(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _draw() -> void:
	draw_circle(_stick_center, STICK_RADIUS, FILL)
	draw_arc(_stick_center, STICK_RADIUS, 0.0, TAU, 48, OUTLINE, 2.0)
	var knob_fill := FILL_PRESSED if _stick_touch != -1 else FILL
	draw_circle(_stick_center + _stick_offset, KNOB_RADIUS, knob_fill)
	draw_arc(_stick_center + _stick_offset, KNOB_RADIUS, 0.0, TAU, 32, OUTLINE, 2.0)

	var pressed := _held.values()
	for b in BUTTONS.size():
		var button: Dictionary = BUTTONS[b]
		draw_circle(button.pos, button.r, FILL_PRESSED if pressed.has(b) else FILL)
		draw_arc(button.pos, button.r, 0.0, TAU, 32, OUTLINE, 2.0)
		var lines: PackedStringArray = button.label.split("\n")
		var size := 15 if button.r >= 38.0 else 12
		for k in lines.size():
			var y: float = button.pos.y + (k - (lines.size() - 1) / 2.0) * (size + 1) + size * 0.35
			draw_string(_font, Vector2(button.pos.x - button.r, y), lines[k],
				HORIZONTAL_ALIGNMENT_CENTER, button.r * 2.0, size, LABEL)
