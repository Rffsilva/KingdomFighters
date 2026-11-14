extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's and Gladiator's buffs, stances and shouts (Crowd Pleaser, Iron Skin, Juggernaut, Unyielding,
## War Cry, Crowd's Roar): no hitbox, so a short emblem over the caster and one ring on the floor, nothing more.
## Variants (`v`): `crowd` a raised weapon between two laurel arcs; `skin` a ring of grey plates round the body
## (back half under, front half over); `jugg` horns and rising chevrons; `unyielding` an iron ring and a fist;
## `cry` three sound arcs rising from the head; `roar` the arcs and a laurel (Crowd's Roar).

const LOOK := &"might_sp_stance"
const AFTER_TICKS := 30
const RING := 44.0
const PLATES := 9
const BANDS := 2
const BAND_LIFT := 26.0
const PLATE_W := 20.0
const PLATE_H := 26.0
const ARCS := 3
const EMBLEM := 56.0
const SHELL_RX := 52.0
const SHELL_H := 120.0
## Unyielding: the fist slams down from above the head in this many ticks, from this height (px over the feet) to
## this one, then it is gone and only the ring stays.
const SLAM_TICKS := 3
const SLAM_FROM := 190.0
const SLAM_TO := 150.0


func after_ticks() -> int:
	return AFTER_TICKS


func _fade(run: Dictionary, al: float) -> float:
	var a: ActionData = run.action
	var rise := clampf(float(int(run.at) + 1) / maxf(a.startup, 4.0), 0.0, 1.0)
	return al * rise * (1.0 - clampf(float(after_t(run)) / AFTER_TICKS, 0.0, 1.0))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var fade := _fade(run, al)
	var colors: Array = run.colors
	wash(feet, RING * sp_size(run) * 1.5, Color(colors[0], 0.45 * fade))
	solid_ring(feet, RING * sp_size(run) * 1.3, 7.0, colors[0], 0.95 * fade)
	solid_ring(feet, RING * sp_size(run) * 0.9, 4.0, colors[1], 0.9 * fade)
	if run.v == &"skin":
		_plates(run, feet, fade, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var fade := _fade(run, al)
	var colors: Array = run.colors
	var top := feet - Vector2(0, 92)
	var st := style()
	var s := EMBLEM * sp_size(run) * 1.3
	solid_shell(feet - Vector2(0, SHELL_H * 0.5), SHELL_RX, SHELL_H * 0.6, colors[0], 0.35 * fade)
	match run.v:
		&"crowd":
			bar(top + Vector2(0, 8), top + Vector2(0, -34), 6.0, st.wood_light, fade)
			solid_blade(top + Vector2(0, -32), top + Vector2(0, -54), 16.0, st.bone, fade)
			_crown(run, top + Vector2(0, -6), colors, fade)
		&"skin":
			_plates(run, feet, fade, true)
		&"jugg":
			horns(top + Vector2(0, 12), s, st.bone, fade)
			chevrons(feet, 40.0, 4, fade, colors, 0.0, false, 9.0)
		&"unyielding":
			_slam(run, feet, s, colors, fade)
		&"cry":
			_shout(run, feet, fade)
		&"roar":
			_roar(run, feet, top, s, fade)


## The Crowd Pleaser's gold crown: a big laurel wreath ringing the raised weapon, a glow behind it and sparks cheering up.
func _slam(run: Dictionary, feet: Vector2, s: float, colors: Array, fade: float) -> void:
	var t := int(run.at) - maxi(int(run.action.startup) - 1, 0)
	if t < 0 or t >= SLAM_TICKS:
		return
	var u := float(t + 1) / float(SLAM_TICKS)
	var h := lerpf(SLAM_FROM, SLAM_TO, ease_out(u))
	fist_front(feet - Vector2(0, h), s * 0.6, style().stone_light.lerp(colors[0], 0.3), fade * (1.0 - 0.3 * u))


const CROWN_R := 52.0
const CROWN_DROP := 60.0
const CROWN_SPARKS := 7
func _crown(run: Dictionary, c: Vector2, colors: Array, fade: float) -> void:
	var r := CROWN_R * minf(sp_size(run), 2.0) * 0.8
	wash(c, r * 1.3, Color(colors[1], 0.12 * fade))
	# The crown rings the torso (a tilted wreath at waist height), clear of the health bars.
	var ring_c := c + Vector2(0, CROWN_DROP)
	laurel(ring_c, r, PI * 1.05, PI * 1.95, 9, colors, fade, ArenaView.Y_SCALE * 1.2)
	laurel(ring_c, r, PI * 0.05, PI * 0.95, 9, colors, fade, ArenaView.Y_SCALE * 1.2)
	for k in count(CROWN_SPARKS):
		var u := fmod(float(tick()) / 26.0 + noise(k, 3), 1.0)
		var p := c + Vector2((noise(k, 5) - 0.5) * r * 2.4, -r * 0.2 - u * r * 1.6)
		solid_blade(p + Vector2(0, 10), p - Vector2(0, 10), 8.0, lit_tone(colors[1]), fade * (1.0 - u))
		solid_blade(p + Vector2(-9, 0), p + Vector2(9, 0), 7.0, lit_tone(colors[1]), fade * (1.0 - u))


## War Cry: a cone of thick sound arcs leaving the mouth along the facing, and a war banner planted beside the caster.
const SHOUT_RINGS := 4
const SHOUT_REACH := 150.0
const BANNER_H := 120.0
func _shout(run: Dictionary, feet: Vector2, fade: float) -> void:
	var colors: Array = run.colors
	var dir := ahead(run)
	var sx := 1.0 if dir.x >= 0.0 else -1.0
	var mouth := feet - Vector2(0, 58) + dir * 10.0
	var rise := ease_out(startup_share(run))
	banner(feet + Vector2(-sx * 50.0, 10.0), BANNER_H * rise, -sx, colors, fade, float(tick()) * 0.18)
	for k in SHOUT_RINGS:
		var u := fmod(float(tick()) / 22.0 + float(k) / SHOUT_RINGS, 1.0)
		var r := 24.0 + SHOUT_REACH * minf(sp_size(run), 2.4) / 2.4 * u
		shout_arc(mouth, dir, r, 0.42 + 0.3 * u, 11.0 * (1.0 - 0.5 * u), colors[k % 2], fade * (1.0 - 0.6 * u))


## Crowd's Roar: a ring of raised fists round the caster and gold sound rings rising from the head.
const ROAR_FISTS := 5
const ROAR_RING := 78.0
func _roar(run: Dictionary, feet: Vector2, top: Vector2, _s: float, fade: float) -> void:
	var colors: Array = run.colors
	var st := style()
	for k in 3:
		var u := fmod(float(tick()) / 30.0 + float(k) / 3.0, 1.0)
		solid_loop(top + Vector2(0, 20.0 - u * 70.0), 40.0 + 40.0 * u, (40.0 + 40.0 * u) * ArenaView.Y_SCALE, 0.0, 9.0 * (1.0 - 0.5 * u),
			colors[k % 2], fade * (1.0 - u * 0.7))
	var turn := float(tick()) * 0.02
	each_round(ROAR_FISTS, turn, func(ang: float, _k: int) -> void:
		var p := ground(feet, Vector2.from_angle(ang) * ROAR_RING * orbit_scale(ang))
		cast(p, 10.0, 40.0, fade * 0.8)
		var bob := absf(sin(float(tick()) * 0.25 + ang * 2.0)) * 10.0
		fist_front(p - Vector2(0, 46.0 + bob), 30.0 * orbit_scale(ang), st.bone.lerp(colors[0], 0.35), fade))
	wash(top, 70.0, Color(colors[1], 0.3 * fade))


func _plates(run: Dictionary, feet: Vector2, fade: float, front: bool) -> void:
	var colors: Array = run.colors
	var steel := lit_tone(style().stone_light.lerp(colors[0], 0.2))
	# Iron bands round the body (far half under the caster, near half over) and riveted plates standing on them.
	for b in BANDS:
		solid_ring(feet - Vector2(0, BAND_LIFT * (b + 1)), RING * 0.62, 7.0, steel, 0.95 * fade,
			RING_PART_NEAR if front else RING_PART_FAR, 0.0, ArenaView.Y_SCALE)
	for k in PLATES:
		var ang := TAU * k / PLATES + float(tick()) * 0.02
		if (sin(ang) >= 0.0) != front:
			continue
		var p := ground(feet, Vector2.from_angle(ang) * RING * 0.62)
		solid_box(p, PLATE_W, PLATE_W * 0.4, PLATE_H * 2.4, steel, 0.75 * fade, ang + PI * 0.5)
