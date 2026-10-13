extends Node2D
## On-screen controls for touch screens, one of the 3 first-class input
## methods with keyboard and gamepad. A stick on the left (centered where the
## thumb lands) and a button for every action on the right, including Super 1,
## Super 2 and the Ultimate. Touches report straight to InputBindings.
## Shown on touch screens, or after the first touch.

signal menu_pressed

const STICK_RADIUS := 90.0
const KNOB_RADIUS := 38.0
## Touches starting left of this x control the stick.
const STICK_ZONE_X := 560.0
const STICK_HOME := Vector2(170, 560)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")


## Each button: action it holds ("menu" opens the menu), label, center (in
## the 1280×720 view), radius.
const BUTTONS := [
	{"action": "light_attack", "label": "RB\nLight", "pos": Vector2(930, 640), "r": 44.0},
	{"action": "medium_attack", "label": "LB\nHook", "pos": Vector2(950, 525), "r": 38.0},
	{"action": "heavy_attack", "label": "RT\nHeavy", "pos": Vector2(1000, 420), "r": 38.0},
	{"action": "defense", "label": "LT\nParry", "pos": Vector2(1225, 420), "r": 38.0},
	{"action": "dodge", "label": "A\nDodge", "pos": Vector2(1130, 655), "r": 40.0},
	{"action": "special_x", "label": "X\nFire", "pos": Vector2(1040, 565), "r": 38.0},
	{"action": "special_b", "label": "B\nDash", "pos": Vector2(1220, 565), "r": 38.0},
	{"action": "special_y", "label": "Y\nDP", "pos": Vector2(1130, 475), "r": 38.0},
	{"action": "super_1", "label": "Super\n1", "pos": Vector2(1065, 330), "r": 32.0},
	{"action": "super_2", "label": "Super\n2", "pos": Vector2(1160, 330), "r": 32.0},
	{"action": "weapon_swap", "label": "Swap", "pos": Vector2(1228, 330), "r": 28.0},
	{"action": "ultimate", "label": "Ult", "pos": Vector2(1112, 250), "r": 32.0},
	{"action": "menu", "label": "Menu", "pos": Vector2(1240, 160), "r": 26.0},
	{"action": "reset", "label": "Reset", "pos": Vector2(1240, 220), "r": 26.0},
]
const GAUGE_MOVES := ["super_1", "super_2", "ultimate"]

var bindings: InputBindings

# Ink buttons with a parchment rim; gold when pressed and for the Super and Ultimate buttons.
var _fill := Color(STYLE.ink, 0.35)
var _fill_pressed := Color(STYLE.grace, 0.4)
var _outline := Color(STYLE.bone, 0.45)
var _gauge_outline := Color(STYLE.grace, 0.8)
var _label := Color(STYLE.bone, 0.9)

var _font: Font
## Touch index -> button index, for touches holding a button.
var _held := {}
## Touch index steering the stick, or -1.
var _stick_touch := -1
var _stick_center := STICK_HOME
var _stick_offset := Vector2.ZERO
var _touched := false


func _ready() -> void:
	_font = ThemeDB.fallback_font
	visible = wants_visible()


func wants_visible() -> bool:
	return _touched or DisplayServer.is_touchscreen_available()


## Lets go of every button and the stick (e.g. when the menu opens).
func release_all() -> void:
	_held.clear()
	_stick_touch = -1
	_stick_center = STICK_HOME
	_set_stick(Vector2.ZERO)
	if bindings:
		bindings.touch_held.clear()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touched = true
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
			if button.action == "menu":
				menu_pressed.emit()
				return
			_held[index] = b
			bindings.touch_held[button.action] = true
			return
	if pos.x < STICK_ZONE_X and _stick_touch == -1:
		# The stick is centered wherever the thumb lands.
		_stick_touch = index
		_stick_center = pos
		_set_stick(Vector2.ZERO)


func _touch_up(index: int) -> void:
	if _held.has(index):
		bindings.touch_held[BUTTONS[_held[index]].action] = false
		_held.erase(index)
	elif index == _stick_touch:
		_stick_touch = -1
		_stick_center = STICK_HOME
		_set_stick(Vector2.ZERO)


func _set_stick(offset: Vector2) -> void:
	_stick_offset = offset.limit_length(STICK_RADIUS)
	if bindings:
		bindings.touch_stick = _stick_offset / STICK_RADIUS


## Screen position to the 1280×720 view the game is laid out in.
func _to_view(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _draw() -> void:
	draw_circle(_stick_center, STICK_RADIUS, _fill)
	draw_arc(_stick_center, STICK_RADIUS, 0.0, TAU, 48, _outline, 2.0)
	var knob_fill := _fill_pressed if _stick_touch != -1 else _fill
	draw_circle(_stick_center + _stick_offset, KNOB_RADIUS, knob_fill)
	draw_arc(_stick_center + _stick_offset, KNOB_RADIUS, 0.0, TAU, 32, _outline, 2.0)

	var pressed := _held.values()
	for b in BUTTONS.size():
		var button: Dictionary = BUTTONS[b]
		var outline := _gauge_outline if GAUGE_MOVES.has(button.action) else _outline
		draw_circle(button.pos, button.r, _fill_pressed if pressed.has(b) else _fill)
		draw_arc(button.pos, button.r, 0.0, TAU, 32, outline, 2.0)
		var lines: PackedStringArray = button.label.split("\n")
		var size := 15 if button.r >= 38.0 else 12
		for k in lines.size():
			var y: float = button.pos.y + (k - (lines.size() - 1) / 2.0) * (size + 1) + size * 0.35
			draw_string(_font, Vector2(button.pos.x - button.r, y), lines[k],
				HORIZONTAL_ALIGNMENT_CENTER, button.r * 2.0, size, _label)
