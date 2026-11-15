extends SkillStage
## The might group's shared stage parts (stage every Skill, 2026-11-12; plan in docs/content/skill-stages.md): every
## might stage extends this file instead of SkillStage. It reads a Super's variant (VARIANTS in
## group_might.gd, keyed by the first Skill of its chain), tracks the run's thrown projectile, and draws the
## group's motifs: rocks, spires, slabs, cracks, dust, fists, blades, axe heads, horns, laurels, chevrons and
## speed lines, all ink outlined and flat, in the run's colours or ArtStyle's. View only.

const GROUP_PATH := "res://scripts/game/stages/group_might.gd"
## How big a stage draws by rung (3 Special, 4 Super, 5 big Super).
const SIZE_BY_RUNG := {3: 0.7, 4: 1.0, 5: 1.25}
## Ink widths: the heavy outline of a big emblem, a piece's outline, a fine detail.
const INK_HEAVY := 4.0
const INK := 3.0
const INK_FINE := 2.0
## How much of the run's glow a rock or slab takes over the stone.
const ROCK_TINT := 0.35
## A rock's sides.
const ROCK_SIDES := 7
## A cast shadow's reach (share of the piece's radius) for `shadow`.
const SHADOW_REACH := 0.9

## The cast mark on the floor (the ring that shows a Special's reach through its startup): never thinner than this
## (px) and never fainter than this share of the stage's opacity, so it reads on stone floors from its first frame.
const CAST_MARK_MIN_WIDTH := 6.0
const CAST_MARK_MIN_ALPHA := 0.6

static var _variants := {}
static var _variants_read := false


## The might group's variants (Skill id of a chain's first action -> {"v": variant, ...}), read once.
static func variants() -> Dictionary:
	if not _variants_read:
		_variants_read = true
		var script: Script = load(GROUP_PATH)
		if script != null:
			_variants = script.get_script_constant_map().get("VARIANTS", {})
	return _variants


## Keeps the caster's index and the Super's variant on the run (subclasses call super.start first).
func start(run: Dictionary, _sim: CombatSim, i: int, _f: FighterState) -> void:
	run.me = i
	var vr: Dictionary = variants().get(StringName(run.chain[0]), {})
	run.variant = vr
	run.v = StringName(vr.get("v", &""))


# --- Reading the run ---

## The size factor of the run's rung.
func size_of(run: Dictionary) -> float:
	return float(SIZE_BY_RUNG.get(int(run.rung), 1.0))


## Which action of the chain runs now (0 the first).
func part(run: Dictionary) -> int:
	var a: ActionData = run.action
	return maxi(0, (run.chain as Array).find(a.id)) if a != null else 0


## Ticks since the current action's active frames began (negative in its startup).
func since_active(run: Dictionary) -> int:
	var a: ActionData = run.action
	return int(run.at) - a.startup


## 0 to 1 through the current action's active frames (0 before, 1 after).
func active_share(run: Dictionary) -> float:
	var a: ActionData = run.action
	return clampf(float(since_active(run)) / maxf(a.active, 1.0), 0.0, 1.0)


## Ticks since the run ended (0 while running).
func after_t(run: Dictionary) -> int:
	return v.sim.tick - int(run.ended) if ended(run) else 0


## The caster (null if gone).
func caster(run: Dictionary) -> FighterState:
	var i := int(run.get("me", -1))
	return v.sim.fighters[i] if i >= 0 and i < v.sim.fighters.size() else null


## The flat floor direction the run faces (unit, before the camera squash).
func flat_dir(run: Dictionary) -> Vector2:
	return (Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE).normalized()


## The screen direction the run faces.
func ahead(run: Dictionary) -> Vector2:
	return screen_dir(int(run.facing))


## The run's prey on screen: its target, else its first hit, else `fallback_px` ahead of the caster.
func prey_feet(run: Dictionary, fallback_px: float) -> Vector2:
	# A prey or a spot the Skill cannot reach is not flown to: every spot is pulled into the hit (hit_spot).
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and not ended(run):
		return hit_spot(run, v.sim.fighters[t].pos)
	if int(run.hit_tick) >= 0:
		return to_screen(run.hit_pos)
	if t >= 0:
		return hit_spot(run, run.target_pos)
	return hit_spot(run, run.pos + Vector2i(flat_dir(run) * fallback_px * CombatSim.UNITS_PER_PX))


## A screen spot pulled back from the far end of a BOX hit by `inset` px (the half size of the picture drawn
## there), so a picture centred on a prey at the hit's edge still ends inside the hit.
func hit_inset(run: Dictionary, p: Vector2, inset: float) -> Vector2:
	var shape := hit(run)
	if int(shape.kind) != HitShape.Kind.BOX:
		return p
	var feet := to_screen(run.pos)
	var rel := p - feet
	var flat := Vector2(rel.x, rel.y / ArenaView.Y_SCALE)
	var dir := hit_dir(run)
	var limit := maxf(float(shape.far) - inset, float(shape.radius) * 0.5)
	var over := flat.dot(dir) - limit
	if over > 0.0:
		flat -= dir * over
	return feet + Vector2(flat.x, flat.y * ArenaView.Y_SCALE)


## Locks the nearest prey within `px` on the run (target and target_pos), else a spot `px` * 0.5 ahead.
func lock_prey(run: Dictionary, sim: CombatSim, i: int, f: FighterState, px: float) -> void:
	run.target = prey(sim, i, f, px)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.target_pos = sim.fighters[run.target].pos if run.target >= 0 \
		else f.pos + Vector2i(dir * px * 0.5 * CombatSim.UNITS_PER_PX)


## The run's thrown projectile: {"pos": screen, "from": screen where first seen, "alive": bool, "seen": bool,
## "age": ticks since first seen}. Remembers its last place on the run, so an after can draw where it ended.
func shot(run: Dictionary) -> Dictionary:
	var me := int(run.get("me", -1))
	var found: ProjectileState = null
	for p in v.sim.projectiles:
		if p.owner == me and p.action != null and p.action.id in run.chain:
			found = p
	if found != null:
		if not run.has("shot_from"):
			run.shot_from = found.pos
			run.shot_tick = v.sim.tick
		run.shot_last = found.pos
	elif run.has("shot_from") and not run.has("shot_end"):
		run.shot_end = v.sim.tick
	if not run.has("shot_from"):
		return {"seen": false, "alive": false, "pos": to_screen(run.pos), "from": to_screen(run.pos), "age": 0}
	return {"seen": true, "alive": found != null, "pos": to_screen(run.shot_last), "from": to_screen(run.shot_from),
		"age": v.sim.tick - int(run.shot_tick)}


# --- Drawing: the group's motifs ---

## A boulder: an irregular inked stone, tinted by `tint`, its top lit.
func rock(c: Vector2, r: float, seed: int, al: float, tint: Color) -> void:
	if al <= 0.01 or r < 1.0:
		return
	var st := style()
	solid_rock(c, r, seed, st.stone_light.lerp(tint, ROCK_TINT), al)




## A stone spire standing at `base`: `h` tall, `w` wide, leaning `lean` px, a lit and a shaded side.
func spire(base: Vector2, h: float, w: float, al: float, tint: Color, lean := 0.0) -> void:
	if al <= 0.01 or h < 2.0:
		return
	var st := style()
	cast(base, w * 0.5, h, al)
	solid_spike(base, h, w, st.stone_dark.lerp(st.stone_light, 0.5).lerp(tint, 0.3), al, lean)




## How much of a slab's size its thickness is, and the least it is (px).
const SLAB_THICK := 0.2
const SLAB_THICK_MIN := 5.0
## A floor slab round `c`, `size` px, turned `ang`, lifted `lift` px off the floor: a solid block (top face and the
## front faces the camera sees), with a drop shadow on the floor when it hangs in the air.
func slab(c: Vector2, size: float, ang: float, lift: float, al: float, tint: Color) -> void:
	if al <= 0.01:
		return
	var st := style()
	if lift > 1.0:
		drop_shadow(c, lift, size * 0.7, al)
	solid_box(c - Vector2(0, lift), size * 0.95, size * 0.95, maxf(size * SLAB_THICK, SLAB_THICK_MIN),
		st.stone_light.lerp(tint, ROCK_TINT * 0.6), al, ang)


## How much a crack's body is lightened toward bone so it reads on dark stone, and how much wider it draws.
const CRACK_LIGHTEN := 0.4
const CRACK_WIDEN := 1.25
## A crack's depth (share of its width) and how much of its colour glows inside the dark.
const CRACK_DEPTH := 0.8
const CRACK_GLOW := 0.85


## A jagged crack across the floor from `feet` + `from_flat` along `dir_flat` (flat floor px), glowing
## inside in the run's colours; `branch` adds a fork. Grows with `u` (0 to 1).
func crack(feet: Vector2, from_flat: Vector2, dir_flat: Vector2, length: float, width: float, colors: Array,
		al: float, seed: int, u := 1.0, branch := true) -> void:
	if al <= 0.01 or u <= 0.0:
		return
	var side := dir_flat.orthogonal()
	var steps := 7
	var pts := PackedVector2Array()
	for k in steps + 1:
		var s := float(k) / steps * u
		var jig := (noise(seed, k) - 0.5) * length * 0.16 * (0.0 if k == 0 else 1.0)
		pts.append(ground(feet, from_flat + dir_flat * length * s + side * jig))
	var body: Color = Color(colors[0]).lerp(style().bone, CRACK_LIGHTEN)
	floor_crack(pts, width * CRACK_WIDEN, width * CRACK_DEPTH, body, al, CRACK_GLOW)
	v.draw_polyline(pts, Color(Color(colors[1]).lerp(style().bone, CRACK_LIGHTEN), al), maxf(2.0, width * 0.45))
	if branch and u > 0.5:
		var at := 3 + int(noise(seed, 61) * 2.0)
		var turn := (0.5 + 0.4 * noise(seed, 63)) * (1.0 if noise(seed, 65) > 0.5 else -1.0)
		var bdir := dir_flat.rotated(turn)
		var start: Vector2 = pts[at]
		var end := start + Vector2(bdir.x, bdir.y * ArenaView.Y_SCALE) * length * 0.35 * (u - 0.5) * 2.0
		band_line(start, end, Color(colors[0], al), width * 0.6, 4.0, 0.85)


## Dust puffs bursting round `c` out to `r` (u 0 to 1), stone coloured, rising and fading.
func dust(c: Vector2, r: float, u: float, al: float, seed: int, n: int) -> void:
	if al <= 0.01 or u >= 1.0:
		return
	var st := style()
	var e := ease_out(u)
	for k in count(n):
		var ang := TAU * (k + noise(seed, k)) / n
		var p := ground(c, Vector2.from_angle(ang) * r * (0.35 + 0.75 * e)) - Vector2(0, 14.0 * e * noise(k, seed))
		facet(p, (r * 0.22 + 4.0) * (1.0 - 0.6 * u), Color(st.stone_light.lerp(st.bone, 0.35), 0.55 * al * (1.0 - u)))


## Chevrons on the floor round `c` at radius `r` pointing in (or out), turning by `turn`.
func chevrons(c: Vector2, r: float, n: int, al: float, colors: Array, turn: float, inward := true, size := 14.0) -> void:
	for k in count(n):
		var dir := Vector2.from_angle(TAU * k / n + turn)
		var o := dir.orthogonal()
		var tip_r := r * (0.82 if inward else 1.18)
		var tip := ground(c, dir * tip_r)
		var chev := PackedVector2Array([ground(c, dir * r + o * size), tip, ground(c, dir * r - o * size)])
		v.draw_polyline(chev, Color(style().ink, 0.75 * al), 8.0)
		v.draw_polyline(chev, Color(colors[0], al), 4.0)


## Speed lines streaming back from `c` against `dir` (screen), `n` of them `length` long.
func speed_lines(c: Vector2, dir: Vector2, n: int, length: float, spread: float, al: float, colors: Array, seed: int) -> void:
	var side := dir.orthogonal()
	for k in count(n):
		var off := (noise(seed, k) - 0.5) * spread
		var slide := fmod(noise(k, seed + 3) + tick() * 0.07, 1.0)
		var a := c + side * off - dir * length * (0.2 + slide)
		band_line(a, a - dir * length * (0.5 + 0.5 * noise(k, seed + 5)), Color(colors[1], 0.8 * al), 2.5, 3.0, 0.5)


## How a fist is built (share of its size): the block's width, depth and height, the knuckle balls' radius and
## the thumb's width and length, the forearm's width and height, the finger creases' length.
const FIST_W := 1.0
const FIST_D := 0.7
const FIST_H := 0.55
const FIST_KNUCKLE := 0.13
const FIST_THUMB := 0.26
const FIST_THUMB_LEN := 0.8
const FIST_ARM_W := 0.42
const FIST_MASS := 0.34
const FIST_ARM_H := 1.3
const FIST_CREASE := 0.22

## The block fist's build (share of its size): half width, the back of the hand's top edge and its width at the
## far edge, the front face's height, the knuckle boxes' width, height and rise, the thumb's reach and thickness,
## the finger gap, the forearm's half width, top and cuff height, and its side depth.
const FIST_HALF := 0.5
const FIST_BACK := 0.34
const FIST_BACK_FAR := 0.42
const FIST_FRONT := 0.44
const FIST_KNUCKLE_W := 0.22
const FIST_KNUCKLE_H := 0.2
const FIST_KNUCKLE_UP := 0.07
const FIST_THUMB_REACH := 0.58
const FIST_THUMB_T := 0.15
const FIST_SIDE := 0.16
const FIST_ARM_HALF := 0.22
const FIST_ARM_TOP := 1.6
const FIST_CUFF := 0.5
const FIST_ARM_SIDE := 0.2

## A box face: `x0..x1`, `y0..y1` (share of `size`) round `c`.
func _quad(c: Vector2, size: float, x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(x0, y0) * size, c + Vector2(x1, y0) * size, c + Vector2(x1, y1) * size, c + Vector2(x0, y1) * size])


## A clenched fist as a low-poly solid at `c` (the top edge of the front face), `size` px across, seen from the
## camera: the back of the hand a lit top plane, the finger fronts a shaded face under it, four knuckle boxes
## along the edge and the thumb a box across them (or, `thumb_out`, hanging down in front).
func fist_block(c: Vector2, size: float, fill: Color, al: float, thumb_out := false) -> void:
	if al <= 0.01:
		return
	var st := style()
	var side := side_vec(size * FIST_SIDE)
	# The front face: four shaded fingers.
	var fw := FIST_HALF * 2.0 / 4.0
	for k in 4:
		var x0 := -FIST_HALF + fw * k
		thick(_quad(c, size, x0 + 0.01, x0 + fw - 0.01, 0.0, FIST_FRONT), side * 0.5, shade_tone(fill), al, INK_FINE, false)
	# The back of the hand: a lit plane running back from the knuckles.
	var top := PackedVector2Array([c + Vector2(-FIST_BACK_FAR, -FIST_BACK) * size, c + Vector2(FIST_BACK_FAR, -FIST_BACK) * size,
		c + Vector2(FIST_HALF, 0.0) * size, c + Vector2(-FIST_HALF, 0.0) * size])
	thick(top, side, lit_tone(fill), al, INK_FINE, true)
	# The knuckle row.
	for k in 4:
		var xc := -FIST_HALF + fw * (k + 0.5)
		thick(_quad(c, size, xc - FIST_KNUCKLE_W * 0.5, xc + FIST_KNUCKLE_W * 0.5, -FIST_KNUCKLE_UP, FIST_KNUCKLE_H - FIST_KNUCKLE_UP),
			side * 0.6, lit_tone(fill).lightened(0.08), al, INK_FINE, false)
	if thumb_out:
		thick(_quad(c, size, -FIST_HALF - 0.04, -FIST_HALF + FIST_THUMB_T * 1.5, 0.05, 0.05 + FIST_THUMB_REACH * 1.2), side * 0.6,
			fill.lerp(st.bone, 0.2), al, INK_FINE, false)
	else:
		thick(_quad(c, size, -FIST_HALF, -FIST_HALF + FIST_THUMB_REACH * 0.8, FIST_KNUCKLE_H * 0.6, FIST_KNUCKLE_H * 0.6 + FIST_THUMB_T),
			side * 0.7, lit_tone(fill).lerp(st.bone, 0.15), al, INK_FINE, false)


## A great fist seen from the side at `c`, `size` px, its knuckles toward `_dir` (screen): the fist solid.
func fist(c: Vector2, size: float, _dir: Vector2, fill: Color, al: float) -> void:
	fist_block(c, size, fill, al)


## A clenched fist at `c` (`size` px across) with its forearm rising up out of the frame behind it: a pillar for
## the arm, the fist solid over its foot, in `fill`.
func fist_front(c: Vector2, size: float, fill: Color, al: float, thumb_out := false) -> void:
	if al <= 0.01:
		return
	var top := c + Vector2(0, size * 0.1)
	var side := side_vec(size * FIST_ARM_SIDE)
	# The forearm: a box pillar rising behind the fist (its left strip lit), a cuff band across it.
	var arm := _quad(top, size, -FIST_ARM_HALF, FIST_ARM_HALF, -FIST_ARM_TOP, -FIST_BACK)
	thick(arm, side, fill.darkened(0.04), al, INK_FINE, true)
	thick(_quad(top, size, -FIST_ARM_HALF, -FIST_ARM_HALF * 0.2, -FIST_ARM_TOP, -FIST_BACK), Vector2.ZERO, lit_tone(fill), al * 0.9, 0.0, false)
	thick(_quad(top, size, -FIST_ARM_HALF - 0.03, FIST_ARM_HALF + 0.03, -FIST_CUFF - 0.1, -FIST_CUFF + 0.1), side, fill.lerp(style().bone, 0.2), al, INK_FINE, false)
	fist_block(top, size, fill, al, thumb_out)


## A scar scored into the floor along an arc (from..to radians, round `feet`, flat radius `r`): a crack with a lit lip.
func floor_scar(feet: Vector2, r: float, from: float, to: float, col: Color, w: float, al: float, glow := 0.3) -> void:
	var pts := PackedVector2Array()
	for n in 13:
		pts.append(ground(feet, Vector2.from_angle(lerpf(from, to, n / 12.0)) * r))
	floor_crack(pts, w, w * 0.5, col, al, glow)


## A straight bar (a haft, a shaft, a pole) from `a` to `b`, `w` px thick: a quad with a shaded side face and two tones.
func bar(a: Vector2, b: Vector2, w: float, fill: Color, al: float) -> void:
	var o := (b - a).normalized().orthogonal() * w * 0.5
	thick(PackedVector2Array([a + o, b + o, b - o, a - o]), side_vec(w * 0.5), fill, al, INK_FINE)


## A greatsword from `base` along `dir` (screen): `length` long, `width` wide, in `colors[0]`'s steel: a faceted blade
## (two facets along its ridge) with a glowing fuller, a crossguard blade and a wooden grip, each a solid.
func blade(base: Vector2, dir: Vector2, length: float, width: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var s := f.orthogonal()
	var tip := base + f * length
	solid_blade(base - f * width * 1.4, base, width * 0.28, st.wood_light, al)
	solid_blade(base, tip, width, st.bone.lerp(colors[0], 0.35), al)
	v.draw_line(base + f * width * 0.4, tip - f * width * 1.2, Color(colors[0], al), maxf(2.0, width * 0.14))
	solid_blade(base + s * width * 1.1, base - s * width * 1.1, width * 0.3, st.grace_dark, al)


## An axe head's thinnest look (share of its width) when it turns edge on, and its thickness (share of its size).
const AXE_EDGE_MIN := 0.28
const AXE_THICK := 0.12
## An axe: a crescent head at `c` on a haft along `haft` (screen), `size` px, the edge glowing. The head is a
## slab with thickness; `spin` (radians) turns it about the haft so it shows its face, then its thin edge.
func axe(c: Vector2, haft: Vector2, size: float, colors: Array, al: float, spin := 0.0) -> void:
	if al <= 0.01:
		return
	var st := style()
	var h := haft.normalized()
	var edge := h.orthogonal()
	var turn := lerpf(AXE_EDGE_MIN, 1.0, absf(cos(spin)))
	solid_blade(c - h * size * 0.7, c + h * size * 0.9, size * 0.14, st.wood_light, al)
	var head := PackedVector2Array([c - h * size * 0.2, c + edge * size * 0.35 * turn - h * size * 0.45,
		c + edge * size * 0.62 * turn - h * size * 0.15, c + edge * size * 0.66 * turn + h * size * 0.2,
		c + edge * size * 0.35 * turn + h * size * 0.45, c + h * size * 0.2])
	var steel := st.stone_light.lerp(st.bone, 0.45).lerp(colors[0], 0.2)
	thick(head, side_vec(size * AXE_THICK), steel, al, INK)
	# The bevel: a bright strip along the cutting edge, a dark plane by the eye, a socket ball where the haft goes in.
	var bevel := PackedVector2Array([c + edge * size * 0.45 * turn - h * size * 0.3, c + edge * size * 0.62 * turn - h * size * 0.15,
		c + edge * size * 0.66 * turn + h * size * 0.2, c + edge * size * 0.45 * turn + h * size * 0.32])
	v.draw_colored_polygon(bevel, Color(lit_tone(steel).lightened(0.15), al))
	v.draw_colored_polygon(PackedVector2Array([c - h * size * 0.2, c + edge * size * 0.2 * turn - h * size * 0.3,
		c + edge * size * 0.2 * turn + h * size * 0.3, c + h * size * 0.2]), Color(shade_tone(steel), al))
	solid_ball(c, size * 0.1, st.wood_light.darkened(0.2), al)
	v.draw_line(c + edge * size * 0.62 * turn - h * size * 0.15, c + edge * size * 0.66 * turn + h * size * 0.2,
		Color(colors[1], al), maxf(2.0, size * 0.08))


## A horn's build: segments, how far it reaches out and curls forward (share of its length), how much it rises, its
## tip's width (share of the root's).
const HORN_SEGS := 4
const HORN_OUT := 0.7
const HORN_CURL := 0.6
const HORN_TIP := 0.12

## One curved horn: a tapering chain of faceted blades from `root`, `length` px, reaching out along `out` (a screen
## unit), curling toward `fwd` and rising `rise` px per px of length.
func horn(root: Vector2, out: Vector2, fwd: Vector2, length: float, width: float, fill: Color, al: float, rise := 0.0) -> void:
	var path := []
	for k in HORN_SEGS + 1:
		var u := float(k) / HORN_SEGS
		path.append(root + out * length * HORN_OUT * u + fwd * length * HORN_CURL * u * u - Vector2(0, length * rise * u))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in path.size():
		var u := float(k) / HORN_SEGS
		var along: Vector2 = (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var half := width * 0.5 * (1.0 - (1.0 - HORN_TIP) * u)
		left.append(path[k] + along.orthogonal() * half)
		right.append(path[k] - along.orthogonal() * half)
	right.reverse()
	left.append_array(right)
	thick(left, side_vec(width * 0.45), fill, al, INK_FINE)
	v.draw_polyline(PackedVector2Array(path), Color(style().bone, 0.5 * al), maxf(1.0, width * 0.12))


## A pair of curved horns round `c` (the head between them), `size` px wide, sweeping out and up, each a solid.
func horns(c: Vector2, size: float, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	for sgn in [-1.0, 1.0]:
		horn(c + Vector2(sgn * size * 0.16, size * 0.05), Vector2(sgn, 0.0), Vector2(0, -1), size * 0.9, size * 0.2, fill, al)


## A laurel wreath arc round `c` (radius `r`, from..to radians, screen), leaves in pairs, each leaf a faceted blade.
func laurel(c: Vector2, r: float, from: float, to: float, leaves: int, colors: Array, al: float, squash := 1.0) -> void:
	if al <= 0.01:
		return
	var st := style()
	var pts := PackedVector2Array()
	for k in leaves + 1:
		var ang := lerpf(from, to, float(k) / leaves)
		pts.append(c + Vector2(cos(ang), sin(ang) * squash) * r)
	band_polyline(pts, Color(st.grace_dark, al), 3.0, 3.0, 0.8)
	for k in leaves:
		var ang := lerpf(from, to, (k + 0.5) / leaves)
		var at := c + Vector2(cos(ang), sin(ang) * squash) * r
		var tang := Vector2(-sin(ang), cos(ang) * squash).normalized() * signf(to - from)
		var out := Vector2(cos(ang), sin(ang) * squash).normalized()
		for side in [-1.0, 1.0]:
			var leaf_dir: Vector2 = (tang + out * side * 0.9).normalized()
			var l := r * 0.22
			solid_blade(at, at + leaf_dir * l, l * 0.5, st.grace.lerp(colors[0], 0.25), al)


## A flame tongue (the view's) at `base`, `size` px tall.
func flame(base: Vector2, size: float, colors: Array, al: float, seed: int) -> void:
	v._draw_flame(base, size, colors, al, seed)


## A full ring of `n` pieces drawn by `piece` (a Callable taking (angle, k)), for orbits.
func each_round(n: int, turn: float, piece: Callable) -> void:
	for k in n:
		piece.call(TAU * k / n + turn, k)


# --- Perspective (the brief's three spaces: on the floor, standing, in the air) ---

## Contact shadow alpha of a standing or flying piece.
const SHADOW_ALPHA := 0.45

## A cast shadow on the floor at `foot` (radius `r` flat px): the foot of a standing piece or the
## ground anchor under a flying one.
func shadow(foot: Vector2, r: float, al: float) -> void:
	if al <= 0.01 or r < 1.0:
		return
	cast(foot, r, r * SHADOW_REACH, al)




## Whether a standing piece whose foot is at `foot` stands behind a fighter whose feet are at `feet` (draw it
## under the fighter) rather than in front (over).
static func behind(foot: Vector2, feet: Vector2) -> bool:
	return foot.y < feet.y


## How thick a polygon on the floor is (px): it gets a shaded side face and a two-tone top.
const FLOOR_POLY_DEPTH := 3.0

## A polygon on the floor: flat offsets round `feet` squashed onto the ground plane, with a thin raised edge, inked.
func floor_poly(feet: Vector2, flat: PackedVector2Array, fill: Color, width := 3.0) -> void:
	var pts := PackedVector2Array()
	for p in flat:
		pts.append(ground(feet, p))
	thick(pts, Vector2(0, FLOOR_POLY_DEPTH), fill, 1.0, width)


## A billowing cloud of `puffs` round lumps across `w` x `h` centred on `c`: each lump a solid ball (lit top left,
## shaded below), the far ones (higher up) drawn first.
func cloud(c: Vector2, w: float, h: float, puffs: int, fill: Color, al: float, seed: int) -> void:
	if al <= 0.01 or w < 2.0:
		return
	var spots := []
	for k in puffs:
		var u := (k + 0.5) / puffs
		var x := (u - 0.5) * w * 0.8
		var arch := sin(PI * u)
		var r := h * (0.32 + 0.2 * arch) * (0.85 + 0.3 * noise(seed, k))
		spots.append([c + Vector2(x, -arch * h * 0.25 + (noise(k, seed) - 0.5) * h * 0.15), r])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	for s in spots:
		solid_ball(s[0], s[1], fill, al)




## A skull's build (share of its size): the cranium's radius, the jaw's width, depth and height, the sockets' size.
const SKULL_R := 0.34
const SKULL_JAW_W := 0.9
const SKULL_JAW_H := 0.55
const SKULL_SOCKET := 0.27
## The thumb-down hand's side depth (share of its size).
const THUMB_DEPTH := 0.14
## The cast shadow under a skull that has a floor point, its share of alpha; the bone is this much darker than the style's.
const SKULL_SHADOW := 0.9
const SKULL_BONE_DARK := 0.18
## A skull as a solid: a cranium ball, a jaw block under its front with teeth, two dark sockets with a red glint
## and a nose hole on the ball's lower face, horns (curved solids) if `horned`.
func skull(c: Vector2, size: float, al: float, horned := false, foot := Vector2.INF) -> void:
	if al <= 0.01:
		return
	var st := style()
	var r := size * SKULL_R
	if foot.is_finite():
		cast(foot, r * 1.1, maxf(foot.y - c.y, r), al * SKULL_SHADOW)
		drop_shadow(foot, maxf(foot.y - c.y, 0.0), r * 2.0, al * SKULL_SHADOW)
	if horned:
		horns(c - Vector2(0, r * 0.1), size * 1.1, st.bone.darkened(0.15), al)
	# The jaw: a tapered block under the cranium in the shaded bone, a lit top lip, teeth lines, thick side face.
	var bone := st.bone.darkened(SKULL_BONE_DARK)
	var jw := r * SKULL_JAW_W
	var jt := c.y + r * 0.55
	var jb := c.y + r * (0.55 + SKULL_JAW_H * 2.0)
	var jaw := PackedVector2Array([Vector2(c.x - jw, jt), Vector2(c.x + jw, jt), Vector2(c.x + jw * 0.7, jb), Vector2(c.x - jw * 0.7, jb)])
	thick(jaw, side_vec(r * 0.45), shade_tone(bone), al, INK)
	for k in 3:
		var x := c.x + (k - 1) * r * 0.4
		v.draw_line(Vector2(x, jt + r * 0.2), Vector2(x, jb - r * 0.05), Color(st.ink, al), INK_FINE)
	solid_ball(c, r, st.bone.darkened(SKULL_BONE_DARK), al)
	v.draw_arc(c, r, 0.0, TAU, 20, Color(st.ink, al), INK)
	for sgn in [-1.0, 1.0]:
		var eye := c + Vector2(sgn * r * 0.42, r * 0.18)
		v.draw_colored_polygon(_ell(eye, r * SKULL_SOCKET, r * SKULL_SOCKET * 1.1, 10), Color(st.ink, al))
		v.draw_circle(eye + Vector2(0, r * 0.03), r * 0.08, Color(st.health.lightened(0.2), al))
	v.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.4), c + Vector2(r * 0.1, r * 0.62), c + Vector2(-r * 0.1, r * 0.62)]),
		Color(st.ink, al))


## A bull's head as a solid at `c`, `size` px, leading toward `dir` (screen): a head ball, a snout ball in front of
## it with two dark nostrils, two ears, eyes and two curved horns (the far one drawn first, the near one last),
## the horns curling toward `dir`. The head hangs over `c`, so give it a drop shadow on the floor under it.
const BULL_HEAD := 0.26
const BULL_SIDE := 0.8
## How far the head tips toward the camera, so its wedge shows.
const BULL_TILT := 0.55
const BULL_HORN_LEN := 0.62
const BULL_HORN_W := 0.95
func bull_head(c: Vector2, size: float, dir: Vector2, fill: Color, al: float, horn_fill: Color) -> void:
	if al <= 0.01:
		return
	var st := style()
	var r := size * BULL_HEAD
	var f := (dir.normalized() + Vector2(0, BULL_TILT)).normalized()
	var o := f.orthogonal()
	if o.y < 0.0 or (is_zero_approx(o.y) and o.x < 0.0):
		o = -o
	var pt := func(a: float, b: float) -> Vector2:
		return c + f * r * a + o * r * b
	var hf := horn_fill.lerp(Color.WHITE, 0.15)
	horn(pt.call(-0.1, -0.95), o * -1.0 + Vector2(0, -0.35), f, size * BULL_HORN_LEN, r * BULL_HORN_W, hf.darkened(0.12), al, 0.12)
	# The head: a wedge (broad brow, narrow muzzle) with a lit brow plane and a pale muzzle plane.
	var wedge := PackedVector2Array([pt.call(-0.9, -0.9), pt.call(0.1, -1.0), pt.call(1.0, -0.65), pt.call(1.7, -0.45),
		pt.call(1.75, 0.45), pt.call(1.0, 0.65), pt.call(0.1, 1.0), pt.call(-0.9, 0.9)])
	thick(wedge, side_vec(r * BULL_SIDE), fill, al, INK_FINE, true)
	var brow := PackedVector2Array([pt.call(-0.9, -0.9), pt.call(0.1, -1.0), pt.call(0.1, 1.0), pt.call(-0.9, 0.9)])
	thick(brow, Vector2.ZERO, lit_tone(fill), al, 0.0, false)
	var muzzle := PackedVector2Array([pt.call(1.0, -0.65), pt.call(1.7, -0.45), pt.call(1.75, 0.45), pt.call(1.0, 0.65)])
	thick(muzzle, Vector2.ZERO, lit_tone(fill.lerp(st.bone, 0.4)), al, INK_FINE, false)
	for sgn in [-1.0, 1.0]:
		v.draw_circle(pt.call(1.6, sgn * 0.25), r * 0.11, Color(st.ink, al))
		var eye: Vector2 = pt.call(0.5, sgn * 0.78)
		v.draw_circle(eye, r * 0.14, Color(st.ink, al))
		v.draw_circle(eye + Vector2(-1, -1), r * 0.05, Color(st.bone, al))
	horn(pt.call(-0.1, 0.95), o + Vector2(0, -0.35), f, size * BULL_HORN_LEN, r * BULL_HORN_W, hf, al, 0.12)


# --- Specials (a motif a few times a second: quick, one bold shape, never a show) ---

## How long a Special's burst (rings, cracks, dust) takes to spread, in ticks; the Special's size is its rung's.
const SP_LIFE := 22
## The default radius of a Special's burst in flat px when its data has no area, before the rung's size.
const SP_RADIUS := 110.0


## Ticks since the current action's active frames began, counted on the sim clock (so it keeps counting in the
## after); negative in the startup.
func act_age(run: Dictionary) -> int:
	var a: ActionData = run.action
	return run_tick(run) - (int(run.part_start) + int(a.startup))


## 0 to 1 through a Special's burst.
func burst_u(run: Dictionary) -> float:
	return clampf(float(act_age(run)) / SP_LIFE, 0.0, 1.0)


## The burst's fade: 1 while it spreads, then out over the rest of the after.
func burst_fade(run: Dictionary) -> float:
	return 1.0 - clampf(float(act_age(run) - SP_LIFE) / float(SP_LIFE), 0.0, 1.0)


## The radius of a Special's burst in flat px: the radius of what it hits (its area, its zone, half its box);
## only a Skill that hits nothing takes the default scaled by the rung.
func sp_radius(run: Dictionary, share := 1.0) -> float:
	return hit_radius(run, SP_RADIUS * sp_size(run) * share)


## Where a Special lands: the centre of its hit when that is round the caster or its projectile is out, else
## its prey pulled into the hit, else `ahead_px` along the facing (only for a Skill that hits nothing).
func sp_spot(run: Dictionary, ahead_px: float) -> Vector2:
	if hit_round_caster(run) or bool(run.get("shot_seen", false)):
		return hit_center(run)
	if int(hit(run).kind) != HitShape.Kind.NONE and int(run.target) < 0 and int(run.hit_tick) < 0:
		return hit_center(run)
	return prey_feet(run, ahead_px)


## A sun as a solid: a ball with `rays` blade rays in a ring parallel to the floor (an ellipse of rays), the far
## rays drawn before the ball and the near ones over it; `spin` turns the ring.
const SUN_RAY_FROM := 1.15
const SUN_RAY_TO := 1.9
const SUN_RAY_W := 0.5
func sun(c: Vector2, r: float, rays: int, fill: Color, ray_fill: Color, al: float, spin: float) -> void:
	if al <= 0.01:
		return
	for pass_near in [false, true]:
		if pass_near:
			solid_ball(c, r, fill, al)
		for k in rays:
			var ang := spin + TAU * k / rays
			if (sin(ang) >= 0.0) != pass_near:
				continue
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			solid_blade(c + d * r * SUN_RAY_FROM, c + d * r * SUN_RAY_TO, r * SUN_RAY_W, ray_fill, al)


## A thumb pointing down (a fist with the thumb stuck out and hanging), `size` px, for the crowd's verdict.
func thumb_down(c: Vector2, size: float, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var sd := side_vec(size * THUMB_DEPTH)
	var q := func(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
		return _quad(c, size, x0, x1, y0, y1)
	# The sleeve and a gold cuff coming down from above, then the fist's mass with four finger bars on its front.
	thick(q.call(-0.2, 0.3, -1.0, -0.4), sd, st.health.darkened(0.1), al, INK)
	thick(q.call(-0.26, 0.36, -0.5, -0.36), sd, st.grace, al, INK)
	thick(PackedVector2Array([c + Vector2(-0.42, -0.36) * size, c + Vector2(0.42, -0.36) * size, c + Vector2(0.56, -0.1) * size,
		c + Vector2(0.5, 0.34) * size, c + Vector2(-0.42, 0.36) * size]), sd, fill, al, INK, true)
	for k in 4:
		var y0 := -0.3 + 0.16 * k
		thick(q.call(0.05, 0.56 - 0.02 * k, y0, y0 + 0.14), sd * 0.6, lit_tone(fill).lerp(st.bone, 0.1 * k), al, INK_FINE, false)
	# The thumb: a thick finger hanging straight down from the fist's back edge with a nail at its tip.
	thick(q.call(-0.5, -0.2, 0.0, 0.95), sd, fill.lerp(st.bone, 0.1), al, INK, true)
	solid_ball(c + Vector2(-0.35, 0.95) * size, size * 0.15, fill.lerp(st.bone, 0.1), al)
	solid_ball(c + Vector2(-0.35, 0.99) * size, size * 0.08, st.bone, al)


## A spiked ball (a morning star's head, a flail's) at `c`, `r` px, with `spikes` points round it: the spikes on its
## far side drawn behind the ball, those on its near side over it.
func spiked_ball(c: Vector2, r: float, spikes: int, fill: Color, al: float) -> void:
	cast(c + Vector2(0, r * 1.2), r, r * 1.5, al * 0.6)
	var near := []
	for k in spikes:
		var d := Vector2.from_angle(TAU * k / spikes + 0.3)
		if d.y < 0.0:
			solid_blade(c + d * r * 0.8, c + d * r * 1.55, r * 0.44, Color(style().stone_light, al))
		else:
			near.append(d)
	solid_ball(c, r, Color(fill, al))
	for d in near:
		solid_blade(c + d * r * 0.8, c + d * r * 1.55, r * 0.44, Color(style().stone_light, al))




## A chain of `links` solid links from `a` to `b`, hanging in a sag of `sag` px between them.
func chain_line(a: Vector2, b: Vector2, links: int, colors: Array, al: float, sag := 0.0) -> void:
	for k in links + 1:
		var u := float(k) / links
		var p := a.lerp(b, u) + Vector2(0, sag * 4.0 * u * (1.0 - u))
		solid_ball(p, 3.6, style().stone_light.lerp(colors[0], 0.3), al)

## A Special reads small beside a Super; its pieces are drawn this much larger than the rung's size.
const SP_BOOST := 3.2


## The size factor of a Special's pieces (the rung's, boosted so the one bold shape reads at fight distance).
func sp_size(run: Dictionary) -> float:
	return size_of(run) * SP_BOOST


## A Special's impact: a bright pool of light on the floor, a ring, and lit rays lying on the floor plane, so the
## blow owns a good part of the screen. `u` is the burst's 0..1, `fade` its alpha, `r` flat px.
const IMPACT_RAYS := 8
const IMPACT_MAX_R := 95.0
const IMPACT_POOL := 0.55
const IMPACT_RAY_LEN := 0.95
func sp_impact(spot: Vector2, r: float, u: float, fade: float, colors: Array) -> void:
	if fade <= 0.01:
		return
	r = minf(r, IMPACT_MAX_R)
	var e := ease_out(u)
	wash(spot, r * 0.85, Color(colors[0], IMPACT_POOL * 0.8 * fade))
	wash(spot, r * 0.55, Color(lit_tone(colors[1]), IMPACT_POOL * fade))
	solid_ring(spot, r * (0.3 + 0.7 * e), 6.0, colors[1], fade)
	for k in IMPACT_RAYS:
		var ang := TAU * k / IMPACT_RAYS + 0.2
		var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var len := r * IMPACT_RAY_LEN * e * (0.7 if k % 2 else 1.0)
		solid_blade(spot + d * r * 0.12, spot + d * (r * 0.12 + len), r * 0.12, lit_tone(colors[k % 2]), 0.9 * fade)


## A heavy hammer or club as a solid in the room: a haft from `c` along `dir` (screen) and a boxy head at its end,
## `size` px long overall, a cast shadow under it.
const HAMMER_HEAD := 0.42
const HAMMER_HEAD_THICK := 0.26
## The chopping axe's head: how far back of the haft end it starts and how wide it spreads (share of the size).
const AXE_HEAD_BACK := 0.3
const AXE_HEAD_SPAN := 0.62
func hammer(c: Vector2, dir: Vector2, size: float, head: Color, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var o := f.orthogonal()
	var end := c + f * size
	bar(c, end, size * 0.1, st.wood_light, al)
	var h0 := end - f * size * HAMMER_HEAD * 0.5
	var h1 := end + f * size * HAMMER_HEAD * 0.5
	var w := size * HAMMER_HEAD_THICK
	thick(PackedVector2Array([h0 + o * w, h1 + o * w, h1 - o * w, h0 - o * w]), side_vec(w * 0.9), head, al, INK)


## A beveled axe falling or chopping: haft plus a wedge head with a thick side, over `c`.
func chop_axe(c: Vector2, dir: Vector2, size: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var o := f.orthogonal()
	var end := c + f * size
	bar(c, end, size * 0.1, st.wood_light, al)
	var steel := st.stone_light.lerp(colors[0], 0.25)
	var base := end - f * size * AXE_HEAD_BACK
	var head := PackedVector2Array([base - o * size * 0.05, end - o * size * 0.05 + f * size * 0.04,
		end + o * size * AXE_HEAD_SPAN * 0.7 + f * size * 0.22, end + o * size * AXE_HEAD_SPAN + f * size * 0.32,
		base + o * size * AXE_HEAD_SPAN + f * size * 0.04, base + o * size * AXE_HEAD_SPAN * 0.7 - f * size * 0.2])
	thick(head, side_vec(size * 0.1), steel, al, INK)
	v.draw_line(head[3], head[4], Color(lit_tone(st.bone), al), maxf(2.0, size * 0.05))


## A fighter's body as a solid (a torso bar, two legs, a head ball) with its feet toward `-dir`, `size` px long: the
## prey lifted, thrown or swung. Drawn over `c` (the head end); give it a `drop_shadow` on the floor under it.
const BODY_TORSO_W := 0.5
const BODY_LEG_W := 0.24
const BODY_HEAD_R := 0.24
const BODY_ARM_W := 0.18
## How red the prey's skin runs (the hit blood in the face).
const BODY_SKIN_FLUSH := 0.3
func prey_body(c: Vector2, dir: Vector2, size: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var d := dir.normalized()
	var o := d.orthogonal()
	var skin := st.bone.lerp(st.health, BODY_SKIN_FLUSH)
	var cloth := lit_tone(colors[0].lerp(st.health, 0.25))
	var legs := shade_tone(colors[0]).darkened(0.25)
	var hip := c - d * size * 0.9
	var shoulder := c - d * size * 0.25
	for sgn in [-1.0, 1.0]:
		var foot: Vector2 = hip - d * size * 0.8 + o * sgn * size * 0.24
		bar(hip + o * sgn * size * 0.1, foot, size * BODY_LEG_W, legs, al)
		solid_ball(foot, size * 0.13, st.ink, al)
	for sgn in [-1.0, 1.0]:
		bar(shoulder + o * sgn * size * 0.2, shoulder - d * size * 0.35 + o * sgn * size * 0.55, size * BODY_ARM_W, skin, al)
	bar(hip, c - d * size * 0.1, size * BODY_TORSO_W, cloth, al)
	solid_ball(c + d * size * 0.2, size * BODY_HEAD_R, skin, al)
	v.draw_arc(c + d * size * 0.2, size * BODY_HEAD_R, 0.0, TAU, 14, Color(st.ink, al), INK_FINE)


# --- Round 5 motifs: shout, banner, boot ---

## A shout's sound arc: a thick crescent of `span` radians round `c`, opening along `dir` (screen), radius `r`, inked, a
## bright core and a lit edge, so a cone of them leaves a mouth.
const SHOUT_STEPS := 10
func shout_arc(c: Vector2, dir: Vector2, r: float, span: float, width: float, col: Color, al: float) -> void:
	if al <= 0.01 or r < 2.0:
		return
	var base := dir.angle()
	var pts := PackedVector2Array()
	for k in SHOUT_STEPS + 1:
		var ang := base + lerpf(-span, span, float(k) / SHOUT_STEPS)
		pts.append(c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE * 1.6) * r)
	v.draw_polyline(pts, Color(style().ink, 0.8 * al), width + 5.0)
	v.draw_polyline(pts, Color(col, al), width)
	v.draw_polyline(pts, Color(lit_tone(col), 0.9 * al), maxf(1.5, width * 0.3))


## A war banner planted at `foot`, `h` tall: a wooden post, a cloth hanging from a cross bar, waving by `wave` (radians),
## a stripe and a swallow tail, a cast shadow and a spike on top.
const BANNER_W := 0.36
func banner(foot: Vector2, h: float, sx: float, colors: Array, al: float, wave: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	cast(foot, 8.0, h, al)
	solid_post(foot, h, 7.0, st.wood_light, al)
	var top := foot - Vector2(0, h)
	solid_spike(top + Vector2(0, -2.0), h * 0.14, 8.0, lit_tone(st.stone_light), al)
	var w := h * BANNER_W * sx
	var drop := h * 0.5
	var sway := sin(wave) * h * 0.05
	var y0 := top.y + h * 0.06
	var cloth := PackedVector2Array([
		Vector2(top.x, y0), Vector2(top.x + w * 0.5, y0 + sway * 0.5), Vector2(top.x + w, y0 + sway),
		Vector2(top.x + w * 1.02 + sway, y0 + drop * 0.55), Vector2(top.x + w * 0.9 + sway * 1.5, y0 + drop),
		Vector2(top.x + w * 0.5 + sway, y0 + drop * 0.82), Vector2(top.x + sway * 0.4, y0 + drop)])
	thick(cloth, side_vec(5.0), colors[0], al, INK)
	var band := PackedVector2Array([Vector2(top.x, y0 + drop * 0.22), Vector2(top.x + w * 0.98 + sway, y0 + drop * 0.22 + sway),
		Vector2(top.x + w * 1.0 + sway, y0 + drop * 0.4 + sway), Vector2(top.x, y0 + drop * 0.4)])
	v.draw_colored_polygon(band, Color(lit_tone(colors[1]), al))
	bar(top + Vector2(-3.0, y0 - top.y), top + Vector2(w * 1.05, y0 - top.y + sway), 6.0, st.wood_light, al)


## A boot as a solid, `size` px tall, toe toward `sx` (sign), sole at `c`: a shaft, a heel block and a toe cap, thick.
func boot(c: Vector2, sx: float, size: float, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var s := size
	var pts := PackedVector2Array([
		c + Vector2(-0.22 * sx, -1.0) * s, c + Vector2(0.14 * sx, -1.0) * s, c + Vector2(0.16 * sx, -0.32) * s,
		c + Vector2(0.55 * sx, -0.2) * s, c + Vector2(0.62 * sx, 0.0) * s, c + Vector2(-0.26 * sx, 0.0) * s])
	thick(pts, side_vec(s * 0.14), fill, al, INK_HEAVY)
	v.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.26 * sx, 0.0), c + Vector2(0.62 * sx, 0.0),
		c + Vector2(0.62 * sx, -0.06 * s), c + Vector2(-0.26 * sx, -0.06 * s)]), Color(st.ink, al))
	v.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.22 * sx, -0.7) * s, c + Vector2(0.14 * sx, -0.7) * s,
		c + Vector2(0.14 * sx, -0.78) * s, c + Vector2(-0.22 * sx, -0.78) * s]), Color(lit_tone(fill), al))


## The startup ring of a Special: `share` (0 to 1, the gather) grows its opacity from a floor, `al` is the stage's.
func cast_mark(feet: Vector2, r: float, width: float, base: Color, share: float, al: float) -> void:
	solid_ring(feet, r, maxf(width, CAST_MARK_MIN_WIDTH), base, al * lerpf(CAST_MARK_MIN_ALPHA, 1.0, clampf(share, 0.0, 1.0)))
