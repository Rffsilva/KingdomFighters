extends SceneTree
## No Skill file under data/specials or data/supers is unreferenced, and no res://data/specials|supers path
## names a missing file (tools/skill_audit.py, the Skill file audit of 2026-12-03). Run with:
##   godot --headless --path . --script res://tests/test_skill_audit.gd

func _init() -> void:
	var failures := 0
	for flag in ["--check", "--dangling"]:
		var out := []
		var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/skill_audit.py"), flag], out)
		if code != 0:
			printerr("FAIL skill_audit %s: %s" % [flag, "\n".join(out)])
			failures += 1
	if failures == 0:
		print("All 2 checks passed.")
	quit(1 if failures > 0 else 0)
