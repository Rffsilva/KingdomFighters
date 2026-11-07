class_name BarrowPainter
extends RefCounted
## The view of the Barrowfields (docs/design/barrowfields.md): the skeletons' camps' set dressing and the four field
## bosses' yards, drawn for WorldPainter (which passes itself: its colors, its `at`, its shape helpers). View only:
## it reads the BarrowBoss and draws; it never changes the sim. Colors come from the region's palette.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const SONG_COLORS := [&"flame_red", &"flame_green", &"song", &"gold"]
const PLUME_COLORS := [&"flame_orange", &"flame_red", &"song", &"flame_blue"]


## A camp's set dressing of the Barrowfields; false when `kind` is not one of ours.
static func decor(p, canvas: CanvasItem, kind: StringName, s: Vector2, seed_v: int) -> bool:
	match kind:
		&"bone_heap":
			p._shadow(canvas, s, 40.0)
			p._ellipse(canvas, s + Vector2(0, -8), 44.0, 20.0, p.c(&"bone").darkened(0.15))
			for i in 5:
				var q = s + Vector2(-26 + i * 13.0, -22 - (i % 2) * 6.0)
				p._ellipse(canvas, q, 7.0, 7.0, p.c(&"bone"))
				canvas.draw_circle(q + Vector2(-2, 0), 1.5, p.c(&"ink"))
				canvas.draw_circle(q + Vector2(2, 0), 1.5, p.c(&"ink"))
		&"gravestone":
			p._shadow(canvas, s, 24.0, 34.0)
			p._box(canvas, s, 34.0, 44.0 + (seed_v % 3) * 6.0, 8.0, p.c(&"stone"), p.c(&"stone").lightened(0.15))
			canvas.draw_line(s + Vector2(0, -38), s + Vector2(0, -22), p.c(&"ink"), 2.0)
			canvas.draw_line(s + Vector2(-6, -32), s + Vector2(6, -32), p.c(&"ink"), 2.0)
		&"candles":
			for i in 3:
				var q = s + Vector2(-18 + i * 18.0, (i % 2) * 8.0)
				canvas.draw_line(q, q + Vector2(0, -16 - i * 3.0), p.c(&"bone"), 4.0)
				var flick := 0.8 + 0.2 * sin(p.tick_now * 0.25 + seed_v + i)
				canvas.draw_circle(q + Vector2(0, -20 - i * 3.0), 9.0 * flick, Color(p.c(&"fire"), 0.25))
				canvas.draw_circle(q + Vector2(0, -19 - i * 3.0), 3.0, p.c(&"fire"))
		&"coffin":
			p._shadow(canvas, s, 40.0, 24.0)
			p._poly(canvas, [s + Vector2(-20, -4), s + Vector2(20, -4), s + Vector2(30, -26), s + Vector2(-30, -26)], p.c(&"wood_dark"))
			p._poly(canvas, [s + Vector2(-30, -26), s + Vector2(30, -26), s + Vector2(18, -34), s + Vector2(-18, -34)], p.c(&"wood"))
		&"gibbet":
			p._shadow(canvas, s, 36.0, 90.0)
			canvas.draw_line(s, s + Vector2(0, -96), p.c(&"wood_dark"), 6.0)
			canvas.draw_line(s + Vector2(0, -94), s + Vector2(46, -94), p.c(&"wood_dark"), 5.0)
			var sway := sin(p.tick_now * 0.05 + seed_v) * 3.0
			canvas.draw_line(s + Vector2(44, -94), s + Vector2(44 + sway, -76), p.c(&"iron"), 2.0)
			p._ellipse(canvas, s + Vector2(44 + sway, -64), 11.0, 14.0, p.c(&"iron"), true)
			p._ellipse(canvas, s + Vector2(44 + sway, -64), 6.0, 7.0, p.c(&"bone"), false)
		&"crypt_door":
			p._shadow(canvas, s, 54.0, 90.0)
			p._box(canvas, s, 104.0, 84.0, 12.0, p.c(&"stone"), p.c(&"stone").lightened(0.12))
			p._poly(canvas, [s + Vector2(-20, 0), s + Vector2(20, 0), s + Vector2(20, -46), s + Vector2(0, -60), s + Vector2(-20, -46)], p.c(&"ink"), false)
		&"urn":
			p._shadow(canvas, s, 18.0, 30.0)
			p._ellipse(canvas, s + Vector2(0, -16), 15.0, 20.0, p.c(&"hide"))
			p._ellipse(canvas, s + Vector2(0, -34), 8.0, 4.0, p.c(&"hide_dark"))
		_:
			return false
	return true


static func _tile_poly(p, f: BarrowBoss, t: Vector2i) -> Array:
	var o := f.tile_center(t) - Vector2i(BarrowBoss.TILE_PX, BarrowBoss.TILE_PX) / 2
	var h := BarrowBoss.TILE_PX
	return [p.at(Vector2(o)), p.at(Vector2(o + Vector2i(h, 0))), p.at(Vector2(o + Vector2i(h, h))), p.at(Vector2(o + Vector2i(0, h)))]


## On the ground of a yard (under the fighters): the Cartographer's map, Knell's open plots, the Choir's rings.
static func ground(p, canvas: CanvasItem, f: BarrowBoss) -> void:
	match f.id:
		&"cartographer":
			for y in BarrowBoss.GRID:
				for x in BarrowBoss.GRID:
					var t := Vector2i(x, y)
					var quad = _tile_poly(p, f, t)
					var burning: bool = f.ink[y * BarrowBoss.GRID + x] == 1
					var coming: bool = f.warning() and f.next_ink[y * BarrowBoss.GRID + x] == 1
					var col = Color(p.c(&"bone"), 0.16)
					if burning:
						col = Color(p.c(&"ink_tile"), 0.9)
					canvas.draw_colored_polygon(PackedVector2Array(quad), col)
					var edge = Color(p.c(&"bone"), 0.3)
					if burning:
						edge = Color(p.c(&"song"), 0.7)
					elif coming and (p.tick_now / 4) % 2 == 0:
						edge = Color(p.c(&"song"), 0.95)
						canvas.draw_colored_polygon(PackedVector2Array(quad), Color(p.c(&"ink_tile"), 0.5))
					var closed := PackedVector2Array(quad)
					closed.append(closed[0])
					canvas.draw_polyline(closed, edge, 2.0)
		&"choir":
			for k in f.skulls.size():
				var s = p.at(Vector2(f.skulls[k]))
				var sings: bool = f.song_order[f.song_at] == k
				var col: Color = p.c(SONG_COLORS[k])
				p._ellipse(canvas, s, 34.0, 16.0, Color(col, 0.5 if sings else 0.12), false)
				if sings:
					var r := 40.0 + 24.0 * float(p.tick_now % 40) / 40.0
					canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
					canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(col, 0.8 - 0.012 * (p.tick_now % 40)), 3.0)
					canvas.draw_set_transform(Vector2.ZERO)
		&"knell":
			for g in f.graves:
				var s = p.at(Vector2(g.pos))
				p._ellipse(canvas, s, 38.0, 20.0, p.c(&"ink"))
				p._ellipse(canvas, s + Vector2(0, 2), 30.0, 14.0, p.c(&"mud").darkened(0.4), false)
				var frac := float(g.ticks) / float(BarrowBoss.GRAVE_TICKS)
				canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				canvas.draw_arc(Vector2.ZERO, 46.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 24, Color(p.c(&"song"), 0.9), 4.0)
				canvas.draw_set_transform(Vector2.ZERO)
				for h in int(g.hits):
					canvas.draw_circle(s + Vector2(-10 + h * 10.0, 24), 3.0, p.c(&"bone"))


## Things standing in a yard, over the fighters: the Choir's skulls on their pillars, Marrow's plume.
static func air(p, canvas: CanvasItem, f: BarrowBoss, sim: CombatSim) -> void:
	match f.id:
		&"choir":
			for k in f.skulls.size():
				var s = p.at(Vector2(f.skulls[k]))
				var sings: bool = f.song_order[f.song_at] == k
				var warn: bool = f.beat <= BarrowBoss.SONG_WARN and f.song_order[(f.song_at + 1) % 4] == k
				var col: Color = p.c(SONG_COLORS[k])
				p._shadow(canvas, s, 20.0, 80.0)
				p._poly(canvas, [s + Vector2(-14, 0), s + Vector2(14, 0), s + Vector2(10, -60), s + Vector2(-10, -60)], p.c(&"stone"))
				var head = s + Vector2(0, -74 + (sin(p.tick_now * 0.3) * 3.0 if sings else 0.0))
				p._ellipse(canvas, head, 15.0, 15.0, p.c(&"bone"))
				canvas.draw_circle(head + Vector2(-5, -2), 3.5, col if sings or warn else p.c(&"ink"))
				canvas.draw_circle(head + Vector2(5, -2), 3.5, col if sings or warn else p.c(&"ink"))
				if sings:
					p._ellipse(canvas, head + Vector2(0, 8), 7.0, 5.0 + 3.0 * absf(sin(p.tick_now * 0.4)), p.c(&"ink"), false)
					for j in 3:
						var q = head + Vector2(18 + j * 12.0, -10 - j * 10.0 - (p.tick_now % 30) * 0.4)
						canvas.draw_circle(q, 3.5, Color(col, 0.9 - j * 0.2))
		&"marrow":
			if f.plume >= 0:
				var b = p.at(Vector2(sim.fighters[f.boss].pos / CombatSim.UNITS_PER_PX))
				var col: Color = p.c(PLUME_COLORS[f.plume])
				var top = b + Vector2(0, -130)
				p._poly(canvas, [top, top + Vector2(18, 10 + sin(p.tick_now * 0.15) * 3.0), top + Vector2(6, 38), top + Vector2(-6, 38), top + Vector2(-18, 10)], col)


# --- Morwen's court ---

## On the ground of the Hollow Court (under the fighters): the arena's edge, the clock hand and its hours, the blows
## that are about to land, the lanterns' pools of light.
static func god_ground(p, canvas: CanvasItem, f: MorwenFight, sim: CombatSim) -> void:
	var center = p.at(Vector2(f.center))
	var half := float(sim.config.arena_half_width)
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_arc(Vector2.ZERO, half, 0.0, TAU, 64, Color(p.c(&"song"), 0.5), 5.0)
	if f.phase_no == 1 or f.phase_no == 5:
		for k in MorwenFight.HOURS:
			var a := TAU * k / MorwenFight.HOURS - PI / 2.0
			canvas.draw_line(Vector2(cos(a), sin(a)) * (half * 0.9), Vector2(cos(a), sin(a)) * (half * 0.97), Color(p.c(&"bone"), 0.7), 5.0)
		var hands := 1 if f.phase_no == 1 else 2
		for h in hands:
			var a := TAU * (f.hand_a + h * CombatSim.ORBIT_STEPS / 2) / CombatSim.ORBIT_STEPS
			var tip := Vector2(cos(a), sin(a)) * float(MorwenFight.HAND_STEP_PX * MorwenFight.HAND_BLOWS)
			canvas.draw_line(Vector2.ZERO, tip, Color(p.c(&"bone"), 0.35), 14.0)
	canvas.draw_set_transform(Vector2.ZERO)
	for s in f.strikes:
		var at = p.at(Vector2(s.pos))
		var frac := 1.0 - clampf(float(s.ticks) / 70.0, 0.0, 1.0)
		p._ellipse(canvas, at, float(s.radius), float(s.radius) * ArenaView.Y_SCALE, Color(p.c(&"song"), 0.12 + 0.35 * frac), false)
		canvas.draw_set_transform(at, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, float(s.radius) * frac, 0.0, TAU, 20, Color(p.c(&"bone"), 0.9), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)


## Over the fighters in the Hollow Court: her heap of bones between lives, the veil of dark with the lanterns' light.
static func god_air(p, canvas: CanvasItem, f: MorwenFight, sim: CombatSim) -> void:
	var b = p.at(Vector2(sim.fighters[f.boss].pos / CombatSim.UNITS_PER_PX))
	if f.rest > 0:
		for i in 9:
			var q = b + Vector2(-70 + i * 17.0, -10 - (i % 3) * 14.0)
			p._ellipse(canvas, q, 18.0, 12.0, p.c(&"bone").darkened(0.1 * (i % 3)))
		p._ellipse(canvas, b + Vector2(0, -60), 28.0, 26.0, p.c(&"bone"))
	if f.veiled and f.rest == 0:
		canvas.draw_rect(Rect2(-200, -400, 1700, 1300), Color(0.02, 0.02, 0.06, 0.62))
		for l in f.lanterns:
			var s = p.at(Vector2(l))
			var r := float(f.lantern_px)
			for i in 5:
				canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				canvas.draw_circle(Vector2.ZERO, r * (1.0 - i * 0.15), Color(p.c(&"fire"), 0.07))
				canvas.draw_set_transform(Vector2.ZERO)
			p._ellipse(canvas, s + Vector2(0, -20), 9.0, 12.0, p.c(&"fire"))
	if f.phase_no == 2 and f.courtiers() > 0 and f.rest == 0:
		canvas.draw_set_transform(b, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 120.0, 0.0, TAU, 28, Color(p.c(&"song"), 0.5 + 0.3 * sin(p.tick_now * 0.2)), 5.0)
		canvas.draw_set_transform(Vector2.ZERO)
