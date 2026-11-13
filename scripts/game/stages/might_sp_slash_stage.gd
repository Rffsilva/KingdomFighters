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
const LIFT := 46.0
const GASH_LINES := 4
const GASH_GAP := 11.0
const DROPS := 4
const AHEAD := 70.0
const SWEEP_SPAN := 1.3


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
		floor_arc(feet, r * 0.75, base - SWEEP_SPAN * e, base + SWEEP_SPAN * e, Color(colors[0], fade), 10.0)
		floor_arc(feet, r * 0.75, base - SWEEP_SPAN * e, base + SWEEP_SPAN * e, Color(colors[1], fade), 4.0, 0.0)
		if run.v == &"flail":
			var tip := ground(feet, Vector2.from_angle(base + SWEEP_SPAN * (2.0 * e - 1.0)) * r * 0.75)
			spiked_ball(tip - Vector2(0, 14), 12.0, 6, style().stone_light.lerp(colors[0], 0.3), fade)
	elif run.v == &"headsman":
		floor_arc(sp_spot(run, AHEAD), 20.0 + 30.0 * e, 0.0, TAU, Color(colors[1], fade), 3.5)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v in [&"sweep", &"flail"]:
		return
	var colors: Array = run.colors
	var spot := sp_spot(run, AHEAD * sp_size(run))
	var age := act_age(run)
	var d := ahead(run)
	var fade := al * (0.0 if age < 0 else burst_fade(run))
	if fade <= 0.01:
		return
	var e := ease_out(clampf(float(age) / 8.0, 0.0, 1.0))
	var c := spot - Vector2(0, LIFT)
	var s := SLASH * sp_size(run) * 1.3
	shadow(spot, 20.0, fade)
	match run.v:
		&"rend":
			for k in 2:
				var tilt := (-0.6 if k == 0 else 0.6) + (PI if d.x < 0 else 0.0)
				inked(lune(c, s * 0.5 * e, Vector2.from_angle(tilt), 0.16), Color(colors[k], fade), 2.5)
		&"rise":
			inked(lune(c + Vector2(0, 10), s * 0.6 * e, Vector2(d.x, -0.9).normalized(), 0.14), Color(colors[0], fade), 2.5)
		&"gash":
			for k in GASH_LINES:
				var o := Vector2((k - 1.5) * GASH_GAP, (k - 1.5) * 3.0)
				band_line(c + o + Vector2(-s * 0.5, -s * 0.4) * e, c + o + Vector2(s * 0.5, s * 0.4) * e, Color(colors[k % 2], fade), 5.0, 3.0, 0.6)
		&"headsman":
			band_line(c + Vector2(-s * 0.4, -s) * e, c + Vector2(s * 0.1, 8), Color(colors[0], fade), 10.0, 4.0, 0.7)
			band_line(c + Vector2(-s * 0.4, -s) * e, c + Vector2(s * 0.1, 8), Color(colors[1], fade), 4.0, 0.0, 0.0)
		&"thumb":
			thumb_down(c - Vector2(0, 52), 34.0, style().bone, fade)
			inked(lune(c, s * 0.5 * e, Vector2(d.x, -0.9).normalized(), 0.14), Color(colors[0], fade), 2.5)
	if run.v in [&"rend", &"rise"]:
		for k in DROPS:
			v.draw_circle(c + Vector2((noise(k, 3) - 0.5) * s, (noise(k, 5) * s * 0.5) * e), 3.5, Color(style().health, 0.9 * fade))
