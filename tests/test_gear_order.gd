extends SceneTree
## GearOrder: worn first, then usable, then the rest, each group in its order.
##   godot --headless --path . --script res://tests/test_gear_order.gd

func _init() -> void:
	var list := [1, 2, 3, 4, 5, 6, 7]
	var out := GearOrder.three_groups(list, func(x): return x == 6 or x == 2, func(x): return x % 2 == 1)
	var ok := out == [2, 6, 1, 3, 5, 7, 4]
	if not GearOrder.three_groups([], func(x): return true, func(x): return true).is_empty():
		ok = false
	if ok:
		print("test_gear_order: all passed")
		quit(0)
	else:
		printerr("FAIL: ", out)
		quit(1)
