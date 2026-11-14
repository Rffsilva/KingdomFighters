extends SceneTree
## Headless test for the right-stick cursor (PadCursor). Run with:
##   godot --headless --path . --script res://tests/test_pad_cursor.gd

const PadCursorScript := preload("res://scripts/game/pad_cursor.gd")

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var cursor: Node = PadCursorScript.new()
	root.add_child(cursor)
	_check(not cursor.shown, "hidden at start")
	cursor.step(Vector2(0.1, 0.1), 0.1)
	_check(not cursor.shown, "a small tilt does nothing")
	cursor.step(Vector2(1, 0), 0.1)
	_check(cursor.shown, "a push shows it")
	var start: Vector2 = cursor.position
	cursor.step(Vector2(1, 0), 0.1)
	_check(cursor.position.x > start.x, "the stick moves it right")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_A
	cursor._input(key)
	_check(not cursor.shown, "a key hides it")
	cursor.show_cursor()
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	cursor._input(b)
	_check(not cursor.shown, "another pad button hides it")
	# A clicks a button under it.
	var button := Button.new()
	button.size = Vector2(300, 300)
	root.add_child(button)
	var count := [0]
	button.pressed.connect(func(): count[0] += 1)
	cursor.show_cursor()
	cursor.position = Vector2(50, 50)
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	cursor._input(a)
	a = InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = false
	cursor._input(a)
	await process_frame
	_check(count[0] == 1, "A clicks under the cursor (%d)" % count[0])
	_check(cursor.shown, "A keeps it shown")
	if _failures.is_empty():
		print("PASS test_pad_cursor")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)
