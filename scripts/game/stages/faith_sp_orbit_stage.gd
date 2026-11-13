extends "res://scripts/game/stages/faith_parts.gd"
## What circles the caster for a few seconds, as a Special (Special motif, 2026-11-13; the small cousins of
## Host of Angels and Choir of Halos): the stage draws THROUGH each orbiting projectile. A ring of flames
## (flame halo), small haloed motes of light (halo of light), hanging lanterns over a ring of verse
## (lantern verse), long feathers pointing round the ring (seraph guard), and a wheel of fire whose spokes
## run from the caster to every flame (sunrise wheel). A ring grows on the floor through the startup.
## Perspective: the track, the spokes and each orbiter's shadow on the floor; the orbiters in the air a little
## over their shadow, those behind the caster dimmer.

const LOOK := &"faith_sp_orbit"
const AFTER_TICKS := 10
const FLY_HEIGHT := 30.0
const FADE_TICKS := 20
const TRACK_ALPHA := 0.85
const FLAME_HEIGHT := 45.0
const HALO_SIZE := 21.0
const LANTERN := 24.0
const LANTERN_HANG := 20.0
const FEATHER := 81.0
const BACK_DIM := 0.65
const VERSE_TICKS := 0.012
const SPOKES_ALPHA := 0.9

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
			floor_arc(c, r * g, 0.0, TAU, Color(colors[1], 0.5 * al * g), 2.0, 2.0)
		return
	floor_arc(c, r, 0.0, TAU, Color(colors[0], TRACK_ALPHA * al), 2.5)
	if form == &"lanterns":
		for n in 8:
			var ang := tick() * VERSE_TICKS * TAU + TAU * n / 8.0
			floor_arc(c, r * 1.25, ang, ang + 0.3, Color(colors[1], 0.8 * al), 3.0)
	for p in live:
		var at := to_screen((p as ProjectileState).pos)
		shadow(at, 9.0, al * 0.8)
		if form == &"wheel":
			band_line(c, at, Color(colors[0], SPOKES_ALPHA * al), 3.0, 2.0, 0.4)
	if form == &"wheel":
		floor_arc(c, r * 0.3, 0.0, TAU, Color(colors[1], 0.8 * al), 3.0)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var k := 0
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
				v._facet(at, 4.0, Color(colors[1], a))
				halo(at - Vector2(0, 9.0), HALO_SIZE, colors, a, 0.4, 3.0)
			&"lanterns":
				band_line(at - Vector2(0, LANTERN_HANG), at - Vector2(0, LANTERN * 0.6), Color(colors[1], 0.7 * a), 1.5, 1.0, 0.4)
				inked(PackedVector2Array([at + Vector2(-LANTERN * 0.5, -LANTERN * 0.5), at + Vector2(LANTERN * 0.5, -LANTERN * 0.5),
					at + Vector2(LANTERN * 0.4, LANTERN * 0.6), at + Vector2(-LANTERN * 0.4, LANTERN * 0.6)]), Color(colors[0], a), 2.5)
				v._facet(at + Vector2(0, LANTERN * 0.05), LANTERN * 0.3, Color(colors[1], a))
			&"feathers":
				var ang := tangent.angle() + (0.0 if tangent.x >= 0.0 else 0.0)
				feather(at - tangent * FEATHER * 0.5, FEATHER, ang, colors, a)
			&"wheel":
				tongue(foot - Vector2(0, 2), FLAME_HEIGHT * 1.2, 22.0, colors, a, k)
		k += 1
