extends "res://scripts/game/stages/faith_parts.gd"
## Holy fire round the caster (Sacred Flames, Holy Inferno, Pyre). Before: embers gather and a scorched ring is
## burnt into the floor. Peak: the fire stands up: a ring of great flame tongues on the rim (Sacred Flames), a
## towering column of fire round the caster over a field of flames (Holy Inferno), or a pyre of crossed logs
## and a stake behind the caster with flames climbing (Pyre); every hit the flames leap. After: the fire dies
## to embers on a charred floor.
## Perspective: the scorch, logs and embers lie on the floor; flames, the stake and the column stand on their
## foot and sort with the caster (the column's back half under it, its front half over).

const LOOK := &"faith_blaze"
const AFTER_TICKS := 520
const FADE_TICKS := 36
## Ring: flames on the rim, their height and width; how much they leap on a hit.
const RING_FLAMES := 12
const RING_FLAME_H := 58.0
const RING_FLAME_W := 30.0
const LEAP := 0.35
const LEAP_TICKS := 8
## Inferno: the column's radius, height and its flames; the field's flames.
const COLUMN_RADIUS := 58.0
const COLUMN_HEIGHT := 230.0
const COLUMN_FLAMES := 10
const FIELD_FLAMES := 14
const FIELD_FLAME_H := 40.0
## Pyre: log length and thickness, the stake's height, the flames round the caster.
const LOG_LENGTH := 130.0
const LOG_WIDTH := 14.0
const LOGS := 4
const STAKE_HEIGHT := 120.0
const PYRE_FLAMES := 9
const PYRE_RADIUS := 46.0
const PYRE_FLAME_H := 74.0
## Embers rising through the gather and the after.
const EMBERS := 18

## Per Super: form (ring, inferno, pyre).
const VARIANTS := {
	&"sacred_flames": {"form": &"ring"},
	&"holy_inferno": {"form": &"inferno"},
	&"pyre": {"form": &"pyre"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"ring")


func _center(run: Dictionary) -> Vector2:
	var live := projs(run)
	if not live.is_empty():
		run.spot = (live[0] as ProjectileState).pos
	if _form(run) == &"pyre":
		return to_screen(run.origin)
	return to_screen(run.spot)


func _radius(run: Dictionary) -> float:
	var a: ActionData = run.head
	if a.projectile != null:
		return float(a.projectile.radius)
	return float(run.reach) if float(run.reach) > 0.0 else float(a.area_radius)


## 0..1 how much the fire burns: rises after the peak, dies at its end (the zone's, or the Skill's for Pyre).
func _burn(run: Dictionary) -> float:
	var up := ease_out(float(since_peak(run) + 1) / 8.0)
	if zone_life(run) > 0:
		return up * zone_alpha(run, FADE_TICKS)
	if ended(run):
		return up * clampf(1.0 - float(tick() - int(run.ended)) / FADE_TICKS, 0.0, 1.0)
	return up


## A hit's leap, 1 + LEAP right after each hit.
func _leap(run: Dictionary) -> float:
	var a: ActionData = run.head
	var every := a.projectile.hit_interval if a.projectile != null else a.rehit_interval
	var age := since_peak(run)
	if every <= 0 or age < 0:
		return 1.0
	return 1.0 + LEAP * maxf(0.0, 1.0 - float(age % every) / LEAP_TICKS)


func floor_layer(run: Dictionary, al: float) -> void:
	var c := _center(run)
	var r := _radius(run)
	var colors: Array = run.colors
	var g := gather(run)
	var burn := _burn(run)
	var form := _form(run)
	var ink := ArenaView.STYLE.ink
	# The charred floor: dark and lasting, with a burning rim while the fire is up.
	var char_al := al * maxf(g, 0.0) * (1.0 if burn > 0.0 or not ended(run) else 0.6)
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._facet(Vector2.ZERO, r * (0.5 + 0.5 * ease_out(g)), Color(ink, 0.3 * char_al))
	v.draw_set_transform(Vector2.ZERO)
	wash(c, r, Color(colors[0], 0.25 * al * burn))
	floor_ring(c, r * (0.5 + 0.5 * ease_out(g)), colors, al * maxf(burn, 0.5 * g * (0.0 if ended(run) else 1.0)), 4.0)
	if form == &"pyre":
		_logs(c, colors, al * maxf(g, 0.4))
	# Embers: rising off the floor through the gather and the dying fire.
	var em := al * (g if burn <= 0.0 else 1.0 - 0.5 * burn)
	if ended(run):
		em = al * (1.0 - burn) * 0.8
	motes(c, r, EMBERS, 90.0, colors, em, 17)


## The pyre's logs, crossed on the floor under the caster (inked bars squashed onto the floor).
func _logs(c: Vector2, colors: Array, al: float) -> void:
	var wood := ArenaView.STYLE.wood_light
	for k in LOGS:
		var d := Vector2.from_angle(PI * k / LOGS + 0.3)
		var o := d.orthogonal() * LOG_WIDTH * 0.5
		floor_poly(c, PackedVector2Array([-d * LOG_LENGTH * 0.5 + o, d * LOG_LENGTH * 0.5 + o, d * LOG_LENGTH * 0.5 - o,
			-d * LOG_LENGTH * 0.5 - o]), Color(wood.darkened(0.25 * (k % 2)), al), 2.5)
		v._facet(ground(c, d * LOG_LENGTH * 0.5), LOG_WIDTH * 0.4, Color(colors[0], al))


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var burn := _burn(run)
	var form := _form(run)
	var c := _center(run)
	var colors: Array = run.colors
	var r := _radius(run)
	var leap := _leap(run)
	if form == &"pyre" and not front:
		# The stake behind the caster.
		var base := c + Vector2(0, -6)
		inked(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(5, 0), base + Vector2(4, -STAKE_HEIGHT),
			base + Vector2(-4, -STAKE_HEIGHT)]), Color(ArenaView.STYLE.wood_light, al * maxf(gather(run), 0.5)), 2.5)
		inked(PackedVector2Array([base + Vector2(-24, -STAKE_HEIGHT + 22), base + Vector2(24, -STAKE_HEIGHT + 22),
			base + Vector2(24, -STAKE_HEIGHT + 30), base + Vector2(-24, -STAKE_HEIGHT + 30)]),
			Color(ArenaView.STYLE.wood_light, al * maxf(gather(run), 0.5)), 2.5)
	if burn <= 0.01:
		return
	match form:
		&"ring":
			for k in count(RING_FLAMES):
				var d := Vector2.from_angle(TAU * k / count(RING_FLAMES))
				var foot := ground(c, d * r)
				if (d.y >= 0.0) != front:
					continue
				var h := RING_FLAME_H * burn * leap * (0.8 + 0.4 * noise(k, 5))
				tongue(foot, h, RING_FLAME_W, colors, al, k)
		&"inferno":
			for k in count(FIELD_FLAMES):
				var d := Vector2.from_angle(TAU * noise(k, 31))
				var foot := ground(c, d * (COLUMN_RADIUS + (r - COLUMN_RADIUS) * sqrt(noise(k, 33))))
				if is_front(run, foot) != front:
					continue
				tongue(foot, FIELD_FLAME_H * burn * leap * (0.6 + 0.6 * noise(k, 35)), 20.0, colors, al, k + 40)
			# The column: a pillar of fire standing behind the caster (it swallows it: drawn under its body),
			# flames licking up its sides.
			if not front:
				column(c, COLUMN_HEIGHT * burn, COLUMN_RADIUS * 2.0 * leap, colors, al * 0.8)
			for k in COLUMN_FLAMES:
				var d := Vector2.from_angle(TAU * k / COLUMN_FLAMES + tick() * 0.03)
				if (d.y >= 0.0) != front:
					continue
				var foot := ground(c, d * COLUMN_RADIUS)
				tongue(foot - Vector2(0, COLUMN_HEIGHT * 0.35 * noise(k, 9) * burn), 70.0 * burn * leap, 26.0, colors, al * (0.7 if front else 1.0), k + 80)
		&"pyre":
			for k in PYRE_FLAMES:
				var d := Vector2.from_angle(TAU * k / PYRE_FLAMES + 0.2)
				if (d.y >= 0.0) != front:
					continue
				var foot := ground(c, d * PYRE_RADIUS)
				tongue(foot, PYRE_FLAME_H * burn * leap * (0.75 + 0.5 * noise(k, 7)), 30.0, colors, al * (0.8 if front else 1.0), k + 120)
			# Every hit a ring of flame runs out to the true reach.
			if not front:
				reach_ring(c, run, al * burn)
