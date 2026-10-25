extends SceneTree
## Headless tests for the release line in the Start menus. Run with:
##   godot --headless --path . --script res://tests/test_build_info.gd

var _failures: Array[String] = []


func _init() -> void:
	# The committed file is the dev build default.
	var info := BuildInfo.current()
	_check(info.built_unix == 0 and info.commit == "", "committed default is a dev build")
	_check(info.line() == "Release: dev build", "dev build line")
	# A stamped release shows the commit and the time.
	var stamped := BuildInfo.new()
	stamped.commit = "e70ba7b"
	stamped.built_unix = 1792956960  # 2026-10-25 19:36 UTC
	_check(BuildInfo.stamp(stamped.built_unix, 0) == "2026-10-25 19:36 UTC", "UTC stamp: %s" % BuildInfo.stamp(stamped.built_unix, 0))
	_check(BuildInfo.stamp(stamped.built_unix, 3600) == "2026-10-25 20:36 UTC+1", "local offset")
	_check(BuildInfo.stamp(stamped.built_unix, -19800) == "2026-10-25 14:06 UTC-5:30", "negative half hour offset")
	_check(stamped.line().ends_with(", e70ba7b"), "line ends with the commit")
	# The label is added to a menu.
	var box := VBoxContainer.new()
	var label := BuildInfo.add_label(box)
	_check(box.get_child_count() == 1 and label.text.begins_with("Release: "), "label added")
	box.free()
	if _failures.is_empty():
		print("test_build_info: OK")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
