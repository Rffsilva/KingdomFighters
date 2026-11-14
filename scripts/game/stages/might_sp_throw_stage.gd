extends "res://scripts/game/stages/might_parts.gd"
## The thrown Specials (Boulder Hurl, Boulder Toss, Stone Fling, Worldtree Spear, Hurled Hatchet, Earthrender):
## the picture is drawn AT the live projectile (the shared look is hidden), lifted over its floor point with a
## shadow below. Variants (`v`): `boulder` a rolling stone with a dust trail; `fling` a smaller rock with
## fragments; `spear` a long spear and a wave of force arcs; `hatchet` a spinning axe with a ring of arcs;
## `rend` a crack torn along the floor from the caster to the projectile.

const LOOK := &"might_sp_throw"
const AFTER_TICKS := 44
## The spear stays planted and the rending stays up this many ticks after the hit; how many roots / spires.
const LINGER := 40.0
const ROOTS := 6
const ROOT_H := 46.0
const PLANT_LEN := 150.0
const REND_SPIRES := 5
const REND_SPIRE_H := 95.0
const LIFT := 34.0
const STONE := {&"boulder": 30.0, &"toss": 28.0, &"fling": 24.0}
## The landing burst of a thrown stone: crater size, flung chunks and how high they fly.
const CRATER_R := 46.0
const CHUNKS := 6
const CHUNK_R := 11.0
const CHUNK_FLY := 60.0
const HATCHET_SIZE := 52.0
## The throw: from this share of the wind-up the stone leaves the hoist and flies toward the target (px ahead, px down).
const THROW_FROM := 0.45
const THROW_AHEAD := 120.0
const THROW_DOWN := 70.0
const SPEAR_LEN := 70.0
const WAVES := 3
const SPIN_SPEED := 0.6
const FRAGMENTS := 3


func after_ticks() -> int:
	return AFTER_TICKS


func keep_projectiles() -> bool:
	return false


func draw_floor(run: Dictionary, al: float) -> void:
	var sh := shot(run)
	if run.v == &"rend" and sh.seen:
		var feet := to_screen(run.origin)
		var d := flat_dir(run)
		var dist := (Vector2(sh.pos) - feet).length() / maxf(0.3, ArenaView.Y_SCALE)
		crack(feet, d * 20.0, d, maxf(dist, 20.0), 14.0, run.colors, al, int(run.seed), 1.0, true)
	elif sh.alive:
		drop_shadow(Vector2(sh.pos), LIFT, 34.0 * sp_size(run), al)


## Above the caster's head, where a thrown thing is hoisted.
const HOIST := 120.0
func feet_lift(run: Dictionary) -> Vector2:
	return to_screen(run.pos) - Vector2(0, HOIST)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var sh := shot(run)
	if not sh.seen and int(run.hit_tick) >= 0:
		# The projectile was too quick to see: the hit's spot stands in.
		_linger(run, to_screen(run.hit_pos), al, float(tick() - int(run.hit_tick)))
		return
	if not sh.seen:
		# The wind-up: the thing hoisted over the caster's head, growing until it is thrown.
		if act_age(run) < SP_LIFE and run.v in [&"boulder", &"toss", &"fling", &"hatchet"]:
			var up := feet_lift(run)
			var r0: float = float(STONE.get(run.v, 16.0)) * sp_size(run) * 1.2 * (0.5 + 0.5 * startup_share(run))
			if run.v == &"hatchet":
				axe(up, Vector2(0.2, -1.0), r0 * 1.6, colors, al, 0.0)
			else:
				var tu := ease_out(clampf((startup_share(run) - THROW_FROM) / (1.0 - THROW_FROM), 0.0, 1.0)) if int(run.at) < run.action.startup else 1.0
				var thrown := up + ahead(run) * THROW_AHEAD * tu + Vector2(0, THROW_DOWN * tu)
				if tu > 0.0:
					speed_lines(thrown, -ahead(run), 3, 30.0, 24.0, al * tu, colors, int(run.seed))
				rock(thrown, r0, int(run.seed), al, lit_tone(colors[0]))
		elif act_age(run) < SP_LIFE and run.v == &"spear":
			# The spear raised over the caster's head, pointing ahead, growing as it is drawn back.
			var up2 := feet_lift(run)
			var d0 := ahead(run)
			var g := 0.5 + 0.5 * startup_share(run)
			bar(up2 - d0 * PLANT_LEN * 0.5 * g, up2 + d0 * PLANT_LEN * 0.4 * g, 8.0, style().wood_light, al)
			solid_blade(up2 + d0 * PLANT_LEN * 0.35 * g, up2 + d0 * PLANT_LEN * 0.75 * g, 26.0, style().bone, al)
		elif act_age(run) < SP_LIFE and run.v == &"rend":
			ring(to_screen(run.pos), 60.0 * (1.5 - 0.5 * startup_share(run)), colors, al * startup_share(run), 5.0)
		return
	var p: Vector2 = sh.pos
	if not sh.alive:
		var ut := clampf(float(tick() - int(run.shot_end if run.has("shot_end") else tick())) / 16.0, 0.0, 1.0)
		dust(p, 70.0, ut, al, int(run.seed), 6)
		if run.v in [&"boulder", &"toss", &"fling"]:
			floor_pit(p, CRATER_R, CRATER_R * ArenaView.Y_SCALE, 8.0, style().ink, al * (1.0 - ut))
			for k in count(CHUNKS):
				var ang := TAU * k / CHUNKS + 0.4
				var at := ground(p, Vector2.from_angle(ang) * CRATER_R * 1.6 * ease_out(ut))
				rock(at - Vector2(0, sin(PI * ut) * CHUNK_FLY * (0.6 + 0.4 * noise(k, 4))), CHUNK_R, k, al * (1.0 - ut * 0.6), lit_tone(colors[0]))
		elif run.v == &"hatchet":
			wash(p - Vector2(0, LIFT), 80.0, Color(lit_tone(colors[1]), 0.5 * al * (1.0 - ut)))
		sp_impact(p, sp_radius(run, 0.6), ut, al * (1.0 - ut), colors)
		_linger(run, p, al, float(tick() - int(run.shot_end if run.has("shot_end") else tick())))
		return
	var c := p - Vector2(0, LIFT)
	var back: Vector2 = (Vector2(sh.from) - p).normalized() if Vector2(sh.from).distance_to(p) > 2.0 else -ahead(run)
	var spin := float(sh.age) * SPIN_SPEED
	band_line(Vector2(sh.from) - Vector2(0, LIFT), c, Color(lit_tone(colors[1]), 0.55 * al), 14.0 * sp_size(run) * 0.5, 0.0, 0.0)
	match run.v:
		&"boulder", &"toss", &"fling":
			var r: float = float(STONE[run.v]) * sp_size(run) * 1.2
			drop_shadow(p, LIFT, r * 1.6, al)
			rock(c, r, int(run.seed) + int(spin) % 3, al, lit_tone(colors[0]))
			speed_lines(c, -back, 3, 30.0, 24.0, al, colors, int(run.seed))
			if run.v == &"fling":
				for k in FRAGMENTS:
					rock(c + back * (14.0 + 10.0 * k) + Vector2(0, (k - 1) * 8.0), 4.0, k, al, colors[0])
		&"spear":
			var d := -back
			bar(c - d * SPEAR_LEN * 0.6, c + d * SPEAR_LEN * 0.5, 6.0, style().wood_light, al)
			solid_blade(c + d * SPEAR_LEN * 0.4, c + d * SPEAR_LEN * 0.9, 18.0, style().bone, al)
			for k in WAVES:
				var o := c - d * (20.0 + 22.0 * k)
				var pts := PackedVector2Array([o + d.orthogonal() * (22.0 - 5.0 * k) - d * 8.0, o + d * 6.0, o - d.orthogonal() * (22.0 - 5.0 * k) - d * 8.0])
				v.draw_polyline(pts, Color(colors[k % 2], al * (1.0 - 0.25 * k)), 4.0)
		&"hatchet":
			axe(c, Vector2.from_angle(spin), HATCHET_SIZE * minf(sp_size(run), 2.6) * 0.9, colors, al, spin * 0.8)
			for k in 3:
				arc(c, 40.0 + 8.0 * k, spin + 1.0 - 0.5 * k, spin + 2.6, Color(lit_tone(colors[1]), (0.8 - 0.2 * k) * al), 7.0 - 2.0 * k, 10)
		&"rend":
			spire(p, 26.0 * sp_size(run) + 8.0, 12.0, al, colors[0], 0.0)


## What stays after the hit: the spear planted in the floor with roots bursting round it; the rending's spires
## standing along the torn floor. Both fade out over LINGER ticks.
func _linger(run: Dictionary, p: Vector2, al: float, t: float) -> void:
	var fade := clampf(1.0 - (t - LINGER * 0.5) / (LINGER * 0.5), 0.0, 1.0) * al
	if fade <= 0.0:
		return
	var rise := ease_out(clampf(t / 6.0, 0.0, 1.0))
	var colors: Array = run.colors
	var back := Vector2.from_angle(0.0)
	if run.has("shot_from"):
		var dd := p - to_screen(run.pos)
		back = dd.normalized() if dd.length() > 2.0 else ahead(run)
	match run.v:
		&"spear":
			var tip := p
			var tail := p - Vector2(back.x * 30.0, PLANT_LEN * rise)
			cast(p, 14.0, 40.0, fade)
			bar(tip, tail, 8.0, style().wood_light, fade)
			solid_blade(tip + Vector2(0, 6.0), tip - (tip - tail).normalized() * 40.0, 24.0, style().bone, fade)
			for k in ROOTS:
				var ang := TAU * (k + 0.3) / ROOTS
				var base := ground(p, Vector2.from_angle(ang) * 50.0 * rise)
				spire(base, ROOT_H * sp_size(run) * 0.5 * rise + 8.0, 14.0, fade, colors[0], cos(ang) * 6.0)
		&"rend":
			var from := to_screen(run.origin)
			for k in REND_SPIRES:
				var base2 := from.lerp(p, 0.35 + 0.65 * float(k) / (REND_SPIRES - 1)) + Vector2(0, (noise(k, 5) - 0.5) * 30.0)
				spire(base2, REND_SPIRE_H * rise * (0.6 + 0.5 * noise(k, 2)) + 6.0, 28.0, fade, colors[0], (noise(k, 7) - 0.5) * 20.0)
