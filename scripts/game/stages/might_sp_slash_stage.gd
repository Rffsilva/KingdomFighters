extends "res://scripts/game/stages/might_parts.gd"
## The Gladiator's and Barbarian's cuts in front of the caster (Bloodfang Rend, Gut Cleave, Crimson Gash,
## Headsman's Cleave, Thumbs Down, Worldbreaker Swing, Worldsplitter Flail): one bold mark at the spot, drawn
## upright at chest height with a shadow on the floor under it. Variants (`v`): `rend` two crossing crescents
## with blood; `rise` one rising diagonal crescent and drops; `gash` four parallel quick slashes;
## `headsman` a heavy overhead diagonal and a chop block ring; `thumb` a thumb-down glyph over a rising and a
## chopping cut; `sweep` a huge floor crescent (Worldbreaker); `flail` the same with a spiked ball at its end.

const LOOK := &"might_sp_slash"
const AFTER_TICKS := 24
const SLASH := 70.0
const SLASH_SCALE := 0.9
## The thumb-down hand over the cut: its size and how high above the cut it hangs.
const THUMB_SIZE := 92.0
const THUMB_WIND := 0.9
const THUMB_LIFT := 62.0
const LIFT := 46.0
const GASH_LINES := 4
const GASH_GAP := 11.0
const DROPS := 4
const AHEAD := 70.0
const SWEEP_SPAN := 1.3
## How much the facing's depth slants a cut on screen.
const SLASH_SLANT := 0.35


func after_ticks() -> int:
	return AFTER_TICKS


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.pos)
	var age := act_age(run)
	if age < 0:
		return
	var fade := burst_fade(run) * al
	var e := ease_out(burst_u(run))
	if run.v in [&"sweep", &"flail"]:
		var d := flat_dir(run)
		var base := atan2(d.y, d.x)
		var r := sp_radius(run, 1.0)
		var scar := PackedVector2Array()
		for n in 13:
			scar.append(ground(feet, Vector2.from_angle(base + SWEEP_SPAN * e * (2.0 * n / 12.0 - 1.0)) * r * 0.75))
		floor_crack(scar, 14.0, 5.0, colors[0], fade, 0.8)
		floor_crack(scar, 4.0, 1.0, colors[1], fade, 1.0)
		if run.v == &"flail":
			var tip := ground(feet, Vector2.from_angle(base + SWEEP_SPAN * (2.0 * e - 1.0)) * r * 0.75)
			spiked_ball(tip - Vector2(0, 14), 12.0, 6, style().stone_light.lerp(colors[0], 0.3), fade)
	else:
		sp_impact(sp_spot(run, AHEAD * sp_size(run)), sp_radius(run, 0.6), burst_u(run), fade, colors)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v in [&"sweep", &"flail"]:
		return
	var colors: Array = run.colors
	var spot := sp_spot(run, AHEAD * sp_size(run))
	var age := act_age(run)
	var d := ahead(run)
	var fade := al * (0.0 if age < 0 else burst_fade(run))
	if run.v == &"thumb" and age < 0:
		# The hand comes down through the wind-up, so the verdict shows before the cut.
		fade = al * startup_share(run) * THUMB_WIND
	if fade <= 0.01:
		return
	var e := ease_out(clampf(float(age) / 8.0, 0.0, 1.0))
	var c := spot - Vector2(0, LIFT)
	var s := SLASH * sp_size(run) * SLASH_SCALE
	cast(spot, 16.0, LIFT, fade)
	# The cut lies in the plane that holds the facing (seen from the side, wide), never edge on as a bar.
	var span := Vector2(1.0 if d.x >= 0.0 else -1.0, d.y * SLASH_SLANT)
	var turn_pts := func(local: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in local:
			out.append(spot + span * q.x + Vector2(0, q.y))
		return out
	var mid := Vector2(0, -LIFT)
	match run.v:
		&"rend":
			for k in 2:
				var tilt := -0.6 if k == 0 else 0.6
				thick(turn_pts.call(lune(mid, s * 0.8 * e, Vector2.from_angle(tilt), 0.26)), side_vec(s * 0.1), colors[k], minf(1.0, fade * 1.6), 3.5)
		&"rise":
			thick(turn_pts.call(lune(mid + Vector2(0, 10), s * 0.9 * e, Vector2(1.0, -0.9).normalized(), 0.24)), side_vec(s * 0.1), colors[0], minf(1.0, fade * 1.6), 3.5)
		&"gash":
			for k in GASH_LINES:
				var o := Vector2((k - 1.5) * GASH_GAP, (k - 1.5) * 3.0)
				var seg: PackedVector2Array = turn_pts.call(PackedVector2Array([mid + o + Vector2(-s * 0.5, -s * 0.4) * e, mid + o + Vector2(s * 0.5, s * 0.4) * e]))
				band_line(seg[0], seg[1], Color(lit_tone(colors[k % 2]), fade), 9.0, 3.0, 0.7)
		&"headsman":
			chop_axe(spot - Vector2(0, s * 0.62), Vector2(0.1, 1.0), s * 0.55, colors, minf(1.0, fade * 1.8))
			var seg2: PackedVector2Array = turn_pts.call(PackedVector2Array([mid + Vector2(-s * 0.4, -s) * e, mid + Vector2(s * 0.1, 8)]))
			band_line(seg2[0], seg2[1], Color(colors[0], fade), 16.0, 4.0, 0.7)
			band_line(seg2[0], seg2[1], Color(colors[1], fade), 4.0, 0.0, 0.0)
		&"thumb":
			thumb_down(c - Vector2(0, THUMB_LIFT + (THUMB_SIZE * 0.5 * (1.0 - ease_out(maxf(startup_share(run), float(age >= 0))))) ), THUMB_SIZE, style().bone.lerp(colors[1], 0.25), minf(1.0, fade * 1.6))
			thick(turn_pts.call(lune(mid, s * 0.8 * e, Vector2(1.0, -0.9).normalized(), 0.24)), side_vec(s * 0.1), colors[0], minf(1.0, fade * 1.6), 3.5)
	if run.v in [&"rend", &"rise"]:
		for k in DROPS:
			solid_ball(c + Vector2((noise(k, 3) - 0.5) * s, (noise(k, 5) * s * 0.5) * e), 3.5, style().health, 0.9 * fade, false)
