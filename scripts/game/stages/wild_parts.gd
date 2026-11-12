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

## Points of an ellipse on the floor round `c`, radius `r` (squashed by Y_SCALE).
static func ellipse_pts(c: Vector2, r: float, n := ELLIPSE_POINTS) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var ang := TAU * k / n
		pts.append(c + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * r)
	return pts


## A soft contact shadow on the floor (an ink ellipse) under a standing or air thing.
func shadow(foot: Vector2, r: float, al: float) -> void:
	if r < 1.0 or al <= 0.01:
		return
	v.draw_colored_polygon(ellipse_pts(foot, r, 12), Color(style().ink, SHADOW_ALPHA * al))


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
	floor_arc(c, r, 0.0, TAU, color, width)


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
			band_polyline(pts, Color(color, al), 2.5, 3.0, 0.8)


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
	var tip := foot + Vector2(lean, -h)
	var l := foot - Vector2(w * 0.5, 0)
	var r := foot + Vector2(w * 0.5, 0)
	v._inked(PackedVector2Array([l, tip, r]), Color(fill, al), 2.5)
	v.draw_colored_polygon(PackedVector2Array([foot, tip, r]), Color(fill.darkened(0.3), al))
	v.draw_line(foot, tip, Color(fill.lightened(0.35), 0.8 * al), 1.5)


## A crystal standing at `foot`: a five sided shard `h` tall and `w` wide, leaning `lean` px.
func crystal(foot: Vector2, h: float, w: float, colors: Array, al: float, lean := 0.0) -> void:
	if h < 2.0 or al <= 0.01:
		return
	var up := Vector2(lean, -h)
	var pts := PackedVector2Array([foot - Vector2(w * 0.4, 0), foot - Vector2(w * 0.5, 0) + up * 0.7,
		foot + up, foot + Vector2(w * 0.5, 0) + up * 0.7, foot + Vector2(w * 0.4, 0)])
	v._inked(pts, Color(colors[0], al), 2.5)
	v.draw_colored_polygon(PackedVector2Array([foot, foot + up, pts[3], pts[4]]), Color(colors[0].darkened(0.25), al))
	v.draw_line(foot + up * 0.2, foot + up * 0.92, Color(colors[1], al), 2.0)


## A curved bone (a rib or horn) standing at `foot`: `h` tall, `w` thick at the root, bending `bend` px.
func bone_spike(foot: Vector2, h: float, w: float, al: float, bend: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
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
	v._inked(left, Color(style().bone, al), 2.5)


## A stone slab heaved up at `foot`: `w` wide, `h` tall, tilted `tilt` (radians) away from upright.
func slab(foot: Vector2, w: float, h: float, tilt: float, fill: Color, al: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
	var up := Vector2(0, -h).rotated(tilt)
	var side := Vector2(w * 0.5, 0)
	var pts := PackedVector2Array([foot - side, foot - side + up, foot + side + up * 0.85, foot + side])
	v._inked(pts, Color(fill, al), 2.5)
	v.draw_line(foot - side + up, foot + side + up * 0.85, Color(fill.lightened(0.3), al), 2.5)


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
		v._facet(ec, size * 0.24, ink)
		v._facet(ec, size * 0.17, Color(fill, al))
	if not (h.jaw as Array).is_empty():
		var jaw := []
		for p: Vector2 in h.jaw:
			jaw.append(JAW_HINGE + ((p as Vector2) - JAW_HINGE).rotated(open * 0.7))
		var jaw_pts := place(jaw, c, size, s, turn)
		v._inked(jaw_pts, Color(fill.darkened(0.2), al), 3.0)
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
	v._inked(place(h.upper, c, size, s, turn), Color(fill, al), 3.0)
	var ec2: Vector2 = c + Vector2((h.eye as Vector2).x * s, (h.eye as Vector2).y).rotated(turn * s) * size
	v._facet(ec2, size * 0.13, ink)
	v._facet(ec2, size * 0.08, Color(eye, al))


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
		v._facet(beam[4], maxf(2.0, size * 0.05), Color(colors[1], al))


## An open palm `size` px long pointing along `dir` (fingers forward), centre `c`.
func palm(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var w := size * 0.42
	var heel := c - dir * size * 0.45
	var knuck := c + dir * size * 0.05
	v._inked(PackedVector2Array([heel - side * w * 0.8, knuck - side * w, knuck + side * w, heel + side * w * 0.8]),
		Color(fill, al), 2.5)
	for k in 4:
		var off := (-0.75 + 0.5 * k) * w
		var length := size * (0.42 if k in [1, 2] else 0.34)
		var base := knuck + side * off
		var fw := w * 0.22
		v._inked(PackedVector2Array([base - side * fw, base - side * fw + dir * length, base + side * fw + dir * length,
			base + side * fw]), Color(fill, al), 2.0)
	var tb := heel.lerp(knuck, 0.4) - side * w * 0.9
	v._inked(PackedVector2Array([tb + dir * size * 0.08, tb - side * size * 0.22 + dir * size * 0.28,
		tb - side * size * 0.08 + dir * size * 0.34, tb + side * size * 0.1 + dir * size * 0.12]), Color(fill, al), 2.0)


## A fist `size` px across punching along `dir`, centre `c`: knuckles forward, the thumb across, a cuff.
func fist(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var h := size * 0.5
	var pts := PackedVector2Array([c - dir * h - side * h * 0.8, c + dir * h * 0.7 - side * h,
		c + dir * h - side * h * 0.6, c + dir * h + side * h * 0.6, c + dir * h * 0.7 + side * h,
		c - dir * h + side * h * 0.8])
	v._inked(pts, Color(fill, al), 3.0)
	for k in 3:
		var u := -0.5 + 0.5 * k
		v.draw_line(c + dir * h * 0.45 + side * h * u, c + dir * h * 0.95 + side * h * u,
			Color(style().ink, 0.8 * al), maxf(1.5, size * 0.05))
	v.draw_line(c - dir * h * 0.1 + side * h * 0.75, c + dir * h * 0.5 + side * h * 0.1,
		Color(style().ink, 0.8 * al), maxf(1.5, size * 0.06))
	var cuff := c - dir * h * 1.25
	v._inked(PackedVector2Array([cuff - side * h * 0.7, c - dir * h - side * h * 0.8, c - dir * h + side * h * 0.8,
		cuff + side * h * 0.7]), Color(fill.darkened(0.35), al), 2.5)


## A bare foot or sole `size` px long, toes along `dir`: a heel, an arch, toes.
func foot_shape(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var pts := PackedVector2Array([c - dir * size * 0.5, c - dir * size * 0.45 - side * size * 0.17,
		c + dir * size * 0.1 - side * size * 0.2, c + dir * size * 0.42 - side * size * 0.22,
		c + dir * size * 0.5 - side * size * 0.05, c + dir * size * 0.42 + side * size * 0.14,
		c + dir * size * 0.05 + side * size * 0.1, c - dir * size * 0.4 + side * size * 0.14])
	v._inked(pts, Color(fill, al), 2.5)
	# A shin rising from the heel, so it reads as a kick and not a print.
	var shin := c - dir * size * 0.3 - side * size * 0.15
	band_line(shin, shin - dir * size * 0.7 - side * size * 0.15, Color(fill, al), size * 0.24, 3.0, 0.85)


## A skeletal hand rising from `foot`: a wrist and four clawed fingers, `size` px, curling by `curl` 0 to 1.
func bone_hand(foot: Vector2, size: float, curl: float, al: float, s := 1.0) -> void:
	var bone := Color(style().bone, al)
	var wrist := foot + Vector2(0, -size * 0.45)
	band_line(foot, wrist, bone, size * 0.12, 3.0, 0.85)
	v._facet(wrist, size * 0.14, bone)
	for k in 4:
		var spread := (-0.6 + 0.4 * k) * s
		var dir := Vector2(spread * 0.6, -1.0).normalized()
		var p1 := wrist + dir * size * 0.32
		var dir2 := dir.rotated(curl * 0.9 * s)
		var p2 := p1 + dir2 * size * 0.25
		var p3 := p2 + dir2.rotated(curl * 0.9 * s) * size * 0.18
		band_polyline(PackedVector2Array([wrist, p1, p2, p3]), bone, size * 0.07, 3.0, 0.85)
