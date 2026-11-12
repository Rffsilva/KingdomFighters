extends SceneTree
## Headless tests for the menus' hints footer (MenuHints). Run with:
##   godot --headless --path . --script res://tests/test_menu_hints.gd

var _failures: Array[String] = []


func _init() -> void:
	var items := [MenuHints.SELECT, MenuHints.BACK]
	_check(MenuHints.text_for(items, false) == "Enter  Select      Esc  Back", "keys: %s" % MenuHints.text_for(items, false))
	var pad := MenuHints.text_for(items, true)
	_check(pad.contains("Select") and pad.contains("Back") and not pad.contains("Esc"), "pad: %s" % pad)
	var touch := MenuHints.text_for([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK], false, true)
	_check(touch == "Tap  Select", "touch: %s" % touch)
	_check(MenuHints.text_for([MenuHints.BACK], false, true) == "", "touch leaves out buttons on screen")
	_check(MenuHints.text_for([MenuHints.CANCEL], false).contains("Cancel"), "cancel")
	var hints := MenuHints.new()
	_check(not hints.visible or hints.items.is_empty(), "empty hints")
	hints.set_items(items)
	_check(hints.visible and hints.text != "", "set shows the line")
	hints.set_items([])
	_check(not hints.visible, "no items hides it")
	hints.set_items(items)
	hints.suppressed = true
	_check(not hints.visible, "a scene with a Skill bar hides the footer")
	hints.set_items(items)
	_check(not hints.visible, "and keeps it hidden")
	hints.free()
	if _failures.is_empty():
		print("test_menu_hints: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
