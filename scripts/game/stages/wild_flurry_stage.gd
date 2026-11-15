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
const LIMB := 66.0
const LIMB_LIFE := 18
## Strikes land this many px below the prey's chest, clear of the health bars.
const SPOT_SINK := 14.0
const SPREAD := 36.0
const LAUNCH := 24.0
## The finisher's limb times a limb, and its shock ring on the floor (px).
const GREAT := 2.3
const SHOCK := 100.0
const SHOCK_TICKS := 16
## The finisher of fists, palms and slaps: one big limb (the great fist, about 70 percent of its old size) flies in from
## the caster's side and lands this many px over the prey's feet (chest-to-feet, clear of the health bars), and is gone
## this many ticks after the strike starts.
const FIN_LAND_UP := 22.0
## Palms and slaps land several hands: count, size (times a limb), spread and depth spread (px), drop height (px),
## stagger, and how far below the feet line they land (px).
const FIN_HANDS := 5
const FIN_HAND := 0.8
const FIN_SPREAD := 52.0
const FIN_DEPTH := 14.0
const FIN_DROP := 40.0
const FIN_STAGGER := 0.12
const FIN_SINK := 10.0
const FIN_FADE_TICKS := 12
## The halo of hands of light: hands on it, its width and height (px), its centre's height over the feet.
const HALO_HANDS := 10
const HALO_W := 58.0
const HALO_H := 170.0
const HALO_LIFT := 96.0
## The seal on the floor under the prey (finisher of the halo and the points): its two rings and the runes' ring (px).
const SEAL_OUT := 56.0
const SEAL_IN := 40.0
const SEAL_RUNES := 48.0
## The pressure points on the prey's body (unit offsets: x across, y up from the feet, times POINT_SCALE).
const POINTS := [Vector2(0.0, 58.0), Vector2(-14.0, 48.0), Vector2(14.0, 48.0), Vector2(0.0, 38.0),
	Vector2(-10.0, 26.0), Vector2(10.0, 26.0), Vector2(0.0, 16.0), Vector2(-16.0, 34.0), Vector2(16.0, 34.0)]
const POINT_R := 8.0
## A lit point is a glowing star this many radii across.
const POINT_SPARK := 2.2
## The points' chart: offsets times this, and the standing frame round the prey (px).
const POINT_SCALE := 1.35
const CHART_W := 62.0
const CHART_H := 100.0
## Kicks fanning out (legs): the fan's half angle and the arc's radius (px).
const FAN := 0.9
const KICK_ARC := 70.0
## A slap's smack star (px).
const SMACK := 38.0
## The blur: ghost limbs fanned in front of the caster through the flurry, the fan's radius (px) and half angle.
const BLUR_GHOSTS := 9
const BLUR_RADIUS := 70.0
const BLUR_FAN := 0.8
## The kick's lightning trail width (px) and the pressure chart's stud height (px).
const LEG_BOLT_W := 9.0
const STUD_H := 12.0
## Fists and slaps (Barrage, Hundred Hand Slap) land as distinct hands from the prey's chest down to its feet: size
## share of LIMB, how far to each side (px) and the drop below the chest (px). Kicks stay lean, with no ghost blur.
const HANDS_SHARE := 0.7
const HANDS_SIDE := 44.0
const HANDS_DROP := 62.0
const LEGS_SHARE := 0.7
const LEGS_WASH := 0.5
## The finisher's great fists (Barrage): count, size (times a limb), spread (px), rows from the chest down to the feet.
const FIN_FISTS := 4
const FIN_FIST := 1.0
## The great fists fly this many times faster than the finisher clock, so they sit on the prey, not over the caster.
const FIN_FIST_SPEED := 2.6
const FIN_FIST_SIDE := 34.0
const FIN_FIST_DROP := 60.0
## The finisher kick (Lightning Legs): size times a limb.
const FIN_KICK := 1.35


func after_ticks() -> int:
	return AFTER_TICKS


## Every size of the flurry follows what it hits: the share of FIT_HALF the hit's half width is (the rung's scale
## when the Skill hits nothing), so a limb is as big as the blow and the picture stays on it.
const FIT_HALF := 40.0
## Of that, the share the flurry takes (the picture is a little narrower than the hit).
const FIT_SHARE := 0.65
const FIT_MIN := 0.4
const FIT_MAX := 1.4
func _g(run: Dictionary) -> float:
	if int(hit(run).kind) == HitShape.Kind.NONE:
		return grand(run)
	return clampf(hit_half(run) / FIT_HALF * FIT_SHARE, FIT_MIN, FIT_MAX)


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
	if mode(run) == &"fists" or mode(run) == &"slaps":
		# A column of landings, chest to feet, each hand its own place (k steps down the column by a stride that
		# visits every height before repeating) and swinging to either side.
		var row := float((k * 3) % 5) / 4.0
		var side := (noise(k, int(run.seed) + 19) - 0.5) * 2.0
		return prey_chest + Vector2(side * HANDS_SIDE, row * HANDS_DROP) * _g(run)
	var ang := TAU * noise(int(run.seed) + k, 17)
	var r := SPREAD * sqrt(noise(k, int(run.seed) + 19))
	return prey_chest + Vector2(cos(ang), sin(ang) * 0.8) * r * _g(run) + Vector2(0, SPOT_SINK)


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := _g(run)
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
	var g := _g(run)
	var feet := to_screen(run.pos)
	var pf := prey_feet(run)
	var m := mode(run)
	if m == &"points":
		_points(run, pf, al, g)
	elif m != &"halo" and m != &"legs" and m != &"fists" and m != &"slaps" and not _finishing(run) and int(run.ended) < 0 and since_active(run) >= 0:
		_blur(run, feet, pf, al, g)
	for s in _strikes(run):
		var k: int = s[0]
		var u: float = s[1]
		var p := _limb_at(run, feet, pf, k, u)
		var fade := al * (1.0 - clampf((u - 0.7) / 0.3, 0.0, 1.0))
		var dir := (_spot(run, k, chest(pf)) - chest(feet)).normalized()
		var share := HANDS_SHARE if (m == &"fists" or m == &"slaps") else (LEGS_SHARE if m == &"legs" else 1.0)
		_limb(m, p, LIMB * share * g, dir, colors, fade, k, u)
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
		return chest(feet) + dir.rotated(sweep) * KICK_ARC * _g(run)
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
				spark(p + dir * size * 0.5, SMACK * (1.4 - u) * 1.4, 6, colors[1], colors[0], al, k * 0.7)
		&"points":
			# A needle of light flies into its point.
			solid_blade(p - dir * size * 0.9, p, 5.0, colors[1], al)
			solid_ball(p, 4.5, colors[0], al, false)
		&"legs":
			var tangent := dir.orthogonal() * (1.0 if k % 2 == 0 else -1.0)
			var aim := tangent.lerp(dir, 0.5).normalized()
			# A whole leg: a thick lit limb from the hip to a boot, a forked lightning trail behind it.
			bolt(p - aim * size * 2.2, p - aim * size * 0.8, Color(colors[1], al), LEG_BOLT_W, k * 3 + tick() / 2)
			bolt(p - aim * size * 2.0 + dir.orthogonal() * 8.0, p - aim * size * 0.6, Color(colors[0], 0.8 * al), LEG_BOLT_W * 0.6, k * 5 + 1 + tick() / 2)
			solid_blade(p - aim * size * 1.25, p - aim * size * 0.15, size * 0.38, colors[0], al)
			foot_shape(p, size * 1.3, aim, colors[0], al)
			wash(p, size * LEGS_WASH, Color(colors[1], 0.3 * al))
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
	solid_loop(c, HALO_W * g * rise, HALO_H * 0.5 * g * rise, 0.0, 7.0, colors[0], al, RING_PART_FAR)
	solid_loop(c, HALO_W * g * rise * 0.92, HALO_H * 0.5 * g * rise * 0.92, 0.0, 2.5, colors[1], al, RING_PART_FAR)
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
	# The chart lies flat on the floor under the prey: a raised plate with a bright rim, shadowed side.
	floor_plate(pf, CHART_W * g * 0.85, CHART_W * g * 0.85 * ArenaView.Y_SCALE, 4.0, colors[0], 0.5 * al)
	floor_ring(pf, CHART_W * g, Color(colors[1], 0.9 * al), 3.0)
	var prev := Vector2.ZERO
	for k in lit:
		var p := pf - Vector2(-POINTS[k].x, POINTS[k].y) * POINT_SCALE
		var ang2 := (p - mid).angle()
		var out := mid + Vector2(cos(ang2) * CHART_W * g, sin(ang2) * CHART_H * 0.5 * g)
		band_line(p, out, Color(colors[1], 0.6 * al), 1.5, 2.0, 0.5)
		if k > 0:
			solid_blade(prev, p, 3.0, colors[0], al)
		prev = p
	for k in lit:
		var p := pf - Vector2(-POINTS[k].x, POINTS[k].y) * POINT_SCALE
		var flare := 1.6 if _finishing(run) else 1.0
		wash(p, POINT_R * 3.0 * flare * g, Color(colors[1], 0.5 * al))
		drop_shadow(Vector2(p.x, pf.y), pf.y - p.y, POINT_R * 2.0 * g, 0.6 * al)
		solid_post(p + Vector2(0, STUD_H), STUD_H, POINT_R * 0.9 * g, colors[0], al)
		spark(p, POINT_R * POINT_SPARK * flare * g, 8, colors[0], colors[1], al, tick() * 0.05 + k)


# --- The finisher ---

func _finisher_floor(run: Dictionary, pf: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var since := since_active(run)
	var m := mode(run)
	if m == &"points" or m == &"halo":
		# A seal on the floor under the prey: a ring of runes binding it.
		var u := ease_out(float(int(run.at) + 1) / 8.0)
		floor_ring(pf, SEAL_OUT * g * u, Color(colors[0], al), 4.0)
		floor_ring(pf, SEAL_IN * g * u, Color(colors[1], 0.8 * al), 2.0)
		for n in 8:
			var ang := TAU * n / 8.0 + tick() * 0.02
			rune(ground(pf, Vector2.from_angle(ang) * SEAL_RUNES * g * u), 12.0 * g, int(run.seed) + n, colors[0], al, true)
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
			spark(to - Vector2(0, 40), 34.0 * g * ease_out(u), 4, style().mark, style().mark_core, fade, 0.0)
		&"points":
			for n in 6:
				var ang := TAU * n / 6.0 + u * 2.0
				solid_blade(to + Vector2.from_angle(ang) * 50.0 * g, to + Vector2.from_angle(ang) * (50.0 - 30.0 * u) * g, 7.0, colors[0], fade)
		&"legs":
			_limb(&"legs", p, LIMB * FIN_KICK * g, dir, colors, fade, 0, 0.6)
			_limb(&"legs", p + dir.orthogonal() * 22.0 * g, LIMB * FIN_KICK * 0.7 * g, dir, colors, fade * 0.8, 1, 0.6)
		_:
			_finish_limbs(run, m, feet, pf, u, al, g)
	if since_active(run) == 0:
		light(to, SHOCK * g, colors[0])


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var pf := prey_feet(run)
	var g := _g(run)
	var m := mode(run)
	cracks(pf, SHOCK * 0.45 * g, 5, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.6)
	if m == &"palms" or m == &"slaps" or m == &"halo":
		# Palm prints pressed into the floor round the prey.
		for k in 4:
			var at := ground(pf, Vector2.from_angle(TAU * noise(k, int(run.seed) + 31)) * (30.0 + 30.0 * noise(k, 33)))
			floor_pit(at, LIMB * 0.32 * g, LIMB * 0.32 * g * ArenaView.Y_SCALE, 3.0, colors[0], 0.7 * al)
			for f in 4:
				floor_pit(at + Vector2((f - 1.5) * LIMB * 0.2 * g, -LIMB * 0.4 * g * ArenaView.Y_SCALE), LIMB * 0.09 * g,
					LIMB * 0.09 * g * ArenaView.Y_SCALE, 2.0, colors[0], 0.7 * al)
	elif m == &"points":
		floor_ring(pf, 44.0 * g, Color(colors[0], 0.6 * al), 2.0)


## The finisher of fists, palms and slaps: one great limb flying in from the caster onto the prey's chest-to-feet area.
func _finish_limbs(run: Dictionary, m: StringName, feet: Vector2, pf: Vector2, u: float, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var gone := clampf(float(int(run.at) - a.startup - a.active) / FIN_FADE_TICKS, 0.0, 1.0)
	var fade := al * (1.0 - gone)
	if fade <= 0.01:
		return
	var land := pf - Vector2(0, FIN_LAND_UP)
	if m == &"fists":
		# Great fists, each landing on its own spot down the prey's body, chest to feet, none over the caster.
		for n in FIN_FISTS:
			var spot := chest(pf) + Vector2((float(n % 2) * 2.0 - 1.0) * FIN_FIST_SIDE * g, float(n) / (FIN_FISTS - 1) * FIN_FIST_DROP * g)
			var lu := clampf(u * FIN_FIST_SPEED * (1.0 + FIN_STAGGER * (FIN_FISTS - 1)) - n * FIN_STAGGER, 0.0, 1.0)
			var at := chest(feet).lerp(spot, ease_out(lu)) - Vector2(0, FIN_DROP * g * (1.0 - lu) * (1.0 - lu))
			var dirk := (spot - at).normalized() if spot.distance_to(at) > 4.0 else Vector2.DOWN
			fist(at, LIMB * FIN_FIST * g, dirk, colors[n % 2], fade)
			if lu >= 1.0:
				spark(spot, SMACK * 1.5 * g, 6, colors[0], colors[1], fade, n * 0.7)
		return
	if m != &"fists":
		# Palms and slaps: several hands staggered in depth, each landing on its own spot round the prey's feet line.
		for n in FIN_HANDS:
			var side := float(n) / (FIN_HANDS - 1) * 2.0 - 1.0
			var spot := pf + Vector2(side * FIN_SPREAD * g, FIN_SINK * g + (noise(n, int(run.seed) + 41) - 0.5) * 2.0 * FIN_DEPTH * g)
			var lu := clampf(u * (1.0 + FIN_STAGGER * (FIN_HANDS - 1)) - n * FIN_STAGGER, 0.0, 1.0)
			var at := chest(feet).lerp(spot, ease_out(lu)) - Vector2(0, FIN_DROP * g * (1.0 - lu) * (1.0 - lu))
			var depth := 0.85 + 0.15 * (spot.y - pf.y) / maxf(FIN_DEPTH * g, 1.0)
			var dirk := (spot - at).normalized() if spot.distance_to(at) > 4.0 else Vector2.DOWN
			palm(at, LIMB * FIN_HAND * g * depth, dirk.rotated(-0.4 if n % 2 == 0 else 0.4), colors[n % 2], fade)
			if lu >= 1.0:
				spark(spot, SMACK * 1.5 * g, 6, colors[0], colors[1], fade, n * 0.7)
		return
	var p := chest(feet).lerp(land, ease_out(u))
	var dir := (land - chest(feet)).normalized() if land.distance_to(chest(feet)) > 4.0 else screen_dir(int(run.facing))
	var size := LIMB * GREAT * g
	fist(p, size, dir, colors[0], fade)
	if u > 0.6:
		spark(land, SMACK * 2.2 * g, 8, colors[0], colors[1], fade)
