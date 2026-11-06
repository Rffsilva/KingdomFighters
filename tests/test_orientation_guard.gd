extends SceneTree
## Phones are played sideways: OrientationGuard covers the game only on a touch
## screen held upright.

const Guard := preload("res://scripts/game/orientation_guard.gd")


func _init() -> void:
	var fails := 0
	var cases := [
		[Vector2(390, 844), true, true],
		[Vector2(844, 390), true, false],
		[Vector2(390, 844), false, false],
		[Vector2(800, 840), true, false],
		[Vector2(1080, 2400), true, true],
	]
	for c in cases:
		if Guard.wants_cover(c[0], c[1]) != c[2]:
			print("FAILED: ", c)
			fails += 1
	print("test_orientation_guard: all passed" if fails == 0 else "test_orientation_guard: %d failed" % fails)
	quit(1 if fails else 0)
