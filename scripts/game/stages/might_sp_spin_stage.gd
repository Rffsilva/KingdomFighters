extends "res://scripts/game/stages/might_parts.gd"
## The spinning Specials (Reaver Spin, Whirling Halberd, Cyclone Slash, Bloodsand Maelstrom, Champion's spin is a
## charge): weapons orbit the body on a floor ellipse, their back half under the caster and their front half over
## it, a ring on the floor at the true reach. Variants (`v`): `reaver` three axes and blood drops; `halberd`
## three long blades; `cyclone` three crescent slashes; `maelstrom` axe blades, sand drawn in by chevrons.

const LOOK := &"might_sp_spin"
const AFTER_TICKS := 24
const PIECES := 3
const TURN_SPEED := 0.32
const LIFT := 38.0
const DROPS := 5
const MAELSTROM_PIECES := 4
## How much the far half of the orbit dims, and how fast the axe heads turn about their hafts.
const DEPTH_DIM := 0.35
const AXE_TURN := 0.3


func after_ticks() -> int:
	return AFTER_TICKS


func _orbit(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var r := sp_radius(run, 0.5) * 0.55
	var n := MAELSTROM_PIECES if run.v == &"maelstrom" else PIECES
	var turn := float(tick()) * TURN_SPEED
	for k in n:
		var ang := turn + TAU * k / n
		if (sin(ang) >= 0.0) != front:
			continue
		var p := ground(feet, Vector2.from_angle(ang) * r) - Vector2(0, LIFT)
		var tang := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
		var sc := orbit_scale(ang)
		var tone_al := al * (1.0 - DEPTH_DIM * maxf(0.0, -sin(ang)))
		match run.v:
			&"halberd":
				blade(p - tang * 20.0 * sc, tang, 54.0 * sc, 9.0 * sc, colors, tone_al)
			&"cyclone":
				thick(lune(p, 48.0 * sc, tang, 0.18), side_vec(5.0), colors[0], 0.85 * tone_al, 2.5)
			_:
				axe(p, tang, 36.0 * sc, colors, tone_al, float(tick()) * AXE_TURN + k)
		drop_shadow(ground(feet, Vector2.from_angle(ang) * r), LIFT, 22.0, al * 0.7)


func draw_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var colors: Array = run.colors
	var age := act_age(run)
	var fade := al * (startup_share(run) if age < 0 else burst_fade(run))
	solid_ring(feet, sp_radius(run), 3.5, colors[1], 0.9 * fade)
	if run.v == &"maelstrom":
		chevrons(feet, sp_radius(run) * 0.8, 6, fade, colors, float(tick()) * 0.06, true, 11.0)
	if run.v == &"reaver" and age >= 0:
		for k in count(DROPS):
			var ang := TAU * k / DROPS + float(tick()) * 0.1
			var p := ground(feet, Vector2.from_angle(ang) * sp_radius(run) * (0.5 + 0.4 * noise(k, tick() / 6)))
			floor_pit(p, 4.0, 4.0 * ArenaView.Y_SCALE, 1.5, style().health, fade)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if act_age(run) < SP_LIFE * 2:
		_orbit(run, feet, al * (startup_share(run) if act_age(run) < 0 else burst_fade(run)), false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if act_age(run) < SP_LIFE * 2:
		_orbit(run, feet, al * (startup_share(run) if act_age(run) < 0 else burst_fade(run)), true)
