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
	_check(checked > 400, "every charted Skill was checked (%d)" % checked)
	_check(SkillPurposes.ids().size() >= 12, "the purposes are listed")
	_test_offers()
	if _failures.is_empty():
		print("test_skill_purposes: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAILED: ", f)
		quit(1)


## A Skill with a purpose the character lacks gets more raffle tickets.
func _test_offers() -> void:
	var shove: ActionData = load("res://data/specials/battering_shove.tres")
	_check(SkillPurposes.id_for(shove) == "displacement", "Battering Shove is a Displacement Skill")
	var s := FighterStats.new()
	s.strength = 30
	var rules := StatRules.new()
	var base := SkillOffers.weight(shove, s, rules)
	_check(base > 0, "Battering Shove can be offered at Str 30")
	_check(SkillOffers.tickets(shove, s, rules, {}) == base * rules.offer_new_purpose_percent / 100,
		"a new purpose takes the bonus percent of its tickets")
	_check(SkillOffers.tickets(shove, s, rules, {"displacement": true}) == base, "a known purpose gets no bonus")
	var known: Array[ActionData] = [shove]
	_check(SkillOffers.purposes_of(known).has("displacement"), "purposes_of lists the known purposes")
	rules.offer_new_purpose_percent = 100
	_check(SkillOffers.tickets(shove, s, rules, {}) == base, "100 turns the bonus off")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
