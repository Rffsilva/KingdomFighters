extends SceneTree
## Headless test for TextPrompt: a menu page's text field opens a dialog that
## keeps the typing. Run with:
##   godot --headless --path . --script res://tests/test_text_prompt.gd

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _key(keycode: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.physical_keycode = keycode
	e.pressed = true
	return e


func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	var edit := LineEdit.new()
	edit.custom_minimum_size = Vector2(200, 40)
	edit.max_length = 10
	edit.secret = true
	host.add_child(edit)
	var submitted: Array[String] = []
	edit.text_submitted.connect(func(t): submitted.append(t))
	TextPrompt.attach(edit, "Password")
	_check(not edit.editable, "the page's field doesn't take typing itself")
	await process_frame
	edit.grab_focus()
	TextPrompt.ask(edit, "Password")
	await process_frame
	await process_frame
	var prompt: TextPrompt = edit.get_child(0)
	var field: LineEdit = prompt._edit
	_check(field != null and field.secret and field.max_length == 10, "the dialog's field is masked and as long")
	_check(not MenuNav.handles(field, "ui_down"), "S in the dialog doesn't move the cursor")
	field.text = "sssssssssssss"
	prompt.close(true)
	await process_frame
	await process_frame
	_check(edit.text == "ssssssssss" and submitted == ["ssssssssss"], "OK puts the text in the field and submits it")
	TextPrompt.ask(edit, "Password")
	await process_frame
	var cancel: TextPrompt = edit.get_child(0)
	cancel._edit.text = "other"
	cancel.close(false)
	await process_frame
	await process_frame
	_check(edit.text == "ssssssssss" and submitted.size() == 1, "Cancel keeps the old text")
	if _failures.is_empty():
		print("test_text_prompt: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
