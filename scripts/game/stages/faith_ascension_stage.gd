extends "res://scripts/game/stages/faith_parts.gd"
## The transformations (Avatar of Light, Sun Champion): the form taking shape over the caster.
## - avatar: a giant figure of light rises behind the caster through the startup (robe, shoulders, a head
##   under a halo, wings opening), and at the peak a ring of light runs out to the reach; the figure sinks into
##   the caster and fades, leaving the halo over its head a while.
## - sun: a sun rises behind the caster's head and a crown of rays closes on its head; at the peak the sun
##   flares and a ring of heat runs out to the reach; the sun sets, the crown stays a while.
## Perspective: the rings and the figure's light pool on the floor; the figure and the sun stand behind the
## caster (under its body) on its feet; the halo and crown are over its head.

const LOOK := &"faith_ascension"
const AFTER_TICKS := 120
## Avatar: the figure's height, its shoulders' width, the wings' span.
const AVATAR_HEIGHT := 210.0
const AVATAR_SHOULDERS := 90.0
const AVATAR_WINGS := 120.0
## Sun: its radius and how high its centre is; the crown's size.
const SUN_RADIUS := 62.0
const SUN_OVER := 125.0
const CROWN := 26.0
## Ticks the ring runs out and the form stays up after the peak before sinking.
const RING_TICKS := 18
const STAND_TICKS := 30

## Per Super: form (avatar, sun).
const VARIANTS := {
	&"avatar_of_light": {"form": &"avatar"},
	&"sun_champion": {"form": &"sun"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"avatar")


func _feet(run: Dictionary) -> Vector2:
	var me := int(run.get("me", -1))
	if me >= 0 and me < v.sim.fighters.size():
		return to_screen(v.sim.fighters[me].pos)
	return to_screen(run.pos)


## 0..1 the form stands: rises through the startup, sinks after STAND_TICKS.
func _up(run: Dictionary) -> float:
	return ease_out(gather(run)) * clampf(1.0 - float(since_peak(run) - STAND_TICKS) / 30.0, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _feet(run)
	var age := since_peak(run)
	var up := _up(run)
	wash(c, 110.0, Color(colors[0], 0.25 * al * up))
	shadow(c - Vector2(0, 6), 50.0 * up, al * up)
	if age >= 0 and age < RING_TICKS:
		var u := float(age) / RING_TICKS
		var r := float(run.reach) if float(run.reach) > 0.0 else float((run.head as ActionData).area_radius)
		floor_ring(c, r * ease_out(u), colors, al * (1.0 - u), 7.0)
		if age == 0:
			light(c, r * 2.0, colors[0])


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	if front:
		return
	var colors: Array = run.colors
	var c := _feet(run) - Vector2(0, 4)
	var up := _up(run)
	if up <= 0.01:
		return
	if _form(run) == &"avatar":
		var h := AVATAR_HEIGHT * up
		var sh := AVATAR_SHOULDERS
		var neck := c - Vector2(0, h * 0.78)
		for side in [-1.0, 1.0]:
			wing(neck + Vector2(side * sh * 0.3, 10), side, AVATAR_WINGS, up, 0.2, colors, 0.75 * al * up)
		inked(PackedVector2Array([c + Vector2(-sh * 0.6, 0), c + Vector2(sh * 0.6, 0), neck + Vector2(sh * 0.5, 14),
			neck + Vector2(0, 0), neck + Vector2(-sh * 0.5, 14)]), Color(colors[0], 0.45 * al * up), 3.0)
		v.draw_line(c - Vector2(0, 4), neck, Color(colors[1], 0.6 * al * up), 6.0)
		v._facet(neck - Vector2(0, 24), 22.0, Color(ArenaView.STYLE.ink, 0.5 * al * up))
		v._facet(neck - Vector2(0, 24), 19.0, Color(colors[1], 0.75 * al * up))
		halo(neck - Vector2(0, 54), 30.0, colors, al * up, 0.35, 6.0)
	else:
		var at := c - Vector2(0, SUN_OVER * up)
		var flare := 1.0 + (0.3 if since_peak(run) >= 0 and since_peak(run) < 10 else 0.0)
		sun(at, SUN_RADIUS * up * flare, 18, 1.8, colors, al * up, tick() * 0.01)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _feet(run)
	var g := gather(run)
	var stay := clampf(1.0 - float(since_peak(run) - 70) / 40.0, 0.0, 1.0) * ease_out(g)
	var head := c - Vector2(0, ArenaView.RIG.shoulder_height + 30.0)
	if _form(run) == &"avatar":
		halo(head - Vector2(0, 8), 16.0, colors, al * stay, 0.35, 4.0)
	else:
		# A crown of rays closing on the head.
		var close := 1.0 + 1.5 * (1.0 - ease_out(g))
		for k in 7:
			var ang := -PI * 0.5 + (k - 3) * 0.32
			var d := Vector2(cos(ang), sin(ang) * 0.9)
			var base := head + Vector2(d.x * CROWN * 0.7, 0) * close
			inked(PackedVector2Array([base + Vector2(-5, 0), base + d * CROWN * (1.0 if k % 2 == 0 else 0.7), base + Vector2(5, 0)]),
				Color(colors[0], al * stay), 2.0)
		band_line(head + Vector2(-CROWN * 0.8, 0) * close, head + Vector2(CROWN * 0.8, 0) * close, Color(ArenaView.STYLE.grace, al * stay), 5.0)
