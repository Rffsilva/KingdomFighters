extends SkillStage
## The wild group's shared parts (stage every Skill, 2026-11-12): the base every wild_* stage extends. It reads a
## Skill's variant (VARIANTS in group_wild.gd, by the head of its chain, so follow-ups carry the look), tells the
## part of a chain, places things in the three spaces of the brief's Perspective (on the floor: squashed by
## Y_SCALE; standing: upright from a foot with a contact shadow, sorted by depth against the caster; in the air:
## with a shadow on the floor below) and draws the group's motifs (beast heads, hands, fists, feet, spikes,
## crystals, bones, slabs, planks, runes, cracks). View only, deterministic from sim ticks.

const GROUP_PATH := "res://scripts/game/stages/group_wild.gd"
## A stage's sizes times this by rung (3 Special, 4 Super, 5 big Super).
const RUNG_SCALE := {3: 0.75, 4: 1.0, 5: 1.25}
## A contact shadow's darkness and how flat a shadow sits under an air thing.
const SHADOW_ALPHA := 0.38
## Points round an ellipse on the floor.
const ELLIPSE_POINTS := 20

static var _variants := {}
static var _variants_loaded := false


# --- The run ---

## The variant of a Skill id (VARIANTS in group_wild.gd), {} for none.
static func variant_of(id: StringName) -> Dictionary:
	if not _variants_loaded:
		_variants_loaded = true
		var script: Script = load(GROUP_PATH)
		if script != null:
			_variants = script.get_script_constant_map().get("VARIANTS", {})
	return _variants.get(id, {})


## The run's variant, by the head of its chain.
func variant(run: Dictionary) -> Dictionary:
	var chain: Array = run.get("chain", [])
	return variant_of(StringName(chain[0])) if not chain.is_empty() else {}


## The run's mode (its variant's silhouette), &"" for none.
func mode(run: Dictionary) -> StringName:
	return StringName(variant(run).get("mode", ""))


## The part of the chain running: &"" for its head, else the follow-up's id past the head's (&"finisher",
## &"roots", &"spin", ...).
func part(run: Dictionary) -> StringName:
	var a: ActionData = run.action
	var chain: Array = run.get("chain", [])
	if a == null or chain.is_empty() or a.id == StringName(chain[0]):
		return &""
	var head := String(chain[0]) + "_"
	var id := String(a.id)
	return StringName(id.substr(head.length()) if id.begins_with(head) else id)


## Sizes times this by the run's rung.
func grand(run: Dictionary) -> float:
	return float(RUNG_SCALE.get(int(run.rung), 1.0))


## Ticks into the current action's active frames (negative in its startup).
func since_active(run: Dictionary) -> int:
	var a: ActionData = run.action
	return int(run.at) - a.startup


## 0 to 1 through the current action's active frames.
func active_share(run: Dictionary) -> float:
	var a: ActionData = run.action
	return clampf(float(since_active(run) + 1) / maxf(a.active, 1.0), 0.0, 1.0)


## Ticks since the run ended (0 while it runs).
func since_end(run: Dictionary) -> int:
	return 0 if int(run.ended) < 0 else tick() - int(run.ended)


## Whether a standing thing with its foot at `foot` is drawn in front of the caster (feet at `feet`): its foot
## lower on the screen. Draw it in draw_over when true, draw_under when false.
static func in_front(foot: Vector2, feet: Vector2) -> bool:
	return foot.y >= feet.y


## The fighter that cast the run (start keeps it).
func caster(run: Dictionary) -> int:
	return int(run.get("caster", -1))


## The run's projectiles still in flight (its caster's, of an action of its chain).
func run_projectiles(run: Dictionary) -> Array:
	var out := []
	var who := caster(run)
	var chain: Array = run.get("chain", [])
	for p in v.sim.projectiles:
		if p.owner == who and p.action != null and p.action.id in chain:
			out.append(p)
	return out


func start(run: Dictionary, _sim: CombatSim, i: int, _f: FighterState) -> void:
	run.caster = i


## Keeps the prey the run is aimed at: the nearest hostile fighter within `within_px`, those in front first;
## with none, the spot `ahead_px` in front.
func lock_prey(run: Dictionary, sim: CombatSim, i: int, f: FighterState, within_px: float, ahead_px: float) -> void:
	run.target = prey(sim, i, f, within_px)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.target_pos = sim.fighters[run.target].pos if int(run.target) >= 0 \
		else f.pos + Vector2i(dir * ahead_px * CombatSim.UNITS_PER_PX)


## The feet of the run's prey on screen (its spot once the run is over or with none).
func prey_feet(run: Dictionary) -> Vector2:
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		return to_screen(v.sim.fighters[t].pos)
	return to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.target_pos)


## The chest of a fighter standing at `feet` (screen).
static func chest(feet: Vector2) -> Vector2:
	return feet - Vector2(0, ArenaView.RIG.shoulder_height - 6)


## Draws what follows on the floor round `c` (an upright motif drawn after it lies squashed); call `upright()`
## after.
func on_floor(c: Vector2, turn := 0.0) -> void:
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	if turn != 0.0:
		v.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, ArenaView.Y_SCALE), 0.0, c) * Transform2D(turn, Vector2.ZERO))


func upright() -> void:
	v.draw_set_transform(Vector2.ZERO)


# --- On the floor (squashed) ---

## A cast shadow's reach (share of its radius) for `shadow`.
const SHADOW_REACH := 0.9

## Points of an ellipse on the floor round `c`, radius `r` (squashed by Y_SCALE).
static func ellipse_pts(c: Vector2, r: float, n := ELLIPSE_POINTS) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var ang := TAU * k / n
		pts.append(c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * r)
	return pts


## A cast shadow on the floor (reach SHADOW_REACH of r) under a standing or air thing.
func shadow(foot: Vector2, r: float, al: float) -> void:
	if r < 1.0 or al <= 0.01:
		return
	cast(foot, r, r * SHADOW_REACH, al)


## A polygon given in floor coordinates (x right, y toward the camera, px) round `c`, turned by `turn` and
## squashed onto the floor, inked.
func floor_poly(c: Vector2, pts: PackedVector2Array, turn: float, fill: Color, width := 2.5) -> void:
	var out := PackedVector2Array()
	for p in pts:
		var q := p.rotated(turn)
		out.append(c + Vector2(q.x, q.y * ArenaView.Y_SCALE))
	v._inked(out, fill, width)


## A full inked ellipse on the floor in one colour.
func floor_ring(c: Vector2, r: float, color: Color, width: float) -> void:
	solid_ring(c, r, width * RING_WIDEN, color, color.a)


## A crack's width and depth (px) and how much of its colour glows inside the dark.
const CRACK_WIDTH := 3.0
const CRACK_DEPTH := 3.0
const CRACK_GLOW := 0.85

## Jagged cracks running out from `c` on the floor to `r`: `n` of them, seeded.
func cracks(c: Vector2, r: float, n: int, seed: int, color: Color, al: float, grow := 1.0) -> void:
	for k in n:
		var ang := TAU * (k + noise(seed, k) * 0.6) / n
		var pts := PackedVector2Array([c])
		var steps := 4
		for s in range(1, steps + 1):
			var u := float(s) / steps
			if u > grow:
				break
			var wob := (noise(seed + s, k * 7) - 0.5) * 0.5
			pts.append(ground(c, Vector2.from_angle(ang + wob) * r * u))
		if pts.size() >= 2:
			floor_crack(pts, CRACK_WIDTH, CRACK_DEPTH, color, al, CRACK_GLOW)


## A rune of three strokes on a 3 x 3 grid (seeded), `size` px, on the floor (squashed) or upright.
func rune(c: Vector2, size: float, seed: int, color: Color, al: float, on_floor: bool) -> void:
	var sq := ArenaView.Y_SCALE if on_floor else 1.0
	for s in 3:
		var a := Vector2(floori(noise(seed, s * 3) * 3.0) - 1, floori(noise(seed, s * 3 + 1) * 3.0) - 1)
		var b := Vector2(floori(noise(seed, s * 3 + 2) * 3.0) - 1, -a.y if s == 1 else a.x)
		if a == b:
			b = -a if a != Vector2.ZERO else Vector2(1, 1)
		var pa := c + Vector2(a.x, a.y * sq) * size * 0.5
		var pb := c + Vector2(b.x, b.y * sq) * size * 0.5
		band_line(pa, pb, Color(color, al), maxf(2.0, size * 0.12), 3.0, 0.8)


# --- Standing on the floor (upright from a foot) ---

## A spike standing at `foot`: `h` tall, `w` wide at the base, its tip leaning `lean` px; a lit and a shaded half.
func spike(foot: Vector2, h: float, w: float, fill: Color, al: float, lean := 0.0) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	solid_spike(foot, h, w, fill, al, lean)


## A crystal standing at `foot`: a five sided shard `h` tall and `w` wide, leaning `lean` px.
func crystal(foot: Vector2, h: float, w: float, colors: Array, al: float, lean := 0.0) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	var up := Vector2(lean, -h)
	var col := Color(colors[0], al)
	var l0 := foot - Vector2(w * 0.4, 0)
	var l1 := foot - Vector2(w * 0.5, 0) + up * 0.7
	var tip := foot + up
	var r1 := foot + Vector2(w * 0.5, 0) + up * 0.7
	var r0 := foot + Vector2(w * 0.4, 0)
	var mid := foot + up * 0.35
	# Facets split along the ridge from the tip to the foot: the left lit, the right shaded.
	v.draw_colored_polygon(PackedVector2Array([l0, l1, tip, mid]), lit_tone(col))
	v.draw_colored_polygon(PackedVector2Array([mid, tip, r1, r0]), shade_tone(col))
	var ring := PackedVector2Array([l0, l1, tip, r1, r0, l0])
	v.draw_polyline(ring, Color(style().ink, 0.85 * al), 2.5)
	v.draw_line(foot + up * 0.2, foot + up * 0.92, Color(colors[1], al), 2.0)


## A curved bone (a rib or horn) standing at `foot`: `h` tall, `w` thick at the root, bending `bend` px.
func bone_spike(foot: Vector2, h: float, w: float, al: float, bend: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := 6
	for s in steps + 1:
		var u := float(s) / steps
		var c := foot + Vector2(bend * u * u, -h * u)
		var half := w * 0.5 * (1.0 - u * 0.9)
		left.append(c - Vector2(half, 0))
		right.append(c + Vector2(half, 0))
	right.reverse()
	left.append_array(right)
	thick(left, side_vec(w * 0.3), Color(style().bone, al), 1.0, 2.5)


## A stone slab heaved up at `foot`: `w` wide, `h` tall, tilted `tilt` (radians) away from upright.
func slab(foot: Vector2, w: float, h: float, tilt: float, fill: Color, al: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	var up := Vector2(0, -h).rotated(tilt)
	var side := Vector2(w * 0.5, 0)
	var pts := PackedVector2Array([foot - side, foot - side + up, foot + side + up * 0.85, foot + side])
	thick(pts, side_vec(w * 0.22), Color(fill, al), 1.0, 2.5)
	v.draw_line(foot - side + up, foot + side + up * 0.85, Color(lit_tone(fill), al), 2.5)


# --- Motifs (upright, in screen space) ---

## Maps unit points (x forward, y down) to the screen: centre `c`, `size` px, `s` = +1 facing right, -1 left.
static func place(pts: Array, c: Vector2, size: float, s: float, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p.x * s, p.y).rotated(turn * s) * size)
	return out


## Beast heads in profile, facing +x, about 2 units across: the upper head, the jaw (hinged at JAW_HINGE) and
## the eye.
const HEADS := {
	&"bear": {"upper": [Vector2(-0.95, 0.5), Vector2(-1.0, -0.1), Vector2(-0.7, -0.6), Vector2(-0.2, -0.75),
		Vector2(0.3, -0.55), Vector2(0.65, -0.3), Vector2(1.0, -0.18), Vector2(1.08, 0.05), Vector2(0.9, 0.2),
		Vector2(0.3, 0.22), Vector2(-0.2, 0.3)],
		"jaw": [Vector2(-0.3, 0.25), Vector2(0.85, 0.22), Vector2(0.7, 0.45), Vector2(0.1, 0.6), Vector2(-0.4, 0.6)],
		"ears": [Vector2(-0.45, -0.72)], "eye": Vector2(0.25, -0.3)},
	&"wolf": {"upper": [Vector2(-0.9, 0.5), Vector2(-0.95, -0.1), Vector2(-0.6, -0.45), Vector2(-0.55, -1.05),
		Vector2(-0.3, -0.5), Vector2(-0.12, -1.0), Vector2(0.05, -0.45), Vector2(0.5, -0.3), Vector2(1.2, -0.05),
		Vector2(1.25, 0.1), Vector2(0.4, 0.15), Vector2(-0.2, 0.25)],
		"jaw": [Vector2(-0.2, 0.2), Vector2(1.05, 0.15), Vector2(0.9, 0.3), Vector2(0.2, 0.45), Vector2(-0.4, 0.45)],
		"ears": [], "eye": Vector2(0.2, -0.22)},
	&"lion": {"upper": [Vector2(-0.6, 0.4), Vector2(-0.6, -0.4), Vector2(-0.1, -0.65), Vector2(0.45, -0.45),
		Vector2(0.9, -0.15), Vector2(0.95, 0.1), Vector2(0.7, 0.2), Vector2(0.2, 0.25), Vector2(-0.2, 0.35)],
		"jaw": [Vector2(-0.25, 0.25), Vector2(0.75, 0.2), Vector2(0.6, 0.45), Vector2(0.0, 0.6), Vector2(-0.4, 0.55)],
		"ears": [], "eye": Vector2(0.3, -0.25)},
	&"dragon": {"upper": [Vector2(-1.0, 0.4), Vector2(-0.95, -0.25), Vector2(-0.5, -0.55), Vector2(0.1, -0.5),
		Vector2(0.5, -0.35), Vector2(1.2, -0.2), Vector2(1.3, 0.0), Vector2(1.2, 0.1), Vector2(0.3, 0.15),
		Vector2(-0.3, 0.3)],
		"jaw": [Vector2(-0.3, 0.2), Vector2(1.15, 0.12), Vector2(1.0, 0.3), Vector2(0.2, 0.45), Vector2(-0.5, 0.5)],
		"ears": [], "eye": Vector2(0.15, -0.28)},
	&"stag": {"upper": [Vector2(-0.5, 0.5), Vector2(-0.6, -0.1), Vector2(-0.3, -0.45), Vector2(0.2, -0.4),
		Vector2(0.9, 0.0), Vector2(1.0, 0.2), Vector2(0.8, 0.3), Vector2(0.2, 0.3), Vector2(-0.2, 0.6)],
		"jaw": [], "ears": [], "eye": Vector2(0.1, -0.15)},
}
const JAW_HINGE := Vector2(-0.3, 0.28)


## A beast head in profile (HEADS) centred at `c`, `size` px a unit, facing `s` (+1 right); `open` 0 to 1 drops
## the jaw; filled in `fill`, the mouth in ink, the eye in `eye`.
func beast_head(kind: StringName, c: Vector2, size: float, s: float, open: float, fill: Color, eye: Color,
		al: float, turn := 0.0) -> void:
	var h: Dictionary = HEADS.get(kind, HEADS[&"bear"])
	var ink := Color(style().ink, al)
	for e: Vector2 in h.ears:
		var ec: Vector2 = c + Vector2((e as Vector2).x * s, (e as Vector2).y).rotated(turn * s) * size
		facet(ec, size * 0.24, ink)
		facet(ec, size * 0.17, Color(fill, al))
	if not (h.jaw as Array).is_empty():
		var jaw := []
		for p: Vector2 in h.jaw:
			jaw.append(JAW_HINGE + ((p as Vector2) - JAW_HINGE).rotated(open * 0.7))
		var jaw_pts := place(jaw, c, size, s, turn)
		inked_thick(jaw_pts, Color(fill.darkened(0.2), al), 3.0)
		if open > 0.15:
			# The mouth: ink between the jaws, fangs on its edges.
			var mouth := place([JAW_HINGE, Vector2(0.9, 0.17), jaw[1]], c, size, s, turn)
			v.draw_colored_polygon(mouth, ink)
			for k in 3:
				var u := 0.3 + 0.22 * k
				var top: Vector2 = mouth[0].lerp(mouth[1], u)
				var bot: Vector2 = mouth[0].lerp(mouth[2], u)
				var dn := (bot - top).normalized() * size * 0.18
				v.draw_colored_polygon(PackedVector2Array([top - dn.orthogonal() * 0.3, top + dn, top + dn.orthogonal() * 0.3]),
					Color(style().bone, al))
	inked_thick(place(h.upper, c, size, s, turn), Color(fill, al), 3.0)
	var ec2: Vector2 = c + Vector2((h.eye as Vector2).x * s, (h.eye as Vector2).y).rotated(turn * s) * size
	facet(ec2, size * 0.13, ink)
	facet(ec2, size * 0.08, Color(eye, al))


## Antlers from `root`: a main beam sweeping back and up with tines, `size` px, facing `s`, in a band.
func antlers(root: Vector2, size: float, s: float, colors: Array, al: float, spread := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		var lean := s * (-0.35 + 0.25 * side) * spread
		var beam := PackedVector2Array()
		for k in 5:
			var u := float(k) / 4.0
			beam.append(root + Vector2(lean * u * size + side * 0.12 * size * u, -size * u * (1.1 - 0.1 * u)))
		band_polyline(beam, Color(colors[0], al), maxf(3.0, size * 0.09), 3.0, 0.85)
		for t in 3:
			var at: Vector2 = beam[t + 1]
			var tine := at + Vector2(s * size * (0.25 - 0.05 * t) * spread, -size * 0.28)
			band_line(at, tine, Color(colors[0], al), maxf(2.5, size * 0.07), 3.0, 0.85)
		facet(beam[4], maxf(2.0, size * 0.05), Color(colors[1], al))


## An open palm `size` px long pointing along `dir` (fingers forward), centre `c`.
func palm(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var w := size * 0.42
	var heel := c - dir * size * 0.45
	var knuck := c + dir * size * 0.05
	inked_thick(PackedVector2Array([heel - side * w * 0.8, knuck - side * w, knuck + side * w, heel + side * w * 0.8]),
		Color(fill, al), 2.5)
	for k in 4:
		var off := (-0.75 + 0.5 * k) * w
		var length := size * (0.42 if k in [1, 2] else 0.34)
		var base := knuck + side * off
		var fw := w * 0.22
		inked_thick(PackedVector2Array([base - side * fw, base - side * fw + dir * length, base + side * fw + dir * length,
			base + side * fw]), Color(fill, al), 2.0)
	var tb := heel.lerp(knuck, 0.4) - side * w * 0.9
	inked_thick(PackedVector2Array([tb + dir * size * 0.08, tb - side * size * 0.22 + dir * size * 0.28,
		tb - side * size * 0.08 + dir * size * 0.34, tb + side * size * 0.1 + dir * size * 0.12]), Color(fill, al), 2.0)


## A fist `size` px across punching along `dir`, centre `c`: knuckles forward, the thumb across, a cuff.
func fist(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var h := size * 0.5
	var pts := PackedVector2Array([c - dir * h - side * h * 0.8, c + dir * h * 0.7 - side * h,
		c + dir * h - side * h * 0.6, c + dir * h + side * h * 0.6, c + dir * h * 0.7 + side * h,
		c - dir * h + side * h * 0.8])
	inked_thick(pts, Color(fill, al), 3.0)
	for k in 3:
		var u := -0.5 + 0.5 * k
		v.draw_line(c + dir * h * 0.45 + side * h * u, c + dir * h * 0.95 + side * h * u,
			Color(style().ink, 0.8 * al), maxf(1.5, size * 0.05))
	v.draw_line(c - dir * h * 0.1 + side * h * 0.75, c + dir * h * 0.5 + side * h * 0.1,
		Color(style().ink, 0.8 * al), maxf(1.5, size * 0.06))
	var cuff := c - dir * h * 1.25
	inked_thick(PackedVector2Array([cuff - side * h * 0.7, c - dir * h - side * h * 0.8, c - dir * h + side * h * 0.8,
		cuff + side * h * 0.7]), Color(fill.darkened(0.35), al), 2.5)


## A bare foot or sole `size` px long, toes along `dir`: a heel, an arch, toes.
func foot_shape(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var pts := PackedVector2Array([c - dir * size * 0.5, c - dir * size * 0.45 - side * size * 0.17,
		c + dir * size * 0.1 - side * size * 0.2, c + dir * size * 0.42 - side * size * 0.22,
		c + dir * size * 0.5 - side * size * 0.05, c + dir * size * 0.42 + side * size * 0.14,
		c + dir * size * 0.05 + side * size * 0.1, c - dir * size * 0.4 + side * size * 0.14])
	inked_thick(pts, Color(fill, al), 2.5)
	# A shin rising from the heel, so it reads as a kick and not a print.
	var shin := c - dir * size * 0.3 - side * size * 0.15
	band_line(shin, shin - dir * size * 0.7 - side * size * 0.15, Color(fill, al), size * 0.24, 3.0, 0.85)


## A skeletal hand rising from `foot`: a wrist and four clawed fingers, `size` px, curling by `curl` 0 to 1.
func bone_hand(foot: Vector2, size: float, curl: float, al: float, s := 1.0) -> void:
	var bone := Color(style().bone, al)
	var wrist := foot + Vector2(0, -size * 0.45)
	band_line(foot, wrist, bone, size * 0.12, 3.0, 0.85)
	facet(wrist, size * 0.14, bone)
	for k in 4:
		var spread := (-0.6 + 0.4 * k) * s
		var dir := Vector2(spread * 0.6, -1.0).normalized()
		var p1 := wrist + dir * size * 0.32
		var dir2 := dir.rotated(curl * 0.9 * s)
		var p2 := p1 + dir2 * size * 0.25
		var p3 := p2 + dir2.rotated(curl * 0.9 * s) * size * 0.18
		band_polyline(PackedVector2Array([wrist, p1, p2, p3]), bone, size * 0.07, 3.0, 0.85)


# --- Specials (2026-11-13): small named emblems and the shared run reading of the wild_sp_* stages ---

## A floor ring's stroke is this much wider, with an ink stroke under it at this share of its alpha.
const RING_WIDEN := 1.6
const RING_INK := 0.8
## Every emblem draws this much larger than the size its stage asks for, so a Special's motif reads at a glance.
const SP_EMBLEM_BOOST := 1.6
## How far under an emblem the floor is (px), how big its drop shadow is (share of the emblem's size) and how strong.
const EMBLEM_FLOOR := 40.0
const EMBLEM_SHADOW_SIZE := 0.6
const EMBLEM_SHADOW := 0.7
## A projectile's emblem size (px) is its radius times this, kept between the two.
const SP_SHOT_SCALE := 1.1
const SP_SHOT_MIN := 14.0
const SP_SHOT_MAX := 34.0
## A projectile's body height over its floor point (px), and the most projectiles one run draws.
const SP_SHOT_LIFT := 34.0
const SP_SHOTS_MAX := 4
## Ticks a hit or landing burst stays.
const SP_IMPACT_TICKS := 28
## Fallback spot ahead of the caster (px) when a Skill has no live projectile.
const SP_AHEAD_PX := 70.0


## +1 when the run faces right, -1 left.
func side_of(run: Dictionary) -> float:
	return -1.0 if screen_dir(int(run.facing)).x < 0.0 else 1.0


## The projectiles of the run that fly now, nearest the caster first: {foot (floor, screen), u (0 to 1 through its
## life), size, dir (screen), p}. Remembers the last one seen in the run (`last_foot`, `last_tick`) for the landing.
func shots(run: Dictionary) -> Array:
	var out := []
	for p in run_projectiles(run):
		var d: ProjectileData = p.action.projectile
		if d == null:
			continue
		var life := maxf(float(d.lifetime), 1.0)
		out.append({"foot": to_screen(p.pos), "u": clampf(1.0 - float(p.ticks_left) / life, 0.0, 1.0),
			"size": clampf(float(d.radius) * SP_SHOT_SCALE, SP_SHOT_MIN, SP_SHOT_MAX),
			"dir": screen_dir(int(p.facing)), "p": p})
	if out.size() > count(SP_SHOTS_MAX):
		out.resize(count(SP_SHOTS_MAX))
	if not out.is_empty():
		run.last_foot = out[0].foot
		run.last_tick = tick()
		run.last_dir = out[0].dir
		run.last_size = out[0].size
	return out


## Where and when the Skill struck: {foot, age} from its first hit, else where its projectile was last seen;
## {} before (or once SP_IMPACT_TICKS and `linger` more have passed).
func impact(run: Dictionary, linger := 0) -> Dictionary:
	var age := -1
	var foot := Vector2.ZERO
	if int(run.hit_tick) >= 0:
		age = tick() - int(run.hit_tick)
		foot = to_screen(run.hit_pos)
	elif run.has("last_tick") and tick() - int(run.last_tick) > 2:
		age = tick() - int(run.last_tick) - 2
		foot = run.last_foot
	if age < 0 or age > SP_IMPACT_TICKS + linger:
		return {}
	return {"foot": foot, "age": age}


## The spot a melee or area Skill strikes: its prey (kept by `lock_prey` in start) else ahead of the caster.
func strike_spot(run: Dictionary, feet: Vector2) -> Vector2:
	if int(run.get("target", -1)) >= 0:
		return prey_feet(run)
	return feet + screen_dir(int(run.facing)) * SP_AHEAD_PX


## A small named emblem, upright, centre `c`, about `size` px across, pointing along `dir` (screen), turned
## `turn` radians, in the run's [glow, core] colours. The Specials' vocabulary of shapes: flame, brand, ember,
## crownflame, sun, tongue, star, skull, wisp, hexagon, inkblot, scale, bomb, orb, ki, wolf, bear, lantern, axe,
## bone, rock, rubble, iceblock, shard, spray, spear, glob, cloud, crescent, bolt, palm, fist, foot, paw, leaf,
## lotus, eye, swirl, note, rings, net, moon, shield, blade, wing, bell, flag.
func emblem(kind: StringName, c: Vector2, size: float, colors: Array, al: float, dir := Vector2.RIGHT,
		turn := 0.0) -> void:
	if al <= 0.01 or size < 2.0:
		return
	size *= SP_EMBLEM_BOOST
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	# The floor under it: an emblem hangs about a fighter's chest over the ground and drops a soft shadow there.
	drop_shadow(c + Vector2(0, EMBLEM_FLOOR), EMBLEM_FLOOR, size * EMBLEM_SHADOW_SIZE, al * EMBLEM_SHADOW)
	var ink := Color(style().ink, al)
	var glow: Color = colors[0]
	var core: Color = colors[1]
	var s := 1.0 if dir.x >= 0.0 else -1.0
	var side := dir.orthogonal()
	var spin := Vector2.from_angle(turn)
	match kind:
		&"flame":
			v._draw_flame(c + Vector2(0, size * 0.55), size * 1.1, colors, al, int(c.x * 0.1))
		&"tongue":
			v._draw_flame(c + Vector2(-size * 0.25, size * 0.5), size * 0.9, colors, al, int(c.x * 0.1))
			v._draw_flame(c + Vector2(size * 0.3, size * 0.5), size * 0.7, colors, al, int(c.x * 0.1) + 5)
		&"brand":
			band_line(c - dir * size * 0.7 + Vector2(0, size * 0.1), c + dir * size * 0.1, Color(style().wood, al), size * 0.18)
			v._draw_flame(c + dir * size * 0.3 + Vector2(0, size * 0.35), size * 0.8, colors, al, int(c.x * 0.1))
		&"ember":
			facet(c, size * 0.5, ink)
			facet(c, size * 0.4, Color(glow, al))
			facet(c, size * 0.2, Color(core, al))
			for k in 3:
				var ang := tick() * 0.2 + k * TAU / 3.0
				facet(c + Vector2.from_angle(ang) * size * 0.75, size * 0.1, Color(core, 0.8 * al))
		&"crownflame":
			v._draw_flame(c + Vector2(0, size * 0.5), size, colors, al, int(c.x * 0.1))
			var crown := PackedVector2Array()
			for k in 7:
				crown.append(c + Vector2(-size * 0.55 + size * 1.1 * k / 6.0, -size * (0.1 if k % 2 == 0 else 0.5)))
			band_polyline(crown, Color(style().grace, al), 3.0)
		&"sun":
			for k in 8:
				var ang := tick() * 0.05 + TAU * k / 8.0
				band_line(c + Vector2.from_angle(ang) * size * 0.55, c + Vector2.from_angle(ang) * size * 0.95,
					Color(core, al), 3.0, 2.0, 0.7)
			facet(c, size * 0.55, ink)
			facet(c, size * 0.46, Color(glow, al))
			facet(c, size * 0.24, Color(core.lightened(0.2), al))
		&"star":
			var pts := PackedVector2Array()
			for k in 12:
				pts.append(c + Vector2.from_angle(turn + TAU * k / 12.0) * size * (0.7 if k % 2 == 0 else 0.3))
			inked_thick(pts, Color(glow, al), 2.5)
			facet(c, size * 0.2, Color(core, al))
		&"skull":
			facet(c, size * 0.75, Color(glow, 0.35 * al))
			facet(c + Vector2(0, -size * 0.05), size * 0.5, ink)
			facet(c + Vector2(0, -size * 0.05), size * 0.42, Color(style().bone, al))
			v.draw_rect(Rect2(c + Vector2(-size * 0.22, size * 0.28), Vector2(size * 0.44, size * 0.26)), Color(style().bone, al))
			facet(c + Vector2(-size * 0.18, -size * 0.08), size * 0.12, ink)
			facet(c + Vector2(size * 0.18, -size * 0.08), size * 0.12, ink)
			facet(c + Vector2(-size * 0.18, -size * 0.08), size * 0.06, Color(core, al))
			facet(c + Vector2(size * 0.18, -size * 0.08), size * 0.06, Color(core, al))
		&"wisp":
			facet(c, size * 0.55, Color(glow, 0.4 * al))
			facet(c, size * 0.38, Color(core.lightened(0.3), al))
			for k in 3:
				var tail := c - dir * size * (0.5 + 0.4 * k) + side * sin(tick() * 0.3 + k) * size * 0.2
				facet(tail, size * (0.28 - 0.07 * k), Color(glow, (0.6 - 0.15 * k) * al))
		&"hexagon":
			var hex := PackedVector2Array()
			for k in 6:
				hex.append(c + Vector2.from_angle(turn + TAU * k / 6.0) * size * 0.65)
			inked_thick(hex, Color(glow.darkened(0.3), al), 3.0)
			var tri := PackedVector2Array()
			for k in 3:
				tri.append(c + Vector2.from_angle(turn + TAU * k / 3.0) * size * 0.45)
			band_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(core, al), 2.5, 2.0)
		&"inkblot":
			facet(c, size * 0.6, ink)
			facet(c, size * 0.5, Color(glow.darkened(0.55), al))
			for k in 4:
				var ang := turn + TAU * k / 4.0 + 0.4
				facet(c + Vector2.from_angle(ang) * size * 0.62, size * 0.17, Color(glow.darkened(0.55), al))
			facet(c + Vector2(-size * 0.15, -size * 0.15), size * 0.12, Color(core, 0.6 * al))
		&"scale":
			var dia := PackedVector2Array([c + dir * size * 0.75, c + side * size * 0.45, c - dir * size * 0.6,
				c - side * size * 0.45])
			inked_thick(dia, Color(glow, al), 3.0)
			band_line(c - dir * size * 0.3, c + dir * size * 0.4, Color(core, al), 2.5, 2.0)
			band_line(c - side * size * 0.2, c + side * size * 0.2, Color(core, 0.8 * al), 2.0, 2.0)
		&"bomb":
			facet(c, size * 0.6, ink)
			facet(c, size * 0.5, Color(style().iron, al))
			facet(c + Vector2(-size * 0.15, -size * 0.15), size * 0.12, Color(style().iron.lightened(0.4), al))
			var fuse := c + Vector2(size * 0.25, -size * 0.55)
			band_line(c + Vector2(size * 0.1, -size * 0.45), fuse, Color(style().wood, al), 3.0, 2.0)
			facet(fuse + Vector2(0, -3), size * 0.14 * (0.8 + 0.4 * sin(tick() * 0.8)), Color(core, al))
		&"orb":
			facet(c, size * 0.6, ink)
			facet(c, size * 0.5, Color(glow, al))
			facet(c, size * 0.26, Color(core, al))
		&"ki":
			facet(c, size * 0.8, Color(glow, 0.3 * al))
			facet(c, size * 0.6, ink)
			facet(c, size * 0.52, Color(glow, al))
			facet(c, size * 0.3, Color(core.lightened(0.3), al))
			for k in 3:
				band_line(c - dir * size * 0.6 + side * (k - 1) * size * 0.3, c - dir * size * 1.5 + side * (k - 1) * size * 0.4,
					Color(core, 0.6 * al), 2.0, 1.5, 0.5)
		&"wolf":
			beast_head(&"wolf", c, size * 0.55, s, 0.4, Color(glow.lightened(0.15), al), core, al)
		&"bear":
			beast_head(&"bear", c, size * 0.55, s, 0.4, Color(glow, al), core, al)
		&"lantern":
			band_line(c + Vector2(0, -size * 0.7), c + Vector2(0, -size * 0.4), ink, 2.5, 1.0, 1.0)
			inked_thick(PackedVector2Array([c + Vector2(-size * 0.3, -size * 0.4), c + Vector2(size * 0.3, -size * 0.4),
				c + Vector2(size * 0.38, size * 0.35), c + Vector2(-size * 0.38, size * 0.35)]), Color(style().iron, al), 2.5)
			facet(c + Vector2(0, 0), size * 0.28, Color(glow, al))
			facet(c + Vector2(0, 0), size * 0.14, Color(core, al))
		&"axe":
			var h0 := c - spin * size * 0.7
			var h1 := c + spin * size * 0.7
			band_line(h0, h1, Color(style().wood, al), size * 0.14, 3.0, 0.85)
			var n := spin.orthogonal()
			inked_thick(PackedVector2Array([h1 - spin * size * 0.1, h1 + n * size * 0.5 + spin * size * 0.12,
				h1 + spin * size * 0.22, h1 - n * size * 0.5 + spin * size * 0.12]), Color(style().iron, al), 2.5)
			band_line(h1 + n * size * 0.46, h1 - n * size * 0.46, Color(glow, 0.8 * al), 2.0, 1.0, 0.5)
		&"bone":
			var e0 := c - spin * size * 0.7
			var e1 := c + spin * size * 0.7
			var nn := spin.orthogonal() * size * 0.12
			band_line(e0, e1, Color(style().bone, al), size * 0.16, 3.0, 0.85)
			for e in [e0, e1]:
				facet(e + nn, size * 0.14, Color(style().bone, al))
				facet(e - nn, size * 0.14, Color(style().bone, al))
		&"spear":
			var t0 := c - spin * size * 0.9
			var t1 := c + spin * size * 0.9
			band_line(t0, t1, Color(style().bone, al), size * 0.1, 3.0, 0.85)
			var nrm := spin.orthogonal()
			inked_thick(PackedVector2Array([t1 + spin * size * 0.35, t1 + nrm * size * 0.17, t1 - nrm * size * 0.17]),
				Color(style().bone.lightened(0.1), al), 2.0)
			band_line(t0, t0 - spin * size * 0.25, Color(glow, 0.8 * al), 2.0, 1.0, 0.5)
		&"rock":
			var rp := PackedVector2Array()
			for k in 8:
				rp.append(c + Vector2.from_angle(turn + TAU * k / 8.0) * size * (0.5 + 0.2 * noise(k, 17)))
			inked_thick(rp, Color(style().stone_light, al), 3.0)
			v.draw_colored_polygon(PackedVector2Array([c, rp[0], rp[1], rp[2]]), Color(style().stone_light.lightened(0.15), al))
			v.draw_colored_polygon(PackedVector2Array([c, rp[4], rp[5], rp[6]]), Color(style().stone.darkened(0.1), al))
		&"rubble":
			for k in 3:
				var off := Vector2.from_angle(turn + TAU * k / 3.0) * size * 0.45
				emblem(&"rock", c + off, size * 0.55, colors, al, dir, turn * 1.5 + k)
		&"iceblock":
			var ib := PackedVector2Array()
			for k in 6:
				ib.append(c + Vector2.from_angle(turn + TAU * k / 6.0) * size * (0.62 if k % 2 == 0 else 0.5))
			inked_thick(ib, Color(glow.lightened(0.3), 0.92 * al), 3.0)
			v.draw_colored_polygon(PackedVector2Array([c, ib[0], ib[1], ib[2]]), Color(core, 0.7 * al))
		&"shard":
			var sp0 := c + spin * size * 0.8
			var sp1 := c - spin * size * 0.5
			var sn := spin.orthogonal() * size * 0.22
			inked_thick(PackedVector2Array([sp0, c + sn, sp1, c - sn]), Color(glow.lightened(0.25), al), 2.5)
			band_line(sp0, sp1, Color(core, 0.8 * al), 1.5, 1.0, 0.4)
		&"spray":
			for k in 3:
				emblem(&"shard", c + Vector2(0, (k - 1) * size * 0.5), size * 0.7, colors, al, dir, turn + (k - 1) * 0.3)
		&"glob":
			facet(c, size * 0.62, ink)
			facet(c + Vector2(0, size * 0.04 * sin(tick() * 0.4)), size * 0.54, Color(glow, al))
			facet(c + Vector2(-size * 0.2, -size * 0.2), size * 0.14, Color(core, 0.8 * al))
			facet(c + Vector2(size * 0.1, size * 0.62), size * 0.12, Color(glow, al))
		&"cloud":
			for k in 4:
				var off2 := Vector2(sin(tick() * 0.06 + k * 1.7), cos(tick() * 0.05 + k * 2.3)) * size * 0.3
				facet(c + off2, size * (0.45 - 0.05 * k), Color(glow, 0.5 * al))
			for k in 5:
				facet(c + Vector2(sin(k * 2.1 + tick() * 0.1), -fposmod(tick() * 0.04 + k * 0.2, 1.0)) * size * 0.6,
					size * 0.08, Color(core, 0.8 * al))
		&"crescent":
			var cr := lune(c, size * 0.9, dir, 0.32)
			inked_thick(cr, Color(glow, al), 3.0)
			band_polyline(PackedVector2Array([cr[2], cr[5], cr[8]]), Color(core, al), 2.0, 1.5)
		&"moon":
			inked_thick(lune(c, size * 0.8, Vector2(s, 0), 0.3), Color(core.lightened(0.2), al), 3.0)
		&"bolt":
			var zz := PackedVector2Array()
			for k in 5:
				zz.append(c + Vector2((k - 2) * size * 0.3, -size * 0.7 + k * size * 0.35 + (size * 0.25 if k % 2 == 0 else -size * 0.2)))
			band_polyline(zz, Color(core, al), maxf(3.0, size * 0.14), 3.0, 0.8)
		&"palm":
			palm(c, size, dir, Color(glow.lightened(0.2), al), al)
		&"fist":
			fist(c, size * 0.8, dir, Color(glow.lightened(0.2), al), al)
		&"foot":
			foot_shape(c, size, dir, Color(glow.lightened(0.2), al), al)
		&"paw":
			facet(c + Vector2(0, size * 0.15), size * 0.38, ink)
			facet(c + Vector2(0, size * 0.15), size * 0.3, Color(glow, al))
			for k in 4:
				var tp := c + Vector2(-0.42 + 0.28 * k, -0.2 - 0.12 * (1.0 if k in [1, 2] else 0.0)) * size
				facet(tp, size * 0.15, ink)
				facet(tp, size * 0.1, Color(glow, al))
		&"leaf":
			var lf := PackedVector2Array([c + dir * size * 0.7, c + side * size * 0.3, c - dir * size * 0.6, c - side * size * 0.3])
			inked_thick(lf, Color(glow, al), 2.5)
			band_line(c - dir * size * 0.55, c + dir * size * 0.55, Color(core, al), 1.5, 1.0, 0.4)
		&"lotus":
			for k in 5:
				var pa := -PI * 0.5 + (k - 2) * 0.5
				var pp := PackedVector2Array([c, c + Vector2.from_angle(pa - 0.28) * size * 0.55,
					c + Vector2.from_angle(pa) * size * 0.8, c + Vector2.from_angle(pa + 0.28) * size * 0.55])
				inked_thick(pp, Color(glow.lightened(0.25 - 0.1 * absf(k - 2)), al), 2.0)
			facet(c, size * 0.14, Color(core, al))
		&"eye":
			var up := PackedVector2Array()
			var dn := PackedVector2Array()
			for k in 9:
				var u := float(k) / 8.0
				up.append(c + Vector2((u - 0.5) * size * 1.5, -sin(u * PI) * size * 0.36))
				dn.append(c + Vector2((u - 0.5) * size * 1.5, sin(u * PI) * size * 0.36))
			dn.reverse()
			up.append_array(dn)
			inked_thick(up, Color(style().bone, al), 2.5)
			facet(c, size * 0.24, Color(glow, al))
			facet(c, size * 0.12, ink)
		&"swirl":
			for k in 3:
				var rr := size * (0.3 + 0.2 * k)
				arc(c, rr, turn + k * 1.6, turn + k * 1.6 + 3.6, Color(glow, (0.9 - 0.15 * k) * al), 3.0, 14)
		&"note":
			facet(c + Vector2(-size * 0.15, size * 0.35), size * 0.27, ink)
			facet(c + Vector2(-size * 0.15, size * 0.35), size * 0.2, Color(core, al))
			band_line(c + Vector2(size * 0.08, size * 0.3), c + Vector2(size * 0.08, -size * 0.6), Color(core, al), 3.0, 2.0)
			band_line(c + Vector2(size * 0.08, -size * 0.6), c + Vector2(size * 0.45, -size * 0.35), Color(core, al), 3.0, 2.0)
		&"rings":
			for k in 3:
				arc(c + dir * size * 0.3 * k, size * (0.35 + 0.2 * k), -0.9 + (0.0 if s > 0.0 else PI), 0.9 + (0.0 if s > 0.0 else PI),
					Color(glow, (0.95 - 0.2 * k) * al), 3.0, 10)
		&"net":
			var rad := size * 0.7
			var dia2 := PackedVector2Array([c + Vector2(0, -rad), c + Vector2(rad, 0), c + Vector2(0, rad), c + Vector2(-rad, 0)])
			inked_thick(dia2, Color(glow, 0.25 * al), 2.5)
			for k in range(-1, 2):
				band_line(c + Vector2(k * rad * 0.5, -rad * (1.0 - absf(k) * 0.5)), c + Vector2(k * rad * 0.5, rad * (1.0 - absf(k) * 0.5)),
					Color(core, al), 1.5, 1.0, 0.5)
				band_line(c + Vector2(-rad * (1.0 - absf(k) * 0.5), k * rad * 0.5), c + Vector2(rad * (1.0 - absf(k) * 0.5), k * rad * 0.5),
					Color(core, al), 1.5, 1.0, 0.5)
		&"shield":
			var sh := PackedVector2Array([c + Vector2(-size * 0.45, -size * 0.6), c + Vector2(size * 0.45, -size * 0.6),
				c + Vector2(size * 0.45, size * 0.1), c + Vector2(0, size * 0.7), c + Vector2(-size * 0.45, size * 0.1)])
			inked_thick(sh, Color(style().iron, al), 3.0)
			v.draw_line(c + Vector2(0, -size * 0.55), c + Vector2(0, size * 0.6), Color(glow, al), 3.0)
			v.draw_line(c + Vector2(-size * 0.4, -size * 0.1), c + Vector2(size * 0.4, -size * 0.1), Color(glow, al), 3.0)
		&"blade":
			var b0 := c - spin * size * 0.8
			var b1 := c + spin * size * 0.8
			var bn := spin.orthogonal() * size * 0.14
			inked_thick(PackedVector2Array([b1, c + bn, b0, c - bn]), Color(style().iron.lightened(0.3), al), 2.5)
			band_line(b0, b0 - spin * size * 0.25, Color(style().wood, al), size * 0.14)
			band_line(b0 - bn * 1.6, b0 + bn * 1.6, Color(glow, al), 3.0, 2.0)
		&"wing":
			var wp := PackedVector2Array([c, c + Vector2(s * size * 0.5, -size * 0.7), c + Vector2(s * size * 1.0, -size * 0.35),
				c + Vector2(s * size * 0.8, 0.0), c + Vector2(s * size * 0.55, size * 0.1), c + Vector2(s * size * 0.3, size * 0.25)])
			inked_thick(wp, Color(glow, al), 2.5)
			band_line(c, c + Vector2(s * size * 0.9, -size * 0.3), Color(core, al), 2.0, 1.5, 0.5)
		&"bell":
			inked_thick(PackedVector2Array([c + Vector2(-size * 0.2, -size * 0.6), c + Vector2(size * 0.2, -size * 0.6),
				c + Vector2(size * 0.55, size * 0.4), c + Vector2(-size * 0.55, size * 0.4)]), Color(style().grace, al), 3.0)
			facet(c + Vector2(0, size * 0.5), size * 0.14, ink)
		&"flag":
			band_line(c + Vector2(0, size * 0.8), c + Vector2(0, -size * 0.8), Color(style().wood, al), 4.0, 3.0, 0.85)
			var wave := sin(tick() * 0.2) * size * 0.08
			inked_thick(PackedVector2Array([c + Vector2(0, -size * 0.8), c + Vector2(size * 0.7, -size * 0.65 + wave),
				c + Vector2(size * 0.55, -size * 0.35), c + Vector2(size * 0.7, -size * 0.1 - wave), c + Vector2(0, -size * 0.1)]),
				Color(glow, al), 2.5)
		_:
			facet(c, size * 0.5, ink)
			facet(c, size * 0.4, Color(glow, al))


## A burst of `kind` shards flying out of `foot` over a floor ring, age 0 to SP_IMPACT_TICKS: the Specials' hit.
## `part` &"ring" draws only the floor ring (call it under the fighters), &"pieces" only the flying shards (over them).
func burst(kind: StringName, foot: Vector2, age: int, colors: Array, size: float, al: float, part := &"ring",
		pieces := 5) -> void:
	if age < 0 or age > SP_IMPACT_TICKS:
		return
	var u := float(age) / SP_IMPACT_TICKS
	var fade := al * (1.0 - u * u)
	var e := ease_out(u)
	if part == &"ring":
		floor_ring(foot, size * (0.5 + 1.4 * e), Color(colors[0], fade), 4.0 * (1.0 - u) + 1.0)
		return
	for k in count(pieces):
		var ang := TAU * (k + noise(k, 5) * 0.5) / pieces
		var at := foot + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * size * 1.3 * e - Vector2(0, size * 0.8 * sin(PI * u))
		emblem(kind, at, size * 0.4 * (1.0 - u * 0.5), colors, fade, Vector2.from_angle(ang), ang + u * 4.0)


## The startup flourish of a Special: a ring closing on the floor at the feet (call under the body) and, in
## `gather_over`, the emblem swelling at the hand (call over the body). Short: it is over with the startup.
const SP_GATHER_RING := 72.0
const SP_GATHER_AHEAD := 44.0
const SP_GATHER_SIZE := 24.0


func gather_ring(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0 or int(run.at) >= (run.action as ActionData).startup:
		return
	var u := ease_out(startup_share(run))
	floor_ring(feet, SP_GATHER_RING * (1.35 - 0.35 * u), Color(run.colors[0], 0.8 * al * u), 3.0)


func gather_over(run: Dictionary, feet: Vector2, kind: StringName, al: float, size := SP_GATHER_SIZE) -> void:
	if int(run.ended) >= 0 or int(run.at) >= (run.action as ActionData).startup:
		return
	var u := ease_out(startup_share(run))
	emblem(kind, chest(feet) + screen_dir(int(run.facing)) * SP_GATHER_AHEAD, size * u, run.colors, al * u,
		screen_dir(int(run.facing)), tick() * 0.2)


## Faded echoes of a flying emblem behind it, along -dir, `n` of them `gap` px apart.
func echoes(kind: StringName, c: Vector2, dir: Vector2, size: float, colors: Array, al: float, turn: float, n := 3,
		gap := 14.0) -> void:
	for k in range(n, 0, -1):
		var f := 1.0 - float(k) / (n + 1)
		emblem(kind, c - dir * gap * k, size * (0.55 + 0.3 * f), colors, al * 0.3 * f, dir, turn - 0.4 * k)


## Ticks into the current action, going on past its end (the run's after): call it from a draw hook every frame
## while the run is on so the last tick is kept.
func tl(run: Dictionary) -> int:
	if int(run.ended) < 0:
		run.last_at = int(run.at)
		return int(run.at)
	return int(run.get("last_at", int(run.at))) + since_end(run)


## Ticks since the strike (the start of the action's active frames), negative before it.
func since_strike(run: Dictionary) -> int:
	return tl(run) - (run.action as ActionData).startup


## 0 to 1 through the startup, then 1.
func wind_up(run: Dictionary) -> float:
	return clampf(float(tl(run) + 1) / maxf((run.action as ActionData).startup, 1.0), 0.0, 1.0)
