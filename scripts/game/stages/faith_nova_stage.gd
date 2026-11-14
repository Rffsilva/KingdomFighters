extends "res://scripts/game/stages/faith_parts.gd"
## Bursts round the caster (Exorcism, Hymn of Dawn, Sanctuary of Light, The Last Crusade).
## - exorcism: a pentacle seal is drawn on the floor; at the peak it pulses out with every hit and pale wisps
##   flee from it, rising and fading; a cracked seal is left.
## - dawn: a half sun rises out of the floor behind the caster, its rays fanning over the floor; at the peak it
##   flares and a ring of morning light runs out to the reach; it sinks after.
## - ward: tablets of light marked with a cross burst out from the caster and stand in a ring at the reach,
##   holding the foes out; they sink back after.
## - cross: a burning cross cracks out through the floor along the facing to the reach, flames rising on its
##   arms; a charred cross stays.
## Perspective: the seal, rays, rings and the cross lie on the floor; the sun, the tablets and the flames stand
## on their foot and sort with the caster; the wisps rise in the air over their shadows.

## How far a ghost's hem trails sideways (px).
const GHOST_SWAY := 6.0
const GHOST_SCALE := 1.7
const PENTACLE_W := 9.0
const LOOK := &"faith_nova"
const AFTER_TICKS := 100
## Exorcism: wisps, how far and high they flee, their life.
const WISPS := 7
const WISP_RISE := 120.0
const WISP_TICKS := 26
const PULSE_TICKS := 10
## Dawn: the sun's radius and rays, the floor rays.
const SUN_RADIUS := 48.0
const SUN_RAYS := 14
const FLOOR_RAYS := 12
## Ward: tablets, their height and width, ticks to burst out.
const TABLETS := 8
const TABLET_H := 64.0
const TABLET_W := 34.0
const BURST_TICKS := 8
## The pentacle's walls, a tablet's thickness.
const SEAL_WALL_H := 10.0
const TABLET_DEPTH := 12.0
## Cross: arm width, flames per arm, ticks to crack out.
const CROSS_W := 26.0
const ARM_FLAMES := 5
const CRACK_TICKS := 10
## How long the burst's light lasts past the peak before it sinks.
const HOLD_TICKS := 40

## Per Super: form (exorcism, dawn, ward, cross).
const VARIANTS := {
	&"exorcism": {"form": &"exorcism"},
	&"hymn_of_dawn": {"form": &"dawn"},
	&"sanctuary_of_light": {"form": &"ward"},
	&"last_crusade": {"form": &"cross"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"exorcism")


func _reach(run: Dictionary) -> float:
	return float(run.reach) if float(run.reach) > 0.0 else float((run.head as ActionData).area_radius)


func _c(run: Dictionary) -> Vector2:
	return to_screen(run.origin)


## The active frames' end (run ticks).
func _active_end(run: Dictionary) -> int:
	var a: ActionData = run.head
	return a.startup + a.active


## 1 through the burst and HOLD_TICKS past its end, then sinking to 0.
func _hold(run: Dictionary) -> float:
	return clampf(1.0 - float(run_tick(run) - _active_end(run) - HOLD_TICKS) / 30.0, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _c(run)
	var r := _reach(run)
	var g := gather(run)
	var age := since_peak(run)
	var hold := _hold(run)
	match _form(run):
		&"exorcism":
			wash(c, r, Color(colors[0], 0.2 * al * g * hold))
			var cracked := age > _active_end(run) - peak_tick(run)
			_pentacle(c, r * (0.6 + 0.4 * ease_out(g)), colors, al * maxf(hold, 0.4), tick() * 0.01, cracked)
			if age >= 0 and not cracked:
				var every := maxi((run.head as ActionData).rehit_interval, 1)
				var u := float(age % every) / PULSE_TICKS
				if u < 1.0:
					floor_ring(c, r * ease_out(u), colors, al * (1.0 - u), 5.0)
			for w in _wisps(run):
				drop_shadow(w.foot, 20.0 + WISP_RISE * float(w.u), 16.0, al * (1.0 - float(w.u)))
		&"dawn":
			wash(c, r, Color(colors[0], 0.22 * al * g * hold))
			for k in FLOOR_RAYS:
				var d := Vector2.from_angle(TAU * k / FLOOR_RAYS + 0.1)
				var o := d.orthogonal() * 10.0
				floor_poly(c, PackedVector2Array([d * 30.0 + o, d * r * (0.5 + 0.5 * g), d * 30.0 - o]),
					Color(colors[1], 0.7 * al * g * hold), 2.0)
			if age >= 0:
				var u := clampf(float(age) / 18.0, 0.0, 1.0)
				if u < 1.0:
					floor_ring(c, r * ease_out(u), colors, al * (1.0 - u), 6.0)
		&"ward":
			floor_ring(c, r * (0.3 + 0.7 * ease_out(float(age + 1) / BURST_TICKS) if age >= 0 else 0.3 * g + 0.1), colors,
				al * hold, 4.0)
			wash(c, r, Color(colors[0], 0.18 * al * hold))
			for foot in _tablet_feet(run):
				shadow(foot, 18.0, al * hold)
		&"cross":
			_cross_floor(run, c, r, colors, al)


## A pentacle in a ring on the floor; cracked: broken lines and dimmer.
func _pentacle(c: Vector2, r: float, colors: Array, al: float, turn: float, cracked: bool) -> void:
	wash(c, r * 1.1, Color(colors[1], 0.3 * al))
	floor_ring(c, r, colors, al, 7.0)
	floor_ring(c, r * 0.86, colors, al * 0.8, 3.0)
	seal_walls(c, r, SEAL_WALL_H, colors, al)
	var pts := PackedVector2Array()
	for k in 6:
		var ang := turn - PI * 0.5 + TAU * float(k * 2 % 5) / 5.0
		pts.append(ground(c, Vector2.from_angle(ang) * r * 0.86))
	if not cracked:
		floor_crack(pts, PENTACLE_W, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 1.0)
	else:
		for k in 5:
			var a := pts[k]
			var b := pts[k + 1]
			floor_crack(PackedVector2Array([a, a.lerp(b, 0.4)]), 4.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.6 * al, 0.6)
			floor_crack(PackedVector2Array([a.lerp(b, 0.55), b]), 4.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.6 * al, 0.6)


## The wisps fleeing the seal: {foot, at, u} (u 0..1 through their flight).
func _wisps(run: Dictionary) -> Array:
	var out := []
	var age := since_peak(run)
	if age < 0:
		return out
	var c := _c(run)
	var r := _reach(run)
	for k in count(WISPS):
		var t0 := int(noise(k, 3) * 16.0)
		var u := float(age - t0) / WISP_TICKS
		if u < 0.0 or u >= 1.0:
			continue
		var d := Vector2.from_angle(TAU * (k + noise(k, 5)) / WISPS)
		var foot := ground(c, d * r * (0.2 + 1.0 * ease_out(u)))
		out.append({"foot": foot, "at": foot - Vector2(0, 20.0 + WISP_RISE * u), "u": u, "k": k})
	return out


func _tablet_feet(run: Dictionary) -> Array:
	var out := []
	var age := since_peak(run)
	if age < 0:
		return out
	var u := ease_out(float(age + 1) / BURST_TICKS)
	var c := _c(run)
	for k in TABLETS:
		out.append(ground(c, Vector2.from_angle(TAU * (k + 0.5) / TABLETS) * _reach(run) * (0.3 + 0.7 * u)))
	return out


## The cross on the floor along the facing: long arm ahead and behind, short arms across.
func _cross_arms(run: Dictionary) -> Array:
	var dir := Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE
	var side := dir.orthogonal()
	var r := _reach(run)
	return [[dir, r], [-dir, r * 0.55], [side, r * 0.55], [-side, r * 0.55]]


func _cross_floor(run: Dictionary, c: Vector2, _r: float, colors: Array, al: float) -> void:
	var age := since_peak(run)
	var g := gather(run)
	if age < 0:
		# Hairline cracks running out along the arms.
		for arm in _cross_arms(run):
			floor_crack(PackedVector2Array([c, ground(c, arm[0] * float(arm[1]) * g * 0.5)]), 3.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), al * g, 0.6)
		return
	var u := ease_out(float(age + 1) / CRACK_TICKS)
	var burn := clampf(1.0 - float(age - CRACK_TICKS) / 60.0, 0.0, 1.0)
	var fill := Color(ArenaView.STYLE.ink.lerp(colors[0], 0.25 + 0.75 * burn), 0.9 * al)
	for arm in _cross_arms(run):
		var d: Vector2 = arm[0]
		var length: float = arm[1] * u
		var o := d.orthogonal() * CROSS_W * 0.5
		floor_poly(c, PackedVector2Array([o, d * length + o * 0.8, d * (length + CROSS_W * 0.4), d * length - o * 0.8, -o]), fill, 3.0)
		# Jagged cracks off the arm's edges.
		for k in 3:
			var at := d * length * (0.3 + 0.25 * k)
			var out := o.normalized() * (14.0 + 10.0 * noise(k, 9)) * (1.0 if k % 2 == 0 else -1.0)
			floor_crack(PackedVector2Array([ground(c, at + o * signf(out.dot(o))), ground(c, at + out * 2.0 + d * 8.0)]), 3.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al * burn, 0.8)
	if age == 0:
		light(c, _reach(run) * 1.5, colors[0])


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var c := _c(run)
	var g := gather(run)
	var age := since_peak(run)
	var hold := _hold(run)
	match _form(run):
		&"dawn":
			if front:
				return
			# The half sun rising behind the caster out of the floor, sinking after.
			var rise := ease_out(g) * hold
			var base := c - Vector2(0, 6)
			var sr := SUN_RADIUS * (1.0 + (0.25 if age >= 0 and age < 10 else 0.0))
			sun(base - Vector2(0, sr * 1.1 * rise), sr * rise, SUN_RAYS, 1.8, colors, al * rise, tick() * 0.01)
		&"ward":
			for foot in _tablet_feet(run):
				if is_front(run, foot) == front:
					var h := TABLET_H * hold
					var w := TABLET_W
					var f: Vector2 = foot
					cast(f, w * 0.5, h, al * hold)
					solid_box(f, w, TABLET_DEPTH, h * 0.8, Color(colors[0], 1.0), al * hold)
					solid_spike(f - Vector2(0, h * 0.8), h * 0.2, w * 0.9, Color(colors[0], 1.0), al * hold)
					v._facet(f - Vector2(0, h * 0.4 - TABLET_DEPTH * 0.3), h * 0.12, Color(colors[1], al * hold * 0.9))
		&"cross":
			if age < 0:
				return
			var burn := clampf(1.0 - float(age - CRACK_TICKS) / 50.0, 0.0, 1.0)
			if burn <= 0.0:
				return
			var u := ease_out(float(age + 1) / CRACK_TICKS)
			for arm in _cross_arms(run):
				for k in ARM_FLAMES:
					var foot := ground(c, (arm[0] as Vector2) * float(arm[1]) * u * (k + 1) / ARM_FLAMES)
					if is_front(run, foot) != front:
						continue
					tongue(foot, 44.0 * burn * (0.7 + 0.5 * noise(k, 13)), 24.0, colors, al * burn, k * 5)


func sky_layer(run: Dictionary, al: float) -> void:
	if _form(run) != &"exorcism":
		return
	var colors: Array = run.colors
	for w in _wisps(run):
		var at: Vector2 = w.at
		var u := float(w.u)
		var a := al * (1.0 - u * u)
		var bone := Color(ArenaView.STYLE.bone, 1.0)
		var sway := sin(tick() * 0.2 + u * 6.0) * GHOST_SWAY
		# A ghost (GHOST_SCALE times life size): a wide shroud with a ragged hem of trailing blades, two raised arms, a hollow-faced head.
		var S := GHOST_SCALE
		wash(at + Vector2(0, 10.0 * S), 26.0 * S, Color(bone, 0.3 * a))
		for t in 3:
			var tx := (t - 1) * 9.0 * S
			solid_blade(at + Vector2(tx, 22 * S), at + Vector2(tx + sway * (t - 1) * S, (40 + 4 * t) * S), 9.0 * S, bone.darkened(0.08), a * 0.8)
		solid_lathe(at + Vector2(0, 20 * S), [Vector2(13 * S, 0), Vector2(11 * S, 8 * S), Vector2(8 * S, 18 * S), Vector2(5 * S, 26 * S)], bone, a * 0.9, Vector2.ZERO, 0.0, false, false)
		for sgn in [-1.0, 1.0]:
			solid_blade(at + Vector2(sgn * 8 * S, 6 * S), at + Vector2(sgn * 22 * S + sway * 0.3 * S, -6 * S), 6.0 * S, bone.darkened(0.05), a * 0.85)
		solid_ball(at - Vector2(0, 4 * S), 11.0 * S, bone.lightened(0.05), a * 0.95)
		for sgn in [-1.0, 1.0]:
			v.draw_circle(at + Vector2(sgn * 4 * S, -6 * S), 2.6 * S, Color(ArenaView.STYLE.ink, a))
		v.draw_circle(at + Vector2(0, 1 * S), 2.2 * S, Color(ArenaView.STYLE.ink, a))
