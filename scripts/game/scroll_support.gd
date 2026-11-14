extends Node
## Scrolls every window that scrolls (any ScrollContainer: Info's What is
## Kingdom Fighters? and Glossary tabs, Settings, the training menu's Presets and Character tabs) by
## dragging a finger on touch screens and with a gamepad's right stick.
## An autoload (ScrollSupport), so every screen gets it.
##
## Touch: a drag that starts inside a ScrollContainer scrolls it once the
## finger moves past DRAG_START. The button under the finger is then let go
## off-screen, so it doesn't fire when the finger lifts.
## Right stick: scrolls the window holding the focused control, or else the
## first one on screen.

## Pixels a finger moves before a touch turns into a drag.
const DRAG_START := 12.0
## Right stick tilt below this does nothing.
const STICK_DEADZONE := 0.25
## Pixels per second at full tilt.
const STICK_SPEED := 900.0
## Where the held button is let go when a drag starts: far off-screen, so
## it doesn't count as a press.
const OFF_SCREEN := Vector2(-100000, -100000)

## The finger dragging (-1 when none), where it touched, the window it
## scrolls and that window's scroll at the touch.
var _finger := -1
var _touch_start := Vector2.ZERO
var _scroll: ScrollContainer
var _scroll_start := 0
## The touch has turned into a drag: mouse events emulated from it are
## swallowed until the finger lifts.
var _dragging := false
## Sub-pixel scroll left over from the right stick.
var _stick_rest := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
			_touch_start = event.position
			_scroll = scroll_at(get_tree().root, event.position)
			_scroll_start = _scroll.scroll_vertical if _scroll else 0
			_dragging = false
		elif not event.pressed and event.index == _finger:
			_finger = -1
			_scroll = null
			if _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _finger and is_instance_valid(_scroll):
		var dy: float = event.position.y - _touch_start.y
		if not _dragging and absf(dy) >= DRAG_START:
			_dragging = true
			_let_go_of_button()
		if _dragging:
			_scroll.scroll_vertical = _scroll_start - roundi(dy)
			get_viewport().set_input_as_handled()
	elif _dragging and event.device == InputEvent.DEVICE_ID_EMULATION \
			and (event is InputEventMouseButton or event is InputEventMouseMotion):
		# The mouse the touch emulates: the drag has it now.
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# The pad cursor has the right stick while it is shown (it scrolls at the screen's edges).
	var cursor: Node = get_node_or_null("/root/PadCursor")
	if cursor and cursor.shown:
		return
	var tilt := 0.0
	for pad in Input.get_connected_joypads():
		var y := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y)
		if absf(y) > absf(tilt):
			tilt = y
	scroll_with_stick(tilt, delta)


## Scrolls the window the right stick aims at for one frame of `tilt`
## (-1 up to 1 down).
func scroll_with_stick(tilt: float, delta: float) -> void:
	if absf(tilt) < STICK_DEADZONE:
		_stick_rest = 0.0
		return
	var target := stick_target(get_viewport())
	if target == null:
		return
	_stick_rest += tilt * STICK_SPEED * delta
	var step := int(_stick_rest)
	_stick_rest -= step
	target.scroll_vertical += step


## Releases the mouse button the touch is holding on a button, away from
## it, so lifting the finger after the drag doesn't press it.
func _let_go_of_button() -> void:
	var move := InputEventMouseMotion.new()
	move.position = OFF_SCREEN
	move.global_position = OFF_SCREEN
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(move)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = OFF_SCREEN
	release.global_position = OFF_SCREEN
	get_viewport().push_input(release)


## The innermost window on screen under a point that can scroll, or null.
static func scroll_at(node: Node, point: Vector2) -> ScrollContainer:
	if node is CanvasItem and not node.is_visible_in_tree():
		return null
	for k in range(node.get_child_count() - 1, -1, -1):
		var inner := scroll_at(node.get_child(k), point)
		if inner:
			return inner
	if node is ScrollContainer and node.get_global_rect().has_point(point) and _can_scroll(node):
		return node
	return null


## The window the right stick scrolls: the one holding the focused
## control, or else the first one on screen that can scroll.
static func stick_target(viewport: Viewport) -> ScrollContainer:
	var node: Node = viewport.gui_get_focus_owner()
	while node:
		if node is ScrollContainer and _can_scroll(node):
			return node
		node = node.get_parent()
	return _first_scroll(viewport)


static func _first_scroll(node: Node) -> ScrollContainer:
	if node is CanvasItem and not node.is_visible_in_tree():
		return null
	if node is ScrollContainer and _can_scroll(node):
		return node
	for child in node.get_children():
		var found := _first_scroll(child)
		if found:
			return found
	return null


static func _can_scroll(s: ScrollContainer) -> bool:
	var bar := s.get_v_scroll_bar()
	return bar.max_value - bar.page > 0.0
