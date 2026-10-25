extends SceneTree
## Headless tests for the Character page of the Start menus (CharacterInfo),
## which holds what the fight HUD no longer shows. Run with:
##   godot --headless --path . --script res://tests/test_character_info.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator.tres")

var _failures: Array[String] = []


func _init() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(GLADIATOR.duplicate(), Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var text := CharacterInfo.text(sim, f)
	_check(text.contains("Weapon set 1  (in hand)"), "set 1 is in hand: %s" % text)
	_check(text.contains("Weapon set 2:"), "set 2 is listed")
	_check(text.contains("Armor %d" % f.stats.total_defense(sim.rules)), "Armor is listed")
	_check(text.contains("Health %d" % f.max_health()), "the maximums are listed")
	f.weapon_set = 1
	_check(CharacterInfo.text(sim, f).contains("Weapon set 2  (in hand)"), "switching moves the mark")
	if _failures.is_empty():
		print("test_character_info: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
