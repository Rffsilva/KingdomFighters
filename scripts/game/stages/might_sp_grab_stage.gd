extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's and Gladiator's grabs and hooks (Piledriver, Suplex Quake, Throat Crusher, Gut Hook, Reaping
## Hook, Bloodfang style yanks): a clutching hand at the prey, the path the prey travels as an arc with an arrow
## and the spot they land with a ring. Variants (`v`): `pile` a straight drop with downward ticks and a dust
## pit; `suplex` a high arc over the caster's back and a rippling double ring; `throat` a raised hand and three
## slam rings; `hook` a hook and a chain pulling in; `reap` a long halberd hook with an arrow pulling in.

const LOOK := &"might_sp_grab"
const AFTER_TICKS := 26
const GRIP := 30.0
const ARC_HEIGHT := {&"pile": 90.0, &"suplex": 120.0, &"throat": 60.0, &"hook": 0.0, &"reap": 10.0}
const SLAMS := 3
const SLAM_GAP := 6
const CHAIN_LINKS := 6
const REACH_FALLBACK := 80.0


func after_ticks() -> int:
	return AFTER_TICKS


func _arc_pts(a: Vector2, b: Vector2, h: float, steps: int, u: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps * u
		pts.append(a.lerp(b, t) - Vector2(0, h * sin(PI * t)))
	return pts


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := sp_spot(run, REACH_FALLBACK * sp_size(run))
	var age := act_age(run)
	if age < 0:
		floor_arc(spot, 24.0 * startup_share(run) + 8.0, 0.0, TAU, Color(colors[0], 0.7 * al), 2.5)
		return
	var fade := burst_fade(run) * al
	var u := burst_u(run)
	var e := ease_out(u)
	match run.v:
		&"pile":
			floor_arc(spot, 22.0 + 40.0 * e, 0.0, TAU, Color(colors[1], fade), 4.0)
			dust(spot, 46.0, u, al, int(run.seed), 5)
		&"suplex":
			var behind := to_screen(run.pos) - ahead(run) * 40.0
			for k in 2:
				floor_arc(behind, (20.0 + 38.0 * k) * (0.3 + 0.7 * e), 0.0, TAU, Color(colors[k], fade), 3.5)
		&"throat":
			for k in SLAMS:
				var t := age - k * SLAM_GAP
				if t >= 0 and t < SP_LIFE:
					floor_arc(spot, (18.0 + 14.0 * k) * (0.4 + 0.6 * ease_out(float(t) / SP_LIFE)), 0.0, TAU, Color(colors[1], fade), 3.5)
		_:
			floor_arc(spot, 20.0 + 18.0 * e, 0.0, TAU, Color(colors[1], fade), 3.5)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.pos)
	var spot := sp_spot(run, REACH_FALLBACK * sp_size(run))
	var age := act_age(run)
	if age > SP_LIFE:
		return
	var fade := al * (1.0 if age < 0 else burst_fade(run))
	var h := float(ARC_HEIGHT.get(run.v, 40.0)) * sp_size(run)
	var u := 1.0 if age >= 0 else startup_share(run)
	match run.v:
		&"hook", &"reap":
			var from := spot if run.v == &"hook" else spot + ahead(run) * 20.0
			if run.v == &"reap":
				band_line(feet - Vector2(0, 40), from - Vector2(0, 30), Color(style().wood_light, fade), 5.0, 3.0, 0.8)
				var tip := from - Vector2(0, 30)
				arc(tip + Vector2(0, 14), 16.0, PI, TAU * 0.95, Color(style().bone, fade), 5.0, 12)
			else:
				chain_line(feet - Vector2(0, 36), from - Vector2(0, 30), CHAIN_LINKS, colors, fade)
				arc(from - Vector2(0, 30), 14.0, -PI * 0.2, PI * 1.3, Color(style().bone, fade), 5.0, 12)
			if age >= 0:
				var tail := from.lerp(feet, 0.55 * ease_out(burst_u(run)))
				band_line(from, tail, Color(colors[1], 0.9 * fade), 4.0, 3.0, 0.5)
		_:
			var from := feet - Vector2(0, 30) if run.v != &"suplex" else spot - Vector2(0, 30)
			var to := spot if run.v != &"suplex" else feet - ahead(run) * 40.0
			var pts := _arc_pts(from, to, h, 10, clampf(u, 0.05, 1.0) if age < 0 else 1.0)
			band_polyline(pts, Color(colors[0], 0.85 * fade), 6.0, 3.0, 0.6)
			var head := pts[pts.size() - 1]
			var prev := pts[pts.size() - 2]
			var d := (head - prev).normalized()
			inked(PackedVector2Array([head + d * 12.0, head + d.orthogonal() * 8.0, head - d.orthogonal() * 8.0]), Color(colors[1], fade), 2.5)
			if run.v == &"throat" and age < 8:
				for k in 4:
					band_line(spot - Vector2(0, h) + Vector2((k - 1.5) * 8.0, 0), spot - Vector2(0, h - 22.0) + Vector2((k - 1.5) * 8.0, 0), Color(style().bone, fade), 4.0, 3.0, 0.7)
