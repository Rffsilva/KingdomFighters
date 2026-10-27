extends SceneTree
## Headless tests for the Skill damage readout in menus (SkillReadout): the
## number is what the sim deals (CombatSim.hit_damage_milli) for a Melee Skill,
## a spell and a Neutral Skill, and a Skill with no weapon of its type, or no
## damage, reads nothing. Run with:
##   godot --headless --path . --script res://tests/test_skill_readout.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")

var _failures: Array[String] = []


func _init() -> void:
	var by_class := {}
	for a in CATALOG.specials:
		if (a.damage > 0 or a.damage_percent > 0) and not by_class.has(a.required_class):
			by_class[a.required_class] = a
	var checked := 0
	for setup in [[HAMMER, 40], [WAND, 30]]:
		var p: FighterStats = PLAYER.duplicate()
		p.strength = setup[1]
		p.intelligence = setup[1]
		p.weapon = setup[0]
		p.off_hand = null
		p.weapon_2 = null
		p.off_hand_2 = null
		for c in by_class:
			var a: ActionData = by_class[c]
			var sim := CombatSim.new(CONFIG, 1)
			sim.add_fighter(p.duplicate(), Vector2i.ZERO, 0)
			var usable := CharacterSheet.usable(a, CharacterSheet.hands(p, 0))
			var read := SkillReadout.damage(a, p, 0, CONFIG)
			if usable:
				var milli := sim.hit_damage_milli(sim.fighters[0], a, a.projectile == null)
				_check(read == (milli + 500) / 1000, "%s with %s: sim %d, readout %d" % [a.id, setup[0].display_name, milli, read])
				checked += 1
			else:
				_check(read == 0, "%s without its weapon reads 0 (%d)" % [a.id, read])
	_check(checked >= 2, "checked usable Skills (%d)" % checked)
	_check(SkillReadout.text(null, PLAYER, 0, CONFIG) == "", "no Skill, no text")
	var t := Time.get_ticks_msec()
	var all := 0
	for a in CATALOG.specials:
		all += SkillReadout.damage(a, PLAYER, 0, CONFIG)
	print("readout of %d specials: %d ms" % [CATALOG.specials.size(), Time.get_ticks_msec() - t])
	if _failures.is_empty():
		print("test_skill_readout: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
