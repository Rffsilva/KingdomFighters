extends "res://scripts/game/stages/wild_parts.gd"
## The strikes at the target's spot (Axe Kick, Flying Knee, Headbutt, Tiger Knuckle, Somersault Kick, Dragon Punch,
## Ascending Dragon, Bulwark Bash, Twin Chop, Warden's Chain, Ember Breath): one bold named shape lands where the
## foe stands, with the caster's body doing the rest. A heel falls from above; a knee drives in; a head crashes
## with a spiked ring; a fist with three tiger claws; the arc of a flip with the foot at its top; a fist rising with
## a column of bolts; a serpent of lightning rising to a dragon's head; a shield thrust; two crossing chops; a chain
## cracking with a flame at its end; a cone of flames. The shape stays SP_IMPACT_TICKS and a ring marks the floor.

const LOOK := &"wild_sp_strike"
const AFTER_TICKS := 30
## How far to look for the foe and the strike height over the floor (px).
const SEEK_PX := 170.0
const BODY_HEIGHT := 44.0
## The heel's drop height, the flip's radius, the column's height, the serpent's height (px).
const HEEL_DROP := 120.0
const FLIP_R := 52.0
const COLUMN_H := 120.0
const SERPENT_H := 150.0
## The cone: length, half width (px) and its flames.
const CONE_LEN := 150.0
const CONE_HALF := 55.0
const CONE_FLAMES := 6
## Shape size (px).
const SHAPE := 34.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, SEEK_PX, SP_AHEAD_PX)


func _spot(run: Dictionary, feet: Vector2) -> Vector2:
	return strike_spot(run, feet)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var s := since_strike(run)
	if s < 0 or s > SP_IMPACT_TICKS:
		return
	var spot := _spot(run, feet)
	burst(&"rock", spot, s, run.colors, SHAPE, al, &"ring")
	var m := mode(run)
	if m == &"cone":
		var dir := screen_dir(int(run.facing))
		var side := dir.orthogonal() * CONE_HALF * ArenaView.Y_SCALE
		var tip := feet + dir * CONE_LEN
		v.draw_colored_polygon(PackedVector2Array([feet, tip + side, tip - side]), Color(run.colors[0], 0.3 * al * (1.0 - float(s) / SP_IMPACT_TICKS)))
	if m == &"heel" or m == &"palm":
		cracks(spot, SHAPE * 1.6, 5, int(run.seed), run.colors[0], al * (1.0 - float(s) / SP_IMPACT_TICKS), ease_out(float(s) / 6.0))


func standing(run: Dictionary, al: float) -> void:
	if mode(run) != &"cone":
		return
	var s := since_strike(run)
	if s < 0 or s > SP_IMPACT_TICKS:
		return
	var feet := to_screen(run.pos)
	var dir := screen_dir(int(run.facing))
	var perp := dir.orthogonal()
	var colors: Array = run.colors
	var fade := 1.0 - float(s) / SP_IMPACT_TICKS
	for k in count(CONE_FLAMES):
		var u := (k + 1.0) / CONE_FLAMES
		var off := (noise(k, int(run.seed)) - 0.5) * 2.0 * CONE_HALF * u
		var fpos := feet + dir * CONE_LEN * u * ease_out(minf(float(s) / 4.0, 1.0)) + perp * off * ArenaView.Y_SCALE
		var seed := k + int(run.seed)
		stand(fpos, func() -> void:
			contact_shadow(fpos, 10.0, al * fade)
			v._draw_flame(fpos, 24.0 + 14.0 * u, colors, al * fade, seed + tick() / 3))


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var colors: Array = run.colors
	var dir := screen_dir(int(run.facing))
	var side := side_of(run)
	var s := since_strike(run)
	var w := wind_up(run)
	var spot := _spot(run, feet)
	var at := spot - Vector2(0, BODY_HEIGHT)
	var life := 1.0 - clampf(float(s) / SP_IMPACT_TICKS, 0.0, 1.0)
	if s > SP_IMPACT_TICKS:
		return
	match mode(run):
		&"heel":
			var drop := HEEL_DROP * (1.0 - ease_in(w)) if s < 0 else 0.0
			emblem(&"foot", spot - Vector2(0, BODY_HEIGHT * 0.3 + drop), SHAPE * 1.4, colors, al * (1.0 if s < 0 else life), dir)
		&"knee":
			var from := chest(feet)
			var k := ease_out(w) if s < 0 else 1.0
			var knee := from.lerp(at, k)
			band_line(from, knee, Color(colors[0], al * life), 12.0, 4.0, 0.8)
			v._facet(knee, 11.0, Color(style().ink, al * life))
			v._facet(knee, 8.0, Color(colors[0].lightened(0.2), al * life))
			if s >= 0:
				star(at, SHAPE * 0.9 * ease_out(minf(float(s) / 3.0, 1.0)), 8, Color(colors[0], 0.85 * al * life), colors[1], 0.2)
		&"head":
			var k2 := ease_out(w) if s < 0 else 1.0
			var head := chest(feet).lerp(at, k2)
			v._facet(head, 14.0, Color(style().ink, al * life))
			v._facet(head, 11.0, Color(colors[0].lightened(0.15), al * life))
			if s >= 0:
				star(at + dir * 8.0, SHAPE * 1.1 * ease_out(minf(float(s) / 3.0, 1.0)), 10, Color(colors[1], 0.8 * al * life), colors[0], 0.0)
		&"tiger":
			var k3 := ease_out(w) if s < 0 else 1.0
			emblem(&"fist", chest(feet).lerp(at, k3), SHAPE * 1.1, colors, al * life, dir)
			if s >= 0:
				for n in 3:
					var o := (n - 1) * 11.0
					var p0 := at + Vector2(-22.0 * side, -26.0 + o)
					var p1 := at + Vector2(24.0 * side, 22.0 + o)
					band_line(p0.lerp(p1, 0.0), p0.lerp(p1, ease_out(minf(float(s) / 3.0, 1.0))), Color(colors[1], al * life), 4.0, 3.0, 0.8)
		&"flip":
			var span := w if s < 0 else 1.0
			var c0 := chest(feet) + Vector2(-side * 10.0, 0)
			arc(c0, FLIP_R, -PI * 0.15 if side > 0 else PI * 1.15, -PI * 0.15 - PI * 0.95 * span if side > 0 else PI * 1.15 + PI * 0.95 * span,
				Color(colors[0], 0.9 * al * life), 6.0, 18)
			var ang := (-PI * 0.15 - PI * 0.95 * span) if side > 0 else (PI * 1.15 + PI * 0.95 * span)
			emblem(&"foot", c0 + Vector2.from_angle(ang) * FLIP_R, 24.0, colors, al * life, Vector2.from_angle(ang + PI * 0.5 * side))
		&"dragon":
			var rise := ease_out(w) if s < 0 else 1.0
			var base := feet + dir * 20.0
			for n in 3:
				var hgt := COLUMN_H * rise * (0.25 + 0.25 * n)
				emblem(&"bolt", base - Vector2(0, hgt), 30.0 - 4.0 * n, colors, al * life * (1.0 - 0.2 * n), dir)
			emblem(&"fist", base - Vector2(0, COLUMN_H * rise * 0.25 + 10.0), 26.0, colors, al * life, Vector2(0, -1))
		&"serpent":
			var rise2 := ease_out(w) if s < 0 else 1.0
			var pts := PackedVector2Array()
			for n in 13:
				var u := float(n) / 12.0 * rise2
				pts.append(feet + dir * 10.0 + Vector2(sin(u * 9.0 + tick() * 0.2) * 22.0 * u, -SERPENT_H * u))
			band_polyline(pts, Color(colors[0], al * life), 12.0, 4.0, 0.8)
			band_polyline(pts, Color(colors[1], 0.7 * al * life), 4.0, 0.0, 0.0)
			beast_head(&"dragon", pts[pts.size() - 1] + Vector2(0, -12.0), 16.0, side, 0.5 * rise2, Color(colors[0].lightened(0.1), al * life), colors[1], al * life, -PI * 0.5 * side)
		&"bash":
			var k4 := ease_out(w) if s < 0 else 1.0
			emblem(&"shield", chest(feet).lerp(at, k4) , SHAPE * 1.5, colors, al * life, dir)
		&"chop":
			for n in 2:
				var t0 := n * 6
				var su := clampf(float(s - t0) / 4.0, 0.0, 1.0)
				if s < t0 and s >= 0:
					su = 0.0
				if s < 0:
					su = 0.0
				var sx := side * (1.0 if n == 0 else -1.0)
				var a0 := at + Vector2(-34.0 * sx, -34.0)
				var a1 := at + Vector2(34.0 * sx, 30.0)
				if su > 0.0:
					band_line(a0, a0.lerp(a1, ease_out(su)), Color(colors[n % 2], al * life), 6.0, 4.0, 0.8)
			if s < 0:
				emblem(&"blade", chest(feet) + Vector2(side * 14.0, -34.0 * w), 28.0, colors, al, dir, -PI * 0.3 * side)
		&"chain":
			var hand := chest(feet) + dir * 14.0
			var tipc := hand.lerp(at, ease_out(w) if s < 0 else 1.0)
			var linkn := 9
			for n in linkn:
				var u2 := (n + 0.5) / linkn
				var p := hand.lerp(tipc, u2) + Vector2(0, sin(u2 * PI) * -8.0)
				v.draw_colored_polygon(ellipse_pts(p, 4.0, 6), Color(style().iron, al * life))
			if s >= 0:
				emblem(&"flame", tipc, 26.0, colors, al * life)
		&"cone":
			if s < 0:
				emblem(&"flame", chest(feet) + dir * 26.0, 18.0 * w, colors, al * w)
