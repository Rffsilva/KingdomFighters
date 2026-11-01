extends SceneTree
## The Skill damage group of StatRules (2026-11-01 balance pass): Specials, Supers and
## Ultimates deal their percent of the Skill's own damage; weapon moves do not.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
var failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", what)


func _init() -> void:
	var rules := StatRules.new()
	var special := ActionData.new()
	special.is_special = true
	var super_a := ActionData.new()
	super_a.super_cost = 1
	var ult := ActionData.new()
	ult.super_cost = 2
	var move := ActionData.new()
	_check(rules.skill_damage_percent(special) == rules.special_damage_percent, "a Special gets the Special percent")
	_check(rules.skill_damage_percent(super_a) == rules.super_damage_percent, "a Super gets the Super percent")
	_check(rules.skill_damage_percent(ult) == rules.ultimate_damage_percent, "an Ultimate gets the Ultimate percent")
	_check(rules.skill_damage_percent(move) == 100, "a weapon move is untouched")
	_check(rules.special_damage_percent > 100, "Specials are boosted by default")
	var off := StatRules.unboosted()
	_check(off.skill_damage_percent(special) == 100 and off.skill_damage_percent(ult) == 100, "unboosted rules leave Skills alone")
	print("test_skill_damage_boost: ", "all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)
