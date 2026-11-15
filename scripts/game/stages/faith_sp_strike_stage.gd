extends "res://scripts/game/stages/faith_parts.gd"
## The close work of the Cleric and Crusader, as a Special (Special motif, 2026-11-13): an open palm of light
## in front (the shove of faith) with two shock arcs; a censer on a chain swinging round the caster
## trailing smoke (censer storm); a spiked flail head on a chain over a floor ring of fire (holy flail spin).
## Perspective: the floor ring and the shock arcs on the floor; the palm hangs over the point of contact; the
## swinging heads fly at the caster's chest on a chain, dimmer behind.

const LOOK := &"faith_sp_strike"
const AFTER_TICKS := 36
const FADE_TICKS := 14
const PALM_SIZE := 130.0
const PALM_AHEAD := 50.0
## The palm's centre is this share of the hit's length ahead, and the palm is at most as long as the hit.
const PALM_AT := 0.4
const SHOCK_STEP := 22.0
const PALM_HEIGHT := 44.0
const SHOCK_ARCS := 2
const SWING_SPEED := 0.45
const SWING_HEIGHT := 34.0
const FALLBACK_R := 60.0
const CHAIN_LINKS := 5
const HEAD := 40.0
const CENSER_LINK := 9.0
const SMOKE_PUFFS := 5
const SMOKE_STEP := 16.0
const SMOKE_H := 34.0
const SPIKES := 8
const FIRE_RING := 8

## Per Special: form.
const VARIANTS := {
	&"shove_of_faith": {"form": &"palm"},
	&"censer_storm": {"form": &"censer", "heads": 2},
	&"holy_flail_spin": {"form": &"flail", "heads": 1},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"palm")


func _reach(run: Dictionary) -> float:
	var r := float(run.reach)
	if r <= 0.0:
		r = float((run.head as ActionData).area_radius)
	return r if r > 0.0 else FALLBACK_R


## 1 through the active frames, fading over FADE_TICKS after them; 0 before.
func _ahead(run: Dictionary) -> float:
	return minf(PALM_AHEAD, hit_far(run, PALM_AHEAD) * PALM_AT)


func _palm(run: Dictionary) -> float:
	return minf(PALM_SIZE, hit_far(run, PALM_SIZE))


func _alive(run: Dictionary) -> float:
	var a: ActionData = run.head
	var age := since_peak(run)
	if age < 0:
		return 0.0
	var left := a.active - age
	return clampf(float(left + FADE_TICKS) / FADE_TICKS, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var g := gather(run)
	var live := _alive(run)
	var r := _reach(run)
	if since_peak(run) < 0:
		if form != &"palm":
			floor_ring(c, r * g, colors, al * g * 0.6, 2.5)
		return
	if live <= 0.0:
		return
	if form == &"palm":
		var d := screen_dir(int(run.facing))
		for n in SHOCK_ARCS:
			var at := c + d * (_ahead(run) + minf(SHOCK_STEP, hit_far(run, SHOCK_STEP) * 0.15) * (n + 1) * ease_out(float(since_peak(run)) / 6.0))
			var arc_pts := PackedVector2Array()
			for q in 7:
				arc_pts.append(ground(at, Vector2.from_angle(d.angle() - 1.0 + 2.0 * q / 6.0) * (20.0 + 10.0 * n) / ArenaView.Y_SCALE * ArenaView.Y_SCALE))
			floor_crack(arc_pts, 5.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al * live / (n + 1), 0.7)
		return
	floor_ring(c, r, colors, al * live, 4.0)
	if form == &"flail":
		wash(c, r, Color(colors[0], 0.25 * al * live))


func stands_itself() -> bool:
	return true


func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	if _form(run) != &"flail":
		return
	var live := _alive(run)
	if live <= 0.0:
		return
	var colors: Array = run.colors
	var c := feet_of(run)
	var r := _reach(run)
	for n in FIRE_RING:
		var ang := TAU * n / FIRE_RING + tick() * 0.05
		var p := ground(c, Vector2.from_angle(ang) * r)
		stand(p, func():
			tongue(p, 26.0, 16.0, colors, al * live, n))


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var live := _alive(run)
	if live <= 0.0:
		return
	var c := feet_of(run)
	var a := al * live
	if form == &"palm":
		var d := screen_dir(int(run.facing))
		var u := ease_out(float(since_peak(run) + 1) / 4.0)
		palm(c + d * _ahead(run) * (0.5 + 0.5 * u) - Vector2(0, PALM_HEIGHT), _palm(run), d.angle(), colors, a, c + d * _ahead(run) * (0.5 + 0.5 * u))
		return
	var r := _reach(run)
	var heads: int = int(variant(run, VARIANTS).get("heads", 1))
	for n in heads:
		var ang := tick() * SWING_SPEED + TAU * n / heads
		var rot := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var p := c + rot * r * 0.85 - Vector2(0, SWING_HEIGHT)
		var da := a * (0.6 if sin(ang) < 0.0 else 1.0)
		var link := CENSER_LINK if form == &"censer" else 6.0
		chain(c - Vector2(0, SWING_HEIGHT), p, colors, da, CHAIN_LINKS, link)
		drop_shadow(c + rot * r * 0.85, SWING_HEIGHT, 16.0, da)
		if form == &"censer":
			_censer(p, rot, ang, colors, da)
		else:
			solid_ball(p, HEAD, Color(colors[0], 1.0), da)
			spikes(p, HEAD * 0.7, HEAD * 1.7, SPIKES, colors, da, ang)


## A brass censer at `p`: a bowl on a foot, a pierced dome lid with a finial, glowing embers through the holes, and a
## trail of pale smoke streaming back along its swing (`rot` is the way it moves round, `ang` its angle).
func _censer(p: Vector2, rot: Vector2, ang: float, colors: Array, da: float) -> void:
	var brass := Color(style().grace, 1.0)
	for k in SMOKE_PUFFS:
		var t := float(k + 1) / SMOKE_PUFFS
		var sp := p + Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE) * -(k + 1) * SMOKE_STEP - Vector2(0, SMOKE_H * t + HEAD * 0.4)
		solid_ball(sp, HEAD * (0.3 + 0.3 * t), Color(style().bone, 1.0), da * (1.0 - t) * 0.7, false)
	wash(p, HEAD * 1.4, Color(colors[0], 0.35 * da))
	solid_lathe(p + Vector2(0, HEAD * 0.7), [Vector2(HEAD * 0.2, 0.0), Vector2(HEAD * 0.75, HEAD * 0.15), Vector2(HEAD * 0.95, HEAD * 0.6),
		Vector2(HEAD * 0.45, HEAD * 0.95)], brass, da, Vector2.ZERO, 0.0, true, false)
	solid_lathe(p + Vector2(0, HEAD * 0.2), [Vector2(HEAD * 0.9, 0.0), Vector2(HEAD * 0.7, -HEAD * 0.35), Vector2(HEAD * 0.25, -HEAD * 0.6)],
		brass.lightened(0.15), da, Vector2.ZERO, 0.0, true, false)
	for k in 3:
		v._facet(p + Vector2((k - 1) * HEAD * 0.4, -HEAD * 0.05), HEAD * 0.1, Color(colors[0], 0.95 * da))
	solid_ball(p - Vector2(0, HEAD * 0.75), HEAD * 0.17, Color(colors[1], 1.0), da)
