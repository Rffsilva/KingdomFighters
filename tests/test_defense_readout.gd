extends SceneTree
## Headless tests for the defenses on the fight HUD (DefenseReadout, docs/design/
## art-style.md, Defenses). Run with:
##   godot --headless --path . --script res://tests/test_defense_readout.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric.tres")
const WIZARD: FighterStats = preload("res://data/presets/wizard.tres")

var _failures: Array[String] = []


func _init() -> void:
	# A bare fighter has no defenses to show.
	var sim := _sim(PLAYER)
	_check(DefenseReadout.chips(sim, sim.fighters[0]).is_empty(), "a bare fighter has no chips %s" % [DefenseReadout.chips(sim, sim.fighters[0])])
	_check(not DefenseReadout.is_regenerating(sim, sim.fighters[0]), "and doesn't pulse")

	# The Gladiator wears Plate and Duelist armor: Armor and Glancing Blows, with the cut
	# the sim applies.
	sim = _sim(GLADIATOR)
	var f := sim.fighters[0]
	var armor := f.stats.total_defense(sim.rules)
	var chips := DefenseReadout.chips(sim, f)
	_check(armor > 0 and chips[0].kind == DefenseReadout.Kind.ARMOR, "the Gladiator shows Armor first")
	_check(chips[0].text == "Armor %d  -%d%%" % [armor, DefenseReadout.armor_cut_percent(CONFIG, armor)],
		"with its number and the cut %s" % chips[0].text)
	_check(_has(chips, DefenseReadout.Kind.GLANCING, "Glancing %d%%" % f.stats.glancing_percent(sim.rules)),
		"and its Glancing Blows percent")

	# The cut is what a hit loses: damage * scale / (scale + armor).
	var cut := DefenseReadout.armor_cut_percent(CONFIG, CONFIG.defense_scale)
	_check(cut == 50, "an armor equal to the scale cuts half (%d)" % cut)
	_check(DefenseReadout.armor_cut_percent(CONFIG, 0) == 0, "no armor cuts nothing")

	# Vestments' regeneration: a chip, and the pulse only while wounded.
	sim = _sim(CLERIC)
	f = sim.fighters[0]
	var regen := DefenseReadout.regen_per_second(f.stats, sim.rules)
	_check(regen > 1.0, "the Cleric regenerates more than its base (%s)" % regen)
	_check(_has(DefenseReadout.chips(sim, f), DefenseReadout.Kind.REGEN, "Regen +%s/s" % String.num(regen, 1)),
		"the Cleric shows Regen")
	_check(not DefenseReadout.is_regenerating(sim, f), "at full Health nothing regenerates")
	f.health_milli -= 50000
	_check(DefenseReadout.is_regenerating(sim, f), "wounded, Health regenerates")
	f.status = FighterState.Status.KO
	_check(not DefenseReadout.is_regenerating(sim, f), "a KO'd fighter doesn't")

	# The Wizard's Barrier isn't a chip (it has its own band on the Health bar).
	sim = _sim(WIZARD)
	_check(sim.fighters[0].max_barrier() > 0, "the Wizard has a Barrier")
	_check(sim.fighters[0].stats.total_defense(sim.rules) == 0
		and DefenseReadout.chips(sim, sim.fighters[0]).all(func(c): return c.kind != DefenseReadout.Kind.ARMOR),
		"and no Armor chip without Plate")

	if _failures.is_empty():
		print("test_defense_readout: all passed")
		quit(0)
	else:
		for m in _failures:
			print("FAILED: ", m)
		quit(1)


func _sim(stats: FighterStats) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(stats.duplicate(), Vector2i(0, 0), 0)
	return sim


func _has(chips: Array[Dictionary], kind: int, text: String) -> bool:
	return chips.any(func(c): return c.kind == kind and c.text == text)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
