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
const SWORD_SPIN := 0.42
## The sand spiral behind the titan: arcs laid along the path and their size.
const SAND_ARCS := 7
const SAND_R := 34.0
## The quake: crater ticks, slabs flung.
const QUAKE_TICKS := 18
const QUAKE_SLABS := 10
## The tornado: rings, its height, the bottom and top radius (share of the reach), blade ticks per ring.
const RINGS := 5
const CONE_H := 170.0
const CONE_BOTTOM := 0.45
const CONE_TOP := 1.05
const RING_BLADES := 4
const CONE_SPIN := 0.35
## The whirlwind: wind curls, axes and their size, radius (px; it has no area).
const CURLS := 3
const AXES := 3
const AXE := 34.0
const WHIRL_R := 70.0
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
	var n := SAND_ARCS if run.v != &"whirlwind" else 3
	for k in n:
		var c := origin + span * (k + 0.5) / n
		v.draw_set_transform(c, k * 1.3, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, SAND_R, 0.0, 4.2, 14, Color(style().ink, 0.4 * al), 7.0)
		v._arc(Vector2.ZERO, SAND_R, 0.0, 4.2, 14, Color(sand, 0.6 * al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if run.v == &"titan":
		ring(feet, maxf(float(run.reach), 100.0) * 0.9, [style().ink, sand], al * 0.6, 6.0)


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
		v.draw_set_transform(c, k * 1.3 - tick() * 0.1, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, SAND_R, 0.0, 4.2, 14, Color(style().ink, 0.5 * al), 8.0)
		v._arc(Vector2.ZERO, SAND_R, 0.0, 4.2, 14, Color(sand, al), 4.0)
		v.draw_set_transform(Vector2.ZERO)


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
		v.draw_polyline(sweep, Color(run.colors[1], 0.6 * al * out), 6.0)
		blade(base, tip - base, (tip - base).length(), SWORD_W * sz, run.colors, al * out)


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
		var w := 7.0 - 3.0 * u
		for h in halves(0.0, TAU, not back):
			v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, r, h[0], h[1], 24, Color(style().ink, 0.75 * al * out), w + 4.0)
			v._arc(Vector2.ZERO, r, h[0], h[1], 24, Color(colors[0], al * out), w)
			v._arc(Vector2.ZERO, r, h[0], h[1], 24, Color(colors[1], 0.7 * al * out), maxf(1.5, w * 0.35))
			v.draw_set_transform(Vector2.ZERO)
		# Blade ticks riding the ring.
		for b in RING_BLADES:
			var ang := turn + TAU * b / RING_BLADES
			if (sin(ang) >= 0.0) == back:
				continue
			var p := c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * r
			var tang := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
			inked(lune(p, 16.0 - 5.0 * u, tang, 0.35), Color(style().bone.lerp(colors[0], 0.3), al * out), INK_FINE)


# --- Whirlwind ---

func _whirl(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var grow := ease_out(startup_share(run))
	var out := 1.0 if at < a.startup + a.active else clampf(1.0 - float(at - a.startup - a.active) / 6.0, 0.0, 1.0)
	var colors: Array = run.colors
	var turn := float(at) * 0.5
	if back:
		_path_spiral(run, feet, al * 0.7)
		shadow(feet, WHIRL_R * 0.7, al * grow * out)
	# Wind curls: rising spiral strokes round the body.
	for k in CURLS:
		var pts_b := PackedVector2Array()
		for n in 13:
			var u := float(n) / 12.0
			var ang := turn + TAU * k / CURLS + u * 3.4
			var r := WHIRL_R * (0.55 + 0.45 * u) * grow
			var p := feet + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE - WHIRL_H * u * grow)
			if (sin(ang) >= 0.0) != back:
				pts_b.append(p)
			elif pts_b.size() > 1:
				band_polyline(pts_b, Color(colors[1], 0.85 * al * out), 4.0, 3.0, 0.6)
				pts_b = PackedVector2Array()
			else:
				pts_b = PackedVector2Array()
		if pts_b.size() > 1:
			band_polyline(pts_b, Color(colors[1], 0.85 * al * out), 4.0, 3.0, 0.6)
	# Axe heads circling at waist height.
	for k in AXES:
		var ang := turn * 1.3 + TAU * k / AXES
		if (sin(ang) >= 0.0) == back:
			continue
		var foot := ground(feet, Vector2.from_angle(ang) * WHIRL_R * grow)
		shadow(foot, 10.0, al * out)
		var p := foot - Vector2(0, ArenaView.RIG.hip_height + 8.0)
		var tang := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
		axe(p, -Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE).normalized().rotated(0.3), AXE * size_of(run), colors, al * out)
		v.draw_line(p, p - tang * 40.0, Color(colors[1], 0.5 * al * out), 3.0)
