extends SceneTree
## Headless tests for the Settings overlay of the Start menus (SettingsOverlay).
## Run with: godot --headless --path . --script res://tests/test_settings_overlay.gd

var _failures: Array[String] = []


func _init() -> void:
	var overlay := SettingsOverlay.new()
	root.add_child(overlay)
	await process_frame
	_check(not overlay.is_open(), "starts closed")
	overlay.open()
	_check(overlay.is_open(), "opens")
	var closed := [false]
	overlay.closed.connect(func(): closed[0] = true)
	overlay.close()
	_check(not overlay.is_open() and closed[0], "closes and says so")
	var display := DisplaySettings.new()
	root.add_child(display)
	await process_frame
	_check(display.fullscreen_check != null, "Display tab has a Full screen switch")
	_check(display.fullscreen_check.button_pressed == DisplaySettings.is_fullscreen(), "Full screen switch shows the window's mode")
	if _failures.is_empty():
		print("test_settings_overlay: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
