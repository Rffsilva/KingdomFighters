extends "res://scripts/game/stages/might_parts.gd"
## The thrown Supers: Ragnarok Cleave and Axe Storm. Variants (VARIANTS in group_might.gd):
## - `ragnarok`: a giant crescent of force is raised over the caster through the wind-up, then rolls ahead
##   upright with the shot, splitting the floor into a glowing rift behind it; a long scar stays.
## - `axes`: axes fan out behind the caster in the wind-up, then a whirl of axes spins round the shot (back ones
##   behind it), shedding blood drops; slash marks stay along its way.

const LOOK := &"might_volley"
const AFTER_TICKS := 120
## Ragnarok: the raised crescent's radius and how high over the feet; the rolling wave's size; the rift's width.
const CRESCENT := 170.0
## Ragnarok's rolling wave stays up this many ticks after the shot ends; its scar glows this wide and as bright.
const WAVE_LINGER := 40.0
const SCAR_RIM := 5.0
const CRESCENT_LIFT := 150.0
const WAVE := 120.0
const RIFT_W := 14.0
## Axe Storm: axes in the whirl, its radius and height, turns a tick; the axes' size; slash marks along the way.
const AXES := 4
const WHIRL := 96.0
const WHIRL_LIFT := 50.0
const WHIRL_SPIN := 0.35
const AXE := 88.0
const SLASH_EVERY := 55.0
## Every picture is at most this many times the hit's half width: the whirl's radius, an axe, the rolling wave, the raised crescent.
const WHIRL_PER_HALF := 1.2
const AXE_PER_HALF := 1.8
const WAVE_PER_HALF := 1.8
const CRESCENT_PER_HALF := 2.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var s := shot(run)
	if run.v == &"ragnarok":
		if s.seen and s.alive:
			_rift(s.from, s.pos, run, al)
		elif int(run.at) < run.action.startup:
			ring(ground(feet, flat_dir(run) * 60.0), 50.0 * (1.4 - 0.4 * startup_share(run)), run.colors,
				al * startup_share(run), 3.0)
	elif s.seen and s.alive:
		shadow(s.pos, _whirl_r(run) * 0.9, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if int(run.at) >= run.action.startup + 2 or ended(run):
		return
	var u := ease_out(startup_share(run))
	if run.v == &"ragnarok":
		# The crescent raised overhead, growing through the wind-up.
		var c := feet - Vector2(0, CRESCENT_LIFT * (0.6 + 0.4 * u))
		var r := minf(CRESCENT * size_of(run), hit_half(run, CRESCENT) * CRESCENT_PER_HALF) * (0.5 + 0.5 * u)
		thick(lune(c, r, Vector2.UP, 0.35), side_vec(r * 0.08), run.colors[0], al * u, INK_HEAVY)
		thick(lune(c, r * 0.8, Vector2.UP, 0.12), side_vec(r * 0.03), run.colors[1], 0.8 * al * u, 0.0)
	else:
		# The axes fanned out behind the caster's shoulders.
		var back := -ahead(run)
		for k in count(AXES):
			var ang := (float(k) / (AXES - 1) - 0.5) * 2.2
			var d := Vector2.UP.rotated(ang)
			var c := feet - Vector2(0, ArenaView.RIG.shoulder_height) + back * 14.0 + d * 44.0 * u
			axe(c, d, _axe_size(run), run.colors, al * u)


func draw_air(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen:
		return
	if not s.alive:
		if run.v == &"ragnarok" and run.has("shot_end"):
			var t := float(tick() - int(run.shot_end))
			var keep := clampf(1.0 - t / WAVE_LINGER, 0.0, 1.0)
			if keep > 0.0:
				_wave(run, s, al * keep)
		return
	if run.v == &"ragnarok":
		_wave(run, s, al)
	else:
		_whirl(run, s, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen:
		return
	var st := style()
	var from: Vector2 = s.from
	var to: Vector2 = s.pos
	if run.v == &"ragnarok":
		floor_crack(PackedVector2Array([from, to]), RIFT_W, RIFT_W * 0.8, st.void_color, al, 0.7)
		v.draw_line(from, to, Color(lit_tone(run.colors[1]), 0.9 * al), SCAR_RIM)
		return
	var n := int(from.distance_to(to) / SLASH_EVERY)
	var side := flat_dir(run).orthogonal()
	for k in n:
		var c := from.lerp(to, (k + 0.5) / maxf(n, 1))
		var tilt := side.rotated(0.6 * (noise(k, 4) - 0.5)) * 22.0
		floor_crack(PackedVector2Array([ground(c, -tilt), ground(c, tilt)]), 5.0, 3.0, st.health.darkened(0.3), al)


# --- Ragnarok Cleave ---

## The floor split behind the wave: a jagged glowing rift from where it left to where it is.
func _rift(from: Vector2, to: Vector2, run: Dictionary, al: float) -> void:
	var pts := PackedVector2Array()
	var n := maxi(int(from.distance_to(to) / 30.0), 1)
	var side := (to - from).normalized().orthogonal()
	for k in n + 1:
		var jag := (noise(k, int(run.seed)) - 0.5) * 16.0 * ArenaView.Y_SCALE
		pts.append(from.lerp(to, float(k) / n) + side * jag)
	if pts.size() > 1:
		floor_crack(pts, RIFT_W + 4.0, RIFT_W * 0.8, style().void_color, al, 0.0)
		v.draw_polyline(pts, Color(run.colors[1], al), 3.0)


## The wave of force: an upright crescent rolling ahead with the shot, its foot on the floor.
func _wave(run: Dictionary, s: Dictionary, al: float) -> void:
	var foot: Vector2 = s.pos
	var r := minf(WAVE * size_of(run), hit_half(run, WAVE) * WAVE_PER_HALF)
	shadow(foot, r * 0.5, al)
	var c := foot - Vector2(0, r * 0.55)
	var d := ahead(run)
	# The crescent faces the way it flies (seen from above, so it never goes edge on), thick, lit, over a floor pool.
	var outer := lune(c, r * 1.1, d, 0.3, 1.0)
	var inner := lune(c, r * 0.8, d, 0.1, 1.0)
	thick(outer, side_vec(r * 0.1), run.colors[0], 0.95 * al, INK_HEAVY)
	thick(inner, side_vec(r * 0.04), lit_tone(run.colors[1]), 0.95 * al, 0.0)
	speed_lines(c, -d, 4, 70.0, r * 0.8, al * 0.7, run.colors, int(run.seed))


# --- Axe Storm ---

## Axes whirling round the shot, back ones dimmer (drawn first), blood shed from the edges.
func _whirl_r(run: Dictionary) -> float:
	return minf(WHIRL, hit_half(run, WHIRL) * WHIRL_PER_HALF)


func _axe_size(run: Dictionary) -> float:
	return minf(AXE * size_of(run), hit_half(run, AXE) * AXE_PER_HALF)


func _whirl(run: Dictionary, s: Dictionary, al: float) -> void:
	var foot: Vector2 = s.pos
	var whirl := _whirl_r(run)
	var axe_s := _axe_size(run)
	var turn := float(s.age) * WHIRL_SPIN
	var c := foot - Vector2(0, WHIRL_LIFT)
	var order := []
	for k in count(AXES):
		var ang := turn + TAU * k / AXES
		order.append([sin(ang), ang])
	order.sort_custom(func(a, b): return a[0] < b[0])
	solid_loop(c, whirl * 1.05, whirl * 1.05 * ArenaView.Y_SCALE, 0.0, 6.0, run.colors[1], al * 0.8)
	for e in order:
		var ang: float = e[1]
		var p := c + Vector2(cos(ang) * whirl, sin(ang) * whirl * ArenaView.Y_SCALE)
		var spin := Vector2.from_angle(ang * 3.0)
		var dim := 0.6 if e[0] < 0.0 else 1.0
		wash(p, axe_s * 0.55, Color(run.colors[1], 0.25 * al * dim))
		axe(p, spin, axe_s, run.colors, al * dim, ang * 2.0)
	for k in 3:
		var drop := c + Vector2(cos(turn * 2.0 + k * 2.1) * whirl * 1.3, 10.0 + 6.0 * k)
		solid_ball(drop, 3.5, style().health, 0.8 * al, false)
