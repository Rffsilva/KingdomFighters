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
const FLY_HEIGHT := 60.0
const ANGEL_SIZE := 30.0
## Halos: their size, height, and the trail's length (radians).
const HALO_SIZE := 24.0
const HALO_HEIGHT := 40.0
const TRAIL := 0.6
## Dharma: spokes, the upright wheel's radius, the rolling rim's flames and how long it rolls out.
const DHARMA_SPOKES := 8
const UPRIGHT_RADIUS := 52.0
const RIM_FLAMES := 14
const ROLL_TICKS := 14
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
		floor_arc(c, r * 0.35, 0.0, TAU, Color(colors[1], 0.7 * al * on), 2.0)
		for k in HOST_SPOKES:
			var d := Vector2.from_angle(turn + TAU * k / HOST_SPOKES)
			band_line(ground(c, d * r * 0.35), ground(c, d * r), Color(colors[0], 0.6 * al * on), 2.0, 2.0)
	else:
		floor_arc(c, r * 0.8, 0.0, TAU, Color(colors[0], 0.6 * al * on), 2.0)
		floor_arc(c, r * 1.2, 0.0, TAU, Color(colors[0], 0.6 * al * on), 2.0)
	for p in projs(run):
		var at := to_screen((p as ProjectileState).pos)
		shadow(at, 10.0, al * on)
		if form == &"halos":
			var ang := (at - c).angle()
			var rr := Vector2((at - c).x, (at - c).y / ArenaView.Y_SCALE).length()
			floor_arc(c, rr, ang - TRAIL, ang, Color(colors[1], 0.8 * al * on), 4.0)


func sky_layer(run: Dictionary, al: float) -> void:
	var form := _form(run)
	if form == &"dharma":
		return
	var colors: Array = run.colors
	var on := _alive(run)
	if on <= 0.01:
		return
	var k := 0
	for p in projs(run):
		var at := to_screen((p as ProjectileState).pos)
		if form == &"host":
			_angel(at - Vector2(0, FLY_HEIGHT + 4.0 * sin(tick() * 0.2 + k)), colors, al * on, k)
		else:
			var spin := tick() * 0.25 + k
			halo(at - Vector2(0, HALO_HEIGHT), HALO_SIZE, colors, al * on, 0.3 + 0.7 * absf(sin(spin)), 4.0)
		k += 1


## A small angel: robe, beating wings, a halo over its head.
func _angel(c: Vector2, colors: Array, al: float, k: int) -> void:
	var s := ANGEL_SIZE
	var beat := 0.4 * sin(tick() * 0.5 + k)
	for side in [-1.0, 1.0]:
		wing(c - Vector2(0, s * 0.5), side, s * 1.4, 1.0, beat, colors, al, 4)
	inked(PackedVector2Array([c - Vector2(0, s * 0.8), c + Vector2(s * 0.45, s * 0.4), c + Vector2(-s * 0.45, s * 0.4)]),
		Color(ArenaView.STYLE.bone, al), 2.0)
	v._facet(c - Vector2(0, s * 0.95), s * 0.25, Color(colors[1], al))
	halo(c - Vector2(0, s * 1.35), s * 0.35, colors, al, 0.35, 2.5)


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
	floor_arc(c, r * 0.25, 0.0, TAU, Color(colors[1], spoke_al), 4.0)
	for k in DHARMA_SPOKES:
		var d := Vector2.from_angle(turn + TAU * k / DHARMA_SPOKES)
		band_line(ground(c, d * r * 0.25), ground(c, d * r), Color(colors[0], spoke_al), 5.0)
		# A knob at each spoke's end.
		v.draw_set_transform(ground(c, d * r), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._facet(Vector2.ZERO, 9.0, Color(colors[1], spoke_al))
		v.draw_set_transform(Vector2.ZERO)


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
		v._arc(hub, UPRIGHT_RADIUS * g, 0.0, TAU, 24, Color(ArenaView.STYLE.ink, 0.8 * al), 10.0)
		v._arc(hub, UPRIGHT_RADIUS * g, 0.0, TAU, 24, Color(colors[0], al), 6.0)
		for k in DHARMA_SPOKES:
			var d := Vector2.from_angle(turn + TAU * k / DHARMA_SPOKES)
			band_line(hub + d * 8.0, hub + d * UPRIGHT_RADIUS * g, Color(colors[1], al), 3.0)
		v._facet(hub, 10.0, Color(colors[1], al))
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
