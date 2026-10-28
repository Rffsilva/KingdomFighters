extends SceneTree
## Headless tests for the Character page of the Start menus (CharacterInfo),
## which holds what the fight HUD no longer shows. Run with:
##   godot --headless --path . --script res://tests/test_character_info.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator_colosseum_halberd.tres")

var _failures: Array[String] = []


func _init() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(GLADIATOR.duplicate(), Vector2i(0, 0), 0)
	var f := sim.fighters[0]
	var text := CharacterInfo.text(sim, f)
	_check(text.contains("Weapons: Myrmidon Halberd"), "the weapons are listed: %s" % text)
	_check(text.contains("Armor %d" % f.stats.total_defense(sim.rules)), "Armor is listed")
	_check(text.contains("Health %d" % f.max_health()), "the maximums are listed")
	_check(text.contains("Combo hit 1 ") and text.contains("Stamina regen a second ") and text.contains("Carry capacity "),
		"damage per hit, regeneration and the rest are listed")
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
