extends SceneTree
## Headless checks for the impact ladder in motion (impact pass 2026-11-11, CharacterPainter and the
## rig's rung_*, gather_* and victim_* tables): the tables climb with the rung and rung 2 is the plain
## look; the attacker holds its strike pose through the hit freeze and drives on into the target; a
## Super gathers in its SF; a bigger blow knocks its victim further; the painter never writes the sim.
## Run with:
##   godot --headless --path . --script res://tests/test_impact_motion.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const FEET := Vector2(100, 150)

var _failures: Array[String] = []


func _init() -> void:
	_tables()
	_freeze_hold()
	_gather()
	_victim()
	_casts()
	_long_active()
	if _failures.is_empty():
		print("test_impact_motion: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: ", f)
		quit(1)


## Each table has one entry per rung, never shrinks as the rung climbs, and the multipliers are 1 at
## rung 2 (the look from before the pass).
func _tables() -> void:
	var multipliers := {"rung_twist": RIG.rung_twist, "rung_dip": RIG.rung_dip, "rung_lean": RIG.rung_lean,
		"rung_step": RIG.rung_step, "victim_knock": RIG.victim_knock, "victim_knock_max": RIG.victim_knock_max,
		"victim_lean": RIG.victim_lean, "victim_head": RIG.victim_head, "victim_squash": RIG.victim_squash,
		"victim_settle": RIG.victim_settle}
	var others := {"rung_head_lead": RIG.rung_head_lead, "rung_overshoot": RIG.rung_overshoot,
		"rung_hold": RIG.rung_hold, "rung_freeze_push": RIG.rung_freeze_push, "rung_off_throw": RIG.rung_off_throw,
		"gather_crouch": RIG.gather_crouch, "gather_rise": RIG.gather_rise, "victim_fold": RIG.victim_fold}
	for tables in [multipliers, others]:
		for name in tables:
			var t: Array = tables[name]
			_check(t.size() == ImpactWeight.MAX_RUNG, "%s has one entry per rung" % name)
			for i in range(1, t.size()):
				_check(float(t[i]) >= float(t[i - 1]), "%s climbs with the rung (%d)" % [name, i + 1])
	for name in multipliers:
		_check(is_equal_approx(float(multipliers[name][1]), 1.0), "%s is 1 at rung 2" % name)
	for i in RIG.rung_hold.size():
		_check(RIG.rung_hold[i] >= 0.0 and RIG.rung_hold[i] < 0.5, "a hold leaves most of RF for the return")
	_check(RIG.rung_overshoot[0] == 0.0 and RIG.rung_hold[0] == 0.0, "a Combo hit returns straight to guard")
	_check(RIG.victim_settle[-1] * RIG.hit_knock_damping < 0.9, "the knock always settles")
	_check(RIG.head_reach_max > 0.0 and RIG.head_reach_max <= 10.0, "the head stays on the neck")
	_check(RIG.gather_part.size() == ImpactWeight.MAX_RUNG, "gather_part has one entry per rung")


## A sim with `stats` against a dummy `gap` units away, both eased by `painter` every tick.
func _duel(stats: FighterStats, gap := 60) -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i(-gap, 0), 0)
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = 0
	sim.add_fighter(d, Vector2i(gap, 0), 4)
	return sim


func _player(preset: String) -> FighterStats:
	var p: FighterStats = load("res://data/presets/%s.tres" % preset)
	var s: FighterStats = PLAYER.duplicate()
	for key in ["weapon", "helm", "gloves", "chest", "pants", "specials", "supers", "strength",
			"intelligence", "dexterity", "spirit", "speed", "carry_weight", "vitality", "level"]:
		s.set(key, p.get(key))
	s.infinite_specials = true
	s.infinite_dodges = true
	s.infinite_super = true
	return s


func _step(sim: CombatSim, painter: CharacterPainter, input: SimInput = null, rung_override := 0) -> void:
	var inputs: Array[SimInput] = [input if input else SimInput.new(), SimInput.new()]
	sim.step(inputs)
	painter.step_holds()
	for e in sim.events:
		if e.get("type", "") == "hit" and e.has("target"):
			painter.note_hit(sim.fighters[e.target], rung_override if rung_override > 0 else ImpactWeight.rung_of_event(sim, e))
			# The view holds the hit pose for the event's frames (the sim does not freeze).
			painter.note_hold(sim.fighters[e.target], int(e.get("hitstop", 0)))
			painter.note_hold(sim.fighters[e.attacker], int(e.get("hitstop", 0)))
	for f in sim.fighters:
		painter.simulate(f, FEET, 0.8, 0, sim.tick)


## The war hammer's heavy (a rung 2 ender) lands: through the freeze the arms and the head stay still and
## the body only drives on, never back.
func _freeze_hold() -> void:
	var painter := CharacterPainter.new(RIG)
	var sim := _duel(_player("barbarian_war_hammer"))
	for t in 20:
		_step(sim, painter)
	var f := sim.fighters[0]
	sim._enter_action(f, sim.weapon_of(f).heavy_attack)
	var frozen := 0
	var poses: Dictionary = {}
	var head := Vector2.ZERO
	var step := -1.0
	var start_tick := -1
	for t in 80:
		_step(sim, painter)
		if f.status != FighterState.Status.ACTION:
			break
		if painter.hold_of(f) > 0:
			var posed := painter._posed(f, FEET, 0.8, 0, sim.tick)
			var st: Dictionary = painter._anim_state[f.get_instance_id()]
			var along := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
			var now_step: float = (posed.feet - FEET).dot(Vector2(along.x, along.y * 0.5).normalized())
			if frozen == 0:
				poses = (st.poses as Dictionary).duplicate()
				head = st.head
				start_tick = f.action_tick
			else:
				for side in poses:
					_check((st.poses[side] as Vector3).is_equal_approx(poses[side]), "the arms hold through the freeze")
				_check((st.head as Vector2).is_equal_approx(head), "the head holds through the freeze")
				_check(now_step >= step - 0.001, "the body drives on into the target through the freeze")
			step = now_step
			frozen += 1
	_check(frozen >= 4, "the heavy lands and freezes (%d frozen ticks)" % frozen)


## A Super's SF crouches deeper than a Special's.
func _gather() -> void:
	var painter := CharacterPainter.new(RIG)
	var deepest := {}
	for button in ["special_1", "super_move"]:
		var sim := _duel(_player("barbarian_war_hammer"), 400)
		for t in 20:
			_step(sim, painter)
		var f := sim.fighters[0]
		var input := SimInput.new()
		input.set(button, true)
		_step(sim, painter, input)
		var low := 0.0
		var gathered := 0.0
		for t in 40:
			if f.status != FighterState.Status.ACTION or f.phase() != FighterState.Phase.STARTUP:
				break
			low = maxf(low, float(painter._anim_state[f.get_instance_id()].get("dip", 0.0)))
			gathered = maxf(gathered, painter._gather_of(f, painter._rung_now(f)))
			_step(sim, painter)
		deepest[button] = [low, gathered]
	_check(float(deepest.super_move[1]) > 0.9, "a Super gathers fully in its SF")
	_check(float(deepest.special_1[1]) == 0.0, "a Special does not gather")
	_check(float(deepest.super_move[0]) > float(deepest.special_1[0]), "a Super crouches deeper than a Special (%.1f, %.1f)"
		% [deepest.super_move[0], deepest.special_1[0]])


## The same blow told as rung 1 and as rung 5: the rung 5 one knocks the victim further.
func _victim() -> void:
	var peaks := {}
	for r in [1, 5]:
		var painter := CharacterPainter.new(RIG)
		var sim := _duel(_player("barbarian_war_hammer"))
		for t in 20:
			_step(sim, painter)
		var f := sim.fighters[0]
		sim._enter_action(f, sim.weapon_of(f).heavy_attack)
		var target := sim.fighters[1]
		var hit := false
		var peak := 0.0
		for t in 70:
			_step(sim, painter, null, r)
			hit = hit or target.poise_milli > 0 or target.status == FighterState.Status.HITSTUN
			peak = maxf(peak, (painter._anim_state[target.get_instance_id()].get("knock", Vector2.ZERO) as Vector2).length())
		_check(hit, "the heavy hits the dummy")
		peaks[r] = peak
	_check(float(peaks[5]) > float(peaks[1]) * 1.5, "a rung 5 blow knocks further than a rung 1 one (%.1f, %.1f)" % [peaks[5], peaks[1]])


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Starfall (a staff's area cast, rung 5): the caster barely steps and its chest never turns a facing away.
func _casts() -> void:
	var painter := CharacterPainter.new(RIG)
	var sim := _duel(_player("wizard_staff"))
	for t in 20:
		_step(sim, painter)
	var f := sim.fighters[0]
	var starfall: ActionData = load("res://data/supers/starfall.tres")
	sim._enter_action(f, starfall)
	_check(painter._is_cast(f, painter._rung_now(f)), "Starfall is a cast")
	var most_step := 0.0
	var most_twist := 0.0
	for t in 120:
		_step(sim, painter)
		if f.status != FighterState.Status.ACTION:
			break
		var posed := painter._posed(f, FEET, 0.8, 0, sim.tick)
		most_step = maxf(most_step, absf(_along_of(f, posed.feet)))
		most_twist = maxf(most_twist, absf(float(painter._anim_state[f.get_instance_id()].get("twist", 0.0))))
	_check(most_step <= RIG.attack_step * RIG.rung_step[-1] * RIG.cast_step + RIG.rung_freeze_push[-1] * RIG.cast_step + 0.5,
		"a caster plants (stepped %.1f px)" % most_step)
	_check(most_twist < 0.39, "a caster's chest stays toward the target (twist %.2f rad)" % most_twist)
	var cataclysm: ActionData = load("res://data/supers/cataclysm.tres")
	var g := _duel(_player("barbarian_greatmaul")).fighters[0]
	g.status = FighterState.Status.ACTION
	g.action = cataclysm
	_check(not painter._is_cast(g, 5), "a Melee area slam is no cast")


## Cataclysm (30 AF): the step out comes back toward the shadow through the long AF.
func _long_active() -> void:
	var painter := CharacterPainter.new(RIG)
	var sim := _duel(_player("barbarian_greatmaul"), 400)
	for t in 20:
		_step(sim, painter)
	var f := sim.fighters[0]
	var cataclysm: ActionData = load("res://data/supers/cataclysm.tres")
	sim._enter_action(f, cataclysm)
	var peak := 0.0
	var last := 0.0
	for t in 120:
		_step(sim, painter)
		if f.status != FighterState.Status.ACTION or f.phase() == FighterState.Phase.RECOVERY:
			break
		if f.phase() == FighterState.Phase.ACTIVE:
			last = _along_of(f, painter._posed(f, FEET, 0.8, 0, sim.tick).feet)
			peak = maxf(peak, last)
	_check(peak > 0.0, "Cataclysm steps out")
	_check(last <= peak * (RIG.active_step_rest + 0.2), "the step comes back through a long AF (%.1f of %.1f px)" % [last, peak])


## How far `feet` stand off FEET along `f`'s facing (the step; the gather's lift is straight up).
func _along_of(f: FighterState, feet: Vector2) -> float:
	var along := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	return (feet - FEET).dot(Vector2(along.x, along.y * 0.5).normalized())
