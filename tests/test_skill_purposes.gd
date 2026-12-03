extends SceneTree
## Headless tests for the Skill purposes. Run with:
##   godot --headless --path . --script res://tests/test_skill_purposes.gd

var _failures: Array[String] = []


func _init() -> void:
	var charts = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_charts.json"))
	var checked := 0
	for path in charts:
		var skill: ActionData = load(path)
		var id := SkillPurposes.id_for(skill)
		_check(id != "", "%s has a purpose" % path)
		_check(SkillPurposes.name_for(skill) != "", "%s: its purpose has a name" % path)
		# Reversal is for Specials only.
		_check(id != "reversal" or skill.is_special, "%s: only a Special is a Reversal" % path)
		checked += 1
	_check(checked > 300, "every charted Skill was checked (%d)" % checked)
	_check(SkillPurposes.ids().size() >= 12, "the purposes are listed")
	if _failures.is_empty():
		print("test_skill_purposes: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
