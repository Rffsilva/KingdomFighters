extends SceneTree
## Headless test for ViewFit (mobile menus, 2026-11-04): a panel bigger than the
## 1280 x 720 view is scaled down about its center until it fits, so its Close
## button stays on screen; a panel that fits is left alone.
##   godot --headless --path . --script res://tests/test_view_fit.gd

var _failures: Array[String] = []


func _init() -> void:
	_check(ViewFit.scale_for(Vector2(600, 400)) == 1.0, "a small panel keeps its size")
	var k := ViewFit.scale_for(Vector2(1500, 700))
	_check(k < 1.0 and 1500.0 * k <= 1280.0 - ViewFit.MARGIN * 2.0 + 0.01, "a wide panel shrinks to the width: %f" % k)
	k = ViewFit.scale_for(Vector2(700, 800))
	_check(k < 1.0 and 800.0 * k <= 720.0 - ViewFit.MARGIN * 2.0 + 0.01, "a tall panel shrinks to the height: %f" % k)
	_check(ViewFit.scale_for(Vector2(9000, 9000)) == ViewFit.MIN_SCALE, "never below the minimum")
	_check(UiTheme.keyed("Close", "Esc / B") in ["Close", "Close  (Esc / B)"], "keyed text")

	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(host)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(1500, 800)
	center.add_child(box)
	var close := Button.new()
	close.text = "Close"
	box.add_child(close)
	for i in 4:
		await process_frame
	var rect: Rect2 = center.get_global_transform() * Rect2(box.position, box.size)
	_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).grow(1.0).encloses(rect), "the big panel lies inside the view: %s" % rect)
	var small := PanelContainer.new()
	var c2 := CenterContainer.new()
	c2.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(c2)
	ViewFit.attach(small)
	small.custom_minimum_size = Vector2(500, 300)
	c2.add_child(small)
	for i in 3:
		await process_frame
	_check(c2.scale == Vector2.ONE, "a panel that fits is not scaled")

	if _failures.is_empty():
		print("PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
