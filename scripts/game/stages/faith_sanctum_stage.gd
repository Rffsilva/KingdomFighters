extends "res://scripts/game/stages/faith_parts.gd"
## Consecrated ground that lasts (Sanctuary, Hallowed Circle, Sanctum Circle, Temple of Dawn, Rapture). Before:
## the circle is drawn round the caster on the floor, its rim running round like a pen. Peak: what the name
## raises stands up out of it (a dome of ribs, a floor cross with four shafts at its ends, two rings of turning
## script, a ring of temple columns under a lintel, a ring in the sky letting chains down on every foe inside).
## Through the zone's life a ripple runs out with every hit (and in, pale, with every heal). After: it sinks
## back into the floor and fades.
## Perspective: the circle, cross, script and ripples lie on the floor; ribs, shafts, columns and chains stand
## on their foot and sort with the caster; the chains' ring hangs in the air over the circle.

const LOOK := &"faith_sanctum"
## The zone lasts up to 8 s past the cast.
const AFTER_TICKS := 520
## Ticks the rim takes to run round (in the startup), the raise takes, and the zone fades at its end.
const RAISE_TICKS := 14
const FADE_TICKS := 40
## A ripple's life (ticks) per hit or heal.
const RIPPLE_TICKS := 22
## Dome: ribs, height as a share of the radius.
const DOME_RIBS := 8
const DOME_HEIGHT := 0.8
## Cross: the floor cross's arm width (share of radius), the shafts' height at its ends.
const CROSS_ARM := 0.13
const SHAFT_HEIGHT := 120.0
## Script: glyphs in the outer and inner ring and their size.
const SCRIPT_OUTER := 18
const SCRIPT_INNER := 11
const GLYPH := 9.0
## Temple: columns, their height and width.
const TEMPLE_COLUMNS := 8
const TEMPLE_HEIGHT := 110.0
const TEMPLE_WIDTH := 16.0
## Rapture: the sky ring's height and size (share of radius); chains to the rim with no foe inside.
const RAPTURE_HEIGHT := 190.0
const RAPTURE_RING := 0.6
const RAPTURE_ANCHORS := 4
const CHAIN_LINKS := 9
const CHAIN_LINK := 12.0
const CHAIN_SHAFT := 34.0

## Per Super: form (dome, cross, script, temple, chains).
const VARIANTS := {
	&"sanctuary": {"form": &"dome"},
	&"hallowed_circle": {"form": &"cross"},
	&"sanctum_circle": {"form": &"script"},
	&"temple_of_dawn": {"form": &"temple"},
	&"rapture": {"form": &"chains"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"dome")


func _center(run: Dictionary) -> Vector2:
	var live := projs(run)
	if not live.is_empty():
		run.spot = (live[0] as ProjectileState).pos
	return to_screen(run.spot)


func _radius(run: Dictionary) -> float:
	var a: ActionData = run.head
	return float(a.projectile.radius) if a.projectile != null else 130.0


## 0..1 the structure stands (rises after the peak, sinks at the zone's end).
func _raise(run: Dictionary) -> float:
	var up := ease_out(float(since_peak(run) + 1) / RAISE_TICKS)
	return up * zone_alpha(run, FADE_TICKS)


func floor_layer(run: Dictionary, al: float) -> void:
	var c := _center(run)
	var r := _radius(run)
	var colors: Array = run.colors
	var form := _form(run)
	var g := gather(run)
	var za := zone_alpha(run, FADE_TICKS)
	al *= za
	if al <= 0.01:
		return
	wash(c, r, Color(colors[0], 0.18 * al))
	# The rim runs round through the startup, then holds.
	var turn := -PI * 0.5 + tick() * 0.004
	floor_arc(c, r, turn, turn + TAU * ease_out(g), Color(colors[0], al), 5.0)
	floor_arc(c, r * 0.94, turn, turn + TAU * ease_out(g), Color(colors[1], 0.7 * al), 1.5, 0.0)
	var up := _raise(run)
	match form:
		&"dome":
			floor_arc(c, r * 0.5, 0.0, TAU, Color(colors[1], 0.6 * al * up), 2.0)
		&"cross":
			var w := r * CROSS_ARM
			var arm := r * 0.92 * up
			floor_poly(c, PackedVector2Array([Vector2(-w, -arm), Vector2(w, -arm), Vector2(w, -w), Vector2(arm, -w),
				Vector2(arm, w), Vector2(w, w), Vector2(w, arm), Vector2(-w, arm), Vector2(-w, w), Vector2(-arm, w),
				Vector2(-arm, -w), Vector2(-w, -w)]), Color(colors[0], 0.75 * al), 3.0)
			band_line(ground(c, Vector2(0, -arm * 0.9)), ground(c, Vector2(0, arm * 0.9)), Color(colors[1], al), 2.0, 0.0)
			band_line(ground(c, Vector2(-arm * 0.9, 0)), ground(c, Vector2(arm * 0.9, 0)), Color(colors[1], al), 2.0, 0.0)
		&"script":
			_script_ring(c, r * 0.84, SCRIPT_OUTER, tick() * 0.012, colors, al * maxf(g, up))
			_script_ring(c, r * 0.58, SCRIPT_INNER, -tick() * 0.02, colors, al * up)
			floor_arc(c, r * 0.7, 0.0, TAU, Color(colors[0], 0.8 * al * up), 2.0)
		&"temple":
			# A paved floor: an inner ring and spokes to each column.
			floor_arc(c, r * 0.6, 0.0, TAU, Color(colors[1], 0.6 * al * up), 2.0)
			for k in TEMPLE_COLUMNS:
				var d := Vector2.from_angle(TAU * k / TEMPLE_COLUMNS)
				band_line(ground(c, d * r * 0.6), ground(c, d * r * 0.95), Color(colors[0], 0.7 * al * up), 2.0, 2.0)
		&"chains":
			# The light pool under the sky ring.
			floor_arc(c, r * RAPTURE_RING, 0.0, TAU, Color(colors[1], 0.7 * al * up), 3.0)
	_ripples(run, c, r, colors, al)
	if form == &"temple" or form == &"cross":
		for foot in _feet_round(run, c, r):
			shadow(foot, 12.0, al * up)


## A ripple out from the centre with each hit, and in, pale, with each heal.
func _ripples(run: Dictionary, c: Vector2, r: float, colors: Array, al: float) -> void:
	var a: ActionData = run.head
	if a.projectile == null:
		return
	var age := since_peak(run)
	if age < 0 or age > a.projectile.lifetime:
		return
	var every := maxi(a.projectile.hit_interval, 1)
	var u := float(age % every) / RIPPLE_TICKS
	if u < 1.0:
		floor_arc(c, r * ease_out(u), 0.0, TAU, Color(colors[0], al * (1.0 - u)), 4.0)
	if a.projectile.heal_pulse > 0:
		var h := float(age % maxi(a.projectile.heal_interval, 1)) / RIPPLE_TICKS
		if h < 1.0:
			floor_arc(c, r * (1.0 - ease_out(h)), 0.0, TAU, Color(colors[1], 0.8 * al * (1.0 - h)), 3.0, 2.0)


## A ring of `n` glyphs on the floor: each three strokes of holy script, squashed onto the floor.
func _script_ring(c: Vector2, r: float, n: int, turn: float, colors: Array, al: float) -> void:
	for k in count(n):
		var ang := turn + TAU * k / n
		var d := Vector2.from_angle(ang)
		var t := d.orthogonal()
		var at := d * r
		var shape := k % 3
		var a := at - t * GLYPH
		var b := at + t * GLYPH
		band_line(ground(c, a), ground(c, b), Color(colors[0], al), 3.0)
		match shape:
			0:
				band_line(ground(c, at - d * GLYPH), ground(c, at + d * GLYPH), Color(colors[1], al), 2.5)
			1:
				band_line(ground(c, a), ground(c, at + d * GLYPH), Color(colors[1], al), 2.5)
			_:
				band_line(ground(c, b), ground(c, at - d * GLYPH), Color(colors[1], al), 2.5)


## The feet of the standing pieces on the rim (cross shafts, temple columns).
func _feet_round(run: Dictionary, c: Vector2, r: float) -> Array:
	var out := []
	var n := 4 if _form(run) == &"cross" else TEMPLE_COLUMNS
	var off := 0.0 if n == 4 else PI / n
	for k in n:
		var d := Vector2.from_angle(TAU * k / n + off - (PI * 0.5 if n == 4 else 0.0))
		out.append(ground(c, d * r * 0.95))
	return out


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var form := _form(run)
	var c := _center(run)
	var r := _radius(run)
	var colors: Array = run.colors
	var up := _raise(run)
	if up <= 0.01:
		return
	match form:
		&"dome":
			# Ribs from the rim up to an apex: back ribs under the caster, front ribs over, thin and pale.
			var h := r * DOME_HEIGHT * up
			var apex := c - Vector2(0, h)
			for k in DOME_RIBS:
				var d := Vector2.from_angle(TAU * k / DOME_RIBS + PI / DOME_RIBS)
				var foot := ground(c, d * r)
				if (d.y >= 0.0) != front:
					continue
				var pts := PackedVector2Array()
				for n in 9:
					var t := n / 8.0
					# Over the floor point running in from the rim, lifted on a quarter circle.
					pts.append(foot.lerp(c, t) - Vector2(0, h * sin(t * PI * 0.5)))
				band_polyline(pts, Color(colors[0], 0.75 * al), 3.5)
				v.draw_polyline(pts, Color(colors[1], 0.6 * al), 1.2)
			if front:
				halo(apex, 16.0, colors, al)
				v._facet(apex, 7.0, Color(colors[1], al))
		&"cross", &"temple":
			var feet := _feet_round(run, c, r)
			for foot in feet:
				if is_front(run, foot) != front:
					continue
				if form == &"cross":
					column(foot, SHAFT_HEIGHT * up, 18.0, colors, al * 0.9)
				else:
					_temple_column(foot, TEMPLE_HEIGHT * up, colors, al)
			if form == &"temple":
				# The lintel: an oval at the columns' height, back half under, front half over.
				var top := c - Vector2(0, TEMPLE_HEIGHT * up)
				for span in halves(0.0, TAU, front):
					floor_arc(top, r * 0.95, span[0], span[1], Color(colors[0], al), 7.0)
					floor_arc(top, r * 0.95, span[0], span[1], Color(colors[1], al), 2.0, 0.0)
		&"chains":
			var sky := c - Vector2(0, RAPTURE_HEIGHT)
			for foot in _chain_feet(run, c, r):
				if is_front(run, foot) != front:
					continue
				var from: Vector2 = sky + (foot - c) * RAPTURE_RING
				var to: Vector2 = from.lerp(foot - Vector2(0, 30), up)
				# A shaft of light the chain hangs in, standing on the bound foe's spot.
				column(foot, foot.y - from.y, CHAIN_SHAFT, colors, 0.45 * al, up)
				chain(from, to, colors, al, CHAIN_LINKS, CHAIN_LINK)
				if up >= 1.0:
					inked(PackedVector2Array([foot - Vector2(0, 46), foot - Vector2(-9, 34), foot - Vector2(9, 34)]), Color(colors[1], al), 2.0)


## Where the chains come down: on every foe inside the zone, else on anchors round the rim.
func _chain_feet(run: Dictionary, c: Vector2, r: float) -> Array:
	var out := []
	var me := int(run.get("me", -1))
	if me >= 0 and me < v.sim.fighters.size():
		var f := v.sim.fighters[me]
		for j in v.sim.fighters.size():
			var g := v.sim.fighters[j]
			if j == me or g.status == FighterState.Status.KO or not v.sim.hostile(f, g):
				continue
			var at := to_screen(g.pos)
			if Vector2((at - c).x, (at - c).y / ArenaView.Y_SCALE).length() <= r:
				out.append(at)
	if out.is_empty():
		for k in RAPTURE_ANCHORS:
			out.append(ground(c, Vector2.from_angle(TAU * k / RAPTURE_ANCHORS + PI * 0.25) * r * 0.85))
	return out


## A temple column: base, shaft with flutes, capital.
func _temple_column(foot: Vector2, h: float, colors: Array, al: float) -> void:
	var w := TEMPLE_WIDTH
	inked(PackedVector2Array([foot + Vector2(-w * 0.75, 0), foot + Vector2(w * 0.75, 0), foot + Vector2(w * 0.75, -6),
		foot + Vector2(-w * 0.75, -6)]), Color(colors[0], al), 2.0)
	inked(PackedVector2Array([foot + Vector2(-w * 0.5, -6), foot + Vector2(w * 0.5, -6), foot + Vector2(w * 0.45, -h),
		foot + Vector2(-w * 0.45, -h)]), Color(colors[0].lerp(colors[1], 0.4), 0.85 * al), 2.0)
	v.draw_line(foot + Vector2(0, -8), foot + Vector2(0, -h + 4), Color(colors[1], al), 2.0)
	inked(PackedVector2Array([foot + Vector2(-w * 0.8, -h), foot + Vector2(w * 0.8, -h), foot + Vector2(w * 0.8, -h - 7),
		foot + Vector2(-w * 0.8, -h - 7)]), Color(colors[0], al), 2.0)


func sky_layer(run: Dictionary, al: float) -> void:
	if _form(run) != &"chains":
		return
	var up := _raise(run)
	if up <= 0.01:
		return
	var c := _center(run)
	var r := _radius(run)
	var sky := c - Vector2(0, RAPTURE_HEIGHT)
	halo(sky, r * RAPTURE_RING, run.colors, al * up, ArenaView.Y_SCALE, 7.0)
