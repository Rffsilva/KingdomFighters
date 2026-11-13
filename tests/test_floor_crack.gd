extends SceneTree
## The floor crack's wedge (arena_view.gd _crack_wedge) is made of triangles with an area, whatever the
## points: repeated points, zero widths, sharp turns, every size and seed (it used to be one polygon
## that could cross itself and fail to triangulate).

var _failed := 0


func _initialize() -> void:
	var view: Node2D = load("res://scripts/game/arena_view.gd").new()
	var triangles := 0
	for seed in 400:
		for count in [2, 3, 5, 9, 17]:
			var mid := PackedVector2Array()
			var widths := PackedFloat32Array()
			for n in count:
				# Points that double back, repeat and jump (the worst a fissure's jag can make).
				var k: int = (seed * 31 + n * 7) % 5
				var p := Vector2(n * 10.0 * (1.0 if k != 0 else -0.5), ((seed + n) % 4) * 9.0)
				if k == 1 and n > 0:
					p = mid[n - 1]
				mid.append(p)
				widths.append(0.0 if (seed + n) % 6 == 0 else 0.2 + (seed % 7) * 2.0)
			var wedge: PackedVector2Array = view._crack_wedge(mid, widths, seed)
			_check(wedge.size() % 3 == 0, "whole triangles, seed %d count %d" % [seed, count])
			for t in range(0, wedge.size(), 3):
				triangles += 1
				var area: float = (wedge[t + 1] - wedge[t]).cross(wedge[t + 2] - wedge[t])
				_check(absf(area) > 0.01, "triangle has area, seed %d" % seed)
				_check(wedge[t] != wedge[t + 1] and wedge[t + 1] != wedge[t + 2] and wedge[t] != wedge[t + 2], "no repeated point")
	_check(triangles > 1000, "triangles were made")
	view.free()
	print("test_floor_crack: %s (%d triangles)" % ["passed" if _failed == 0 else "FAILED", triangles])
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		if _failed < 10:
			print("FAIL: ", what)
