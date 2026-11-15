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
## The carried prey's size and its trail's width.
const BODY := 36.0
const BODY_TRAIL := 14.0
## The carried prey's solid, against BODY.
const BODY_SCALE := 1.1
const SLAM_GAP := 6
const CHAIN_LINKS := 6
const REACH_FALLBACK := 80.0
## The segments of a hook.
const HOOK_STEPS := 5


func after_ticks() -> int:
	return AFTER_TICKS


func _arc_pts(a: Vector2, b: Vector2, h: float, steps: int, u: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps * u
		pts.append(a.lerp(b, t) - Vector2(0, h * sin(PI * t)))
	return pts


## A hook as a solid: an arc of thick steel bars with a lit edge and a barbed spike at its tip, from..to radians round `c`.
const HOOK_R := 44.0
## The hook is at most this many px per px of the hit's half width.
const HOOK_PER_HALF := 0.8
const HOOK_BAR := 20.0
func _hook_r(run: Dictionary) -> float:
	return minf(HOOK_R, hit_half(run, HOOK_R) * HOOK_PER_HALF)


func _hook(c: Vector2, r: float, from: float, to: float, al: float) -> void:
	var st := style()
	var steel := lit_tone(st.stone_light.lerp(st.bone, 0.45))
	var prev := c + Vector2.from_angle(from) * r
	for k in HOOK_STEPS:
		var p := c + Vector2.from_angle(lerpf(from, to, float(k + 1) / HOOK_STEPS)) * r
		bar(prev, p, HOOK_BAR * (1.0 - 0.45 * float(k) / HOOK_STEPS), steel, al)
		v.draw_line(prev, p, Color(st.bone, al), 3.0)
		prev = p
	var out := (prev - c).normalized().orthogonal() * signf(to - from)
	solid_blade(prev, prev + out * r * 0.55 + (prev - c).normalized() * r * 0.1, HOOK_BAR * 0.8, st.bone, al)


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := sp_spot(run, REACH_FALLBACK * sp_size(run))
	var age := act_age(run)
	if age < 0:
		cast_mark(spot, 24.0 * startup_share(run) + 8.0, 2.5, colors[0], startup_share(run), al)
		return
	var fade := burst_fade(run) * al
	var u := burst_u(run)
	var e := ease_out(u)
	match run.v:
		&"pile":
			solid_ring(spot, 22.0 + 40.0 * e, 4.0, colors[1], fade)
			dust(spot, 46.0, u, al, int(run.seed), 5)
		&"suplex":
			var behind := to_screen(run.pos) - ahead(run) * 40.0
			for k in 2:
				solid_ring(behind, (20.0 + 38.0 * k) * (0.3 + 0.7 * e), 3.5, colors[k], fade)
		&"throat":
			for k in SLAMS:
				var t := age - k * SLAM_GAP
				if t >= 0 and t < SP_LIFE:
					solid_ring(spot, (18.0 + 14.0 * k) * (0.4 + 0.6 * ease_out(float(t) / SP_LIFE)), 3.5, colors[1], fade)
		_:
			solid_ring(spot, 20.0 + 18.0 * e, 3.5, colors[1], fade)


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
				bar(feet - Vector2(0, 40), from - Vector2(0, 30), 11.0, style().wood_light, fade)
				chain_line(feet - Vector2(0, 30), from - Vector2(0, 22), CHAIN_LINKS, colors, fade, 14.0)
				var tip := from - Vector2(0, 30)
				_hook(tip + Vector2(0, 14), _hook_r(run) * 1.15, PI, TAU * 0.95, fade)
				thick(lune(tip + Vector2(0, 14), _hook_r(run) * 2.0, Vector2.from_angle(-PI * 0.25), 0.3), side_vec(7.0), lit_tone(style().stone_light.lerp(colors[0], 0.3)), minf(1.0, fade * 1.5), 3.0)
			else:
				band_line(feet - Vector2(0, 36), from - Vector2(0, 30), Color(lit_tone(style().stone_light), 0.7 * fade), 6.0, 3.0, 0.7)
				chain_line(feet - Vector2(0, 36), from - Vector2(0, 30), CHAIN_LINKS, colors, fade, 10.0)
				sp_impact(from, sp_radius(run, 0.5), burst_u(run) if age >= 0 else 0.0, fade if age >= 0 else 0.0, colors)
				_hook(from - Vector2(0, 30), _hook_r(run), -PI * 0.2, PI * 1.3, fade)
			if age >= 0:
				var tail := from.lerp(feet, 0.55 * ease_out(burst_u(run)))
				band_line(from, tail, Color(colors[1], 0.9 * fade), 4.0, 3.0, 0.5)
		_:
			var from := feet - Vector2(0, 30) if run.v != &"suplex" else spot - Vector2(0, 30)
			var to := spot if run.v != &"suplex" else feet - ahead(run) * 40.0
			var pts := _arc_pts(from, to, h, 10, clampf(u, 0.05, 1.0) if age < 0 else 1.0)
			# The path as a faint trail on the floor side, the prey as a big solid body with two ghosts behind it.
			band_polyline(pts, Color(colors[0], 0.4 * fade), BODY_TRAIL * 0.6, 3.0, 0.3)
			var head := pts[pts.size() - 1]
			var prev := pts[pts.size() - 2]
			var d := (head - prev).normalized()
			var gp := from.lerp(to, clampf(u, 0.05, 1.0) if age < 0 else 1.0)
			var st := style()
			var bs := BODY * sp_size(run) * BODY_SCALE
			var bodyal := minf(1.0, fade * 1.5)
			drop_shadow(gp + Vector2(0, 30.0), maxf(gp.y - head.y, 0.0) + h * 0.5, bs * 1.3, bodyal * 0.8)
			for g in 2:
				var gi := pts.size() - 2 - g * 2
				if gi >= 1:
					prey_body(pts[gi], (pts[gi] - pts[gi - 1]).normalized(), bs, [Color(colors[0], 0.5), colors[1]], bodyal * (0.3 - 0.12 * g))
			prey_body(head, d, bs, colors, bodyal)
			if age >= 0 and run.v != &"throat":
				floor_pit(to, bs * 0.7, bs * 0.7 * ArenaView.Y_SCALE, 7.0, style().ink, fade)
			if run.v == &"throat" and age < 12:
				fist_block(spot - Vector2(0, h + 10.0), 56.0 * sp_size(run) * 0.5, st.bone.lerp(colors[0], 0.3), minf(1.0, fade * 1.6))
				for k in 3:
					solid_ring(spot - Vector2(0, h * 0.3), (22.0 + 12.0 * k) * (0.6 + 0.4 * ease_out(burst_u(run))), 3.5, colors[1], fade * (1.0 - 0.25 * k))
			if age >= 0:
				sp_impact(to, sp_radius(run, 0.6), burst_u(run), fade, colors)
