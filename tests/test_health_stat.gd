extends SceneTree
## Headless tests for the Health stat (7th stat, key vitality, 2026-10-31): flat
## Health per point, multiplied by the armor's Percent Health; old saves and
## codes still load. Run with:
##   godot --headless --path . --script res://tests/test_health_stat.gd

var _failures: Array[String] = []


func _init() -> void:
	var rules := StatRules.new()
	var s := FighterStats.new()
	var base := rules.max_health(s)
	s.vitality = 20
	var with_stat := rules.max_health(s)
	_check(with_stat == base + rules.eff(20) * rules.health_per_point / 1000,
		"20 Health points add %d flat Health (%d to %d)" % [rules.health_per_point * 24, base, with_stat])
	_check(with_stat > base, "the Health stat raises max Health")
	_check(s.stat_points_spent() == 20, "Health points count as spent stat points")
	s.vitality = 80
	_check(rules.max_health(s) - base == rules.eff(80) * rules.health_per_point / 1000, "no diminishing returns: 80 points are 80")

	_check(CharacterSheet.STAT_KEYS.size() == CharacterSheet.STAT_NAMES.size() and CharacterSheet.STAT_NAMES[-1] == "Health",
		"Health is the last stat of the sheet")
	var c := CharacterSheet.new()
	c.level = 5
	c.stats[5] = 7
	_check(c.fighter_stats().vitality == 7, "the sheet gives its Health points to the fighter")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.stats.size() == 6 and back.stats[5] == 7, "Health points are saved")
	var coded := CharacterSheet.from_code(c.to_code(), rules)
	_check(coded != null and coded.stats[5] == 7, "Health points travel in the code")

	# An old save with 6 stats loads with 0 Health points.
	var old := c.to_dict()
	old["stats"] = [1, 2, 3, 4, 5, 6]
	old.erase("stats_v")
	var o6 := CharacterSheet.from_dict(old)
	_check(o6.stats.size() == 6 and o6.stats[4] == 6 and o6.stats[5] == 0 and o6.stats[2] == 3 + 5, "a 6 stat save loads with 0 Health points and its Speed in Precision")
	# The Endurance format (7 entries, no stats_v) still migrates.
	old["stats"] = [1, 2, 3, 4, 5, 6, 7]
	var o7 := CharacterSheet.from_dict(old)
	_check(o7.stats[0] == 1 + 6 and o7.stats[4] == 7 and o7.stats[5] == 0, "an Endurance save still migrates (%s)" % str(o7.stats))

	# Race Fighters with weights written before the stat still split their points.
	var f := RaceFighterData.new()
	f.stat_weights = [100, 0, 0, 0, 0, 0] as Array[int]
	var pts := RaceFighters.stat_points(f, 10)
	_check(pts.size() == 6 and pts[0] == 60 and pts[5] == 0, "old race fighter weights load (%s)" % str(pts))

	if _failures.is_empty():
		print("test_health_stat: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
