extends "res://scripts/game/stages/might_parts.gd"
## The thrown Specials (Boulder Hurl, Boulder Toss, Stone Fling, Worldtree Spear, Hurled Hatchet, Earthrender):
## the picture is drawn AT the live projectile (the shared look is hidden), lifted over its floor point with a
## shadow below. Variants (`v`): `boulder` a rolling stone with a dust trail; `fling` a smaller rock with
## fragments; `spear` a long spear and a wave of force arcs; `hatchet` a spinning axe with a ring of arcs;
## `rend` a crack torn along the floor from the caster to the projectile.

const LOOK := &"might_sp_throw"
const AFTER_TICKS := 20
const LIFT := 34.0
const STONE := {&"boulder": 26.0, &"toss": 19.0, &"fling": 16.0}
const SPEAR_LEN := 70.0
const WAVES := 3
const SPIN_SPEED := 0.6
const FRAGMENTS := 3


func after_ticks() -> int:
	return AFTER_TICKS


func keep_projectiles() -> bool:
	return false


func draw_floor(run: Dictionary, al: float) -> void:
	var sh := shot(run)
	if run.v == &"rend" and sh.seen:
		var feet := to_screen(run.origin)
		var d := flat_dir(run)
		var dist := (Vector2(sh.pos) - feet).length() / maxf(0.3, ArenaView.Y_SCALE)
		crack(feet, d * 20.0, d, maxf(dist, 20.0), 14.0, run.colors, al, int(run.seed), 1.0, true)
	elif sh.alive:
		shadow(Vector2(sh.pos), 14.0 * sp_size(run), al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var sh := shot(run)
	if not sh.seen:
		return
	var p: Vector2 = sh.pos
	if not sh.alive:
		dust(p, 40.0, clampf(float(tick() - int(run.shot_end if run.has("shot_end") else tick())) / 16.0, 0.0, 1.0), al, int(run.seed), 4)
		return
	var c := p - Vector2(0, LIFT)
	var back: Vector2 = (Vector2(sh.from) - p).normalized() if Vector2(sh.from).distance_to(p) > 2.0 else -ahead(run)
	var spin := float(sh.age) * SPIN_SPEED
	match run.v:
		&"boulder", &"toss", &"fling":
			var r: float = float(STONE[run.v]) * sp_size(run) * 1.2
			rock(c, r, int(run.seed) + int(spin) % 3, al, colors[0])
			speed_lines(c, -back, 3, 30.0, 24.0, al, colors, int(run.seed))
			if run.v == &"fling":
				for k in FRAGMENTS:
					rock(c + back * (14.0 + 10.0 * k) + Vector2(0, (k - 1) * 8.0), 4.0, k, al, colors[0])
		&"spear":
			var d := -back
			band_line(c - d * SPEAR_LEN * 0.6, c + d * SPEAR_LEN * 0.5, Color(style().wood_light, al), 5.0, 3.0, 0.8)
			inked(PackedVector2Array([c + d * SPEAR_LEN * 0.45 + d.orthogonal() * 8.0, c + d * SPEAR_LEN * 0.85, c + d * SPEAR_LEN * 0.45 - d.orthogonal() * 8.0]), Color(style().bone, al), 2.5)
			for k in WAVES:
				var o := c - d * (20.0 + 22.0 * k)
				var pts := PackedVector2Array([o + d.orthogonal() * (22.0 - 5.0 * k) - d * 8.0, o + d * 6.0, o - d.orthogonal() * (22.0 - 5.0 * k) - d * 8.0])
				v.draw_polyline(pts, Color(colors[k % 2], al * (1.0 - 0.25 * k)), 4.0)
		&"hatchet":
			axe(c, Vector2.from_angle(spin), 34.0 * sp_size(run) * 1.3, colors, al)
			arc(c, 26.0, spin + 1.0, spin + 2.6, Color(colors[1], 0.7 * al), 3.0, 8)
		&"rend":
			spire(p, 26.0 * sp_size(run) + 8.0, 12.0, al, colors[0], 0.0)
