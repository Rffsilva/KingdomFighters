extends "res://scripts/game/stages/wild_parts.gd"
## The roars (Lion's Roar, Heaven-Splitting Roar, Banshee Wail). Lion: a maned lion's head looms in front of the
## caster, its jaw dropping through the startup; the roar's wave rolls on as great sound crescents over a dust
## arc on the floor. Heaven: a crack opens in the sky over the caster and splits into a lens of light, its light
## pool below; rings shake the floor out past the reach; cracks stay. Banshee: a wailing ghost face rises over
## the caster with its hair streaming; rings of the dead go out on the floor and as crescents in the air.

const LOOK := &"wild_roar"
const AFTER_TICKS := 90
## The lion's head: size a unit (px), height of its centre, how far ahead; the mane's spikes.
const CHEST_UP := 60.0
const LION := 44.0
const LION_HEIGHT := 70.0
const LION_AHEAD := 40.0
const MANE_SPIKES := 14
## Sound crescents riding the wave: how many, their spacing (px), their size.
const WAVE_ARCS := 3
const WAVE_GAP := 34.0
const WAVE_R := 70.0
## The least reach (px) of an area-less roar.
const MIN_REACH := 80.0
## The sky's rift: its height over the feet, length, how wide it opens; shock rings on the floor (times the
## reach) and ticks they spread.
const RIFT_HEIGHT := 160.0
const RIFT_LEN := 200.0
const RIFT_OPEN := 44.0
const SHOCK_RINGS := 3
const SHOCK_REACH := 1.0
const SHOCK_TICKS := 24
## The banshee: face size (px), height over the feet, hair streamers.
const FACE := 58.0
const FACE_HEIGHT := 130.0
const HAIR := 7
## The ghost stands this far to the side and down-screen of the caster (px).
const GHOST_SIDE := 74.0
const GHOST_BACK := 18.0


func after_ticks() -> int:
	return AFTER_TICKS


## The roar's reach: the true radius of its area (the rings and cracks stop at it).
func _reach(run: Dictionary) -> float:
	return hit_radius(run, maxf(float(run.reach), MIN_REACH))


## A sound crescent's size: no wider than the wave's half width plus a little.
const WAVE_PAD := 15.0
func _wave_r(run: Dictionary, g: float) -> float:
	return minf(WAVE_R * g, hit_half(run, WAVE_R * g) + WAVE_PAD)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var m := mode(run)
	var a: ActionData = run.action
	var since := since_active(run)
	match m:
		&"lion":
			var head := _lion_at(run, feet)
			shadow(head + Vector2(0, LION_HEIGHT), LION * 0.9 * g, al)
			for p in run_projectiles(run):
				var c := to_screen(p.pos)
				var dir := screen_dir(int(run.facing))
				var flat := Vector2(dir.x, dir.y / ArenaView.Y_SCALE).normalized()
				blade_arc(c, _wave_r(run, g), flat.angle() - 1.0, flat.angle() + 1.0, 8.0, Color(colors[0], 0.85), al, ArenaView.Y_SCALE)
				drop_shadow(c, CHEST_UP, _wave_r(run, g) * 0.9, al * 0.7)
		&"heaven", &"banshee":
			var reach := _reach(run)
			var gather := ease_out(startup_share(run))
			wash(feet, reach, Color(colors[0], 0.18 * al * gather))
			reach_ring(feet, run, al * (0.5 + 0.5 * gather))
			if m == &"heaven":
				shadow(feet, RIFT_LEN * 0.3 * g * gather, al * 0.6)
			if since >= 0:
				var u := clampf(float(since) / SHOCK_TICKS, 0.0, 1.0)
				for k in SHOCK_RINGS:
					var uk := clampf(u * 1.4 - k * 0.2, 0.0, 1.0)
					if uk <= 0.0 or uk >= 1.0:
						continue
					floor_ring(feet, reach * SHOCK_REACH * ease_out(uk), Color(colors[0], al * (1.0 - uk)), 6.0 - k)
				if m == &"heaven":
					cracks(feet, reach, 8, int(run.seed), colors[0], al, ease_out(u * 2.0))
				if since == 0:
					light(feet, reach * 2.0, colors[0])
	if a == null:
		return


func draw_air(run: Dictionary, al: float) -> void:
	var g := grand(run)
	var feet := to_screen(run.pos)
	match mode(run):
		&"lion":
			_lion(run, feet, al, g)
			for p in run_projectiles(run):
				_wave(run, chest(to_screen(p.pos)), al, g)
		&"heaven":
			_rift(run, feet, al, g)
		&"banshee":
			_banshee(run, feet, al, g)


# --- The lion ---

func _lion_at(run: Dictionary, feet: Vector2) -> Vector2:
	return feet + screen_dir(int(run.facing)) * LION_AHEAD - Vector2(0, LION_HEIGHT)


func _lion(run: Dictionary, feet: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var since := since_active(run)
	var rise := ease_out(startup_share(run))
	var fade := al * (1.0 - clampf(float(since - a.active) / 16.0, 0.0, 1.0)) if int(run.ended) < 0 else al * 0.0
	if fade <= 0.01:
		return
	var c := _lion_at(run, feet)
	var s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var size := LION * g * (0.6 + 0.4 * rise)
	# The mane: a ring of spikes behind the head, flaring on the roar.
	var flare := 1.0 + (0.25 if since >= 0 else 0.0)
	for k in MANE_SPIKES * 2:
		var ang := TAU * k / (MANE_SPIKES * 2) + tick() * 0.01
		var r := size * (1.25 * flare if k % 2 == 0 else 0.85)
		var mc := c + Vector2(-0.2 * s * size, 0)
		solid_blade(mc + Vector2.from_angle(ang) * size * 0.5, mc + Vector2.from_angle(ang) * r, size * 0.3, colors[0].darkened(0.25), fade)
	var open := clampf(startup_share(run) * 1.3 - 0.3, 0.0, 1.0)
	beast_head(&"lion", c, size, s, open, colors[0], colors[1], fade)


## The roar's wave at `c`: crescents bulging forward, one behind another.
func _wave(run: Dictionary, c: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var dir := screen_dir(int(run.facing))
	for k in WAVE_ARCS:
		var at := c - dir * WAVE_GAP * k * g
		var r := _wave_r(run, g) * (1.0 - 0.18 * k)
		thick(lune(at, r, dir, 0.16), side_vec(9.0), colors[0], al * (1.0 - 0.25 * k), 3.0)
		blade_arc(at, r * 0.9, dir.angle() - 1.1, dir.angle() + 1.1, 3.0, colors[1], al * (1.0 - 0.25 * k), 1.0, 6)


# --- The rift in the sky ---

func _rift(run: Dictionary, feet: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var since := since_active(run) if int(run.ended) < 0 else a.active + since_end(run) + a.recovery
	var crack := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var open := 0.0
	if since >= 0:
		open = ease_out(clampf(float(since + 1) / 6.0, 0.0, 1.0)) * (1.0 - clampf(float(since - a.active) / 30.0, 0.0, 1.0))
	var c := feet - Vector2(0, RIFT_HEIGHT * g)
	var half := RIFT_LEN * 0.5 * g * crack
	# The two edges of the rift, jagged, pulling apart as it opens.
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var steps := 9
	for n in steps + 1:
		var u := float(n) / steps
		var x := lerpf(-half, half, u)
		var jag := (noise(int(run.seed), n) - 0.5) * 16.0 * g
		var w := sin(u * PI) * RIFT_OPEN * g * open
		top.append(c + Vector2(x, jag - w))
		bot.append(c + Vector2(x, jag + w))
	if open > 0.02:
		var lens := top.duplicate()
		var back := bot.duplicate()
		back.reverse()
		lens.append_array(back)
		thick(lens, side_vec(7.0), colors[0], al, 3.0)
		var inner := PackedVector2Array()
		for n in steps + 1:
			inner.append(top[n].lerp(bot[n], 0.3))
		for n in range(steps, -1, -1):
			inner.append(top[n].lerp(bot[n], 0.7))
		v.draw_colored_polygon(inner, Color(colors[1], al))
		# Light falls from the rift to the floor.
		v.draw_colored_polygon(PackedVector2Array([c - Vector2(half * 0.5, 0), feet + Vector2(half * 0.8, 0),
			feet - Vector2(half * 0.8, 0), c + Vector2(half * 0.5, 0)]), Color(colors[1], 0.12 * al * open))
	chain_blades(top, 5.0, colors[0], al)
	chain_blades(bot, 5.0, colors[0], al)
	if open > 0.05:
		light_pool(feet, half * 0.8, colors[1], al * open)


# --- The banshee ---

func _banshee(run: Dictionary, feet: Vector2, al: float, g: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var fade := al * (1.0 - clampf(float(since - a.active) / 30.0, 0.0, 1.0))
	if fade <= 0.01:
		return
	# A ghost standing beside the caster, rising off the floor: a sheet body (a flared, wavering hem) under the face,
	# kept clear of the health bars.
	var side_s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var base := feet + Vector2(-side_s * GHOST_SIDE * g, GHOST_BACK * g)
	var c := base - Vector2(0, FACE_HEIGHT * g * (0.55 + 0.45 * rise))
	var size := FACE * g * 0.8
	var body_h: float = base.y - c.y
	var hem := size * 0.75 * (1.0 + 0.08 * sin(tick() * 0.3))
	var prof := [Vector2(hem, 0.0), Vector2(hem * 0.8, body_h * 0.2), Vector2(hem * 0.62, body_h * 0.55), Vector2(size * 0.5, body_h * 0.85)]
	var sheet: Color = colors[1].lerp(Color.WHITE, 0.25)
	drop_shadow(base, 30.0, hem * 1.6, fade * 0.7)
	solid_lathe(base - Vector2(0, 8.0), prof, Color(sheet, 0.95), fade, Vector2(sin(tick() * 0.15) * 0.08, 0.0), 0.0, false, true)
	# The face: a long oval, hollow eyes, a mouth stretching open.
	solid_ball(c, size * 0.62, colors[1].lerp(colors[0], 0.3), fade)
	for side: float in [-1.0, 1.0]:
		var eye := PackedVector2Array()
		for n in 8:
			var ang := TAU * n / 8.0
			eye.append(c + Vector2(side * size * 0.2, -size * 0.18) + Vector2(cos(ang) * size * 0.11, sin(ang) * size * 0.16))
		v.draw_colored_polygon(eye, Color(style().ink, fade))
	var open := clampf(startup_share(run) * 1.2, 0.2, 1.0)
	var mouth := PackedVector2Array()
	for n in 10:
		var ang := TAU * n / 10.0
		mouth.append(c + Vector2(0, size * 0.3) + Vector2(cos(ang) * size * 0.14, sin(ang) * size * 0.32 * open))
	v.draw_colored_polygon(mouth, Color(style().ink, fade))
	# The wail: crescents going out on both sides once it strikes.
	if since >= 0 and since < a.active + 16:
		var u := clampf(float(since) / (a.active + 16), 0.0, 1.0)
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var uk := fmod(u + k / 3.0, 1.0)
				var at := c + Vector2(side * lerpf(size * 0.6, maxf(_reach(run) - size, size * 0.6), uk), size * 0.3)
				thick(lune(at, size * (0.6 + uk), Vector2(side, 0), 0.14), side_vec(8.0), colors[0], fade * (1.0 - uk), 2.5)
	shadow(feet, size * 0.6, fade * 0.6)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.origin)
	var reach := _reach(run)
	cracks(feet, reach * (0.9 if mode(run) == &"heaven" else 0.5), 7, int(run.seed), (run.colors[0] as Color).darkened(0.5), al * 0.6)
