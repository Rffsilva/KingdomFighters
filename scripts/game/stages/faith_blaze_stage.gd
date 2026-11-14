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
const RING_FLAMES := 10
const RING_FLAME_H := 48.0
const RING_FLAME_W := 36.0
const LEAP := 0.35
const LEAP_TICKS := 8
## Inferno: the column's radius, height and its flames; the field's flames.
const COLUMN_RADIUS := 44.0
const COLUMN_HEIGHT := 260.0
const COLUMN_FLAMES := 8
const FIELD_FLAMES := 14
## The field's flames stand on the outer share of the reach, so the fighters stay in view.
const FIELD_INNER := 0.72
const FIELD_FLAME_H := 58.0
## Pyre: log length and thickness, the stake's height, the flames round the caster.
const LOG_LENGTH := 130.0
const LOG_WIDTH := 14.0
const LOGS := 4
const STAKE_HEIGHT := 120.0
const PYRE_FLAMES := 8
const PYRE_RADIUS := 96.0
const PYRE_FLAME_H := 62.0
## Embers rising through the gather and the after.
const EMBERS := 18
## How deep the scorched floor sinks.
const SCORCH_DEPTH := 3.0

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
	var scorch := r * (0.5 + 0.5 * ease_out(g))
	floor_pit(c, scorch, scorch * ArenaView.Y_SCALE, SCORCH_DEPTH, ink.lerp(colors[0], 0.15), char_al)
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
		var ang := PI * k / LOGS + 0.3
		var col := Color(wood.darkened(0.25 * (k % 2)), 1.0)
		solid_box(c - Vector2(0, (k % 2) * LOG_WIDTH * 0.9), LOG_LENGTH, LOG_WIDTH, LOG_WIDTH, col, al, ang)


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
		var wood := Color(ArenaView.STYLE.wood_light, 1.0)
		var wa := al * maxf(gather(run), 0.5)
		cast(base, 6.0, STAKE_HEIGHT, wa)
		solid_post(base, STAKE_HEIGHT, 10.0, wood, wa)
		solid_box(base - Vector2(0, STAKE_HEIGHT - 30), 48.0, 9.0, 9.0, wood, wa)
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
				var foot := ground(c, d * r * (FIELD_INNER + (1.0 - FIELD_INNER) * noise(k, 33)))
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
				tongue(foot, PYRE_FLAME_H * burn * leap * (0.75 + 0.5 * noise(k, 7)), 38.0, colors, al * (0.8 if front else 1.0), k + 120)
			# Every hit a ring of flame runs out to the true reach.
			if not front:
				reach_ring(c, run, al * burn)
