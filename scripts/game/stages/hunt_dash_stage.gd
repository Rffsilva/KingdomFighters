extends HuntStage
## Long dashes through a crowd (Strafing Run, Blade Dancer, Shadow Dance). Strafing Run: the hunter sprints
## and flings knives out to both sides as it passes; they stand in two lines along the run like a wake.
## Blade Dancer: a ring of knives whirls round the hunter as it dances a winding line; its steps and the
## circles its blades cut stay on the floor. Shadow Dance: the hunter sinks into a pool of shadow and leaps
## from pool to pool in arcs, a shadow self rising from each pool as it lands; the pools stay while they last.
## Spaces: the wake's knives standing in the floor; steps, circles and pools on the floor; the whirl and the
## flung knives at chest height with shadows; the leap arcs in the air between floor pools.

const LOOK := &"hunt_dash"
const AFTER_TICKS := 200
## Strafing Run: ticks between flung pairs, how far out they fly, a knife's length.
const FLING_EVERY := 3
const FLING_OUT := 170.0
const FLASH_R := 40.0
const FLING_TICKS := 6
const FLING_LENGTH := 90.0
## Blade Dancer: knives in the whirl, its radius, its turn a tick; how far the path winds; steps.
const WHIRL_KNIVES := 4
const WHIRL_RADIUS := 128.0
## The whirl turns at the hunter's waist so heads and bars stay clear.
const WAIST_LIFT := 30.0
const WHIRL_TURN := 0.4
const STEP_EVERY := 4
const CIRCLES_EVERY := 8
## Shadow Dance: a pool's radius, the leap's height; the shadow self's height.
const POOL := 84.0
const LEAP_HEIGHT := 70.0
const SHADE_HEIGHT := 125.0
const SHADE_RISE := 14
## The dash's streak behind the hunter.
const STREAK_WIDTH := 50.0
const PIT_DEPTH := 5.0
const TENDRIL_W := 18.0
const SELVES := 4
const SELF_RADIUS := 105.0
const SELF_H := 108.0
const SELF_TINT := 0.3
const SELF_TURN := 0.09
const SELF_SLASH := 12.0
const SELF_FADE := 50.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return 600


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.path = []


func body_alpha(run: Dictionary, _f: FighterState) -> float:
	if kind(run) != &"pools":
		return 1.0
	var a: ActionData = run.action
	var at := int(run.at)
	if at >= a.move_start and at < a.move_start + a.move_frames:
		return 0.35
	return 1.0


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.5 * yield_share()), "every": 2, "most": 6, "life": 14}


## The hunter's path so far, one screen-independent sim point a tick (kept in the run).
func _track(run: Dictionary) -> Array:
	var path: Array = run.path
	if not ended(run):
		var at := int(run.at)
		while path.size() <= at:
			path.append(run.pos)
	return path


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)
	move_streak(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var path := _track(run)
	var at := int(run.at) if not ended(run) else path.size() + since_end(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
	var side := d.orthogonal()
	var fling := mark_w(run, FLING_OUT)
	var whirl := minf(WHIRL_RADIUS, mark_r(run, WHIRL_RADIUS))
	match kind(run):
		&"strafe":
			for n in range(a.move_start, mini(path.size(), a.move_start + a.move_frames), FLING_EVERY):
				var u := clampf(float(at - n) / FLING_TICKS, 0.0, 1.0)
				if u >= 1.0:
					continue
				var from := to_screen(path[n]) - lift
				for s in [-1.0, 1.0]:
					var dir := (side * float(s) + d * 0.3).normalized()
					var tip := from + dir * fling * ease_out(u) + Vector2(0, lift.y * u)
					drop_shadow(from + lift + dir * fling * ease_out(u), lift.y * (1.0 - u), 14.0, al)
					bold_trail(tip, dir, FLING_LENGTH * 1.6, 14.0, colors, 0.8 * al)
					knife(tip, dir, FLING_LENGTH, colors, al, true)
			if not ended(run) and at >= a.move_start and at < a.move_start + a.move_frames:
				var me := to_screen(run.pos) - lift
				bold_trail(me, d, minf(320.0, to_screen(run.origin).distance_to(me + lift) + 24.0), STREAK_WIDTH, colors, 0.8 * al)
				impact(me + d * 40.0, me + lift + d * 40.0, FLASH_R, colors, al, 0.4, at)
				for n in 2:
					arrow(me + d * minf(150.0 + 130.0 * n, hit_far(run, 400.0) - 20.0), d, 110.0, colors, al, 7.0, lift.y)
		&"dance":
			if not ended(run):
				var me := to_screen(run.pos)
				var waist := Vector2(0, WAIST_LIFT)
				var spin := at * WHIRL_TURN
				for n in WHIRL_KNIVES:
					var ang := spin + TAU * n / WHIRL_KNIVES
					var at_pt := ground(me, Vector2.from_angle(ang) * whirl) - waist
					var tangent := ground(Vector2.ZERO, Vector2.from_angle(ang + PI * 0.5)).normalized()
					drop_shadow(at_pt + waist, waist.y, 12.0, al)
					knife(at_pt, tangent, FLING_LENGTH * 0.5 * orbit_scale(ang), colors, al, true)
				# One bright trail winds behind the dancer; the ring is a thin hoop well clear of the body.
				var back := -d
				bold_trail(me - Vector2(0, WAIST_LIFT) + back * 30.0, back, 240.0, 26.0, colors, 0.7 * al)
				solid_loop(me - waist, whirl, whirl * ArenaView.Y_SCALE, 0.0, 4.0, Color(colors[1], 1.0), 0.5 * al)
		&"pools":
			_leaps(run, path, colors, al, at)


## Shadow Dance: arcs from pool to pool and the shadow selves rising from the pools.
func _leaps(run: Dictionary, path: Array, colors: Array, al: float, at: int) -> void:
	_circle_selves(run, colors, al, at)
	var pools := shots(run)
	var spots := []
	for p in pools:
		spots.append(to_screen((p as ProjectileState).pos))
	for k in spots.size():
		var p: ProjectileState = pools[k]
		var age := age_of(p)
		# A shadow self rises out of the pool as the hunter lands there, then sinks.
		var u := clampf(float(age) / SHADE_RISE, 0.0, 1.0)
		var sink := clampf(float(age - SHADE_RISE * 2) / SHADE_RISE, 0.0, 1.0)
		if sink < 1.0:
			var h := SHADE_HEIGHT * ease_out(u) * (1.0 - sink)
			figure(spots[k], h, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.16), 0.95 * al), Color(lit_tone(Color(colors[1], 1.0)), al), 0.6, float(k % 3) - 1.0)
		if k > 0 and age < 20:
			var a2: Vector2 = spots[k - 1]
			var b2: Vector2 = spots[k]
			var pts := PackedVector2Array()
			for n in 9:
				pts.append(lob(a2, b2, float(n) / 8.0, LEAP_HEIGHT) - Vector2(0, 20))
			band_polyline(pts, Color(colors[0], al * (1.0 - float(age) / 20.0)), 14.0)
			# A bold slash across the prey's side as the shadow self lands.
			var prey_c := chest(prey_feet(run))
			cut_crescent(prey_c - Vector2(mark_r(run, 70.0) - 40.0 * (k % 2), 40.0), prey_c + Vector2(mark_r(run, 70.0), 30.0 * (1 + k % 2)), 26.0, Color(colors[k % 2], 1.0), al * (1.0 - float(age) / 20.0))


## Dark selves of the hunter circling the prey, each with a bright purple slash across it.
func _circle_selves(run: Dictionary, colors: Array, al: float, at: int) -> void:
	var fade := 1.0
	if ended(run):
		fade = 1.0 - clampf(float(since_end(run)) / SELF_FADE, 0.0, 1.0)
	elif int(run.hit_tick) < 0 and shots(run).is_empty():
		return
	if fade <= 0.01:
		return
	var prey := prey_feet(run)
	var order := []
	for n in SELVES:
		var ang := TAU * n / SELVES + float(at) * SELF_TURN
		order.append([ground(prey, Vector2.from_angle(ang) * mark_r(run, SELF_RADIUS)), ang])
	order.sort_custom(func(x, y) -> bool: return x[0].y < y[0].y)
	var c := chest(prey)
	for o in order:
		var foot: Vector2 = o[0]
		cast(foot, SELF_H * 0.2, SELF_H, al * fade)
		figure(foot, SELF_H, Color(style().void_color.lerp(Color(colors[0], 1.0), SELF_TINT), 0.97 * al * fade), Color(lit_tone(Color(colors[1], 1.0)), al * fade), signf(c.x - foot.x) * 0.7)
		var mid := foot - Vector2(0, SELF_H * 0.5)
		var dv := (c - mid)
		cut_crescent(mid, c - dv * 0.1, SELF_SLASH, Color(colors[int(o[1] * 10.0) % 2], 1.0), al * fade * 0.9)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var path := _track(run)
	var at := int(run.at) if not ended(run) else path.size() + since_end(run)
	var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
	var side := d.orthogonal()
	match kind(run):
		&"strafe":
			for n in range(a.move_start, mini(path.size(), a.move_start + a.move_frames), FLING_EVERY):
				if at - n < FLING_TICKS:
					continue
				var from := to_screen(path[n])
				for s in [-1.0, 1.0]:
					var foot := from + (side * float(s) + d * 0.3).normalized() * mark_w(run, FLING_OUT)
					stuck(foot, float(s) * 0.5, 80.0, colors, al, &"needle")
		&"dance":
			for n in range(0, path.size(), STEP_EVERY):
				var foot := to_screen(path[n]) + side * (8.0 if (n / STEP_EVERY) % 2 == 0 else -8.0)
				floor_plate(foot, 12.0, 12.0 * ArenaView.Y_SCALE, 2.0, Color(style().ink, 1.0), 0.5 * al)
			for n in range(a.move_start, path.size(), CIRCLES_EVERY):
				var c := to_screen(path[n])
				solid_ring(c, mark_r(run, WHIRL_RADIUS), 6.0, Color(colors[0], 1.0), 0.6 * al)
		&"pools":
			for p in shots(run):
				var ps := p as ProjectileState
				var c := to_screen(ps.pos)
				var fade := clampf(float(ps.ticks_left) / 20.0, 0.0, 1.0)
				var grow := ease_out(float(age_of(ps) + 1) / 6.0)
				floor_pit(c, mark_r(run, POOL) * grow, mark_r(run, POOL) * grow * ArenaView.Y_SCALE, PIT_DEPTH, Color(style().void_color, 1.0), 0.9 * al * fade)
				solid_ring(c, mark_r(run, POOL) * grow * 0.8, 6.0, Color(colors[0], 1.0), 0.8 * al * fade)
				light_pool(c, mark_r(run, POOL) * grow * 1.4, Color(colors[0], 1.0), 0.9 * al * fade)
				# Tendrils of shadow licking up from its edge.
				for n in 4:
					var ang := TAU * n / 4.0 + v.sim.tick * 0.05
					var foot := ground(c, Vector2.from_angle(ang) * mark_r(run, POOL) * grow * 0.9)
					var sway := sin(v.sim.tick * 0.2 + n) * 6.0
					solid_spike(foot, 34.0 + 10.0 * sin(v.sim.tick * 0.15 + n), TENDRIL_W, Color(style().void_color, 0.9 * al * fade), 1.0, sway)
