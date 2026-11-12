extends "res://scripts/game/stages/might_parts.gd"
## The thrown Supers: Ragnarok Cleave and Axe Storm. Variants (VARIANTS in group_might.gd):
## - `ragnarok`: a giant crescent of force is raised over the caster through the wind-up, then rolls ahead
##   upright with the shot, splitting the floor into a glowing rift behind it; a long scar stays.
## - `axes`: axes fan out behind the caster in the wind-up, then a whirl of axes spins round the shot (back ones
##   behind it), shedding blood drops; slash marks stay along its way.

const LOOK := &"might_volley"
const AFTER_TICKS := 120
## Ragnarok: the raised crescent's radius and how high over the feet; the rolling wave's size; the rift's width.
const CRESCENT := 120.0
const CRESCENT_LIFT := 150.0
const WAVE := 110.0
const RIFT_W := 14.0
## Axe Storm: axes in the whirl, its radius and height, turns a tick; the axes' size; slash marks along the way.
const AXES := 5
const WHIRL := 46.0
const WHIRL_LIFT := 50.0
const WHIRL_SPIN := 0.35
const AXE := 34.0
const SLASH_EVERY := 55.0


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
		shadow(s.pos, WHIRL * 0.9, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if int(run.at) >= run.action.startup + 2 or ended(run):
		return
	var u := ease_out(startup_share(run))
	if run.v == &"ragnarok":
		# The crescent raised overhead, growing through the wind-up.
		var c := feet - Vector2(0, CRESCENT_LIFT * (0.6 + 0.4 * u))
		var r := CRESCENT * size_of(run) * (0.5 + 0.5 * u)
		inked(lune(c, r, Vector2.UP, r * 0.35), Color(run.colors[0], al * u), INK_HEAVY)
		inked(lune(c, r * 0.8, Vector2.UP, r * 0.12), Color(run.colors[1], 0.8 * al * u), 0.0)
	else:
		# The axes fanned out behind the caster's shoulders.
		var back := -ahead(run)
		for k in count(AXES):
			var ang := (float(k) / (AXES - 1) - 0.5) * 2.2
			var d := Vector2.UP.rotated(ang)
			var c := feet - Vector2(0, ArenaView.RIG.shoulder_height) + back * 14.0 + d * 44.0 * u
			axe(c, d, AXE * size_of(run), run.colors, al * u)


func draw_air(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen or not s.alive:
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
		band_line(from, to, Color(st.void_color, 0.7 * al), RIFT_W * 0.7, 3.0, 0.6)
		return
	var n := int(from.distance_to(to) / SLASH_EVERY)
	var side := flat_dir(run).orthogonal()
	for k in n:
		var c := from.lerp(to, (k + 0.5) / maxf(n, 1))
		var tilt := side.rotated(0.6 * (noise(k, 4) - 0.5)) * 22.0
		band_line(ground(c, -tilt), ground(c, tilt), Color(st.health.darkened(0.3), 0.6 * al), 5.0, 2.0, 0.5)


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
		band_polyline(pts, Color(style().void_color, al), RIFT_W, 4.0, 0.8)
		v.draw_polyline(pts, Color(run.colors[1], al), 3.0)


## The wave of force: an upright crescent rolling ahead with the shot, its foot on the floor.
func _wave(run: Dictionary, s: Dictionary, al: float) -> void:
	var foot: Vector2 = s.pos
	var r := WAVE * size_of(run)
	shadow(foot, r * 0.5, al)
	var c := foot - Vector2(0, r * 0.55)
	var d := ahead(run)
	inked(lune(c, r, d, r * 0.3), Color(run.colors[0], 0.9 * al), INK_HEAVY)
	inked(lune(c + d * r * 0.1, r * 0.75, d, r * 0.1), Color(run.colors[1], 0.8 * al), 0.0)
	speed_lines(c, -d, 4, 70.0, r * 0.8, al * 0.7, run.colors, int(run.seed))


# --- Axe Storm ---

## Axes whirling round the shot, back ones dimmer (drawn first), blood shed from the edges.
func _whirl(run: Dictionary, s: Dictionary, al: float) -> void:
	var foot: Vector2 = s.pos
	var turn := float(s.age) * WHIRL_SPIN
	var c := foot - Vector2(0, WHIRL_LIFT)
	var order := []
	for k in count(AXES):
		var ang := turn + TAU * k / AXES
		order.append([sin(ang), ang])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for e in order:
		var ang: float = e[1]
		var p := c + Vector2(cos(ang) * WHIRL, sin(ang) * WHIRL * ArenaView.Y_SCALE)
		var spin := Vector2.from_angle(ang * 3.0)
		var dim := 0.6 if e[0] < 0.0 else 1.0
		axe(p, spin, AXE * size_of(run), run.colors, al * dim)
	for k in 3:
		var drop := c + Vector2(cos(turn * 2.0 + k * 2.1) * WHIRL * 1.3, 10.0 + 6.0 * k)
		v.draw_circle(drop, 3.5, Color(style().health, 0.8 * al))
