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
const LAUNCH := 420.0


func after_ticks() -> int:
	return AFTER_TICKS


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
				shadow(feet, SPHERE * 0.9 * g, al)
				wash(feet, SPHERE * 1.4 * g, Color(style().ink, 0.4 * al))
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
				floor_ring(feet + dir * 20.0, 90.0 * g * (1.0 - 0.8 * u), Color(colors[0], al * u), 3.0)
			else:
				var u := clampf(float(since_active(run) + 1) / 12.0, 0.0, 1.0)
				var from := feet + dir * 30.0
				band_line(from, from + dir * LAUNCH * g * ease_out(u), Color(style().ink, 0.4 * al), 16.0 * g, 0.0, 0.0)
				band_line(from, from + dir * LAUNCH * g * ease_out(u), Color(colors[0], 0.6 * al), 4.0, 0.0, 0.0)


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
	var pts := PackedVector2Array()
	var back := PackedVector2Array()
	for n in 9:
		var u := float(n) / 8.0
		var w := RIBBON_W * g * u * (0.8 + 0.2 * sin(tick() * 0.5 + n))
		var c := from.lerp(feet, u)
		pts.append(c + side * w)
		back.append(c - side * w)
	back.reverse()
	pts.append_array(back)
	v._inked(pts, Color(style().ink, 0.85 * al), 2.0)
	band_line(from.lerp(feet, 0.3), feet, Color(colors[0], 0.7 * al), 3.0, 0.0, 0.0)


func _demon(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var p := part(run)
	if int(run.ended) < 0 and p == &"flurry":
		# The ink sphere: the foe and the demon vanish in it; strikes flash inside.
		var c := chest(feet) + screen_dir(int(run.facing)) * 14.0
		var grow := ease_out(clampf(float(int(run.at) + 1) / 5.0, 0.0, 1.0))
		var orb := PackedVector2Array()
		for n in 24:
			orb.append(c + Vector2.from_angle(TAU * n / 24.0) * SPHERE * g * grow)
		v.draw_colored_polygon(orb, Color(style().ink, 0.92 * al))
		orb.append(orb[0])
		v.draw_polyline(orb, Color(colors[0], 0.9 * al), 5.0)
		for k in FLASHES:
			var n := tick() / 2 + k * 7
			var ang := TAU * noise(n, int(run.seed))
			var mid := c + Vector2.from_angle(TAU * noise(n, 3)) * SPHERE * g * 0.45 * noise(n, 5)
			var half := Vector2.from_angle(ang) * FLASH * g * 0.5
			band_line(mid - half, mid + half, Color(colors[k % 2], al), 4.0, 2.0, 0.6)
		return
	if p == &"finisher" or int(run.ended) >= 0:
		# The sphere bursts into shards; the heaven glyph stands over the fallen.
		var a: ActionData = run.action
		var since := int(run.at) if int(run.ended) < 0 else a.startup + a.active + a.recovery + since_end(run)
		var u := clampf(float(since) / 10.0, 0.0, 1.0)
		if u < 1.0:
			shards(feet, SPHERE * 0.7 * g, [style().ink, colors[0]], u, al, 8, 2.2, 40.0, 0.35)
		var top := feet - Vector2(0, GLYPH_HEIGHT * g)
		shadow(feet, GLYPH * 0.4 * g, al * clampf(float(since - 2) / 4.0, 0.0, 1.0))
		_glyph(top, GLYPH * g, colors, al * clampf(float(since - 2) / 4.0, 0.0, 1.0))


## The heaven glyph in brush strokes: two bars, then a figure striding below them.
func _glyph(c: Vector2, size: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var w := size * 0.13
	var strokes := [[Vector2(-0.3, -0.42), Vector2(0.3, -0.45)], [Vector2(-0.45, -0.12), Vector2(0.45, -0.15)],
		[Vector2(0.0, -0.55), Vector2(-0.05, -0.1)], [Vector2(-0.05, -0.12), Vector2(-0.5, 0.48)],
		[Vector2(0.0, -0.08), Vector2(0.5, 0.45)]]
	for s in strokes:
		var a2: Vector2 = c + (s[0] as Vector2) * size
		var b2: Vector2 = c + (s[1] as Vector2) * size
		v.draw_line(a2, b2, Color(style().ink, 0.9 * al), w + 6.0)
	for s in strokes:
		var a2: Vector2 = c + (s[0] as Vector2) * size
		var b2: Vector2 = c + (s[1] as Vector2) * size
		v.draw_line(a2, b2, Color(colors[0], al), w)
		v._facet(b2, w * 0.45, Color(colors[1], al))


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
		var side := out.orthogonal() * 11.0 * g
		v._inked(PackedVector2Array([c - out * 10.0 * g + side, c + out * 30.0 * g + side * 0.8,
			c + out * 30.0 * g - side * 0.8, c - out * 10.0 * g - side]), Color(colors[0], 0.8 * fade), 2.5)
		v._facet(c + out * 40.0 * g, 10.0 * g, Color(style().ink, 0.8 * fade))
		v._facet(c + out * 40.0 * g, 7.0 * g, Color(colors[1], fade))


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
		band_line(c + dir * HURL * g * u * 0.4, c + dir * HURL * g * ease_out(u), Color(colors[0], al * (1.0 - u)), 10.0)
		band_line(c + dir * HURL * g * u * 0.5, c + dir * HURL * g * ease_out(u), Color(colors[1], al * (1.0 - u)), 3.0, 0.0)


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
			var p0 := hand + Vector2.from_angle(ang) * KI_FROM * g * (1.0 - uu)
			band_line(p0, p0 - Vector2.from_angle(ang) * 26.0, Color(colors[0], al * uu), 3.0, 2.0, 0.6)
		v._facet(hand, 6.0 + 10.0 * u * g, Color(colors[1], al))
		return
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	var u := clampf(float(since + 1) / 22.0, 0.0, 1.0)
	var fade := al * (1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0))
	if fade <= 0.01:
		return
	var push := ease_out(minf(u * 3.0, 1.0))
	fist(hand + dir * 50.0 * g * push, GREAT_FIST * g, dir, colors[0], fade)
	for k in LAUNCH_RINGS:
		var d := LAUNCH * g * ease_out(u) * (k + 1) / LAUNCH_RINGS
		var c := hand + dir * d
		v.draw_set_transform(c, dir.angle(), Vector2(0.3, 1.0))
		var r := 60.0 * g * (1.0 - 0.12 * k)
		v._arc(Vector2.ZERO, r, 0.0, TAU, 16, Color(style().ink, 0.7 * fade), 10.0)
		v._arc(Vector2.ZERO, r, 0.0, TAU, 16, Color(colors[k % 2], fade), 5.0)
		v.draw_set_transform(Vector2.ZERO)
	if since == 0:
		light(hand + dir * 60.0, 200.0 * g, colors[0])


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.pos)
	match mode(run):
		&"demon":
			# An ink splash where the storm was.
			var pts := PackedVector2Array()
			for n in 14:
				var r := SPHERE * 0.7 * g * (0.7 + 0.5 * noise(n, int(run.seed)))
				pts.append(ground(feet, Vector2.from_angle(TAU * n / 14.0) * r))
			v.draw_colored_polygon(pts, Color(style().ink, 0.5 * al))
		&"finale":
			var dir := screen_dir(int(run.facing))
			band_line(feet + dir * 30.0, feet + dir * LAUNCH * g, Color(style().ink, 0.35 * al), 10.0 * g, 0.0, 0.0)
			cracks(feet + dir * 40.0, 60.0 * g, 6, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.6)
		_:
			floor_ring(feet, ORBIT * g * 1.3, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)
