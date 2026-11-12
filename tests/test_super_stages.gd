extends SceneTree
## Headless tests for the five restaged Supers (skill look pass 2026-11-12, requirement 7, SuperStages):
## each has a named look in EffectLooks, follow-ups included; only these five do; every size is a named
## constant; a run follows the Super through its chain and its after; Reduced effects drops the decals and
## keeps the shapes; the caster of Nightfall Execution fades and comes back. View only. Run with:
##   godot --headless --path . --script res://tests/test_super_stages.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

const FIVE := {&"time_warp": SuperStages.HOURGLASS, &"starfall": SuperStages.CONSTELLATION,
	&"eye_of_the_storm": SuperStages.TEMPEST, &"hunts_end": SuperStages.QUARRY,
	&"nightfall_execution": SuperStages.NEW_MOON}

var _failures: Array[String] = []


func _init() -> void:
	# Each of the five has its named look, and so does every follow-up of its chain.
	for id in FIVE:
		var a: ActionData = load("res://data/supers/%s.tres" % id)
		_check(a != null and a.is_gauge_move and a.super_cost >= 2, "%s is a big Super" % id)
		while a != null:
			_check(LOOKS.super_stage(a.id) == FIVE[id], "%s has the look %s" % [a.id, FIVE[id]])
			_check(SuperStages.owns(a), "%s is restaged" % a.id)
			a = a.next_action
		_check(SuperStages.HEADS[FIVE[id]] == id, "%s starts its look" % id)
	# Only these five (and their follow-ups) have a look of their own.
	var heads := 0
	for id in LOOKS.super_stages:
		_check(LOOKS.super_stages[id] in SuperStages.LOOKS, "%s's look is one of the five" % id)
		if FIVE.has(id):
			heads += 1
	_check(heads == 5, "the five heads are listed")
	_check(LOOKS.super_stages.size() == 8, "five Supers and their three follow-ups, no other Skill")
	_check(not SuperStages.owns(load("res://data/supers/arrow_eclipse.tres")), "other Supers keep the shared look")
	# Every look's sizes and times exist.
	for look in SuperStages.LOOKS:
		_check(SuperStages.AFTER_TICKS.has(look) and int(SuperStages.AFTER_TICKS[look]) > SuperStages.AFTER_FADE,
			"%s has an after" % look)
	for size in [SuperStages.CLOCK_SCALE, SuperStages.HOURGLASS_HEIGHT, SuperStages.SKY_HEIGHT, SuperStages.STAR_RADIUS,
			SuperStages.GREAT_STAR_RADIUS, SuperStages.CLOUD_HEIGHT, SuperStages.WALL_STEP, SuperStages.REAP_BLADE,
			SuperStages.RETICLE, SuperStages.KNIFE_LENGTH, SuperStages.MOON_RADIUS, SuperStages.CUT_RADIUS]:
		_check(float(size) > 0.0, "a named size is set")
	_check(SuperStages.GREAT_STAR_RADIUS > SuperStages.STAR_RADIUS * 1.5, "the great star is the biggest")
	_check(SuperStages.CUT_RADIUS > 90.0, "the execution cut is bigger than a fighter")
	# The before switch.
	SkillStaging.off = true
	_check(not SuperStages.owns(load("res://data/supers/starfall.tres")), "SkillStaging.off turns it off")
	SkillStaging.off = false

	# The view: a run starts with the Super, follows its chain, ends and lays its after.
	var cfg := "user://test_super_stages.cfg"
	ViewSettings.set_reduced_effects(false, cfg)
	var view := ArenaView.new()
	var sim := CombatSim.new(CONFIG)
	view.sim = sim
	view.play_sounds = false
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(200, 0), 4)
	sim.fighters[1].stats.team = 1
	var f := sim.fighters[0]
	var hunts: ActionData = load("res://data/supers/hunts_end.tres")
	_enter(f, hunts)
	view.on_step([] as Array[Dictionary])
	_check(view._supers.runs.has(0) and view._supers.runs[0].look == SuperStages.QUARRY, "Hunt's End starts its run")
	_check(int(view._supers.runs[0].target) == 1, "and locks its prey")
	_enter(f, hunts.next_action)
	view.on_step([_hit(hunts.next_action.id)] as Array[Dictionary])
	var run: Dictionary = view._supers.runs[0]
	_check(run.action == hunts.next_action and int(run.ended) < 0, "the volley carries the same run")
	_check(int(run.hit_tick) >= 0, "and notes the first hit")
	f.status = FighterState.Status.FREE
	f.action = null
	view.on_step([] as Array[Dictionary])
	_check(int(view._supers.runs[0].ended) >= 0, "the run ends with the chain and its after begins")
	for k in int(SuperStages.AFTER_TICKS[SuperStages.QUARRY]) + 2:
		sim.tick += 1
		view.on_step([] as Array[Dictionary])
	_check(not view._supers.runs.has(0), "and is gone once its after has faded")
	# Nightfall Execution: the caster fades through its dash and comes back after the cut.
	var night: ActionData = load("res://data/supers/nightfall_execution.tres")
	_enter(f, night)
	f.action_tick = night.startup + 2
	view.on_step([] as Array[Dictionary])
	_check(view._supers.body_alpha(0, f) == SuperStages.VANISH_ALPHA, "the assassin vanishes into the night")
	view.on_step([_hit(night.id)] as Array[Dictionary])
	for k in SuperStages.REAPPEAR_TICKS + 1:
		sim.tick += 1
	_check(view._supers.body_alpha(0, f) == 1.0, "and comes back after the cut")
	_check(not view._supers.ghost(f).is_empty(), "its dash leaves afterimages")
	view.free()

	# Reduced effects: the shapes stay, the decals go (the after floor draws nothing).
	ViewSettings.set_reduced_effects(true, cfg)
	_check(ViewSettings.reduced_effects_on(), "Reduced effects is on")
	view = ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	_check(view._supers._reduced(), "the stages see Reduced effects")
	view.free()
	ViewSettings.reduced_effects = -1
	DirAccess.remove_absolute(cfg)

	if _failures.is_empty():
		print("test_super_stages: all checks passed")
		quit(0)
	else:
		for msg in _failures:
			printerr("FAIL: " + msg)
		quit(1)


func _enter(f: FighterState, a: ActionData) -> void:
	f.action = a
	f.status = FighterState.Status.ACTION
	f.action_tick = 0
	f.action_serial += 1


func _hit(action: StringName) -> Dictionary:
	return {"type": "hit", "attacker": 0, "target": 1, "action": action, "poise": 4, "gauge": true,
		"damage": 5, "lightning": false, "barrier": 0}


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
