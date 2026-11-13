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
		match run.v:
			&"halberd":
				blade(p - tang * 20.0, tang, 54.0, 9.0, colors, al)
			&"cyclone":
				inked(lune(p, 48.0, tang, 0.18), Color(colors[0], 0.85 * al), 2.5)
			_:
				axe(p, tang, 36.0, colors, al)
		shadow(ground(feet, Vector2.from_angle(ang) * r), 9.0, al * 0.7)


func draw_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var colors: Array = run.colors
	var age := act_age(run)
	var fade := al * (startup_share(run) if age < 0 else burst_fade(run))
	floor_arc(feet, sp_radius(run), 0.0, TAU, Color(colors[1], 0.9 * fade), 3.5)
	if run.v == &"maelstrom":
		chevrons(feet, sp_radius(run) * 0.8, 6, fade, colors, float(tick()) * 0.06, true, 11.0)
	if run.v == &"reaver" and age >= 0:
		for k in count(DROPS):
			var ang := TAU * k / DROPS + float(tick()) * 0.1
			var p := ground(feet, Vector2.from_angle(ang) * sp_radius(run) * (0.5 + 0.4 * noise(k, tick() / 6)))
			v.draw_circle(p, 4.0, Color(style().health, 0.85 * fade))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if act_age(run) < SP_LIFE * 2:
		_orbit(run, feet, al * (startup_share(run) if act_age(run) < 0 else burst_fade(run)), false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if act_age(run) < SP_LIFE * 2:
		_orbit(run, feet, al * (startup_share(run) if act_age(run) < 0 else burst_fade(run)), true)
