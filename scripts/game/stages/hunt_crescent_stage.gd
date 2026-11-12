extends HuntStage
## Crescents and moons that cut (Black Moon and its eclipse, Moon Reaver, Final Judgment, Winter Moon).
## Black Moon: a black crescent moon grows high over the hunter, falls with its shadow swelling under it and
## lies on the floor turning slowly for its five seconds, a cut flashing round it each hit. Moon Reaver: ki
## gathers into a crescent behind the hunter; it tears forward as a giant black blade, a ragged trench torn in
## the floor behind it. Final Judgment: a hairline arc is traced ahead, then the world splits along it, a gap
## of night opening between its two sides; the crack stays in the floor. Winter Moon: a wave of frost rolls
## forward as a crescent standing on the floor, leaving a trail of ice crystals.
## Spaces: the lying moon, trench, crack and ice trail on the floor (squashed); the falling moon in the air
## over its shadow; the reaver's blade at chest height with its shadow; the frost wave standing on its foot.

const LOOK := &"hunt_crescent"
const AFTER_TICKS := 330
## Black Moon: its size in the sky, height, ticks it takes to fall; how fast it turns lying down.
const MOON_SKY := 70.0
const MOON_HEIGHT := 180.0
const MOON_FALL := 8
const MOON_TURN := 0.02
## A cut round the lying moon each hit: ticks it shows.
const CUT_TICKS := 10
## Moon Reaver: the blade's radius (times the projectile's), the trench's width.
const REAVER_SCALE := 2.2
const TRENCH := 16.0
## Final Judgment: the arc's radius (times the reach), the gap's widest share, ticks it opens and holds.
const JUDGMENT_SCALE := 1.5
const GAP_SHARE := 0.22
const SPLIT_TICKS := 6
## Winter Moon: the wave's height and width, crystals in its trail.
const WAVE_HEIGHT := 56.0
const WAVE_WIDTH := 70.0
const TRAIL_EVERY := 24.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.path = []


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


## The live projectiles' positions, kept as a path in the run (for trails).
func _path(run: Dictionary) -> Array:
	var path: Array = run.path
	for p in shots(run):
		var pos: Vector2i = (p as ProjectileState).pos
		if path.is_empty() or (path[path.size() - 1] as Vector2i) != pos:
			path.append(pos)
	return path


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	match kind(run):
		&"black_moon":
			_black_moon_air(run, colors, al)
		&"reaver":
			_reaver_air(run, colors, al)
		&"judgment":
			_judgment_air(run, colors, al)
		&"winter":
			_winter_air(run, colors, al)


func _black_moon_air(run: Dictionary, colors: Array, al: float) -> void:
	if part(run) != 0 or ended(run):
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var c := to_screen(run.origin)
	var grow := ease_out(float(at + 1) / a.startup)
	var fall := clampf(float(at - a.startup + MOON_FALL) / MOON_FALL, 0.0, 1.0)
	var r := MOON_SKY * scale_of(run) * (0.5 + 0.5 * grow)
	var sky := c - Vector2(0, MOON_HEIGHT * (1.0 - ease_in(fall)))
	shadow(c, float(run.reach) * (0.3 + 0.7 * fall), al, fall)
	v._facet(sky, r * 1.3, Color(colors[0], 0.25 * al))
	v._inked(lune(sky, r, Vector2(0.4, 1.0).normalized(), 0.34), Color(style().void_color, al), 3.5)
	v.draw_polyline(lune(sky, r * 0.94, Vector2(0.4, 1.0).normalized(), 0.08), Color(colors[0], al), 2.5)


func _reaver_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var d := _dir(run)
	if not ended(run) and int(run.at) < a.startup:
		var u := ease_out(float(int(run.at) + 1) / a.startup)
		var c := to_screen(run.pos) - _lift() - d * 30.0 - Vector2(0, 20)
		v._inked(lune(c, 46.0 * u, -d, 0.3), Color(style().void_color, al), 3.0)
		v.draw_polyline(lune(c, 44.0 * u, -d, 0.08), Color(colors[0], al), 2.5)
	_path(run)
	for p in shots(run):
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var r := float(ps.action.projectile.radius) * REAVER_SCALE * scale_of(run)
		shadow(h + _lift(), r * 0.6, al, 0.8)
		streak(h - d * r * 0.3, d, 160.0, r * 1.4, Color(colors[0], 0.3 * al))
		v._inked(lune(h, r, d, 0.32), Color(style().void_color, al), 4.0)
		v.draw_polyline(lune(h, r * 0.97, d, 0.07), Color(colors[0], al), 3.0)
		v.draw_polyline(lune(h, r * 0.8, d, 0.04), Color(colors[1], 0.7 * al), 1.5)


func _judgment_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var d := _dir(run)
	var c := to_screen(run.origin) - _lift() * 0.6
	var reach := float(a.reach) * JUDGMENT_SCALE * scale_of(run)
	var from := d.angle() - 1.1
	var to := d.angle() + 1.1
	if ended(run):
		var fade := 1.0 - clampf(float(since_end(run)) / 24.0, 0.0, 1.0)
		if fade > 0.0:
			arc(c, reach, from, to, Color(colors[0], al * fade), 2.0, 32)
		return
	if at < a.startup:
		# The hairline traced from one end of the arc to the other.
		var u := float(at + 1) / a.startup
		arc(c, reach, from, lerpf(from, to, u), Color(colors[1], al), 2.0, 32)
		return
	# The split: a gap of night opens along the arc, its two sides pushed apart.
	var since := at - a.startup
	var open := ease_out(float(since + 1) / SPLIT_TICKS) * (1.0 - clampf(float(since - SPLIT_TICKS * 3) / 20.0, 0.0, 1.0))
	if open <= 0.0:
		return
	var gap := reach * GAP_SHARE * open
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for n in 25:
		var ang := lerpf(from, to, float(n) / 24.0)
		var taper := sin(PI * float(n) / 24.0)
		outer.append(c + Vector2.from_angle(ang) * (reach + gap * 0.5 * taper))
		inner.append(c + Vector2.from_angle(ang) * (reach - gap * 0.5 * taper))
	var gap_poly := outer.duplicate()
	for n in range(inner.size() - 1, -1, -1):
		gap_poly.append(inner[n])
	v._inked(gap_poly, Color(style().void_color, al), 3.0)
	band_polyline(outer, Color(colors[0], al), 3.0)
	band_polyline(inner, Color(colors[1], al), 3.0)
	if since == 0:
		light(c, reach * 1.5, colors[0])


func _winter_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var d := _dir(run)
	if not ended(run) and int(run.at) < a.startup:
		var u := float(int(run.at) + 1) / a.startup
		var me := to_screen(run.pos)
		for n in 8:
			var ang := TAU * n / 8.0 + int(run.at) * 0.1
			var at := ground(me, Vector2.from_angle(ang) * 60.0 * (1.0 - u)) - _lift()
			star(at, 6.0, 6, Color(colors[1], al), Color(colors[1], al), ang, 1.5)
	_path(run)
	for p in shots(run):
		var ps := p as ProjectileState
		var foot := to_screen(ps.pos)
		# The wave stands on the floor: an upright crescent leaning forward, its foot a squashed band.
		var w := WAVE_WIDTH * scale_of(run)
		var h := WAVE_HEIGHT * scale_of(run)
		var side := d.orthogonal()
		v.draw_colored_polygon(floor_disc(foot, w * 0.55, 16), Color(colors[0], 0.35 * al))
		var pts := PackedVector2Array()
		for n in 9:
			var u := float(n) / 8.0
			var s := (u - 0.5) * 2.0
			pts.append(foot + side * s * w * 0.6 * ArenaView.Y_SCALE + Vector2(side.x * s * w * 0.3, 0)
				- Vector2(0, h * (1.0 - s * s)) + d * 14.0 * (1.0 - s * s))
		for n in range(8, -1, -1):
			var u := float(n) / 8.0
			var s := (u - 0.5) * 2.0
			pts.append(foot + side * s * w * 0.6 * ArenaView.Y_SCALE + Vector2(side.x * s * w * 0.3, 0)
				- Vector2(0, h * 0.55 * (1.0 - s * s)) - d * 4.0)
		v._inked(pts, Color(colors[0], al), 3.0)
		band_polyline(pts.slice(0, 9), Color(colors[1], al), 3.0, 0.0, 0.0)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	match kind(run):
		&"black_moon":
			var live := shots(run)
			if live.is_empty():
				return
			var p := live[0] as ProjectileState
			var c := to_screen(p.pos)
			var r := float(p.action.projectile.radius)
			var fade := clampf(float(p.ticks_left) / 20.0, 0.0, 1.0)
			var turn := Vector2.from_angle(age_of(p) * MOON_TURN + 0.5)
			wash(c, r, Color(style().void_color, 0.35 * al * fade))
			var moon := lune(c, r * 0.9, turn, 0.34, ArenaView.Y_SCALE)
			v._inked(moon, Color(style().void_color, 0.85 * al * fade), 3.0)
			v.draw_polyline(lune(c, r * 0.87, turn, 0.06, ArenaView.Y_SCALE), Color(colors[0], al * fade), 3.0)
			var every := maxi(p.action.projectile.hit_interval, 4)
			var in_cut := age_of(p) % every
			if in_cut < CUT_TICKS:
				var u := float(in_cut) / CUT_TICKS
				floor_arc(c, r * (0.6 + 0.4 * u), turn.angle() + PI, turn.angle() + PI + 2.5, Color(colors[1], al * (1.0 - u) * fade), 4.0)
		&"reaver":
			var path := _path(run)
			if path.size() >= 2:
				var d := _dir(run)
				var side := d.orthogonal()
				var pts := PackedVector2Array()
				for n in path.size():
					pts.append(to_screen(path[n]) + side * (noise(n, 3) - 0.5) * TRENCH)
				band_polyline(pts, Color(style().void_color, 0.75 * al), TRENCH * 0.6, 4.0, 0.5)
				band_polyline(pts, Color(colors[0], 0.5 * al), 2.0, 0.0, 0.0)
		&"judgment":
			if ended(run) or int(run.at) >= (run.action as ActionData).startup:
				var a: ActionData = run.action
				var c := to_screen(run.origin)
				var reach := float(a.reach) * JUDGMENT_SCALE * scale_of(run)
				var ang := _dir(run).angle()
				floor_arc(c, reach * 1.05, ang - 1.1, ang + 1.1, Color(style().void_color, 0.8 * al), 4.0, 3.0)
				floor_arc(c, reach * 1.05, ang - 1.1, ang + 1.1, Color(colors[0], 0.6 * al), 1.5, 0.0)
		&"winter":
			var path := _path(run)
			var last := Vector2.INF
			for n in path.size():
				var at := to_screen(path[n])
				if last != Vector2.INF and at.distance_to(last) < TRAIL_EVERY:
					continue
				last = at
				v.draw_colored_polygon(floor_disc(at, 16.0, 10), Color(colors[0], 0.3 * al))
				for s in [-1.0, 0.0, 1.0]:
					var foot := at + Vector2(float(s) * 10.0, float(s) * 2.0)
					var h := 12.0 + 8.0 * noise(n, int(s) + 5)
					v._inked(PackedVector2Array([foot + Vector2(-4, 0), foot + Vector2(float(s) * 2.0, -h), foot + Vector2(4, 0)]),
						Color(colors[1], al), 1.5)
