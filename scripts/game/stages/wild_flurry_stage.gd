extends "res://scripts/game/stages/wild_parts.gd"
## The flurries (Barrage, Hundred Hands of Heaven, Hundred Hand Prayer, Hundred Hand Slap, Pressure Points,
## Lightning Legs) and their finishers: one ghost limb a hit flies from the caster onto the prey, each its own
## silhouette by mode (fists, palms, a halo of hands of light, slapping hands, lit pressure points joined by
## meridians, kicks fanning out), each with a shadow on the floor; the finisher is one giant limb (a great fist,
## a burning palm, praying hands, a seal), a shock ring on the floor under the prey; prints and cracks stay.

const LOOK := &"wild_flurry"
const AFTER_TICKS := 90
## The prey is locked within this many px, else a spot this far ahead.
const LOCK_PX := 260.0
const AHEAD_PX := 90.0
## A limb's size, its life in ticks, how far round the prey's chest the strikes land (px), how far it starts
## from the caster's shoulder.
const LIMB := 44.0
const LIMB_LIFE := 12
const SPREAD := 56.0
const LAUNCH := 24.0
## The finisher's limb times a limb, and its shock ring on the floor (px).
const GREAT := 2.3
const SHOCK := 150.0
const SHOCK_TICKS := 16
## The halo of hands of light: hands on it, its width and height (px), its centre's height over the feet.
const HALO_HANDS := 10
const HALO_W := 58.0
const HALO_H := 170.0
const HALO_LIFT := 96.0
## The pressure points on the prey's body (unit offsets: x across, y up from the feet, times POINT_SCALE).
const POINTS := [Vector2(0.0, 58.0), Vector2(-14.0, 48.0), Vector2(14.0, 48.0), Vector2(0.0, 38.0),
	Vector2(-10.0, 26.0), Vector2(10.0, 26.0), Vector2(0.0, 16.0), Vector2(-16.0, 34.0), Vector2(16.0, 34.0)]
const POINT_R := 8.0
## The points' chart: offsets times this, and the standing frame round the prey (px).
const POINT_SCALE := 1.35
const CHART_W := 62.0
const CHART_H := 100.0
## Kicks fanning out (legs): the fan's half angle and the arc's radius (px).
const FAN := 0.9
const KICK_ARC := 70.0
## A slap's smack star (px).
const SMACK := 24.0
## The blur: ghost limbs fanned in front of the caster through the flurry, the fan's radius (px) and half angle.
const BLUR_GHOSTS := 7
const BLUR_RADIUS := 70.0
const BLUR_FAN := 0.8


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX, AHEAD_PX)


func _finishing(run: Dictionary) -> bool:
	return part(run) != &""


## The strikes of the head part now: [k, u 0..1] for each limb in flight.
func _strikes(run: Dictionary) -> Array:
	var a: ActionData = run.action
	var out := []
	if _finishing(run) or int(run.ended) >= 0:
		return out
	var every := maxi(a.rehit_interval, 2)
	var since := since_active(run)
	if since < 0:
		return out
	var last := since / every
	for k in range(maxi(0, last - LIMB_LIFE / every - 1), last + 1):
		var age := since - k * every
		if age >= 0 and age < LIMB_LIFE and k * every < a.active:
			out.append([k, float(age) / LIMB_LIFE])
	return out


## Where strike k lands round the prey's chest (screen).
func _spot(run: Dictionary, k: int, prey_chest: Vector2) -> Vector2:
	var ang := TAU * noise(int(run.seed) + k, 17)
	var r := SPREAD * sqrt(noise(k, int(run.seed) + 19))
	return prey_chest + Vector2(cos(ang), sin(ang) * 0.8) * r


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var pf := prey_feet(run)
	var m := mode(run)
	# Shadows of the limbs in flight on the floor, under the line from caster to prey.
	for s in _strikes(run):
		var p := _limb_at(run, feet, pf, s[0], s[1])
		shadow(p + Vector2(0, chest(Vector2.ZERO).y * -1.0), LIMB * 0.45 * g, al * (1.0 - s[1]))
	if m == &"halo":
		_halo(run, feet, al, g)
	if m == &"points" and int(run.target) >= 0:
		# A ring on the floor round the prey's feet while the points are struck.
		floor_ring(pf, 46.0 * g, Color(colors[0], 0.6 * al), 2.5)
	if _finishing(run):
		_finisher_floor(run, pf, al, g)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.pos)
	var pf := prey_feet(run)
	var m := mode(run)
	if m == &"points":
		_points(run, pf, al, g)
	elif m != &"halo" and not _finishing(run) and int(run.ended) < 0 and since_active(run) >= 0:
		_blur(run, feet, pf, al, g)
	for s in _strikes(run):
		var k: int = s[0]
		var u: float = s[1]
		var p := _limb_at(run, feet, pf, k, u)
		var fade := al * (1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0))
		var dir := (_spot(run, k, chest(pf)) - chest(feet)).normalized()
		_limb(m, p, LIMB * g, dir, colors, fade, k, u)
	if _finishing(run) and int(run.ended) < 0:
		_finisher(run, feet, pf, al, g)


## The blur of the flurry: faint ghost limbs fanned in front of the caster, sliding round the fan.
func _blur(run: Dictionary, feet: Vector2, pf: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var c := chest(feet)
	var aim := (chest(pf) - c).normalized() if chest(pf).distance_to(c) > 4.0 else screen_dir(int(run.facing))
	for n in count(BLUR_GHOSTS):
		var u := fmod(float(n) / BLUR_GHOSTS + tick() * 0.09, 1.0)
		var ang := -BLUR_FAN + 2.0 * BLUR_FAN * u
		var dir := aim.rotated(ang)
		var p := c + dir * BLUR_RADIUS * g * (0.8 + 0.3 * sin(u * PI))
		_limb(mode(run), p, LIMB * 0.8 * g, dir, colors, al * 0.35 * sin(u * PI), n, 0.6)


## Where limb k is at u (screen): flies out of the caster's shoulder to its spot, then holds.
func _limb_at(run: Dictionary, feet: Vector2, pf: Vector2, k: int, u: float) -> Vector2:
	var to := _spot(run, k, chest(pf))
	var from := chest(feet) + (to - chest(feet)).normalized() * LAUNCH
	if mode(run) == &"halo":
		from = _halo_hand(feet, k % HALO_HANDS)
	if mode(run) == &"legs":
		# A kick sweeps an arc in front at its own angle of the fan.
		var dir := screen_dir(int(run.facing))
		var ang := -FAN + 2.0 * FAN * noise(k, int(run.seed) + 23)
		var sweep := ang + (1.0 - ease_out(minf(u * 2.0, 1.0))) * 0.9 * (1.0 if k % 2 == 0 else -1.0)
		return chest(feet) + dir.rotated(sweep) * KICK_ARC * grand(run)
	return from.lerp(to, ease_out(minf(u * 2.2, 1.0)))


## One limb by mode at `p`, `size` px, along `dir`.
func _limb(m: StringName, p: Vector2, size: float, dir: Vector2, colors: Array, al: float, k: int, u: float) -> void:
	if al <= 0.01:
		return
	# Speed lines behind it while it flies.
	if u < 0.45:
		for n in 3:
			var off := dir.orthogonal() * (n - 1) * size * 0.3
			band_line(p - dir * size * 0.6 + off, p - dir * size * (1.6 + 0.4 * n) + off, Color(colors[0], 0.7 * al), 2.5, 2.0, 0.5)
	match m:
		&"fists":
			fist(p, size, dir, colors[0], al)
		&"palms":
			palm(p, size * 1.2, dir.rotated(-0.5 if k % 2 == 0 else 0.5), colors[0], al)
		&"halo":
			palm(p, size * 1.1, dir, Color(colors[0], 0.9), al)
		&"slaps":
			# Side-on hands swinging across, a smack star where they land.
			var sw := dir.rotated((1.0 - u) * (1.4 if k % 2 == 0 else -1.4))
			palm(p, size * 1.25, sw.orthogonal() * (1.0 if k % 2 == 0 else -1.0), colors[0], al)
			if u > 0.4 and u < 0.8:
				star(p + dir * size * 0.5, SMACK * (1.4 - u), 6, Color(colors[1], al), Color(colors[0], al), k * 0.7, 2.5)
		&"points":
			# A needle of light flies into its point.
			band_line(p - dir * size * 0.9, p, Color(colors[1], al), 3.0, 3.0, 0.8)
			v._facet(p, 4.0, Color(colors[0], al))
		&"legs":
			var tangent := dir.orthogonal() * (1.0 if k % 2 == 0 else -1.0)
			foot_shape(p, size * 1.3, tangent.lerp(dir, 0.5), colors[0], al)
		_:
			fist(p, size, dir, colors[0], al)


# --- The halo of hands (Hundred Hand Prayer) ---

func _halo_hand(feet: Vector2, k: int) -> Vector2:
	var ang := TAU * k / HALO_HANDS - PI * 0.5
	return feet - Vector2(0, HALO_LIFT) + Vector2(cos(ang) * HALO_W, sin(ang) * HALO_H * 0.5)


## A mandorla of hands of light standing behind the caster (its foot just behind the feet: under the body).
func _halo(run: Dictionary, feet: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var rise := ease_out(startup_share(run)) if part(run) == &"" else 1.0
	var c := feet - Vector2(0, HALO_LIFT * rise)
	var pts := PackedVector2Array()
	for n in 24:
		var ang := TAU * n / 24.0
		pts.append(c + Vector2(cos(ang) * HALO_W * g, sin(ang) * HALO_H * 0.5 * g) * rise)
	pts.append(pts[0])
	v.draw_polyline(pts, Color(style().ink, 0.6 * al), 9.0)
	v.draw_polyline(pts, Color(colors[0], al), 5.0)
	v.draw_polyline(pts, Color(colors[1], al), 1.5)
	var flying := {}
	for s in _strikes(run):
		flying[int(s[0]) % HALO_HANDS] = true
	for k in count(HALO_HANDS):
		if flying.has(k):
			continue
		var at := c + (_halo_hand(feet, k) - (feet - Vector2(0, HALO_LIFT))) * g * rise
		var out := (at - c).normalized()
		palm(at, LIMB * 0.8 * g * rise, out, Color(colors[0], 0.85), al)


# --- The pressure points (Pressure Points) ---

func _points(run: Dictionary, pf: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var lit := POINTS.size() if _finishing(run) else 0
	if not _finishing(run):
		lit = clampi((since_active(run) + 1) * POINTS.size() / maxi(a.active, 1), 0, POINTS.size())
	if int(run.ended) >= 0 or lit <= 0:
		return
	# The chart: a tall frame standing round the prey, each lit point drawn out to it.
	var mid := pf - Vector2(0, CHART_H * 0.5 * g)
	var frame := PackedVector2Array()
	for n in 21:
		var ang := TAU * n / 20.0
		frame.append(mid + Vector2(cos(ang) * CHART_W * g, sin(ang) * CHART_H * 0.5 * g))
	v.draw_polyline(frame, Color(style().ink, 0.5 * al), 6.0)
	v.draw_polyline(frame, Color(colors[0], 0.8 * al), 2.5)
	var prev := Vector2.ZERO
	for k in lit:
		var p := pf - Vector2(-POINTS[k].x, POINTS[k].y) * POINT_SCALE
		var ang2 := (p - mid).angle()
		var out := mid + Vector2(cos(ang2) * CHART_W * g, sin(ang2) * CHART_H * 0.5 * g)
		band_line(p, out, Color(colors[1], 0.6 * al), 1.5, 2.0, 0.5)
		if k > 0:
			band_line(prev, p, Color(colors[0], 0.8 * al), 2.0, 2.0, 0.6)
		prev = p
	for k in lit:
		var p := pf - Vector2(-POINTS[k].x, POINTS[k].y) * POINT_SCALE
		var flare := 1.6 if _finishing(run) else 1.0
		v._facet(p, POINT_R * 1.7 * flare * g, Color(style().ink, 0.7 * al))
		v._facet(p, POINT_R * flare * g, Color(colors[0], al))
		v._facet(p, POINT_R * 0.45 * g, Color(colors[1], al))


# --- The finisher ---

func _finisher_floor(run: Dictionary, pf: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var since := since_active(run)
	var m := mode(run)
	if m == &"points" or m == &"halo":
		# A seal on the floor under the prey: a ring of runes binding it.
		var u := ease_out(float(int(run.at) + 1) / 8.0)
		floor_ring(pf, 86.0 * g * u, Color(colors[0], al), 4.0)
		floor_ring(pf, 64.0 * g * u, Color(colors[1], 0.8 * al), 2.0)
		for n in 8:
			var ang := TAU * n / 8.0 + tick() * 0.02
			rune(ground(pf, Vector2.from_angle(ang) * 75.0 * g * u), 16.0 * g, int(run.seed) + n, colors[0], al, true)
		return
	if since < 0:
		return
	var u := clampf(float(since) / SHOCK_TICKS, 0.0, 1.0)
	floor_ring(pf, SHOCK * g * ease_out(u), Color(colors[0], al * (1.0 - u)), 5.0)
	floor_ring(pf, SHOCK * 0.6 * g * ease_out(u), Color(colors[1], al * (1.0 - u)), 2.5)
	cracks(pf, SHOCK * 0.7 * g, 6, int(run.seed), colors[0], al * (1.0 - u * 0.5), ease_out(u * 2.0))


func _finisher(run: Dictionary, feet: Vector2, pf: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var m := mode(run)
	var u := clampf(float(int(run.at) + 1) / (a.startup + a.active), 0.0, 1.0)
	var fade := al * (1.0 - clampf(float(int(run.at) - a.startup - a.active) / 10.0, 0.0, 1.0))
	var to := chest(pf)
	var dir := (to - chest(feet)).normalized() if to.distance_to(chest(feet)) > 4.0 else screen_dir(int(run.facing))
	var p := chest(feet).lerp(to, ease_out(u))
	var size := LIMB * GREAT * g
	match m:
		&"halo":
			# Praying hands rise over the caster, then a mark lights over the prey.
			var top := feet - Vector2(0, HALO_H + 40.0 * ease_out(u))
			shadow(feet, size * 0.5, fade)
			palm(top + Vector2(-size * 0.2, 0), size * 0.8, Vector2.UP.rotated(0.12), colors[0], fade)
			palm(top + Vector2(size * 0.2, 0), size * 0.8, Vector2.UP.rotated(-0.12), colors[1], fade)
			star(to - Vector2(0, 40), 22.0 * g * ease_out(u), 4, Color(style().mark, fade), Color(style().mark_core, fade), 0.0, 3.0)
		&"points":
			for n in 6:
				var ang := TAU * n / 6.0 + u * 2.0
				band_line(to + Vector2.from_angle(ang) * 50.0 * g, to + Vector2.from_angle(ang) * (50.0 - 30.0 * u) * g,
					Color(colors[0], fade), 4.0)
		&"legs":
			foot_shape(p, size * 1.2, dir, colors[0], fade)
		&"palms", &"slaps":
			palm(p, size * 1.1, dir, colors[0], fade)
			if u > 0.6:
				star(to + dir * 10.0, SMACK * 2.0 * g, 8, Color(colors[0], fade), Color(colors[1], fade), 0.0, 3.0)
		_:
			fist(p, size, dir, colors[0], fade)
			if u > 0.6:
				star(to + dir * 10.0, SMACK * 2.0 * g, 8, Color(colors[0], fade), Color(colors[1], fade), 0.0, 3.0)
	if since_active(run) == 0:
		light(to, SHOCK * g, colors[0])


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var pf := prey_feet(run)
	var g := grand(run)
	var m := mode(run)
	cracks(pf, SHOCK * 0.45 * g, 5, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.6)
	if m == &"palms" or m == &"slaps" or m == &"halo":
		# Palm prints pressed into the floor round the prey.
		for k in 4:
			var at := ground(pf, Vector2.from_angle(TAU * noise(k, int(run.seed) + 31)) * (30.0 + 30.0 * noise(k, 33)))
			on_floor(at)
			palm(Vector2.ZERO, LIMB * 0.9 * g, Vector2.from_angle(TAU * noise(k, 35)), Color(colors[0], 0.45), al)
			upright()
	elif m == &"points":
		floor_ring(pf, 44.0 * g, Color(colors[0], 0.6 * al), 2.0)
