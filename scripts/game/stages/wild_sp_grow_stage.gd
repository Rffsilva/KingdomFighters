extends "res://scripts/game/stages/wild_parts.gd"
## Things that grow out of the ground or the hand (Earth Spike, Entangling Roots, Thorn Lash, Tinker's Net). Spike: a
## little spike erupts every few steps behind the travelling projectile and a great stone spike with four small ones
## stands where it lands, rising then sinking. Roots: wavy root strands crawl across the floor from the feet to the
## projectile and, where it lands, curved roots stand round the target and lean in. Lash: a thorned vine whips from
## the hand to the projectile's head. Net: a net opens in the air on the projectile and lies on the floor over
## the target for a while.

const LOOK := &"wild_sp_grow"
const AFTER_TICKS := 150
## Spike trail: spacing along the path (px), height (px).
const TRAIL_GAP := 26.0
const TRAIL_H := 20.0
## The great spike: height (px), width, and the ticks it takes to rise and how long it holds.
const BIG_H := 150.0
const BIG_W := 44.0
const RISE_TICKS := 5
const HOLD_TICKS := 28
## Roots: strands, wave amplitude (px) and the roots round the target.
const STRANDS := 4
const WAVE := 10.0
const ROOT_COUNT := 8
const ROOT_H := 96.0
const ROOT_RING := 46.0
const ROOT_TICKS := 90
## The vine: thorns and sag (px).
const THORNS := 9
const SAG := 14.0
## Line widths (px): root strands, root bodies, the lash vine; the lash lingers on the target this many ticks.
const STRAND_W := 9.0
const ROOT_W := 13.0
const VINE_W := 10.0
const VINE_HOLD := 26
## The net: size in the air (px) and on the floor, ticks it lies.
const NET_AIR := 46.0
const NET_FLOOR := 84.0
const NET_TICKS := 100


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var kind: StringName = {&"spike": &"rock", &"roots": &"swirl", &"vine": &"leaf", &"net": &"net"}.get(mode(run), &"leaf")
	gather_over(run, feet, kind, al)


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.origin)
	var m := mode(run)
	for s in shots(run):
		if m == &"roots":
			for k in STRANDS:
				var pts := PackedVector2Array()
				var steps := 10
				for n in steps + 1:
					var u := float(n) / steps
					var base: Vector2 = feet.lerp(s.foot, u)
					var wob := sin(u * 9.0 + k * 2.0 + tick() * 0.1) * WAVE * (k - 1 + 0.4) * minf(u * 3.0, 1.0)
					pts.append(base + Vector2(0, wob * ArenaView.Y_SCALE))
				chain_blades(pts, STRAND_W - k * 1.0, style().wood, al)
		elif m == &"spike":
			shadow(s.foot, 14.0, al * 0.5)
	var hit := impact(run, ROOT_TICKS if m == &"roots" else NET_TICKS)
	if hit.is_empty():
		return
	var age: int = hit.age
	if m == &"net":
		var fade := 1.0 - clampf(float(age - 6) / NET_TICKS, 0.0, 1.0)
		var u := ease_out(minf(float(age) / 6.0, 1.0))
		var r := minf(NET_FLOOR, hit_radius(run, NET_FLOOR) + SP_BURST_PAD) * u
		floor_plate(hit.foot, r, r * ArenaView.Y_SCALE, 2.5, Color(colors[0], 0.35), al * fade)
		floor_wave(hit.foot, r * 0.95, 6.0, 3.0, colors[0], al * fade)
		for k in range(-2, 3):
			var off := k * r * 0.4
			var half := sqrt(maxf(r * r - off * off, 0.0))
			band_line(hit.foot + Vector2(off, -half * ArenaView.Y_SCALE), hit.foot + Vector2(off, half * ArenaView.Y_SCALE),
				Color(colors[1], 0.8 * al * fade), 2.0, 1.5, 0.5)
			band_line(hit.foot + Vector2(-half, off * ArenaView.Y_SCALE), hit.foot + Vector2(half, off * ArenaView.Y_SCALE),
				Color(colors[1], 0.8 * al * fade), 2.0, 1.5, 0.5)
	elif m == &"vine" or m == &"spike":
		burst(&"leaf" if m == &"vine" else &"rock", hit.foot, age, colors, 30.0, al, &"ring")
		if m == &"spike":
			var ca := ease_out(minf(float(age + 1) / RISE_TICKS, 1.0)) * (1.0 - clampf(float(age - HOLD_TICKS) / 8.0, 0.0, 1.0))
			cracks(hit.foot, BIG_W * 2.4, 5, int(run.seed), colors[1], al * ca, ca)


func standing(run: Dictionary, al: float) -> void:
	var m := mode(run)
	var colors: Array = run.colors
	if m == &"spike":
		for s in shots(run):
			var foot: Vector2 = s.foot
			var dir: Vector2 = s.dir
			var path_px: float = (foot - to_screen(run.origin)).length()
			var n := mini(int(path_px / TRAIL_GAP), count(8))
			for k in n:
				var at: Vector2 = foot - dir * TRAIL_GAP * (k + 1)
				var h := TRAIL_H * (1.0 - float(k) / (n + 1)) 
				stand(at, func() -> void:
					contact_shadow(at, 8.0, al)
					spike(at, h, 10.0, style().stone_light, al, 3.0))
	var hit := impact(run, HOLD_TICKS)
	if m == &"spike":
		if hit.is_empty():
			return
		var age: int = hit.age
		var up := ease_out(clampf(float(age + 1) / RISE_TICKS, 0.0, 1.0)) * (1.0 - clampf(float(age - HOLD_TICKS) / 8.0, 0.0, 1.0))
		var foot2: Vector2 = hit.foot
		if up > 0.02:
			stand(foot2, func() -> void:
				contact_shadow(foot2, BIG_W, al)
				for k in 4:
					var ang := TAU * k / 4.0 + 0.6
					var p := foot2 + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * BIG_W * 0.9
					spike(p, BIG_H * 0.4 * up, BIG_W * 0.4, style().stone, al, cos(ang) * 6.0)
				spike(foot2, BIG_H * up, BIG_W, style().stone_light, al, 0.0)
				if reduced():
					return
				solid_ball(foot2 - Vector2(0, BIG_H * up * 0.5), 4.0, colors[1], 0.7 * al * up, false))
	elif m == &"roots":
		var rhit := impact(run, ROOT_TICKS)
		if rhit.is_empty():
			return
		var age2: int = rhit.age
		var fade := 1.0 - clampf(float(age2 - 20) / (ROOT_TICKS - 20), 0.0, 1.0)
		var up2 := ease_out(minf(float(age2 + 1) / 8.0, 1.0)) * fade
		var foot3: Vector2 = rhit.foot
		for k in ROOT_COUNT:
			var ang2 := TAU * k / ROOT_COUNT
			var p2 := foot3 + Vector2(cos(ang2), sin(ang2) * ArenaView.Y_SCALE) * ROOT_RING
			stand(p2, func() -> void:
				contact_shadow(p2, 8.0, al)
				bone_root(p2, ROOT_H * up2 * (0.8 + 0.4 * noise(k, 21)), -cos(ang2) * 14.0, al))


## A curved root: a brown band rising from `foot` bending `bend` px toward the middle, with a thorn.
func bone_root(foot: Vector2, h: float, bend: float, al: float) -> void:
	if h < 3.0:
		return
	var pts := PackedVector2Array()
	for s in 6:
		var u := float(s) / 5.0
		pts.append(foot + Vector2(bend * u * u, -h * u))
	cast(foot, 8.0, h, al)
	chain_blades(pts, ROOT_W, style().wood, al, true)
	solid_blade(pts[3], pts[3] + Vector2(-bend * 0.3 + 4.0, -h * 0.15), 4.0, style().wood.lightened(0.1), al)




func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var m := mode(run)
	var feet := to_screen(run.pos)
	if m == &"vine" and shots(run).is_empty():
		var vhit := impact(run)
		if not vhit.is_empty() and int(vhit.age) < VINE_HOLD:
			var hand := chest(feet) + screen_dir(int(run.facing)) * 14.0
			var tip: Vector2 = vhit.foot - Vector2(0, SP_SHOT_LIFT)
			var held := PackedVector2Array()
			for n in 11:
				var u := float(n) / 10.0
				held.append(hand.lerp(tip, u) + Vector2(0, sin(u * PI) * SAG * 0.6 * sin(float(vhit.age) * 0.4 + u * 5.0)))
			var vf := al * (1.0 - clampf(float(int(vhit.age) - VINE_HOLD / 2) / (VINE_HOLD / 2.0), 0.0, 1.0))
			chain_blades(held, VINE_W, colors[0], vf)
			emblem(&"leaf", tip, 30.0, colors, vf, screen_dir(int(run.facing)), 0.0, false)
	for s in shots(run):
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT)
		if m == &"vine":
			var hand := chest(feet) + screen_dir(int(run.facing)) * 14.0
			var pts := PackedVector2Array()
			var steps := 10
			for n in steps + 1:
				var u := float(n) / steps
				pts.append(hand.lerp(c, u) + Vector2(0, sin(u * PI) * SAG * sin(tick() * 0.5 + u * 5.0)))
			chain_blades(pts, VINE_W, colors[0], al)
			for n in THORNS:
				var u2 := (n + 0.5) / THORNS
				var at: Vector2 = pts[int(u2 * steps)]
				var nrm := (c - hand).orthogonal().normalized() * (4.0 if n % 2 == 0 else -4.0)
				solid_blade(at, at + nrm * 3.4, 7.0, colors[1], al)
			drop_shadow(s.foot, SP_SHOT_LIFT, s.size, al * 0.8)
			emblem(&"leaf", c, s.size * 1.5, colors, al, s.dir, tick() * 0.2, false)
		elif m == &"net":
			drop_shadow(s.foot, SP_SHOT_LIFT, NET_AIR, al * 0.8)
			emblem(&"net", c, minf(NET_AIR * (0.6 + 0.8 * s.u), float(s.fit)), colors, al, s.dir, 0.0, false)
		elif m == &"roots":
			emblem(&"swirl", c, s.size * 0.8, [style().wood, colors[1]], al, s.dir, tick() * 0.2, false)
		else:
			drop_shadow(s.foot, SP_SHOT_LIFT, s.size * 0.8, al * 0.8)
			emblem(&"rock", c, s.size * 0.6, colors, al * 0.9, s.dir, tick() * 0.25, false)
