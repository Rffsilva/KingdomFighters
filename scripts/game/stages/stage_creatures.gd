class_name StageCreatures
extends RefCounted
## The shared low-poly creature kit for Skill effects (round 3, 2026-11-13). View only: it draws through a stage `s`
## (any StageSolids / SkillStage) with the depth kit's tones, ink and shadows, so every Skill that summons an animal
## draws the same good animal instead of its own lumps.
##
##   quadruped(s, foot, facing, size, kind, base_color, alpha, stride_t)   wolf hound boar bull lion bear stag fox ram
##   bird(s, pos, ground, facing, size, kind, base_color, alpha, flap_t)   falcon raven eagle owl crane phoenix
##   serpent(s, points, width, kind, base_color, alpha)                    snake wyrm dragon
##
## `size` of a quadruped or bird is its length in fighter heights (FIGHTER_H px each; 0.6 to 3 reads well). `facing`
## is a sign (1 right, -1 left). `stride_t` and `flap_t` are phases in cycles (1.0 = one whole stride or flap); pass
## tick * rate. Colours come in as `base_color`; the lit top, mid side and shaded belly are the kit's lit_tone and
## shade_tone of it. Deterministic: only the kit's `noise` is used. Every number is a named constant below.

## One fighter's height in px; `size` is in these.
const FIGHTER_H := 64.0
const INK_W_MIN := 1.2
const INK_W_MAX := 2.6
const INK_W_PER_PX := 0.018
const INK_ALPHA := 0.9
## The share the far side's limbs dim and rise on screen (seen from above, farther is higher up).
const FAR_RISE := 0.05
const FAR_DEEP := 0.55
const EYE_R := 0.022
const EYE_GLINT := 0.5
## The camera sees the top of the back: its strip is this share of the body's depth.
const TOP_STRIP := 0.3
const BELLY_STRIP := 0.34
const LEG_REACH := 0.11
const LEG_LIFT := 0.07
const FORE_X := 0.27
const HIND_X := -0.37
const HIP_IN := 0.22
const STRIDE_FAR := 0.5
const NECK_LIT := 0.45
const HEAD_BAND := 0.11
const SHADOW_W := 0.42
const SHADOW_H := 0.55
const SPIKE_N := 4
## The table's bodies and heads draw this much deeper and bigger (a toy animal reads from its bulk).
const BODY_DEEP := 1.3
const HEAD_BIG := 1.15
const MANE_FACETS := 14

# Per kind: len (x length), lh leg height, bh body depth, hump shoulder rise, belly (belly line, share of bh), legw,
# head (x, up over the body's top, scale, tilt), top / bottom profile of the head (u, w), ear, tail.
const KINDS := {
	&"wolf": {"len": 1.0, "lh": 0.30, "bh": 0.24, "hump": 0.06, "belly": 0.2, "legw": 1.0, "hx": 0.50, "hy": 0.05, "hs": 0.34, "tilt": -0.12,
		"top": [Vector2(-0.4, 0.24), Vector2(0.0, 0.3), Vector2(0.5, 0.1), Vector2(0.98, 0.05)],
		"bot": [Vector2(0.98, -0.09), Vector2(0.5, -0.2), Vector2(0.0, -0.3), Vector2(-0.4, -0.22)],
		"tail": [Vector2(-0.48, 0.86), Vector2(-0.72, 0.7), Vector2(-0.86, 0.46)], "tw": [0.05, 0.1, 0.03]},
	&"hound": {"len": 1.0, "lh": 0.34, "bh": 0.22, "hump": 0.02, "belly": 0.1, "legw": 0.9, "hx": 0.52, "hy": 0.04, "hs": 0.36, "tilt": -0.1,
		"top": [Vector2(-0.4, 0.28), Vector2(0.05, 0.32), Vector2(0.5, 0.12), Vector2(0.96, 0.06)],
		"bot": [Vector2(0.96, -0.12), Vector2(0.5, -0.22), Vector2(0.0, -0.3), Vector2(-0.4, -0.22)],
		"tail": [Vector2(-0.48, 0.9), Vector2(-0.7, 1.02), Vector2(-0.86, 1.18)], "tw": [0.045, 0.06, 0.02]},
	&"boar": {"len": 0.92, "lh": 0.2, "bh": 0.36, "hump": 0.28, "belly": 0.16, "legw": 1.15, "hx": 0.5, "hy": -0.12, "hs": 0.32, "tilt": -0.18,
		"top": [Vector2(-0.4, 0.28), Vector2(0.1, 0.3), Vector2(0.6, 0.02), Vector2(0.98, -0.04)],
		"bot": [Vector2(0.98, -0.24), Vector2(0.5, -0.3), Vector2(0.0, -0.32), Vector2(-0.4, -0.25)],
		"tail": [Vector2(-0.5, 0.78), Vector2(-0.62, 0.84), Vector2(-0.66, 0.7)], "tw": [0.03, 0.035, 0.02]},
	&"bull": {"len": 1.0, "lh": 0.3, "bh": 0.36, "hump": 0.26, "belly": 0.12, "legw": 1.1, "hx": 0.5, "hy": -0.1, "hs": 0.34, "tilt": -0.2,
		"top": [Vector2(-0.4, 0.3), Vector2(0.05, 0.34), Vector2(0.55, 0.0), Vector2(0.84, -0.06)],
		"bot": [Vector2(0.84, -0.28), Vector2(0.5, -0.34), Vector2(0.0, -0.36), Vector2(-0.4, -0.3)],
		"tail": [Vector2(-0.5, 0.86), Vector2(-0.6, 0.6), Vector2(-0.62, 0.3)], "tw": [0.03, 0.03, 0.05]},
	&"lion": {"len": 1.0, "lh": 0.3, "bh": 0.25, "hump": 0.05, "belly": 0.14, "legw": 1.05, "hx": 0.5, "hy": 0.06, "hs": 0.3, "tilt": -0.08,
		"top": [Vector2(-0.36, 0.26), Vector2(0.1, 0.3), Vector2(0.55, 0.1), Vector2(0.78, 0.04)],
		"bot": [Vector2(0.78, -0.12), Vector2(0.4, -0.26), Vector2(0.0, -0.3), Vector2(-0.36, -0.22)],
		"tail": [Vector2(-0.48, 0.84), Vector2(-0.74, 0.8), Vector2(-0.92, 0.55)], "tw": [0.04, 0.04, 0.09]},
	&"bear": {"len": 0.95, "lh": 0.22, "bh": 0.44, "hump": 0.16, "belly": 0.1, "legw": 1.45, "hx": 0.5, "hy": -0.05, "hs": 0.36, "tilt": -0.2,
		"top": [Vector2(-0.4, 0.32), Vector2(0.1, 0.36), Vector2(0.5, 0.14), Vector2(0.82, 0.0)],
		"bot": [Vector2(0.82, -0.14), Vector2(0.4, -0.28), Vector2(0.0, -0.36), Vector2(-0.4, -0.3)],
		"tail": [Vector2(-0.5, 0.7), Vector2(-0.58, 0.68), Vector2(-0.6, 0.6)], "tw": [0.06, 0.07, 0.03]},
	&"stag": {"len": 1.0, "lh": 0.52, "bh": 0.22, "hump": 0.02, "belly": 0.1, "legw": 0.62, "hx": 0.64, "hy": 0.32, "hs": 0.3, "tilt": 0.2,
		"top": [Vector2(-0.4, 0.2), Vector2(0.0, 0.26), Vector2(0.5, 0.06), Vector2(0.96, -0.02)],
		"bot": [Vector2(0.96, -0.12), Vector2(0.5, -0.16), Vector2(0.0, -0.24), Vector2(-0.4, -0.18)],
		"tail": [Vector2(-0.5, 0.86), Vector2(-0.58, 0.9), Vector2(-0.62, 0.82)], "tw": [0.04, 0.05, 0.02]},
	&"fox": {"len": 0.78, "lh": 0.26, "bh": 0.2, "hump": 0.0, "belly": 0.14, "legw": 0.75, "hx": 0.5, "hy": 0.03, "hs": 0.34, "tilt": -0.1,
		"top": [Vector2(-0.4, 0.24), Vector2(0.05, 0.3), Vector2(0.55, 0.06), Vector2(1.0, 0.02)],
		"bot": [Vector2(1.0, -0.06), Vector2(0.5, -0.16), Vector2(0.0, -0.28), Vector2(-0.4, -0.22)],
		"tail": [Vector2(-0.48, 0.75), Vector2(-0.82, 0.74), Vector2(-1.1, 0.52)], "tw": [0.05, 0.17, 0.02]},
	&"cat": {"len": 0.82, "lh": 0.3, "bh": 0.2, "hump": 0.03, "belly": 0.12, "legw": 0.8, "hx": 0.5, "hy": 0.07, "hs": 0.4, "tilt": -0.05,
		"top": [Vector2(-0.4, 0.3), Vector2(0.05, 0.36), Vector2(0.45, 0.2), Vector2(0.68, 0.06)],
		"bot": [Vector2(0.68, -0.1), Vector2(0.4, -0.26), Vector2(0.0, -0.34), Vector2(-0.4, -0.26)],
		"tail": [Vector2(-0.48, 0.8), Vector2(-0.8, 0.95), Vector2(-0.98, 1.3)], "tw": [0.04, 0.045, 0.03]},
	&"ram": {"len": 0.9, "lh": 0.28, "bh": 0.36, "hump": 0.04, "belly": 0.1, "legw": 0.9, "hx": 0.52, "hy": 0.0, "hs": 0.28, "tilt": -0.12,
		"top": [Vector2(-0.35, 0.26), Vector2(0.05, 0.3), Vector2(0.4, 0.1), Vector2(0.72, -0.04)],
		"bot": [Vector2(0.72, -0.2), Vector2(0.3, -0.28), Vector2(-0.1, -0.3), Vector2(-0.35, -0.22)],
		"tail": [Vector2(-0.5, 0.8), Vector2(-0.58, 0.76), Vector2(-0.6, 0.66)], "tw": [0.04, 0.05, 0.02]},
}


# --- Shared drawing helpers ---

static func _ink_w(px: float) -> float:
	return clampf(px * INK_W_PER_PX, INK_W_MIN, INK_W_MAX)


## A filled polygon with an optional closed ink outline.
static func _poly(s: StageSolids, pts: PackedVector2Array, col: Color, al: float, ink_w := 0.0) -> void:
	if pts.size() < 3 or al <= 0.01:
		return
	var fill := pts
	if Geometry2D.triangulate_polygon(pts).is_empty():
		fill = StageSolids._hull(pts)
	if fill.size() >= 3:
		s.v.draw_colored_polygon(fill, Color(col, col.a * al))
	if ink_w > 0.0:
		var ring := pts.duplicate()
		ring.append(pts[0])
		s.v.draw_polyline(ring, Color(StageSolids._st().ink, INK_ALPHA * al), ink_w)


## A limb polygon along a polyline: perpendicular offsets of `widths` (half widths, px) at each point.
static func limb(pts: PackedVector2Array, widths: PackedFloat32Array) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)])
		var nrm := d.orthogonal().normalized() if d.length() > 0.001 else Vector2.UP
		left.append(pts[i] + nrm * widths[i])
		right.append(pts[i] - nrm * widths[i])
	right.reverse()
	left.append_array(right)
	return left


## Local (forward, up) points, in body lengths, mapped to the screen: origin `o`, `k` = (facing * L, L).
static func _map(o: Vector2, k: Vector2, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(o + Vector2(p.x * k.x, -p.y * k.y))
	return out


static func _p(o: Vector2, k: Vector2, p: Vector2) -> Vector2:
	return o + Vector2(p.x * k.x, -p.y * k.y)


static func _eye(s: StageSolids, at: Vector2, r: float, base: Color, al: float) -> void:
	s.v.draw_circle(at, r, Color(StageSolids._st().ink, al))
	s.v.draw_circle(at + Vector2(-r * 0.3, -r * 0.35), r * EYE_GLINT, Color(StageSolids._st().bone, al))


## The stage's `count` (halves decorative pieces while crowded); a bare StageSolids has none and draws all.
static func _count(s: StageSolids, n: int) -> int:
	return int(s.call("count", n)) if s.has_method("count") else n


static func _tone(base: Color, mix: float) -> Color:
	## 0 = base, 1 = the bone of the style (pale tips, tusks, claws).
	return base.lerp(StageSolids._st().bone, mix)


# --- Prism: a side outline pushed back along the depth vector, so a flat shape becomes a box with three faces ---

## The camera looks down and a little ahead: depth runs up the screen and a bit forward, so the lit top plane and the
## front end of a body show beside its near side.
const DEPTH_SHARE := 0.55
const DEPTH_SHEAR := 0.4
const HEAD_DEPTH := 0.62
const FAR_SHIFT := 0.92
const FRONT_MIX := 0.45
const TOP_NORMAL_Y := -0.3
const RIM_ALPHA := 0.75
const RIM_W := 0.8
## How far the lit top plane goes on toward bone (a top face catches the most light).
const TOP_BRIGHT := 0.18
const PAD_W := 0.052
const PAD_H := 0.016
const PAD_ALPHA := 0.55
const FOOT_SHADOW_W := 0.5
const FOOT_SHADOW_H := 0.12
const FOOT_SHADOW_ALPHA := 0.5
const LEG_SLIVER_X := 0.02
const LEG_SLIVER_Y := 0.03
const LEG_W := 0.056


## `outline` (screen, any winding) extruded by `d` (screen offset toward the far side): the faces the camera sees are
## filled (upward faces `top_col`, forward faces `front_col`, merged in runs), then the near side in `base`.
## A rim highlight runs along the far top edge. Returns nothing; ink only along the outer edges.
static func _prism(s: StageSolids, outline: PackedVector2Array, d: Vector2, base: Color, top_col: Color, front_col: Color,
		al: float, ink: float, rim := true) -> void:
	var n := outline.size()
	if n < 3:
		return
	var area := 0.0
	for i in n:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var sgn := 1.0 if area > 0.0 else -1.0
	var cls: Array = []
	for i in n:
		var e: Vector2 = outline[(i + 1) % n] - outline[i]
		var nrm := Vector2(e.y, -e.x).normalized() * sgn
		if nrm.dot(d) <= 0.02 * d.length():
			cls.append(0)
		elif nrm.y < TOP_NORMAL_Y:
			cls.append(1)
		else:
			cls.append(2)
	var start := 0
	for i in n:
		if cls[i] != cls[(i + n - 1) % n]:
			start = i
			break
	var ic := Color(StageSolids._st().ink, INK_ALPHA * al)
	var i := 0
	while i < n:
		var c: int = cls[(start + i) % n]
		if c == 0:
			i += 1
			continue
		var chain := PackedVector2Array([outline[(start + i) % n]])
		while i < n and cls[(start + i) % n] == c:
			chain.append(outline[(start + i + 1) % n])
			i += 1
		var poly := chain.duplicate()
		var far := PackedVector2Array()
		for j in range(chain.size() - 1, -1, -1):
			poly.append(chain[j] + d)
			far.append(chain[j] + d)
		_poly(s, poly, top_col if c == 1 else front_col, al)
		s.v.draw_polyline(far, ic, ink * 0.85)
		s.v.draw_line(chain[0], chain[0] + d, ic, ink * 0.7)
		s.v.draw_line(chain[chain.size() - 1], chain[chain.size() - 1] + d, ic, ink * 0.7)
		if rim and c == 1:
			var line := PackedVector2Array()
			for pt in chain:
				line.append(pt + d + Vector2(0.0, ink * 0.8))
			s.v.draw_polyline(line, Color(StageSolids._st().bone, RIM_ALPHA * al), ink * RIM_W)
	_poly(s, outline, base, al, ink)


## A flat dark oval on the ground (a contact shadow).
static func _pad(s: StageSolids, at: Vector2, rx: float, ry: float, a: float) -> void:
	s.v.draw_colored_polygon(StageSolids._ell(at, rx, ry, 12), Color(StageSolids._st().ink, a))


# --- Quadruped ---

## A four-legged animal standing (or striding) with its feet at `foot`: `facing` 1 right, -1 left; `size` its length
## in fighter heights; `stride_t` the gait phase in cycles. See the file header for the kinds.
static func quadruped(s: StageSolids, foot: Vector2, facing: float, size: float, kind: StringName, base_color: Color,
		alpha := 1.0, stride_t := 0.0) -> void:
	if alpha <= 0.01 or size <= 0.05:
		return
	var sp: Dictionary = KINDS.get(kind, KINDS[&"wolf"])
	var f := 1.0 if facing >= 0.0 else -1.0
	var L: float = size * FIGHTER_H * float(sp.len)
	var k := Vector2(f * L, L)
	var ink := _ink_w(L)
	var lit := StageSolids.lit_tone(base_color)
	var shade := StageSolids.shade_tone(base_color)
	var deep := StageSolids.shade_tone(shade)
	var lh: float = sp.lh
	var bh: float = float(sp.bh) * BODY_DEEP
	var hump: float = sp.hump
	var top_r := lh + bh * 0.95
	var top_b := lh + bh
	var top_s := lh + bh * (1.0 + hump)
	var dep := bh * DEPTH_SHARE * L
	var D := Vector2(f * dep * DEPTH_SHEAR, -dep)
	var front := base_color.lerp(shade, FRONT_MIX) if f > 0.0 else base_color.lerp(lit, 0.2)
	s.cast(foot + D * 0.4, L * SHADOW_W, (lh + bh) * L * SHADOW_H, alpha)
	_pad(s, foot + D * 0.45 + Vector2(f * -0.04 * L, 0.0), L * FOOT_SHADOW_W, L * FOOT_SHADOW_H, FOOT_SHADOW_ALPHA * alpha)

	# Far legs (up and back, darker), then the tail behind the body.
	for leg in 2:
		_leg(s, foot + D * FAR_SHIFT, k, leg == 0, stride_t + STRIDE_FAR * (1 if leg == 0 else 0), sp, deep, alpha, ink, true)
	var tail_pts: Array = sp.tail
	var tpx := PackedVector2Array()
	for tp: Vector2 in tail_pts:
		tpx.append(_p(foot, k, Vector2(tp.x, tp.y * (lh + bh))) + D * 0.5)
	var tw := PackedFloat32Array()
	for w: float in sp.tw:
		tw.append(w * L)
	_poly(s, limb(tpx, tw), shade, alpha, ink)
	if kind == &"fox":
		var tip := PackedVector2Array([tpx[1].lerp(tpx[2], 0.55), tpx[1].lerp(tpx[2], 0.8), tpx[2]])
		_poly(s, limb(tip, PackedFloat32Array([tw[1] * 0.55, tw[1] * 0.35, 0.5])), _tone(base_color, 0.75), alpha, ink)
	if kind == &"lion" or kind == &"bull":
		s.solid_ball(tpx[2], L * 0.05 * (1.4 if kind == &"lion" else 1.0), shade, alpha)

	# Body: a box-wedge. Near side, shaded belly band, lit back plane, front end.
	var body := [Vector2(-0.5, top_r), Vector2(-0.12, top_b), Vector2(0.2, top_s), Vector2(0.38, top_s - bh * 0.2),
		Vector2(0.4, lh + bh * 0.5), Vector2(0.32, lh + bh * 0.02), Vector2(0.0, lh + bh * float(sp.belly)),
		Vector2(-0.3, lh + bh * (float(sp.belly) + 0.1)), Vector2(-0.52, lh + bh * 0.35)]
	var bpx := _map(foot, k, body)
	_prism(s, bpx, D, base_color, lit.lerp(StageSolids._st().bone, TOP_BRIGHT), front, alpha, ink)
	var bel := [Vector2(0.38, lh + bh * 0.45), Vector2(0.4, lh + bh * 0.5), Vector2(0.32, lh + bh * 0.02), Vector2(0.0, lh + bh * float(sp.belly)),
		Vector2(-0.3, lh + bh * (float(sp.belly) + 0.1)), Vector2(-0.52, lh + bh * 0.35), Vector2(-0.5, lh + bh * (0.35 + BELLY_STRIP)),
		Vector2(-0.3, lh + bh * (float(sp.belly) + 0.1 + BELLY_STRIP)), Vector2(0.0, lh + bh * (float(sp.belly) + BELLY_STRIP)),
		Vector2(0.3, lh + bh * (0.02 + BELLY_STRIP))]
	_poly(s, _map(foot, k, bel), shade, alpha)
	if kind == &"boar":
		for n in _count(s, SPIKE_N):
			var u := (float(n) + 0.5) / SPIKE_N
			var bx := lerpf(-0.42, 0.28, u)
			var by := lerpf(top_r, top_s, u)
			var at := _p(foot, k, Vector2(bx, by)) + D * 0.5
			var sp_pts := PackedVector2Array([at + Vector2(-0.04 * k.x, 0.0), at + Vector2(0.0, -0.09 * L), at + Vector2(0.04 * k.x, 0.0)])
			_poly(s, sp_pts, shade, alpha, ink * 0.7)

	# Near legs in front of the body.
	for leg in 2:
		_leg(s, foot, k, leg == 0, stride_t + (0.0 if leg == 0 else STRIDE_FAR), sp, base_color, alpha, ink, false)

	_head(s, foot, k, kind, sp, top_s, base_color, alpha, ink, L, D * HEAD_DEPTH)


## One leg: `fore` or hind, a polyline of hip, knee (hock) and paw with tapered widths, with a darker far face as thickness.
static func _leg(s: StageSolids, o: Vector2, k: Vector2, fore: bool, phase: float, sp: Dictionary, col: Color, al: float,
		ink: float, far: bool) -> void:
	var lh: float = sp.lh
	var bh: float = float(sp.bh) * BODY_DEEP
	var legw: float = sp.legw
	var sw := sin(TAU * phase)
	var lift := maxf(0.0, cos(TAU * phase)) * LEG_LIFT
	var hip_x := FORE_X if fore else HIND_X
	if far:
		hip_x += 0.06 if fore else 0.05
	var hip := Vector2(hip_x, lh + bh * HIP_IN)
	var pts: Array
	var ws: Array
	var wscale := LEG_W * legw
	if fore:
		pts = [hip, Vector2(hip_x + sw * LEG_REACH * 0.4 + 0.01, lh * 0.5), Vector2(hip_x + sw * LEG_REACH, lift + 0.012), Vector2(hip_x + sw * LEG_REACH + 0.05, lift)]
		ws = [wscale * 2.0, wscale * 1.1, wscale * 0.95, wscale * 1.0]
	else:
		pts = [hip, Vector2(hip_x + 0.07 + sw * LEG_REACH * 0.3, lh * 0.55), Vector2(hip_x - 0.03 + sw * LEG_REACH * 0.7, lh * 0.3),
			Vector2(hip_x + sw * LEG_REACH, lift + 0.012), Vector2(hip_x + sw * LEG_REACH + 0.05, lift)]
		ws = [wscale * 2.5, wscale * 1.5, wscale * 0.9, wscale * 0.95, wscale * 1.0]
	var px := _map(o, k, pts)
	var wd := PackedFloat32Array()
	for w: float in ws:
		wd.append(w * absf(k.y))
	var L := absf(k.y)
	var sgn := signf(k.x)
	# The leg's far face: the same post pushed up and back, darker.
	var poly := limb(px, wd)
	var back := PackedVector2Array()
	for pt in poly:
		back.append(pt + Vector2(sgn * LEG_SLIVER_X * L, -LEG_SLIVER_Y * L))
	_poly(s, back, StageSolids.shade_tone(col), al, ink)
	_poly(s, poly, col, al, ink)
	# A lit strip on the near post's front edge and the dark paw pad on the floor.
	if not far:
		var edge := PackedVector2Array([px[0], px[1], px[2]])
		_poly(s, limb(edge, PackedFloat32Array([wd[0] * 0.35, wd[1] * 0.3, wd[2] * 0.3])), StageSolids.lit_tone(col), al)
	var toe := px[px.size() - 1]
	if lift < 0.03:
		_pad(s, toe + Vector2(-sgn * 0.02 * L, 0.012 * L), L * PAD_W, L * PAD_H, PAD_ALPHA * al)


static func _head(s: StageSolids, o: Vector2, k: Vector2, kind: StringName, sp: Dictionary, top_s: float, base: Color,
		al: float, ink: float, L: float, hd: Vector2) -> void:
	var lit := StageSolids.lit_tone(base)
	var shade := StageSolids.shade_tone(base)
	var f := signf(k.x)
	var front := base.lerp(shade, FRONT_MIX) if f > 0.0 else base.lerp(lit, 0.2)
	var hc := Vector2(sp.hx, top_s + float(sp.hy))
	var hs: float = float(sp.hs) * HEAD_BIG
	var rot: float = sp.tilt
	var hp := func(u: float, w: float) -> Vector2:
		var q := Vector2(u, w).rotated(-rot) * hs
		return _p(o, k, hc + q)
	var hpf := func(u: float, w: float) -> Vector2:
		return hp.call(u, w) + hd * 0.9
	var top: Array = sp.top
	var bot: Array = sp.bot
	var side := PackedVector2Array()
	for p: Vector2 in top:
		side.append(hp.call(p.x, p.y))
	for p: Vector2 in bot:
		side.append(hp.call(p.x, p.y))

	# Mane behind the head (lion): a faceted collar, dark behind, lit in front.
	if kind == &"lion":
		var ring := PackedVector2Array()
		var inner := PackedVector2Array()
		var n: int = _count(s, MANE_FACETS)
		for i in n:
			var a: float = TAU * float(i) / n
			var rr := 1.0 + 0.22 * (1.0 if i % 2 == 0 else 0.0)
			ring.append(hp.call(cos(a) * 1.05 * rr - 0.15, sin(a) * 0.95 * rr) + hd * 0.8)
			inner.append(hp.call(cos(a) * 0.78 - 0.1, sin(a) * 0.7))
		_poly(s, ring, StageSolids.shade_tone(_tone(base, 0.0).lerp(StageSolids._st().grace_dark, 0.4)), al, ink)
		_poly(s, inner, base.lerp(StageSolids._st().grace_dark, 0.3), al)
	# Neck: a short prism with a lit top.
	var nk := PackedVector2Array([_p(o, k, Vector2(0.1, top_s - 0.02)), hp.call(-0.35, 0.3), hp.call(-0.35, -0.25), _p(o, k, Vector2(0.34, top_s * 0.62))])
	_prism(s, nk, hd * 1.1, base, lit, front, al, ink * 0.8, false)

	# Far ear or horn layer, behind and above.
	_head_back(s, hpf, kind, base, al, ink, hs, L, o, k)
	_prism(s, side, hd, base, lit.lerp(StageSolids._st().bone, TOP_BRIGHT), front, al, ink)
	# Shaded jaw.
	var jw := PackedVector2Array()
	for p: Vector2 in bot:
		jw.append(hp.call(p.x, p.y))
	for i in range(bot.size() - 1, -1, -1):
		var p: Vector2 = bot[i]
		jw.append(hp.call(p.x, p.y + HEAD_BAND * 0.9))
	_poly(s, jw, shade, al)
	# Eye and nose.
	var nose: Vector2 = hp.call((top[top.size() - 1] as Vector2).x - 0.04, (top[top.size() - 1] as Vector2).y - 0.02)
	s.v.draw_circle(nose, maxf(1.2, hs * L * 0.07), Color(StageSolids._st().ink, al))
	_eye(s, hp.call(0.2, 0.12), maxf(1.2, hs * L * EYE_R * 2.2), base, al)
	_head_front(s, hp, kind, base, al, ink, hs, L, o, k)


static func _head_back(s: StageSolids, hp: Callable, kind: StringName, base: Color, al: float, ink: float, hs: float, L: float,
		o: Vector2, k: Vector2) -> void:
	var lit := StageSolids.lit_tone(base)
	var shade := StageSolids.shade_tone(base)
	var far_ear := func(tip: Vector2, w: float, root: Vector2, col: Color) -> void:
		_poly(s, PackedVector2Array([hp.call(root.x - w, root.y), hp.call(tip.x, tip.y), hp.call(root.x + w, root.y)]), col, al, ink * 0.8)
	match kind:
		&"wolf", &"hound":
			if kind == &"wolf":
				far_ear.call(Vector2(-0.28, 0.9), 0.15, Vector2(-0.2, 0.25), shade)
			else:
				_poly(s, PackedVector2Array([hp.call(-0.2, 0.25), hp.call(-0.4, -0.15), hp.call(-0.3, -0.5), hp.call(0.0, -0.1)]), shade, al, ink * 0.8)
		&"fox":
			far_ear.call(Vector2(-0.22, 1.1), 0.17, Vector2(-0.18, 0.25), shade)
		&"lion":
			pass
		&"cat":
			far_ear.call(Vector2(-0.3, 0.85), 0.15, Vector2(-0.2, 0.25), shade)
		&"bull":
			_horn(s, hp, Vector2(-0.2, 0.25), [Vector2(-0.4, 0.55), Vector2(-0.25, 0.85), Vector2(0.15, 1.05)], 0.1, shade, al, ink)
		&"ram":
			_ram_horn(s, hp, shade, al, ink, true)
		&"stag":
			_antlers(s, hp, lit, al, ink, hs, true)
		&"bear", &"boar":
			far_ear.call(Vector2(-0.3, 0.6), 0.14, Vector2(-0.22, 0.28), shade)


static func _head_front(s: StageSolids, hp: Callable, kind: StringName, base: Color, al: float, ink: float, hs: float, L: float,
		o: Vector2, k: Vector2) -> void:
	var lit := StageSolids.lit_tone(base)
	var shade := StageSolids.shade_tone(base)
	var ear := func(tip: Vector2, w: float, root: Vector2, col: Color) -> void:
		_poly(s, PackedVector2Array([hp.call(root.x - w, root.y), hp.call(tip.x, tip.y), hp.call(root.x + w, root.y)]), col, al, ink)
	match kind:
		&"wolf":
			ear.call(Vector2(-0.02, 0.95), 0.16, Vector2(0.05, 0.28), base)
		&"hound":
			_poly(s, PackedVector2Array([hp.call(0.0, 0.28), hp.call(-0.15, -0.05), hp.call(-0.05, -0.5), hp.call(0.2, -0.05)]), base.lerp(StageSolids.shade_tone(base), 0.5), al, ink)
		&"fox":
			ear.call(Vector2(0.02, 1.15), 0.18, Vector2(0.08, 0.28), base)
			ear.call(Vector2(0.03, 0.85), 0.07, Vector2(0.07, 0.28), StageSolids.shade_tone(base))
		&"lion":
			ear.call(Vector2(0.0, 0.62), 0.14, Vector2(0.0, 0.34), base)
		&"cat":
			ear.call(Vector2(0.0, 0.95), 0.16, Vector2(0.05, 0.28), base)
		&"boar":
			ear.call(Vector2(-0.12, 0.72), 0.14, Vector2(-0.02, 0.3), base)
			var tusk := _tone(base, 0.8)
			_horn(s, hp, Vector2(0.78, -0.2), [Vector2(0.9, -0.1), Vector2(0.98, 0.18), Vector2(0.94, 0.52)], 0.07, tusk, al, ink)
		&"bull":
			_horn(s, hp, Vector2(-0.05, 0.3), [Vector2(-0.2, 0.6), Vector2(-0.05, 0.9), Vector2(0.4, 1.08)], 0.11, _tone(base, 0.65), al, ink)
			ear.call(Vector2(-0.38, 0.45), 0.1, Vector2(-0.3, 0.2), shade)
		&"bear":
			s.solid_ball(hp.call(0.0, 0.42), maxf(2.0, hs * L * 0.22), base, al)
		&"ram":
			_ram_horn(s, hp, _tone(base, 0.55), al, ink, false)
		&"stag":
			ear.call(Vector2(-0.3, 0.55), 0.13, Vector2(-0.05, 0.24), base)
			_antlers(s, hp, _tone(base, 0.6), al, ink, hs, false)


## A tapered horn / tusk along a curve starting at `root` (head coordinates), `w` its base half width (head units).
static func _horn(s: StageSolids, hp: Callable, root: Vector2, pts: Array, w: float, col: Color, al: float, ink: float) -> void:
	var line := PackedVector2Array([hp.call(root.x, root.y)])
	for p: Vector2 in pts:
		line.append(hp.call(p.x, p.y))
	var px_w: float = w * hp.call(1.0, 0.0).distance_to(hp.call(0.0, 0.0))
	var ws := PackedFloat32Array()
	for i in line.size():
		ws.append(px_w * (1.0 - float(i) / line.size()) + 0.4)
	_poly(s, limb(line, ws), col, al, ink * 0.8)
	var lit_line := PackedVector2Array([line[0], line[1], line[2]])
	_poly(s, limb(lit_line, PackedFloat32Array([ws[0] * 0.4, ws[1] * 0.4, ws[2] * 0.35])), StageSolids.lit_tone(col), al)


## A ram's curled horn: a thick arc round the ear, a ring of tapered segments (near and far).
static func _ram_horn(s: StageSolids, hp: Callable, col: Color, al: float, ink: float, far: bool) -> void:
	var line := PackedVector2Array()
	var ws := PackedFloat32Array()
	var n := 9
	var unit: float = hp.call(1.0, 0.0).distance_to(hp.call(0.0, 0.0))
	var cx := -0.2 if far else -0.05
	var cy := 0.15
	for i in n:
		var a := lerpf(0.3, 4.6, float(i) / (n - 1))
		var r := lerpf(0.62, 0.2, float(i) / (n - 1))
		line.append(hp.call(cx + cos(a + PI * 0.5) * r * 0.9, cy + sin(a + PI * 0.5) * r - 0.02))
		ws.append(unit * lerpf(0.2, 0.06, float(i) / (n - 1)))
	_poly(s, limb(line, ws), col, al, ink * 0.8)
	if not far:
		var sub := PackedVector2Array([line[0], line[1], line[2], line[3]])
		_poly(s, limb(sub, PackedFloat32Array([ws[0] * 0.45, ws[1] * 0.45, ws[2] * 0.4, ws[3] * 0.35])), StageSolids.lit_tone(col), al)


## Antlers: a main beam with tines, antler tone; `far` is the dim one behind.
static func _antlers(s: StageSolids, hp: Callable, col: Color, al: float, ink: float, hs: float, far: bool) -> void:
	var c := StageSolids.shade_tone(col) if far else col
	var dx := -0.18 if far else 0.0
	var beam: Array = [Vector2(0.0 + dx, 0.25), Vector2(-0.15 + dx, 0.9), Vector2(-0.45 + dx, 1.55), Vector2(-0.35 + dx, 2.2)]
	var unit: float = hp.call(1.0, 0.0).distance_to(hp.call(0.0, 0.0))
	var bpx := PackedVector2Array()
	for p: Vector2 in beam:
		bpx.append(hp.call(p.x, p.y))
	_poly(s, limb(bpx, PackedFloat32Array([unit * 0.14, unit * 0.11, unit * 0.09, unit * 0.055])), c, al, ink * 0.8)
	var tines := [[0, 1, Vector2(0.25, 0.4)], [1, 2, Vector2(0.4, 0.5)], [2, 3, Vector2(0.4, 0.45)]]
	for t in tines:
		if not far or int(t[0]) != 1:
			var a: Vector2 = bpx[int(t[1])]
			var b: Vector2 = a + (hp.call(t[2].x, t[2].y) - hp.call(0.0, 0.0))
			_poly(s, limb(PackedVector2Array([a, b]), PackedFloat32Array([unit * 0.075, 0.5])), c, al, ink * 0.7)


# --- Bird ---

const FLAP_AMP := 0.95
const FLAP_DOWN := 0.5
const WING_NEAR_Y := 0.6
const WING_FAR_Y := 0.6
const WING_RAISE := 0.8
## Birds draw this much bigger than their size says (a bird reads from its wings).
const BIRD_BIG := 1.3
const BODY_SHADOW := 0.55
const FEATHER_PUSH := 0.1
const BEAK_INK := 0.8
## A wing's thickness (share of the bird length) and the body's depth share.
const WING_THICK := 0.045
const BIRD_DEPTH := 0.62
const BAND_N := 2

# Per kind: bl body length (x size unit), bd depth, hr head radius, nk neck (forward, up), span, chord, sweep (wing tip drawn back
# by this share of the span), tail length, tail fan half width, beak length, beak hook (down), feather points on the trailing edge.
const BIRDS := {
	&"falcon": {"bl": 0.62, "bd": 0.2, "hr": 0.085, "nk": Vector2(0.06, 0.03), "span": 1.15, "chord": 0.36, "sweep": 0.62, "tail": 0.34, "fan": 0.09, "beak": 0.09, "hook": 0.05, "feathers": 2, "notch": 0.05, "tailk": "bands", "bk": 0.8},
	&"raven": {"bl": 0.6, "bd": 0.22, "hr": 0.095, "nk": Vector2(0.06, 0.03), "span": 1.05, "chord": 0.66, "sweep": 0.3, "tail": 0.3, "fan": 0.1, "beak": 0.16, "hook": 0.03, "feathers": 5, "notch": 0.13, "tailk": "wedge", "bk": 1.6},
	&"eagle": {"bl": 0.74, "bd": 0.24, "hr": 0.1, "nk": Vector2(0.08, 0.04), "span": 1.4, "chord": 0.7, "sweep": 0.26, "tail": 0.34, "fan": 0.11, "beak": 0.13, "hook": 0.07, "feathers": 5, "notch": 0.2, "tailk": "fan", "bk": 1.2},
	&"owl": {"bl": 0.5, "bd": 0.34, "hr": 0.16, "nk": Vector2(0.03, 0.04), "span": 0.95, "chord": 0.52, "sweep": 0.2, "tail": 0.2, "fan": 0.1, "beak": 0.05, "hook": 0.03, "feathers": 4, "notch": 0.12, "tailk": "fan", "bk": 1.0},
	&"crane": {"bl": 0.7, "bd": 0.16, "hr": 0.06, "nk": Vector2(0.22, 0.36), "span": 1.4, "chord": 0.4, "sweep": 0.32, "tail": 0.2, "fan": 0.06, "beak": 0.2, "hook": 0.0, "feathers": 5, "notch": 0.16, "tailk": "fan", "bk": 0.6},
	&"phoenix": {"bl": 0.7, "bd": 0.22, "hr": 0.09, "nk": Vector2(0.1, 0.07), "span": 1.4, "chord": 0.58, "sweep": 0.3, "tail": 0.5, "fan": 0.08, "beak": 0.1, "hook": 0.04, "feathers": 5, "notch": 0.18, "tailk": "fan", "bk": 1.0},
}


## A bird in the air at `pos` (body centre), the floor point under it `ground`; `facing` 1 right, -1 left; `size` its
## length in fighter heights; `flap_t` the wing phase in cycles. The shadow on `ground` shrinks with the height.
static func bird(s: StageSolids, pos: Vector2, ground: Vector2, facing: float, size: float, kind: StringName, base_color: Color,
		alpha := 1.0, flap_t := 0.0) -> void:
	if alpha <= 0.01 or size <= 0.05:
		return
	var sp: Dictionary = BIRDS.get(kind, BIRDS[&"falcon"])
	var f := 1.0 if facing >= 0.0 else -1.0
	var B := size * FIGHTER_H * BIRD_BIG
	var ink := _ink_w(B)
	var lit := StageSolids.lit_tone(base_color)
	var shade := StageSolids.shade_tone(base_color)
	var st := StageSolids._st()
	var height := maxf(0.0, ground.y - pos.y)
	s.drop_shadow(ground, height, B * float(sp.span) * BODY_SHADOW, alpha)
	var bl: float = sp.bl
	var bd: float = sp.bd
	var bdep := bd * B * BIRD_DEPTH
	var bD := Vector2(f * bdep * DEPTH_SHEAR, -bdep)
	var at := func(p: Vector2) -> Vector2:
		return pos + Vector2(p.x * f, -p.y) * B
	var phi := sin(TAU * flap_t) * FLAP_AMP
	var shoulder: Vector2 = at.call(Vector2(bl * 0.1, bd * 0.35))

	# Legs: crane trails long ones, the others tuck small talons.
	if kind == &"crane":
		for j in 2:
			var hip: Vector2 = at.call(Vector2(-0.15 - 0.04 * j, -bd * 0.4))
			var foot_p: Vector2 = at.call(Vector2(-0.75 - 0.05 * j, -bd * 0.6 - 0.04 * j))
			_poly(s, limb(PackedVector2Array([hip, hip.lerp(foot_p, 0.5) + Vector2(0, 2), foot_p]), PackedFloat32Array([B * 0.018, B * 0.012, B * 0.008])), shade, alpha, ink * 0.6)
	else:
		for j in 2:
			var hip: Vector2 = at.call(Vector2(0.0 - 0.05 * j, -bd * 0.45))
			var claw: Vector2 = at.call(Vector2(0.06 - 0.05 * j, -bd * 0.45 - 0.09))
			_poly(s, limb(PackedVector2Array([hip, claw]), PackedFloat32Array([B * 0.025, B * 0.012])), _tone(base_color, 0.4).darkened(0.2), alpha, ink * 0.6)

	# Far wing, tail, body, near wing, neck and head.
	_wing(s, shoulder + bD * 0.8, f, B, sp, phi, true, base_color, alpha, ink, kind)
	_tail(s, at, B, sp, base_color, alpha, ink, kind, bD)
	var body := [Vector2(bl * 0.55, bd * 0.15), Vector2(bl * 0.3, bd * 0.55), Vector2(-bl * 0.1, bd * 0.5), Vector2(-bl * 0.5, bd * 0.12),
		Vector2(-bl * 0.55, -bd * 0.12), Vector2(-bl * 0.1, -bd * 0.5), Vector2(bl * 0.35, -bd * 0.4)]
	var bpx := PackedVector2Array()
	for p: Vector2 in body:
		bpx.append(at.call(p))
	var front_c := base_color.lerp(shade, FRONT_MIX) if f > 0.0 else base_color.lerp(lit, 0.2)
	_prism(s, bpx, bD, base_color, lit.lerp(st.bone, TOP_BRIGHT), front_c, alpha, ink)
	_poly(s, PackedVector2Array([bpx[3], bpx[4], bpx[5], bpx[6], bpx[0], at.call(Vector2(bl * 0.3, -bd * 0.1)), at.call(Vector2(-bl * 0.1, -bd * 0.18)), at.call(Vector2(-bl * 0.4, -bd * 0.02))]), shade, alpha)
	if kind == &"owl" or kind == &"eagle" or kind == &"phoenix":
		var breast := PackedVector2Array([at.call(Vector2(bl * 0.5, -bd * 0.05)), at.call(Vector2(bl * 0.3, -bd * 0.4)), at.call(Vector2(-bl * 0.05, -bd * 0.4)), at.call(Vector2(bl * 0.1, bd * 0.0))])
		_poly(s, breast, _tone(base_color, 0.35) if kind != &"phoenix" else st.grace, alpha)

	var nk: Vector2 = sp.nk
	var head_c: Vector2 = at.call(Vector2(bl * 0.5 + nk.x, bd * 0.3 + nk.y))
	var hr: float = float(sp.hr) * B
	if nk.y > 0.15:
		var neck := PackedVector2Array([at.call(Vector2(bl * 0.4, bd * 0.2)), at.call(Vector2(bl * 0.5 + nk.x * 0.3, nk.y * 0.45)), head_c])
		_poly(s, limb(neck, PackedFloat32Array([B * 0.045, B * 0.025, B * 0.022])), base_color, alpha, ink)
	_head_bird(s, head_c, f, hr, B, sp, base_color, alpha, ink, kind)
	_wing(s, shoulder, f, B, sp, phi, false, base_color, alpha, ink, kind)


## A convex-safe polygon: triangles from `center` over `ring` in order, with an ink outline round the ring.
static func _fan(s: StageSolids, center: Vector2, ring: PackedVector2Array, col: Color, al: float, ink: float) -> void:
	for j in ring.size() - 1:
		s.v.draw_colored_polygon(PackedVector2Array([center, ring[j], ring[j + 1]]), Color(col, col.a * al))
	var line := PackedVector2Array([center])
	line.append_array(ring)
	line.append(center)
	s.v.draw_polyline(line, Color(StageSolids._st().ink, INK_ALPHA * al), ink)


static func _tail(s: StageSolids, at: Callable, B: float, sp: Dictionary, base: Color, al: float, ink: float, kind: StringName, bd: Vector2) -> void:
	var bl: float = sp.bl
	var tl: float = sp.tail
	var fan: float = sp.fan
	var root: float = -bl * 0.45
	var pts: Array
	match str(sp.tailk):
		"wedge":
			pts = [Vector2(root, 0.035), Vector2(root - tl * 0.7, fan * 1.1), Vector2(root - tl * 1.25, 0.0), Vector2(root - tl * 0.7, -fan * 0.9), Vector2(root, -0.035)]
		"bands":
			pts = [Vector2(root, 0.035), Vector2(root - tl, fan * 1.1), Vector2(root - tl * 1.05, -fan * 0.9), Vector2(root, -0.035)]
		_:
			pts = [Vector2(root, 0.03), Vector2(root - tl, fan * 1.3), Vector2(root - tl * 1.1, fan * 0.3), Vector2(root - tl * 1.05, -fan * 0.7), Vector2(root, -0.03)]
	var px := PackedVector2Array()
	for p: Vector2 in pts:
		px.append(at.call(p) + bd * 0.5)
	var sh := StageSolids.shade_tone(base)
	var td := Vector2(bd.x * 0.35, bd.y * 0.35)
	_prism(s, px, td, sh, StageSolids.lit_tone(base), sh, al, ink, false)
	_poly(s, PackedVector2Array([px[0], px[1], at.call(Vector2(root - tl * 0.6, fan * 0.35)) + bd * 0.5, px[px.size() - 1]]), base, al)
	if str(sp.tailk) == "bands":
		for j in BAND_N:
			var u := (float(j) + 1.0) / (BAND_N + 1.0)
			var a0: Vector2 = px[0].lerp(px[1], u)
			var b0: Vector2 = px[px.size() - 1].lerp(px[px.size() - 2], u)
			s.v.draw_line(a0, b0, Color(StageSolids._st().ink, 0.75 * al), maxf(1.4, ink * 1.3))
	if kind == &"phoenix":
		for j in 3:
			var y0 := (float(j) - 1.0) * 0.05
			var ln := PackedVector2Array([at.call(Vector2(root, y0)), at.call(Vector2(root - tl * 0.8, y0 * 3.0 - 0.06)), at.call(Vector2(root - tl * 1.5, y0 * 5.0 - 0.17 + 0.05 * j)), at.call(Vector2(root - tl * 2.0, y0 * 6.0 - 0.1))])
			var col := StageSolids._st().grace if j != 1 else StageSolids._st().health.lerp(StageSolids._st().grace, 0.3)
			_poly(s, limb(ln, PackedFloat32Array([B * 0.03, B * 0.045, B * 0.04, B * 0.006])), col.lerp(base, 0.3), al, ink * 0.8)


static func _head_bird(s: StageSolids, c: Vector2, f: float, hr: float, B: float, sp: Dictionary, base: Color, al: float, ink: float, kind: StringName) -> void:
	var st := StageSolids._st()
	var lit := StageSolids.lit_tone(base)
	var shade := StageSolids.shade_tone(base)
	var head_col := base
	if kind == &"eagle":
		head_col = _tone(base, 0.55)
	var h := func(u: float, w: float) -> Vector2:
		return c + Vector2(u * f, -w) * hr
	var skull := PackedVector2Array([h.call(-1.0, 0.1), h.call(-0.5, 0.95), h.call(0.4, 1.0), h.call(1.0, 0.35), h.call(0.9, -0.5), h.call(0.2, -1.0), h.call(-0.7, -0.7)])
	if kind == &"phoenix":
		for j in 3:
			var cr := PackedVector2Array([h.call(-0.7 + 0.35 * j, 0.7), h.call(-1.5 + 0.1 * j, 2.0 + 0.4 * j), h.call(-0.2 + 0.35 * j, 0.9)])
			_poly(s, cr, st.grace, al, ink * 0.7)
	if kind == &"owl":
		_poly(s, PackedVector2Array([h.call(-0.8, 0.6), h.call(-0.7, 1.7), h.call(-0.2, 0.9)]), shade, al, ink * 0.8)
		_poly(s, PackedVector2Array([h.call(0.2, 0.9), h.call(0.7, 1.7), h.call(0.8, 0.5)]), base, al, ink * 0.8)
	var hdp := hr * 0.55
	_prism(s, skull, Vector2(f * hdp * DEPTH_SHEAR, -hdp), head_col, StageSolids.lit_tone(head_col).lerp(st.bone, TOP_BRIGHT), head_col.lerp(StageSolids.shade_tone(head_col), FRONT_MIX) if f > 0.0 else head_col, al, ink)
	_poly(s, PackedVector2Array([skull[4], skull[5], skull[6], h.call(-0.3, -0.35), h.call(0.5, -0.3)]), StageSolids.shade_tone(head_col), al)
	var bk: float = float(sp.beak) * B
	var hook: float = float(sp.hook) * B
	var beak_col := _tone(st.grace, 0.0).lerp(base, 0.15)
	if kind == &"raven":
		beak_col = StageSolids.shade_tone(base)
	if kind == &"owl":
		beak_col = _tone(st.grace_dark, 0.0)
	var b0 := c + Vector2(f * hr * 0.75, -hr * 0.25)
	var tip := b0 + Vector2(f * bk, hook)
	var bt: float = float(sp.bk)
	var upper := PackedVector2Array([b0 + Vector2(0, -hr * 0.3 * bt), tip, b0 + Vector2(f * bk * 0.2, hr * 0.25 * bt + hook * 0.2) if hook > 0.0 else b0 + Vector2(f * bk * 0.2, hr * 0.15 * bt), b0 + Vector2(0, hr * 0.25 * bt)])
	_poly(s, upper, beak_col, al, ink * BEAK_INK)
	_poly(s, PackedVector2Array([upper[0], upper[1], b0 + Vector2(f * bk * 0.5, -hr * 0.05)]), StageSolids.lit_tone(beak_col), al)
	var eye_at: Vector2 = h.call(0.32, 0.15)
	if kind == &"owl":
		s.v.draw_circle(c + Vector2(f * hr * 0.5, -hr * 0.1), hr * 0.5, Color(_tone(base, 0.5), al))
		s.v.draw_circle(c + Vector2(f * hr * 0.5, -hr * 0.1), hr * 0.34, Color(st.grace, al))
		s.v.draw_circle(c + Vector2(f * hr * 0.55, -hr * 0.1), hr * 0.16, Color(st.ink, al))
	else:
		_eye(s, eye_at, maxf(1.3, hr * 0.2), base, al)
	if kind == &"crane":
		_poly(s, PackedVector2Array([h.call(0.2, 0.95), h.call(0.9, 0.55), h.call(0.5, 0.2)]), st.health, al)


## One wing: far (behind the body, drawn up the screen) or near (in front, down the screen). A thick slab: the leading
## edge shows its thickness, the leading half of the upper face is lit, the trailing edge is fingered feathers.
static func _wing(s: StageSolids, root: Vector2, f: float, B: float, sp: Dictionary, phi: float, far: bool, base: Color, al: float, ink: float, kind: StringName) -> void:
	var span: float = float(sp.span) * B * 0.5
	var chord: float = float(sp.chord) * B
	var sweep: float = sp.sweep
	var vy := (-WING_FAR_Y * cos(phi) - WING_RAISE * sin(phi)) if far else (WING_NEAR_Y * cos(phi) - WING_RAISE * sin(phi))
	vy = clampf(vy, -1.0, 1.0)
	var vx := -sweep * (1.0 - 0.4 * absf(vy))
	var tip := root + Vector2(vx * f * span, vy * span)
	var axis := (tip - root).normalized()
	var lead_root := root + Vector2(chord * f * 0.12, 0.0)
	var lead_mid := root.lerp(tip, 0.5) + Vector2(chord * f * 0.12, 0.0)
	var trail_root := root + Vector2(-chord * f * 0.9, chord * 0.08)
	var tone := StageSolids.shade_tone(base) if far else base
	var nf: int = sp.feathers
	var notch: float = sp.notch
	var outline := PackedVector2Array([lead_root, lead_mid, tip])
	for j in nf:
		var u := (float(j) + 1.0) / (nf + 1)
		var edge := tip.lerp(trail_root, u)
		var nxt := tip.lerp(trail_root, (float(j) + 1.6) / (nf + 1))
		outline.append(edge - axis * chord * notch)
		outline.append(nxt.lerp(edge, 0.3) + axis * chord * FEATHER_PUSH * 0.6 + Vector2(-f * chord * FEATHER_PUSH * 0.5, 0.0))
	outline.append(trail_root)
	outline.append(root + Vector2(-chord * f * 0.35, 0.0))
	var t := B * WING_THICK
	var lit_tone := StageSolids.lit_tone(tone).lerp(StageSolids._st().bone, TOP_BRIGHT * 0.5)
	_prism(s, outline, Vector2(f * t * DEPTH_SHEAR, -t), StageSolids.shade_tone(tone).lerp(tone, 0.35), lit_tone, StageSolids.shade_tone(tone), al, ink)
	# The leading half of the upper face, lit, and the spar.
	var half := PackedVector2Array([lead_root, lead_mid, tip, tip.lerp(trail_root, 0.35) - axis * chord * 0.05, root + Vector2(-chord * f * 0.15, 0.0)])
	_poly(s, half, StageSolids.lit_tone(tone), al * (0.7 if far else 1.0))
	var ic := Color(StageSolids._st().ink, 0.8 * al)
	s.v.draw_line(root, tip, ic, ink)
	for j in nf:
		var edge_p: Vector2 = outline[3 + j * 2]
		s.v.draw_line(root.lerp(tip, 0.25 + 0.5 * float(j) / nf), edge_p, Color(StageSolids._st().ink, 0.18 * al), 1.0)
	s.v.draw_polyline(PackedVector2Array([lead_root, lead_mid, tip]), Color(StageSolids._st().bone, RIM_ALPHA * al * (0.5 if far else 1.0)), ink * RIM_W)


# --- Serpent ---

const SERP_SEG_PER_WIDTH := 0.6
const SERP_SEG_MIN := 10
const SERP_SEG_MAX := 36
const SERP_TAIL_W := 0.1
const SERP_TAIL_FULL := 0.42
const SERP_NECK_W := 0.22
const SERP_LIT_EDGE := -0.3
const SERP_MID_EDGE := -0.3
const SERP_SPIKE := 0.95
## The belly wall's depth (share of the local width), and how far each segment reaches into its neighbour.
const SERP_WALL := 0.4
const SERP_HEAD_DEPTH := 0.6
const WING_SLAB := 0.3
const SERP_OVERLAP := 0.12
const SERP_SPIKE_EVERY := 2
const SERP_HEAD_LEN := 1.7
const SERP_HEAD_W := 0.62
const SERP_HORN := 2.0
const SERP_LIFT := 0.55
const SERP_WING := 3.4
const SERP_WING_AT := 0.72
## How far a bat wing's membrane scallops reach from the wrist to the line between two finger tips.
const WING_SCALLOP := 0.55
## The far wing leans back where the near one leans forward (negative), so the two read as a V.
const WING_FAR_LEAN := 0.8
const SERP_KINDS := {
	&"snake": {"w": 1.0, "head": 1.0, "horn": 0.0, "spikes": false, "wings": false, "jaw": 0.1},
	&"wyrm": {"w": 1.0, "head": 1.5, "horn": 1.0, "spikes": true, "wings": false, "jaw": 0.25},
	&"dragon": {"w": 1.0, "head": 1.85, "horn": 1.3, "spikes": true, "wings": true, "jaw": 0.4},
}


## A serpent along the screen polyline `points` (tail first, head at the last point): `width` is its thickest body
## in px. Far loops draw behind and near loops in front (by screen height); the lit back faces the light.
static func serpent(s: StageSolids, points: PackedVector2Array, width: float, kind: StringName, base_color: Color, alpha := 1.0) -> void:
	if alpha <= 0.01 or points.size() < 2 or width < 2.0:
		return
	var sp: Dictionary = SERP_KINDS.get(kind, SERP_KINDS[&"snake"])
	var st := StageSolids._st()
	var ink := _ink_w(width * 3.0)
	var lit := StageSolids.lit_tone(base_color)
	var shade := StageSolids.shade_tone(base_color)
	var light := StageSolids.light_dir()
	# Resample to equal steps along the path.
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var n := clampi(int(total / (width * SERP_SEG_PER_WIDTH)), SERP_SEG_MIN, SERP_SEG_MAX)
	var P := PackedVector2Array()
	for i in n + 1:
		P.append(_along(points, total * float(i) / n))
	var W := PackedFloat32Array()
	for i in n + 1:
		var u := float(i) / n
		var grow := smoothstep(0.0, SERP_TAIL_FULL, u)
		var neck := smoothstep(0.7, 0.97, u)
		W.append(width * 0.5 * (lerpf(SERP_TAIL_W, 1.0, grow)) * (1.0 - SERP_NECK_W * neck))
	# Shadow under the low parts.
	var lowp := PackedVector2Array()
	for i in n + 1:
		lowp.append(P[i] + Vector2(0.0, width * SERP_LIFT * 0.9) + st.shadow_dir * width * 0.25)
	var sw := PackedFloat32Array()
	for i in n + 1:
		sw.append(W[i] * 0.9)
	s.v.draw_colored_polygon(limb(lowp, sw), Color(st.ink, st.shadow_alpha * 0.5 * alpha))
	var items: Array = []
	for i in n:
		items.append({"y": (P[i].y + P[i + 1].y) * 0.5, "seg": i})
	var head_dir := (P[n] - P[n - 1]).normalized()
	items.append({"y": P[n].y + 0.001, "head": true})
	var wing_i := clampi(int(n * SERP_WING_AT), 1, n - 1)
	items.sort_custom(func(a, b): return a.y < b.y)
	if sp.wings:
		_dragon_wing(s, P[wing_i], width, base_color, alpha, ink, true, head_dir)
	for it in items:
		if it.has("head"):
			_serpent_head(s, P[n], head_dir, W[n], width, sp, base_color, alpha, ink, kind)
			continue
		var i: int = it.seg
		var a := P[i]
		var b := P[i + 1]
		var d := (b - a)
		var nrm := d.orthogonal().normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var wa := W[i]
		var wb := W[i + 1]
		var drop := Vector2(0.0, (wa + wb) * SERP_WALL)
		var ex := d * SERP_OVERLAP
		var a2 := a - ex
		var b2 := b + ex
		var q := func(e0: float, e1: float) -> PackedVector2Array:
			return PackedVector2Array([a2 + nrm * wa * e0, b2 + nrm * wb * e0, b2 + nrm * wb * e1, a2 + nrm * wa * e1])
		# The belly wall under the near edge, the three strips of the back, then the rim and the segment line.
		var wall := PackedVector2Array([a2 + nrm * wa, b2 + nrm * wb, b2 + nrm * wb + drop, a2 + nrm * wa + drop])
		s.v.draw_colored_polygon(wall, Color(StageSolids.shade_tone(shade), alpha))
		s.v.draw_colored_polygon(q.call(-1.0, SERP_LIT_EDGE), Color(lit, alpha))
		s.v.draw_colored_polygon(q.call(SERP_LIT_EDGE, SERP_MID_EDGE + 0.9), Color(base_color, alpha))
		s.v.draw_colored_polygon(q.call(SERP_MID_EDGE + 0.9, 1.0), Color(shade, alpha))
		var ic := Color(st.ink, INK_ALPHA * alpha)
		s.v.draw_line(a2 - nrm * wa, b2 - nrm * wb, ic, ink)
		s.v.draw_line(a2 + nrm * wa + drop, b2 + nrm * wb + drop, ic, ink)
		s.v.draw_line(a - nrm * wa * 0.55, b - nrm * wb * 0.55, Color(st.bone, 0.5 * alpha), maxf(1.0, ink * 0.7))
		if sp.spikes and i % SERP_SPIKE_EVERY == 0 and i > n * 0.25 and i < n - 1:
			var m := (a + b) * 0.5 - nrm * (wa + wb) * 0.5
			var h := width * SERP_SPIKE * 0.5 * (1.0 - 0.4 * absf(float(i) / n - 0.5))
			var back := -d.normalized()
			_poly(s, PackedVector2Array([m + back * h * 0.5, m - nrm * h + back * h * 0.7, m - back * h * 0.5]), lit.lerp(_tone(base_color, 0.4), 0.5), alpha, ink * 0.8)
		else:
			s.v.draw_line(a - nrm * wa, a + nrm * wa + drop * 0.5, Color(st.ink, 0.45 * alpha), 1.2)
	if sp.wings:
		_dragon_wing(s, P[wing_i], width, base_color, alpha, ink, false, head_dir)


static func _along(pts: PackedVector2Array, dist: float) -> Vector2:
	var left := dist
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if left <= seg or i == pts.size() - 2:
			return pts[i].lerp(pts[i + 1], clampf(left / maxf(seg, 0.001), 0.0, 1.0))
		left -= seg
	return pts[pts.size() - 1]


static func _serpent_head(s: StageSolids, h: Vector2, d: Vector2, hw: float, width: float, sp: Dictionary, base: Color, al: float, ink: float, kind: StringName) -> void:
	var st := StageSolids._st()
	var lit := StageSolids.lit_tone(base)
	var shade := StageSolids.shade_tone(base)
	var sc: float = float(sp.head)
	var wd := width * 0.5 * sc
	var nrm := d.orthogonal()
	if nrm.dot(StageSolids.light_dir()) < 0.0:
		nrm = -nrm
	var jaw_open: float = sp.jaw
	# Horns sweep back from the brow.
	if float(sp.horn) > 0.0:
		for sd in [-1.0, 1.0]:
			var root: Vector2 = h + d * wd * 0.35 + nrm * wd * 0.45 * float(sd)
			var tip: Vector2 = root - d * wd * SERP_HORN * float(sp.horn) + nrm * wd * 0.5 * float(sd) + Vector2(0.0, -wd * 0.6)
			_poly(s, PackedVector2Array([root + nrm * wd * 0.18, tip, root - nrm * wd * 0.18]), _tone(base, 0.55), al, ink * 0.8)
	var jaw := PackedVector2Array([h - d * wd * 0.2 - nrm * wd * 0.55, h + d * wd * SERP_HEAD_LEN * 0.85 - nrm * wd * (0.3 - jaw_open * 0.2) + Vector2(0, wd * jaw_open),
		h + d * wd * 0.3 - nrm * wd * 0.1 + Vector2(0, wd * jaw_open * 0.8)])
	_poly(s, jaw, shade, al, ink)
	var skull := PackedVector2Array([h - d * wd * 0.35 + nrm * wd * SERP_HEAD_W, h + d * wd * 0.5 + nrm * wd * SERP_HEAD_W * 1.05, h + d * wd * SERP_HEAD_LEN + nrm * wd * 0.12,
		h + d * wd * SERP_HEAD_LEN - nrm * wd * 0.22, h + d * wd * 0.4 - nrm * wd * 0.5, h - d * wd * 0.35 - nrm * wd * 0.6])
	var hdep := wd * SERP_HEAD_DEPTH
	_prism(s, skull, Vector2(signf(d.x) * hdep * DEPTH_SHEAR, -hdep), base, lit.lerp(st.bone, TOP_BRIGHT), base.lerp(shade, FRONT_MIX), al, ink)
	_eye(s, h + d * wd * 0.65 + nrm * wd * 0.35, maxf(1.5, wd * 0.2), base, al)
	if kind == &"snake":
		var tp := h + d * wd * SERP_HEAD_LEN
		s.v.draw_polyline(PackedVector2Array([tp, tp + d * wd * 0.8, tp + d * wd * 1.1 + nrm * wd * 0.25]), Color(st.health, al), 1.5)
		s.v.draw_polyline(PackedVector2Array([tp + d * wd * 0.8, tp + d * wd * 1.1 - nrm * wd * 0.25]), Color(st.health, al), 1.5)


static func _dragon_wing(s: StageSolids, root: Vector2, width: float, base: Color, al: float, ink: float, far: bool, head_dir: Vector2) -> void:
	var span := width * SERP_WING
	var fwd := Vector2(signf(head_dir.x) if absf(head_dir.x) > 0.2 else 1.0, 0.0)
	# The far wing rises up the screen behind the back; the near one opens toward the camera, down the screen.
	var up := Vector2(0.0, -1.0) if far else Vector2(0.0, 0.8)
	var tone := StageSolids.shade_tone(base) if far else base
	var o := root + up * width * 0.3 + fwd * (-width * 0.5 if far else width * 0.2)
	var m := func(x: float, y: float) -> Vector2:
		return o + (fwd * x * (WING_FAR_LEAN if far else 1.0) + up * y) * span
	var wrist: Vector2 = m.call(0.1, 0.7)
	var tips: Array = [m.call(0.62, 0.85), m.call(0.08, 1.12), m.call(-0.5, 0.98), m.call(-0.78, 0.5)]
	var notch: Array = []
	for j in 3:
		notch.append(wrist.lerp((tips[j] as Vector2).lerp(tips[j + 1], 0.5), WING_SCALLOP))
	var rim: Array = [tips[0], notch[0], tips[1], notch[1], tips[2], notch[2], tips[3], m.call(-0.28, 0.0)]
	var dark := Color(StageSolids.shade_tone(tone), al)
	var bright := Color(StageSolids.lit_tone(tone), al)
	# The slab: thickness along the leading edge, then the membrane panels between the finger bones.
	var outline := PackedVector2Array([o, wrist])
	for r in rim:
		outline.append(r)
	var t := width * WING_SLAB
	_prism(s, outline, Vector2(fwd.x * t * DEPTH_SHEAR, -t), StageSolids.shade_tone(tone), StageSolids.lit_tone(tone), StageSolids.shade_tone(tone), al, ink)
	for j in rim.size() - 1:
		s.v.draw_colored_polygon(PackedVector2Array([wrist, rim[j], rim[j + 1]]), bright if j < 3 else dark)
	s.v.draw_colored_polygon(PackedVector2Array([o, wrist, rim[rim.size() - 1]]), dark)
	var ic := Color(StageSolids._st().ink, 0.85 * al)
	var bone_c := Color(StageSolids._st().bone.lerp(tone, 0.45), al)
	s.v.draw_polyline(outline + PackedVector2Array([o]), ic, ink)
	# Arm and finger bones: a dark line with a bone-tone core.
	s.v.draw_line(o, wrist, ic, ink * 2.2)
	s.v.draw_line(o, wrist, bone_c, ink * 1.1)
	for tp in tips:
		s.v.draw_line(wrist, tp, ic, ink * 1.8)
		s.v.draw_line(wrist, tp, bone_c, ink * 0.8)
	s.v.draw_circle(wrist, ink * 1.4, bone_c)
