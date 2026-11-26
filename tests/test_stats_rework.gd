extends SceneTree
## Headless tests for the stats rework (2026-11-01): Strength Increases Combo
## and Unique damage, Dexterity gives Stamina only, Spirit gives gauge size and
## the gauge fills in proportion to it, and characters from before are dropped. Run with:
##   godot --headless --path . --script res://tests/test_stats_rework.gd

var _failures: Array[String] = []


func _init() -> void:
	var r := StatRules.new()
	var s := FighterStats.new()
	s.strength = 40
	var plain := FighterStats.new()
	var stamina := r.max_stamina(plain)
	s.strength = 60
	_check(r.max_stamina(s) == stamina, "Strength gives no Stamina")
	s.strength = 0
	s.dexterity = 40
	_check(r.max_stamina(s) == stamina + 40 * r.stamina_per_point, "Dexterity gives Stamina")
	_check(r.school_permille(s, &"strength") == 1000, "Precision does not grow Melee damage")

	# Characters from before the rework are dropped; new ones are saved current.
	var c := CharacterSheet.new()
	c.name = "Old"
	var d := c.to_dict()
	_check(CharacterSheet.is_current(d), "a new save is current")
	d.erase("stats_v")
	_check(not CharacterSheet.is_current(d), "a save without the stats version is old")
	d["stats_v"] = 3
	_check(not CharacterSheet.is_current(d), "stats_v 3 (the Speed stat) is old")
	var cleaned := AccountVault.clean_roster({"slots": [d, c.to_dict()]})
	_check(cleaned.slots[0] == null and cleaned.slots[1] is Dictionary, "the vault drops the old character and keeps the new")
	var vault := {"roster": {"slots": [d, c.to_dict(), null]}}
	AccountVault.reset_old_characters(vault)
	_check(vault.roster.slots[0] == null and vault.roster.slots[1] is Dictionary, "a stored vault is reset")

	if _failures.is_empty():
		print("test_stats_rework: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
