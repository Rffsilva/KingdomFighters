extends SceneTree
## Headless tests for the impact ladder (ImpactWeight, 2026-11-11): the rung of real moves from the data
## files, the table climbing, Reduced effects, and the view's hooks (shake by rung, the Super beat).
## View side only: nothing here may change the sim. Run with:
##   godot --headless --path . --script res://tests/test_impact_weight.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	var light: ActionData = load("res://data/weapons/greatmaul/light.tres")
	var medium: ActionData = load("res://data/weapons/greatmaul/medium.tres")
	var ender: ActionData = load("res://data/weapons/greatmaul/greatmaul_ender_rush.tres")
	var unique: ActionData = load("res://data/weapons/greatmaul/greatmaul_unique.tres")
	var special: ActionData = load("res://data/specials/arcane_bolt.tres")
	var one_bar: ActionData = load("res://data/supers/angelic_descent.tres")
	var two_bar: ActionData = load("res://data/supers/apocalypse_dragon.tres")
	_check(one_bar.super_cost == 1 and two_bar.super_cost >= 2, "the data files cost 1 bar and 2 or more")
	_check(ImpactWeight.rung(light) == 1, "a Combo first hit is rung 1")
	_check(ImpactWeight.rung(medium) == 1, "the Combo's second hit is rung 1")
	_check(ImpactWeight.rung(ender) == 2, "a Combo ender is rung 2")
	_check(ImpactWeight.rung(unique) == 2, "a Unique is rung 2")
	_check(ImpactWeight.rung(special) == 3, "a Special is rung 3")
	_check(ImpactWeight.rung(one_bar) == 4, "a 1 bar Super is rung 4")
	_check(ImpactWeight.rung(two_bar) == 5, "a 2 or 3 bar Super is rung 5")
	_check(ImpactWeight.rung(null) == 1, "no action is rung 1")

	# Every attack of every weapon, Special and Super lands on a rung from 1 to 5, and all five occur.
	var seen := {}
	for dir in ["res://data/weapons", "res://data/specials", "res://data/supers"]:
		for path in _tres_under(dir):
			var a = load(path)
			if a is ActionData and a.kind == ActionData.Kind.ATTACK:
				var r := ImpactWeight.rung(a)
				_check(r >= 1 and r <= 5, "%s has a rung" % path)
				seen[r] = true
	_check(seen.size() == 5, "all five rungs occur in the data: %s" % [seen.keys()])

	# An event resolves to the attacker's current action, else what the view remembers, else a guess.
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(50, 0), 4)
	sim.fighters[0].action = two_bar
	var e := {"type": "hit", "attacker": 0, "target": 1, "action": two_bar.id, "poise": 4, "gauge": true, "damage": 5}
	_check(ImpactWeight.rung_of_event(sim, e) == 5, "an event reads the attacker's action")
	sim.fighters[0].action = null
	_check(ImpactWeight.rung_of_event(sim, e, 4) == 4, "a projectile's hit takes the remembered rung")
	_check(ImpactWeight.rung_of_event(sim, e) == 5, "else the event's poise and gauge guess")
	_check(ImpactWeight.rung_of_event(sim, {"attacker": 0, "action": &"x", "poise": 0, "gauge": false}) == 1, "a plain hit guesses rung 1")

	# The table climbs: each rung at least the one below.
	for table in [ImpactWeight.SHAKE_PIXELS, ImpactWeight.SHAKE_TICKS, ImpactWeight.BURST_SCALE, ImpactWeight.RING_SCALE,
			ImpactWeight.CHIP_COUNT, ImpactWeight.FLASH_STRENGTH, ImpactWeight.FLASH_TICKS, ImpactWeight.PUNCH_PERCENT,
			ImpactWeight.SCAR_SECONDS, ImpactWeight.TRAIL_WIDTH, ImpactWeight.DIM_STRENGTH, ImpactWeight.DIM_TICKS]:
		_check(table.size() == 5, "a table has five rungs")
		for i in range(1, table.size()):
			_check(table[i] >= table[i - 1], "the table never drops: %s" % [table])
	_check(ImpactWeight.BURST_SCALE[4] >= 2.5 * ImpactWeight.BURST_SCALE[0], "rung 5's burst is about 3x rung 1's")
	_check(ImpactWeight.shake_pixels(1) == 0.0 and ImpactWeight.shake_pixels(5) > ImpactWeight.shake_pixels(3), "rung 1 doesn't shake, rung 5 shakes most")

	# Reduced effects: no flash, dim, punch or shake; sizes kept.
	for r in range(1, 6):
		_check(ImpactWeight.flash_strength(r, true) == 0.0 and ImpactWeight.dim_strength(r, true) == 0.0
			and ImpactWeight.punch_percent(r, true) == 0.0 and ImpactWeight.shake_pixels(r, true) == 0.0,
			"Reduced effects zeroes rung %d's flash, dim, punch and shake" % r)
	_check(ImpactWeight.flash_strength(5) > 0.0 and ImpactWeight.dim_strength(5) > 0.0 and ImpactWeight.punch_percent(5) > 0.0,
		"rung 5 has a flash, a dim and a punch")
	_check(ImpactWeight.burst_scale(5) > 2.0 and ImpactWeight.chip_count(5) > ImpactWeight.chip_count(1), "sizes kept")

	# Skill shapes by rung (skill look pass 2026-11-12): heads, pillars, overdraw and beams climb, a Super
	# never draws its head smaller than the floor, Reduced effects keeps sizes and drops the overdraw.
	for table in [ImpactWeight.HEAD_SCALE, ImpactWeight.HEAD_MIN_RADIUS, ImpactWeight.PILLAR_SCALE,
			ImpactWeight.OVERDRAW, ImpactWeight.AREA_MIN_RADIUS, ImpactWeight.BEAM_EDGE, ImpactWeight.BEAM_FLARE]:
		_check(table.size() == 5, "a shape table has five rungs")
		for i in range(1, table.size()):
			_check(table[i] >= table[i - 1], "the shape table never drops: %s" % [table])
	_check(ImpactWeight.head_scale(1) == 1.0 and ImpactWeight.overdraw(1) == 0.0, "a Combo hit draws at hitbox size")
	_check(ImpactWeight.head_radius(10.0, 4) >= ImpactWeight.HEAD_MIN_RADIUS[3], "a Super's head has a floor")
	_check(ImpactWeight.head_radius(10.0, 5) > ImpactWeight.head_radius(10.0, 3), "a big Super's head is bigger than a Special's")
	for r in range(1, 6):
		_check(ImpactWeight.overdraw(r, true) == 0.0 and ImpactWeight.area_outer(60.0, r, true) == 60.0,
			"Reduced effects drops the overdraw at rung %d" % r)
		_check(ImpactWeight.head_radius(10.0, r) == maxf(10.0 * ImpactWeight.head_scale(r), ImpactWeight.head_min_radius(r)),
			"the head size has no Reduced effects switch at rung %d" % r)
	_check(ImpactWeight.area_outer(60.0, 5) > 60.0, "a big Super's area overdraws")
	# Archetype accents: physical Skills of rung 2 and up, the user's archetype from its main hand.
	var hammer_user := PLAYER.duplicate()
	hammer_user.weapon = load("res://data/weapons/war_hammer/stonehead_hammer.tres")
	_check(SkillShapes.archetype_of(null, hammer_user) == &"barbarian", "a Strength weapon is the Barbarian's")
	var reaper_user := PLAYER.duplicate()
	reaper_user.weapon = load("res://data/weapons/windreaper/lotus_blade.tres")
	_check(SkillShapes.archetype_of(null, reaper_user) == &"monk", "a Dexterity and Spirit weapon is the Monk's")
	var physical_super: ActionData = load("res://data/supers/hunts_end.tres")
	_check(SkillShapes.colors_of(physical_super, reaper_user) == ArenaView.STYLE.archetype_accents[&"ranger"],
		"a physical Super takes its own archetype's accent (its requirements) before its user's")
	var bare_super: ActionData = physical_super.duplicate()
	bare_super.requires_dexterity = 0
	_check(SkillShapes.colors_of(bare_super, reaper_user) == ArenaView.STYLE.archetype_accents[&"monk"],
		"one with no requirements takes its user's accent")
	_check(SkillShapes.colors_of(light, reaper_user) == ArenaView.STYLE.type_colors(ArenaView.LOOKS.element(light.id)),
		"a Combo hit keeps its element's colors")
	for arche in ArenaView.STYLE.archetype_accents:
		_check(ArenaView.STYLE.archetype_accents[arche][0] != ArenaView.STYLE.type_colors(&"slash")[0], "%s's accent is not white" % arche)
	_check(SkillShapes.size_rung(physical_super, reaper_user) == 5, "a player's big Super is sized by its rung")
	var boss := PLAYER.duplicate()
	boss.unit = load("res://data/units/boss.tres") if ResourceLoader.exists("res://data/units/boss.tres") else UnitData.new()
	_check(SkillShapes.size_rung(physical_super, boss) == 1, "a monster's or boss's move keeps its exact size")

	# The view: shake by the attacker's rung, the Super beat.
	var cfg := "user://test_impact.cfg"
	ViewSettings.set_reduced_effects(false, cfg)
	ViewSettings.screen_shake = true
	sim = CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(50, 0), 4)
	var view = ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	view.on_step([_hit(light.id, 0, false)] as Array[Dictionary])
	sim.tick = 1
	_check(view._shake_offset() == Vector2.ZERO, "a Combo hit of the followed fighter doesn't shake")
	_check(view._impacts[0].rung == 1, "the impact carries its rung")
	var hp := sim.fighters[1].health_milli
	sim.fighters[0].action = two_bar
	sim.fighters[0].status = FighterState.Status.ACTION
	sim.fighters[0].action_serial += 1
	view.on_step([_hit(two_bar.id, 4, true)] as Array[Dictionary])
	sim.tick = 1
	_check(view.swing_rung(0) == 5, "the view knows the swing's rung")
	_check(view._impacts[1].rung == 5, "a big Super's impact is rung 5")
	_check(view._shake_offset() != Vector2.ZERO, "a big Super of the followed fighter shakes")
	_check(view.super_beat_active() and view.super_beat_fighter() == 0, "its start begins the Super beat")
	_check(view._punch_ticks > 0, "its hit punches the camera")
	view.on_step([] as Array[Dictionary])
	var p: float = view.super_beat_progress()
	_check(p > 0.0 and p < 1.0 and view.super_beat_dim() >= 0.0, "the beat has a progress: %s" % p)
	for i in ImpactWeight.dim_ticks(5) + 1:
		view.on_step([] as Array[Dictionary])
	_check(not view.super_beat_active() and view.super_beat_dim() == 0.0, "the beat ends")
	_check(sim.fighters[1].health_milli == hp, "and the view never changes the sim")
	view.free()

	# Another fighter's Super: no dim. Reduced effects: nothing.
	sim.fighters[0].action = null
	sim.fighters[0].status = FighterState.Status.FREE
	view = ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	sim.fighters[1].action = one_bar
	sim.fighters[1].status = FighterState.Status.ACTION
	sim.fighters[1].action_serial += 1
	view.on_step([] as Array[Dictionary])
	_check(not view.super_beat_active(), "another fighter's Super doesn't dim")
	view.free()
	ViewSettings.set_reduced_effects(true, cfg)
	view = ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	sim.fighters[0].action = two_bar
	sim.fighters[0].status = FighterState.Status.ACTION
	sim.fighters[0].action_serial += 1
	view.on_step([_hit(two_bar.id, 4, true)] as Array[Dictionary])
	sim.tick = 1
	_check(not view.super_beat_active() and view._punch_ticks == 0 and view._shake_offset() == Vector2.ZERO,
		"with Reduced effects: no dim, punch or shake")
	_check(view._impacts[0].rung == 5, "but the rung and its sizes stay")
	view.free()
	ViewSettings.reduced_effects = -1
	DirAccess.remove_absolute(cfg)

	if _failures.is_empty():
		print("test_impact_weight: all checks passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _hit(action: StringName, poise: int, gauge: bool) -> Dictionary:
	return {"type": "hit", "attacker": 0, "target": 1, "action": action, "poise": poise, "gauge": gauge,
		"damage": 5, "lightning": false, "barrier": 0}


func _tres_under(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_tres_under(dir.path_join(sub)))
	return out


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
