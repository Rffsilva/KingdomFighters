extends RefCounted
## The defenders' strongholds (attack sieges, docs/design/battles.md "The defenders' strongholds"): one look per race
## for the defender's wall, towers, gatehouse and gate leaf, drawn in shapes and the colors of the race's land
## (`WorldRegion.palette`), the race's skin and cloth (art/style/races.tres) and the `ArtStyle`. No picture is added.
##
##   goblin     scrap palisade: planks of every wood, stolen shields and iron plates, skulls on poles; stilt towers
##   skeleton   barrow wall: leaning standing stones with teal runes, lintel slabs; a gate of bone bars
##   orc        war fort: tall sharpened logs, iron bands, red hide with tusks; log towers; iron-banded gate
##   troll      hold: piled boulders with moss and crystal; cairn towers; a cracked slab for a gate
##   demon      basalt gate: black columns with ember cracks, horned spires; a bar gate over a glowing pit
##   dragonkin  scaled hold: rows of scales under a gold band, horn merlons; horned towers; a gate of scale plates
##
## View only: `BattlePainter` owns one when the siege is an attack on a race it knows (`look_of`) and asks it for the
## wall segments, the towers, the gate frame and the leaf. The footprint is the plain wall's (the painter passes the
## same rectangles), and the gate's damage stages stay the painter's (cracks, fire, rubble) with the leaf breached
## here from `BROKEN_BELOW` down and hanging at a third at zero.

const LOOKS: Array[StringName] = [&"goblin", &"skeleton", &"orc", &"troll", &"demon", &"dragonkin"]
const RACES: RaceLooks = preload("res://art/style/races.tres")
const OUTLINE := 1.5
## The leaf is breached under this strength (percent), as the painter's broken stage.
const BROKEN_BELOW := 35.0
## How much of the leaf still hangs at zero strength.
const FALLEN_SHARE := 0.3
## Goblin: plank step; skeleton: stone step; orc: log step; demon: column step; dragonkin: scale width and row step.
const PLANK_STEP := 17.0
const STONE_STEP := 46.0
const LOG_STEP := 26.0
const COLUMN_STEP := 24.0
const SCALE_W := 26.0
const SCALE_ROW := 15.0
## The ember cracks' pulse (ticks per radian) and how far the pulse moves their alpha.
const EMBER_PULSE := 0.07
const EMBER_SWING := 0.25

var look: StringName
var p
var style: ArtStyle
var region: WorldRegion
var c := {}


## The look of a defender's `race`, or &"" for a race without one (the plain stone castle).
static func look_of(race: StringName) -> StringName:
	return race if race in LOOKS else &""


func _init(painter, look_id: StringName) -> void:
	p = painter
	style = painter.style
	region = painter.region
	look = look_id
	var skin := Color(0.5, 0.5, 0.5)
	var cloth := Color(0.4, 0.3, 0.2)
	for l in RACES.looks:
		if l.race_id == look_id:
			skin = l.skin_color
			cloth = l.clothes_color
	var r := region
	c = {
		"void": style.void_color, "ink": style.ink, "skin": skin, "cloth": cloth,
		"glow": r.color(&"fire"), "ember": r.color(&"fire_red"), "bone": r.color(&"bone"), "iron": r.color(&"iron"),
		"wood": r.color(&"wood"), "wood_dark": r.color(&"wood_dark"), "hide": r.color(&"hide"), "hide_dark": r.color(&"hide_dark"),
		"rock": r.color(&"rocks"), "pale": r.color(&"midden"), "moss": r.color(&"moss"), "gold": r.color(&"gold"),
		"rust": r.color(&"rust"), "banner": r.color(&"pennant_a"), "crystal": r.color(&"reeds"), "hay": style.hay,
		"basalt": style.stone_dark.lerp(style.void_color, 0.45), "basalt_light": style.stone_light.lightened(0.1),
	}
	# Each land's own glow: the barrow's teal, the hold's violet.
	if look == &"skeleton":
		c.glow = r.color(&"fire").lightened(0.1)
	if look == &"troll":
		c.crystal = r.color(&"reeds").lightened(0.35)
		c.glow = c.crystal.lightened(0.3)
	if look == &"dragonkin":
		c.scale = skin.lerp(r.color(&"rocks"), 0.45)


# --- Helpers ---

## A repeatable 0 to 1 from two ints (the same stone in the same place, every frame).
func _h(k: int, s := 0) -> float:
	return fposmod(sin(float(k) * 12.9898 + float(s) * 78.233) * 43758.5453, 1.0)


func _poly(cv: CanvasItem, pts: PackedVector2Array, fill: Color, outline := OUTLINE) -> void:
	p._poly(cv, pts, fill, outline)


func _quad(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## The first and last index of a repeating thing of `step` pixels from `a` that shows in `vr`.
func _span(a: float, b: float, step: float, vr: Rect2) -> Vector2i:
	var x0 := maxf(a, vr.position.x - step * 3.0)
	var x1 := minf(b, vr.end.x + step * 3.0)
	return Vector2i(int(floorf((x0 - a) / step)), int(ceilf((x1 - a) / step)))


func _pulse(seed: int) -> float:
	if p._reduced():
		return 1.0
	return 1.0 - EMBER_SWING * 0.5 + sin(p._tick() * EMBER_PULSE + seed) * EMBER_SWING * 0.5


func _blob(center: Vector2, rx: float, ry: float, seed: int, n := 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var j := 0.82 + _h(seed * 31 + i, 3) * 0.3
		out.append(center + Vector2(cos(a) * rx * j, sin(a) * ry * j))
	return out


## A tall diamond of crystal with a lit facet.
func _crystal(cv: CanvasItem, base: Vector2, w: float, h: float, tint: Color) -> void:
	_poly(cv, PackedVector2Array([base + Vector2(-w, 0), base + Vector2(-w * 0.6, -h * 0.7), base + Vector2(0, -h),
		base + Vector2(w * 0.6, -h * 0.7), base + Vector2(w, 0)]), tint, 1.0)
	cv.draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.6, -h * 0.7), base + Vector2(0, -h), base + Vector2(0, 0)]), tint.lightened(0.35))


## A skull on a pole's top at `top` (screen).
func _skull(cv: CanvasItem, top: Vector2, size: float) -> void:
	cv.draw_line(top, top + Vector2(0, size * 3.0), style.ink, 4.0)
	cv.draw_line(top, top + Vector2(0, size * 3.0), c.wood_dark, 2.0)
	cv.draw_circle(top, size, c.bone)
	cv.draw_arc(top, size, 0.0, TAU, 14, style.ink, 1.0)
	cv.draw_circle(top + Vector2(-size * 0.35, -size * 0.1), size * 0.22, style.ink)
	cv.draw_circle(top + Vector2(size * 0.35, -size * 0.1), size * 0.22, style.ink)


# --- The wall ---

## A wall segment standing on `ground` (the painter's world rectangle, the same for every look), `h` tall.
func segment(cv: CanvasItem, ground: Rect2, h: float, vr: Rect2) -> void:
	var a: float = p.at(ground.position).x
	var b: float = p.at(Vector2(ground.end.x, ground.position.y)).x
	if b < vr.position.x or a > vr.end.x:
		return
	var fy: float = p.at(Vector2(0, ground.end.y)).y
	var top := fy - h
	p._block(cv, ground, h, _top_color(), _front_color())
	match look:
		&"goblin": _face_goblin(cv, a, b, top, fy, vr)
		&"skeleton": _face_skeleton(cv, a, b, top, fy, vr)
		&"orc": _face_orc(cv, a, b, top, fy, vr)
		&"troll": _face_troll(cv, a, b, top, fy, vr)
		&"demon": _face_demon(cv, a, b, top, fy, vr)
		&"dragonkin": _face_dragonkin(cv, a, b, top, fy, vr)


func _front_color() -> Color:
	match look:
		&"goblin": return c.wood_dark
		&"skeleton": return c.void.lerp(c.rock, 0.3)
		&"orc": return c.wood_dark
		&"troll": return c.void.lerp(c.rock, 0.35)
		&"demon": return c.basalt
	return c.rock.darkened(0.2)


func _top_color() -> Color:
	match look:
		&"goblin", &"orc": return c.wood
		&"demon": return c.basalt_light
	return c.rock.lightened(0.1)


func _face_goblin(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top, b - a, h), c.void)
	var tones: Array[Color] = [c.wood, c.wood_dark, c.hide, c.wood.lightened(0.14), c.hide_dark]
	var span := _span(a, b, PLANK_STEP, vr)
	for k in range(span.x, span.y):
		var x := a + k * PLANK_STEP
		var w := PLANK_STEP - 1.0 + (3.0 if _h(k, 1) > 0.7 else 0.0)
		var ty := top - 16.0 + _h(k, 2) * 26.0
		if _h(k, 5) > 0.93:
			ty = top + h * 0.35
		var tone: Color = tones[int(_h(k, 3) * tones.size())]
		var tip := ty - 9.0 - _h(k, 4) * 7.0
		_poly(cv, PackedVector2Array([Vector2(x, fy), Vector2(x, ty), Vector2(x + w * 0.35, tip), Vector2(x + w, ty + 3.0), Vector2(x + w, fy)]), tone, 1.0)
		cv.draw_line(Vector2(x + 3.0, ty + 6.0), Vector2(x + 3.0, fy - 2.0), tone.lightened(0.16), 1.5)
	# Rope lashing in two bands, then what they stole: shields, iron plates, skulls on poles.
	for f in [0.3, 0.72]:
		cv.draw_rect(Rect2(maxf(a, vr.position.x - 40.0), top + h * f, minf(b, vr.end.x + 40.0) - maxf(a, vr.position.x - 40.0), 6.0), c.hay.darkened(0.15))
	var shields: Array[Color] = [c.banner, c.hide, c.skin.darkened(0.25), c.rust]
	for k in range(span.x, span.y):
		var x := a + k * PLANK_STEP
		if k % 9 == 4:
			var m := Vector2(x, top + h * 0.5)
			cv.draw_circle(m, 19.0, style.ink)
			cv.draw_circle(m, 17.0, shields[int(_h(k, 6) * shields.size())])
			cv.draw_arc(m, 17.0, 0.0, TAU, 16, c.iron, 3.0)
			cv.draw_circle(m, 5.0, c.iron.lightened(0.2))
		elif k % 9 == 8:
			var r := Rect2(x - 4.0, top + h * 0.42, 34.0, 28.0)
			cv.draw_rect(r, c.rust)
			cv.draw_rect(r, style.ink, false, 1.5)
			cv.draw_circle(r.position + Vector2(5.0, 5.0), 2.0, c.iron.lightened(0.3))
			cv.draw_circle(r.end - Vector2(5.0, 5.0), 2.0, c.iron.lightened(0.3))
		elif k % 17 == 11:
			_skull(cv, Vector2(x, top - 40.0), 8.0)


func _face_skeleton(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top + 18.0, b - a, h - 18.0), c.void)
	var span := _span(a, b, STONE_STEP, vr)
	var lintels: Array[Rect2] = []
	for k in range(span.x, span.y):
		var x := a + k * STONE_STEP + (_h(k, 1) - 0.5) * 10.0
		var w := 34.0 + _h(k, 2) * 18.0
		var sh := h * (0.78 + _h(k, 3) * 0.5)
		var lean := (_h(k, 4) - 0.5) * 14.0
		if k % 4 == 1 or k % 4 == 2:
			sh = h * 1.08
			lean = 0.0
		var tone: Color = c.rock.lerp(c.pale, _h(k, 5) * 0.45).darkened(0.12)
		var apex := Vector2(x + w * 0.55 + lean, fy - sh)
		var pts := PackedVector2Array([Vector2(x, fy), Vector2(x + w, fy), Vector2(x + w - 4.0 + lean, fy - sh + 12.0), apex, Vector2(x + 3.0 + lean, fy - sh + 7.0)])
		_poly(cv, pts, tone, 1.5)
		cv.draw_colored_polygon(PackedVector2Array([pts[0], pts[4], pts[3], Vector2(x + w * 0.3 + lean * 0.8, fy - sh * 0.5), Vector2(x + w * 0.28, fy)]), Color(c.pale, 0.28))
		cv.draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.72, fy), pts[1], pts[2], Vector2(x + w * 0.68 + lean * 0.6, fy - sh * 0.5)]), Color(style.ink, 0.32))
		var mid := Vector2(x + w * 0.5 + lean * 0.5, fy - sh * 0.55)
		if k % 3 == 0:
			for j in 3:
				var y := mid.y + j * 11.0 - 12.0
				var span_w := 9.0 - j * 2.0
				cv.draw_polyline(PackedVector2Array([Vector2(mid.x - span_w, y + 4.0), Vector2(mid.x, y - 3.0), Vector2(mid.x + span_w, y + 4.0)]), Color(c.glow, 0.9 * _pulse(k)), 2.0)
		cv.draw_colored_polygon(_blob(Vector2(x + w * 0.5, fy - 2.0), w * 0.7, 6.0, k, 7), Color(c.moss, 0.75))
		if k % 4 == 1:
			lintels.append(Rect2(x - 6.0, fy - h * 1.08 - 14.0, STONE_STEP + w + 6.0, 16.0))
	for l in lintels:
		p._stone_rect(cv, l, c.pale.darkened(0.1), int(l.position.x))
		cv.draw_rect(Rect2(l.position.x, l.position.y, l.size.x, 4.0), Color(c.pale, 0.3))


func _face_orc(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top, b - a, h), c.void)
	var span := _span(a, b, LOG_STEP, vr)
	for k in range(span.x, span.y):
		var x := a + k * LOG_STEP
		var ty := top - 20.0 + (7.0 if k % 5 == 3 else 0.0)
		var tone: Color = c.wood if k % 2 == 0 else c.wood_dark.lightened(0.06)
		_poly(cv, PackedVector2Array([Vector2(x, fy), Vector2(x, ty + 24.0), Vector2(x + LOG_STEP * 0.5, ty - 14.0), Vector2(x + LOG_STEP, ty + 24.0), Vector2(x + LOG_STEP, fy)]), tone, 1.5)
		cv.draw_line(Vector2(x + 5.0, ty + 26.0), Vector2(x + 5.0, fy - 2.0), tone.lightened(0.18), 2.0)
		cv.draw_line(Vector2(x + LOG_STEP - 5.0, ty + 26.0), Vector2(x + LOG_STEP - 5.0, fy - 2.0), Color(style.ink, 0.3), 2.0)
	var x0 := maxf(a, vr.position.x - 40.0)
	var x1 := minf(b, vr.end.x + 40.0)
	for f in [0.26, 0.7]:
		var y: float = top + h * f
		cv.draw_rect(Rect2(x0, y, x1 - x0, 10.0), c.iron)
		cv.draw_rect(Rect2(x0, y, x1 - x0, 10.0), style.ink, false, 1.0)
		cv.draw_rect(Rect2(x0, y, x1 - x0, 3.0), c.iron.lightened(0.2))
		for k in range(span.x, span.y):
			cv.draw_circle(Vector2(a + k * LOG_STEP + LOG_STEP * 0.5, y + 5.5), 2.2, c.iron.lightened(0.3))
	# Hide stretched between the logs, red with a painted tusk pair.
	for k in range(span.x, span.y):
		if k % 7 != 3:
			continue
		var x := a + k * LOG_STEP - LOG_STEP
		var r := Rect2(x, top + 14.0, LOG_STEP * 3.0, h * 0.5)
		p._textured(cv, p._rect(r), "prop_cloth", c.banner.darkened(0.2), 1.5)
		var m := r.get_center()
		for side in [-1.0, 1.0]:
			_poly(cv, PackedVector2Array([m + Vector2(side * 4.0, -12.0), m + Vector2(side * 15.0, -4.0), m + Vector2(side * 10.0, 12.0), m + Vector2(side * 7.0, 0.0)]), c.bone, 1.0)
	for k in range(span.x, span.y):
		if k % 13 == 6:
			_skull(cv, Vector2(a + k * LOG_STEP + LOG_STEP * 0.5, top - 38.0), 8.0)


func _face_troll(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top, b - a, h), c.void.lerp(c.rock, 0.25))
	var ry := h * 0.27
	for row in [2, 1, 0]:
		var cy: float = fy - ry * (0.9 + row * 0.95)
		var w: float = 112.0 - row * 12.0
		var step: float = w * 0.8
		var off: float = row * 41.0
		var span := _span(a + off, b, step, vr)
		for k in range(span.x, span.y):
			var jitter := _h(k + row * 97, 1)
			var cx: float = a + off + k * step + (jitter - 0.5) * 16.0
			var rx: float = w * (0.5 + jitter * 0.14)
			var tone: Color = c.rock.lerp(c.pale, _h(k + row * 97, 2) * 0.4).lightened(0.08 + 0.04 * row)
			var blob := _blob(Vector2(cx, cy), rx, ry * (0.95 + jitter * 0.2), k + row * 97)
			_poly(cv, blob, tone, 1.5)
			var lit := PackedVector2Array()
			for i in range(5):
				lit.append(blob[(i + 4) % blob.size()].lerp(Vector2(cx, cy), 0.25))
			lit.append(Vector2(cx - rx * 0.1, cy - ry * 0.1))
			cv.draw_colored_polygon(lit, Color(c.pale, 0.22))
			if row == 2:
				var moss := PackedVector2Array()
				for i in range(blob.size()):
					var q := blob[i]
					if q.y < cy - ry * 0.25:
						moss.append(q)
				if moss.size() >= 3:
					cv.draw_colored_polygon(moss, Color(c.moss, 0.85))
				if (k + 5) % 5 == 2:
					var base := Vector2(cx, cy - ry * 0.85)
					_crystal(cv, base + Vector2(-9.0, 4.0), 5.0, 26.0, c.crystal)
					_crystal(cv, base, 7.0, 40.0, c.crystal.lightened(0.1))
					_crystal(cv, base + Vector2(11.0, 3.0), 4.5, 22.0, c.crystal.darkened(0.1))
					cv.draw_circle(base + Vector2(0, -16.0), 20.0, Color(c.glow, 0.1))


func _face_demon(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top, b - a, h), c.void)
	var span := _span(a, b, COLUMN_STEP, vr)
	for k in range(span.x, span.y):
		var x := a + k * COLUMN_STEP
		var ty := top - 8.0 + _h(k, 2) * 22.0
		var tone: Color = c.basalt.lerp(c.basalt_light, _h(k, 3) * 0.3)
		var st := COLUMN_STEP
		cv.draw_rect(Rect2(x, ty, st, fy - ty), tone)
		cv.draw_rect(Rect2(x, ty, 4.0, fy - ty), Color(c.basalt_light, 0.5))
		cv.draw_rect(Rect2(x + st - 5.0, ty, 5.0, fy - ty), Color(style.ink, 0.4))
		_poly(cv, PackedVector2Array([Vector2(x, ty), Vector2(x + 5.0, ty - 7.0), Vector2(x + st - 3.0, ty - 7.0), Vector2(x + st, ty)]), c.basalt_light, 1.0)
		cv.draw_rect(Rect2(x, ty, st, fy - ty), style.ink, false, 1.0)
		if k % 5 == 0:
			_poly(cv, PackedVector2Array([Vector2(x + 3.0, ty - 7.0), Vector2(x + st * 0.5, ty - 38.0 - _h(k, 7) * 12.0), Vector2(x + st - 3.0, ty - 7.0)]), c.basalt, 1.0)
		if _h(k, 4) > 0.45:
			var cx := x + st * 0.5
			var pts := PackedVector2Array()
			var y := ty + 14.0
			var j := 0
			while y < fy - 8.0:
				pts.append(Vector2(cx + (6.0 if j % 2 == 0 else -6.0) * (0.5 + _h(k + j, 8)), y))
				y += 15.0 + _h(k, 9 + j) * 9.0
				j += 1
			if pts.size() >= 2:
				var pu := _pulse(k)
				cv.draw_polyline(pts, Color(c.ember, 0.55 * pu), 5.0)
				cv.draw_polyline(pts, Color(c.glow, 0.95 * pu), 2.0)
	# The lava that seeps at the foot.
	cv.draw_rect(Rect2(maxf(a, vr.position.x - 40.0), fy - 9.0, minf(b, vr.end.x + 40.0) - maxf(a, vr.position.x - 40.0), 9.0), Color(c.ember, 0.55 * _pulse(3)))


func _face_dragonkin(cv: CanvasItem, a: float, b: float, top: float, fy: float, vr: Rect2) -> void:
	var h := fy - top
	cv.draw_rect(Rect2(a, top, b - a, h), c.rock.darkened(0.35))
	var rows := int(h / SCALE_ROW) + 1
	var span_pad := _span(a, b, SCALE_W, vr)
	for r in rows:
		var y := top + 12.0 + r * SCALE_ROW
		var shade := 0.18 * float(r) / float(rows)
		for k in range(span_pad.x - 1, span_pad.y + 1):
			var x := a + k * SCALE_W + (SCALE_W * 0.5 if r % 2 == 1 else 0.0)
			var tone: Color = c.rock.lerp(c.scale, 0.4 + _h(k + r * 31, 1) * 0.4).darkened(shade)
			var s := SCALE_W * 0.5
			var pts := PackedVector2Array([Vector2(x - s, y - 6.0), Vector2(x - s * 0.8, y + 6.0), Vector2(x - s * 0.3, y + 12.0), Vector2(x, y + 14.0),
				Vector2(x + s * 0.3, y + 12.0), Vector2(x + s * 0.8, y + 6.0), Vector2(x + s, y - 6.0)])
			cv.draw_colored_polygon(pts, tone)
			cv.draw_polyline(pts, Color(style.ink, 0.8), 1.2)
			cv.draw_polyline(PackedVector2Array([pts[1], pts[2], pts[3], pts[4]]), Color(c.pale, 0.35), 1.5)
	cv.draw_rect(Rect2(maxf(a, vr.position.x - 40.0), top, minf(b, vr.end.x + 40.0) - maxf(a, vr.position.x - 40.0), 7.0), c.gold.darkened(0.15))
	cv.draw_rect(Rect2(maxf(a, vr.position.x - 40.0), top, minf(b, vr.end.x + 40.0) - maxf(a, vr.position.x - 40.0), 2.5), c.gold.lightened(0.2))
	# Horn merlons along the top, leaning out in turn.
	var hs := _span(a, b, 64.0, vr)
	for k in range(hs.x, hs.y):
		_horn(cv, Vector2(a + k * 64.0 + 12.0, top), 1.0 if k % 2 == 0 else -1.0, 52.0)


## A curved bone horn standing on `base` (screen) leaning to `dir`.
func _horn(cv: CanvasItem, base: Vector2, dir: float, h: float) -> void:
	var pts := PackedVector2Array([base + Vector2(-9.0, 0.0), base + Vector2(9.0, 0.0), base + Vector2(7.0 + dir * 3.0, -h * 0.5),
		base + Vector2(dir * 14.0, -h * 0.85), base + Vector2(dir * 22.0, -h), base + Vector2(dir * 5.0, -h * 0.72), base + Vector2(-6.0 + dir * 1.0, -h * 0.45)])
	_poly(cv, pts, c.bone, 1.5)
	cv.draw_colored_polygon(PackedVector2Array([pts[0], pts[6], pts[5], Vector2(base.x - 2.0, base.y)]), Color(style.ink, 0.22))
	cv.draw_polyline(PackedVector2Array([base + Vector2(-7.0, -h * 0.25), base + Vector2(7.0, -h * 0.25)]), Color(style.ink, 0.35), 1.5)


# --- Towers ---

## A tower of the race's stronghold standing on `foot` (screen), `w` wide and `h` tall (the plain tower's size).
func tower(cv: CanvasItem, foot: Vector2, w: float, h: float, variant: int) -> void:
	match look:
		&"goblin": _tower_goblin(cv, foot, w, h, variant)
		&"skeleton": _tower_skeleton(cv, foot, w, h, variant)
		&"orc": _tower_orc(cv, foot, w, h, variant)
		&"troll": _tower_troll(cv, foot, w, h, variant)
		&"demon": _tower_demon(cv, foot, w, h, variant)
		&"dragonkin": _tower_dragonkin(cv, foot, w, h, variant)


func _tower_goblin(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var deck_y := foot.y - h * 0.58
	for side in [-1.0, 1.0]:
		p._beam(cv, foot + Vector2(side * w * 0.34, 4.0), Vector2(foot.x + side * w * 0.28, deck_y), c.wood_dark, 11.0, "prop_wood_face")
	p._beam(cv, foot + Vector2(-w * 0.32, -h * 0.05), Vector2(foot.x + w * 0.27, deck_y + 2.0), c.wood, 6.0)
	p._beam(cv, foot + Vector2(w * 0.32, -h * 0.05), Vector2(foot.x - w * 0.27, deck_y + 2.0), c.wood, 6.0)
	p._beam(cv, Vector2(foot.x - w * 0.3, foot.y - h * 0.22), Vector2(foot.x + w * 0.3, foot.y - h * 0.22), c.hay.darkened(0.2), 5.0)
	var deck := Rect2(foot.x - w * 0.66, deck_y - 8.0, w * 1.32, 14.0)
	cv.draw_rect(deck, c.wood_light if c.has("wood_light") else c.wood.lightened(0.15))
	cv.draw_rect(deck, style.ink, false, 1.5)
	var hut := Rect2(foot.x - w * 0.56, deck_y - 62.0, w * 1.12, 56.0)
	var n := 6
	for i in n:
		var tone: Color = [c.wood, c.wood_dark, c.hide, c.wood.lightened(0.14), c.hide_dark, c.wood][(i + v) % 6]
		var x := hut.position.x + i * hut.size.x / n
		_poly(cv, PackedVector2Array([Vector2(x, hut.end.y), Vector2(x, hut.position.y + _h(i + v, 1) * 10.0), Vector2(x + hut.size.x / n, hut.position.y + _h(i + v, 2) * 10.0), Vector2(x + hut.size.x / n, hut.end.y)]), tone, 1.0)
	for i in 3:
		var m := Vector2(hut.position.x + hut.size.x * (0.2 + i * 0.3), hut.position.y + 30.0)
		cv.draw_circle(m, 12.0, style.ink)
		cv.draw_circle(m, 10.5, [c.banner, c.rust, c.skin.darkened(0.3)][(i + v) % 3])
		cv.draw_arc(m, 10.5, 0.0, TAU, 12, c.iron, 2.0)
		cv.draw_circle(m, 3.0, c.iron.lightened(0.2))
	var rp := Vector2(foot.x, hut.position.y)
	_poly(cv, PackedVector2Array([Vector2(hut.position.x - 8.0, rp.y + 4.0), Vector2(foot.x - 4.0, rp.y - h * 0.2), Vector2(foot.x + 6.0, rp.y - h * 0.22), Vector2(hut.end.x + 8.0, rp.y + 4.0)]), c.iron, 1.5)
	cv.draw_line(Vector2(foot.x - 22.0, rp.y - 6.0), Vector2(foot.x - 2.0, rp.y - h * 0.17), Color(c.iron.lightened(0.25), 0.6), 2.0)
	_skull(cv, Vector2(foot.x + 1.0, rp.y - h * 0.22 - 12.0), 7.0)


func _tower_skeleton(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var lean := (_h(v, 1) - 0.5) * 16.0
	var tone: Color = c.rock.darkened(0.1)
	var pts := PackedVector2Array([foot + Vector2(-w * 0.5, 2.0), foot + Vector2(w * 0.5, 2.0), foot + Vector2(w * 0.34 + lean, -h * 0.88), foot + Vector2(-w * 0.34 + lean, -h * 0.9)])
	_poly(cv, pts, tone, 2.0)
	cv.draw_colored_polygon(PackedVector2Array([pts[0], pts[3], pts[3] + Vector2(w * 0.3, 0), pts[0] + Vector2(w * 0.28, 0)]), Color(c.pale, 0.3))
	cv.draw_colored_polygon(PackedVector2Array([pts[1], pts[2], pts[2] - Vector2(w * 0.28, 0), pts[1] - Vector2(w * 0.28, 0)]), Color(style.ink, 0.34))
	for j in 3:
		var y := foot.y - h * (0.22 + j * 0.2)
		var cx := foot.x + lean * (0.22 + j * 0.2)
		var sw := 11.0 - j * 2.0
		cv.draw_polyline(PackedVector2Array([Vector2(cx - sw, y + 6.0), Vector2(cx, y - 5.0), Vector2(cx + sw, y + 6.0)]), Color(c.glow, 0.9 * _pulse(v + j)), 3.0)
	var cap := Rect2(foot.x + lean - w * 0.46, foot.y - h * 0.9 - 14.0, w * 0.92, 18.0)
	p._stone_rect(cv, cap, c.pale.darkened(0.12), v)
	# A bone ring holding a teal flame.
	var top := Vector2(foot.x + lean, cap.position.y)
	cv.draw_arc(top + Vector2(0, -6.0), 15.0, PI, TAU, 10, c.bone, 5.0)
	p._flame(cv, top + Vector2(0, -2.0), 30.0, c.glow, v * 5)
	cv.draw_circle(top + Vector2(0, -22.0), 30.0, Color(c.glow, 0.1))
	p.view.note_light(cv, foot + Vector2(0, 40.0), 130.0, c.glow)


func _tower_orc(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var body := Rect2(foot.x - w * 0.5, foot.y - h * 0.9, w, h * 0.9)
	cv.draw_rect(body, c.void)
	var n := 5
	var lw := w / n
	for i in n:
		var x := body.position.x + i * lw
		var ty := body.position.y - 6.0 - (16.0 if i % 2 == 1 else 0.0)
		var tone: Color = c.wood if i % 2 == 0 else c.wood_dark.lightened(0.06)
		_poly(cv, PackedVector2Array([Vector2(x, foot.y), Vector2(x, ty + 22.0), Vector2(x + lw * 0.5, ty - 16.0), Vector2(x + lw, ty + 22.0), Vector2(x + lw, foot.y)]), tone, 1.5)
		cv.draw_line(Vector2(x + 4.0, ty + 24.0), Vector2(x + 4.0, foot.y - 3.0), tone.lightened(0.18), 2.0)
	for f in [0.3, 0.62]:
		var r := Rect2(body.position.x - 3.0, foot.y - h * f, w + 6.0, 11.0)
		cv.draw_rect(r, c.iron)
		cv.draw_rect(r, style.ink, false, 1.0)
		cv.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), c.iron.lightened(0.2))
	# A red hide with a tusk pair, and a fire pot on the middle log.
	var hide := Rect2(foot.x - w * 0.3, foot.y - h * 0.5, w * 0.6, h * 0.2)
	p._textured(cv, p._rect(hide), "prop_cloth", c.banner.darkened(0.2), 1.5)
	for side in [-1.0, 1.0]:
		_poly(cv, PackedVector2Array([hide.get_center() + Vector2(side * 3.0, -8.0), hide.get_center() + Vector2(side * 12.0, -3.0), hide.get_center() + Vector2(side * 8.0, 9.0)]), c.bone, 1.0)
	var pot := Vector2(foot.x, body.position.y - 30.0)
	cv.draw_colored_polygon(PackedVector2Array([pot + Vector2(-12.0, 0), pot + Vector2(12.0, 0), pot + Vector2(8.0, 14.0), pot + Vector2(-8.0, 14.0)]), c.iron.darkened(0.2))
	p._flame(cv, pot + Vector2(0, 2.0), 20.0, c.ember, v)
	p.view.note_light(cv, foot + Vector2(0, 40.0), 120.0, c.ember)


func _tower_troll(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var sizes := [0.62, 0.5, 0.38, 0.26]
	var y := foot.y + 2.0
	for i in sizes.size():
		var rx: float = w * sizes[i] * 1.0
		var ry: float = h * 0.17 * (1.0 - i * 0.1)
		var cx := foot.x + (_h(v + i, 1) - 0.5) * 14.0
		var cy := y - ry * 0.8
		var blob := _blob(Vector2(cx, cy), rx, ry, v * 7 + i)
		_poly(cv, blob, c.rock.lerp(c.pale, _h(v + i, 2) * 0.4).lightened(0.03 * i), 1.5)
		var lit := PackedVector2Array()
		for q in range(5):
			lit.append(blob[(q + 4) % blob.size()].lerp(Vector2(cx, cy), 0.25))
		lit.append(Vector2(cx - rx * 0.1, cy - ry * 0.1))
		cv.draw_colored_polygon(lit, Color(c.pale, 0.24))
		if i >= 2:
			var moss := PackedVector2Array()
			for q in range(blob.size()):
				if blob[q].y < cy - ry * 0.2:
					moss.append(blob[q])
			if moss.size() >= 3:
				cv.draw_colored_polygon(moss, Color(c.moss, 0.85))
		y = cy - ry * 0.75
	_crystal(cv, Vector2(foot.x - 10.0, y + 6.0), 6.0, 34.0, c.crystal)
	_crystal(cv, Vector2(foot.x + 2.0, y + 4.0), 8.0, 54.0, c.crystal.lightened(0.1))
	_crystal(cv, Vector2(foot.x + 14.0, y + 7.0), 5.0, 28.0, c.crystal.darkened(0.1))
	cv.draw_circle(Vector2(foot.x, y - 20.0), 34.0, Color(c.glow, 0.09))
	p.view.note_light(cv, foot + Vector2(0, 40.0), 130.0, c.glow)


func _tower_demon(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var tone: Color = c.basalt.lerp(c.basalt_light, 0.12)
	var l := foot.x - w * 0.5
	var r := foot.x + w * 0.5
	var body := PackedVector2Array([Vector2(l, foot.y + 2.0), Vector2(r, foot.y + 2.0), Vector2(r - w * 0.1, foot.y - h * 0.62), Vector2(foot.x + w * 0.28, foot.y - h * 0.66),
		Vector2(foot.x + w * 0.2, foot.y - h * 1.0), Vector2(foot.x + w * 0.04, foot.y - h * 0.72), Vector2(foot.x - w * 0.04, foot.y - h * 0.72), Vector2(foot.x - w * 0.2, foot.y - h * 1.04),
		Vector2(foot.x - w * 0.28, foot.y - h * 0.66), Vector2(l + w * 0.1, foot.y - h * 0.62)])
	_poly(cv, body, tone, 2.0)
	cv.draw_colored_polygon(PackedVector2Array([body[0], body[9], body[8], Vector2(foot.x - w * 0.2, foot.y - h * 0.3), Vector2(l + w * 0.2, foot.y)]), Color(c.basalt_light, 0.5))
	cv.draw_colored_polygon(PackedVector2Array([body[1], body[2], body[3], Vector2(foot.x + w * 0.12, foot.y - h * 0.3), Vector2(r - w * 0.2, foot.y)]), Color(style.ink, 0.4))
	var pu := _pulse(v)
	var crack := PackedVector2Array([Vector2(foot.x - 6.0, foot.y - 4.0), Vector2(foot.x + 7.0, foot.y - h * 0.18), Vector2(foot.x - 4.0, foot.y - h * 0.32), Vector2(foot.x + 6.0, foot.y - h * 0.46)])
	cv.draw_polyline(crack, Color(c.ember, 0.55 * pu), 6.0)
	cv.draw_polyline(crack, Color(c.glow, 0.95 * pu), 2.5)
	var win := Rect2(foot.x - 6.0, foot.y - h * 0.6, 12.0, 30.0)
	_poly(cv, p._rect(win), c.ember, 1.0)
	cv.draw_rect(Rect2(win.position.x + 3.0, win.position.y + 6.0, 6.0, 18.0), c.glow)
	cv.draw_circle(win.get_center(), 24.0, Color(c.ember, 0.13 * pu))
	p.view.note_light(cv, foot + Vector2(0, 40.0), 120.0, c.ember)


func _tower_dragonkin(cv: CanvasItem, foot: Vector2, w: float, h: float, v: int) -> void:
	var body := Rect2(foot.x - w * 0.46, foot.y - h * 0.86, w * 0.92, h * 0.86)
	cv.draw_rect(body, c.rock.darkened(0.3))
	var rows := int(body.size.y / SCALE_ROW) + 1
	for r in rows:
		var y := body.position.y + 6.0 + r * SCALE_ROW
		var shade := 0.18 * float(r) / float(rows)
		var cols := int(body.size.x / SCALE_W) + 1
		for k in cols:
			var x := body.position.x + k * SCALE_W + (SCALE_W * 0.5 if r % 2 == 1 else 0.0)
			if x - SCALE_W * 0.5 < body.position.x - 1.0 or x + SCALE_W * 0.5 > body.end.x + 1.0:
				continue
			var s := SCALE_W * 0.5
			var pts := PackedVector2Array([Vector2(x - s, y - 6.0), Vector2(x - s * 0.8, y + 6.0), Vector2(x, y + 14.0), Vector2(x + s * 0.8, y + 6.0), Vector2(x + s, y - 6.0)])
			cv.draw_colored_polygon(pts, c.rock.lerp(c.scale, 0.4 + _h(k + r * 31, v) * 0.4).darkened(shade))
			cv.draw_polyline(pts, Color(style.ink, 0.8), 1.2)
	cv.draw_rect(body, style.ink, false, 1.5)
	var ring := Rect2(body.position.x - 8.0, body.position.y - 8.0, body.size.x + 16.0, 12.0)
	cv.draw_rect(ring, c.gold.darkened(0.15))
	cv.draw_rect(ring, style.ink, false, 1.5)
	# The eye: a slit that glows.
	var eye := Vector2(foot.x, body.position.y + body.size.y * 0.42)
	_poly(cv, PackedVector2Array([eye + Vector2(-12.0, 0), eye + Vector2(0, -8.0), eye + Vector2(12.0, 0), eye + Vector2(0, 8.0)]), c.glow, 1.5)
	cv.draw_rect(Rect2(eye.x - 2.0, eye.y - 7.0, 4.0, 14.0), style.ink)
	cv.draw_circle(eye, 24.0, Color(c.glow, 0.1))
	_horn(cv, Vector2(body.position.x + 4.0, ring.position.y + 2.0), -1.0, 70.0)
	_horn(cv, Vector2(body.end.x - 4.0, ring.position.y + 2.0), 1.0, 70.0)


# --- The gate ---

## The frame around the passage (screen): `foot` its middle, `half` its half width, `rise` the arch's height.
func frame(cv: CanvasItem, foot: Vector2, half: float, rise: float) -> void:
	var t := 24.0
	var lx := foot.x - half - t
	var rx := foot.x + half
	var beam := Rect2(lx - 8.0, foot.y - rise - 20.0, (half + t) * 2.0 + 16.0, 30.0)
	match look:
		&"goblin":
			for side in [-1.0, 1.0]:
				var x := rx if side > 0.0 else lx
				for i in 2:
					_poly(cv, PackedVector2Array([Vector2(x + i * 12.0, foot.y), Vector2(x + i * 12.0, foot.y - rise - 6.0 - i * 8.0), Vector2(x + i * 12.0 + 6.0, foot.y - rise - 20.0 - i * 8.0), Vector2(x + i * 12.0 + 12.0, foot.y - rise - 6.0 - i * 8.0), Vector2(x + i * 12.0 + 12.0, foot.y)]), [c.wood, c.wood_dark][i], 1.5)
			_poly(cv, p._rect(beam), c.wood_dark, 1.5)
			cv.draw_rect(Rect2(beam.position.x, beam.position.y + 4.0, beam.size.x, 5.0), c.hay.darkened(0.2))
			_skull(cv, Vector2(foot.x, beam.position.y - 18.0), 11.0)
			for i in 4:
				var sx := foot.x + (i - 1.5) * 52.0
				cv.draw_circle(Vector2(sx, beam.position.y + 14.0), 8.0, [c.banner, c.rust][i % 2])
				cv.draw_arc(Vector2(sx, beam.position.y + 14.0), 8.0, 0.0, TAU, 10, c.iron, 2.0)
		&"skeleton":
			for side in [-1.0, 1.0]:
				var x := (rx + 2.0) if side > 0.0 else (lx - 6.0)
				var tl := _quad(x, foot.y - rise - 30.0, x + t + 8.0, foot.y)
				tl[0].x += side * 4.0
				_poly(cv, tl, c.rock.darkened(0.08), 2.0)
				cv.draw_rect(Rect2(x, foot.y - rise - 30.0, 8.0, rise + 30.0), Color(c.pale, 0.28))
				cv.draw_polyline(PackedVector2Array([Vector2(x + 14.0, foot.y - rise * 0.6), Vector2(x + 20.0, foot.y - rise * 0.6 - 10.0), Vector2(x + 26.0, foot.y - rise * 0.6)]), Color(c.glow, 0.9 * _pulse(3)), 2.5)
			p._stone_rect(cv, beam, c.pale.darkened(0.1), 3)
			_skull(cv, Vector2(foot.x, beam.position.y - 6.0), 12.0)
		&"orc":
			for side in [-1.0, 1.0]:
				var x := rx if side > 0.0 else lx
				for i in 2:
					var lx2 := x + i * 12.0
					_poly(cv, PackedVector2Array([Vector2(lx2, foot.y), Vector2(lx2, foot.y - rise - 8.0), Vector2(lx2 + 6.0, foot.y - rise - 34.0), Vector2(lx2 + 12.0, foot.y - rise - 8.0), Vector2(lx2 + 12.0, foot.y)]), [c.wood, c.wood_dark][i], 1.5)
			_poly(cv, p._rect(beam), c.wood_dark, 1.5)
			cv.draw_rect(Rect2(beam.position.x, beam.position.y + 3.0, beam.size.x, 7.0), c.iron)
			cv.draw_rect(Rect2(beam.position.x, beam.position.y + 20.0, beam.size.x, 7.0), c.iron)
			for side in [-1.0, 1.0]:
				_poly(cv, PackedVector2Array([Vector2(foot.x + side * 26.0, beam.position.y - 2.0), Vector2(foot.x + side * 34.0, beam.position.y - 30.0), Vector2(foot.x + side * 70.0, beam.position.y - 62.0), Vector2(foot.x + side * 46.0, beam.position.y - 26.0), Vector2(foot.x + side * 44.0, beam.position.y - 2.0)]), c.bone, 1.5)
		&"troll":
			for side in [-1.0, 1.0]:
				for i in 3:
					var x := (rx + 14.0) if side > 0.0 else (lx + 10.0)
					var cy := foot.y - 18.0 - i * 44.0
					var blob := _blob(Vector2(x + side * (3.0 - i * 3.0), cy), 30.0 - i * 3.0, 24.0, i + int(side) * 5 + 40)
					_poly(cv, blob, c.rock.lerp(c.pale, 0.12 * i), 1.5)
					cv.draw_colored_polygon(PackedVector2Array([blob[5], blob[6], blob[7], blob[8], blob[0]]), Color(c.pale, 0.22))
			var slab := Rect2(lx - 14.0, foot.y - rise - 26.0, (half + t) * 2.0 + 28.0, 32.0)
			p._stone_rect(cv, slab, c.rock.lerp(c.pale, 0.25), 7)
			cv.draw_rect(Rect2(slab.position.x, slab.position.y, slab.size.x, 6.0), Color(c.moss, 0.9))
			_crystal(cv, Vector2(foot.x + 40.0, slab.position.y + 2.0), 5.0, 30.0, c.crystal)
			_crystal(cv, Vector2(foot.x + 52.0, slab.position.y + 3.0), 4.0, 20.0, c.crystal.darkened(0.1))
		&"demon":
			for side in [-1.0, 1.0]:
				var x := (rx + 2.0) if side > 0.0 else (lx - 2.0)
				_poly(cv, _quad(x, foot.y - rise - 24.0, x + t + 4.0, foot.y), c.basalt, 2.0)
				cv.draw_rect(Rect2(x, foot.y - rise - 24.0, 4.0, rise + 24.0), Color(c.basalt_light, 0.55))
				var cr := PackedVector2Array([Vector2(x + 12.0, foot.y - 8.0), Vector2(x + 16.0, foot.y - rise * 0.3), Vector2(x + 10.0, foot.y - rise * 0.55), Vector2(x + 15.0, foot.y - rise * 0.9)])
				cv.draw_polyline(cr, Color(c.ember, 0.55 * _pulse(7)), 5.0)
				cv.draw_polyline(cr, Color(c.glow, 0.95 * _pulse(7)), 2.0)
				_poly(cv, PackedVector2Array([Vector2(x - 2.0, foot.y - rise - 24.0), Vector2(x + side * 2.0 + 14.0, foot.y - rise - 70.0), Vector2(x + t + 6.0, foot.y - rise - 24.0)]), c.basalt, 1.5)
			_poly(cv, p._rect(beam), c.basalt, 2.0)
			cv.draw_rect(Rect2(beam.position.x, beam.position.y + 24.0, beam.size.x, 4.0), Color(c.ember, 0.8 * _pulse(5)))
			_poly(cv, PackedVector2Array([Vector2(foot.x - 16.0, beam.position.y), Vector2(foot.x, beam.position.y - 40.0), Vector2(foot.x + 16.0, beam.position.y)]), c.basalt, 1.5)
		&"dragonkin":
			for side in [-1.0, 1.0]:
				var x := (rx + 2.0) if side > 0.0 else (lx - 2.0)
				var col := Rect2(x, foot.y - rise - 24.0, t + 4.0, rise + 24.0)
				cv.draw_rect(col, c.rock.darkened(0.25))
				var rows := int(col.size.y / SCALE_ROW)
				for r in rows:
					var y := col.position.y + 6.0 + r * SCALE_ROW
					for k in 2:
						var sx := col.position.x + 7.0 + k * 14.0 + (7.0 if r % 2 == 1 else 0.0)
						if sx + 7.0 > col.end.x + 2.0:
							continue
						var pts := PackedVector2Array([Vector2(sx - 7.0, y - 5.0), Vector2(sx - 5.0, y + 6.0), Vector2(sx, y + 12.0), Vector2(sx + 5.0, y + 6.0), Vector2(sx + 7.0, y - 5.0)])
						cv.draw_colored_polygon(pts, c.rock.lerp(c.scale, 0.55).darkened(0.1 * float(r) / rows))
						cv.draw_polyline(pts, Color(style.ink, 0.8), 1.0)
				cv.draw_rect(col, style.ink, false, 1.5)
			_poly(cv, p._rect(beam), c.rock.darkened(0.15), 2.0)
			cv.draw_rect(Rect2(beam.position.x, beam.position.y, beam.size.x, 7.0), c.gold.darkened(0.1))
			_horn(cv, Vector2(foot.x - 22.0, beam.position.y + 1.0), -1.0, 60.0)
			_horn(cv, Vector2(foot.x + 22.0, beam.position.y + 1.0), 1.0, 60.0)


## The leaf of the gate in `rect` (screen) at `strength` (percent): whole above BROKEN_BELOW, breached below, hanging
## at a third at zero.
func leaf(cv: CanvasItem, rect: Rect2, strength: float) -> void:
	var r := rect
	if strength <= 0.0:
		r.size.y *= FALLEN_SHARE
	match look:
		&"goblin": _leaf_goblin(cv, r)
		&"skeleton": _leaf_skeleton(cv, r)
		&"orc": _leaf_orc(cv, r)
		&"troll": _leaf_troll(cv, r)
		&"demon": _leaf_demon(cv, r)
		&"dragonkin": _leaf_dragonkin(cv, r)
	if strength > 0.0 and strength < BROKEN_BELOW:
		var worn := 1.0 - strength / BROKEN_BELOW
		var n := 2 + int(worn * 3.0)
		for k in n:
			var x := r.position.x + r.size.x * (0.14 + k * 0.72 / maxf(n - 1, 1))
			var wd := 10.0 + worn * 20.0 + _h(k, 4) * 8.0
			var ht := r.size.y * (0.25 + worn * 0.3 + _h(k, 5) * 0.12)
			cv.draw_colored_polygon(PackedVector2Array([Vector2(x - wd, r.end.y), Vector2(x - wd * 0.3, r.end.y - ht), Vector2(x + wd * 0.2, r.end.y - ht * 0.7), Vector2(x + wd, r.end.y)]), c.void)
	cv.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), style.ink, 3.0)
	cv.draw_rect(r, style.ink, false, 1.5)


func _leaf_goblin(cv: CanvasItem, r: Rect2) -> void:
	cv.draw_rect(r, c.void)
	var x := r.position.x
	var i := 0
	while x < r.end.x:
		var w := 11.0 + _h(i, 1) * 9.0
		var tone: Color = [c.wood, c.wood_dark, c.hide, c.wood.lightened(0.14)][int(_h(i, 2) * 4.0)]
		cv.draw_rect(Rect2(x, r.position.y + _h(i, 3) * 8.0, minf(w, r.end.x - x), r.size.y), tone)
		cv.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), style.ink, 1.0)
		x += w
		i += 1
	cv.draw_line(r.position + Vector2(0, 6.0), r.end - Vector2(0, 6.0), c.wood_dark, 7.0)
	cv.draw_line(Vector2(r.end.x, r.position.y + 6.0), Vector2(r.position.x, r.end.y - 6.0), c.wood_dark, 7.0)
	for k in 2:
		var pl := Rect2(r.position.x + r.size.x * (0.1 + 0.52 * k), r.position.y + r.size.y * (0.18 + 0.4 * k), 30.0, 26.0)
		cv.draw_rect(pl, c.rust)
		cv.draw_rect(pl, style.ink, false, 1.5)
		cv.draw_circle(pl.position + Vector2(5.0, 5.0), 2.0, c.iron.lightened(0.3))
		cv.draw_circle(pl.end - Vector2(5.0, 5.0), 2.0, c.iron.lightened(0.3))


func _leaf_skeleton(cv: CanvasItem, r: Rect2) -> void:
	cv.draw_rect(r, c.void)
	cv.draw_rect(r, Color(c.glow, 0.12 * _pulse(2)))
	var x := r.position.x + 9.0
	var i := 0
	while x < r.end.x - 4.0:
		cv.draw_rect(Rect2(x - 4.0, r.position.y + 4.0, 8.0, r.size.y - 4.0), c.bone.darkened(0.08))
		cv.draw_rect(Rect2(x - 4.0, r.position.y + 4.0, 3.0, r.size.y - 4.0), Color(Color.WHITE, 0.25))
		for s in [-3.5, 3.5]:
			cv.draw_circle(Vector2(x + s, r.position.y + 7.0), 5.5, c.bone)
			cv.draw_arc(Vector2(x + s, r.position.y + 7.0), 5.5, 0.0, TAU, 8, style.ink, 1.0)
		x += 17.0
		i += 1
	for f in [0.38, 0.72]:
		var y: float = r.position.y + r.size.y * f
		cv.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), style.ink, 7.0)
		var vx := r.position.x + 6.0
		while vx < r.end.x:
			cv.draw_circle(Vector2(vx, y), 5.0, c.bone.darkened(0.15))
			cv.draw_arc(Vector2(vx, y), 5.0, 0.0, TAU, 8, style.ink, 1.0)
			vx += 12.0


func _leaf_orc(cv: CanvasItem, r: Rect2) -> void:
	cv.draw_rect(r, c.wood)
	var x := r.position.x + 12.0
	while x < r.end.x:
		cv.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), c.wood_dark, 2.5)
		x += 12.0
	for f in [0.14, 0.5, 0.84]:
		var y: float = r.position.y + r.size.y * f
		cv.draw_rect(Rect2(r.position.x, y - 6.0, r.size.x, 13.0), c.iron)
		cv.draw_rect(Rect2(r.position.x, y - 6.0, r.size.x, 13.0), style.ink, false, 1.0)
		cv.draw_rect(Rect2(r.position.x, y - 6.0, r.size.x, 3.0), c.iron.lightened(0.2))
		var sx := r.position.x + 9.0
		while sx < r.end.x:
			_poly(cv, PackedVector2Array([Vector2(sx - 4.0, y + 4.0), Vector2(sx, y - 6.0), Vector2(sx + 4.0, y + 4.0)]), c.iron.lightened(0.28), 0.8)
			sx += 20.0
	var m := r.get_center() + Vector2(0, -6.0)
	for side in [-1.0, 1.0]:
		_poly(cv, PackedVector2Array([m + Vector2(side * 5.0, -15.0), m + Vector2(side * 22.0, -4.0), m + Vector2(side * 15.0, 16.0), m + Vector2(side * 9.0, 0.0)]), c.bone, 1.2)


func _leaf_troll(cv: CanvasItem, r: Rect2) -> void:
	var slab := PackedVector2Array([r.position + Vector2(8.0, 0), Vector2(r.end.x - 4.0, r.position.y + 6.0), r.end + Vector2(0, 0), Vector2(r.position.x, r.end.y), r.position + Vector2(0, 14.0)])
	cv.draw_rect(r, c.void)
	cv.draw_colored_polygon(slab, c.rock.lerp(c.pale, 0.2))
	for k in 5:
		var y := r.position.y + r.size.y * (0.16 + k * 0.18)
		cv.draw_line(Vector2(r.position.x + 3.0, y), Vector2(r.end.x - 3.0, y + (k % 2) * 4.0 - 2.0), Color(style.ink, 0.35), 2.0)
	cv.draw_colored_polygon(PackedVector2Array([slab[0], slab[1], slab[1] + Vector2(-20.0, 20.0), slab[0] + Vector2(10.0, 30.0)]), Color(c.moss, 0.85))
	# A rune in crystal light across the slab.
	var m := r.get_center() + Vector2(-r.size.x * 0.22, r.size.y * 0.1)
	cv.draw_polyline(PackedVector2Array([m + Vector2(-10.0, 12.0), m + Vector2(0, -12.0), m + Vector2(10.0, 12.0), m + Vector2(-12.0, -2.0), m + Vector2(12.0, -2.0)]), Color(c.glow, 0.85), 2.5)
	cv.draw_polyline(slab + PackedVector2Array([slab[0]]), style.ink, 2.0)


func _leaf_demon(cv: CanvasItem, r: Rect2) -> void:
	var pu := _pulse(4)
	cv.draw_rect(r, c.void.lerp(c.ember, 0.3 * pu))
	cv.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.45, r.size.x, r.size.y * 0.55), Color(c.ember, 0.55 * pu))
	cv.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.72, r.size.x, r.size.y * 0.28), Color(c.glow, 0.6 * pu))
	var x := r.position.x + 12.0
	while x < r.end.x - 4.0:
		cv.draw_rect(Rect2(x - 5.0, r.position.y + 10.0, 10.0, r.size.y - 10.0), c.basalt)
		cv.draw_rect(Rect2(x - 5.0, r.position.y + 10.0, 3.0, r.size.y - 10.0), Color(c.basalt_light, 0.6))
		_poly(cv, PackedVector2Array([Vector2(x - 6.0, r.position.y + 12.0), Vector2(x, r.position.y - 8.0), Vector2(x + 6.0, r.position.y + 12.0)]), c.basalt_light.darkened(0.2), 1.0)
		x += 22.0
	for f in [0.3, 0.64]:
		cv.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * f, r.size.x, 8.0), c.basalt)
		cv.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * f, r.size.x, 2.0), Color(c.basalt_light, 0.6))
	p.view.note_light(cv, Vector2(r.get_center().x, r.end.y + 30.0), 120.0, c.ember)


func _leaf_dragonkin(cv: CanvasItem, r: Rect2) -> void:
	cv.draw_rect(r, c.rock.darkened(0.3))
	var rows := int(r.size.y / SCALE_ROW) + 1
	for row in rows:
		var y := r.position.y + 5.0 + row * SCALE_ROW
		var x := r.position.x + (SCALE_W * 0.5 if row % 2 == 1 else 0.0)
		while x < r.end.x:
			var s := SCALE_W * 0.5
			var pts := PackedVector2Array([Vector2(x - s, y - 6.0), Vector2(x - s * 0.8, y + 6.0), Vector2(x, y + 14.0), Vector2(x + s * 0.8, y + 6.0), Vector2(x + s, y - 6.0)])
			var tone: Color = c.gold.darkened(0.25).lerp(c.scale, 0.45 + _h(row * 9 + int(x / SCALE_W), 1) * 0.25)
			cv.draw_colored_polygon(pts, tone)
			cv.draw_polyline(pts, Color(style.ink, 0.8), 1.0)
			x += SCALE_W
	var m := r.get_center()
	cv.draw_arc(m, 22.0, 0.0, TAU, 18, c.gold.darkened(0.1), 6.0)
	cv.draw_arc(m, 22.0, 0.0, TAU, 18, style.ink, 1.0)
	for side in [-1.0, 1.0]:
		_horn(cv, m + Vector2(side * 22.0, 4.0), side, 26.0)
