extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's blows round the body (Stomp, War Stomp, Earthquake, Primal Roar, Iron Gut): a burst on the
## floor round the caster out to the Skill's true reach. Variants (`v`): `stomp` a boot print and one ring;
## `war` two rings and six radial cracks; `quake` three jagged rings and bobbing stones; `roar` three arcs of
## sound thrown ahead, a skull's horns over the head; `gut` a flexed pose, chevrons drawing in then one ring.

const LOOK := &"might_sp_stomp"
const AFTER_TICKS := 28
const CRACKS := 6
const QUAKE_STONES := 6
const QUAKE_CRACKS := 9
const QUAKE_HOP := 46.0
const QUAKE_STONE_R := 17.0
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
			_gut_plates(run, feet, false, al)
		return
	var u := burst_u(run)
	var e := ease_out(u)
	var fade := burst_fade(run) * al
	solid_ring(feet, r * e, 6.0, colors[1], fade)
	sp_impact(feet, r, u, fade, colors)
	match run.v:
		&"stomp":
			_stomp_ground(run, feet, r, e, fade)
		&"war":
			solid_ring(feet, r * e * 0.55, 3.0, colors[0], fade)
			for k in count(CRACKS):
				crack(feet, Vector2.ZERO, Vector2.from_angle(TAU * k / CRACKS + 0.2), r * 0.9, 9.0, colors, fade, int(run.seed) + k, e, false)
		&"quake":
			for k in 2:
				solid_ring(feet, r * e * (0.4 + 0.3 * k), 3.0, colors[0], fade * 0.8)
			for k in count(QUAKE_CRACKS):
				crack(feet, Vector2.ZERO, Vector2.from_angle(TAU * k / QUAKE_CRACKS + 0.35), r * 0.95, 11.0, colors, fade, int(run.seed) + 7 * k, e, true)
			for k in count(QUAKE_STONES):
				var ang := TAU * k / QUAKE_STONES + 0.5
				var at := ground(feet, Vector2.from_angle(ang) * r * (0.45 + 0.35 * fmod(float(k) * 0.37, 1.0)))
				var hop := absf(sin(float(tick()) * 0.32 + k * 1.7)) * QUAKE_HOP
				drop_shadow(at, hop, 26.0, fade)
				rock(at - Vector2(0, hop + 8.0), QUAKE_STONE_R * (0.8 + 0.25 * fmod(float(k), 3.0)), k, fade, colors[0])
		&"roar":
			var d := flat_dir(run)
			var base := atan2(d.y, d.x)
			for k in ARCS:
				floor_scar(feet, r * (0.3 + 0.7 * ease_out(clampf(u * 1.3 - 0.15 * k, 0.0, 1.0))), base - ARC_SPAN, base + ARC_SPAN, colors[k % 2], 7.0, fade)
		&"gut":
			solid_ring(feet, r * e * 0.6, 3.0, colors[0], fade)
			_gut_plates(run, feet, false, fade)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var age := act_age(run)
	if run.v == &"roar" and age > -4 and age < SP_LIFE:
		horns(feet - Vector2(0, 78), 74.0 * sp_size(run), style().bone, al)
	elif run.v == &"gut" and age < SP_LIFE * 1.5:
		_gut_plates(run, feet, true, al)
	elif run.v == &"stomp" and age > -BOOT_LEAD and age < BOOT_STAY:
		var dir := ahead(run)
		var sx := 1.0 if dir.x >= 0.0 else -1.0
		var drop := 1.0 - ease_out(clampf(float(age + BOOT_LEAD) / BOOT_LEAD, 0.0, 1.0))
		var fade := al * (1.0 - clampf(float(age) / BOOT_STAY, 0.0, 1.0) * 0.6)
		var sole := feet + Vector2(sx * 14.0, 6.0)
		drop_shadow(sole, BOOT_LIFT * drop, 60.0, fade)
		boot(sole - Vector2(0, BOOT_LIFT * drop), sx, BOOT_SIZE, lit_tone(style().stone_light.lerp(run.colors[0], 0.35)), fade)


## Stomp: the boot's landing leaves cracked stone and dust. Raised slabs ring the burst edge, cracks run out of the heel.
const BOOT_SIZE := 92.0
const BOOT_LIFT := 70.0
const BOOT_LEAD := 6
const BOOT_STAY := 14
const STOMP_SLABS := 6
const STOMP_CRACKS := 5
func _stomp_ground(run: Dictionary, feet: Vector2, r: float, e: float, fade: float) -> void:
	var colors: Array = run.colors
	for k in count(STOMP_CRACKS):
		crack(feet, Vector2.ZERO, Vector2.from_angle(TAU * k / STOMP_CRACKS + 0.5), r * 0.75, 10.0, colors, fade, int(run.seed) + k, e, true)
	for k in count(STOMP_SLABS):
		var ang := TAU * k / STOMP_SLABS + 0.2
		var at := ground(feet, Vector2.from_angle(ang) * r * 0.55 * e)
		slab(at, 30.0, ang, 8.0 + 14.0 * (1.0 - e), fade, colors[0])
	dust(feet, r * 0.9, burst_u(run), fade, int(run.seed), 9)


## Iron Gut: iron plates close in round the torso out of the startup, then a riveted band holds at the waist and dents in
## (a pulse). `front` draws the near half over the caster, else the far half under.
const GUT_PLATES := 8
const GUT_FROM := 110.0
const GUT_TO := 30.0
const GUT_PLATE_W := 30.0
const GUT_PLATE_H := 58.0
func _gut_plates(run: Dictionary, feet: Vector2, front: bool, al: float) -> void:
	var colors: Array = run.colors
	var steel := lit_tone(style().stone_light.lerp(colors[0], 0.25))
	var age := act_age(run)
	var close := ease_out(startup_share(run)) if age < 0 else 1.0
	var pulse := 1.0 + 0.12 * sin(float(tick()) * 0.5) if age >= 0 else 1.0
	var rad := lerpf(GUT_FROM, GUT_TO, close) * pulse
	var fade := al * (1.0 - clampf(float(age - SP_LIFE) / SP_LIFE, 0.0, 1.0)) * (0.3 + 0.7 * close)
	solid_ring(feet - Vector2(0, 30), rad * 1.05, 8.0, steel, fade, RING_PART_NEAR if front else RING_PART_FAR, 0.0, ArenaView.Y_SCALE)
	for k in GUT_PLATES:
		var ang := TAU * k / GUT_PLATES + 0.2
		if (sin(ang) >= 0.0) != front:
			continue
		var p := ground(feet, Vector2.from_angle(ang) * rad)
		solid_box(p, GUT_PLATE_W, GUT_PLATE_W * 0.35, GUT_PLATE_H, steel, fade, ang + PI * 0.5)
