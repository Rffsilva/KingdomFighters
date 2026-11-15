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
## The blade's whole life (ticks after the strike), its sweep, the burst's life and the scar's lit linger.
const BLADE_LIFE := 44
const BLADE_SWEEP := 18.0
const BURST_LIFE := 44
const SCAR_GLOW := 40.0
## Winter Moon: the wave's height and width, crystals in its trail.
const WAVE_HEIGHT := 130.0
const BLADE_R := 115.0
const FLASH_R := 60.0
const WAVE_WIDTH := 170.0
const TRAIL_EVERY := 24.0
const MOON_TILT := 0.85
const MARK_DEPTH := 3.0
const RIFT_STEPS := 24
const SPIKE_W := 16.0
## Winter Moon: ticks the wave rolls on, fading, once its shot is gone.
const WAVE_LINGER := 30


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.path = []


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)
	reach_mark(run, al)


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
	match kind(run, &"black_moon"):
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
	drop_shadow(c, MOON_HEIGHT * (1.0 - ease_in(fall)), float(run.reach) * (0.3 + 0.7 * fall), al)
	v._facet(sky, r * 1.3, Color(colors[0], 0.25 * al))
	var tone := Color(style().void_color.lerp(Color(colors[0], 1.0), 0.3), 1.0)
	moon_flat(sky, Vector2(0.4, 1.0).normalized(), r, 0.34, tone, al, MOON_TILT)
	v.draw_polyline(lune(sky, r * 0.94, Vector2(0.4, 1.0).normalized(), 0.08, MOON_TILT), Color(colors[0], al), 2.5)


func _reaver_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var d := _dir(run)
	if not ended(run) and int(run.at) < a.startup:
		var u := ease_out(float(int(run.at) + 1) / a.startup)
		var c := to_screen(run.pos) - _lift() - d * 30.0 - Vector2(0, 20)
		moon_plane(c, -d, 46.0 * u, 0.3, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.35), 1.0), al, _lift().y + 20.0)
	_path(run)
	for p in shots(run):
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var r := minf(float(ps.action.projectile.radius) * REAVER_SCALE * scale_of(run), mark_r(run, 80.0))
		streak(h - d * r * 0.3, d, mark_r(run, 160.0), r * 1.4, Color(colors[0], 0.3 * al))
		moon_plane(h, d, r, 0.32, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.35), 1.0), al, _lift().y)


func _judgment_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	if not ended(run) and int(run.at) == a.startup:
		light(to_screen(run.origin), hit_radius(run, float(a.reach)) * 1.5, colors[0])
	# A lit crescent blade sweeps the arc, a flash where it lands on the prey.
	var c := to_screen(run.origin)
	var reach := hit_radius(run, float(a.reach) * JUDGMENT_SCALE * scale_of(run))
	var ang := _dir(run).angle()
	var since := int(run.at) - a.startup
	if not ended(run) and since >= -4 and since < BLADE_LIFE:
		var u := clampf(float(since + 4) / BLADE_SWEEP, 0.0, 1.0)
		var life := 1.0 - clampf(float(since - BLADE_SWEEP) / (BLADE_LIFE - BLADE_SWEEP), 0.0, 1.0) * 0.6
		var at_ang := lerpf(ang - 1.1, ang + 1.1, u)
		var pos := ground(c, Vector2.from_angle(at_ang) * reach * 0.9) - _lift()
		var dir := Vector2.from_angle(at_ang + PI * 0.5)
		var sweep := ground(Vector2.ZERO, dir).normalized()
		bold_trail(pos, -sweep, mark_r(run, 340.0), 48.0, colors, al * (1.0 - u * 0.4) * life)
		moon_plane(pos, sweep, minf(BLADE_R * scale_of(run), mark_r(run, BLADE_R)), 0.34, Color(colors[0], 1.0), al * life, _lift().y)
	if since >= 0 and since < BURST_LIFE:
		var pf := prey_feet(run)
		impact(chest(pf), pf, mark_r(run, FLASH_R * 1.4), colors, al, float(since) / BURST_LIFE, 2)


## The Final Judgment's cut: a rift in the floor along an arc round the caster (a hairline traced first, then a gap of
## night opening with lit lips, then a scar), drawn as a crack with depth.
func _judgment_floor(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var c := to_screen(run.origin)
	var reach := hit_radius(run, float(a.reach) * JUDGMENT_SCALE * scale_of(run))
	var ang := _dir(run).angle()
	var from := ang - 1.1
	var to := ang + 1.1
	var steps := RIFT_STEPS
	var scar := PackedVector2Array()
	if ended(run) or at >= a.startup:
		var since := at - a.startup
		var open := 0.0
		if not ended(run):
			open = ease_out(float(since + 1) / SPLIT_TICKS) * (1.0 - clampf(float(since - SPLIT_TICKS * 3) / 20.0, 0.0, 1.0))
		for n in steps + 1:
			scar.append(ground(c, Vector2.from_angle(lerpf(from, to, float(n) / steps)) * reach))
		floor_crack(scar, 10.0 + reach * GAP_SHARE * open * 0.6, 4.0 + open * 10.0, Color(style().void_color, 1.0), 0.85 * al, 0.1)
		if open > 0.0:
			v.draw_polyline(scar, Color(colors[0], al * open), 7.0)
		elif not ended(run):
			v.draw_polyline(scar, Color(colors[0], al * 0.8 * (1.0 - clampf(float(since - SPLIT_TICKS * 3) / SCAR_GLOW, 0.0, 1.0))), 5.0)
		return
	var u := float(at + 1) / a.startup
	var line := PackedVector2Array()
	for n in int(steps * u) + 1:
		line.append(ground(c, Vector2.from_angle(lerpf(from, to, float(n) / steps)) * reach))
	if line.size() > 1:
		floor_crack(line, 8.0, 3.0, Color(colors[1], 1.0), al, 0.8)


func _winter_air(run: Dictionary, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var d := _dir(run)
	if not ended(run) and int(run.at) < a.startup:
		var u := float(int(run.at) + 1) / a.startup
		var me := to_screen(run.pos)
		for n in 8:
			var ang := TAU * n / 8.0 + int(run.at) * 0.1
			var at := ground(me, Vector2.from_angle(ang) * 60.0 * (1.0 - u)) - _lift()
			solid_ball(at, 9.0, Color(colors[1], 1.0), al, false)
	_path(run)
	var live := shots(run)
	var at_now := int(run.at)
	if not live.is_empty():
		var ps := live[0] as ProjectileState
		if run.has("w_pos") and at_now > int(run.w_at):
			var step := Vector2(ps.pos - (run.w_pos as Vector2i)) / float(at_now - int(run.w_at))
			if step != Vector2.ZERO:
				run.w_step = step
		run.w_pos = ps.pos
		run.w_at = at_now
		for p in live:
			_wave(run, to_screen((p as ProjectileState).pos), d, run.colors, al)
	elif run.has("w_pos") and not ended(run):
		# The wave rolls on a while after the shot is gone, fading, so the moon is still seen past the hit.
		var since := at_now - int(run.w_at)
		if since < WAVE_LINGER:
			var gone := Vector2(run.w_pos as Vector2i) + (run.get("w_step", Vector2.ZERO) as Vector2) * since
			_wave(run, to_screen(Vector2i(gone)), d, run.colors, al * (1.0 - float(since) / WAVE_LINGER))


## The wave stands on the floor: an upright crescent plane leaning forward over a raised icy patch.
func _wave(run: Dictionary, foot: Vector2, d: Vector2, colors: Array, al: float) -> void:
	var w := minf(WAVE_WIDTH * scale_of(run), mark_r(run, WAVE_WIDTH * 0.5) * 2.0)
	var h := WAVE_HEIGHT * scale_of(run)
	floor_plate(foot, w * 0.55, w * 0.55 * ArenaView.Y_SCALE, 4.0, Color(colors[0], 1.0), 0.6 * al)
	light_pool(foot, w * 0.8, Color(colors[0], 1.0), 0.8 * al)
	bold_trail(foot - Vector2(0, h * 0.5), -d, mark_r(run, 260.0), h * 0.5, colors, 0.6 * al)
	moon_plane(foot - Vector2(0, h * 0.55), d, h * 0.7, 0.4, Color(colors[0], 1.0), al, h * 0.55)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	match kind(run, &"black_moon"):
		&"black_moon":
			var live := shots(run)
			# The moon's blow is an area round the caster: its edge is drawn at the true reach while the moon lies.
			if int(hit(run).kind) in [HitShape.Kind.AREA, HitShape.Kind.ZONE, HitShape.Kind.BOX] and (not live.is_empty() or (not ended(run) and since_active(run) >= 0)):
				var edge := hit_center(run)
				var open := 1.0 if ended(run) else clampf(float(since_active(run) + 1) / MOON_FALL, 0.0, 1.0)
				wash(edge, hit_radius(run), Color(style().void_color, 0.3 * al * open))
				solid_ring(edge, hit_radius(run), REACH_W, Color(colors[0], 1.0), al * open)
			if live.is_empty():
				return
			var p := live[0] as ProjectileState
			var c := to_screen(p.pos)
			var r := float(p.action.projectile.radius)
			var fade := clampf(float(p.ticks_left) / 20.0, 0.0, 1.0)
			var turn := Vector2.from_angle(age_of(p) * MOON_TURN + 0.5)
			wash(c, r, Color(style().void_color, 0.35 * al * fade))
			moon_flat(c, turn, r * 0.9, 0.34, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.25), 1.0), al * fade * 0.9)
			v.draw_polyline(lune(c, r * 0.87, turn, 0.06, ArenaView.Y_SCALE), Color(colors[0], al * fade), 3.0)
			var every := maxi(p.action.projectile.hit_interval, 4)
			var in_cut := age_of(p) % every
			if in_cut < CUT_TICKS:
				var u := float(in_cut) / CUT_TICKS
				var arc_pts := PackedVector2Array()
				for n in 10:
					arc_pts.append(ground(c, Vector2.from_angle(turn.angle() + PI + 2.5 * n / 9.0) * r * (0.6 + 0.4 * u)))
				floor_crack(arc_pts, 5.0, MARK_DEPTH, Color(colors[1], 1.0), al * (1.0 - u) * fade, 0.8)
		&"reaver":
			var path := _path(run)
			if path.size() >= 2:
				var d := _dir(run)
				var side := d.orthogonal()
				var pts := PackedVector2Array()
				for n in path.size():
					pts.append(to_screen(path[n]) + side * (noise(n, 3) - 0.5) * TRENCH)
				floor_crack(pts, TRENCH * 0.6, 4.0, Color(style().void_color, 1.0), 0.8 * al, 0.1)
				v.draw_polyline(pts, Color(colors[0], 0.5 * al), 2.0)
		&"judgment":
			_judgment_floor(run, colors, al)
		&"winter":
			var path := _path(run)
			var last := Vector2.INF
			for n in path.size():
				var at := to_screen(path[n])
				if last != Vector2.INF and at.distance_to(last) < TRAIL_EVERY:
					continue
				last = at
				floor_plate(at, 34.0, 34.0 * ArenaView.Y_SCALE, 3.0, Color(colors[0], 1.0), 0.55 * al)
				for s in [-1.0, 0.0, 1.0]:
					var foot := at + Vector2(float(s) * 20.0, float(s) * 4.0)
					var h := 28.0 + 18.0 * noise(n, int(s) + 5)
					solid_spike(foot, h, SPIKE_W, Color(colors[1], al), 1.0, float(s) * 2.0)
