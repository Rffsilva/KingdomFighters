extends SceneTree
## Headless tests for the shared stat icons and requirement chips (StatMarks,
## 2026-11-02): each stat has an icon and its own color, a Skill, weapon and
## armor requirement reads as [stat, points] pairs, and a chip is red (with what
## you have) exactly when the character misses it. Run with:
##   godot --headless --path . --script res://tests/test_stat_marks.gd

var _failures: Array[String] = []


func _init() -> void:
	_test_icons_and_colors()
	_test_requirements_and_chips()
	if _failures.is_empty():
		print("test_stat_marks: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_icons_and_colors() -> void:
	var seen := {}
	for key in StatMarks.KEYS:
		_check(StatMarks.icon(key) != null, "%s has an icon" % key)
		seen[StatMarks.color(key)] = true
	_check(seen.size() == StatMarks.KEYS.size(), "every stat has its own color")
	_check(not seen.has(StatMarks.MISSING), "no stat color is the red of a missed requirement")


func _test_requirements_and_chips() -> void:
	var skill := ActionData.new()
	skill.requires_strength = 48
	skill.requires_spirit = 24
	var reqs := StatMarks.requirements_of(skill)
	_check(reqs == [[&"strength", 12], [&"spirit", 6]], "a Skill's requirements are its non-zero stats")
	_check(StatMarks.requirements_of(ActionData.new()).is_empty(), "a Neutral Skill needs nothing")
	var p := FighterStats.new()
	p.strength = 7
	p.spirit = 6
	_check(not StatMarks.met(reqs, p), "7 Strength misses a 12 requirement")
	_check(StatMarks.missing_points(reqs, p) == 5, "5 points are missing")
	var row := StatMarks.row(reqs, p)
	var chips := row.get_children().filter(func(c): return c.has_meta(&"stat"))
	_check(chips.size() == 2, "a chip per requirement")
	_check(not chips[0].get_meta(&"met") and chips[1].get_meta(&"met"), "only Strength is flagged missing")
	var label: Label = chips[0].get_child(chips[0].get_child_count() - 1)
	_check(label.text == "Str 7/12", "a missed chip shows what you have (%s)" % label.text)
	_check(label.get_theme_color("font_color") == StatMarks.MISSING, "a missed chip is red")
	var ok_label: Label = chips[1].get_child(chips[1].get_child_count() - 1)
	_check(ok_label.text == "Spirit 6" and ok_label.get_theme_color("font_color") != StatMarks.MISSING, "a met chip is normal")
	var waived := StatMarks.row(reqs, p, 15, true).get_children().filter(func(c): return c.has_meta(&"stat"))
	_check(waived.all(func(c): return c.get_meta(&"met")), "a waived (starter) Skill shows nothing missing")
	row.free()
