extends SceneTree
## Headless tests for the defenses on the fight HUD (DefenseReadout, docs/design/
## art-style.md, Defenses). Run with:
##   godot --headless --path . --script res://tests/test_defense_readout.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const GLADIATOR: FighterStats = preload("res://data/presets/gladiator_colosseum_halberd.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const WIZARD: FighterStats = preload("res://data/presets/wizard_wand.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")

var _failures: Array[String] = []


func _init() -> void:
	# A bare fighter has no defenses to show.
	var sim := _sim(PLAYER)
	_check(DefenseReadout.chips(sim, sim.fighters[0]).is_empty(), "a bare fighter has no chips %s" % [DefenseReadout.chips(sim, sim.fighters[0])])

	# The Gladiator wears Plate and Duelist armor: Armor and Delayed damage, with the cut
	# the sim applies.
	sim = _sim(GLADIATOR)
	var f := sim.fighters[0]
	var armor := f.stats.total_defense(sim.rules)
	var chips := DefenseReadout.chips(sim, f)
	_check(armor > 0 and chips[0].kind == DefenseReadout.Kind.ARMOR, "the Gladiator shows Armor first")
	_check(chips[0].text == "Armor %d  -%d%%" % [armor, DefenseReadout.armor_cut_percent(CONFIG, armor)],
		"with its number and the cut %s" % chips[0].text)
	_check(_has(chips, DefenseReadout.Kind.GLANCING, "Delayed %d%%" % f.stats.glancing_percent(sim.rules)),
		"and its Delayed damage percent")

	# The cut is what a hit loses: damage * scale / (scale + armor).
	var cut := DefenseReadout.armor_cut_percent(CONFIG, CONFIG.defense_scale)
	_check(cut == 50, "an armor equal to the scale cuts half (%d)" % cut)
	_check(DefenseReadout.armor_cut_percent(CONFIG, 0) == 0, "no armor cuts nothing")

	# Vestments give Health, not a defense chip; regeneration is the same for all.
	sim = _sim(CLERIC)
	f = sim.fighters[0]
	_check(DefenseReadout.chips(sim, f).is_empty(), "the Cleric shows no chip")

	# The Wizard's Barrier isn't a chip (it has its own band on the Health bar).
	sim = _sim(WIZARD)
	_check(sim.fighters[0].max_barrier() > 0, "the Wizard has a Barrier")
	_check(sim.fighters[0].stats.total_defense(sim.rules) == 0
		and DefenseReadout.chips(sim, sim.fighters[0]).all(func(c): return c.kind != DefenseReadout.Kind.ARMOR),
		"and no Armor chip without Plate")
	_test_barrier_text()

	if _failures.is_empty():
		print("test_defense_readout: all passed")
		quit(0)
	else:
		for m in _failures:
			print("FAILED: ", m)
		quit(1)


## The Barrier value on the Health bar never sits on the bar's label: the
## player's "Health" keeps its place, a long Race Fighter name pushes it right
## of the bar, and it stays on screen at the opponent's corner (x 940).
func _test_barrier_text() -> void:
	var font := ThemeDB.fallback_font
	for case in [[Vector2(20, 20), "Health"], [Vector2(940, 20), "Zel'thara Cindermind"],
			[Vector2(940, 20), "Sir Vael Hollowheart"], [Vector2(940, 20), "Goblin Grunt"], [Vector2(940, 20), "Brigand"]]:
		var pos: Vector2 = case[0]
		var label := ArenaView.bar_text(case[1], 1234, 1234)
		var barrier := "Barrier 1230"
		var at := ArenaView.barrier_text_pos(pos, label, barrier, font)
		var label_rect := ArenaView.bar_text_rect(pos, label, font)
		var barrier_rect := ArenaView.barrier_text_rect(at, barrier, font)
		_check(not label_rect.intersects(barrier_rect), "the Barrier value clears the label '%s' (%s vs %s)" % [label, label_rect, barrier_rect])
		_check(barrier_rect.end.x <= 1280.0, "...and stays on screen (%s)" % barrier_rect)
	var plain := ArenaView.barrier_text_pos(Vector2(20, 20), ArenaView.bar_text("Health", 230, 230), "Barrier 230", font)
	_check(plain == Vector2(20 + ArenaView.BARRIER_TEXT_X, 34), "the player's Barrier value keeps its place on the bar (%s)" % plain)
	# The HUD's glyphs (visual language over text): every one has a shape that stays in its box.
	var kinds: Array = ArenaView.BAR_GLYPHS.values() + [&"super", &"barrier", &"delayed"]
	for kind in kinds:
		var shapes: Array = ArenaView.glyph_shapes(kind)
		var inside := not shapes.is_empty()
		for shape in shapes:
			for p in shape:
				inside = inside and absf(p.x) <= 1.001 and absf(p.y) <= 1.001
			inside = inside and shape.size() >= 3
		_check(inside, "the HUD glyph %s has a shape inside its box" % kind)
	_check(ArenaView.glyph_shapes(&"none").is_empty(), "an unknown HUD glyph draws nothing")


func _sim(stats: FighterStats) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(stats.duplicate(), Vector2i(0, 0), 0)
	return sim


func _has(chips: Array[Dictionary], kind: int, text: String) -> bool:
	return chips.any(func(c): return c.kind == kind and c.text == text)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
