extends "res://scripts/game/stages/wild_parts.gd"
## The buffs and stances with no hitbox (Barkskin, Primal Avatar, Enlightenment, Lotus Breath): a short emblem on the
## caster and a brief ring, nothing more. Bark: plates of bark rise round the body in a ring and settle. Avatar: a
## great bear's head rises behind the caster as a ghost and fades. Eye: a third eye opens over the head with rays.
## Lotus: a lotus blooms at the feet and its petals drift up. Over in about a second and a half.

const LOOK := &"wild_sp_buff"
const AFTER_TICKS := 40
## The whole picture's length in ticks from the cast and the ring's radius (px).
const LIFE := 48
const RING := 46.0
## Bark plates, their height; the avatar's size; the eye's height over the feet; the lotus size.
const PLATES := 8
const PLATE_H := 56.0
const AVATAR := 46.0
const EYE_HEIGHT := 88.0
const EYE_RAYS := 8
const LOTUS := 34.0


func after_ticks() -> int:
	return AFTER_TICKS


## A buff does not rush: no afterimages, so no grey capsule hides the caster.
func ghost(_f: FighterState, _colors: Array) -> Dictionary:
	return {}


func _u(run: Dictionary) -> float:
	return clampf(float(run_tick(run)) / LIFE, 0.0, 1.0)


func _fade(run: Dictionary) -> float:
	var u := _u(run)
	return minf(ease_out(minf(u * 4.0, 1.0)), 1.0 - ease_in(clampf((u - 0.6) / 0.4, 0.0, 1.0)))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var f := _fade(run)
	var colors: Array = run.colors
	floor_ring(feet, RING * (1.4 - 0.4 * ease_out(_u(run) * 2.0)), Color(colors[0], 0.95 * al * f), 3.0)
	if mode(run) == &"avatar":
		_avatar(run, feet, al * f)
	_plates(run, feet, al * f, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_plates(run, feet, al * _fade(run), true)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var f := _fade(run)
	var u := _u(run)
	var colors: Array = run.colors
	match mode(run):
		&"eye":
			# A third eye floats at the chest, a halo of rays turning round it on a floor parallel ellipse.
			var c := feet - Vector2(0, EYE_HEIGHT + 6.0 * u)
			drop_shadow(feet, EYE_HEIGHT, 26.0, al * f * 0.8)
			for near in [false, true]:
				if near:
					emblem(&"eye", c, 34.0 * ease_out(minf(u * 3.0, 1.0)), colors, al * f, Vector2.DOWN, 0.0, false)
				for k in EYE_RAYS:
					var ang := TAU * k / EYE_RAYS + u * 3.0
					if orbit_near(ang) != near:
						continue
					var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
					solid_blade(c + d * 26.0, c + d * (36.0 + 8.0 * sin(u * 9.0 + k)), 5.0, colors[1], al * f)
			light_pool(feet, 26.0, colors[1], al * f)
		&"lotus":
			emblem(&"lotus", feet - Vector2(0, 12.0), LOTUS * ease_out(minf(u * 2.5, 1.0)), colors, al * f, Vector2.RIGHT, 0.0, false)
			for k in count(5):
				var rise := fposmod(u * 1.5 + k * 0.2, 1.0)
				var p := feet + Vector2((noise(k, 3) - 0.5) * 50.0, -20.0 - 70.0 * rise)
				emblem(&"leaf", p, 10.0, colors, al * f * (1.0 - rise), Vector2.RIGHT, tick() * 0.1 + k, false)
				drop_shadow(feet + Vector2(p.x - feet.x, 0), 20.0 + 70.0 * rise, 8.0, al * f * (1.0 - rise))


func _avatar(run: Dictionary, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var s := side_of(run)
	var c := feet + Vector2(-s * 26.0, -70.0 - 20.0 * ease_out(minf(u * 3.0, 1.0)))
	beast_head(&"bear", c, AVATAR * ease_out(minf(u * 3.0, 1.0)), s, 0.6 * sin(u * PI), Color(run.colors[0], 0.55 * al), run.colors[1], 0.6 * al)


func _plates(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	if mode(run) != &"bark":
		return
	var up := ease_out(minf(_u(run) * 3.0, 1.0))
	for k in PLATES:
		var ang := TAU * k / PLATES + 0.4
		var foot := ground(feet, Vector2.from_angle(ang) * RING)
		if in_front(foot, feet) != front:
			continue
		contact_shadow(foot, 8.0, al)
		solid_box(foot, 20.0, 8.0, PLATE_H * up * (0.8 + 0.2 * noise(k, 2)), style().wood, al * (0.5 if front else 0.9), ang + PI * 0.5)
		if k % 2 == 0:
			emblem(&"leaf", foot - Vector2(0, PLATE_H * up + 4.0), 9.0, run.colors, al, Vector2.RIGHT, ang, false)
