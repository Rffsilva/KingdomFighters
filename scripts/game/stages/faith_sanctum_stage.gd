extends "res://scripts/game/stages/faith_parts.gd"
## Consecrated ground that lasts (Sanctuary, Hallowed Circle, Sanctum Circle, Temple of Dawn, Rapture). Before:
## the circle is drawn round the caster on the floor, its rim running round like a pen. Peak: what the name
## raises stands up out of it (a dome of ribs, a floor cross with four shafts at its ends, two rings of turning
## script, a ring of temple columns under a lintel, a ring in the sky letting chains down on every foe inside).
## Through the zone's life a ripple runs out with every hit (and in, pale, with every heal). After: it sinks
## back into the floor and fades.
## Perspective: the circle, cross, script and ripples lie on the floor; ribs, shafts, columns and chains stand
## on their foot and sort with the caster; the chains' ring hangs in the air over the circle.

## The dome's rib width and alpha.
const DOME_RIB_W := 3.5
const DOME_RIB_ALPHA := 0.95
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
## The script sanctum's rune posts round the rim: count, height, width, and the wall's height.
const RUNE_POSTS := 8
const RUNE_POST_H := 70.0
const RUNE_POST_W := 19.0
const RUNE_WALL_H := 34.0
const SCRIPT_OUTER := 18
const SCRIPT_INNER := 11
const GLYPH := 9.0
## The rim's walls and a ripple's height.
const RIM_WALL := 10.0
const RIPPLE_HEIGHT := 6.0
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
	wash(c, r, Color(colors[0], 0.3 * al))
	floor_oval(c, r * 0.9, colors, al * 0.55)
	floor_wave(c, r * 0.97, 14.0, 7.0, Color(colors[0], 1.0), al)
	# The rim runs round through the startup, then holds.
	var turn := -PI * 0.5 + tick() * 0.004
	_rim(c, r, turn, TAU * ease_out(g), colors, al)
	var up := _raise(run)
	match form:
		&"dome":
			floor_ring(c, r * 0.5, colors, al * up * 0.7, 2.5)
		&"cross":
			var w := r * CROSS_ARM
			var arm := r * 0.92 * up
			floor_poly(c, PackedVector2Array([Vector2(-w, -arm), Vector2(w, -arm), Vector2(w, -w), Vector2(arm, -w),
				Vector2(arm, w), Vector2(w, w), Vector2(w, arm), Vector2(-w, arm), Vector2(-w, w), Vector2(-arm, w),
				Vector2(-arm, -w), Vector2(-w, -w)]), Color(colors[0], 0.75 * al), 3.0)
			floor_crack(PackedVector2Array([ground(c, Vector2(0, -arm * 0.9)), ground(c, Vector2(0, arm * 0.9))]), 3.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 0.8)
			floor_crack(PackedVector2Array([ground(c, Vector2(-arm * 0.9, 0)), ground(c, Vector2(arm * 0.9, 0))]), 3.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 0.8)
		&"script":
			_script_ring(c, r * 0.84, SCRIPT_OUTER, tick() * 0.012, colors, al * maxf(g, up))
			_script_ring(c, r * 0.58, SCRIPT_INNER, -tick() * 0.02, colors, al * up)
			floor_ring(c, r * 0.7, colors, al * up * 0.8, 2.0)
		&"temple":
			# A paved floor: an inner ring and spokes to each column.
			floor_ring(c, r * 0.6, colors, al * up * 0.7, 2.5)
			for k in TEMPLE_COLUMNS:
				var d := Vector2.from_angle(TAU * k / TEMPLE_COLUMNS)
				floor_crack(PackedVector2Array([ground(c, d * r * 0.6), ground(c, d * r * 0.95)]), 3.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.8 * al * up, 0.6)
		&"chains":
			# The light pool under the sky ring.
			floor_ring(c, r * RAPTURE_RING, colors, al * up * 0.8, 3.0)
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
		floor_wave(c, r * ease_out(u), 8.0, RIPPLE_HEIGHT, Color(colors[0], 1.0), al * (1.0 - u))
	if a.projectile.heal_pulse > 0:
		var h := float(age % maxi(a.projectile.heal_interval, 1)) / RIPPLE_TICKS
		if h < 1.0:
			floor_wave(c, r * (1.0 - ease_out(h)), 6.0, RIPPLE_HEIGHT * 0.7, Color(colors[1], 1.0), 0.8 * al * (1.0 - h))


## The rim runs round: raised glowing walls and a lit crack along the arc from `from` through `sweep` radians.
func _rim(c: Vector2, r: float, from: float, sweep: float, colors: Array, al: float) -> void:
	if sweep < 0.05:
		return
	seal_walls(c, r, RIM_WALL, colors, al, from, from + sweep)
	var pts := PackedVector2Array()
	for k in 25:
		pts.append(ground(c, Vector2.from_angle(from + sweep * k / 24.0) * r))
	floor_crack(pts, 5.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), al, 0.7)


## A ring of `n` glyphs in the floor: each three strokes of holy script as raised cracks.
func _script_ring(c: Vector2, r: float, n: int, turn: float, colors: Array, al: float) -> void:
	for k in count(n):
		var ang := turn + TAU * k / n
		var d := Vector2.from_angle(ang)
		var t := d.orthogonal()
		var at := d * r
		var a := at - t * GLYPH
		var b := at + t * GLYPH
		floor_crack(PackedVector2Array([ground(c, a), ground(c, b)]), 3.5, FLOOR_POLY_RISE, Color(colors[0], 1.0), al, 0.6)
		var second := PackedVector2Array([ground(c, at - d * GLYPH), ground(c, at + d * GLYPH)])
		match k % 3:
			1:
				second = PackedVector2Array([ground(c, a), ground(c, at + d * GLYPH)])
			2:
				second = PackedVector2Array([ground(c, b), ground(c, at - d * GLYPH)])
		floor_crack(second, 3.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 0.6)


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
			# A see-through dome (a shell on the floor ellipse) with thin pale ribs over it; the apex a bright ball.
			var h := r * DOME_HEIGHT * up
			var apex := c - Vector2(0, h)
			if front:
				solid_shell(c, r * up, r * ArenaView.Y_SCALE * up, Color(colors[0], 1.0), al, true)
			for k in DOME_RIBS:
				var d := Vector2.from_angle(TAU * k / DOME_RIBS + PI / DOME_RIBS)
				var foot := ground(c, d * r)
				if (d.y >= 0.0) != front:
					continue
				var pts := PackedVector2Array()
				for n in 9:
					var t := n / 8.0
					pts.append(foot.lerp(c, t) - Vector2(0, h * sin(t * PI * 0.5)))
				v.draw_polyline(pts, Color(ArenaView.STYLE.ink, 0.5 * al), DOME_RIB_W + 2.0)
				v.draw_polyline(pts, Color(colors[1].lerp(ArenaView.STYLE.bone, 0.4), DOME_RIB_ALPHA * al), DOME_RIB_W)
			if front:
				halo(apex, 16.0, colors, al)
				solid_ball(apex, 7.0, Color(colors[1], 1.0), al)
		&"script":
			# A gold ring wall with rune posts round the circle, their tops lit: the far half behind the casters, the near in front.
			var gold := Color(style().grace, 1.0)
			seal_walls(c, r, RUNE_WALL_H * up, [gold, colors[1]], al * 0.8, PI if not front else 0.0, TAU if not front else PI)
			for k in RUNE_POSTS:
				var d := Vector2.from_angle(TAU * k / RUNE_POSTS + PI / RUNE_POSTS)
				if (d.y >= 0.0) != front:
					continue
				var foot := ground(c, d * r * 0.98)
				var h := RUNE_POST_H * up
				cast(foot, RUNE_POST_W * 0.6, h, al)
				solid_post(foot, h, RUNE_POST_W, gold, al)
				wash(foot - Vector2(0, h), RUNE_POST_W * 2.2, Color(colors[1], 0.4 * al))
				solid_ball(foot - Vector2(0, h + 5.0), RUNE_POST_W * 0.55, Color(colors[1], 1.0), al)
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
				solid_loop(top, r * 0.95, r * 0.95 * ArenaView.Y_SCALE, 0.0, 8.0, Color(colors[0], 1.0), al, RING_PART_NEAR if front else RING_PART_FAR)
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
					solid_blade(foot - Vector2(0, 52), foot - Vector2(0, 34), 14.0, Color(colors[1], 1.0), al)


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


## A temple column: a base block, a fluted shaft (a lathe), a capital block, a cast shadow.
func _temple_column(foot: Vector2, h: float, colors: Array, al: float) -> void:
	var w := TEMPLE_WIDTH
	var stone := Color(colors[0].lerp(colors[1], 0.3), 1.0)
	cast(foot, w * 0.5, h, al)
	solid_box(foot, w * 1.5, w * 1.5, 6.0, Color(colors[0], 1.0), al)
	solid_lathe(foot - Vector2(0, 6), [Vector2(w * 0.5, 0.0), Vector2(w * 0.45, maxf(h - 13.0, 1.0))], stone, al, Vector2.ZERO, 0.0, false, false)
	solid_box(foot - Vector2(0, h - 7.0), w * 1.6, w * 1.6, 7.0, Color(colors[0], 1.0), al)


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
	var me := feet_of(run)
	column(me, RAPTURE_HEIGHT, 80.0 * up, run.colors, 0.7 * al * up, up)
	var dir := screen_dir(int(run.facing))
	for side in [-1.0, 1.0]:
		wing(me - Vector2(0, RAPTURE_HEIGHT * 0.5), side, 130.0, up, 0.3, run.colors, al * up, WING_FEATHERS, dir)
