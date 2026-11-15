extends "res://scripts/game/stages/wild_parts.gd"
## The grabs and the point-blank punch (Raging Demon, Giant Swing, One-Inch Finale). Demon: the glide leaves a
## ribbon of ink; the seized foe vanishes into a dark sphere of ink where strikes flash; the sphere bursts and
## the heaven glyph stands over the fallen in brush strokes, an ink splash on the floor. Swing: a grasping hand
## reaches ahead; the foe's ghosts orbit the caster, the back ones behind the body, over a ring of dust, and a
## hurl streak flies off. Finale: ki lines rush into the fist, then a giant fist drives across the arena with
## rings running down the launch line, a dragged line on the floor.

const LOOK := &"wild_grab"
const AFTER_TICKS := 110
const LOCK_PX := 260.0
const AHEAD_PX := 80.0
## The ink sphere of the demon's storm (px), strike flashes alive at once, a flash's length.
const SPHERE := 96.0
const SPHERE_CORE := 0.6
## The demon's fists in the storm: how many, and their size (share of the sphere).
const DEMON_FISTS := 5
const DEMON_FIST := 0.38
## The one big fist at the end of the storm: its window (share of the active frames), size (share of the sphere), and
## how far over the prey's feet it lands (px).
const DEMON_BIG_FROM := 0.4
const DEMON_BIG_TO := 0.95
const DEMON_BIG := 0.7
const DEMON_LAND_UP := 22.0
const FLASHES := 5
const FLASH := 70.0
## The heaven glyph: its size (px) and height over the feet.
const GLYPH := 90.0
const GLYPH_HEIGHT := 150.0
## The ink ribbon of the glide: points kept, its width.
const RIBBON_W := 26.0
## The swing: the orbit's radius (px) and height, ghosts of the foe, the hurl streak's length.
const ORBIT := 70.0
const ORBIT_HEIGHT := 30.0
const GHOSTS := 5
const HURL := 260.0
## The finale: ki lines rushing in, their start radius; the fist's size; rings down the launch line, its length.
const KI_LINES := 12
const KI_FROM := 150.0
const GREAT_FIST := 110.0
const LAUNCH_RINGS := 5
## The shock disc at the foe: how far ahead, how low and how wide (px).
const SHOCK_AHEAD := 80.0
const SHOCK_SINK := 34.0
const SHOCK_R := 90.0
const LAUNCH := 420.0


func after_ticks() -> int:
	return AFTER_TICKS


## The finale's launch: how far its fist drives, the end of the hit less a body's radius (the picture ends where
## the punch does); and the most a disc, a ring or a fist round it is wide (the hit's half width plus a little).
const BODY_R := 20.0
const LAUNCH_MIN := 40.0
const FINALE_PAD := 10.0
func _launch(run: Dictionary, g: float) -> float:
	return maxf(minf(LAUNCH * g, hit_far(run, LAUNCH * g) - BODY_R), LAUNCH_MIN)


## The ink sphere's size: its rings reach the hit's half width plus a little.
const SPHERE_PAD := 20.0
const SPHERE_RING := 1.25
func _sphere(run: Dictionary, g: float) -> float:
	return minf(SPHERE * g, (hit_half(run, SPHERE * g) + SPHERE_PAD) / SPHERE_RING)


func _span(run: Dictionary, size: float) -> float:
	return minf(size, hit_half(run, size) + FINALE_PAD)


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX, AHEAD_PX)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.55 * yield_share()), "every": 2, "most": 6, "life": 14}


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	match mode(run):
		&"demon":
			if part(run) == &"":
				_ribbon(run, feet, al)
			else:
				shadow(feet, _sphere(run, g) * 0.9, al)
				wash(feet, _sphere(run, g) * 1.4, Color(style().ink, 0.4 * al))
		&"swing":
			if part(run) == &"spin":
				var u := active_share(run)
				floor_ring(feet, ORBIT * g * (1.0 + 0.6 * u), Color(colors[0], al * (1.0 - u * 0.5)), 4.0)
				for k in 8:
					var ang := TAU * k / 8.0 - tick() * 0.3
					floor_arc(feet, ORBIT * g * 1.25, ang, ang + 0.35, Color(colors[1], 0.7 * al), 3.0)
				_orbit(run, feet, al, false)
		&"finale":
			var a: ActionData = run.action
			var dir := screen_dir(int(run.facing))
			if int(run.at) < a.startup:
				var u := startup_share(run)
				floor_ring(feet + dir * 20.0, _span(run, 90.0 * g) * (1.0 - 0.8 * u), Color(colors[0], al * u), 3.0)
			else:
				var u := clampf(float(since_active(run) + 1) / 12.0, 0.0, 1.0)
				var from := feet + dir * 30.0
				band_line(from, from + dir * _launch(run, g) * ease_out(u), Color(style().ink, 0.4 * al), 16.0 * g, 0.0, 0.0)
				band_line(from, from + dir * _launch(run, g) * ease_out(u), Color(colors[0], 0.6 * al), 4.0, 0.0, 0.0)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"swing" and part(run) == &"spin":
		_orbit(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"demon":
			_demon(run, feet, al)
		&"swing":
			_swing(run, feet, al)
		&"finale":
			_finale(run, feet, al)


# --- The demon (Raging Demon) ---

func _ribbon(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var from := to_screen(run.origin)
	if from.distance_to(feet) < 6.0:
		return
	var g := grand(run)
	var along := (feet - from).normalized()
	var side := along.orthogonal()
	for n in 8:
		var u := float(n) / 8.0
		var w := RIBBON_W * g * (u + 0.125) * 2.0 * (0.8 + 0.2 * sin(tick() * 0.5 + n))
		solid_blade(from.lerp(feet, u), from.lerp(feet, u + 0.125), w, Color(colors[0], 0.85), al)
	var _unused := along + side


func side_of_dir(run: Dictionary) -> float:
	return -1.0 if screen_dir(int(run.facing)).x < 0.0 else 1.0


func _demon(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var p := part(run)
	if int(run.ended) < 0 and p == &"flurry":
		# The ink sphere: the foe and the demon vanish in it; strikes flash inside.
		var c := chest(feet) + screen_dir(int(run.facing)) * 14.0
		var grow := ease_out(clampf(float(int(run.at) + 1) / 5.0, 0.0, 1.0))
		var rr := _sphere(run, g) * grow
		drop_shadow(Vector2(c.x, feet.y), maxf(feet.y - c.y, 1.0), rr * 1.2, al * 0.8)
		# The demon's fists pounding out of a faint hot glow: several small fists flicking about the prey's lower body.
		wash(c, rr * 1.0, Color(colors[1], 0.2 * al))
		var au := active_share(run)
		for k in DEMON_FISTS:
			if au >= DEMON_BIG_FROM:
				break
			var n := tick() / 3 + k * 5
			var off := Vector2((noise(n, int(run.seed) + k) - 0.5) * 2.0 * rr * 0.7, rr * (0.25 + 0.2 * noise(n, 9 + k)))
			var dirk := screen_dir(int(run.facing)).rotated((noise(n, 4) - 0.5) * 1.2)
			fist(c + off, rr * DEMON_FIST * (0.8 + 0.4 * noise(k, 6)), dirk, Color(colors[0], 0.9), al)
		if au >= DEMON_BIG_FROM and au < DEMON_BIG_TO:
			# The one big fist flies in from the caster's side and lands on the prey between chest and feet.
			var bu := (au - DEMON_BIG_FROM) / (DEMON_BIG_TO - DEMON_BIG_FROM)
			var land := prey_feet(run) - Vector2(0, DEMON_LAND_UP)
			var dirf := (land - c).normalized() if land.distance_to(c) > 4.0 else screen_dir(int(run.facing))
			fist(c.lerp(land, ease_out(minf(bu * 2.0, 1.0))), rr * DEMON_BIG, dirf, colors[0].lightened(0.1), al * (1.0 - maxf(bu - 0.6, 0.0) / 0.4))
		solid_loop(c, rr * 1.25, rr * 0.4, tick() * 0.1, 4.0, colors[0], al, RING_PART_FAR)
		for k in FLASHES:
			var n := tick() / 2 + k * 7
			var ang := TAU * noise(n, int(run.seed))
			var mid := c + Vector2.from_angle(TAU * noise(n, 3)) * _sphere(run, g) * 0.45 * noise(n, 5)
			var half := Vector2.from_angle(ang) * FLASH * g * 0.5
			solid_blade(mid - half, mid + half, 6.0, colors[k % 2], al)
		solid_loop(c, _sphere(run, g) * grow * 1.25, _sphere(run, g) * grow * 0.4, tick() * 0.1, 4.0, colors[0], al, RING_PART_NEAR)
		return
	if p == &"finisher" or int(run.ended) >= 0:
		# The sphere bursts into shards; the heaven glyph stands over the fallen.
		var a: ActionData = run.action
		var since := int(run.at) if int(run.ended) < 0 else a.startup + a.active + a.recovery + since_end(run)
		var u := clampf(float(since) / 10.0, 0.0, 1.0)
		if u < 1.0:
			shards(feet, _sphere(run, g) * 0.7, [style().ink, colors[0]], u, al, 8, 2.2, 40.0, 0.35)
		_glyph(feet, GLYPH * g * 1.3, colors, al * clampf(float(since - 2) / 4.0, 0.0, 1.0))


## The heaven glyph in brush strokes: two bars, then a figure striding below them.
func _glyph(c: Vector2, size: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var w := size * 0.13
	var strokes := [[Vector2(-0.3, -0.42), Vector2(0.3, -0.45)], [Vector2(-0.45, -0.12), Vector2(0.45, -0.15)],
		[Vector2(0.0, -0.55), Vector2(-0.05, -0.1)], [Vector2(-0.05, -0.12), Vector2(-0.5, 0.48)],
		[Vector2(0.0, -0.08), Vector2(0.5, 0.45)]]
	# Laid on the floor under the fallen: each stroke a glowing groove cut into it.
	for s in strokes:
		var a2: Vector2 = c + Vector2((s[0] as Vector2).x, (s[0] as Vector2).y * ArenaView.Y_SCALE) * size
		var b2: Vector2 = c + Vector2((s[1] as Vector2).x, (s[1] as Vector2).y * ArenaView.Y_SCALE) * size
		floor_crack(PackedVector2Array([a2, b2]), w, 3.0, colors[0], al, 0.7)


# --- The swing (Giant Swing) ---

func _orbit(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var spin := tick() * 0.45
	for k in GHOSTS:
		var ang := spin - 0.45 * k
		if (sin(ang) >= 0.0) != front:
			continue
		var c := feet + Vector2(cos(ang) * ORBIT * g, sin(ang) * ORBIT * g * ArenaView.Y_SCALE) - Vector2(0, ORBIT_HEIGHT * g)
		var out := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE).normalized()
		var fade := al * (1.0 - float(k) / GHOSTS)
		# A flung body: a capsule lying out along the orbit, a head at its end.
		drop_shadow(Vector2(c.x, feet.y), ORBIT_HEIGHT * g, 22.0 * g, fade * 0.7)
		solid_blade(c - out * 10.0 * g, c + out * 32.0 * g, 24.0 * g, colors[0], fade)
		solid_ball(c + out * 40.0 * g, 9.0 * g, colors[1], fade)


func _swing(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	if part(run) == &"" and int(run.ended) < 0:
		# A grasping hand reaches ahead of the rush.
		var u := ease_out(startup_share(run))
		palm(chest(feet) + dir * 50.0 * g * u, 46.0 * g * u, dir, colors[0], al)
		shadow(feet + dir * 50.0 * g * u, 14.0 * g, al)
		return
	var a: ActionData = run.action
	var since := since_active(run) - a.active if int(run.ended) < 0 else a.recovery + since_end(run)
	if part(run) == &"spin" and since >= 0 and since < 18:
		# The hurl: a streak flying off the way the caster faces.
		var u := float(since) / 18.0
		var c := chest(feet)
		solid_blade(c + dir * HURL * g * u * 0.4, c + dir * HURL * g * ease_out(u), 14.0, colors[0], al * (1.0 - u))
		solid_blade(c + dir * HURL * g * u * 0.5, c + dir * HURL * g * ease_out(u), 4.0, colors[1], al * (1.0 - u))


# --- The finale (One-Inch Finale) ---

func _finale(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var hand := chest(feet) + dir * 22.0
	if int(run.ended) < 0 and int(run.at) < a.startup:
		var u := startup_share(run)
		for n in count(KI_LINES):
			var ang := TAU * n / KI_LINES + noise(n, int(run.seed))
			var uu := fmod(u * 1.6 + float(n) / KI_LINES, 1.0)
			var p0 := hand + Vector2.from_angle(ang) * _span(run, KI_FROM * g) * (1.0 - uu)
			band_line(p0, p0 - Vector2.from_angle(ang) * 26.0, Color(colors[0], al * uu), 3.0, 2.0, 0.6)
		solid_ball(hand, 6.0 + 10.0 * u * g, colors[1], al, false)
		return
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	var u := clampf(float(since + 1) / 22.0, 0.0, 1.0)
	var fade := al * (1.0 - clampf((u - 0.8) / 0.2, 0.0, 1.0))
	if fade <= 0.01:
		return
	# The shock disc where the one-inch punch lands: a raised rim wave and a bright ring growing at the foe.
	var shock := hand + dir * minf(SHOCK_AHEAD * g, _launch(run, g)) + Vector2(0, SHOCK_SINK)
	var shock_r := _span(run, SHOCK_R * g)
	floor_wave(shock, shock_r * ease_out(u), 10.0, 6.0, colors[0], fade)
	floor_ring(shock, shock_r * ease_out(u), Color(colors[1], fade), 6.0)
	wash(shock, shock_r, Color(colors[0], 0.35 * fade))
	var push := ease_out(minf(u * 3.0, 1.0))
	fist(hand + dir * minf(50.0 * g, _launch(run, g)) * push, _span(run, GREAT_FIST * g), dir, colors[0], fade)
	for k in LAUNCH_RINGS:
		var d := _launch(run, g) * ease_out(u) * (k + 1) / LAUNCH_RINGS
		var c := hand + dir * d
		var r := _span(run, 60.0 * g) * (1.0 - 0.12 * k)
		solid_loop(c, r * 0.3, r, dir.angle(), 5.0, colors[k % 2], fade)
	if since == 0:
		light(hand + dir * 60.0, 200.0 * g, colors[0])


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.pos)
	match mode(run):
		&"demon":
			# An ink splash where the storm was.
			floor_pit(feet, _sphere(run, g) * 0.7, _sphere(run, g) * 0.7 * ArenaView.Y_SCALE, 4.0, style().ink, 0.8 * al)
		&"finale":
			var dir := screen_dir(int(run.facing))
			floor_crack(PackedVector2Array([feet + dir * 30.0, feet + dir * _launch(run, g)]), 10.0 * g, 3.0, style().ink, 0.7 * al, 0.0)
			cracks(feet + dir * minf(40.0, _launch(run, g)), _span(run, 60.0 * g), 6, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.6)
		_:
			floor_ring(feet, ORBIT * g * 1.3, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)
