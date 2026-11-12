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
const FLING_OUT := 100.0
const FLING_TICKS := 6
const FLING_LENGTH := 42.0
## Blade Dancer: knives in the whirl, its radius, its turn a tick; how far the path winds; steps.
const WHIRL_KNIVES := 6
const WHIRL_RADIUS := 70.0
const WHIRL_TURN := 0.4
const STEP_EVERY := 4
const CIRCLES_EVERY := 8
## Shadow Dance: a pool's radius, the leap's height; the shadow self's height.
const POOL := 46.0
const LEAP_HEIGHT := 70.0
const SHADE_HEIGHT := 84.0
const SHADE_RISE := 14
## The dash's streak behind the hunter.
const STREAK_WIDTH := 26.0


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
	match kind(run):
		&"strafe":
			for n in range(a.move_start, mini(path.size(), a.move_start + a.move_frames), FLING_EVERY):
				var u := clampf(float(at - n) / FLING_TICKS, 0.0, 1.0)
				if u >= 1.0:
					continue
				var from := to_screen(path[n]) - lift
				for s in [-1.0, 1.0]:
					var dir := (side * float(s) + d * 0.3).normalized()
					var tip := from + dir * FLING_OUT * ease_out(u) + Vector2(0, lift.y * u)
					shadow(from + lift + dir * FLING_OUT * ease_out(u), 5.0, al, u)
					knife(tip, dir, FLING_LENGTH, colors, al, true)
			if not ended(run) and at >= a.move_start and at < a.move_start + a.move_frames:
				var me := to_screen(run.pos) - lift
				streak(me, d, 120.0, STREAK_WIDTH, Color(colors[0], 0.4 * al))
		&"dance":
			if not ended(run):
				var me := to_screen(run.pos)
				var spin := at * WHIRL_TURN
				for n in WHIRL_KNIVES:
					var ang := spin + TAU * n / WHIRL_KNIVES
					var at_pt := ground(me, Vector2.from_angle(ang) * WHIRL_RADIUS) - lift
					var tangent := ground(Vector2.ZERO, Vector2.from_angle(ang + PI * 0.5)).normalized()
					knife(at_pt, tangent, FLING_LENGTH * 1.1, colors, al, true)
				floor_arc(me - lift, WHIRL_RADIUS, spin, spin + 3.5, Color(colors[1], 0.6 * al), 3.0, 2.0)
		&"pools":
			_leaps(run, path, colors, al, at)


## Shadow Dance: arcs from pool to pool and the shadow selves rising from the pools.
func _leaps(run: Dictionary, path: Array, colors: Array, al: float, at: int) -> void:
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
			silhouette(spots[k], h, Color(style().void_color, 0.9 * al), Color(colors[1], al), 0.3)
		if k > 0 and age < 20:
			var a2: Vector2 = spots[k - 1]
			var b2: Vector2 = spots[k]
			var pts := PackedVector2Array()
			for n in 9:
				pts.append(lob(a2, b2, float(n) / 8.0, LEAP_HEIGHT) - Vector2(0, 20))
			band_polyline(pts, Color(colors[0], al * (1.0 - float(age) / 20.0)), 3.0)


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
					var foot := from + (side * float(s) + d * 0.3).normalized() * FLING_OUT
					stuck(foot, float(s) * 0.5, 32.0, colors, al, &"needle")
					v._inked(_disc(foot - Vector2(0, 32).rotated(float(s) * 0.5), 5.0, 6), Color(colors[0], al), 1.5)
		&"dance":
			for n in range(0, path.size(), STEP_EVERY):
				var foot := to_screen(path[n]) + side * (8.0 if (n / STEP_EVERY) % 2 == 0 else -8.0)
				v.draw_colored_polygon(floor_disc(foot, 6.0, 8), Color(style().ink, 0.45 * al))
			for n in range(a.move_start, path.size(), CIRCLES_EVERY):
				var c := to_screen(path[n])
				floor_arc(c, WHIRL_RADIUS, noise(n, 3) * TAU, noise(n, 3) * TAU + 4.0, Color(colors[0], 0.7 * al), 2.0, 3.0)
		&"pools":
			for p in shots(run):
				var ps := p as ProjectileState
				var c := to_screen(ps.pos)
				var fade := clampf(float(ps.ticks_left) / 20.0, 0.0, 1.0)
				var grow := ease_out(float(age_of(ps) + 1) / 6.0)
				v._inked(floor_disc(c, POOL * grow, 18), Color(style().void_color, 0.85 * al * fade), 2.0)
				floor_arc(c, POOL * grow * 0.8, 0.0, TAU, Color(colors[0], 0.7 * al * fade), 2.0, 0.0)
				# Tendrils of shadow licking up from its edge.
				for n in 4:
					var ang := TAU * n / 4.0 + v.sim.tick * 0.05
					var foot := ground(c, Vector2.from_angle(ang) * POOL * grow * 0.9)
					var tip := foot - Vector2(sin(v.sim.tick * 0.2 + n) * 6.0, 16.0 + 6.0 * sin(v.sim.tick * 0.15 + n))
					v._inked(PackedVector2Array([foot + Vector2(-5, 0), tip, foot + Vector2(5, 0)]),
						Color(style().void_color, 0.85 * al * fade), 1.5)
