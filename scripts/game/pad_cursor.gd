extends CanvasLayer
## A mouse the right stick drives, so a pad player can point and click in
## menus and on the realm map. An autoload (PadCursor).
##
## It appears when the right stick is pushed and hides at any other input (a
## real mouse, a key, a touch, a pad button, the left stick). While shown, the
## pad's A is a left click at the cursor, and pushing the stick against the
## top or bottom of the screen scrolls the window under it. The cursor moves
## by pushing mouse motion into the viewport, so the menus' hover focus and
## the map's hover work as with a real mouse. It stays off when the player has
## bound the right stick to a fight action.
## Only view-side: it reads input and never touches the sim.

const Scroller := preload("res://scripts/game/scroll_support.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## Tilt below this does nothing.
const DEADZONE := 0.25
## Pixels per second at full tilt.
const SPEED := 900.0
## Pixels from the screen's top or bottom where a push scrolls instead.
const EDGE := 6.0
## Scroll pixels per second at full tilt against an edge.
const EDGE_SCROLL := 900.0
## Pointer size in pixels.
const SIZE := 22.0

var shown := false
var position := Vector2.ZERO
var _claimed := false
var _pushing := false
var _click_down := false
var _scroll_rest := 0.0
var _draw: Control


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw = Control.new()
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.draw.connect(_paint)
	_draw.visible = false
	add_child(_draw)


func _input(event: InputEvent) -> void:
	if _pushing:
		return
	if not shown:
		return
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
		if event.pressed != _click_down:
			_click_down = event.pressed
			_push_button(event.pressed)
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		# Only the left stick or a trigger ends it; the right stick is ours.
		if event.axis != JOY_AXIS_RIGHT_X and event.axis != JOY_AXIS_RIGHT_Y \
				and absf(event.axis_value) > 0.5:
			hide_cursor()
	elif event is InputEventJoypadButton or event is InputEventKey or event is InputEventScreenTouch \
			or (event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION) \
			or event is InputEventMouseButton:
		hide_cursor()


func _process(delta: float) -> void:
	var tilt := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if v.length() > tilt.length():
			tilt = v
	step(tilt, delta)


## One frame of the right stick at `tilt`.
func step(tilt: Vector2, delta: float) -> void:
	if tilt.length() < DEADZONE:
		_scroll_rest = 0.0
		return
	if not shown:
		if _blocked():
			return
		show_cursor()
	var view := get_viewport().get_visible_rect().size
	var move := tilt * SPEED * delta
	var target := (position + move).clamp(Vector2.ZERO, view)
	# Pushed against the top or bottom: the window under it scrolls.
	if (tilt.y < 0.0 and position.y <= EDGE) or (tilt.y > 0.0 and position.y >= view.y - EDGE):
		_scroll_rest += tilt.y * EDGE_SCROLL * delta
		var step_px := int(_scroll_rest)
		_scroll_rest -= step_px
		var scroll := Scroller.scroll_at(get_tree().root, position)
		if scroll:
			scroll.scroll_vertical += step_px
	if target != position:
		position = target
		_push_motion(move)
		_draw.queue_redraw()


func show_cursor() -> void:
	shown = true
	_draw.visible = true
	var view := get_viewport()
	var at := view.get_mouse_position()
	position = at if at != Vector2.ZERO else view.get_visible_rect().size / 2.0
	_push_motion(Vector2.ZERO)
	_draw.queue_redraw()


func hide_cursor() -> void:
	if _click_down:
		_click_down = false
		_push_button(false)
	shown = false
	_draw.visible = false


## True while the player has the right stick bound to a fight action: then
## the stick plays, it does not point.
func _blocked() -> bool:
	var bindings := InputBindings.new()
	bindings.load_saved()
	_claimed = false
	for device in bindings.devices():
		for action in bindings.bindings[device]:
			for code in bindings.binding(device, action):
				if str(code).begins_with("a:%d:" % JOY_AXIS_RIGHT_X) \
						or str(code).begins_with("a:%d:" % JOY_AXIS_RIGHT_Y):
					_claimed = true
	return _claimed


func _push_motion(relative: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = position
	move.global_position = position
	move.relative = relative
	_push(move)


func _push_button(pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = position
	click.global_position = position
	_push(click)


func _push(event: InputEvent) -> void:
	_pushing = true
	get_viewport().push_input(event, true)
	_pushing = false


func _paint() -> void:
	var tip := position
	var arrow := PackedVector2Array([tip, tip + Vector2(0, SIZE), tip + Vector2(SIZE * 0.3, SIZE * 0.75),
		tip + Vector2(SIZE * 0.55, SIZE * 1.1), tip + Vector2(SIZE * 0.75, SIZE * 1.0),
		tip + Vector2(SIZE * 0.5, SIZE * 0.65), tip + Vector2(SIZE * 0.8, SIZE * 0.62)])
	_draw.draw_colored_polygon(arrow, STYLE.bone)
	_draw.draw_polyline(arrow + PackedVector2Array([tip]), STYLE.ink, 2.0)
