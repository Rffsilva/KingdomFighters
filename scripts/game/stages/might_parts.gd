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
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and not ended(run):
		return to_screen(v.sim.fighters[t].pos)
	if int(run.hit_tick) >= 0:
		return to_screen(run.hit_pos)
	if t >= 0:
		return to_screen(run.target_pos)
	return ground(to_screen(run.pos), flat_dir(run) * fallback_px)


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
	var pts := PackedVector2Array()
	var top := PackedVector2Array([c + Vector2(0, -r * 0.05)])
	for k in ROCK_SIDES:
		var ang := TAU * k / ROCK_SIDES + noise(seed, k) * 0.5
		var rr := r * (0.72 + 0.35 * noise(k, seed + 7))
		var p := c + Vector2(cos(ang), sin(ang) * 0.82) * rr
		pts.append(p)
		if sin(ang) < -0.1:
			top.append(p)
	inked(pts, Color(st.stone_light.lerp(tint, ROCK_TINT), al), INK if r > 10.0 else INK_FINE)
	if top.size() >= 3:
		v.draw_colored_polygon(top, Color(st.stone_light.lerp(st.bone, 0.3).lerp(tint, 0.25), al))


## A stone spire standing at `base`: `h` tall, `w` wide, leaning `lean` px, a lit and a shaded side.
func spire(base: Vector2, h: float, w: float, al: float, tint: Color, lean := 0.0) -> void:
	if al <= 0.01 or h < 2.0:
		return
	var st := style()
	var tip := base + Vector2(lean, -h)
	var l := base + Vector2(-w * 0.5, 0)
	var r := base + Vector2(w * 0.5, w * 0.12)
	var mid := base + Vector2(w * 0.08, w * 0.2)
	v.draw_colored_polygon(PackedVector2Array([l, tip, mid]), Color(st.stone_light.lerp(st.bone, 0.25).lerp(tint, 0.3), al))
	v.draw_colored_polygon(PackedVector2Array([mid, tip, r]), Color(st.stone_dark.lerp(tint, 0.25), al))
	var ring := PackedVector2Array([l, tip, r, mid, l])
	v.draw_polyline(ring, Color(st.ink, 0.85 * al), INK)


## A floor slab round `c`, `size` px, turned `ang`, lifted `lift` px off the floor (its side face shows).
func slab(c: Vector2, size: float, ang: float, lift: float, al: float, tint: Color) -> void:
	if al <= 0.01:
		return
	var st := style()
	var top := PackedVector2Array()
	for k in 4:
		var a := ang + TAU * k / 4.0 + PI * 0.25
		top.append(ground(c, Vector2.from_angle(a) * size * 0.7) - Vector2(0, lift))
	if lift > 1.0:
		# The side face: from the lowest edge of the top down to the floor.
		var lo := 0
		for k in 4:
			if top[k].y > top[lo].y:
				lo = k
		var a1 := top[(lo + 3) % 4]
		var a2 := top[(lo + 1) % 4]
		var b := top[lo]
		var side1 := PackedVector2Array([a1, b, b + Vector2(0, lift), a1 + Vector2(0, lift)])
		var side2 := PackedVector2Array([b, a2, a2 + Vector2(0, lift), b + Vector2(0, lift)])
		inked(side1, Color(st.stone_dark.lerp(tint, 0.2), al), INK_FINE)
		inked(side2, Color(st.stone.lerp(tint, 0.2), al), INK_FINE)
	inked(top, Color(st.stone_light.lerp(tint, ROCK_TINT * 0.6), al), INK_FINE)


## How much a crack's body is lightened toward bone so it reads on dark stone, and how much wider it draws.
const CRACK_LIGHTEN := 0.4
const CRACK_WIDEN := 1.25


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
	band_polyline(pts, Color(body, al), width * CRACK_WIDEN, 6.0, 0.9)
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


## A great fist seen from the side at `c`, `size` px, its knuckles toward `dir` (screen): a clenched block
## with four knuckle ridges and a thumb, in `fill`.
func fist(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var s := f.orthogonal()
	var w := size * 0.5
	var back := c - f * size * 0.45
	var front := c + f * size * 0.45
	# The fist block, rounded at the knuckles.
	var pts := PackedVector2Array([back + s * w * 0.9, front + s * w - f * size * 0.08, front + s * w * 0.5 + f * size * 0.06,
		front - s * w * 0.5 + f * size * 0.06, front - s * w - f * size * 0.08, back - s * w * 0.9])
	inked(pts, Color(fill, al), INK_HEAVY)
	# Finger lines and knuckle ridges.
	for k in 3:
		var q := -w + w * 2.0 * (k + 1) / 4.0
		var a := front + s * q
		v.draw_line(a, a - f * size * 0.32, Color(st.ink, 0.8 * al), INK_FINE)
	v.draw_line(front + s * w * 0.8 - f * size * 0.04, front - s * w * 0.8 - f * size * 0.04, Color(fill.lightened(0.35), al), INK)
	# The thumb across the fingers.
	var thumb := PackedVector2Array([c - s * w * 0.95 - f * size * 0.2, c - s * w * 0.95 + f * size * 0.25,
		c - s * w * 0.55 + f * size * 0.3, c - s * w * 0.5 - f * size * 0.1])
	inked(thumb, Color(fill.darkened(0.12), al), INK_FINE)
	# The wrist.
	var wrist := PackedVector2Array([back + s * w * 0.7, back + s * w * 0.6 - f * size * 0.35,
		back - s * w * 0.6 - f * size * 0.35, back - s * w * 0.7])
	inked(wrist, Color(fill.darkened(0.25), al), INK)


## A greatsword blade from `base` along `dir`: `length` long, `width` wide, a guard and a fuller.
func blade(base: Vector2, dir: Vector2, length: float, width: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var s := f.orthogonal()
	var tip := base + f * length
	var pts := PackedVector2Array([base + s * width * 0.5, tip - f * width * 0.8 + s * width * 0.4, tip,
		tip - f * width * 0.8 - s * width * 0.4, base - s * width * 0.5])
	inked(pts, Color(st.bone.lerp(colors[0], 0.35), al), INK)
	v.draw_line(base + f * width * 0.3, tip - f * width * 1.2, Color(colors[0], al), maxf(2.0, width * 0.18))
	band_line(base + s * width * 1.1, base - s * width * 1.1, Color(st.grace_dark, al), maxf(4.0, width * 0.3), 3.0, 0.9)
	band_line(base, base - f * width * 1.4, Color(st.wood_light, al), maxf(4.0, width * 0.28), 3.0, 0.9)


## An axe: a crescent head at `c` on a haft along `haft` (screen), `size` px, the edge glowing.
func axe(c: Vector2, haft: Vector2, size: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var h := haft.normalized()
	var edge := h.orthogonal()
	band_line(c - h * size * 0.7, c + h * size * 0.9, Color(st.wood_light, al), maxf(3.0, size * 0.12), 3.0, 0.9)
	var head := PackedVector2Array([c - h * size * 0.2, c + edge * size * 0.35 - h * size * 0.45,
		c + edge * size * 0.62 - h * size * 0.15, c + edge * size * 0.66 + h * size * 0.2,
		c + edge * size * 0.35 + h * size * 0.45, c + h * size * 0.2])
	inked(head, Color(st.bone.lerp(colors[0], 0.4), al), INK)
	v.draw_line(c + edge * size * 0.62 - h * size * 0.15, c + edge * size * 0.66 + h * size * 0.2,
		Color(colors[1], al), maxf(2.0, size * 0.08))


## A pair of curved horns round `c` (the head between them), `size` px wide, sweeping up and out.
func horns(c: Vector2, size: float, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	for sgn in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		var steps := 6
		for k in steps + 1:
			var u := float(k) / steps
			var x: float = sgn * size * (0.18 + 0.5 * u)
			var y: float = -size * (0.05 + 0.55 * u * u) + size * 0.12 * sin(PI * u)
			pts.append(c + Vector2(x, y + size * 0.09 * (1.0 - u)))
		for k in range(steps, -1, -1):
			var u := float(k) / steps
			var x: float = sgn * size * (0.18 + 0.5 * u) * (1.0 - 0.06 * (1.0 - u))
			var y: float = -size * (0.05 + 0.55 * u * u) + size * 0.12 * sin(PI * u)
			pts.append(c + Vector2(x, y - size * 0.09 * (1.0 - u)))
		inked(pts, Color(fill, al), INK)


## A laurel wreath arc round `c` (radius `r`, from..to radians, screen), leaves in pairs.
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
			var lp := PackedVector2Array([at, at + leaf_dir * l * 0.5 + leaf_dir.orthogonal() * l * 0.22, at + leaf_dir * l,
				at + leaf_dir * l * 0.5 - leaf_dir.orthogonal() * l * 0.22])
			inked(lp, Color(st.grace.lerp(colors[0], 0.25), al), INK_FINE)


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

## A squashed ink shadow on the floor at `foot` (radius `r` flat px): the foot of a standing piece or the
## ground anchor under a flying one.
func shadow(foot: Vector2, r: float, al: float) -> void:
	if al <= 0.01 or r < 1.0:
		return
	v.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v.draw_circle(Vector2.ZERO, r, Color(style().ink, SHADOW_ALPHA * al))
	v.draw_set_transform(Vector2.ZERO)


## Whether a standing piece whose foot is at `foot` stands behind a fighter whose feet are at `feet` (draw it
## under the fighter) rather than in front (over).
static func behind(foot: Vector2, feet: Vector2) -> bool:
	return foot.y < feet.y


## A polygon on the floor: flat offsets round `feet` squashed onto the ground plane, inked.
func floor_poly(feet: Vector2, flat: PackedVector2Array, fill: Color, width := 3.0) -> void:
	var pts := PackedVector2Array()
	for p in flat:
		pts.append(ground(feet, p))
	inked(pts, fill, width)


## A billowing cloud of `puffs` round lumps across `w` x `h` centred on `c`, with one merged ink outline (all
## the inks first, then all the fills) and a lit top on each lump.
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
	for s in spots:
		v.draw_circle(s[0], s[1] + INK, Color(style().ink, 0.85 * al))
	for s in spots:
		v.draw_circle(s[0], s[1], Color(fill, al))
	for s in spots:
		v.draw_circle(s[0] - Vector2(s[1] * 0.2, s[1] * 0.3), s[1] * 0.5, Color(fill.lightened(0.3), al))


## A clenched fist seen from the front at `c` (`size` px across), its forearm rising up out of the frame: four
## curled fingers in a row, the thumb folded across them, in `fill`.
func fist_front(c: Vector2, size: float, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var w := size * 0.5
	inked(PackedVector2Array([c + Vector2(-w * 0.62, -size * 0.1), c + Vector2(w * 0.62, -size * 0.1),
		c + Vector2(w * 0.5, -size * 1.4), c + Vector2(-w * 0.5, -size * 1.4)]), Color(fill.darkened(0.2), al), INK)
	inked(PackedVector2Array([c + Vector2(-w * 0.66, -size * 0.36), c + Vector2(w * 0.66, -size * 0.36),
		c + Vector2(w * 0.64, -size * 0.52), c + Vector2(-w * 0.64, -size * 0.52)]), Color(st.grace_dark, al), INK_FINE)
	inked(PackedVector2Array([c + Vector2(-w, -size * 0.25), c + Vector2(w, -size * 0.25), c + Vector2(w * 0.95, size * 0.32),
		c + Vector2(-w * 0.95, size * 0.32)]), Color(fill, al), INK_HEAVY)
	for k in 4:
		var x0 := -w + w * 0.5 * k
		var finger := PackedVector2Array()
		for n in 9:
			var q := PI * n / 8.0
			finger.append(c + Vector2(x0 + w * 0.25 - cos(q) * w * 0.24, size * 0.3 + sin(q) * size * 0.1))
		finger.append(c + Vector2(x0 + w * 0.48, -size * 0.05))
		finger.append(c + Vector2(x0 + w * 0.02, -size * 0.05))
		inked(finger, Color(fill.lightened(0.08), al), INK)
	inked(PackedVector2Array([c + Vector2(-w * 0.95, -size * 0.12), c + Vector2(w * 0.2, -size * 0.05), c + Vector2(w * 0.25, size * 0.08),
		c + Vector2(-w * 0.9, size * 0.06)]), Color(fill.darkened(0.08), al), INK)


## A skull facing the camera: cranium, jaw, eye sockets lit red, horns if `horned`.
func skull(c: Vector2, size: float, al: float, horned := false) -> void:
	if al <= 0.01:
		return
	var st := style()
	if horned:
		horns(c - Vector2(0, size * 0.12), size * 1.1, st.bone.darkened(0.15), al)
	var cran := PackedVector2Array()
	for k in 12:
		var ang := PI + PI * k / 11.0
		cran.append(c + Vector2(cos(ang) * size * 0.32, sin(ang) * size * 0.34))
	cran.append(c + Vector2(size * 0.3, size * 0.1))
	cran.append(c + Vector2(size * 0.18, size * 0.2))
	cran.append(c + Vector2(-size * 0.18, size * 0.2))
	cran.append(c + Vector2(-size * 0.3, size * 0.1))
	inked(cran, Color(st.bone, al), INK_HEAVY)
	var jaw := PackedVector2Array([c + Vector2(-size * 0.18, size * 0.2), c + Vector2(size * 0.18, size * 0.2),
		c + Vector2(size * 0.14, size * 0.38), c + Vector2(-size * 0.14, size * 0.38)])
	inked(jaw, Color(st.bone.darkened(0.1), al), INK)
	for k in 3:
		var x := -size * 0.09 + size * 0.09 * k
		v.draw_line(c + Vector2(x, size * 0.2), c + Vector2(x, size * 0.32), Color(st.ink, al), INK_FINE)
	for sgn in [-1.0, 1.0]:
		var eye := c + Vector2(sgn * size * 0.13, -size * 0.02)
		inked(PackedVector2Array([eye + Vector2(-size * 0.09, -size * 0.06), eye + Vector2(size * 0.09, -size * 0.04),
			eye + Vector2(size * 0.05, size * 0.08), eye + Vector2(-size * 0.07, size * 0.07)]), Color(st.ink, al), INK_FINE)
		facet(eye, size * 0.035, Color(st.health.lightened(0.2), al))
	inked(PackedVector2Array([c + Vector2(0, size * 0.06), c + Vector2(size * 0.04, size * 0.14), c + Vector2(-size * 0.04, size * 0.14)]),
		Color(st.ink, al), INK_FINE)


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


## The radius of a Special's burst in flat px: its area's true reach, else the default scaled by the rung.
func sp_radius(run: Dictionary, share := 1.0) -> float:
	return maxf(float(run.reach), SP_RADIUS * 0.6 * sp_size(run) * share) if float(run.reach) > 0.0 else SP_RADIUS * sp_size(run) * share


## Where a Special lands in front of the caster (its prey, else `ahead_px` along the facing).
func sp_spot(run: Dictionary, ahead_px: float) -> Vector2:
	return prey_feet(run, ahead_px)


## A thumb pointing down (a fist with the thumb out), `size` px, for the crowd's verdict.
func thumb_down(c: Vector2, size: float, fill: Color, al: float) -> void:
	var s := size
	var pts := PackedVector2Array([c + Vector2(-0.5, -0.6) * s, c + Vector2(0.5, -0.6) * s, c + Vector2(0.55, -0.1) * s,
		c + Vector2(0.2, 0.0) * s, c + Vector2(0.2, 0.7) * s, c + Vector2(-0.1, 0.9) * s, c + Vector2(-0.3, 0.7) * s,
		c + Vector2(-0.3, 0.0) * s, c + Vector2(-0.55, -0.1) * s])
	inked(pts, Color(fill, al), INK)
	for k in 3:
		v.draw_line(c + Vector2(-0.3 + 0.3 * k, -0.55) * s, c + Vector2(-0.3 + 0.3 * k, -0.15) * s, Color(style().ink, 0.7 * al), INK_FINE)


## A spiked ball (a morning star's head, a flail's) at `c`, `r` px, with `spikes` points round it.
func spiked_ball(c: Vector2, r: float, spikes: int, fill: Color, al: float) -> void:
	for k in spikes:
		var d := Vector2.from_angle(TAU * k / spikes + 0.3)
		inked(PackedVector2Array([c + d * r * 0.8 + d.orthogonal() * r * 0.22, c + d * r * 1.55, c + d * r * 0.8 - d.orthogonal() * r * 0.22]),
			Color(style().stone_light, al), INK_FINE)
	inked(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.7, -r * 0.7), c + Vector2(0, -r), c + Vector2(r * 0.7, -r * 0.7),
		c + Vector2(r, 0), c + Vector2(r * 0.7, r * 0.7), c + Vector2(0, r), c + Vector2(-r * 0.7, r * 0.7)]), Color(fill, al), INK)
	v.draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.25, Color(style().bone, 0.5 * al))


## A chain of `links` rings from `a` to `b`.
func chain_line(a: Vector2, b: Vector2, links: int, colors: Array, al: float) -> void:
	for k in links + 1:
		var p := a.lerp(b, float(k) / links)
		v.draw_circle(p, 4.5, Color(style().ink, 0.85 * al))
		v.draw_circle(p, 2.8, Color(style().stone_light.lerp(colors[0], 0.3), al))

## A Special reads small beside a Super; its pieces are drawn this much larger than the rung's size.
const SP_BOOST := 2.4


## The size factor of a Special's pieces (the rung's, boosted so the one bold shape reads at fight distance).
func sp_size(run: Dictionary) -> float:
	return size_of(run) * SP_BOOST
