class_name ShotTouch
## A finger tap for the screenshot tools: the touch controls and hints switch to
## touch the way they do on a phone (to-do sweep 2026-11-12: phone shots showed
## keyboard hints). The tap lands at the top middle of the window, where no touch
## button sits.


static func tap(tree: SceneTree, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = pressed
	var size := DisplayServer.window_get_size()
	e.position = Vector2(size.x * 0.5, 4.0)
	Input.parse_input_event(e)
	if tree:
		Input.flush_buffered_events()


## Press and release in one go (for tools that shoot a frame or two later).
static func tap_once(tree: SceneTree) -> void:
	tap(tree, true)
	tap(tree, false)
