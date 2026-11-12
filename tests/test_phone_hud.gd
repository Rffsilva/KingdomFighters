extends SceneTree
## The fight HUD at touch size on a phone (to-do sweep 2026-11-12): the HUD's corner groups grow so the bars'
## text reaches UiTheme.touch_min_text, nothing changes on a desktop, and a note drawn beside them stays put on a desktop. Run with: godot --headless --path . --script res://tests/test_phone_hud.gd

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_check(is_equal_approx(UiTheme.hud_scale_at(1.0), 1.0), "a desktop HUD is not scaled")
	_check(is_equal_approx(UiTheme.hud_scale_at(0.8), 1.0), "a 1024 x 576 window is not scaled")
	var phone := minf(844.0 / 1280.0, 390.0 / 720.0)
	var s := UiTheme.hud_scale_at(phone)
	_check(s > 1.0 and s <= UiTheme.HUD_TOUCH_MOST, "a phone's HUD grows, within its cap")
	var real := UiTheme.HUD_BAR_TEXT * s * phone
	_check(real >= UiTheme.TOUCH_TEXT_REAL - 0.01, "the bars' text is touch size on a phone (%.1f px)" % real)
	_check(UiTheme.HUD_BAR_TEXT * UiTheme.hud_scale_at(0.75) * 0.75 >= UiTheme.TOUCH_TEXT_REAL, "a 960 x 540 window's bars read too")
	if not UiTheme.small_screen():
		_check(UiTheme.hud_text(14) == 14 and is_equal_approx(UiTheme.hud_bars_end(), UiTheme.HUD_BARS_END),
			"the desktop window keeps its HUD sizes")
	if _failures.is_empty():
		print("test_phone_hud: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
