extends "res://scripts/game/stages/faith_parts.gd"
## Heaven itself answers over the caster (Divine Intervention, Divine Resurrection, Requiem of Light,
## Revelation). Each hangs its sign in the sky over a pool of light on the floor round the caster:
## - hand: a ring of cloud parts and a giant hand reaches down out of it; at the peak it opens and a ring of
##   light bursts out to the reach; it withdraws and the clouds close.
## - ankh: a wide column of light falls on the caster and an ankh rises up it on spreading wings; the heal runs
##   out as a pale ring to the heal radius.
## - bell: a great bell hangs over the caster and swings; every hit it tolls and a ring of sound closes in over
##   the floor from the reach (the requiem pulls), for as long as the requiem lasts.
## - book: an open book hangs high over the zone, its pages turning; every hit a shaft of light falls from it
##   onto a point of the zone; it closes and fades at the zone's end.
## Perspective: the pools, rings and marks lie on the floor; the column and shafts stand on their foot; the
## clouds, hand, ankh, bell and book are in the air over their pool.

const LOOK := &"faith_divine"
const AFTER_TICKS := 360
const FADE_TICKS := 30
## How high the signs hang over the caster.
const SKY_HEIGHT := 200.0
## Hand: the cloud ring's size, the arm's width, the hand's size.
const CLOUD_RING := 90.0
## How far over the caster the reaching hand stops.
const HAND_STOP := 150.0
const ARM_WIDTH := 46.0
const HAND_SIZE := 92.0
## Ankh: the column's width, the ankh's height, how high it rises.
const ANKH_COLUMN := 120.0
const ANKH_HEIGHT := 70.0
const ANKH_RISE := 120.0
## Bell: its size and swing; a toll's ring life.
const BELL_SIZE := 92.0
const BELL_SWING := 0.25
const TOLL_TICKS := 16
## Book: its size, a shaft's width and life.
const BOOK_SIZE := 70.0
const SHAFT_WIDTH := 36.0
const SHAFT_TICKS := 22
## Ticks a burst's ring runs out.
const BURST_TICKS := 18

## Per Super: form (hand, ankh, bell, book).
const VARIANTS := {
	&"divine_intervention": {"form": &"hand"},
	&"divine_resurrection": {"form": &"ankh"},
	&"requiem_of_light": {"form": &"bell"},
	&"revelation": {"form": &"book"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"hand")


func _c(run: Dictionary) -> Vector2:
	var live := projs(run)
	if not live.is_empty():
		run.spot = (live[0] as ProjectileState).pos
		return to_screen(run.spot)
	return to_screen(run.origin) if zone_life(run) <= 0 else to_screen(run.spot)


func _reach(run: Dictionary) -> float:
	var a: ActionData = run.head
	if a.projectile != null:
		return float(a.projectile.radius)
	return float(run.reach) if float(run.reach) > 0.0 else float(a.area_radius)


## 0..1 the sign is up: rises through the startup, holds while the Skill (or its zone) lasts, then fades.
func _up(run: Dictionary) -> float:
	var g := ease_out(gather(run) * 1.2)
	if zone_life(run) > 0:
		return g * zone_alpha(run, FADE_TICKS)
	var a: ActionData = run.head
	var over := run_tick(run) - (a.startup + a.active + a.recovery)
	return g * clampf(1.0 - float(over) / FADE_TICKS, 0.0, 1.0)


func _every(run: Dictionary) -> int:
	var a: ActionData = run.head
	if a.projectile != null:
		return maxi(a.projectile.hit_interval, 1)
	return maxi(a.rehit_interval, 1)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _c(run)
	var r := _reach(run)
	var up := _up(run)
	var age := since_peak(run)
	var form := _form(run)
	if up <= 0.01:
		return
	wash(c, r, Color(colors[0], 0.22 * al * up))
	floor_ring(c, r, colors, al * up * (0.5 if age < 0 else 1.0), 3.0)
	if age >= 0 and age < BURST_TICKS and form != &"bell":
		var u := float(age) / BURST_TICKS
		floor_ring(c, r * ease_out(u), colors, al * (1.0 - u), 6.0)
	match form:
		&"ankh":
			var a: ActionData = run.head
			if age >= 0 and a.heal_radius > 0:
				var u := clampf(float(age) / 30.0, 0.0, 1.0)
				floor_arc(c, float(a.heal_radius) * ease_out(u), 0.0, TAU, Color(colors[1], al * (1.0 - u)), 4.0)
		&"bell":
			var active := (run.head as ActionData).active
			if age >= 0 and age < active:
				var u := float(age % _every(run)) / TOLL_TICKS
				if u < 1.0:
					floor_ring(c, r * (1.0 - 0.7 * ease_out(u)), colors, al * (1.0 - u), 5.0)
		&"book":
			for s in _shafts(run):
				floor_oval(s.foot, SHAFT_WIDTH * 0.7, colors, al * float(s.a))


## Revelation's shafts now: {foot, a}.
func _shafts(run: Dictionary) -> Array:
	var out := []
	var age := since_peak(run)
	if age < 0 or age > zone_life(run):
		return out
	var every := _every(run)
	var c := _c(run)
	var r := _reach(run)
	for k in range(maxi(0, (age - SHAFT_TICKS) / every), age / every + 1):
		var t := age - k * every
		if t < 0 or t >= SHAFT_TICKS:
			continue
		var d := Vector2.from_angle(TAU * noise(k, int(run.seed) + 41))
		out.append({"foot": ground(c, d * r * 0.8 * sqrt(noise(k, int(run.seed) + 43))), "a": 1.0 - float(t) / SHAFT_TICKS, "k": k})
	return out


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var c := _c(run)
	var up := _up(run)
	if up <= 0.01:
		return
	match _form(run):
		&"ankh":
			if not front:
				column(c, SKY_HEIGHT + 60.0, ANKH_COLUMN * up, colors, 0.6 * al * up, ease_out(gather(run) * 1.5))
		&"book":
			for s in _shafts(run):
				if is_front(run, s.foot) == front:
					column(s.foot, SKY_HEIGHT * 1.2, SHAFT_WIDTH, colors, al * float(s.a))


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := _c(run)
	var up := _up(run)
	var age := since_peak(run)
	if up <= 0.01:
		return
	var sky := c - Vector2(0, SKY_HEIGHT)
	match _form(run):
		&"hand":
			cloud_ring(sky - Vector2(0, 20), CLOUD_RING, up, colors, al * up)
			var reach := ease_out(gather(run))
			if age >= 0:
				reach = 1.0 - 0.6 * clampf(float(age - BURST_TICKS) / 30.0, 0.0, 1.0)
			_reaching_hand(sky - Vector2(0, 20), c - Vector2(0, HAND_STOP), reach, age >= 0, colors, al * up)
		&"ankh":
			var rise := ease_out(float(age + 1) / 30.0) if age >= 0 else 0.0
			var at := c - Vector2(0, 50.0 + ANKH_RISE * rise)
			for side in [-1.0, 1.0]:
				wing(at - Vector2(0, ANKH_HEIGHT * 0.25), side, 80.0, rise, 0.3, colors, al * up)
			_ankh(at, ANKH_HEIGHT * (0.5 + 0.5 * gather(run)), colors, al * up)
		&"bell":
			var swing := BELL_SWING * sin(run_tick(run) * TAU / maxf(_every(run) * 2.0, 1.0)) if age >= 0 else 0.0
			_bell(sky, swing, colors, al * up)
			var active := (run.head as ActionData).active
			if age >= 0 and age < active:
				var u := float(age % _every(run)) / TOLL_TICKS
				if u < 1.0:
					for n in 2:
						v._arc(sky + Vector2(0, BELL_SIZE * 0.4), BELL_SIZE * (0.8 + 0.6 * u + 0.3 * n), 0.3, PI - 0.3, 16,
							Color(colors[1], al * (1.0 - u)), 3.0)
		&"book":
			_book(sky - Vector2(0, 30), colors, al * up)


## An arm of light reaching down out of the cloud: forearm, palm, fingers pointing down (open at the peak).
func _reaching_hand(from: Vector2, to: Vector2, reach: float, open: bool, colors: Array, al: float) -> void:
	var wrist := from.lerp(to, reach)
	var w := ARM_WIDTH
	inked(PackedVector2Array([from + Vector2(-w * 0.6, 0), from + Vector2(w * 0.6, 0), wrist + Vector2(w * 0.5, 0),
		wrist + Vector2(-w * 0.5, 0)]), Color(colors[0], 0.85 * al), 3.0)
	var s := HAND_SIZE
	var palm := wrist + Vector2(0, s * 0.35)
	inked(PackedVector2Array([wrist + Vector2(-s * 0.32, 0), wrist + Vector2(s * 0.32, 0), palm + Vector2(s * 0.36, s * 0.1),
		palm + Vector2(-s * 0.36, s * 0.1)]), Color(colors[0], al), 3.0)
	var spread := 0.35 if open else 0.08
	for k in 4:
		var ang := PI * 0.5 + (k - 1.5) * spread
		var base := palm + Vector2((k - 1.5) * s * 0.18, s * 0.08)
		var tip := base + Vector2.from_angle(ang) * s * (0.42 if k == 1 or k == 2 else 0.34)
		band_line(base, tip, Color(colors[0], al), s * 0.13)
		v.draw_line(base, tip, Color(colors[1], al), s * 0.05)
	band_line(palm + Vector2(-s * 0.36, -s * 0.15), palm + Vector2(-s * (0.6 if open else 0.45), s * 0.1), Color(colors[0], al), s * 0.13)
	v._facet(palm, s * 0.12, Color(colors[1], al))


## An ankh: a loop over a T, inked.
func _ankh(c: Vector2, h: float, colors: Array, al: float) -> void:
	var w := h * 0.12
	var bar := c - Vector2(0, h * 0.1)
	inked(PackedVector2Array([bar + Vector2(-w * 0.8, 0), bar + Vector2(w * 0.8, 0), c + Vector2(w, h * 0.5),
		c + Vector2(-w, h * 0.5)]), Color(colors[0], al), 3.0)
	inked(PackedVector2Array([bar + Vector2(-h * 0.32, -w), bar + Vector2(h * 0.32, -w), bar + Vector2(h * 0.32, w),
		bar + Vector2(-h * 0.32, w)]), Color(colors[0], al), 3.0)
	var loop := bar - Vector2(0, h * 0.22)
	v.draw_set_transform(loop, 0.0, Vector2(0.75, 1.0))
	v._arc(Vector2.ZERO, h * 0.2, 0.0, TAU, 20, Color(ArenaView.STYLE.ink, 0.85 * al), w * 2.0 + 4.0)
	v._arc(Vector2.ZERO, h * 0.2, 0.0, TAU, 20, Color(colors[0], al), w * 2.0)
	v._arc(Vector2.ZERO, h * 0.2, 0.0, TAU, 20, Color(colors[1], al), w * 0.6)
	v.draw_set_transform(Vector2.ZERO)


## A great bell hanging from a yoke, swung by `swing` radians.
func _bell(top: Vector2, swing: float, colors: Array, al: float) -> void:
	var s := BELL_SIZE
	band_line(top + Vector2(-s * 0.7, -s * 0.15), top + Vector2(s * 0.7, -s * 0.15), Color(ArenaView.STYLE.wood_light, al), 8.0)
	var pts := PackedVector2Array()
	var shape := [Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.3, 0.2), Vector2(0.36, 0.6), Vector2(0.5, 0.85),
		Vector2(-0.5, 0.85), Vector2(-0.36, 0.6), Vector2(-0.3, 0.2)]
	for p in shape:
		pts.append(top + ((p as Vector2) * s).rotated(swing))
	inked(pts, Color(colors[0], al), 4.0)
	band_line(top + (Vector2(-0.42, 0.72) * s).rotated(swing), top + (Vector2(0.42, 0.72) * s).rotated(swing), Color(colors[1], al), 3.0, 0.0)
	v._facet(top + (Vector2(0, 0.95) * s).rotated(swing * 1.6), s * 0.1, Color(colors[1], al))


## An open book with turning pages.
func _book(c: Vector2, colors: Array, al: float) -> void:
	var s := BOOK_SIZE
	var bone := ArenaView.STYLE.bone
	for side in [-1.0, 1.0]:
		inked(PackedVector2Array([c, c + Vector2(side * s, -s * 0.12), c + Vector2(side * s, s * 0.5), c + Vector2(0, s * 0.62)]),
			Color(bone, al), 3.0)
		for n in 4:
			var y := s * (0.05 + 0.12 * n)
			v.draw_line(c + Vector2(side * s * 0.15, y), c + Vector2(side * s * 0.85, y - s * 0.1), Color(colors[0], al), 2.0)
	var turn := fmod(tick() * 0.04, 1.0)
	var x := cos(turn * PI) * s
	inked(PackedVector2Array([c, c + Vector2(x, -s * 0.12 - sin(turn * PI) * s * 0.3), c + Vector2(x, s * 0.5 - sin(turn * PI) * s * 0.3),
		c + Vector2(0, s * 0.62)]), Color(colors[1], al), 2.0)
	sun(c - Vector2(0, s * 0.4), s * 0.16, 10, 1.9, colors, al, tick() * 0.02)
