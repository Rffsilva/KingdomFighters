extends "res://scripts/game/stages/faith_parts.gd"
## Things that wheel round the caster (Host of Angels, Choir of Halos, Nirvana Wheel).
## - host: a great wheel is drawn on the floor at the orbit, spokes and all; on every orbiter a small angel
##   flies (robe, wings beating, a halo), its shadow under it, for the whole time the host circles.
## - halos: two rings of floor track; on every orbiter a golden halo spins upright over its shadow, leaving a
##   short arc of light behind it on the floor.
## - dharma: an eight spoked wheel stands upright behind the caster through the startup, then falls flat and
##   rolls out as a burning floor wheel to the true reach, flames on its rim; a charred wheel print stays.
## Perspective: wheels, tracks, shadows and the print on the floor; angels and halos in the air over their
## shadows; the upright dharma wheel stands behind the caster on its foot.

const LOOK := &"faith_wheel"
const AFTER_TICKS := 440
const FADE_TICKS := 30
## Host: the floor wheel's spokes, how high the angels fly, their size.
const HOST_SPOKES := 12
const FLY_HEIGHT := 70.0
const ANGEL_SIZE := 34.0
## Host: the glow (share of full), and how faint an angel in front of the caster is (they must not hide it).
const HOST_DIM := 0.7
const HOST_FRONT_DIM := 0.35
const HOST_FLY := 56.0
## At most this many angels are drawn round the ring, however many orbiters the sim has.
const ANGELS_MAX := 5
## An angel's wing span (share of its size).
const ANGEL_WING := 1.2
## Halos: their size, height, and the trail's length (radians).
const HALO_SIZE := 40.0
const HALO_HEIGHT := 58.0
const HALO_WIDTH := 10.0
const HALO_GLOW := 1.5
const TRAIL := 0.6
## Dharma: spokes, the upright wheel's radius, the rolling rim's flames and how long it rolls out.
const DHARMA_SPOKES := 8
const UPRIGHT_RADIUS := 52.0
const RIM_FLAMES := 14
const ROLL_TICKS := 14
## How narrow the upright wheel is seen (share of its radius).
const WHEEL_TURN := 0.6
## The charred print's strength and how long it stays (ticks past the peak).
const PRINT_ALPHA := 0.45
const PRINT_TICKS := 100

## Per Super: form (host, halos, dharma).
const VARIANTS := {
	&"host_of_angels": {"form": &"host"},
	&"choir_of_halos": {"form": &"halos"},
	&"nirvana_wheel": {"form": &"dharma"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"host")


func _orbit(run: Dictionary) -> float:
	var a: ActionData = run.head
	return float(a.projectile.orbit_radius) if a.projectile != null else _reach(run)


func _reach(run: Dictionary) -> float:
	return float(run.reach) if float(run.reach) > 0.0 else float((run.head as ActionData).area_radius)


func _alive(run: Dictionary) -> float:
	if zone_life(run) > 0:
		return ease_out(float(since_peak(run) + 1) / 10.0) * zone_alpha(run, FADE_TICKS)
	return 1.0


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var g := gather(run)
	if form == &"dharma":
		_dharma_floor(run, c, colors, al)
		return
	var r := _orbit(run)
	var on := maxf(g * (1.0 if since_peak(run) < 0 else 0.0), _alive(run))
	if on <= 0.01:
		return
	var turn := tick() * 0.03
	if form == &"host":
		floor_ring(c, r, colors, al * on, 4.0)
		floor_ring(c, r * 0.35, colors, al * on * 0.7, 2.0)
		for k in HOST_SPOKES:
			var d := Vector2.from_angle(turn + TAU * k / HOST_SPOKES)
			floor_crack(PackedVector2Array([ground(c, d * r * 0.35), ground(c, d * r)]), 3.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.7 * al * on, 0.6)
	else:
		floor_ring(c, r * 0.8, colors, al * on * 0.7, 2.5)
		floor_ring(c, r * 1.2, colors, al * on * 0.7, 2.5)
	for p in _shown(run):
		var at := to_screen((p as ProjectileState).pos)
		if form == &"halos":
			drop_shadow(at, HALO_HEIGHT, 30.0, al * on)
		else:
			drop_shadow(at, HOST_FLY, 16.0, al * on)
		if form == &"halos":
			var ang := (at - c).angle()
			var rr := Vector2((at - c).x, (at - c).y / ArenaView.Y_SCALE).length()
			var trail := PackedVector2Array()
			for q in 7:
				trail.append(ground(c, Vector2.from_angle(ang - TRAIL * (1.0 - q / 6.0)) * rr))
			floor_crack(trail, 5.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), 0.8 * al * on, 0.8)


## The orbiters worth drawing: an even share of them (at most ANGELS_MAX), the far ones first.
func _shown(run: Dictionary) -> Array:
	var all := projs(run)
	all.sort_custom(func(x, y): return int(x.owner) * 100000 + int(x.angle) < int(y.owner) * 100000 + int(y.angle))
	var out := []
	var step := maxi(1, ceili(float(all.size()) / ANGELS_MAX))
	for i in range(0, all.size(), step):
		out.append(all[i])
	out.sort_custom(func(x, y): return x.pos.y < y.pos.y)
	return out


func sky_layer(run: Dictionary, al: float) -> void:
	var form := _form(run)
	if form == &"dharma":
		return
	var colors: Array = run.colors
	var on := _alive(run)
	if on <= 0.01:
		return
	var k := 0
	for p in _shown(run):
		var at := to_screen((p as ProjectileState).pos)
		if form == &"host":
			var front := at.y > feet_of(run).y + 6.0
			_angel(at - Vector2(0, HOST_FLY + 4.0 * sin(tick() * 0.2 + k)), colors,
				al * on * HOST_DIM * (HOST_FRONT_DIM / HOST_DIM if front else 1.0), k, screen_dir(int(run.facing)))
		else:
			var spin := tick() * 0.25 + k
			var hc := at - Vector2(0, HALO_HEIGHT)
			wash(hc, HALO_SIZE * HALO_GLOW, Color(colors[1], 0.4 * al * on))
			halo(hc, HALO_SIZE, colors, al * on, 0.3 + 0.7 * absf(sin(spin)), HALO_WIDTH)
		k += 1


## A small angel: a robe (a lathe), a head ball, beating wings on its back and a halo over its head.
func _angel(c: Vector2, colors: Array, al: float, k: int, dir: Vector2) -> void:
	var s := ANGEL_SIZE
	var st := ArenaView.STYLE
	var beat := 0.4 * sin(tick() * 0.5 + k)
	var robe := Color(st.bone, 1.0).lerp(colors[0], 0.12)
	# Two small bright wings (white feathers edged in the Skill's gold), then the robe, sash, head and halo.
	var wing_colors := [Color(st.bone, 1.0), Color(colors[0], 1.0)]
	for side in [-1.0, 1.0]:
		wing(c - Vector2(0, s * 0.4), side, s * ANGEL_WING, 1.0, beat, wing_colors, al, 3, dir)
	var foot := c + Vector2(0, s * 0.5)
	drop_shadow(foot + Vector2(0, HOST_FLY), HOST_FLY, s * 0.6, al)
	solid_lathe(foot, [Vector2(s * 0.34, 0.0), Vector2(s * 0.28, s * 0.25), Vector2(s * 0.2, s * 0.75), Vector2(s * 0.14, s * 1.0)],
		robe, al, Vector2.ZERO, 0.0, true, false)
	solid_lathe(foot + Vector2(0, -s * 0.5), [Vector2(s * 0.3, 0.0), Vector2(s * 0.28, s * 0.1)], Color(colors[0], 1.0), al, Vector2.ZERO, 0.0, true, false)
	solid_ball(c - Vector2(0, s * 0.62), s * 0.27, Color(st.bone, 1.0).lerp(colors[1], 0.25), al)
	halo(c - Vector2(0, s * 1.05), s * 0.4, colors, al, 0.35, 4.0)


func _dharma_floor(run: Dictionary, c: Vector2, colors: Array, al: float) -> void:
	var age := since_peak(run)
	if age < 0:
		return
	var reach := _reach(run)
	var u := ease_out(float(age) / ROLL_TICKS)
	var turn := tick() * 0.08
	var r := reach * u
	var burn := clampf(1.0 - float(age - ROLL_TICKS) / 40.0, 0.0, 1.0)
	var spoke_al := al * maxf(burn, PRINT_ALPHA * clampf(1.0 - float(age - PRINT_TICKS) / FADE_TICKS, 0.0, 1.0))
	wash(c, r, Color(colors[0], 0.3 * al * burn))
	floor_ring(c, r, colors, spoke_al, 6.0)
	floor_ring(c, r * 0.25, colors, spoke_al, 4.0)
	for k in DHARMA_SPOKES:
		var d := Vector2.from_angle(turn + TAU * k / DHARMA_SPOKES)
		floor_crack(PackedVector2Array([ground(c, d * r * 0.25), ground(c, d * r)]), 6.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), spoke_al, 0.8)
		# A raised knob at each spoke's end.
		floor_plate(ground(c, d * r), 9.0, 9.0 * ArenaView.Y_SCALE, 3.0, Color(colors[1], 1.0), spoke_al)


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	if _form(run) != &"dharma":
		return
	var colors: Array = run.colors
	var c := feet_of(run)
	var age := since_peak(run)
	if age < 0 and not front and not ended(run):
		# The upright wheel behind the caster, turning faster as the startup ends.
		var g := gather(run)
		var hub := c - Vector2(0, UPRIGHT_RADIUS + 8.0)
		shadow(c + Vector2(0, -4), UPRIGHT_RADIUS * 0.6, al * g)
		var turn := tick() * 0.05 + g * g * 4.0
		var wr := UPRIGHT_RADIUS * g
		var wx := wr * WHEEL_TURN
		solid_loop(hub, wx, wr, 0.0, 8.0, Color(colors[0], 1.0), al, RING_PART_FAR)
		for k in DHARMA_SPOKES:
			var q := turn + TAU * k / DHARMA_SPOKES
			solid_blade(hub, hub + Vector2(cos(q) * wx, sin(q) * wr), 5.0, Color(colors[1], 1.0), al)
		solid_loop(hub, wx, wr, 0.0, 8.0, Color(colors[0], 1.0), al, RING_PART_NEAR)
		solid_ball(hub, 10.0, Color(colors[1], 1.0), al)
		return
	if age < 0:
		return
	var burn := clampf(1.0 - float(age - ROLL_TICKS) / 30.0, 0.0, 1.0)
	if burn <= 0.0:
		return
	var r := _reach(run) * ease_out(float(age) / ROLL_TICKS)
	for k in count(RIM_FLAMES):
		var d := Vector2.from_angle(tick() * 0.08 + TAU * k / count(RIM_FLAMES))
		if (d.y >= 0.0) != front:
			continue
		tongue(ground(c, d * r), 36.0 * burn, 24.0, colors, al * burn, k)
