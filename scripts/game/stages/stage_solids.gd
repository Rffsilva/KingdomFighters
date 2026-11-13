class_name StageSolids
extends RefCounted
## The depth kit of the Skill stages (Skill depth pass D1, 2026-11-13; Ricardo: "This is a 3 d game please make
## skills all 3d or at least 3d emulating"). A small set of solid primitives that make an effect piece look like
## an object in the room: a lit side, a shaded side, thickness and a shadow along the one light.
## SkillStage extends this, so every stage calls these by name. View only: nothing here touches the sim.
##
## The one light: `ArtStyle.shadow_dir` (shadows fall to the right and a little toward the camera) with the light
## itself upper left (`light_dir`); `lit_side` and `shade_side` set how far a base colour is pushed toward bone
## (lit) and ink (shaded). A solid is 3 to 6 flat polygons plus ink: no shaders, no gradients per pixel.
## Every drawing function takes a base colour and an alpha `al`, and says which space it belongs to:
## FLOOR (laid on the ground, squashed by Y_SCALE), STANDING (a foot on the floor) or AIR (a height over it).
## The `*_faces` builders are static and return {faces: [[pts, color], ...], outlines: [pts, ...]} (a face
## with two points is a line), so a test can count them; the `solid_*` / floor functions paint them.

const ArenaView := preload("res://scripts/game/arena_view.gd")

## Light: how far above the horizon the light sits (added to the up part of the light vector).
const SOLID_LIGHT_LIFT := 0.6
## How far a base colour moves toward bone for a lit face (times ArtStyle.lit_side) and toward ink for a shaded
## face (times ArtStyle.shade_side): the style's numbers are small, a face needs a visible step.
const SOLID_LIT_GAIN := 2.4
const SOLID_SHADE_GAIN := 1.7
## Ink outline width and its opacity (of the piece's own alpha).
const SOLID_INK_W := 2.5
const SOLID_INK_ALPHA := 0.85
## Most flat polygons one solid is made of (outlines and lines come on top).
const SOLID_MAX_FACES := 6
## A ball: how far into the ball the shaded crescent's inner edge reaches, the lit rim's inner edge, the size of
## the highlight and how far toward the light it sits, and the polygon sides.
const BALL_TERMINATOR := 0.45
const BALL_RIM_INNER := 0.86
const BALL_RIM_ALPHA := 0.4
const BALL_SHINE := 0.2
const BALL_SHINE_AT := 0.42
const BALL_SIDES := 14
## A pillar's cap flattening (over its half width), the lit and shaded bands (across -1 to 1) and the foot band.
const PILLAR_CAP := 0.4
const PILLAR_LIT_TO := -0.4
const PILLAR_SHADE_FROM := 0.3
const PILLAR_FOOT := 4.0
const PILLAR_FOOT_ALPHA := 0.35
## A cone's base flattening, where its ridge stands across the base (-1 to 1, right of the middle so the lit face
## is the bigger one) and the ridge line's alpha.
const CONE_FLAT := 0.4
const CONE_RIDGE := 0.2
const CONE_RIDGE_ALPHA := 0.55
## A blade's ridge line alpha.
const BLADE_RIDGE_ALPHA := 0.6
## A rock: sides, how far its ring is irregular, where the hub sits toward the light (share of r) and the
## cut-offs of the lit and shaded facets (dot with the light).
const ROCK_N := 6
const ROCK_FLAT := 0.82
const ROCK_HUB := 0.22
const ROCK_LIT_AT := 0.3
const ROCK_SHADE_AT := -0.25
## A disc (coin): the least squash an edge-on disc keeps, its edge thickness (share of r), the hub's size and alpha.
const DISC_MIN_SQUASH := 0.12
const DISC_EDGE := 0.16
const DISC_HUB := 0.55
const DISC_HUB_ALPHA := 0.5
## A floor ring: share of the band width the far half and the near half draw at, the far half's opacity, the inner
## shade and the lit edge (share of width and alpha), where the lit edge starts on the near half (radians).
const RING_FAR_WIDTH := 0.6
const RING_NEAR_WIDTH := 1.3
const RING_FAR_DIM := 0.6
const RING_INNER_SHADE := 0.5
const RING_LIT_WIDTH := 0.35
const RING_LIT_FROM := 0.55
const RING_INK_EXTRA := 2.0
const RING_SIDES_PER_PX := 0.125
const RING_PART_BOTH := 0
const RING_PART_FAR := 1
const RING_PART_NEAR := 2
## A shell (dome or bubble): the see-through fill's alpha, the shaded base crescent's alpha, the rim light and
## the highlight alphas.
const SHELL_FILL := 0.2
const SHELL_BASE_ALPHA := 0.3
const SHELL_RIM_ALPHA := 0.5
const SHELL_SHINE_ALPHA := 0.6
const SHELL_OUTLINE_ALPHA := 0.85
## A pit: the hole's size inside the rim (share), how dark the hole is (toward ink), the near lip's alpha.
const PIT_HOLE := 0.78
const PIT_DARK := 0.7
const PIT_LIP_ALPHA := 0.45
## A crack: the ink beyond its width, the dark inside, the lip's width and alphas, and how far the walls show
## (share of the depth).
const CRACK_INK_EXTRA := 2.0
const CRACK_DARK := 0.75
const CRACK_LIP_W := 1.5
const CRACK_LIP_ALPHA := 0.7
const CRACK_WALL := 0.5
## A plate (a raised seal): the top face's share of lit tone.
const PLATE_TOP_LIT := 0.6
## A box: the top face's share of lit tone, and the darkening of a face by how far it turns from the light.
const BOX_TOP_LIT := 0.6
## A thick silhouette: the shaded half of its top face starts this share of its radius toward the shade.
const THICK_SPLIT := 0.12
const THICK_BIG := 4000.0
## A silhouette whose area is at least this share of its hull's is treated as convex (one side face); a hollow one
## gets at most THICK_MAX_QUADS side quads. `inked_thick`: depth as a share of the piece's size, and its bounds.
const THICK_CONVEX := 0.82
const THICK_MAX_QUADS := 6
const THICK_DEPTH_SHARE := 0.16
const THICK_DEPTH_MIN := 2.0
const THICK_DEPTH_MAX := 8.0
## A cast shadow: its alpha at the foot (of the style's shadow_alpha), how far it reaches per px of height, the
## foot's flattening, its tip's narrowing, how much softer (wider) the outer layer is and how much that grows
## with height (per px, capped), the outer layer's share of alpha.
const CAST_ALPHA := 0.55
const CAST_REACH := 1.0
const CAST_FLAT := 0.34
const CAST_TIP := 0.7
const CAST_SOFT := 1.2
const CAST_SOFT_PER_PX := 0.003
const CAST_SOFT_MAX := 0.45
const CAST_OUTER_SHARE := 0.45
const CAST_SIDES := 14
## A drop shadow under an air thing: its size shrinks by 1 / (1 + height * DROP_SHRINK), its alpha by
## 1 / (1 + height * DROP_FADE), and it slides along the light by DROP_SLIDE per px of height.
const DROP_SHRINK := 0.006
const DROP_FADE := 0.008
const DROP_SLIDE := 0.35
const DROP_FLAT := 0.34
const DROP_SOFT := 1.3
const DROP_OUTER_SHARE := 0.5
## Depth along the screen's y: the most a piece's size changes (share), the most it dims (share), over this many
## px either side of the reference y.
const DEPTH_SCALE_MAX := 0.12
const DEPTH_DIM_MAX := 0.12
const DEPTH_SPAN := 240.0
## A lathe (a body of revolution: a bell, a vase, a bulb): the polygon sides of each ring, the tone bands across the
## wall (edges from -1 left to 1 right: lit, base, shaded), the glint strip and its alpha, the seam lines' alpha, the
## lip's thickness (px) and how dark the mouth under it is (toward ink), the cap's lit share.
const LATHE_SIDES := 16
const LATHE_BAND_EDGES := [-1.05, -0.45, 0.15, 0.86, 1.05]
## How far the lit band moves toward bone, the shaded band toward ink and the bounce band (the shaded edge's
## light from the floor) back toward the base: stronger than a flat solid's, a wall needs a clear turn of tone.
const LATHE_LIT_MIX := 0.55
const LATHE_SHADE_MIX := 0.7
const LATHE_BOUNCE_MIX := 0.5
const LATHE_GLINT_FROM := -0.8
const LATHE_GLINT_TO := -0.62
const LATHE_GLINT_ALPHA := 0.5
const LATHE_SEAM_ALPHA := 0.5
const LATHE_LIP_THICK := 8.0
const LATHE_MOUTH_DARK := 0.92
const LATHE_CAP_LIT := 0.5
const LATHE_OPEN_MIN := 0.06
## A tilted loop (a ring round a sphere, a halo): the far half's width and dimness against the near half's.
const LOOP_FAR_WIDTH := 0.55
const LOOP_FAR_DIM := 0.55
const LOOP_SIDES := 40
## A floor wave (a low raised ripple): the trailing shaded band's width (share) and offset, the crest's width (share),
## the far half's width and dimness, the near half's width.
const WAVE_TRAIL_WIDTH := 1.5
const WAVE_TRAIL_AT := 1.1
const WAVE_CREST_WIDTH := 0.38
const WAVE_FAR_WIDTH := 0.55
const WAVE_FAR_DIM := 0.55
const WAVE_NEAR_WIDTH := 1.25
## The trailing band's alpha, and how far the outer riser sits below the body (share of the height).
const WAVE_TRAIL_ALPHA := 0.6
const WAVE_RISER := 0.6

var v: ArenaView


func _init(view: ArenaView) -> void:
	v = view


# --- The one light and the tones ---

static func _st() -> ArtStyle:
	return ArenaView.STYLE


## The unit screen vector pointing toward the light: upper left (opposite the shadows, lifted).
static func light_dir() -> Vector2:
	var s := _st().shadow_dir
	return Vector2(-s.x, -s.y - SOLID_LIGHT_LIFT).normalized()


## A base colour on the lit side (toward bone by the style's lit_side), alpha kept.
static func lit_tone(c: Color) -> Color:
	var t := c.lerp(_st().bone, clampf(_st().lit_side * SOLID_LIT_GAIN, 0.0, 1.0))
	t.a = c.a
	return t


## A base colour on the shaded side (toward ink by the style's shade_side), alpha kept.
static func shade_tone(c: Color) -> Color:
	var t := c.lerp(_st().ink, clampf(_st().shade_side * SOLID_SHADE_GAIN, 0.0, 1.0))
	t.a = c.a
	return t


## `c` with its alpha scaled by `al`.
static func _a(c: Color, al: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * al)


## The tone of a face turned `side` (-1 lit side to 1 shaded side) from the light.
static func tone_by_side(c: Color, side: float) -> Color:
	return c.lerp(lit_tone(c), -side) if side < 0.0 else c.lerp(shade_tone(c), minf(side, 1.0))


## The same number for two ints as the view's `_hash`, static, for solids that need a steady irregularity.
static func hash2(a: int, b: int) -> float:
	return fposmod(sin(float(a * 127 + b * 311) + 0.5) * 43758.5453, 1.0)


static func _ell(c: Vector2, rx: float, ry: float, n := 16) -> PackedVector2Array:
	return Depth.ellipse(c, rx, ry, n)


## Points of an ellipse arc from..to (radians, y down) round c.
static func _ell_arc(c: Vector2, rx: float, ry: float, from: float, to: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var t := lerpf(from, to, float(k) / n)
		pts.append(c + Vector2(cos(t) * rx, sin(t) * ry))
	return pts


## A crescent of a circle `r` round c centred on direction `dir`; its inner edge bulges `inner` (-1 to 1) of r.
static func _crescent(c: Vector2, r: float, dir: Vector2, inner: float, steps := 6) -> PackedVector2Array:
	var p := dir.orthogonal()
	var pts := PackedVector2Array()
	for k in steps + 1:
		var t := -PI * 0.5 + PI * k / steps
		pts.append(c + (dir * cos(t) + p * sin(t)) * r)
	for k in range(steps, -1, -1):
		var t := -PI * 0.5 + PI * k / steps
		pts.append(c + (dir * cos(t) * inner + p * sin(t)) * r)
	return pts


static func _hull(pts: PackedVector2Array) -> PackedVector2Array:
	var h := Geometry2D.convex_hull(pts)
	if h.size() > 1 and h[0] == h[h.size() - 1]:
		h.remove_at(h.size() - 1)
	return h


static func _solid(faces: Array, outlines: Array) -> Dictionary:
	return {"faces": faces, "outlines": outlines}


## Paints a built solid: faces in order (a two-point face is a line), then the ink outlines.
func _paint(s: Dictionary, al: float, ink_w := SOLID_INK_W, ink_alpha := SOLID_INK_ALPHA) -> void:
	for f in s.faces:
		var pts: PackedVector2Array = f[0]
		if pts.size() == 2:
			v.draw_line(pts[0], pts[1], f[1], 2.0)
		elif pts.size() >= 3 and f[1].a > 0.003:
			v.draw_colored_polygon(pts, f[1])
	for o in s.outlines:
		var ring: PackedVector2Array = (o as PackedVector2Array).duplicate()
		ring.append(ring[0])
		v.draw_polyline(ring, Color(_st().ink, ink_alpha * al), ink_w)


# --- Solids: a lit side, a shaded side, an ink outline ---

## Ball (AIR or STANDING): a disc with a shaded crescent away from the light, a lit rim and one highlight.
static func ball_faces(c: Vector2, r: float, base: Color, al: float) -> Dictionary:
	var l := light_dir()
	var col := _a(base, al)
	var faces := [
		[_ell(c, r, r, BALL_SIDES), col],
		[_crescent(c, r, -l, BALL_TERMINATOR), shade_tone(col)],
		[_crescent(c, r, l, BALL_RIM_INNER), _a(lit_tone(col), BALL_RIM_ALPHA / maxf(col.a, 0.01) * col.a)],
		[_ell(c + l * r * BALL_SHINE_AT, r * BALL_SHINE, r * BALL_SHINE, 6), _a(_st().bone, 0.75 * col.a)],
	]
	return _solid(faces, [faces[0][0]])


func solid_ball(c: Vector2, r: float, base: Color, al := 1.0, ink := true) -> void:
	if r < 1.0 or base.a * al <= 0.01:
		return
	var s := ball_faces(c, r, base, al)
	if not ink:
		s.outlines = []
	_paint(s, base.a * al, maxf(1.5, minf(SOLID_INK_W, r * 0.25)))


## A band of a cylinder: across u0..u1 (-1 left to 1 right) from the foot up `h`, its top and bottom edges the
## front arcs of the cap and base ellipses.
static func _cyl_band(foot: Vector2, hw: float, ry: float, h: float, u0: float, u1: float, steps := 3) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in steps + 1:
		var u := lerpf(u0, u1, float(k) / steps)
		pts.append(Vector2(foot.x + hw * u, foot.y - h + ry * sqrt(maxf(0.0, 1.0 - u * u))))
	for k in range(steps, -1, -1):
		var u := lerpf(u0, u1, float(k) / steps)
		pts.append(Vector2(foot.x + hw * u, foot.y + ry * sqrt(maxf(0.0, 1.0 - u * u))))
	return pts


## Pillar (STANDING): a cylinder from `foot` up `h`, `w` wide: lit left band, shaded right band, an elliptical
## top cap and a dark foot band.
static func pillar_faces(foot: Vector2, h: float, w: float, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var hw := w * 0.5
	var ry := hw * PILLAR_CAP
	var body := _cyl_band(foot, hw, ry, h, -1.0, 1.0)
	var cap := _ell(foot - Vector2(0, h), hw, ry, 14)
	var faces := [
		[body, col],
		[_cyl_band(foot, hw, ry, h, -1.0, PILLAR_LIT_TO), lit_tone(col)],
		[_cyl_band(foot, hw, ry, h, PILLAR_SHADE_FROM, 1.0), shade_tone(col)],
		[_foot_band(foot, hw, ry, minf(PILLAR_FOOT, h * 0.4)), Color(_st().ink, PILLAR_FOOT_ALPHA * col.a)],
		[cap, lit_tone(col)],
	]
	return _solid(faces, [body, cap])


## The dark band at a pillar's foot: the base ellipse's front arc `t` px up.
static func _foot_band(foot: Vector2, hw: float, ry: float, t: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 5:
		var u := lerpf(-1.0, 1.0, k / 4.0)
		pts.append(Vector2(foot.x + hw * u, foot.y + ry * sqrt(maxf(0.0, 1.0 - u * u)) - t))
	for k in range(4, -1, -1):
		var u := lerpf(-1.0, 1.0, k / 4.0)
		pts.append(Vector2(foot.x + hw * u, foot.y + ry * sqrt(maxf(0.0, 1.0 - u * u))))
	return pts


func solid_pillar(foot: Vector2, h: float, w: float, base: Color, al := 1.0) -> void:
	if h < 2.0 or w < 1.0 or base.a * al <= 0.01:
		return
	_paint(pillar_faces(foot, h, w, base, al), base.a * al)


## Post (STANDING): a thin pillar (a pole, a stake).
func solid_post(foot: Vector2, h: float, w: float, base: Color, al := 1.0) -> void:
	solid_pillar(foot, h, w, base, al)


## Cone (STANDING): two faces, lit left and shaded right, split by a ridge, over an elliptical base; the tip
## leans `lean` px.
static func cone_faces(foot: Vector2, h: float, w: float, base: Color, al: float, lean := 0.0) -> Dictionary:
	var col := _a(base, al)
	var hw := w * 0.5
	var ry := hw * CONE_FLAT
	var tip := foot + Vector2(lean, -h)
	var left := PackedVector2Array([tip])
	var right := PackedVector2Array([tip])
	var out := PackedVector2Array([tip])
	var ridge := Vector2(foot.x + hw * CONE_RIDGE, foot.y + ry * sqrt(1.0 - CONE_RIDGE * CONE_RIDGE))
	for k in 5:
		var u := lerpf(-1.0, CONE_RIDGE, k / 4.0)
		var p := Vector2(foot.x + hw * u, foot.y + ry * sqrt(maxf(0.0, 1.0 - u * u)))
		left.append(p)
		out.append(p)
	for k in 5:
		var u := lerpf(CONE_RIDGE, 1.0, k / 4.0)
		var p := Vector2(foot.x + hw * u, foot.y + ry * sqrt(maxf(0.0, 1.0 - u * u)))
		right.append(p)
		out.append(p)
	var faces := [[left, lit_tone(col)], [right, shade_tone(col)],
		[PackedVector2Array([tip, ridge]), _a(_st().bone, CONE_RIDGE_ALPHA * col.a)]]
	return _solid(faces, [out])


func solid_cone(foot: Vector2, h: float, w: float, base: Color, al := 1.0, lean := 0.0) -> void:
	if h < 2.0 or w < 1.0 or base.a * al <= 0.01:
		return
	_paint(cone_faces(foot, h, w, base, al, lean), base.a * al)


## Spike (STANDING): a cone, a stone or bone point.
func solid_spike(foot: Vector2, h: float, w: float, base: Color, al := 1.0, lean := 0.0) -> void:
	solid_cone(foot, h, w, base, al, lean)


## Blade (AIR or STANDING): from `from` (its widest, `width` across) to `tip`: two facets along a ridge, the one
## toward the light lit.
static func blade_faces(from: Vector2, tip: Vector2, width: float, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var dir := (tip - from).normalized() if tip.distance_to(from) > 0.01 else Vector2.RIGHT
	var side := dir.orthogonal()
	var a := from + side * width * 0.5
	var b := from - side * width * 0.5
	var a_lit := light_dir().dot(side) >= 0.0
	var faces := [
		[PackedVector2Array([from, a, tip]), lit_tone(col) if a_lit else shade_tone(col)],
		[PackedVector2Array([from, tip, b]), shade_tone(col) if a_lit else lit_tone(col)],
		[PackedVector2Array([from, tip]), _a(_st().bone, BLADE_RIDGE_ALPHA * col.a)],
	]
	return _solid(faces, [PackedVector2Array([a, tip, b])])


func solid_blade(from: Vector2, tip: Vector2, width: float, base: Color, al := 1.0) -> void:
	if width < 1.0 or base.a * al <= 0.01:
		return
	_paint(blade_faces(from, tip, width, base, al), base.a * al, maxf(1.5, minf(SOLID_INK_W, width * 0.4)))


## Rock (STANDING or AIR): an irregular faceted stone round `c`, `r` px, in lit, mid and shaded facets.
static func rock_faces(c: Vector2, r: float, seed: int, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var l := light_dir()
	var ring := PackedVector2Array()
	for k in ROCK_N:
		var ang := TAU * k / ROCK_N + hash2(seed, k) * 0.5
		var rr := r * (0.72 + 0.35 * hash2(k, seed + 7))
		ring.append(c + Vector2(cos(ang), sin(ang) * ROCK_FLAT) * rr)
	var hub := c + l * r * ROCK_HUB
	var faces := []
	for k in ROCK_N:
		var a := ring[k]
		var b := ring[(k + 1) % ROCK_N]
		var n := ((a + b) * 0.5 - hub).normalized().dot(l)
		var tone := lit_tone(col) if n > ROCK_LIT_AT else (shade_tone(col) if n < ROCK_SHADE_AT else col)
		faces.append([PackedVector2Array([hub, a, b]), tone])
	return _solid(faces, [ring])


func solid_rock(c: Vector2, r: float, seed: int, base: Color, al := 1.0) -> void:
	if r < 1.0 or base.a * al <= 0.01:
		return
	_paint(rock_faces(c, r, seed, base, al), base.a * al, maxf(1.5, minf(SOLID_INK_W, r * 0.25)))


## Box (STANDING): a block `w` x `d` on the floor round `c` (flat px), `h` tall, turned `ang` on the floor: the top
## face plus the front faces the camera sees, the left one lit, the right one shaded.
static func box_faces(c: Vector2, w: float, d: float, h: float, base: Color, al: float, ang := 0.0) -> Dictionary:
	var col := _a(base, al)
	var corners := [Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d)]
	var flat := []
	var bot := PackedVector2Array()
	var top := PackedVector2Array()
	for p in corners:
		var q: Vector2 = (p * 0.5).rotated(ang)
		flat.append(q)
		var s := c + Vector2(q.x, q.y * ArenaView.Y_SCALE)
		bot.append(s)
		top.append(s - Vector2(0, h))
	var faces := []
	for i in 4:
		var j := (i + 1) % 4
		var n: Vector2 = ((flat[i] + flat[j]) * 0.5).normalized()
		if n.y > 0.05:
			faces.append([PackedVector2Array([bot[i], bot[j], top[j], top[i]]), tone_by_side(col, n.x)])
	faces.append([top, col.lerp(lit_tone(col), BOX_TOP_LIT)])
	var all := PackedVector2Array(bot)
	all.append_array(top)
	return _solid(faces, [_hull(all), top])


func solid_slab(c: Vector2, w: float, d: float, h: float, base: Color, al := 1.0, ang := 0.0) -> void:
	if w < 1.0 or d < 1.0 or base.a * al <= 0.01:
		return
	_paint(box_faces(c, w, d, h, base, al, ang), base.a * al)


## Box (STANDING): a slab as tall as it is wide.
func solid_box(c: Vector2, w: float, d: float, h: float, base: Color, al := 1.0, ang := 0.0) -> void:
	solid_slab(c, w, d, h, base, al, ang)


## Disc (AIR): a coin of radius `r` at `c`, tilted `tilt` radians from facing the camera (0) to edge on (PI/2):
## an edge band, a face and a hub.
static func disc_faces(c: Vector2, r: float, tilt: float, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var ry := r * maxf(absf(cos(tilt)), DISC_MIN_SQUASH)
	var face := _ell(c, r, ry, 16)
	var edge := thick_poly(face, Vector2(0, r * DISC_EDGE))
	var faces := [
		[edge, shade_tone(col)],
		[face, col],
		[_ell(c, r * DISC_HUB, ry * DISC_HUB, 10), _a(lit_tone(col), DISC_HUB_ALPHA)],
	]
	return _solid(faces, [edge, face])


func solid_disc(c: Vector2, r: float, tilt: float, base: Color, al := 1.0) -> void:
	if r < 1.0 or base.a * al <= 0.01:
		return
	_paint(disc_faces(c, r, tilt, base, al), base.a * al)


## Ring (FLOOR): a torus on the floor round `c`, `r` flat px, `width` px: the far half thin and dim behind, the
## near half thick and bright in front with an inner shade and a lit edge. `part` is RING_PART_BOTH, _FAR (draw
## it behind a body) or _NEAR (in front of it); `lift` raises it off the floor, `squash` flattens it (a tilted halo).
func solid_ring(c: Vector2, r: float, width: float, base: Color, al := 1.0, part := RING_PART_BOTH, lift := 0.0,
		squash := ArenaView.Y_SCALE) -> void:
	if r < 1.0 or base.a * al <= 0.01:
		return
	var col := _a(base, al)
	var ink := _st().ink
	var at := c - Vector2(0, lift)
	var ry := r * squash
	var n := int(clampf(r * RING_SIDES_PER_PX, 6.0, 24.0))
	if part != RING_PART_NEAR:
		var far := _ell_arc(at, r, ry, PI, TAU, n)
		v.draw_polyline(far, Color(ink, 0.5 * col.a), width * RING_FAR_WIDTH + RING_INK_EXTRA)
		v.draw_polyline(far, _a(shade_tone(col), RING_FAR_DIM), width * RING_FAR_WIDTH)
	if part != RING_PART_FAR:
		var near := _ell_arc(at, r, ry, 0.0, PI, n)
		v.draw_polyline(near, Color(ink, 0.75 * col.a), width * RING_NEAR_WIDTH + RING_INK_EXTRA)
		v.draw_polyline(near, col, width * RING_NEAR_WIDTH)
		var inner := _ell_arc(at, r - width * 0.5, ry - width * 0.5 * squash, 0.0, PI, n)
		v.draw_polyline(inner, _a(shade_tone(col), RING_INNER_SHADE), width * RING_INNER_SHADE)
		var lit := _ell_arc(at, r + width * 0.3, ry + width * 0.3 * squash, PI * RING_LIT_FROM, PI, maxi(2, n / 2))
		v.draw_polyline(lit, _a(lit_tone(col), 0.85), maxf(1.0, width * RING_LIT_WIDTH))


## Shell (AIR or STANDING): a bubble (a full ellipse) or, with `dome`, the upper half standing on a floor ellipse:
## see-through, a shaded base crescent, a rim light and a highlight.
static func shell_faces(c: Vector2, rx: float, ry: float, base: Color, al: float, dome := false) -> Dictionary:
	var col := _a(base, al)
	var l := light_dir()
	var body := PackedVector2Array()
	if dome:
		body = _ell_arc(c, rx, ry * 2.0, PI, TAU, 10)
		body.append_array(_ell_arc(c, rx, ry, 0.0, PI, 6))
	else:
		body = _ell(c, rx, ry, 16)
	var squash := Vector2(1.0, ry / rx)
	var base_cres := PackedVector2Array()
	for p in _crescent(Vector2.ZERO, rx, -l, BALL_TERMINATOR):
		base_cres.append(c + p * squash)
	var rim := PackedVector2Array()
	for p in _crescent(Vector2.ZERO, rx, l, BALL_RIM_INNER):
		rim.append(c + p * squash)
	var faces := [
		[body, _a(col, SHELL_FILL)],
		[base_cres, _a(shade_tone(col), SHELL_BASE_ALPHA)],
		[rim, _a(lit_tone(col), SHELL_RIM_ALPHA)],
		[_ell(c + Vector2(l.x * rx, l.y * ry) * BALL_SHINE_AT, rx * BALL_SHINE * 0.8, ry * BALL_SHINE * 0.8, 6),
			_a(_st().bone, SHELL_SHINE_ALPHA * col.a)],
	]
	return _solid(faces, [body])


func solid_shell(c: Vector2, rx: float, ry: float, base: Color, al := 1.0, dome := false) -> void:
	if rx < 1.0 or base.a * al <= 0.01:
		return
	var s := shell_faces(c, rx, ry, base, al, dome)
	if reduced_fx():
		s.faces = s.faces.slice(2)
	_paint(s, base.a * al, 1.5, 0.4)
	var ring: PackedVector2Array = (s.outlines[0] as PackedVector2Array).duplicate()
	ring.append(ring[0])
	v.draw_polyline(ring, Color(base, SHELL_OUTLINE_ALPHA * base.a * al), 1.5)


# --- Thickness ---

## A flat silhouette's side face: the hull of `pts` and `pts` moved by `d` (draw it under the top).
static func thick_poly(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var all := PackedVector2Array(pts)
	for p in pts:
		all.append(p + d)
	return _hull(all)


## The side faces of a silhouette extruded by `d`: one hull when it is nearly convex, else one quad per edge
## that faces along `d` (so a crescent or a wing keeps its hollow).
static func thick_sides(pts: PackedVector2Array, d: Vector2) -> Array:
	var hull := thick_poly(pts, d)
	var area := absf(_area(pts))
	var hull_area := absf(_area(Geometry2D.convex_hull(pts)))
	if hull_area <= 0.001 or area / hull_area >= THICK_CONVEX:
		return [hull]
	var sign_ := 1.0 if _area(pts) >= 0.0 else -1.0
	var out := []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var e := b - a
		var n := Vector2(e.y, -e.x) * sign_
		if n.dot(d) > 0.0 and out.size() < THICK_MAX_QUADS:
			out.append(PackedVector2Array([a, b, b + d, a + d]))
	return out


static func _area(pts: PackedVector2Array) -> float:
	var a := 0.0
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


## The extrusion vector for `depth` px: along the shadow, so the side face shows on the shaded side.
static func side_vec(depth: float) -> Vector2:
	return _st().shadow_dir.normalized() * depth


## Faces of a flat silhouette with thickness: the side face (shaded), the top in `base` and, with `two_tone`, its
## shaded half (the half away from the light).
static func thick_faces(pts: PackedVector2Array, d: Vector2, base: Color, al: float, two_tone := true) -> Dictionary:
	var col := _a(base, al)
	var faces := []
	var sides := thick_sides(pts, d)
	for q in sides:
		faces.append([q, shade_tone(shade_tone(col))])
	faces.append([pts, col])
	if two_tone and pts.size() >= 3:
		var ctr := Vector2.ZERO
		var reach := 0.0
		for p in pts:
			ctr += p
		ctr /= pts.size()
		for p in pts:
			reach = maxf(reach, p.distance_to(ctr))
		var s := -light_dir()
		var o := s.orthogonal()
		var at := ctr + s * reach * THICK_SPLIT
		var half := PackedVector2Array([at + o * THICK_BIG, at + o * THICK_BIG + s * THICK_BIG,
			at - o * THICK_BIG + s * THICK_BIG, at - o * THICK_BIG])
		for part in Geometry2D.intersect_polygons(pts, half):
			if part.size() >= 3:
				faces.append([part, shade_tone(col)])
	var outlines := sides.duplicate()
	outlines.append(pts)
	return _solid(faces, outlines)


## Thick (ANY space): gives a flat silhouette `pts` (an emblem) a side face shifted by `d` (see `side_vec`) and a
## two-tone fill, with the ink outline.
func thick(pts: PackedVector2Array, d: Vector2, base: Color, al := 1.0, ink_w := SOLID_INK_W, two_tone := true) -> void:
	if pts.size() < 3 or base.a * al <= 0.01:
		return
	_paint(thick_faces(pts, d, base, al, two_tone), base.a * al, ink_w)


## Inked thick (ANY space): the stages' flat `inked` for an emblem or an object: the same call, but the piece gets
## a side face along the shadow, a two-tone fill and the ink outline; its depth is a share of its size.
func inked_thick(pts: PackedVector2Array, fill: Color, width := 3.0) -> void:
	if pts.size() < 3 or fill.a <= 0.01:
		return
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var depth := clampf(maxf(hi.x - lo.x, hi.y - lo.y) * THICK_DEPTH_SHARE, THICK_DEPTH_MIN, THICK_DEPTH_MAX)
	thick(pts, side_vec(depth), fill, 1.0, width)



# --- Bodies of revolution, tilted loops and raised waves (the bell and black hole demos, 2026-11-13) ---

## Lathe (STANDING or AIR): a body of revolution round a vertical axis standing on `foot`. `profile` lists (radius,
## height) rings from the bottom (the lip) to the top (the crown), px. Each ring is an ellipse (the camera sees the
## top of things), the wall between two rings is the hull of both ellipses cut into tone bands (lit left, base,
## shaded right, a glint strip), seams show on the front arc of every ring, the top ring is a lit cap, and the
## bottom ring's front arc is a bright rim over a dark mouth. `lean` leans the axis (x: px sideways per px of
## height, y: px toward the camera per px of height); `open` adds to the rings' flattening (a bell whose mouth tips
## toward the camera has a positive one: more of its mouth shows). `seam_rings` lists the ring indices that get a seam
## line on their front arc (none by default). Draw rings from bottom to top.
static func lathe_faces(foot: Vector2, profile: Array, base: Color, al: float, lean := Vector2.ZERO,
		open := 0.0, squash := ArenaView.Y_SCALE, mouth := true, cap := true, seam_rings := []) -> Dictionary:
	var col := _a(base, al)
	var dark := col.lerp(_st().ink, LATHE_SHADE_MIX)
	var tones := [col.lerp(_st().bone, LATHE_LIT_MIX), col, dark, dark.lerp(col, LATHE_BOUNCE_MIX)]
	var ry_k := clampf(squash + open, LATHE_OPEN_MIN, 1.0)
	var centers := []
	var ells := []
	for p in profile:
		var c := foot + Vector2(lean.x * p.y, -p.y + lean.y * p.y)
		centers.append(c)
		ells.append(_ell(c, p.x, p.x * ry_k, LATHE_SIDES))
	var faces := []
	var seams := []
	var all := PackedVector2Array()
	if mouth and profile.size() > 0:
		var m := _ell(centers[0] + Vector2(0, LATHE_LIP_THICK), profile[0].x, profile[0].x * ry_k, LATHE_SIDES)
		faces.append([m, Color(_st().ink.lerp(col, 1.0 - LATHE_MOUTH_DARK), col.a)])
		all.append_array(m)
	for i in profile.size() - 1:
		var seg := _hull(ells[i] + ells[i + 1])
		var cx: float = (centers[i].x + centers[i + 1].x) * 0.5
		var rx := maxf(profile[i].x, profile[i + 1].x)
		var y0: float = minf(centers[i].y, centers[i + 1].y) - rx
		var y1: float = maxf(centers[i].y, centers[i + 1].y) + rx
		for b in 4:
			var rect := Rect2(cx + rx * LATHE_BAND_EDGES[b], y0, rx * (LATHE_BAND_EDGES[b + 1] - LATHE_BAND_EDGES[b]), y1 - y0)
			var box := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end,
				rect.position + Vector2(0, rect.size.y)])
			for part in Geometry2D.intersect_polygons(seg, box):
				if part.size() >= 3:
					faces.append([part, tones[b]])
		var g := Rect2(cx + rx * LATHE_GLINT_FROM, y0, rx * (LATHE_GLINT_TO - LATHE_GLINT_FROM), y1 - y0)
		var gbox := PackedVector2Array([g.position, g.position + Vector2(g.size.x, 0), g.end, g.position + Vector2(0, g.size.y)])
		for part in Geometry2D.intersect_polygons(seg, gbox):
			if part.size() >= 3:
				faces.append([part, _a(_st().bone, LATHE_GLINT_ALPHA * col.a)])
		all.append_array(seg)
		if i in seam_rings:
			seams.append([_ell_arc(centers[i], profile[i].x, profile[i].x * ry_k, 0.0, PI, 8),
				Color(_st().ink, LATHE_SEAM_ALPHA * col.a)])
	if cap and profile.size() > 1:
		var top: int = profile.size() - 1
		faces.append([ells[top], col.lerp(lit_tone(col), LATHE_CAP_LIT)])
	if mouth and profile.size() > 0:
		seams.append([_ell_arc(centers[0], profile[0].x, profile[0].x * ry_k, 0.0, PI, 10), lit_tone(lit_tone(col))])
	# The silhouette follows the profile (a hull would bridge a bell's waist): front arc of the lip (with the mouth's
	# thickness), the left edge up, the far arc of the top, the right edge down.
	var sil := PackedVector2Array()
	if profile.size() > 0:
		sil.append_array(_ell_arc(centers[0] + Vector2(0, LATHE_LIP_THICK if mouth else 0.0), profile[0].x,
			profile[0].x * ry_k, 0.0, PI, 10))
		for i in profile.size():
			sil.append(centers[i] + Vector2(-profile[i].x, 0))
		var tp: int = profile.size() - 1
		sil.append_array(_ell_arc(centers[tp], profile[tp].x, profile[tp].x * ry_k, PI, TAU, 8))
		for i in range(profile.size() - 1, -1, -1):
			sil.append(centers[i] + Vector2(profile[i].x, 0))
	var s := _solid(faces, [sil])
	s["seams"] = seams
	return s


func solid_lathe(foot: Vector2, profile: Array, base: Color, al := 1.0, lean := Vector2.ZERO, open := 0.0,
		mouth := true, cap := true, seam_rings := []) -> void:
	if profile.size() < 2 or base.a * al <= 0.01:
		return
	var s := lathe_faces(foot, profile, base, al, lean, open, ArenaView.Y_SCALE, mouth, cap, seam_rings)
	_paint(s, base.a * al)
	for i in s.seams.size():
		var sm: Array = s.seams[i]
		v.draw_polyline(sm[0], sm[1], 2.0 if i < s.seams.size() - 1 or not mouth else 3.0)


## Loop (AIR or FLOOR): a ring that is a tilted ellipse (`rx` wide, `ry` tall, turned `rot` radians) round `c`, like a
## planet's ring: the half behind `c` (higher on the screen) thin and dim, the half in front thick and bright with a lit
## edge. `part` is RING_PART_BOTH, _FAR (draw it behind a body) or _NEAR (over it).
func solid_loop(c: Vector2, rx: float, ry: float, rot: float, width: float, base: Color, al := 1.0,
		part := RING_PART_BOTH) -> void:
	if rx < 1.0 or base.a * al <= 0.01:
		return
	var col := _a(base, al)
	var runs := [[], []]
	var cur := PackedVector2Array()
	var cur_half := -1
	var last := Vector2.ZERO
	for k in LOOP_SIDES + 1:
		var t := TAU * k / LOOP_SIDES
		var p := c + Vector2(cos(t) * rx, sin(t) * ry).rotated(rot)
		if k > 0:
			var tm := t - 0.5 * TAU / LOOP_SIDES
			var half := 1 if Vector2(cos(tm) * rx, sin(tm) * ry).rotated(rot).y >= 0.0 else 0
			if half != cur_half:
				if cur.size() > 1:
					runs[cur_half].append(cur)
				cur = PackedVector2Array([last])
				cur_half = half
			cur.append(p)
		last = p
	if cur.size() > 1:
		runs[cur_half].append(cur)
	for pl in runs[0]:
		if part != RING_PART_NEAR and pl.size() > 1:
			v.draw_polyline(pl, Color(_st().ink, 0.5 * col.a), width * LOOP_FAR_WIDTH + RING_INK_EXTRA)
			v.draw_polyline(pl, _a(shade_tone(col), LOOP_FAR_DIM), width * LOOP_FAR_WIDTH)
	for pl in runs[1]:
		if part != RING_PART_FAR and pl.size() > 1:
			v.draw_polyline(pl, Color(_st().ink, 0.75 * col.a), width + RING_INK_EXTRA)
			v.draw_polyline(pl, col, width)
			v.draw_polyline(pl, _a(lit_tone(col), 0.8), maxf(1.0, width * RING_LIT_WIDTH))


## Wave (FLOOR): a low raised ripple travelling out, a ring on the floor at radius `r`, `width` px of band and `height`
## px tall: a shaded trailing band on its inner side, the body lifted by the height, a bright lit crest line on top and
## an ink edge; the near half is thick and bright, the far half thin and dim. `part` splits it round a body.
func floor_wave(c: Vector2, r: float, width: float, height: float, base: Color, al := 1.0,
		part := RING_PART_BOTH) -> void:
	if r < 2.0 or base.a * al <= 0.01:
		return
	var col := _a(base, al)
	var n := int(clampf(r * RING_SIDES_PER_PX, 8.0, 28.0))
	var k := ArenaView.Y_SCALE
	var lift := Vector2(0, height)
	for half in 2:
		var near := half == 1
		if (near and part == RING_PART_FAR) or (not near and part == RING_PART_NEAR):
			continue
		var from := 0.0 if near else PI
		var to := PI if near else TAU
		var w := width * (WAVE_NEAR_WIDTH if near else WAVE_FAR_WIDTH)
		var dim := 1.0 if near else WAVE_FAR_DIM
		var rt := maxf(r - width * WAVE_TRAIL_AT, 1.0)
		var trail := _ell_arc(c, rt, rt * k, from, to, n)
		v.draw_polyline(trail, _a(shade_tone(shade_tone(col)), WAVE_TRAIL_ALPHA * dim), w * WAVE_TRAIL_WIDTH)
		var body := _ell_arc(c - lift * 0.5, r, r * k, from, to, n)
		if near:
			# The outer face of the swell, turned to the camera, in shade.
			v.draw_polyline(_ell_arc(c + lift * WAVE_RISER, r + width * 0.15, (r + width * 0.15) * k, from, to, n),
				_a(shade_tone(shade_tone(col)), dim), w * 0.7)
		v.draw_polyline(body, Color(_st().ink, 0.7 * col.a * dim), w + RING_INK_EXTRA)
		v.draw_polyline(body, _a(col, dim), w)
		var crest := _ell_arc(c - lift, r + width * 0.1, (r + width * 0.1) * k, from, to, n)
		v.draw_polyline(crest, _a(lit_tone(lit_tone(col)), dim), maxf(1.0, w * WAVE_CREST_WIDTH))

# --- Shadows ---

## Cast shadow (FLOOR): for something standing at `foot`, `half_width` wide and `height` tall, laid along the
## style's shadow_dir; longer and softer with height.
func cast(foot: Vector2, half_width: float, height: float, al := 1.0) -> void:
	if half_width <= 0.0 or al <= 0.01:
		return
	var st := _st()
	var reach := st.shadow_dir * height * CAST_REACH
	var soft := 1.0 + minf(height * CAST_SOFT_PER_PX, CAST_SOFT_MAX)
	var alpha := st.shadow_alpha * CAST_ALPHA * al
	var w := half_width * CAST_SOFT * soft
	v.draw_colored_polygon(_cast_hull(foot, w, reach), Color(st.ink, alpha * CAST_OUTER_SHARE))
	v.draw_colored_polygon(_cast_hull(foot, half_width, reach * 0.85), Color(st.ink, alpha * (1.0 - CAST_OUTER_SHARE)))


static func _cast_hull(foot: Vector2, w: float, reach: Vector2) -> PackedVector2Array:
	var pts := _ell(foot, w, w * CAST_FLAT, CAST_SIDES)
	pts.append_array(_ell(foot + reach, w * CAST_TIP, w * CAST_TIP * CAST_FLAT, CAST_SIDES))
	return _hull(pts)


## The size a drop shadow draws at, for a thing `height` px up: it shrinks as the thing rises.
static func drop_size(height: float, size: float) -> float:
	return size / (1.0 + maxf(height, 0.0) * DROP_SHRINK)


## The alpha factor of a drop shadow for a thing `height` px up (1 on the ground).
static func drop_alpha(height: float) -> float:
	return 1.0 / (1.0 + maxf(height, 0.0) * DROP_FADE)


## Drop shadow (FLOOR): the shadow of something in the air over `ground_point`, `height` px up, `size` px wide when
## on the ground: smaller and fainter as it rises, slid along the light.
func drop_shadow(ground_point: Vector2, height: float, size: float, al := 1.0) -> void:
	var s := drop_size(height, size)
	var a := drop_alpha(height) * al * _st().shadow_alpha
	if s < 1.0 or a <= 0.01:
		return
	var at := ground_point + _st().shadow_dir * height * DROP_SLIDE
	v.draw_colored_polygon(_ell(at, s * DROP_SOFT, s * DROP_SOFT * DROP_FLAT, 14), Color(_st().ink, a * DROP_OUTER_SHARE))
	v.draw_colored_polygon(_ell(at, s, s * DROP_FLAT, 14), Color(_st().ink, a * (1.0 - DROP_OUTER_SHARE)))


# --- The floor with depth ---

## Pit (FLOOR): a crater at `c`, `rx` x `ry` (screen px; ry about rx * Y_SCALE), `depth` px deep: a raised rim, a
## dark inside, the lit far inner wall and a lit near lip.
static func pit_faces(c: Vector2, rx: float, ry: float, depth: float, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var hrx := rx * PIT_HOLE
	var hry := ry * PIT_HOLE
	var rim := _ell(c, rx, ry, 18)
	var hole := _ell(c, hrx, hry, 16)
	var wall := _ell_arc(c, hrx, hry, PI, TAU, 8)
	var inner := _ell_arc(c + Vector2(0, depth), hrx, hry, PI, TAU, 8)
	inner.reverse()
	wall.append_array(inner)
	var lip := _ell_arc(c, rx, ry, 0.0, PI, 8)
	var lip_in := _ell_arc(c, hrx, hry, 0.0, PI, 8)
	lip_in.reverse()
	lip.append_array(lip_in)
	var faces := [
		[rim, col.lerp(lit_tone(col), 0.3)],
		[hole, Color(_st().ink.lerp(col, 1.0 - PIT_DARK), col.a)],
		[wall, lit_tone(col)],
		[lip, _a(lit_tone(col), PIT_LIP_ALPHA)],
	]
	return _solid(faces, [rim, hole])


func floor_pit(c: Vector2, rx: float, ry: float, depth: float, base: Color, al := 1.0) -> void:
	if rx < 2.0 or base.a * al <= 0.01:
		return
	_paint(pit_faces(c, rx, ry, depth, base, al), base.a * al)


## Crack (FLOOR): a polyline of screen points `width` px wide and `depth` deep: ink edge, a dark inside, a lit
## lip on the far (upper) edge and a shaded wall on the near one.
func floor_crack(points: PackedVector2Array, width: float, depth: float, base: Color, al := 1.0, glow := 1.0 - CRACK_DARK) -> void:
	if points.size() < 2 or base.a * al <= 0.01:
		return
	var col := _a(base, al)
	var up := PackedVector2Array()
	var down := PackedVector2Array()
	for p in points:
		up.append(p - Vector2(0, width * 0.5))
		down.append(p + Vector2(0, depth * CRACK_WALL))
	v.draw_polyline(points, Color(_st().ink, SOLID_INK_ALPHA * col.a), width + CRACK_INK_EXTRA)
	v.draw_polyline(down, _a(shade_tone(col), 0.6), width * 0.6)
	v.draw_polyline(points, Color(_st().ink.lerp(col, glow), col.a), width)
	v.draw_polyline(up, _a(lit_tone(col), CRACK_LIP_ALPHA), CRACK_LIP_W)


## Plate (FLOOR): a raised seal at `c`, `rx` x `ry`, `height` px up: a shaded front riser under a lit top face.
static func plate_faces(c: Vector2, rx: float, ry: float, height: float, base: Color, al: float) -> Dictionary:
	var col := _a(base, al)
	var top := _ell(c - Vector2(0, height), rx, ry, 18)
	var riser := thick_poly(top, Vector2(0, height))
	var faces := [[riser, shade_tone(col)], [top, col.lerp(lit_tone(col), PLATE_TOP_LIT)]]
	return _solid(faces, [riser, top])


func floor_plate(c: Vector2, rx: float, ry: float, height: float, base: Color, al := 1.0) -> void:
	if rx < 2.0 or base.a * al <= 0.01:
		return
	_paint(plate_faces(c, rx, ry, height, base, al), base.a * al)


# --- Placing in the room ---

## Turned (STANDING plane): a shape that lies in a vertical plane (a wall, a crescent, a fan, wings) placed at
## `foot` facing the screen direction `dir`: `local` has x along the plane (sideways to dir) and y down (negative
## up), in px; the width foreshortens with the facing.
static func turned(foot: Vector2, dir: Vector2, local: PackedVector2Array) -> PackedVector2Array:
	var span := turn_span(dir)
	var out := PackedVector2Array()
	for p in local:
		out.append(foot + span * p.x + Vector2(0, p.y))
	return out


## The screen vector one px along a vertical plane facing `dir` spans: sideways to the facing on the floor,
## squashed by the camera, so it is short when the plane faces the camera and long when it faces sideways.
static func turn_span(dir: Vector2) -> Vector2:
	var flat := Vector2(dir.x, dir.y / ArenaView.Y_SCALE)
	flat = flat.normalized() if flat.length() > 0.001 else Vector2.DOWN
	var side := flat.orthogonal()
	return Vector2(side.x, side.y * ArenaView.Y_SCALE)


## Depth scale: a size factor for a piece at screen y `y` against the reference `ref_y` (the caster's feet): far
## (higher on screen) a little smaller, near a little bigger, never more than DEPTH_SCALE_MAX either way.
static func depth_scale(y: float, ref_y: float) -> float:
	return 1.0 + clampf((y - ref_y) / DEPTH_SPAN, -1.0, 1.0) * DEPTH_SCALE_MAX


## The same colour dimmed for distance: far things up to DEPTH_DIM_MAX toward ink, near ones unchanged.
static func depth_tone(c: Color, y: float, ref_y: float) -> Color:
	var far := clampf((ref_y - y) / DEPTH_SPAN, 0.0, 1.0)
	var t := c.lerp(_st().ink, far * DEPTH_DIM_MAX)
	t.a = c.a
	return t


## Orbit helpers (STANDING pieces circling a body, angle on the floor circle, y down): whether the piece is on the
## near half (in front of the body, draw it over), its size factor (the far half smaller by up to DEPTH_SCALE_MAX)
## and its tone (the far half dimmed toward ink by up to DEPTH_DIM_MAX).
static func orbit_near(angle: float) -> bool:
	return sin(angle) >= 0.0


static func orbit_scale(angle: float) -> float:
	return 1.0 + sin(angle) * DEPTH_SCALE_MAX


static func orbit_tone(c: Color, angle: float) -> Color:
	var t := c.lerp(_st().ink, maxf(0.0, -sin(angle)) * DEPTH_DIM_MAX)
	t.a = c.a
	return t


## Lob: the screen position of a thing flying from ground point `a` to `b`, a share `u` of the way, in an arc
## `height` px over the straight line at its middle (it starts and ends on the ground).
static func lob(a: Vector2, b: Vector2, u: float, height: float) -> Vector2:
	return a.lerp(b, u) - Vector2(0, lob_height(u, height))


## The height over the ground of a lobbed thing at share `u`: 0 at both ends, `height` at the middle.
static func lob_height(u: float, height: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return height * 4.0 * u * (1.0 - u)


## The ground point under a lobbed thing (cast its drop shadow there).
static func lob_ground(a: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(b, u)


func reduced_fx() -> bool:
	return ViewSettings.reduced_effects_on()
