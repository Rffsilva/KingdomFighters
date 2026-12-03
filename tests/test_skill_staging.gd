extends SceneTree
## Headless tests for Skill staging (skill look pass 2026-11-12, SkillStaging): every Skill shows some
## shape, strike shapes are chosen from the data, the staging tables climb by rung, Reduced effects drops
## the decals, the wash and the camera pull, aftermath decals stay under the scar cap. View only. Run with:
##   godot --headless --path . --script res://tests/test_skill_staging.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	# Every Skill (and every follow-up of one) resolves to a look: none is left shapeless.
	var counts := {}
	var seen := {}
	for dir in ["res://data/specials", "res://data/supers"]:
		for path in _tres_under(dir):
			var a = load(path)
			while a is ActionData and not seen.has(a.id):
				seen[a.id] = true
				var kind := SkillStaging.look_kind(a, LOOKS)
				_check(kind != &"", "%s has a look" % a.id)
				counts[kind] = int(counts.get(kind, 0)) + 1
				a = a.next_action
	for shape in SkillStaging.STRIKE_SHAPES:
		_check(int(counts.get(shape, 0)) > 0, "some Skill is drawn as %s" % shape)
	print("looks: ", counts)

	# Strike shapes from the data.
	_check(SkillStaging.strike_shape(load("res://data/specials/feral_pounce.tres"), LOOKS) == SkillStaging.RUSH, "Feral Pounce rushes")
	_check(SkillStaging.strike_shape(load("res://data/specials/wraith_thrust.tres"), LOOKS) == SkillStaging.RUSH, "Wraith Thrust rushes")
	_check(SkillStaging.hit_form(load("res://data/specials/wraith_thrust.tres"), LOOKS) == SkillStaging.LANCE, "and lands as a lance")
	_check(SkillStaging.strike_shape(load("res://data/specials/reaping_hook.tres"), LOOKS) == SkillStaging.ARC, "Reaping Hook is an arc")
	_check(SkillStaging.strike_shape(load("res://data/specials/ground_slam.tres"), LOOKS) == SkillStaging.SLAM, "Ground Slam is a phantom slam")
	_check(SkillStaging.strike_shape(load("res://data/supers/starfall.tres"), LOOKS) == &"", "an area Super keeps its area look")
	_check(SkillStaging.sky_worthy(load("res://data/supers/starfall.tres")), "Starfall gets the sky moment")
	_check(SkillStaging.sky_worthy(load("res://data/supers/arrow_eclipse.tres")), "Arrow Eclipse gets the sky moment")
	_check(not SkillStaging.sky_worthy(load("res://data/supers/angelic_descent.tres")), "a 1 bar Super does not")

	# Reach effects: every one is a known shape.
	for id in LOOKS.reach_shapes:
		_check(LOOKS.reach_shapes[id] in EffectLooks.REACH_SHAPES, "%s has a known reach shape" % id)
	_check(LOOKS.reach_shapes.size() == 7, "seven moves have a reach effect")

	# Archetypes from requirements.
	var a := ActionData.new()
	a.requires_intelligence = 30
	_check(SkillShapes.archetype_of(a) == &"wizard", "Intelligence is the Wizard's")
	a.requires_spirit = 20
	_check(SkillShapes.archetype_of(a) == &"scholar", "Intelligence and Spirit is the Scholar's")
	a = ActionData.new()
	a.requires_strength = 30
	a.requires_dexterity = 30
	_check(SkillShapes.archetype_of(a) == &"gladiator", "Strength and Dexterity is the Gladiator's")
	_check(SkillShapes.archetype_of(ActionData.new()) == &"", "no requirements, no stats: none")

	# The tables climb by rung; rungs 1 and 2 stage nothing.
	for table in [ImpactWeight.STRIKE_SCALE, ImpactWeight.STRIKE_WIDTH, ImpactWeight.STRIKE_LINGER,
			ImpactWeight.RUSH_GHOSTS, ImpactWeight.RUSH_GHOST_LIFE, ImpactWeight.CAST_RADIUS,
			ImpactWeight.CAST_ALPHA, ImpactWeight.AFTERMATH_SECONDS, ImpactWeight.SKY_WASH,
			ImpactWeight.SKY_PULL_PERCENT]:
		_check(table.size() == 5, "a table per rung")
		for k in range(1, table.size()):
			_check(float(table[k]) >= float(table[k - 1]), "the staging tables never drop by rung")
		_check(float(table[0]) == 0.0 and float(table[1]) == 0.0, "rungs 1 and 2 stage nothing")
	_check(ImpactWeight.strike_scale(5) > ImpactWeight.strike_scale(3) * 1.8, "a big Super's arc is far bigger than a Special's")
	_check(ImpactWeight.sky_wash(4) == 0.0 and ImpactWeight.sky_wash(5) > 0.0, "only rung 5 has a sky")
	_check(ImpactWeight.aftermath_seconds(5, true) == 0.0 and ImpactWeight.sky_wash(5, true) == 0.0
		and ImpactWeight.sky_pull_percent(5, true) == 0.0, "Reduced effects: no decal, wash or pull")
	_check(ImpactWeight.strike_scale(5) > 0.0, "Reduced effects keeps the shapes")

	# The view: aftermath decals stay under the scar cap; Starfall's beat starts the sky and pulls out.
	var cfg := "user://test_staging.cfg"
	ViewSettings.set_reduced_effects(false, cfg)
	var view := ArenaView.new()
	var sim := CombatSim.new(CONFIG)
	view.sim = sim
	view.play_sounds = false
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(50000, 0), 4)
	for k in 30:
		view._fx.add_aftermath(Vector2i(k * 20000, 0), &"blunt", 5, 0, k)
	_check(view._fx.scars.size() <= ImpactFx.MAX_SCARS, "aftermath keeps the scar cap")
	view._fx.scars.clear()
	view._fx.add_aftermath(Vector2i(0, 0), &"ice", 3, 0, 0)
	view._fx.add_aftermath(Vector2i(100, 0), &"ice", 4, 0, 1)
	_check(view._fx.scars.size() == 1 and int(view._fx.scars[0].rung) == 4, "a decal on a fresh one merges into it")
	var starfall: ActionData = load("res://data/supers/starfall.tres")
	var f := sim.fighters[0]
	f.action = starfall
	f.status = FighterState.Status.ACTION
	f.action_serial += 1
	view.on_step([] as Array[Dictionary])
	_check(view.super_beat_active(), "Starfall starts the beat")
	view.on_step([] as Array[Dictionary])
	_check(not view._stage.sky.is_empty(), "and the sky moment")
	for k in SkillStaging.SKY_IN + 2:
		view.on_step([] as Array[Dictionary])
	_check(view._stage.pull_factor() < 1.0, "the camera pulls out")
	view.on_step([_hit(starfall.id)] as Array[Dictionary])
	for k in SkillStaging.SKY_OUT + 1:
		view.on_step([] as Array[Dictionary])
	_check(view._stage.sky.is_empty() and view._stage.pull_factor() == 1.0, "and comes back once the first hit lands")
	view.free()
	ViewSettings.set_reduced_effects(true, cfg)
	view = ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	f.action_serial += 1
	view.on_step([] as Array[Dictionary])
	view.on_step([] as Array[Dictionary])
	_check(view._stage.sky.is_empty() and view._stage.pull_factor() == 1.0, "Reduced effects: no sky moment")
	view._fx.add_aftermath(Vector2i(0, 0), &"fire", 5, 0, 0)
	_check(view._fx.scars.is_empty(), "Reduced effects: no aftermath decal")
	view.free()
	ViewSettings.reduced_effects = -1
	DirAccess.remove_absolute(cfg)

	if _failures.is_empty():
		print("test_skill_staging: all checks passed")
		quit(0)
	else:
		for msg in _failures:
			printerr("FAIL: " + msg)
		quit(1)


func _hit(action: StringName) -> Dictionary:
	return {"type": "hit", "attacker": 0, "target": 1, "action": action, "poise": 4, "gauge": true,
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
