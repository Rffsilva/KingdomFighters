class_name QuarryStage
extends SkillStage
## Hunt's End, its volley and finisher: a reticle locks onto the prey; the hunter flies as an arrow; knives
## stick in a ring round the prey, one pair a rehit; a great blade is thrown through it and the ring bursts; the
## knives lie on the floor.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"quarry"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 120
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
	_quarry_floor(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_quarry_after(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_quarry_air(run, al)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.6 * yield_share()), "every": 2, "most": 6, "life": 16}


# --- Drawing ---

func _prey_feet(run: Dictionary) -> Vector2:
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		return v.to_screen(v.sim.fighters[t].pos)
	return v.to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.target_pos)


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


func _quarry_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	if _part(run) != &"dash":
		# The killing ground: a ring round the prey, chevrons pointing in, closing while the knives land.
		var prey := _prey_feet(run)
		var close := clampf(float(run_tick(run)) / 50.0, 0.0, 1.0)
		var r := GROUND_RING * (1.2 - 0.3 * close)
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
		return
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
	var t := run_tick(run)
	var part := _part(run)
	var ended := int(run.ended) >= 0
	var a: ActionData = run.action
	var at := int(run.at)
	# The reticle: brackets snapping in onto the prey, turning a quarter as they lock; at the finisher they
	# close tighter and turn again, then fade.
	var lock := ease_out(float(t + 1) / LOCK_TICKS)
	var size := RETICLE * (1.0 + RETICLE_WIDE * (1.0 - lock))
	var turn := (1.0 - lock) * PI * 0.5
	var ret_al := al
	if part == &"finisher" or ended:
		var fin := clampf(float(at + 1) / 10.0, 0.0, 1.0) if not ended else 1.0
		size *= 1.0 - 0.3 * fin
		turn += PI * 0.25 * fin
		ret_al *= 1.0 - (clampf(float(v.sim.tick - int(run.ended)) / 12.0, 0.0, 1.0) if ended else 0.0)
	if ret_al > 0.01:
		v.draw_set_transform(chest, turn, Vector2.ONE)
		for c in 4:
			var corner := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c) * size
			var d1 := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c + PI * 0.75) * size * 0.45
			var d2 := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c - PI * 0.75) * size * 0.45
			var bracket := PackedVector2Array([corner + d1, corner, corner + d2])
			v.draw_polyline(bracket, Color(ArenaView.STYLE.ink, 0.8 * ret_al), 9.0)
			v.draw_polyline(bracket, Color(colors[0], ret_al), 5.0)
			v.draw_polyline(bracket, Color(colors[1], ret_al), 1.5)
		var pip := PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
		v._inked(pip, Color(colors[0], ret_al), 2.0)
		v.draw_set_transform(Vector2.ZERO)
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
	# The volley: two knives fly in each rehit and stick in a ring round the prey.
	if part == &"volley":
		var every := maxi(a.rehit_interval, 2)
		var since := at - a.startup
		var knives := mini(KNIVES_MAX, (since / every + 1) * 2)
		for k in knives:
			var arrive := (k / 2) * every + (k % 2) * (every / 2)
			var fly := clampf(float(since - arrive + KNIFE_FLY) / KNIFE_FLY, 0.0, 1.0)
			if fly <= 0.0:
				continue
			var ang := TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX
			var dir := Vector2.from_angle(ang)
			var dist := lerpf(KNIFE_FROM, KNIFE_STUCK, fly * fly)
			var at_pt := chest + Vector2(dir.x, dir.y * 0.7) * dist
			knife(at_pt, (chest - at_pt).normalized(), KNIFE_LENGTH, colors, al, fly < 1.0)
	if part == &"finisher":
		# The ring of knives bursts out; the great blade is thrown through the prey.
		var u := clampf(float(at + 1) / THROW_TICKS, 0.0, 1.0)
		for k in KNIVES_MAX:
			var ang := TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX
			var dir := Vector2.from_angle(ang)
			var at_pt := chest + Vector2(dir.x, dir.y * 0.7) * (KNIFE_STUCK + 90.0 * ease_out(u)) + Vector2(0, 50.0 * u * u)
			knife(at_pt, Vector2(dir.x, dir.y * 0.7).normalized().rotated(u * 4.0), KNIFE_LENGTH, colors, al * (1.0 - u), false)
		var along := v._screen_dir(int(run.facing))
		var me := v.to_screen(run.pos) - Vector2(0, ArenaView.RIG.shoulder_height)
		var flight := me.lerp(chest + along * THROW_PAST, ease_out(u))
		if u < 1.0:
			v.draw_line(flight - along * 90.0, flight, Color(colors[0], 0.6 * al * (1.0 - u)), 14.0)
			v.draw_line(flight - along * 60.0, flight, Color(colors[1], al * (1.0 - u)), 4.0)
			knife(flight, along.rotated(u * 9.0), KNIFE_LENGTH * GREAT_BLADE, colors, al, true)


func _quarry_after(run: Dictionary, al: float) -> void:
	var prey := v.to_screen(run.target_pos if int(run.target) < 0 else run.hit_pos)
	for k in KNIVES_MAX:
		var ang := TAU * v._hash(int(run.seed) + k, 81)
		var at_pt: Vector2 = v._ground(prey, Vector2.from_angle(ang) * (60.0 + 70.0 * v._hash(k, 83)))
		var dir := Vector2.from_angle(ang + (v._hash(k, 85) - 0.5) * 2.0)
		knife(at_pt, Vector2(dir.x, dir.y * ArenaView.Y_SCALE), KNIFE_LENGTH * 0.8, run.colors, al * 0.85, false)
