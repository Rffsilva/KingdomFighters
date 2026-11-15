class_name QuarryStage
extends SkillStage
## Hunt's End, its volley and finisher: a reticle locks onto the prey; the hunter flies as an arrow; knives
## stick in a ring round the prey, one pair a rehit; a great blade is thrown through it and the ring bursts; the
## knives lie on the floor.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"quarry"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 120
## A mark is at most the hit's radius plus this many px, and the great blade flies this far past the prey.
const MARK_SLACK := 10.0
## The prey is locked within this many px; the reticle's size, how much wider it starts, ticks to lock.
const QUARRY_LOCK_PX := 360
const RETICLE := 60.0
## The killing ground round the prey through the volley and the finisher: radius and chevrons.
const GROUND_RING := 110.0
const GROUND_CHEVRONS := 10
const RETICLE_WIDE := 1.3
const LOCK_TICKS := 9
## Knives in the ring (two a rehit at most), how far they fly in from and stick at, their length.
const KNIVES_MAX := 12
const KNIFE_FROM := 160.0
const KNIFE_STUCK := 58.0
const KNIFE_LENGTH := 44.0
const KNIFE_FLY := 4
## The great thrown blade: times a knife, how far past the prey it flies, ticks it flies.
const GREAT_BLADE := 3.0
## Perspective pass (2026-11-12): the reticle lies on the floor round the prey's feet (a target mark, never
## flat across a standing body); the knives hang at this height over a floor ring round the prey and sort
## with every fighter by their floor point; each has a small shadow (px) under it.
const KNIFE_HEIGHT := 46.0
const KNIFE_SHADOW := 7.0
## The great blade's shadow on the floor (px).
const BLADE_SHADOW := 16.0
const THROW_PAST := 230.0
const THROW_TICKS := 16


func after_ticks() -> int:
	return AFTER_TICKS


## Locks the prey: the nearest hostile fighter within QUARRY_LOCK_PX, the ones in front first; with none, a
## spot the dash's length ahead.
func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	run.target = prey(sim, i, f, QUARRY_LOCK_PX)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.target_pos = sim.fighters[run.target].pos if run.target >= 0 \
		else f.pos + Vector2i(dir * float(f.action.move_distance) * CombatSim.UNITS_PER_PX)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_quarry_dash(run, feet, al)


func draw_floor(run: Dictionary, al: float) -> void:
	_quarry_floor(run, al)
	_reticle(run, al)


## The knives round the prey stand in the air over their floor points.
func standing(run: Dictionary, al: float) -> void:
	if ended(run):
		return
	_knives(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_quarry_after(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_quarry_air(run, al)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.6 * yield_share()), "every": 2, "most": 6, "life": 16}


# --- Drawing ---

## A mark's size kept to what the hit covers.
func mark_r(run: Dictionary, base: float) -> float:
	return minf(base, hit_radius(run, base) + MARK_SLACK)


func _prey_feet(run: Dictionary) -> Vector2:
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		return hit_spot(run, v.sim.fighters[t].pos)
	# A prey the Skill cannot reach is not flown to: the spot is pulled into the hit.
	return v.to_screen(run.hit_pos) if int(run.hit_tick) >= 0 else hit_spot(run, run.target_pos)


func _part(run: Dictionary) -> StringName:
	var a: ActionData = run.action
	if a == null:
		return &""
	var id := String(a.id)
	if id.ends_with("_volley"):
		return &"volley"
	if id.ends_with("_finisher"):
		return &"finisher"
	return &"dash"


func _quarry_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	if _part(run) != &"dash":
		# The killing ground: a ring round the prey, chevrons pointing in, closing while the knives land.
		var prey := _prey_feet(run)
		var close := clampf(float(run_tick(run)) / 50.0, 0.0, 1.0)
		var r := mark_r(run, GROUND_RING) * (1.2 - 0.3 * close)
		wash(prey, r, Color(colors[0], 0.16 * al))
		v._draw_ring(prey, r, colors, al, 4.0)
		for k in GROUND_CHEVRONS:
			var ang := TAU * k / GROUND_CHEVRONS - v.sim.tick * 0.03
			var dir := Vector2.from_angle(ang)
			var o := dir.orthogonal()
			var tip: Vector2 = v._ground(prey, dir * r * 0.8)
			var chev := PackedVector2Array([v._ground(prey, dir * r * 1.0 + o * 12.0), tip, v._ground(prey, dir * r * 1.0 - o * 12.0)])
			v.draw_polyline(chev, Color(ArenaView.STYLE.ink, 0.7 * al), 7.0)
			v.draw_polyline(chev, Color(colors[0], al), 3.5)
	if _part(run) == &"finisher":
		# The great blade's shadow runs along the floor under it.
		var u := clampf(float(int(run.at) + 1) / THROW_TICKS, 0.0, 1.0)
		if u < 1.0:
			var along := v._screen_dir(int(run.facing))
			contact_shadow(to_screen(run.pos).lerp(_prey_feet(run) + along * minf(THROW_PAST, MARK_SLACK), ease_out(u)), BLADE_SHADOW, al)


func _quarry_dash(run: Dictionary, feet: Vector2, al: float) -> void:
	if _part(run) != &"dash":
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	# The hunter flies as an arrow: a shaft from where it set off, fletching at the start.
	var origin := v.to_screen(run.origin)
	var k := at - a.move_start
	if k < 0:
		return
	var chest := Vector2(0, -ArenaView.RIG.hip_height)
	var from := origin + chest
	var to := feet + chest
	if from.distance_to(to) < 8.0:
		return
	var along := (to - from).normalized()
	var side := along.orthogonal()
	v.draw_line(from, to, Color(ArenaView.STYLE.ink, 0.7 * al), 8.0)
	v.draw_line(from, to, Color(colors[0], al), 4.0)
	v.draw_line(from, to, Color(colors[1], 0.8 * al), 1.5)
	for n in 3:
		var base := from + along * (6.0 + 12.0 * n)
		var vane := PackedVector2Array([base, base - along * 16.0 + side * 12.0, base - along * 6.0, base - along * 16.0 - side * 12.0])
		v._inked(vane, Color(colors[0], al), 2.0)


func _quarry_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := _prey_feet(run)
	var chest := prey - Vector2(0, ArenaView.RIG.hip_height + 8.0)
	var part := _part(run)
	var ended := int(run.ended) >= 0
	var a: ActionData = run.action
	var at := int(run.at)
	if ended:
		return
	# Before the dash: an aim line runs from the hunter to the prey.
	if part == &"dash" and at < a.move_start + 2:
		var me := v.to_screen(run.pos) - Vector2(0, ArenaView.RIG.hip_height)
		var span := chest - me
		for n in 7:
			var u0 := fmod(n / 7.0 + v.sim.tick * 0.05, 1.0)
			var p0 := me + span * u0
			v.draw_line(p0, p0 + span * 0.07, Color(colors[1], 0.7 * al), 3.0)
	if part == &"finisher":
		# The great blade is thrown through the prey (the knives burst out in standing).
		var u := clampf(float(at + 1) / THROW_TICKS, 0.0, 1.0)
		var along := v._screen_dir(int(run.facing))
		var me := v.to_screen(run.pos) - Vector2(0, ArenaView.RIG.shoulder_height)
		var flight := me.lerp(chest + along * minf(THROW_PAST, MARK_SLACK), ease_out(u))
		if u < 1.0:
			v.draw_line(flight - along * minf(90.0, me.distance_to(flight) + 24.0), flight, Color(colors[0], 0.6 * al * (1.0 - u)), 14.0)
			v.draw_line(flight - along * minf(60.0, me.distance_to(flight) + 24.0), flight, Color(colors[1], al * (1.0 - u)), 4.0)
			knife(flight, along.rotated(u * 9.0), KNIFE_LENGTH * GREAT_BLADE, colors, al, true)


## The reticle on the floor round the prey's feet: brackets snapping in, turning a quarter as they lock; at
## the finisher they close tighter and turn again.
func _reticle(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := _prey_feet(run)
	var lock := ease_out(float(run_tick(run) + 1) / LOCK_TICKS)
	var size := mark_r(run, RETICLE) * (1.0 + RETICLE_WIDE * (1.0 - lock))
	var turn := (1.0 - lock) * PI * 0.5
	if _part(run) == &"finisher":
		var fin := clampf(float(int(run.at) + 1) / 10.0, 0.0, 1.0)
		size *= 1.0 - 0.3 * fin
		turn += PI * 0.25 * fin
	if al <= 0.01:
		return
	for c in 4:
		var base := PI * 0.25 + PI * 0.5 * c + turn
		var corner := Vector2.from_angle(base) * size
		var d1 := Vector2.from_angle(base + PI * 0.75) * size * 0.45
		var d2 := Vector2.from_angle(base - PI * 0.75) * size * 0.45
		var bracket := PackedVector2Array([ground(feet, corner + d1), ground(feet, corner), ground(feet, corner + d2)])
		v.draw_polyline(bracket, Color(ArenaView.STYLE.ink, 0.8 * al), 9.0)
		v.draw_polyline(bracket, Color(colors[0], al), 5.0)
		v.draw_polyline(bracket, Color(colors[1], al), 1.5)


## The knives: two fly in each rehit of the volley and hang in a ring round the prey at KNIFE_HEIGHT over the
## floor, each sorted by its floor point; at the finisher they burst out and fall.
func _knives(run: Dictionary, al: float) -> void:
	var part := _part(run)
	if part == &"dash":
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var prey := _prey_feet(run)
	var aim := prey - Vector2(0, KNIFE_HEIGHT)
	if part == &"volley":
		var every := maxi(a.rehit_interval, 2)
		var since := at - a.startup
		var knives := mini(KNIVES_MAX, (since / every + 1) * 2)
		for k in knives:
			var arrive := (k / 2) * every + (k % 2) * (every / 2)
			var fly := clampf(float(since - arrive + KNIFE_FLY) / KNIFE_FLY, 0.0, 1.0)
			if fly <= 0.0:
				continue
			var dir := Vector2.from_angle(TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX)
			var foot := ground(prey, dir * lerpf(mark_r(run, KNIFE_FROM), mark_r(run, KNIFE_STUCK), fly * fly))
			stand(foot, func():
				contact_shadow(foot, KNIFE_SHADOW, al)
				var tip := foot - Vector2(0, KNIFE_HEIGHT)
				knife(tip, (aim - tip).normalized(), KNIFE_LENGTH, colors, al, fly < 1.0))
		return
	var u := clampf(float(at + 1) / THROW_TICKS, 0.0, 1.0)
	if u >= 1.0:
		return
	for k in KNIVES_MAX:
		var dir := Vector2.from_angle(TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX)
		var foot := ground(prey, dir * (mark_r(run, KNIFE_STUCK) + mark_r(run, 90.0) * ease_out(u)))
		var h := KNIFE_HEIGHT * (1.0 - u * u)
		stand(foot, func():
			contact_shadow(foot, KNIFE_SHADOW, al * (1.0 - u))
			knife(foot - Vector2(0, h), ground(Vector2.ZERO, dir).normalized().rotated(u * 4.0), KNIFE_LENGTH, colors,
				al * (1.0 - u), false))


func _quarry_after(run: Dictionary, al: float) -> void:
	var prey := hit_spot(run, run.target_pos) if int(run.target) < 0 else v.to_screen(run.hit_pos)
	for k in KNIVES_MAX:
		var ang := TAU * v._hash(int(run.seed) + k, 81)
		var at_pt: Vector2 = v._ground(prey, Vector2.from_angle(ang) * mark_r(run, 60.0 + 70.0 * v._hash(k, 83)))
		var dir := Vector2.from_angle(ang + (v._hash(k, 85) - 0.5) * 2.0)
		knife(at_pt, Vector2(dir.x, dir.y * ArenaView.Y_SCALE), KNIFE_LENGTH * 0.8, run.colors, al * 0.85, false)
