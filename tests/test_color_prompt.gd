extends SceneTree
## Headless test for ColorPrompt's hex code field. Run with:
##   godot --headless --path . --script res://tests/test_color_prompt.gd

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_check(ColorPrompt.parse_hex("#c08040") == Color("c08040"), "#RRGGBB reads")
	_check(ColorPrompt.parse_hex("c08040") == Color("c08040"), "RRGGBB without # reads")
	_check(ColorPrompt.parse_hex(" #C08040 ") == Color("c08040"), "spaces and capitals are fine")
	_check(ColorPrompt.parse_hex("#fa0") == Color("ffaa00"), "#RGB shorthand reads")
	_check(ColorPrompt.parse_hex("f0a") == Color("ff00aa"), "RGB shorthand reads")
	for bad in ["", "#", "#12", "#12345", "#1234567", "zzzzzz", "#gg0000", "#12345g"]:
		_check(ColorPrompt.parse_hex(bad) == null, "'%s' is refused" % bad)
	var host := Control.new()
	root.add_child(host)
	var got: Array = []
	var prompt := ColorPrompt.ask(host, "Test", Color("c08040"), func(c, ok): got.append([c, ok]))
	await process_frame
	await process_frame
	prompt.set_hex("#40a0c0")
	_check(prompt.color.to_html(false) == "40a0c0", "typing a code sets the color")
	_check(abs(prompt._sliders["Hue"].value - Color("40a0c0").h) < 0.02, "typing moves the sliders")
	_check(prompt._hex.text == "#40a0c0", "the field shows the code")
	prompt.set_hex("nonsense")
	_check(prompt.color.to_html(false) == "40a0c0", "an invalid code keeps the last good color")
	_check(prompt._hex.text == "#40a0c0", "an invalid code puts the last good code back")
	prompt._sliders["Hue"].value = 0.0
	_check(prompt._hex.text == "#" + prompt.color.to_html(false), "moving a slider updates the field")
	_check(not MenuNav.handles(prompt._hex, "ui_left"), "left and right stay in the field")
	prompt.close(true)
	await process_frame
	_check(got.size() == 1 and got[0][1], "OK hands the color back")
	if _failures.is_empty():
		print("test_color_prompt: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
