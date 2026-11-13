extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's blows round the body (Stomp, War Stomp, Earthquake, Primal Roar, Iron Gut): a burst on the
## floor round the caster out to the Skill's true reach. Variants (`v`): `stomp` a boot print and one ring;
## `war` two rings and six radial cracks; `quake` three jagged rings and bobbing stones; `roar` three arcs of
## sound thrown ahead, a skull's horns over the head; `gut` a flexed pose, chevrons drawing in then one ring.

const LOOK := &"might_sp_stomp"
const AFTER_TICKS := 28
const CRACKS := 6
const QUAKE_STONES := 4
const ARCS := 3
const ARC_SPAN := 1.1
const GUT_CHEVRONS := 6
## How deep the boot print is pressed (px).
const PRINT_DEPTH := 5.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.pos)
	var r := sp_radius(run)
	var age := act_age(run)
	if age < 0:
		solid_ring(feet, r * (1.0 - 0.5 * startup_share(run)), 4.0, colors[0], 0.9 * al * startup_share(run))
		if run.v == &"gut":
			chevrons(feet, r * (1.0 - 0.4 * startup_share(run)), GUT_CHEVRONS, al * startup_share(run), colors, float(tick()) * 0.05, true, 11.0)
		return
	var u := burst_u(run)
	var e := ease_out(u)
	var fade := burst_fade(run) * al
	solid_ring(feet, r * e, 6.0, colors[1], fade)
	wash(feet, r * 0.7, Color(colors[0], 0.3 * fade))
	match run.v:
		&"stomp":
			var p := feet + Vector2(0, 4)
			floor_pit(p, 20.0, 20.0 * ArenaView.Y_SCALE, PRINT_DEPTH, style().ink, fade)
			for k in 4:
				floor_pit(p + Vector2((k - 1.5) * 9.0, -24.0 * ArenaView.Y_SCALE), 6.0, 6.0 * ArenaView.Y_SCALE, PRINT_DEPTH * 0.6, style().ink, fade)
		&"war":
			solid_ring(feet, r * e * 0.55, 3.0, colors[0], fade)
			for k in count(CRACKS):
				crack(feet, Vector2.ZERO, Vector2.from_angle(TAU * k / CRACKS + 0.2), r * 0.9, 9.0, colors, fade, int(run.seed) + k, e, false)
		&"quake":
			for k in 2:
				solid_ring(feet, r * e * (0.4 + 0.3 * k), 3.0, colors[0], fade * 0.8)
			for k in count(QUAKE_STONES):
				var ang := TAU * k / QUAKE_STONES + 0.5
				var at := ground(feet, Vector2.from_angle(ang) * r * 0.7)
				rock(at - Vector2(0, abs(sin(float(tick()) * 0.5 + k)) * 12.0), 12.0, k, fade, colors[0])
		&"roar":
			var d := flat_dir(run)
			var base := atan2(d.y, d.x)
			for k in ARCS:
				floor_scar(feet, r * (0.3 + 0.7 * ease_out(clampf(u * 1.3 - 0.15 * k, 0.0, 1.0))), base - ARC_SPAN, base + ARC_SPAN, colors[k % 2], 7.0, fade)
		&"gut":
			solid_ring(feet, r * e * 0.6, 3.0, colors[0], fade)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var age := act_age(run)
	if run.v == &"roar" and age > -4 and age < SP_LIFE:
		horns(feet - Vector2(0, 78), 74.0 * sp_size(run), style().bone, al)
	elif run.v == &"gut" and age < SP_LIFE:
		for sgn in [-1.0, 1.0]:
			fist_front(feet + Vector2(sgn * 34.0, -52.0), 24.0, style().stone_light.lerp(run.colors[0], 0.3), al)
