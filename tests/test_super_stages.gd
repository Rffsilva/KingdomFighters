extends SceneTree
## Headless tests for the Skill stages (SuperStages, the registry and dispatcher, and the stage classes in
## scripts/game/stages/; skill look pass 2026-11-12 requirement 7, stage every Skill 2026-11-12): the registry
## loads every group file, no Skill id is mapped twice, every look has a stage class whose LOOK is its name;
## the core five keep their named looks, follow-ups included; every size is a named constant; a run follows
## the Super through its chain and its after; a Special can be staged too; a staged Skill's hits burst smaller
## in its own colours; Reduced effects drops the decals and keeps the shapes; the caster of Nightfall
## Execution fades and comes back; the draw caps exist. View only. Run with:
##   godot --headless --path . --script res://tests/test_super_stages.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const Inventory := preload("res://tools/stage_inventory.gd")
const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")

## The lead flips this to false once every Super has a stage: then a Super without one fails the test.
const ALLOW_UNSTAGED := false

const FIVE := {&"time_warp": SuperStages.HOURGLASS, &"starfall": SuperStages.CONSTELLATION,
	&"eye_of_the_storm": SuperStages.TEMPEST, &"hunts_end": SuperStages.QUARRY,
	&"nightfall_execution": SuperStages.NEW_MOON}

var _failures: Array[String] = []


func _init() -> void:
	_registry()
	_core_five()
	_view()
	_special()
	_staged_hits()
	_reduced()
	_unstaged()
	_specials_staged()
	_sp_caps()
	if _failures.is_empty():
		print("test_super_stages: all checks passed")
		quit(0)
	else:
		for msg in _failures:
			printerr("FAIL: " + msg)
		quit(1)


# --- The registry ---

func _registry() -> void:
	_check(SuperStages.GROUPS.size() == SuperStages.GROUP_NAMES.size(), "every group file has a name")
	for g in SuperStages.GROUPS.size():
		var consts: Dictionary = (SuperStages.GROUPS[g] as Script).get_script_constant_map()
		_check(consts.has("STAGES") and consts.STAGES is Dictionary, "group %s gives STAGES" % SuperStages.GROUP_NAMES[g])
		_check(consts.has("SKILLS") and consts.SKILLS is Dictionary, "group %s gives SKILLS" % SuperStages.GROUP_NAMES[g])
	SuperStages.skill_looks()  # merges the groups
	for p in SuperStages.problems + _problems():
		_check(false, p)
	_check(SuperStages.skill_looks().size() >= LOOKS.super_stages.size(), "the registry holds the core Skills")
	# Every registered look has a class that is a SkillStage, makes an instance, and has its after and its cap.
	var view := ArenaView.new()
	for look in SuperStages.stage_scripts():
		var script: Script = SuperStages.stage_scripts()[look]
		_check(script.get_script_constant_map().get("LOOK", &"") == look, "%s declares its LOOK" % look)
		var st = script.new(view)
		_check(st is SkillStage, "%s is a SkillStage" % look)
		if st is SkillStage:
			_check(st.after_ticks() >= 0, "%s has an after" % look)
			_check(st.draw_cap() > 0, "%s has a draw cap" % look)
	for id in SuperStages.skill_looks():
		_check(SuperStages.stage_scripts().has(SuperStages.skill_looks()[id]), "%s's look has a stage" % id)
	view.free()
	_check(SkillStage.DRAW_CAP > 0 and SkillStage.CROWD_RUNS > 0 and SuperStages.MAX_RUNS > SkillStage.CROWD_RUNS,
		"the crowd caps are set")


## Duplicates across the groups and EffectLooks.super_stages, counted again here from the files themselves.
func _problems() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for id in LOOKS.super_stages:
		seen[StringName(id)] = "effects.tres"
	for g in SuperStages.GROUPS.size():
		var skills: Dictionary = (SuperStages.GROUPS[g] as Script).get_script_constant_map().get("SKILLS", {})
		for id in skills:
			if seen.has(StringName(id)):
				out.append("Skill %s is in %s and group %s" % [id, seen[StringName(id)], SuperStages.GROUP_NAMES[g]])
			seen[StringName(id)] = SuperStages.GROUP_NAMES[g]
	return out


# --- The core five ---

func _core_five() -> void:
	for id in FIVE:
		var a: ActionData = load("res://data/supers/%s.tres" % id)
		_check(a != null and a.is_gauge_move and a.super_cost >= 2, "%s is a big Super" % id)
		var chain := SuperStages.chain_of(a)
		_check(chain[0] == id, "%s starts its chain" % id)
		while a != null:
			_check(LOOKS.super_stage(a.id) == FIVE[id], "%s has the look %s" % [a.id, FIVE[id]])
			_check(SuperStages.owns(a), "%s is restaged" % a.id)
			_check(a.id in chain, "%s is in its run's chain" % a.id)
			a = a.next_action
	var heads := 0
	for id in LOOKS.super_stages:
		_check(LOOKS.super_stages[id] in SuperStages.LOOKS, "%s's look is one of the five" % id)
		if FIVE.has(id):
			heads += 1
	_check(heads == 5, "the five heads are listed")
	_check(LOOKS.super_stages.size() == 8, "five Supers and their three follow-ups in effects.tres, no other Skill")
	_check(not SuperStages.owns(load("res://data/supers/arrow_eclipse.tres")) \
		or SuperStages.look_of_id(&"arrow_eclipse") != &"", "a Super with no stage keeps the shared look")
	for look in SuperStages.LOOKS:
		var script: Script = SuperStages.stage_scripts().get(look)
		_check(script != null, "%s has its stage" % look)
		if script != null:
			var after := int(script.get_script_constant_map().get("AFTER_TICKS", 0))
			_check(after > SkillStage.AFTER_FADE, "%s has an after" % look)
	for size in [HourglassStage.CLOCK_SCALE, HourglassStage.HOURGLASS_HEIGHT, ConstellationStage.SKY_HEIGHT,
			ConstellationStage.STAR_RADIUS, ConstellationStage.GREAT_STAR_RADIUS, TempestStage.CLOUD_HEIGHT,
			TempestStage.WALL_STEP, TempestStage.REAP_BLADE, QuarryStage.RETICLE, QuarryStage.KNIFE_LENGTH,
			NewMoonStage.MOON_RADIUS, NewMoonStage.CUT_RADIUS]:
		_check(float(size) > 0.0, "a named size is set")
	_check(ConstellationStage.GREAT_STAR_RADIUS > ConstellationStage.STAR_RADIUS * 1.5, "the great star is the biggest")
	_check(NewMoonStage.CUT_RADIUS > 90.0, "the execution cut is bigger than a fighter")
	SkillStaging.off = true
	_check(not SuperStages.owns(load("res://data/supers/starfall.tres")), "SkillStaging.off turns it off")
	SkillStaging.off = false


# --- The view: a run starts with the Super, follows its chain, ends and lays its after ---

func _view() -> void:
	var cfg := "user://test_super_stages.cfg"
	ViewSettings.set_reduced_effects(false, cfg)
	var view := ArenaView.new()
	var sim := _sim(view)
	var f := sim.fighters[0]
	var hunts: ActionData = load("res://data/supers/hunts_end.tres")
	_enter(f, hunts)
	view.on_step([] as Array[Dictionary])
	_check(view._supers.runs.has(0) and view._supers.runs[0].look == SuperStages.QUARRY, "Hunt's End starts its run")
	_check(int(view._supers.runs[0].target) == 1, "and locks its prey")
	_check(int(view._supers.runs[0].rung) == ImpactWeight.rung(hunts), "the run carries the rung")
	_check(int(view._supers.runs[0].hits) >= 1, "and the hit count")
	_enter(f, hunts.next_action)
	view.on_step([_hit(hunts.next_action.id)] as Array[Dictionary])
	var run: Dictionary = view._supers.runs[0]
	_check(run.action == hunts.next_action and int(run.ended) < 0, "the volley carries the same run")
	_check(int(run.hit_tick) >= 0, "and notes the first hit")
	f.status = FighterState.Status.FREE
	f.action = null
	view.on_step([] as Array[Dictionary])
	_check(int(view._supers.runs[0].ended) >= 0, "the run ends with the chain and its after begins")
	for k in QuarryStage.AFTER_TICKS + 2:
		sim.tick += 1
		view.on_step([] as Array[Dictionary])
	_check(not view._supers.runs.has(0), "and is gone once its after has faded")
	# Nightfall Execution: the caster fades through its dash and comes back after the cut.
	var night: ActionData = load("res://data/supers/nightfall_execution.tres")
	_enter(f, night)
	f.action_tick = night.startup + 2
	view.on_step([] as Array[Dictionary])
	_check(view._supers.body_alpha(0, f) == NewMoonStage.VANISH_ALPHA, "the assassin vanishes into the night")
	view.on_step([_hit(night.id)] as Array[Dictionary])
	for k in NewMoonStage.REAPPEAR_TICKS + 1:
		sim.tick += 1
	_check(view._supers.body_alpha(0, f) == 1.0, "and comes back after the cut")
	_check(not view._supers.ghost(f).is_empty(), "its dash leaves afterimages")
	view.free()
	ViewSettings.reduced_effects = -1
	DirAccess.remove_absolute(cfg)


# --- A Special can be staged through the same registry (rung 3): nothing assumes a Super ---

func _special() -> void:
	var nova: ActionData = load("res://data/specials/arcane_nova.tres")
	_check(nova.is_special and not nova.is_gauge_move and ImpactWeight.rung(nova) == ImpactWeight.RUNG_SPECIAL,
		"Arcane Nova is a rung 3 Special")
	var had: bool = SuperStages.skill_looks().has(nova.id)
	if not had:
		SuperStages.skill_looks()[nova.id] = SuperStages.CONSTELLATION
	_check(SuperStages.owns(nova), "a Special with a look is staged")
	_check(SkillStaging.strike_shape(nova, LOOKS) == &"" or SuperStages.owns(nova), "and skips the shared shapes")
	var view := ArenaView.new()
	var sim := _sim(view)
	_enter(sim.fighters[0], nova)
	view.on_step([] as Array[Dictionary])
	_check(view._supers.runs.has(0) and int(view._supers.runs[0].rung) == ImpactWeight.RUNG_SPECIAL,
		"a Special's run starts at rung 3")
	view.free()
	if not had:
		SuperStages.skill_looks().erase(nova.id)
	_check(not SuperStages.owns(nova) or had, "and the test mapping is gone")


# --- A staged Skill's hits: the shared burst tones down and takes the Skill's colours ---

func _staged_hits() -> void:
	_check(ImpactFx.STAGED_BURST_SCALE > 0.0 and ImpactFx.STAGED_BURST_SCALE < 1.0, "a staged hit's burst is smaller")
	_check(ImpactFx.STAGED_CORE_ALPHA > 0.0 and ImpactFx.STAGED_CORE_ALPHA < 1.0, "and its white core quieter")
	_check(ImpactFx.STAGED_RING_SCALE > 0.0 and ImpactFx.STAGED_RING_SCALE <= 1.0, "and its rings no wider")
	_check(ImpactFx.STAGED_RELEASE_ALPHA > 0.0 and ImpactFx.STAGED_RELEASE_ALPHA < 1.0, "and its release quieter")
	var view := ArenaView.new()
	var sim := _sim(view)
	var f := sim.fighters[0]
	var star: ActionData = load("res://data/supers/starfall.tres")
	_enter(f, star)
	f.action_tick = star.startup + 2
	view.on_step([_hit(star.id)] as Array[Dictionary])
	var im: Dictionary = view._impacts[view._impacts.size() - 1] if not view._impacts.is_empty() else {}
	_check(im.get("staged", false), "a staged Super's hit is marked staged")
	_check(im.get("colors", []) == SkillShapes.colors_of(star, f.stats), "and takes the Skill's colours")
	var plain: ActionData = load("res://data/supers/arrow_eclipse.tres")
	if not SuperStages.owns(plain):
		_enter(f, plain)
		view.on_step([_hit(plain.id)] as Array[Dictionary])
		im = view._impacts[view._impacts.size() - 1]
		_check(not im.get("staged", false), "an unstaged Super's hit keeps the shared burst")
	view.free()


# --- Reduced effects: the stages see it (the after floor draws nothing, shapes stay) ---

func _reduced() -> void:
	var cfg := "user://test_super_stages.cfg"
	ViewSettings.set_reduced_effects(true, cfg)
	_check(ViewSettings.reduced_effects_on(), "Reduced effects is on")
	var view := ArenaView.new()
	view.sim = CombatSim.new(CONFIG)
	view.play_sounds = false
	_check(view._supers._reduced(), "the dispatcher sees Reduced effects")
	for look in SuperStages.stage_scripts():
		var st: SkillStage = view._supers.stage(look)
		_check(st.reduced(), "%s sees Reduced effects" % look)
	view.free()
	ViewSettings.reduced_effects = -1
	DirAccess.remove_absolute(cfg)


# --- Supers without a stage: a warning count until the lead flips ALLOW_UNSTAGED ---

func _unstaged() -> void:
	var rows: Array = Inventory.collect()
	var supers := 0
	var unstaged: Array[String] = []
	for r in rows:
		if r.kind != "super":
			continue
		supers += 1
		if r.stage == "none":
			unstaged.append(String(r.id))
	_check(supers > 0, "the inventory finds the Supers")
	print("WARNING: Supers without a stage: %d of %d" % [unstaged.size(), supers])
	if not ALLOW_UNSTAGED:
		for id in unstaged:
			_check(false, "Super %s has no stage" % id)


# --- Specials: every carryable one has a stage, and no Special stage is bigger than a Super's footprint ---

## The lead flips this to true to let a Special go without a stage (none does today).
const ALLOW_UNSTAGED_SPECIALS := false
## Constants of a stage that are ticks, rates or ids, not counts of pieces, so the cap check skips them.
const NOT_A_COUNT := ["TICK", "LIFE", "EVERY", "RUNG", "SEED", "FALL", "HOLD", "RUN_", "LOOK", "AFTER"]


func _specials_staged() -> void:
	var specials := 0
	var unstaged: Array[String] = []
	for r in Inventory.collect():
		if r.kind != "special":
			continue
		specials += 1
		if r.stage == "none":
			unstaged.append(String(r.id))
	_check(specials > 0, "the inventory finds the Specials")
	print("WARNING: Specials without a stage: %d of %d" % [unstaged.size(), specials])
	if not ALLOW_UNSTAGED_SPECIALS:
		for id in unstaged:
			_check(false, "Special %s has no stage" % id)


## A `_sp_` stage's draw cap never exceeds the default (a Super's) cap, and no piece-count constant of it
## (PIECES, FLAMES, ...) is above its own cap.
func _sp_caps() -> void:
	var view := ArenaView.new()
	var seen := 0
	for look in SuperStages.stage_scripts():
		if not String(look).contains("_sp_"):
			continue
		seen += 1
		var script: Script = SuperStages.stage_scripts()[look]
		var st = script.new(view)
		var cap: int = st.draw_cap()
		_check(cap > 0 and cap <= SkillStage.DRAW_CAP, "%s's cap %d is within a Super's %d" % [look, cap, SkillStage.DRAW_CAP])
		var consts: Dictionary = script.get_script_constant_map()
		for name in consts:
			var skip := false
			for bad in NOT_A_COUNT:
				if String(name).contains(bad):
					skip = true
			if not skip and typeof(consts[name]) == TYPE_INT:
				_check(int(consts[name]) <= cap, "%s: %s = %d is above the cap %d" % [look, name, consts[name], cap])
	_check(seen > 0, "the Special stages are found")
	view.free()


# --- Helpers ---

func _sim(view: ArenaView) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	view.sim = sim
	view.play_sounds = false
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(200, 0), 4)
	sim.fighters[1].stats.team = 1
	return sim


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
