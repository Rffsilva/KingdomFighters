extends SceneTree
## Headless test for the carry limit (2026-11-06, Ricardo): carry capacity is
## binary, and armor over it comes off from the top down (helm, gloves, chest,
## pants). Run with:
##   godot --headless --path . --script res://tests/test_carry_limit.gd

var _failures: Array[String] = []


func _init() -> void:
	var pieces: Array = []
	for w in [5, 5, 5, 5]:
		var a := ArmorData.new()
		a.weight = w
		pieces.append(a)
	var fit: Array = CharacterSheet.fit_armor(pieces, 20)
	_check(fit[0] and fit[1] and fit[2] and fit[3], "nothing comes off when it fits")
	fit = CharacterSheet.fit_armor(pieces, 15)
	_check(fit[0] == null and fit[1] and fit[2] and fit[3], "the helm comes off first")
	fit = CharacterSheet.fit_armor(pieces, 9)
	_check(fit[0] == null and fit[1] == null and fit[2] == null and fit[3], "then gloves and chest, the pants last")
	fit = CharacterSheet.fit_armor(pieces, 0)
	_check(CharacterSheet.armor_weight(fit) == 0, "an empty capacity wears nothing")

	var rules := StatRules.new()
	var c := CharacterSheet.new()
	c.armor_chosen = true
	var cap := rules.carry_capacity(c.fighter_stats())
	for k in 4:
		var a := ArmorData.new()
		a.weight = cap / 3 + 1
		c.armor[k] = a
	var removed := c.shed_overweight(rules)
	_check(removed > 0 and c.armor[0] == null, "shedding takes the helm off first (%d off)" % removed)
	_check(CharacterSheet.armor_weight(c.armor) <= cap, "what is left fits the capacity")
	_check(c.shed_overweight(rules) == 0, "a second pass changes nothing")
	if _failures.is_empty():
		print("test_carry_limit: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
