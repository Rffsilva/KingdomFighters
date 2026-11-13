extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's and Gladiator's buffs, stances and shouts (Crowd Pleaser, Iron Skin, Juggernaut, Unyielding,
## War Cry, Crowd's Roar): no hitbox, so a short emblem over the caster and one ring on the floor, nothing more.
## Variants (`v`): `crowd` a raised weapon between two laurel arcs; `skin` a ring of grey plates round the body
## (back half under, front half over); `jugg` horns and rising chevrons; `unyielding` an iron ring and a fist;
## `cry` three sound arcs rising from the head; `roar` the arcs and a laurel (Crowd's Roar).

const LOOK := &"might_sp_stance"
const AFTER_TICKS := 30
const RING := 44.0
const PLATES := 6
const PLATE_H := 26.0
const ARCS := 3
const EMBLEM := 56.0


func after_ticks() -> int:
	return AFTER_TICKS


func _fade(run: Dictionary, al: float) -> float:
	var a: ActionData = run.action
	var rise := clampf(float(int(run.at) + 1) / maxf(a.startup, 4.0), 0.0, 1.0)
	return al * rise * (1.0 - clampf(float(after_t(run)) / AFTER_TICKS, 0.0, 1.0))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var fade := _fade(run, al)
	var colors: Array = run.colors
	floor_arc(feet, RING * sp_size(run) * 1.3, 0.0, TAU, Color(colors[0], 0.8 * fade), 3.5)
	if run.v == &"skin":
		_plates(run, feet, fade, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var fade := _fade(run, al)
	var colors: Array = run.colors
	var top := feet - Vector2(0, 92)
	var st := style()
	var s := EMBLEM * sp_size(run) * 1.3
	match run.v:
		&"crowd":
			band_line(top + Vector2(0, 8), top + Vector2(0, -34), Color(st.wood_light, fade), 5.0, 3.0, 0.8)
			inked(PackedVector2Array([top + Vector2(-9, -34), top + Vector2(0, -52), top + Vector2(9, -34)]), Color(st.bone, fade), 2.5)
			laurel(top, s * 0.5, PI * 0.1, PI * 0.9, 5, colors, fade, 0.8)
			laurel(top, s * 0.5, PI * 1.1, PI * 1.9, 5, colors, fade, 0.8)
		&"skin":
			_plates(run, feet, fade, true)
		&"jugg":
			horns(top + Vector2(0, 12), s, st.bone, fade)
			chevrons(feet, 40.0, 4, fade, colors, 0.0, false, 9.0)
		&"unyielding":
			fist_front(top + Vector2(0, 6), s * 0.6, st.stone_light.lerp(colors[0], 0.3), fade)
		&"cry", &"roar":
			for k in ARCS:
				var rr := s * (0.4 + 0.3 * k) * (0.7 + 0.3 * fmod(float(tick()) / 20.0 + k * 0.3, 1.0))
				arc(top, rr, -PI * 0.85, -PI * 0.15, Color(colors[k % 2], fade * (1.0 - 0.25 * k)), 4.0, 12)
			if run.v == &"roar":
				laurel(top + Vector2(0, 18), s * 0.42, PI * 0.15, PI * 0.85, 5, colors, fade, 0.7)


func _plates(run: Dictionary, feet: Vector2, fade: float, front: bool) -> void:
	var colors: Array = run.colors
	for k in PLATES:
		var ang := TAU * k / PLATES + float(tick()) * 0.02
		if (sin(ang) >= 0.0) != front:
			continue
		var p := ground(feet, Vector2.from_angle(ang) * RING * 0.8)
		inked(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(-7, -PLATE_H * 2.0), p + Vector2(0, -PLATE_H * 2.2), p + Vector2(7, -PLATE_H * 2.0), p + Vector2(9, 0)]),
			Color(style().stone_light.lerp(colors[0], 0.25), 0.55 * fade), 2.5)
