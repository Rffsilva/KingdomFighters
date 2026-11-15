class_name SuperStages
extends RefCounted
## The registry and dispatcher of Skill stages (stage every Skill, 2026-11-12, project files
## specs/skill-stages-all.md; the five restaged Supers of the skill look pass V6 are its first stages): a
## staged Skill draws its whole look, a before (the gather through its startup), a peak (its active frames)
## and an after (what is left once it is done), through a stage class in scripts/game/stages/ (SkillStage),
## in place of the shared cast mark, strike shape, area shape and aftermath. Supers and Specials alike: nothing
## here assumes a Super.
##
## Registry: the group files in GROUPS (stages/group_<name>.gd, one per archetype group, each edited by one
## agent only) each give STAGES (look -> stage file) and SKILLS (Skill id -> look); the core five's ids stay in
## EffectLooks.super_stages (art/style/effects.tres). They are merged once, on first use; nothing else needs
## an edit to add a stage. See scripts/game/stages/README.md.
##
## Dispatcher: one run per fighter while its staged Skill (or a follow-up of its chain) runs and through the
## stage's after; each hook of the view calls the run's stage. View only: the sim, hitboxes, damage and frame
## data never read this; everything follows sim ticks. While a boss telegraphs, it yields like SkillStaging
## (SkillStaging.yield_share, folded into each hook's alpha). Reduced effects: no after floor (decals).

const ArenaView := preload("res://scripts/game/arena_view.gd")

## The group files, merged in this order. Add a stage to a group file, never here.
const GROUPS := [
	preload("res://scripts/game/stages/group_core.gd"),
	preload("res://scripts/game/stages/group_might.gd"),
	preload("res://scripts/game/stages/group_arcane.gd"),
	preload("res://scripts/game/stages/group_hunt.gd"),
	preload("res://scripts/game/stages/group_faith.gd"),
	preload("res://scripts/game/stages/group_wild.gd"),
]
## Group names, in GROUPS' order (the inventory and the tests read them).
const GROUP_NAMES := [&"core", &"might", &"arcane", &"hunt", &"faith", &"wild"]

## The core five's looks, kept for the tests and the docs.
const HOURGLASS := &"hourglass"
const CONSTELLATION := &"constellation"
const TEMPEST := &"tempest"
const QUARRY := &"quarry"
const NEW_MOON := &"new_moon"
const LOOKS := [HOURGLASS, CONSTELLATION, TEMPEST, QUARRY, NEW_MOON]

## At most this many runs at once (one per fighter): a horde of staged casters past it falls back to its
## true reach ring only. Past SkillStage.CROWD_RUNS the stages halve their decorative counts.
const MAX_RUNS := 8

## Before switch for shots: nothing restaged (SkillStaging.off also turns it off).
static var off := false

## The merged registry: look -> stage Script, Skill id -> look, and what went wrong merging it (the tests
## read `problems`: a Skill id in two places, a look with no stage, a stage whose LOOK is not its key).
static var _stage_scripts := {}
static var _skill_looks := {}
static var problems: Array[String] = []
static var _built := false

var v: ArenaView
## One instance of each look's stage for this view.
var _stages := {}
## Per fighter: its run (see SkillStage for the keys).
var runs := {}
## This frame's standing parts (collect_standing) and the run whose `standing` is being called.
var _stands: Array[Dictionary] = []
var _stand_owner := -1


func _init(view: ArenaView) -> void:
	v = view


func clear() -> void:
	runs.clear()


# --- The registry ---

static func _build() -> void:
	if _built:
		return
	_built = true
	var looks: EffectLooks = ArenaView.LOOKS
	for id in looks.super_stages:
		_skill_looks[StringName(id)] = StringName(looks.super_stages[id])
	for g in GROUPS.size():
		var consts: Dictionary = (GROUPS[g] as Script).get_script_constant_map()
		var stages: Dictionary = consts.get("STAGES", {})
		for look in stages:
			var script: Script = stages[look]
			if _stage_scripts.has(StringName(look)):
				problems.append("look %s is registered twice (group %s)" % [look, GROUP_NAMES[g]])
			if StringName(script.get_script_constant_map().get("LOOK", &"")) != StringName(look):
				problems.append("stage %s does not declare LOOK := &\"%s\"" % [script.resource_path, look])
			_stage_scripts[StringName(look)] = script
		var skills: Dictionary = consts.get("SKILLS", {})
		for id in skills:
			if _skill_looks.has(StringName(id)):
				problems.append("Skill %s is mapped twice (again in group %s)" % [id, GROUP_NAMES[g]])
			_skill_looks[StringName(id)] = StringName(skills[id])
	for id in _skill_looks:
		if not _stage_scripts.has(_skill_looks[id]):
			problems.append("Skill %s has the look %s, which no stage registers" % [id, _skill_looks[id]])


## Every Skill id with a stage -> its look.
static func skill_looks() -> Dictionary:
	_build()
	return _skill_looks


## Every registered look -> its stage Script.
static func stage_scripts() -> Dictionary:
	_build()
	return _stage_scripts


## The look of a Skill id (&"" for none), whatever its group.
static func look_of_id(id: StringName) -> StringName:
	_build()
	return _skill_looks.get(id, &"")


static func look_of(a: ActionData) -> StringName:
	return look_of_id(a.id) if a != null else &""


## Whether a Skill (or one of its follow-ups) is staged, so the shared shapes leave it alone.
static func owns(a: ActionData) -> bool:
	return not off and not SkillStaging.off and a != null and _stage_scripts_has(look_of(a))


## Whether a hit's action id is staged (ImpactFx tones its burst down).
static func owns_id(id: StringName) -> bool:
	return not off and not SkillStaging.off and _stage_scripts_has(look_of_id(id))


static func _stage_scripts_has(look: StringName) -> bool:
	return look != &"" and stage_scripts().has(look)


## This view's stage for a look (made on first use), or null.
func stage(look: StringName) -> SkillStage:
	if not _stages.has(look):
		var script: Script = stage_scripts().get(look)
		_stages[look] = script.new(v) if script != null else null
	return _stages[look]


# --- Each sim step ---

func step(sim: CombatSim, events: Array[Dictionary]) -> void:
	if off or SkillStaging.off:
		runs.clear()
		return
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var look := look_of(f.action) if f.status == FighterState.Status.ACTION else &""
		var st := stage(look) if look != &"" else null
		var run: Dictionary = runs.get(i, {})
		if st != null:
			var fresh: bool = run.is_empty() or int(run.ended) >= 0 or run.look != look \
				or not (f.action.id in run.chain) \
				or (f.action.id == run.chain[0] and int(run.head_serial) != f.action_serial)
			if fresh and not runs.has(i) and runs.size() >= MAX_RUNS:
				continue
			if fresh:
				run = _start(sim, i, f, look, st)
				runs[i] = run
			if run.action != f.action:
				run.part_start = sim.tick - f.action_tick - int(run.start)
			run.action = f.action
			run.at = f.action_tick
			run.pos = f.pos
			run.facing = f.facing
			if f.action.area_radius > 0:
				run.reach = float(sim.area_radius_of(f))
			if run.hit_action != f.action:
				run.hit = HitShape.of(sim, f)
				run.hit_action = f.action
		elif not run.is_empty() and int(run.ended) < 0:
			run.ended = sim.tick
		if not run.is_empty():
			_follow_shot(sim, i, run)
		if not run.is_empty() and int(run.ended) < 0:
			for e in events:
				if e.get("type", "") == "hit" and int(e.get("attacker", -1)) == i and int(run.hit_tick) < 0:
					run.hit_tick = sim.tick
					var t := int(e.get("target", -1))
					run.hit_pos = sim.fighters[t].pos if t >= 0 and t < sim.fighters.size() else f.pos
	for i in runs.keys():
		var run: Dictionary = runs[i]
		if int(run.ended) >= 0 and sim.tick - int(run.ended) > stage(run.look).after_ticks():
			runs.erase(i)
	var crowded := runs.size() > SkillStage.CROWD_RUNS
	for look in _stages:
		if _stages[look] != null:
			_stages[look].crowded = crowded


## The ids of an action's chain from it on (itself and its follow-ups): a run carries on through them.
static func chain_of(a: ActionData) -> Array:
	var out := []
	while a != null and not (a.id in out):
		out.append(a.id)
		a = a.next_action
	return out


func _start(sim: CombatSim, i: int, f: FighterState, look: StringName, st: SkillStage) -> Dictionary:
	var a := f.action
	var reach := float(sim.area_radius_of(f)) if a.area_radius > 0 else 0.0
	var run := {"look": look, "fighter": i, "chain": chain_of(a), "head_serial": f.action_serial, "start": sim.tick - f.action_tick,
		"origin": f.pos, "pos": f.pos, "facing": f.facing, "colors": SkillShapes.colors_of(a, f.stats),
		"archetype": SkillShapes.archetype_of(a, f.stats), "element": ArenaView.LOOKS.element(a.id),
		"rung": ImpactWeight.rung(a), "hits": hits_of(a), "seed": f.action_serial % 997, "reach": reach,
		"action": a, "at": f.action_tick, "ended": -1, "target": -1, "target_pos": f.pos,
		"hit_tick": -1, "hit_pos": f.pos, "part_start": 0,
		"hit": HitShape.of(sim, f), "hit_action": a, "shot_pos": f.pos, "shot_live": false, "shot_seen": false}
	st.start(run, sim, i, f)
	return run


## Keeps where the run's projectile is (the first one fighter i owns that an action of the chain fired):
## `shot_pos`, `shot_live` while it flies or lies, `shot_seen` once there was one. A stage draws its missile,
## zone or burst there (SkillStage.hit_center), so the picture is where the sim hits.
func _follow_shot(sim: CombatSim, i: int, run: Dictionary) -> void:
	run.shot_live = false
	for p in sim.projectiles:
		if p.owner == i and p.action != null and p.action.id in run.chain:
			run.shot_pos = p.pos
			run.shot_live = true
			run.shot_seen = true
			return


## How many hits an action lands on one target at most: one, or one per rehit over its active frames.
static func hits_of(a: ActionData) -> int:
	if a == null:
		return 1
	if a.rehit_interval > 0:
		return maxi(1, (a.active + a.rehit_interval - 1) / a.rehit_interval)
	return 1


# --- Hooks the view and the painter read ---

## How much of a fighter's body shows (a stage may hide its caster).
func body_alpha(i: int, f: FighterState) -> float:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or int(run.ended) >= 0 or f.action == null:
		return 1.0
	return stage(run.look).body_alpha(run, f)


## The afterimages a staged Skill leaves while it moves ({} for none), for CharacterPainter.rush_ghost.
func ghost(f: FighterState) -> Dictionary:
	var a := f.action
	var look := look_of(a)
	if look == &"" or a.move_frames <= 0:
		return {}
	var k := f.action_tick - a.move_start
	if k < 0 or k >= a.move_frames:
		return {}
	var st := stage(look)
	return st.ghost(f, SkillShapes.colors_of(a, f.stats)) if st != null else {}


# --- Drawing ---

## A run's opacity: the telegraph yield, and the fade at the end of its after.
func _alpha(run: Dictionary) -> float:
	var a := v._stage.yield_share
	if int(run.ended) >= 0:
		var left := stage(run.look).after_ticks() - (v.sim.tick - int(run.ended))
		a *= clampf(float(left) / SkillStage.AFTER_FADE, 0.0, 1.0)
	return a


func _reduced() -> bool:
	return ViewSettings.reduced_effects_on()


## Under the fighter (drawn just before its body, so over the Super beat's dim): a running look's floor.
func draw_under(i: int, f: FighterState, feet: Vector2) -> void:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or int(run.ended) >= 0:
		return
	stage(run.look).draw_under(run, f, feet, _alpha(run))


## Over the fighter: the pieces in front of a running look's body.
func draw_over(i: int, f: FighterState, feet: Vector2) -> void:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or int(run.ended) >= 0:
		return
	stage(run.look).draw_over(run, f, feet, _alpha(run))


## The floor pieces left after a look is over (decals), under every fighter. None with Reduced effects.
func draw_after_floor() -> void:
	if _reduced():
		return
	for i in runs:
		var run: Dictionary = runs[i]
		if int(run.ended) < 0:
			continue
		stage(run.look).draw_after_floor(run, _alpha(run))


## Under every fighter (with the floor, before any body): the floor marks of every running look away from its
## caster (SkillStage.draw_floor).
func draw_floor() -> void:
	for i in runs:
		var run: Dictionary = runs[i]
		if int(run.ended) < 0:
			stage(run.look).draw_floor(run, _alpha(run))


## Collects every look's standing parts (SkillStage.standing / stand) for this frame, as entries the view sorts
## with its fighters and props: {y (sim units, the foot's depth), draw (Callable taking the canvas), owner (the
## caster's index)}. Cheap: one callable a standing part, nothing when no run is on.
func collect_standing() -> Array[Dictionary]:
	_stands = []
	for i in runs:
		var run: Dictionary = runs[i]
		_stand_owner = int(i)
		stage(run.look).standing(run, _alpha(run))
	_stand_owner = -1
	return _stands


## Queues one standing part (SkillStage.stand): its foot's screen y becomes a sim depth.
func queue_stand(foot: Vector2, drawer: Callable) -> void:
	var y := int((foot.y + v.camera.y - ArenaView.ARENA_CENTER.y) / ArenaView.Y_SCALE * CombatSim.UNITS_PER_PX)
	_stands.append({"y": y, "draw": func(_canvas): drawer.call(), "owner": _stand_owner})


## Whether the shared look of a projectile (or a burst or sky strike of its action) is hidden because a stage
## draws it (SkillStage.keep_projectiles). Drawing only: the projectile, its hitbox and its telegraph timing
## are the sim's.
func hides_projectile(a: ActionData) -> bool:
	return a != null and hides_id(a.id)


## hides_projectile by an action id (events carry ids).
func hides_id(id: StringName) -> bool:
	if not owns_id(id):
		return false
	var st := stage(look_of_id(id))
	return st != null and not st.keep_projectiles()


## Over everything (after the projectiles): the sky pieces of every look, running or fading.
func draw_air() -> void:
	for i in runs:
		var run: Dictionary = runs[i]
		stage(run.look).draw_air(run, _alpha(run))
