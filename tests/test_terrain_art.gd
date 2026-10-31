extends SceneTree
## Headless tests for the terrain art (art/terrain/, TerrainArt): every texture
## the painters ask for exists at its size, and the tint undoes the shading.
## Run with: godot --headless --path . --script res://tests/test_terrain_art.gd

var _failures: Array[String] = []


func _init() -> void:
	for i in TerrainArt.FLOORS:
		_size("floor_%d" % i, Vector2i(192, 192))
	for i in TerrainArt.CAPS:
		_size("cap_%d" % i, Vector2i(192, 192))
	for i in TerrainArt.FACES:
		_size("wall_face_%d" % i, Vector2i(192, 66))
	_size("chest_closed", Vector2i(192, 192))
	_size("chest_open", Vector2i(192, 192))
	_size("prop_wood_face", Vector2i(192, 96))
	_size("prop_wood_top", Vector2i(192, 192))
	_size("prop_cloth", Vector2i(96, 192))
	_size("prop_portcullis", Vector2i(192, 120))
	for k in 3:
		_size("prop_carving_%d" % k, Vector2i(48, 42))
	for i in TerrainArt.EARTHS:
		_size("earth_%d" % i, Vector2i(192, 192))
	_size("prop_slate", Vector2i(288, 72))
	_size("prop_grille", Vector2i(144, 114))
	for key in TerrainArt.PROP_ANCHORS:
		_check(TerrainArt.texture(key) != null, "%s exists" % key)
		var anchor: Vector2 = TerrainArt.PROP_ANCHORS[key]
		var size := TerrainArt.texture(key).get_size() / 3.0
		_check(anchor.x <= size.x and anchor.y <= size.y, "%s anchor lies inside its sprite" % key)
	var t := TerrainArt.tint(Color(0.3, 0.3, 0.3))
	_check(is_equal_approx(t.r, 0.3 / TerrainArt.SHADE), "tint divides by the shading")
	_check(TerrainArt.tint(Color(0.9, 0.9, 0.9)).r <= 1.0, "tint stays in range")
	if _failures.is_empty():
		print("test_terrain_art: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _size(key: String, expected: Vector2i) -> void:
	var tex := TerrainArt.texture(key)
	_check(tex != null and Vector2i(tex.get_size()) == expected, "%s is %s" % [key, expected])
