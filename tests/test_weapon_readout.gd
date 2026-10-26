extends SceneTree
## Headless tests for the weapon damage readout in menus (WeaponReadout): the
## numbers match what the sim deals (CombatSim.hit_damage_milli), with the
## gear level, the other hand and Strength's flat bonus. Run with:
##   godot --headless --path . --script res://tests/test_weapon_readout.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")

var _failures: Array[String] = []


func _init() -> void:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	for setup in [[HAMMER, null, 0], [HAMMER, SHIELD, 0], [HAMMER, SHIELD, 7], [WAND, null, 12], [HAMMER, HAMMER, 3]]:
		var main: WeaponData = setup[0]
		if setup[2] > 0:
			main = GearInstance.make(main, 0, [], setup[2])
		var player: FighterStats = PLAYER.duplicate()
		player.strength = 40
		player.intelligence = 25
		player.weapon = main
		player.off_hand = setup[1]
		player.weapon_2 = null
		player.off_hand_2 = null
		var sim := CombatSim.new(CONFIG, 1)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(DUMMY.duplicate(), Vector2i(50, 0), 4)
		for a in [main.light_attack, main.medium_attack, main.heavy_attack]:
			var milli := sim.hit_damage_milli(sim.fighters[0], a, main.melee)
			var read := WeaponReadout.attack_damage_milli(main, a, player, rules, setup[1])
			_check(milli == read, "%s +%d with %s: %s deals %d, readout %d" % [
				main.display_name, main.gear_level, setup[1], a.id, milli, read])
	var leveled: WeaponData = GearInstance.make(HAMMER, 0, [], 12)
	var p: FighterStats = PLAYER.duplicate()
	_check(WeaponReadout.attack_damage(leveled, leveled.light_attack, p, rules)
		> WeaponReadout.attack_damage(HAMMER, HAMMER.light_attack, p, rules), "gear level raises the readout")
	_check(WeaponReadout.text(HAMMER, p, rules).contains("Light"), "the text names the attacks")
	_check(WeaponReadout.base_text(leveled).contains("+12"), "the base text names the gear level")
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("test_weapon_readout: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
