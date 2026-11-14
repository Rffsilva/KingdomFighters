extends "res://scripts/game/stages/faith_parts.gd"
## What circles the caster for a few seconds, as a Special (Special motif, 2026-11-13; the small cousins of
## Host of Angels and Choir of Halos): the stage draws THROUGH each orbiting projectile. A ring of flames
## (flame halo), small haloed motes of light (halo of light), hanging lanterns over a ring of verse
## (lantern verse), long feathers pointing round the ring (seraph guard), and a wheel of fire whose spokes
## run from the caster to every flame (sunrise wheel). A ring grows on the floor through the startup.
## Perspective: the track, the spokes and each orbiter's shadow on the floor; the orbiters in the air a little
## over their shadow, those behind the caster dimmer.

const LOOK := &"faith_sp_orbit"
const AFTER_TICKS := 20
const FLY_HEIGHT := 44.0
const FADE_TICKS := 20
const TRACK_ALPHA := 0.85
const FLAME_HEIGHT := 70.0
const HALO_SIZE := 58.0
const LANTERN := 36.0
## The drop shadow's width under what floats.
const DROP_SIZE := 18.0
const LANTERN_HANG := 20.0
const FEATHER := 104.0
const BACK_DIM := 0.65
const FEATHER_FAN := 0.22
const VERSE_TICKS := 0.012
const SPOKES_ALPHA := 0.9
## The halos' forecast in the startup: how many gather round the caster and how strong they show.
const FORECAST_HALOS := 3
const FORECAST_ALPHA := 0.8

## Per Special: form.
const VARIANTS := {
	&"flame_halo": {"form": &"flames"},
	&"halo_of_light": {"form": &"halos"},
	&"lantern_verse": {"form": &"lanterns"},
	&"seraph_guard": {"form": &"feathers"},
	&"sunrise_wheel": {"form": &"wheel"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"flames")


func _radius(run: Dictionary) -> float:
	var a: ActionData = run.head
	return float(a.projectile.orbit_radius) if a.projectile != null and a.projectile.orbit_radius > 0 else 64.0


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var r := _radius(run)
	var live := projs(run)
	if live.is_empty():
		if not ended(run) and since_peak(run) < 0:
			var g := gather(run)
			floor_ring(c, r * g, colors, al * g * 0.6, 2.5)
		return
	floor_ring(c, r, colors, al * TRACK_ALPHA * 2.0, 2.5)
	if form == &"lanterns":
		for n in 8:
			var ang := tick() * VERSE_TICKS * TAU + TAU * n / 8.0
			var dash := PackedVector2Array()
			for q in 5:
				dash.append(ground(c, Vector2.from_angle(ang + 0.3 * q / 4.0) * r * 1.25))
			floor_crack(dash, 4.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 0.6)
	for p in live:
		var at := to_screen((p as ProjectileState).pos)
		if form == &"flames" or form == &"wheel":
			shadow(at, 9.0, al * 0.8)
		else:
			drop_shadow(at, FLY_HEIGHT, DROP_SIZE, al)
		if form == &"wheel":
			floor_crack(PackedVector2Array([c, at]), 4.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), SPOKES_ALPHA * al, 0.6)
	if form == &"wheel":
		floor_ring(c, r * 0.3, colors, al * 0.8, 3.0)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var k := 0
	if form == &"halos" and projs(run).is_empty() and not ended(run) and since_peak(run) < 0:
		var g := gather(run)
		for n in FORECAST_HALOS:
			var ang := tick() * 0.06 + TAU * n / FORECAST_HALOS
			var foot := c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * _radius(run) * g
			var at := foot - Vector2(0, FLY_HEIGHT)
			var a := al * g * FORECAST_ALPHA
			light_pool(foot, HALO_SIZE * 0.9, colors[0], a * 0.7)
			solid_ball(at, 10.0 * g, Color(colors[1], 1.0), a)
			halo(at - Vector2(0, 6.0), HALO_SIZE * g, colors, a, 0.45, 8.0)
	for p in projs(run):
		var ps: ProjectileState = p
		var foot := to_screen(ps.pos)
		var at := foot - Vector2(0, FLY_HEIGHT)
		var a := al * (BACK_DIM if foot.y < c.y else 1.0)
		var tangent := (foot - c).orthogonal().normalized()
		match form:
			&"flames":
				tongue(foot - Vector2(0, 2), FLAME_HEIGHT, 18.0, colors, a, k)
			&"halos":
				light_pool(foot, HALO_SIZE * 0.9, colors[0], a * 0.7)
				solid_ball(at, 10.0, Color(colors[1], 1.0), a)
				halo(at - Vector2(0, 6.0), HALO_SIZE, colors, a, 0.45, 8.0)
			&"lanterns":
				var lamp := at + Vector2(0, LANTERN * 0.6)
				solid_post(lamp - Vector2(0, LANTERN * 1.1), LANTERN_HANG, 2.5, Color(colors[1], 1.0), a * 0.8)
				solid_lathe(lamp, [Vector2(LANTERN * 0.42, 0.0), Vector2(LANTERN * 0.55, LANTERN * 0.55), Vector2(LANTERN * 0.4, LANTERN * 1.1)],
					Color(colors[0], 1.0), a, Vector2.ZERO, 0.0, false, true)
				solid_cone(lamp - Vector2(0, LANTERN * 1.1), LANTERN * 0.4, LANTERN * 0.9, Color(colors[1], 1.0).lerp(style().ink, 0.3), a)
				v._facet(lamp - Vector2(0, LANTERN * 0.5), LANTERN * 0.26, Color(colors[1], a))
			&"feathers":
				var ang := tangent.angle() + (0.0 if tangent.x >= 0.0 else 0.0)
				light_pool(foot, FEATHER * 0.4, colors[0], a * 0.5)
				for q in 3:
					var fan := (q - 1) * FEATHER_FAN
					feather(at - Vector2.from_angle(ang + fan) * FEATHER * 0.5, FEATHER * (1.0 - 0.15 * absf(q - 1)), ang + fan, colors, a)
			&"wheel":
				tongue(foot - Vector2(0, 2), FLAME_HEIGHT * 1.2, 22.0, colors, a, k)
		k += 1
