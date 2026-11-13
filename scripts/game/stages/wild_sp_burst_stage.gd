extends "res://scripts/game/stages/wild_parts.gd"
## The bursts round the caster (Battle Cry, Thunderclap Palm, Second Wind, Wing Buffet, Gale Cry, Scalding Gravy,
## Leg Sweep): a flourish at the body through the startup, then ONE shape runs out to the area's true reach (the
## ring is the gameplay edge and never grows past it) and is gone within a second. The cry throws arcs of sound
## outward; the palm sends bolts along the floor; the wind in the lungs breathes in then out in leaves; the wings
## beat down with a ring of dust; the gale throws feathers; the tureen flings drops; the sweep runs a leg round
## the ring. Floor marks under the body, the rest over it.

const LOOK := &"wild_sp_burst"
const AFTER_TICKS := 30
## The least reach (px) when a Skill has no area, and the pieces on the ring.
const MIN_REACH := 90.0
const PIECES := 8
## Ticks the burst takes to reach the edge and fade.
const RUN_TICKS := 14
const FADE_TICKS := 16
## Bolts of the palm and their jaggedness width.
const BOLTS := 6


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), MIN_REACH)


func _u(run: Dictionary) -> float:
	return clampf(float(since_strike(run)) / RUN_TICKS, 0.0, 1.0)


func _fade(run: Dictionary) -> float:
	return 1.0 - clampf(float(since_strike(run) - RUN_TICKS) / FADE_TICKS, 0.0, 1.0)


func _kind(run: Dictionary) -> StringName:
	return {&"cry": &"rings", &"palm": &"bolt", &"chi": &"leaf", &"wings": &"wing", &"gale": &"leaf",
		&"gravy": &"glob", &"sweep": &"foot"}.get(mode(run), &"orb")


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var s := since_strike(run)
	if s < 0:
		var w := wind_up(run)
		if mode(run) == &"chi":
			floor_ring(feet, reach * (1.0 - 0.7 * w), Color(colors[0], 0.95 * al * w), 3.0)
		else:
			gather_ring(run, feet, al)
		return
	var u := ease_out(_u(run))
	var fade := _fade(run)
	floor_ring(feet, reach * u, Color(colors[0], al * fade), 5.0 * fade + 1.0)
	wash(feet, reach * u, Color(colors[0], 0.3 * al * fade))
	if mode(run) == &"palm":
		for k in count(BOLTS):
			var ang := TAU * (k + 0.3 * noise(k, 2)) / BOLTS
			bolt(feet, ground(feet, Vector2.from_angle(ang) * reach * u), Color(colors[1], al * fade), 3.5, int(run.seed) + k + tick() / 2)
	elif mode(run) == &"sweep":
		var a0 := tick() * 0.0 + float(s) * 0.45
		floor_wave(feet, reach * 0.85, 9.0, 4.0, colors[1], al * fade)
	elif mode(run) in [&"wings", &"gravy"]:
		for k in count(PIECES):
			var ang2 := TAU * (k + noise(k, 3) * 0.5) / PIECES
			solid_ball(ground(feet, Vector2.from_angle(ang2) * reach * u) - Vector2(0, 5.0), 7.0 * fade, style().dirt if mode(run) == &"wings" else colors[0], 0.9 * al * fade, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var s := since_strike(run)
	var m := mode(run)
	var dir := screen_dir(int(run.facing))
	if s < 0:
		var w := wind_up(run)
		match m:
			&"cry":
				beast_head(&"lion", chest(feet) + Vector2(side_of(run) * 4.0, -26.0), 14.0 * w, side_of(run), w, Color(colors[0], al), colors[1], al)
			&"palm":
				emblem(&"palm", chest(feet) + dir * 28.0, 24.0 * w, colors, al * w, dir)
			&"wings":
				for sd in [-1.0, 1.0]:
					emblem(&"wing", chest(feet) + Vector2(sd * 8.0, -22.0 * w), 22.0, colors, al * w, Vector2(sd, 0))
			&"gravy":
				emblem(&"glob", chest(feet) + Vector2(0, -34.0 * w), 22.0, [Color(0.78, 0.64, 0.2), colors[1]], al * w)
			&"sweep":
				emblem(&"foot", feet + Vector2(side_of(run) * 22.0, -10.0), 24.0, colors, al * w, dir)
			_:
				gather_over(run, feet, _kind(run), al)
		return
	var u := ease_out(_u(run))
	var fade := _fade(run)
	var reach := _reach(run)
	for k in count(PIECES):
		var ang := TAU * (k + noise(k, int(run.seed)) * 0.4) / PIECES
		var pos := ground(feet, Vector2.from_angle(ang) * reach * u * 0.92)
		if not in_front(pos, feet):
			continue
		_piece(run, pos, ang, u, fade, al)


func draw_air(run: Dictionary, al: float) -> void:
	var s := since_strike(run)
	if s < 0:
		return
	var feet := to_screen(run.pos)
	var u := ease_out(_u(run))
	var fade := _fade(run)
	var reach := _reach(run)
	for k in count(PIECES):
		var ang := TAU * (k + noise(k, int(run.seed)) * 0.4) / PIECES
		var pos := ground(feet, Vector2.from_angle(ang) * reach * u * 0.92)
		if in_front(pos, feet):
			continue
		_piece(run, pos, ang, u, fade, al)


## One piece of the burst at floor point `pos` (a thing in the air above it with its shadow below).
func _piece(run: Dictionary, pos: Vector2, ang: float, u: float, fade: float, al: float) -> void:
	var colors: Array = run.colors
	var m := mode(run)
	var out := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE).normalized()
	var lift := 20.0 + 10.0 * sin(PI * u)
	drop_shadow(pos, lift, 14.0, al * fade * 0.8)
	var spin := tick() * 0.3 + ang
	match m:
		&"cry":
			emblem(&"rings", pos - Vector2(0, lift), 20.0, colors, al * fade, out, 0.0, false)
		&"palm":
			emblem(&"bolt", pos - Vector2(0, lift * 0.6), 16.0, colors, al * fade, out, 0.0, false)
		&"chi":
			emblem(&"leaf", pos - Vector2(0, lift + 12.0 * u), 12.0, colors, al * fade, out, spin, false)
		&"wings":
			emblem(&"leaf", pos - Vector2(0, lift * 0.5), 12.0, [style().dirt, colors[1]], al * fade, out, spin, false)
		&"gale":
			emblem(&"leaf", pos - Vector2(0, lift), 14.0, colors, al * fade, out, spin, false)
		&"gravy":
			emblem(&"glob", pos - Vector2(0, lift + 10.0 * sin(PI * u)), 12.0, [Color(0.78, 0.64, 0.2), colors[1]], al * fade, Vector2.RIGHT, 0.0, false)
		&"sweep":
			if int(round(ang * 10.0)) % 2 == 0:
				emblem(&"swirl", pos - Vector2(0, 10.0), 14.0, colors, al * fade * 0.8, out, spin, false)
