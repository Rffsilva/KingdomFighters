extends SceneTree
## Headless tests for the Skill tree node icons (docs/design/skill-upgrades.md "Node icons"):
## every node of every tree names a picture that exists, the three capstones of a tree never
## share one, and a glyph takes the color it is asked for. Run with:
##   godot --headless --path . --script res://tests/test_tree_icons.gd

var _failures: Array[String] = []


func _init() -> void:
	_test_every_node_has_an_icon()
	_test_colored()
	if _failures.is_empty():
		print("test_tree_icons: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_every_node_has_an_icon() -> void:
	var trees: Dictionary = SkillUpgrades.data().trees
	_check(trees.size() >= 170, "the trees are read (%d)" % trees.size())
	var kinds := {}
	for path in trees:
		var seen := {}
		for n in trees[path].nodes:
			_check(TreeIcons.has_icon(n), "%s: node %s has a picture (%s)" % [path, n.id, n.get("icon", "")])
			if n.get("capstone", false):
				_check(not seen.has(n.icon), "%s: capstone %s does not share %s with a sibling" % [path, n.id, n.icon])
				seen[n.icon] = true
				kinds[n.icon] = true
	_check(kinds.size() >= 30, "the capstones use many pictures (%d)" % kinds.size())


func _test_colored() -> void:
	var n := {"icon": "nodes/instant"}
	var red := TreeIcons.texture(n, Color(0.8, 0.2, 0.2))
	var blue := TreeIcons.texture(n, Color(0.2, 0.3, 0.8))
	_check(red != null and blue != null and red != blue, "a glyph is colored per color")
	_check(TreeIcons.texture(n, Color(0.8, 0.2, 0.2)) == red, "and kept")
	if red != null:
		var img := red.get_image()
		var sum := Color(0, 0, 0)
		var count := 0
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0.5:
					sum += p
					count += 1
		_check(count > 200 and sum.r > sum.b * 1.5, "the red glyph is red")
	_check(TreeIcons.texture({}, Color.WHITE) == null, "a node with no icon has no texture")
