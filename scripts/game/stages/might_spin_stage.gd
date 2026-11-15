extends "res://scripts/game/stages/might_parts.gd"
## The spinning advances: Titan of the Arena, Spinning Titan and Whirlwind. Variants (VARIANTS in
## group_might.gd):
## - `titan`: two giant greatswords windmill round the caster at waist height over their shadows, a sand spiral
##   trails behind; the Titan Quake throws a sand crater out to its reach; sand scars stay.
## - `tornado`: a cone of spinning rings stands round the caster (back halves behind it, front halves before
##   it), blade ticks on every ring; a spiral scar is cut along the path.
## - `whirlwind`: wind curls wrap the caster and three axe heads circle it; a swirl of scuffs stays.

const LOOK := &"might_spin"
const AFTER_TICKS := 110
## Greatswords: how many, their height over the floor, length (share of the reach), width, turns a tick.
const SWORDS := 2
const SWORD_LIFT := 26.0
const SWORD_LEN := 1.0
const SWORD_W := 26.0
const TITAN_AXE := 80.0
const SWORD_SPIN := 0.42
## The sand spiral behind the titan: arcs laid along the path and their size.
const SAND_ARCS := 7
const SAND_R := 34.0
## An arc's sweep (radians), width and depth.
const SAND_SWEEP := 4.2
const SAND_W := 8.0
const SAND_DEPTH := 3.0
## The quake: crater ticks, slabs flung.
const QUAKE_TICKS := 18
const QUAKE_SLABS := 10
## The tornado: rings, its height, the bottom and top radius (share of the reach), blade ticks per ring.
const RINGS := 3
const CONE_H := 170.0
const CONE_BOTTOM := 0.45
const CONE_TOP := 1.05
const RING_BLADES := 2
const CONE_SPIN := 0.35
## The whirlwind: wind curls, axes and their size, radius (px; it has no area).
const CURLS := 3
const AXES := 3
const AXE := 60.0
const WHIRL_R := 70.0
## The whirl is at most this share of the hit's radius.
const WHIRL_FIT := 0.9
const WHIRL_H := 90.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"titan":
			_titan_floor(run, feet, al)
			_swords(run, feet, al, true)
		&"tornado":
			_path_spiral(run, feet, al)
			_cone(run, feet, al, true)
		_:
			_whirl(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"titan":
			_swords(run, feet, al, false)
		&"tornado":
			_cone(run, feet, al, false)
		_:
			_whirl(run, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var origin := to_screen(run.origin)
	var feet := to_screen(run.pos)
	var span := feet - origin
	var sand := style().grace_pale.lerp(run.colors[0], 0.4)
	if run.v != &"tornado":
		return
	var n := SAND_ARCS
	for k in n:
		var c := origin + span * (k + 0.5) / n
		_sand_arc(c, k * 1.3, sand, al * 0.7)


## One arc of the sand spiral, turned `rot`, scored into the floor (a crack with a lit lip).
func _sand_arc(c: Vector2, rot: float, sand: Color, al: float) -> void:
	var pts := PackedVector2Array()
	for n in 11:
		pts.append(ground(c, Vector2.from_angle(rot + SAND_SWEEP * n / 10.0) * SAND_R))
	band_polyline(pts, Color(lit_tone(sand), 0.5 * al), SAND_W, 0.0, 0.0)


# --- Titan of the Arena ---

func _titan_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var sand := style().grace_pale.lerp(colors[0], 0.4)
	if part(run) == 0:
		wash(feet, maxf(float(run.reach), 100.0), Color(sand, 0.12 * al))
		reach_ring(feet, run, al * 0.7)
		_path_spiral(run, feet, al)
		return
	# The Titan Quake: a sand crater ringing out, slabs and dust thrown.
	var u := clampf(float(int(run.at) + 1) / (run.action.startup + QUAKE_TICKS), 0.0, 1.0)
	var reach := maxf(float(run.reach), 100.0)
	wash(feet, reach, Color(sand, 0.25 * al * (1.0 - u)))
	ring(feet, reach * ease_out(u), [colors[0], sand], al * (1.0 - u * 0.5), 7.0)
	for k in count(QUAKE_SLABS):
		var ang := TAU * (k + noise(int(run.seed), k)) / QUAKE_SLABS
		var c := ground(feet, Vector2.from_angle(ang) * reach * (0.4 + 0.5 * ease_out(u)))
		slab(c, 22.0, ang, 30.0 * sin(PI * u), al * (1.0 - u * u), colors[0])
	dust(feet, reach, u, al, int(run.seed), 10)


## A sand spiral laid along the path from where the run began.
func _path_spiral(run: Dictionary, feet: Vector2, al: float) -> void:
	var origin := to_screen(run.origin)
	var span := feet - origin
	if span.length() < 6.0:
		return
	var sand := style().grace_pale.lerp(run.colors[0], 0.4)
	var n := SAND_ARCS
	for k in n:
		var c := origin + span * (k + 0.5) / n
		_sand_arc(c, k * 1.3 - tick() * 0.1, sand, al)


## The windmill of greatswords: the ones whose tip lies behind the caster under it, the rest over it.
func _swords(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var reach := maxf(float(run.reach), 100.0)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 6.0, 0.0, 1.0)
	var turn := float(at) * SWORD_SPIN
	var sz := size_of(run)
	for k in SWORDS:
		var ang := turn + TAU * k / SWORDS
		var dir := Vector2.from_angle(ang)
		var tip_foot := ground(feet, dir * reach * SWORD_LEN * grow)
		if behind(tip_foot, feet) != back:
			continue
		var base := ground(feet, dir * 14.0) - Vector2(0, SWORD_LIFT)
		var tip := tip_foot - Vector2(0, SWORD_LIFT)
		v.draw_line(ground(feet, dir * 14.0), tip_foot, Color(style().ink, ArenaView.Y_SCALE * SHADOW_ALPHA * al * out), SWORD_W * 0.6)
		# A sweep of motion behind the blade.
		var sweep := PackedVector2Array()
		for n in 6:
			sweep.append(ground(feet, Vector2.from_angle(ang - 0.15 * n) * reach * 0.85 * grow) - Vector2(0, SWORD_LIFT))
		band_polyline(sweep, Color(run.colors[1], 0.7 * al * out), 12.0, 3.0, 0.6)
		blade(base, tip - base, (tip - base).length(), SWORD_W * sz, run.colors, al * out)
		axe(tip, Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE), TITAN_AXE * sz, run.colors, al * out, float(at) * 0.3)


# --- Spinning Titan ---

## A cone of rings round the caster: each ring's back half under the body, its front half over it.
func _cone(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var reach := maxf(float(run.reach), 90.0)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 8.0, 0.0, 1.0)
	var colors: Array = run.colors
	if back:
		reach_ring(feet, run, al * 0.7)
		shadow(feet, reach * CONE_BOTTOM, al * grow * out)
	for k in RINGS:
		var u := float(k) / (RINGS - 1)
		var r := reach * lerpf(CONE_BOTTOM, CONE_TOP, u) * (0.4 + 0.6 * grow)
		var c := feet - Vector2(0, CONE_H * u * grow)
		var turn := float(at) * CONE_SPIN * (1.0 + 0.3 * k)
		var w := 13.0 - 5.0 * u
		solid_loop(c, r, r * ArenaView.Y_SCALE, 0.0, w, colors[0], al * out, RING_PART_FAR if back else RING_PART_NEAR)
		# Blade ticks riding the ring.
		for b in RING_BLADES:
			var ang := turn + TAU * b / RING_BLADES
			if (sin(ang) >= 0.0) == back:
				continue
			var p := c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * r
			var tang := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
			thick(lune(p, 34.0 - 8.0 * u, tang, 0.4), side_vec(8.0), style().bone.lerp(colors[0], 0.3), al * out, INK)
			drop_shadow(feet + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * r, CONE_H * u * grow, 26.0, al * out * 0.6)


# --- Whirlwind ---

func _whirl(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var whirl_r := minf(WHIRL_R, hit_radius(run, WHIRL_R) * WHIRL_FIT)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 6.0, 0.0, 1.0)
	var colors: Array = run.colors
	var turn := float(at) * 0.5
	if back:
		_path_spiral(run, feet, al * 0.7)
		shadow(feet, whirl_r * 0.7, al * grow * out)
	# Wind curls: rising spiral strokes round the body.
	for k in CURLS:
		var pts_b := PackedVector2Array()
		for n in 13:
			var u := float(n) / 12.0
			var ang := turn + TAU * k / CURLS + u * 3.4
			var r := whirl_r * (0.55 + 0.45 * u) * grow
			var p := feet + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE - WHIRL_H * u * grow)
			if (sin(ang) >= 0.0) != back:
				pts_b.append(p)
			elif pts_b.size() > 1:
				band_polyline(pts_b, Color(colors[1], 0.9 * al * out), 10.0, 3.0, 0.6)
				pts_b = PackedVector2Array()
			else:
				pts_b = PackedVector2Array()
		if pts_b.size() > 1:
			band_polyline(pts_b, Color(colors[1], 0.9 * al * out), 10.0, 3.0, 0.6)
	# Axe heads circling at waist height.
	for k in AXES:
		var ang := turn * 1.3 + TAU * k / AXES
		if (sin(ang) >= 0.0) == back:
			continue
		var foot := ground(feet, Vector2.from_angle(ang) * whirl_r * grow)
		drop_shadow(foot, ArenaView.RIG.hip_height + 8.0, 22.0, al * out)
		var p := foot - Vector2(0, ArenaView.RIG.hip_height + 8.0)
		var tang := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
		axe(p, -Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE).normalized().rotated(0.3), AXE * size_of(run), colors, al * out, turn * 2.0 + k)
		v.draw_line(p, p - tang * 40.0, Color(colors[1], 0.5 * al * out), 3.0)
