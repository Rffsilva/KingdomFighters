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
## The lantern emblem's frame: how much darker than iron it is drawn.
const LANTERN_FRAME_DARK := 0.7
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
	# A prey the Skill cannot reach is not flown to: the spot is pulled into the hit (hit_spot).
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		return hit_spot(run, v.sim.fighters[t].pos)
	return to_screen(run.hit_pos) if int(run.hit_tick) >= 0 else hit_spot(run, run.target_pos)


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
	var tip := foot + Vector2(lean, -h)
	solid_blade(foot, tip, w, colors[0], al)
	solid_blade(foot + Vector2(w * 0.12, 0), tip + Vector2(0, h * 0.12), w * 0.4, colors[1].lightened(0.2), al)


## A curved bone (a rib or horn) standing at `foot`: `h` tall, `w` thick at the root, bending `bend` px.
func bone_spike(foot: Vector2, h: float, w: float, al: float, bend: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	var pts := PackedVector2Array()
	for k in 5:
		var u := float(k) / 4.0
		pts.append(foot + Vector2(bend * u * u, -h * u))
	for k in 4:
		solid_blade(pts[k], pts[k + 1], maxf(2.5, w * (1.0 - 0.22 * k)), style().bone, al)


## A stone slab heaved up at `foot`: `w` wide, `h` tall, tilted `tilt` (radians) away from upright.
func slab(foot: Vector2, w: float, h: float, tilt: float, fill: Color, al: float) -> void:
	if h < 2.0 or al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	solid_box(foot, w, w * 0.45, h, fill, al, tilt)


## A chain of blades along `pts` (a root, a vine, a limb, a tail as a solid), `w` px at its root, thinning if `taper`.
func chain_blades(pts: PackedVector2Array, w: float, col: Color, al: float, taper := false) -> void:
	for k in pts.size() - 1:
		var f := 1.0 - (float(k) / pts.size() * 0.6 if taper else 0.0)
		solid_blade(pts[k], pts[k + 1], maxf(2.5, w * f * 1.15), col, al)
		solid_ball(pts[k], maxf(1.5, w * f * 0.5), col, al, false)


## An arc from..to (radians) round `c` (flat radius `r`, squashed by `squash`) made of blades: a swoosh with a body.
func blade_arc(c: Vector2, r: float, from: float, to: float, w: float, col: Color, al: float, squash := 1.0, steps := 10) -> void:
	var pts := PackedVector2Array()
	for k in steps + 1:
		var a := lerpf(from, to, float(k) / steps)
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * squash))
	for k in steps:
		solid_blade(pts[k], pts[k + 1], w * (0.5 + 0.5 * sin(PI * (float(k) + 0.5) / steps)) + 1.0, col, al)


## An impact burst: `n` blades radiating from `c` on a floor-parallel ellipse (far ones first) round a bright ball.
const SPARK_ROT := 0.2
func spark(c: Vector2, r: float, n: int, glow: Color, core: Color, al: float, turn := 0.0) -> void:
	if r < 2.0 or al <= 0.01:
		return
	for near in [false, true]:
		if near:
			solid_ball(c, r * 0.3, core, al, false)
		for k in n:
			var a := turn + TAU * k / n
			if (sin(a) >= 0.0) != near:
				continue
			var d := Vector2(cos(a), sin(a) * ArenaView.Y_SCALE)
			solid_blade(c + d * r * 0.25, c + d * r * (0.9 if k % 2 == 0 else 0.6), r * 0.2, glow, al)


# --- Motifs as solids (Skill depth pass, 2026-11-13): balls, blades, boxes, cones, lathes; none is a flat icon ---

## Maps unit points (x forward, y down) to the screen: centre `c`, `size` px, `s` = +1 facing right, -1 left.
static func place(pts: Array, c: Vector2, size: float, s: float, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p.x * s, p.y).rotated(turn * s) * size)
	return out


## A flat plate (a hexagon, a scale, a leaf, a shield) lying at `c`: its unit outline (`pts`, x and y in units of
## `size` px) turned `rot` in its own plane then squashed to `tilt` (1 faces the camera, small is nearly edge on),
## with a thick lit top and a shaded side.
func plate(c: Vector2, pts: Array, size: float, fill: Color, al: float, rot: float, tilt: float) -> void:
	var out := PackedVector2Array()
	for p in pts:
		var q: Vector2 = (p as Vector2).rotated(rot) * size
		out.append(c + Vector2(q.x, q.y * tilt))
	thick(out, side_vec(maxf(PLATE_DEPTH_MIN, size * PLATE_DEPTH)), fill, al, 2.5)


## A leaf or feather's outline in units (long, pointed), for `plate`.
const LEAF_PTS := [Vector2(0.8, 0.0), Vector2(0.0, 0.35), Vector2(-0.8, 0.0), Vector2(0.0, -0.35)]
const PLATE_DEPTH := 0.14
const PLATE_DEPTH_MIN := 3.0
## A flying plate's tilt breathes between these as it turns.
const PLATE_TILT_MIN := 0.35
const PLATE_TILT_MAX := 0.85


## The tilt of a plate that has turned `turn` radians.
static func plate_tilt(turn: float) -> float:
	return lerpf(PLATE_TILT_MIN, PLATE_TILT_MAX, absf(sin(turn * 0.5)))


## A flame as stacked cones: an outer tongue, a hot inner one and two side licks, swaying with the ticks.
const FLAME_W := 0.4
const FLAME_INNER := 0.6
func flame(base: Vector2, size: float, colors: Array, al: float, seed: int) -> void:
	if al <= 0.01 or size < 2.0:
		return
	var lean := sin(tick() * 0.3 + seed) * size * 0.14
	for k in [-1.0, 1.0]:
		var tall := 0.5 + 0.3 * noise(seed, int(k) + 3)
		solid_cone(base + Vector2(k * size * 0.16, 0), size * tall, size * FLAME_W * 0.6, Color(colors[0], 0.85), al, lean * 0.4 + k * size * 0.16)
	solid_cone(base, size, size * FLAME_W, Color(colors[0], 0.9), al, lean)
	solid_cone(base + Vector2(0, 1), size * FLAME_INNER, size * FLAME_W * 0.55, Color(colors[1], 1.0), al, lean * 0.5)
	solid_ball(base - Vector2(0, size * 0.06), size * 0.16, Color(colors[1], 1.0), al * 0.9, false)


## A skull: a cranium ball, a jaw block with teeth, two dark sockets with a glint and a nose hole.
const SKULL_R := 0.34
const SKULL_JAW_W := 0.9
const SKULL_JAW_H := 0.55
const SKULL_SOCKET := 0.27
func skull_solid(c: Vector2, size: float, glint: Color, al: float) -> void:
	var st := style()
	var r := size * SKULL_R
	var jaw_foot := c + Vector2(0, r * 1.05)
	solid_box(jaw_foot, r * SKULL_JAW_W * 2.0, r * 1.1, r * SKULL_JAW_H, st.bone.darkened(0.1), al)
	var jaw_front := jaw_foot.y + r * 0.55 * ArenaView.Y_SCALE - r * SKULL_JAW_H
	for k in 3:
		var x := c.x + (k - 1) * r * 0.36
		v.draw_line(Vector2(x, jaw_front), Vector2(x, jaw_front + r * 0.4), Color(st.ink, al), 2.0)
	solid_ball(c, r, st.bone, al)
	for sgn in [-1.0, 1.0]:
		var eye := c + Vector2(sgn * r * 0.42, r * 0.18)
		v.draw_colored_polygon(_ell(eye, r * SKULL_SOCKET, r * SKULL_SOCKET * 1.1, 10), Color(st.ink, al))
		v.draw_circle(eye + Vector2(0, r * 0.03), r * 0.1, Color(glint, al))
	v.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.4), c + Vector2(r * 0.1, r * 0.62), c + Vector2(-r * 0.1, r * 0.62)]),
		Color(st.ink, al))


## A clenched fist as a solid at `c`, `size` px across: a block of three balls, four knuckle balls along the front
## with creases, and the thumb folded across them.
const FIST_H := 0.55
const FIST_D := 0.7
const FIST_W := 1.0
const FIST_KNUCKLE := 0.13
const FIST_MASS := 0.34
const FIST_PROFILE := [Vector2(-0.4, -0.38), Vector2(0.2, -0.46), Vector2(0.48, -0.34), Vector2(0.54, 0.0), Vector2(0.5, 0.3),
	Vector2(0.3, 0.46), Vector2(-0.28, 0.44), Vector2(-0.46, 0.05)]
const FIST_DEPTH := 0.3
const FIST_FINGER_LINES := [-0.2, 0.0, 0.2]
const FIST_KNUCKLES := 4
## A clenched fist in profile, knuckles toward `facing`: a forearm blade, a faceted thick mass, ink lines between the
## fingers, a row of lit knuckle balls on the front edge and a thumb across the fingers.
func fist_block(c: Vector2, size: float, fill: Color, al: float, facing := 1.0) -> void:
	if al <= 0.01:
		return
	var ink := Color(style().ink, 0.9 * al)
	var arm := PackedVector2Array([c + Vector2(-facing * size * 1.1, -size * 0.28), c + Vector2(-facing * size * 0.3, -size * 0.32),
		c + Vector2(-facing * size * 0.3, size * 0.3), c + Vector2(-facing * size * 1.1, size * 0.26)])
	thick(arm, side_vec(size * 0.2), fill.darkened(0.25), al, 3.0)
	var mass := PackedVector2Array()
	for q in FIST_PROFILE:
		mass.append(c + Vector2(q.x * facing, q.y) * size)
	thick(mass, side_vec(size * FIST_DEPTH), fill, al, 3.0)
	for y in FIST_FINGER_LINES:
		v.draw_line(c + Vector2(facing * size * 0.14, y * size), c + Vector2(facing * size * 0.5, y * size), ink, 2.0)
	for k in FIST_KNUCKLES:
		var ky := (-0.3 + 0.2 * k) * size
		solid_ball(c + Vector2(facing * size * 0.5, ky), size * 0.11, fill.lightened(0.18), al, false)
	var th := PackedVector2Array()
	for q in [Vector2(-0.2, 0.18), Vector2(0.3, 0.1), Vector2(0.42, 0.28), Vector2(0.2, 0.42), Vector2(-0.15, 0.4)]:
		th.append(c + Vector2(q.x * facing, q.y) * size)
	thick(th, side_vec(size * 0.1), fill.darkened(0.08), al, 2.5)


## A fist `size` px across punching along `dir`: the fist solid (its knuckles the front edge).
func fist(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	fist_block(c, size, fill, al, -1.0 if dir.x < -0.1 else 1.0)


## A beast's head as solids in profile, facing `s` (+1 right): a cranium ball, a snout (a blade tipped by a dark nose
## ball), a jaw blade hinged under it that drops with `open` (0 to 1) and shows fangs, ears (cones or balls), a mane
## ring for a lion, back swept horns for a dragon, two eyes. `size` px a unit, `turn` tips it.
const HEAD_BY := {
	&"bear": {"snout": 0.5, "w": 0.5, "ears": &"balls"},
	&"wolf": {"snout": 1.0, "w": 0.36, "ears": &"cones"},
	&"lion": {"snout": 0.55, "w": 0.46, "ears": &"mane"},
	&"dragon": {"snout": 1.05, "w": 0.38, "ears": &"horns"},
	&"stag": {"snout": 0.8, "w": 0.32, "ears": &"cones"},
}
const HEAD_CRANIUM := 0.6
const HEAD_FANG := 0.16
## Head wedge: snout half height (x the head's w), depth vector (x size), jaw swing (rad), nose ball (x size).
const HEAD_SNOUT_H := 0.5
const HEAD_DEPTH_X := 0.1
const HEAD_DEPTH_Y := 0.08
const HEAD_JAW_OPEN := 0.75
const HEAD_NOSE := 0.1
const HEAD_EAR := 0.24
func beast_head(kind: StringName, c: Vector2, size: float, s: float, open: float, fill: Color, eye: Color,
		al: float, turn := 0.0) -> void:
	if al <= 0.01 or size < 2.0:
		return
	var st := style()
	var h: Dictionary = HEAD_BY.get(kind, HEAD_BY[&"bear"])
	var f := Vector2(s, 0).rotated(turn * s)
	var cr := c - f * size * 0.22
	var rc := size * HEAD_CRANIUM
	var base: Color = fill
	var dark := fill.darkened(0.28)
	# Behind the head: the mane, the far ear, the horns.
	match h.ears:
		&"mane":
			for k in 8:
				var ang := TAU * k / 8.0
				solid_ball(cr + Vector2.from_angle(ang) * rc * 0.95, rc * 0.42, fill.darkened(0.15 + 0.1 * float(k % 2)), al)
		&"horns":
			for sgn in [-1.0, 1.0]:
				var hb := cr + Vector2(-s * rc * 0.2, -rc * 0.6 + sgn * rc * 0.2)
				solid_blade(hb, hb + Vector2(-s * rc * 1.0, -rc * (0.7 + 0.3 * sgn)), rc * 0.4, st.bone.darkened(0.1), al)
		&"cones":
			solid_cone(cr + Vector2(-s * rc * 0.35, -rc * 0.55), rc * 0.95, rc * 0.5, dark, al, -s * rc * 0.1)
		&"balls":
			solid_ball(cr + Vector2(-s * rc * 0.5, -rc * 0.75), rc * 0.3, dark, al)
	# A low-poly head seen from the side: a skull wedge into a snout box, a brow plane, a hinged jaw wedge.
	var xf := func(p: Vector2) -> Vector2:
		return cr + Vector2(p.x * s, p.y).rotated(turn * s) * size
	var sx: float = 0.35 + float(h.snout) * 0.8
	var sh: float = float(h.w) * HEAD_SNOUT_H
	var depth := Vector2(size * HEAD_DEPTH_X, size * HEAD_DEPTH_Y)
	if kind != &"stag":
		var jaw := PackedVector2Array()
		var hinge := Vector2(0.0, 0.3)
		for p: Vector2 in [Vector2(0.0, 0.0), Vector2(sx * 0.95, -0.02), Vector2(sx, 0.16), Vector2(sx * 0.4, 0.3), Vector2(-0.1, 0.22)]:
			jaw.append(xf.call(hinge + (p * Vector2(1.0, 1.0)).rotated(open * HEAD_JAW_OPEN * s * s)))
		thick(jaw, depth, dark, al)
		if open > 0.15:
			for k in 2:
				var at: Vector2 = xf.call(hinge + Vector2(sx * (0.45 + 0.3 * k), 0.0).rotated(open * HEAD_JAW_OPEN * s * s))
				solid_blade(at, at + Vector2(0, -size * HEAD_FANG), size * 0.1, st.bone, al)
	if h.ears == &"balls":
		solid_ball(xf.call(Vector2(-0.05, -0.62)), size * HEAD_EAR * 0.9, dark.darkened(0.2), al)
	var skull := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.55, 0.1), Vector2(-0.5, -0.38), Vector2(-0.15, -0.62), Vector2(0.25, -0.52),
			Vector2(0.38, -sh - 0.08), Vector2(sx, -sh), Vector2(sx + 0.1, 0.0), Vector2(sx, sh + 0.05),
			Vector2(0.3, 0.3), Vector2(-0.05, 0.42), Vector2(-0.45, 0.3)]:
		skull.append(xf.call(p))
	thick(skull, depth, base, al)
	# The brow plane: a lit wedge along the top of the skull and snout, and a dark brow ridge over the eye.
	var brow := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.4, -0.4), Vector2(-0.12, -0.6), Vector2(0.24, -0.5), Vector2(sx, -sh), Vector2(0.3, -sh * 0.2), Vector2(0.0, -0.3)]:
		brow.append(xf.call(p))
	v.draw_colored_polygon(brow, Color(lit_tone(base), 0.85 * al))
	v.draw_line(xf.call(Vector2(0.05, -0.28)), xf.call(Vector2(0.38, -0.22)), Color(st.ink, 0.8 * al), size * 0.07)
	if h.ears == &"cones" or h.ears == &"horns":
		solid_cone(xf.call(Vector2(-0.2, -0.5)), size * 0.55, size * 0.3, base, al, -s * size * 0.06)
	elif h.ears == &"balls":
		solid_ball(xf.call(Vector2(-0.34, -0.56)), size * HEAD_EAR, dark, al)
		solid_ball(xf.call(Vector2(-0.32, -0.54)), size * HEAD_EAR * 0.5, lit_tone(fill), al, false)
	solid_ball(xf.call(Vector2(sx + 0.02, -0.02)), size * HEAD_NOSE, st.ink.lerp(fill, 0.25), al)
	var f2: Vector2 = (xf.call(Vector2(sx, 0.0)) - xf.call(Vector2(0.3, 0.0))).normalized()
	var ep: Vector2 = xf.call(Vector2(0.2, -0.2))
	solid_ball(ep, size * 0.12, st.ink, al)
	solid_ball(ep + f2 * size * 0.02, size * 0.07, eye, al, false)


## Antlers rising from `root`: a main beam of blades sweeping back and up with tines, `size` px, facing `s`.
func antlers(root: Vector2, size: float, s: float, colors: Array, al: float, spread := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		var lean := s * (-0.35 + 0.25 * side) * spread
		var beam := PackedVector2Array()
		for k in 5:
			var u := float(k) / 4.0
			beam.append(root + Vector2(lean * u * size + side * 0.12 * size * u, -size * u * (1.1 - 0.1 * u)))
		for k in range(1, 4):
			var at: Vector2 = beam[k]
			var tine := at + Vector2(s * size * (0.25 - 0.05 * (k - 1)) * spread, -size * 0.28)
			solid_blade(at, tine, maxf(3.0, size * 0.08), colors[0], al)
		for k in 4:
			solid_blade(beam[k], beam[k + 1], maxf(3.0, size * 0.1 * (1.0 - 0.18 * k)), colors[0], al)
		solid_ball(beam[4], maxf(2.0, size * 0.05), colors[1], al)


## An open palm `size` px long pointing along `dir` (fingers forward), centre `c`: a box palm, four blade fingers
## fanned along it and a thumb.
const PALM_H := 0.2
## Boot: length, width, sole thickness, shin height (x size), heel offset.
const FOOT_LEN := 0.85
const FOOT_WIDTH := 0.34
const FOOT_THICK := 0.14
const FOOT_SHIN := 0.5
const FOOT_HEEL := 0.3
func palm(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var w := size * 0.42
	var h := size * PALM_H
	var heel := c - dir * size * 0.45
	var knuck := c + dir * size * 0.05 + Vector2(0, -h)
	solid_box(c + Vector2(0, h * 0.5), size * 0.55, w * 1.7, h, fill, al, dir.angle())
	var order := [0, 1, 2, 3]
	if side.y > 0.0:
		order.reverse()
	for k in order:
		var off: float = (-0.75 + 0.5 * k) * w
		var length: float = size * (0.45 if k in [1, 2] else 0.36)
		var b: Vector2 = knuck + side * off
		solid_ball(b, w * 0.26, fill.lightened(0.04), al, false)
		solid_blade(b, b + dir * length, w * 0.4, fill.lightened(0.08), al)
		solid_ball(b + dir * length, w * 0.2, fill.lightened(0.14), al, false)
	var tb := heel.lerp(knuck, 0.4) - side * w * 0.9
	solid_blade(tb, tb - side * size * 0.2 + dir * size * 0.32, size * 0.18, fill.darkened(0.06), al)


## A bare foot or sole `size` px long, toes along `dir`: a sole block, a heel ball, four toe balls and a shin.
const BOOT_LEG := [Vector2(-0.38, -1.0), Vector2(0.02, -1.0), Vector2(0.08, -0.12), Vector2(0.5, 0.0), Vector2(0.66, 0.14),
	Vector2(0.62, 0.3), Vector2(-0.42, 0.3), Vector2(-0.44, -0.1)]
const BOOT_SOLE := [Vector2(-0.42, 0.22), Vector2(0.62, 0.22), Vector2(0.62, 0.34), Vector2(-0.44, 0.34)]
const BOOT_DEPTH := 0.24
const BOOT_SCALE := 0.62
## A leg and boot in profile (a thick two-tone silhouette, a dark sole, a lit toe cap), toes along `dir`, the shin
## rising from the heel; `size` is the shin's height.
func foot_shape(c: Vector2, size: float, dir: Vector2, fill: Color, al: float) -> void:
	if al <= 0.01:
		return
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var flip := dir.x < 0.0
	var rot := dir.angle() + (PI if flip else 0.0)
	var place_pt := func(q: Vector2) -> Vector2:
		var l := Vector2(q.x * (-1.0 if flip else 1.0), q.y)
		return c + l.rotated(rot * 0.0 + (rot if absf(sin(rot)) > 0.35 else 0.0)) * size * BOOT_SCALE
	var leg := PackedVector2Array()
	for q in BOOT_LEG:
		leg.append(place_pt.call(q))
	thick(leg, side_vec(size * BOOT_DEPTH), fill, al, 3.0)
	var sole := PackedVector2Array()
	for q in BOOT_SOLE:
		sole.append(place_pt.call(q))
	v.draw_colored_polygon(sole, Color(fill.darkened(0.55), al))
	v.draw_polyline(sole + PackedVector2Array([sole[0]]), Color(style().ink, al), 2.0)
	solid_ball(place_pt.call(Vector2(0.5, 0.12)), size * 0.17, fill.lightened(0.2), al, false)


## A skeletal hand rising from `foot`: a wrist pillar, a knuckle ball and four clawed finger blades, `size` px, curling by `curl`.
func bone_hand(foot: Vector2, size: float, curl: float, al: float, s := 1.0) -> void:
	if al <= 0.01 or size < 2.0:
		return
	var bone := style().bone
	cast(foot, size * 0.12, size * 0.5, al)
	solid_pillar(foot, size * 0.45, size * 0.13, bone, al)
	var wrist := foot + Vector2(0, -size * 0.45)
	for k in 4:
		var spread := (-0.6 + 0.4 * k) * s
		var dir := Vector2(spread * 0.6, -1.0).normalized()
		var p1 := wrist + dir * size * 0.32
		var dir2 := dir.rotated(curl * 0.9 * s)
		var p2 := p1 + dir2 * size * 0.25
		var p3 := p2 + dir2.rotated(curl * 0.9 * s) * size * 0.18
		solid_blade(wrist, p1, size * 0.09, bone, al)
		solid_blade(p1, p2, size * 0.08, bone, al)
		solid_blade(p2, p3, size * 0.07, bone.lightened(0.1), al)
	solid_ball(wrist, size * 0.15, bone, al)


# --- Specials (2026-11-13): small named emblems and the shared run reading of the wild_sp_* stages ---

## A floor ring's stroke is this much wider, with an ink stroke under it at this share of its alpha.
const RING_WIDEN := 1.6
const RING_INK := 0.8
## Every emblem draws this much larger than the size its stage asks for, so a Special's motif reads at a glance.
const SP_EMBLEM_BOOST := 3.0
## Small debris kinds (leaves, spray) keep the old, smaller boost.
const SP_DEBRIS_BOOST := 1.6
const SP_DEBRIS_KINDS := [&"leaf", &"spray", &"glob_bit"]
## How far under an emblem the floor is (px), how big its drop shadow is (share of the emblem's size) and how strong.
const EMBLEM_FLOOR := 40.0
const EMBLEM_SHADOW_SIZE := 0.6
const EMBLEM_SHADOW := 0.7
## A projectile's emblem size (px) is its radius times this, kept between the two.
const SP_SHOT_SCALE := 1.3
const SP_SHOT_MIN := 18.0
const SP_SHOT_MAX := 28.0
## A projectile's body height over its floor point (px), and the most projectiles one run draws.
const SP_SHOT_LIFT := 34.0
## How far behind its launch point a flying emblem's tail may reach (px), so the tail stays where the Skill hits.
const SP_TAIL_BACK := 25.0
## A shot's emblem reaches at most its hit radius plus this (px) to each side (drawn half width of an emblem is about
## `SP_EMBLEM_EXTENT` times the size its stage asks for).
const SP_SHOT_FIT := 30.0
const SP_EMBLEM_EXTENT := 4.0
## A burst's ring reaches at most the hit's radius plus this (px).
const SP_BURST_PAD := 30.0
const SP_BURST_RING := 1.9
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
			"fit": (float(d.radius) + SP_SHOT_FIT) / SP_EMBLEM_EXTENT,
			"tail": maxf((to_screen(p.pos) - to_screen(run.origin)).dot(screen_dir(int(p.facing))), 0.0) + SP_TAIL_BACK,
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


## A bomb's landing mark while it flies: a faint disc and a ring on the floor where it will burst, as wide as the
## burst really hits, so the blast's reach is drawn before it goes off.
const ZONE_FILL := 0.3
const ZONE_RING := 0.75
const ZONE_FIT := 0.95
func landing_zone(run: Dictionary, al: float) -> void:
	var shape := hit(run)
	if int(shape.kind) != HitShape.Kind.SHOT or float(shape.burst) <= 0.0 or run_projectiles(run).is_empty():
		return
	var spot := ground(to_screen(run.origin), hit_dir(run) * (float(shape.far) - float(shape.half)))
	zone_mark(spot, float(shape.burst) * ZONE_FIT, run.colors[0], al)


## A faint disc with a ring on the floor at `spot`, `r` px: where a blast will reach.
func zone_mark(spot: Vector2, r: float, col: Color, al: float) -> void:
	v.draw_colored_polygon(ellipse_pts(spot, r, ELLIPSE_POINTS), Color(col, ZONE_FILL * al))
	floor_ring(spot, r, Color(col, ZONE_RING * al), 3.0)


## The spot a melee or area Skill strikes: its prey (kept by `lock_prey` in start) else ahead of the caster.
func strike_spot(run: Dictionary, feet: Vector2) -> Vector2:
	if int(run.get("target", -1)) >= 0:
		return prey_feet(run)
	if int(hit(run).kind) == HitShape.Kind.NONE:
		return feet + screen_dir(int(run.facing)) * SP_AHEAD_PX
	# Nobody to strike: the middle of the hit, or a little ahead inside an area round the caster.
	if hit_round_caster(run):
		return ground(feet, hit_dir(run) * hit_radius(run) * HitShape.AREA_SPOT_SHARE)
	return hit_center(run)


## A small named emblem as a solid, centre `c`, about `size` px across, pointing along `dir` (screen), turned
## `turn` radians, in the run's [glow, core] colours. The Specials' vocabulary of shapes (Skill depth pass,
## 2026-11-13: every one is balls, cones, blades, boxes, lathes and tilted plates over its drop shadow, none a
## flat icon): flame, brand, ember, crownflame, sun, tongue, star, skull, wisp, hexagon, inkblot, scale, bomb, orb,
## ki, wolf, bear, lantern, axe, bone, rock, rubble, iceblock, shard, spray, spear, glob, cloud, crescent, bolt,
## palm, fist, foot, paw, leaf, lotus, eye, swirl, note, rings, net, moon, shield, blade, wing, bell, flag.
const EMB_BELL_R := 0.6
const EMB_BELL_H := 0.95
const EMB_BELL_PROFILE := [Vector2(1.0, 0.0), Vector2(0.94, 0.04), Vector2(0.72, 0.1), Vector2(0.58, 0.2), Vector2(0.52, 0.32),
	Vector2(0.5, 0.48), Vector2(0.5, 0.62), Vector2(0.48, 0.74), Vector2(0.44, 0.85), Vector2(0.38, 0.94), Vector2(0.32, 1.0)]
## Stones are pushed toward the run's colour and lightened so they read bright on the dark floor.
const ROCK_TINT := 0.3
const ROCK_LIFT := 0.3
const EMB_RAY_N := 8
const EMB_STAR_PTS := 12
func emblem(kind: StringName, c: Vector2, size: float, colors: Array, al: float, dir := Vector2.RIGHT,
		turn := 0.0, floor_shadow := true) -> void:
	if al <= 0.01 or size < 2.0:
		return
	size *= SP_DEBRIS_BOOST if kind in SP_DEBRIS_KINDS else SP_EMBLEM_BOOST
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	# The floor under it: an emblem hangs about a fighter's chest over the ground and drops a soft shadow there.
	if floor_shadow:
		drop_shadow(c + Vector2(0, EMBLEM_FLOOR), EMBLEM_FLOOR, size * EMBLEM_SHADOW_SIZE, al * EMBLEM_SHADOW)
	var st := style()
	var ink := Color(st.ink, al)
	var glow: Color = colors[0]
	var core: Color = colors[1]
	var s := 1.0 if dir.x >= 0.0 else -1.0
	var side := dir.orthogonal()
	var spin := Vector2.from_angle(turn)
	var tilt := plate_tilt(turn)
	match kind:
		&"flame":
			flame(c + Vector2(0, size * 0.55), size * 1.1, colors, al, int(c.x * 0.1))
		&"tongue":
			flame(c + Vector2(-size * 0.25, size * 0.5), size * 0.9, colors, al, int(c.x * 0.1))
			flame(c + Vector2(size * 0.3, size * 0.5), size * 0.7, colors, al, int(c.x * 0.1) + 5)
		&"brand":
			var h0 := c - dir * size * 0.7 + Vector2(0, size * 0.1)
			solid_blade(h0, c + dir * size * 0.1, size * 0.2, st.wood, al)
			flame(c + dir * size * 0.3 + Vector2(0, size * 0.35), size * 0.8, colors, al, int(c.x * 0.1))
		&"ember":
			solid_ball(c, size * 0.5, glow, al)
			solid_ball(c, size * 0.24, core, al, false)
			_orbiters(c, size * 0.75, size * 0.1, Color(core, 0.9), al, tick() * 0.2, 3)
		&"crownflame":
			flame(c + Vector2(0, size * 0.5), size, colors, al, int(c.x * 0.1))
			var cc := c + Vector2(0, -size * 0.05)
			solid_loop(cc, size * 0.55, size * 0.2, 0.0, 4.0, st.grace, al, RING_PART_FAR)
			for k in 7:
				var a := PI * (0.15 + 0.7 * k / 6.0)
				var bp := cc + Vector2(cos(a) * size * 0.55, sin(a) * size * 0.2)
				solid_cone(bp, size * 0.34, size * 0.14, st.grace, al)
			solid_loop(cc, size * 0.55, size * 0.2, 0.0, 4.0, st.grace, al, RING_PART_NEAR)
		&"sun":
			var rays := func(near: bool) -> void:
				for k in EMB_RAY_N:
					var a := tick() * 0.05 + TAU * k / EMB_RAY_N
					if (sin(a) >= 0.0) != near:
						continue
					var d := Vector2(cos(a), sin(a) * ArenaView.Y_SCALE)
					solid_blade(c + d * size * 0.52, c + d * size * 1.0, size * 0.16, core, al)
			rays.call(false)
			solid_ball(c, size * 0.5, glow, al)
			solid_ball(c, size * 0.24, core.lightened(0.2), al, false)
			rays.call(true)
		&"star":
			var pts := []
			for k in EMB_STAR_PTS:
				pts.append(Vector2.from_angle(TAU * k / EMB_STAR_PTS) * (0.7 if k % 2 == 0 else 0.3))
			plate(c, pts, size, glow, al, turn, tilt)
			solid_ball(c + Vector2(0, -size * 0.12), size * 0.2, core, al, false)
		&"skull":
			solid_ball(c, size * 0.72, Color(glow, 0.3), al, false)
			skull_solid(c + Vector2(0, -size * 0.08), size * 1.3, core, al)
		&"wisp":
			for k in range(3, 0, -1):
				var tail := c - dir * size * (0.5 + 0.4 * k) + side * sin(tick() * 0.3 + k) * size * 0.2
				solid_blade(tail, c - dir * size * 0.3, size * (0.4 - 0.08 * k), Color(glow, 0.85 - 0.18 * k), al)
			solid_ball(c, size * 0.42, core.lightened(0.3), al)
			solid_ball(c, size * 0.6, Color(glow, 0.3), al, false)
		&"hexagon":
			var hex := []
			for k in 6:
				hex.append(Vector2.from_angle(TAU * k / 6.0) * 0.65)
			plate(c, hex, size, glow.darkened(0.2), al, turn, tilt)
			var tri := []
			for k in 3:
				tri.append(Vector2.from_angle(TAU * k / 3.0) * 0.38)
			plate(c + Vector2(0, -size * 0.1), tri, size, core, al, turn, tilt)
		&"inkblot":
			var blot := glow.darkened(0.35)
			solid_ball(c, size * 0.5, blot, al)
			for k in 4:
				var ang := turn + TAU * k / 4.0 + 0.4
				solid_ball(c + Vector2.from_angle(ang) * size * 0.62, size * 0.17, blot, al)
		&"scale":
			plate(c, [Vector2(0.75, 0), Vector2(0, 0.45), Vector2(-0.6, 0), Vector2(0, -0.45)], size, glow, al,
				dir.angle() + turn * 0.3, tilt)
			solid_blade(c - dir * size * 0.3, c + dir * size * 0.4, size * 0.1, core, al)
		&"bomb":
			var iron: Color = st.iron.lightened(0.15)
			solid_ball(c, size * 0.52, iron, al)
			var fuse := c + Vector2(size * 0.25, -size * 0.62)
			solid_box(c + Vector2(size * 0.1, -size * 0.38), size * 0.22, size * 0.22, size * 0.14, iron.darkened(0.1), al)
			solid_blade(c + Vector2(size * 0.1, -size * 0.5), fuse, size * 0.1, st.wood, al)
			solid_ball(fuse + Vector2(0, -3), size * 0.15 * (0.8 + 0.4 * sin(tick() * 0.8)), core, al, false)
		&"orb":
			solid_ball(c, size * 0.55, glow, al)
			solid_ball(c, size * 0.26, core, al, false)
		&"ki":
			solid_ball(c, size * 0.8, Color(glow, 0.3), al, false)
			for k in 3:
				var o := side * (k - 1) * size * 0.3
				solid_blade(c - dir * size * 1.5 + o * 1.3, c - dir * size * 0.5 + o, size * 0.18, Color(core, 0.8), al)
			solid_ball(c, size * 0.52, glow, al)
			solid_ball(c, size * 0.28, core.lightened(0.3), al, false)
		&"wolf":
			beast_head(&"wolf", c, size * 0.55, s, 0.4, glow.lightened(0.15), core, al)
		&"bear":
			beast_head(&"bear", c, size * 0.55, s, 0.4, glow, core, al)
		&"lantern":
			# A lantern: a dark frame (base, four posts, cap, ring on top) round a glowing core in the Skill's colour.
			var frame: Color = st.iron.darkened(LANTERN_FRAME_DARK)
			var lc := c + Vector2(0, size * 0.3)
			var post_h := size * 0.72
			solid_ball(lc + Vector2(0, -post_h * 0.5), size * 0.62, Color(glow, 0.22), al, false)
			solid_box(lc, size * 0.62, size * 0.5, size * 0.14, frame, al)
			for px in [-0.12, 0.12]:
				solid_pillar(lc + Vector2(px * size, -size * 0.05), post_h, size * 0.07, frame, al)
			solid_ball(lc + Vector2(0, -post_h * 0.5), size * 0.3, glow, al)
			solid_ball(lc + Vector2(0, -post_h * 0.5), size * 0.15, core.lightened(0.35), al, false)
			for px in [-0.27, 0.27]:
				solid_pillar(lc + Vector2(px * size, 0.0), post_h, size * 0.08, frame, al)
			solid_cone(lc + Vector2(0, -post_h), size * 0.18, size * 0.72, frame, al)
			solid_loop(lc + Vector2(0, -post_h - size * 0.3), size * 0.16, size * 0.06, 0.0, 3.0, frame.lightened(0.15), al)
		&"axe":
			var h0 := c - spin * size * 0.7
			var h1 := c + spin * size * 0.7
			solid_blade(h0, h1, size * 0.24, st.wood, al)
			var n := spin.orthogonal()
			var head := PackedVector2Array([h1 - spin * size * 0.1, h1 + n * size * 0.5 + spin * size * 0.12,
				h1 + spin * size * 0.22, h1 - n * size * 0.5 + spin * size * 0.12])
			var hc := h1 + spin * size * 0.05
			var sq := PackedVector2Array()
			for p in head:
				sq.append(hc + Vector2(p.x - hc.x, (p.y - hc.y) * tilt))
			thick(sq, side_vec(size * 0.16), st.iron.lerp(Color.WHITE, 0.45), al, 2.5)
			solid_blade(hc + (n * size * 0.46) * Vector2(1, tilt), hc - (n * size * 0.46) * Vector2(1, tilt), size * 0.08, glow, al)
		&"bone":
			# A femur: a thick tapered shaft, a ball head with a neck at one end, two condyle lobes at the other, a shaded side.
			var e0 := c - spin * size * 0.95
			var e1 := c + spin * size * 0.95
			var nn := spin.orthogonal()
			var bone: Color = st.bone.lerp(Color.WHITE, 0.15)
			var shaft := PackedVector2Array([e0 + nn * size * 0.16, c + nn * size * 0.2, e1 + nn * size * 0.24,
				e1 - nn * size * 0.24, c - nn * size * 0.2, e0 - nn * size * 0.16])
			thick(shaft, side_vec(size * 0.2), bone, al, 2.5)
			solid_ball(e1 + nn * size * 0.16, size * 0.22, bone, al)
			solid_ball(e1 - nn * size * 0.16, size * 0.22, bone.darkened(0.06), al)
			solid_ball(e0 + nn * size * 0.12 + spin * size * 0.08, size * 0.26, bone.lightened(0.05), al)
			solid_blade(e0, e0 + nn * size * 0.2, size * 0.14, bone, al)
		&"spear":
			var t0 := c - spin * size * 0.9
			var t1 := c + spin * size * 0.9
			solid_blade(t0, t1, size * 0.12, st.bone, al)
			solid_blade(t1 - spin * size * 0.05, t1 + spin * size * 0.4, size * 0.3, st.bone.lightened(0.15), al)
			solid_ball(t0, size * 0.08, glow, al, false)
		&"rock":
			solid_rock(c, size * 0.55, int(c.x) + 7, st.stone_light.lerp(glow, ROCK_TINT).lightened(ROCK_LIFT), al)
		&"rubble":
			for k in 3:
				var off := Vector2.from_angle(turn + TAU * k / 3.0) * size * 0.45
				solid_rock(c + off * Vector2(1, 0.7), size * 0.3, k + 11, st.stone_light.lerp(glow, ROCK_TINT).lightened(ROCK_LIFT), al)
		&"iceblock":
			solid_rock(c, size * 0.6, int(c.x) + 3, glow.lightened(0.3), al)
		&"shard":
			solid_blade(c - spin * size * 0.5, c + spin * size * 0.85, size * 0.4, glow.lightened(0.25), al)
			solid_blade(c - spin * size * 0.2, c + spin * size * 0.6, size * 0.14, core, al)
		&"spray":
			for k in 3:
				emblem(&"shard", c + Vector2(0, (k - 1) * size * 0.5), size * 0.7, colors, al, dir, turn + (k - 1) * 0.3, false)
		&"glob":
			solid_ball(c, size * 0.55, glow, al)
			solid_ball(c + Vector2(-size * 0.2, -size * 0.2), size * 0.13, core, al * 0.8, false)
			solid_ball(c + Vector2(size * 0.1, size * 0.62), size * 0.12, glow, al)
		&"cloud":
			for k in 4:
				var off2 := Vector2(sin(tick() * 0.06 + k * 1.7), cos(tick() * 0.05 + k * 2.3)) * size * 0.3
				solid_ball(c + off2, size * (0.45 - 0.05 * k), Color(glow, 0.6), al)
			for k in 5:
				solid_ball(c + Vector2(sin(k * 2.1 + tick() * 0.1), -fposmod(tick() * 0.04 + k * 0.2, 1.0)) * size * 0.6,
					size * 0.08, Color(core, 0.9), al, false)
		&"crescent":
			var cr := lune(c, size * 0.9, dir, 0.32)
			thick(cr, side_vec(size * 0.14), glow, al, 3.0)
			solid_ball(c, size * 0.1, core, al, false)
		&"moon":
			thick(lune(c, size * 0.8, Vector2(s, 0), 0.3), side_vec(size * 0.14), core.lightened(0.2), al, 3.0)
		&"bolt":
			var zz := []
			for k in 5:
				zz.append(c + Vector2((k - 2) * size * 0.3, -size * 0.7 + k * size * 0.35 + (size * 0.25 if k % 2 == 0 else -size * 0.2)))
			for k in 4:
				solid_blade(zz[k], zz[k + 1], maxf(4.0, size * 0.2), core, al)
		&"palm":
			palm(c, size, dir, glow.lightened(0.2), al)
		&"fist":
			fist(c, size * 0.8, dir, glow.lightened(0.2), al)
		&"foot":
			foot_shape(c, size, dir, glow.lightened(0.2), al)
		&"paw":
			solid_ball(c + Vector2(0, size * 0.15), size * 0.34, glow, al)
			for k in 4:
				var tp := c + Vector2(-0.42 + 0.28 * k, -0.2 - 0.12 * (1.0 if k in [1, 2] else 0.0)) * size
				solid_ball(tp, size * 0.13, glow.lightened(0.08), al)
				solid_blade(tp + Vector2(0, -size * 0.1), tp + Vector2(0, -size * 0.3), size * 0.07, st.bone, al)
		&"leaf":
			plate(c, [Vector2(0.7, 0), Vector2(0, 0.3), Vector2(-0.6, 0), Vector2(0, -0.3)], size, glow, al,
				dir.angle() + turn * 0.3, tilt)
			solid_blade(c - dir * size * 0.5, c + dir * size * 0.5 + Vector2(0, -size * 0.06), size * 0.07, core, al)
		&"lotus":
			# Two rings of broad petals (the outer lying open, the inner upright and paler) round a glowing seed.
			wash(c, size * 0.9, Color(glow, 0.3 * al))
			var petals := func(near: bool) -> void:
				for ring in 2:
					var n := 8 if ring == 0 else 6
					for k in n:
						var a := TAU * (k + 0.5 * ring) / n
						if (sin(a) >= 0.0) != near:
							continue
						var d := Vector2(cos(a), sin(a) * ArenaView.Y_SCALE)
						var tone := glow.lerp(Color.WHITE, 0.3 + 0.25 * ring)
						var b0 := c + d * size * 0.1
						var t0 := c + d * size * (0.72 if ring == 0 else 0.3) + Vector2(0, -size * (0.2 if ring == 0 else 0.6))
						var pw := (t0 - b0).orthogonal().normalized() * size * (0.2 if ring == 0 else 0.14)
						var pm := b0.lerp(t0, 0.55)
						thick(PackedVector2Array([b0, pm + pw, t0, pm - pw]), side_vec(size * 0.07), tone, al, 2.5)
			petals.call(false)
			solid_ball(c + Vector2(0, -size * 0.1), size * 0.17, core, al, false)
			petals.call(true)
		&"eye":
			solid_ball(c, size * 0.5, st.bone, al)
			var ip := c + dir * size * 0.14 + Vector2(0, size * 0.02)
			solid_ball(ip, size * 0.26, glow, al)
			solid_ball(ip + dir * size * 0.03, size * 0.12, ink, al, false)
		&"swirl":
			for k in 3:
				solid_loop(c, size * (0.35 + 0.2 * k), size * (0.2 + 0.1 * k), turn + k * 1.1, 3.5, Color(glow, 0.95 - 0.15 * k), al)
		&"note":
			solid_ball(c + Vector2(-size * 0.15, size * 0.35), size * 0.25, core, al)
			solid_blade(c + Vector2(size * 0.08, size * 0.3), c + Vector2(size * 0.08, -size * 0.6), size * 0.1, core, al)
			solid_blade(c + Vector2(size * 0.08, -size * 0.6), c + Vector2(size * 0.45, -size * 0.35), size * 0.14, core, al)
		&"rings":
			for k in 3:
				var rr := size * (0.35 + 0.2 * k)
				solid_loop(c + dir * size * 0.3 * k, rr * (0.3 + 0.7 * absf(dir.y)), rr, 0.0, 3.5, Color(glow, 0.95 - 0.2 * k), al)
		&"net":
			var rad := size * 0.7
			solid_loop(c, rad, rad * 0.6, 0.0, 3.5, Color(glow, 0.9), al, RING_PART_FAR)
			for k in range(-1, 2):
				var q := c + Vector2(k * rad * 0.5, 0)
				var hh := rad * 0.6 * (1.0 - absf(k) * 0.4)
				band_line(q + Vector2(0, -hh), q + Vector2(0, hh), Color(core, al), 2.0, 1.5, 0.5)
				band_line(c + Vector2(-rad * 0.9, k * rad * 0.3), c + Vector2(rad * 0.9, k * rad * 0.3), Color(core, al), 2.0, 1.5, 0.5)
			solid_loop(c, rad, rad * 0.6, 0.0, 3.5, Color(glow, 0.9), al, RING_PART_NEAR)
		&"shield":
			# A kite shield angled toward the foe: a thick slab with a lit rim, a steel face and a boss.
			var shp := PackedVector2Array()
			for q in [Vector2(-0.45, -0.6), Vector2(0.45, -0.6), Vector2(0.45, 0.1), Vector2(0, 0.7), Vector2(-0.45, 0.1)]:
				shp.append(c + Vector2(q.x * 0.62 * s, q.y) * size)
			thick(shp, side_vec(size * 0.2), st.iron.lightened(0.25), al, 3.0)
			var inner := PackedVector2Array()
			for q in [Vector2(-0.34, -0.5), Vector2(0.34, -0.5), Vector2(0.34, 0.06), Vector2(0, 0.55), Vector2(-0.34, 0.06)]:
				inner.append(c + Vector2(q.x * 0.62 * s, q.y) * size)
			v.draw_colored_polygon(inner, Color(glow.darkened(0.15), al * 0.9))
			v.draw_polyline(inner + PackedVector2Array([inner[0]]), Color(lit_tone(glow), al), 2.0)
			solid_ball(c + Vector2(0, -size * 0.1), size * 0.17, core, al)
		&"blade":
			var b0 := c - spin * size * 0.8
			var b1 := c + spin * size * 0.8
			solid_blade(b0 + spin * size * 0.25, b1, size * 0.28, st.iron.lightened(0.3), al)
			solid_blade(b0, b0 + spin * size * 0.22, size * 0.14, st.wood, al)
			solid_blade(b0 + spin * size * 0.24 - spin.orthogonal() * size * 0.22, b0 + spin * size * 0.24 + spin.orthogonal() * size * 0.22, size * 0.1, glow, al)
		&"wing":
			var wp := PackedVector2Array([Vector2(0, 0), Vector2(0.5, -0.7), Vector2(1.0, -0.35), Vector2(0.8, 0.0),
				Vector2(0.55, 0.1), Vector2(0.3, 0.25)])
			var loc := PackedVector2Array()
			for p in wp:
				loc.append(Vector2(p.x * size * s * tilt, p.y * size))
			thick(PackedVector2Array(Array(loc).map(func(p: Vector2) -> Vector2: return c + p)), side_vec(size * 0.12), glow, al, 2.5)
			solid_blade(c, c + Vector2(s * size * 0.9 * tilt, -size * 0.3), size * 0.1, core, al)
		&"bell":
			var prof := []
			for q in EMB_BELL_PROFILE:
				prof.append(Vector2(q.x * size * EMB_BELL_R, q.y * size * EMB_BELL_H))
			var sw := sin(tick() * 0.2) * 0.25
			solid_ball(c + Vector2(sw * size * 0.5, size * 0.55), size * 0.1, st.iron, al)
			solid_lathe(c + Vector2(0, size * 0.55), prof, glow.lerp(st.grace, 0.5), al, Vector2(sw, 0.2), 0.12, true, true, [2, 6])
			solid_pillar(c + Vector2(0, -size * 0.35), size * 0.12, size * 0.06, st.iron, al)
		&"flag":
			solid_pillar(c + Vector2(0, size * 0.8), size * 1.6, size * 0.09, st.wood, al)
			var wave := sin(tick() * 0.2) * size * 0.08
			var fp := PackedVector2Array([Vector2(0, -size * 0.8), Vector2(size * 0.7, -size * 0.65 + wave),
				Vector2(size * 0.55, -size * 0.35), Vector2(size * 0.7, -size * 0.1 - wave), Vector2(0, -size * 0.1)])
			thick(PackedVector2Array(Array(fp).map(func(p: Vector2) -> Vector2: return c + Vector2(p.x * s, p.y))), side_vec(size * 0.1), glow, al, 2.5)
		_:
			solid_ball(c, size * 0.5, glow, al)


## `n` small balls circling `c` on a floor-parallel ellipse of radius `r` at angle `a0`: the far ones first.
func _orbiters(c: Vector2, r: float, br: float, col: Color, al: float, a0: float, n: int) -> void:
	for near in [false, true]:
		for k in n:
			var a := a0 + TAU * k / n
			if orbit_near(a) != near:
				continue
			solid_ball(c + Vector2(cos(a) * r, sin(a) * r * ArenaView.Y_SCALE), br * orbit_scale(a), orbit_tone(col, a), al, false)


## A burst of `kind` shards flying out of `foot` over a floor ring, age 0 to SP_IMPACT_TICKS: the Specials' hit.
## `part` &"ring" draws only the floor ring (call it under the fighters), &"pieces" only the flying shards (over them).
const BURST_SPLAT := 0.8
const BURST_SPLAT_ALPHA := 0.55
const BURST_RIM_W := 7.0
const BURST_RIM_H := 6.0
func burst(kind: StringName, foot: Vector2, age: int, colors: Array, size: float, al: float, part := &"ring",
		pieces := 5) -> void:
	if age < 0 or age > SP_IMPACT_TICKS:
		return
	var u := float(age) / SP_IMPACT_TICKS
	var fade := al * (1.0 - u * u)
	var e := ease_out(u)
	if part == &"ring":
		# A splat disc, a raised rim wave and the ring: the hit reads as a thing on the floor, not a line.
		var rr := size * (0.5 + 1.4 * e)
		var st := style()
		v._inked(ellipse_pts(foot, rr * BURST_SPLAT, 16), Color(Color(colors[0]).darkened(0.35), BURST_SPLAT_ALPHA * fade), 2.5)
		floor_wave(foot, rr, BURST_RIM_W * (1.0 - u * 0.5), BURST_RIM_H, Color(Color(colors[0]).lightened(0.1), 1.0), fade)
		floor_ring(foot, rr, Color(colors[0], fade), 4.0 * (1.0 - u) + 1.0)
		wash(foot, rr * 0.9, Color(colors[1], 0.35 * fade))
		return
	for k in count(pieces):
		var ang := TAU * (k + noise(k, 5) * 0.5) / pieces
		var at := foot + Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE) * size * 1.3 * e - Vector2(0, size * 0.8 * sin(PI * u))
		emblem(kind, at, size * 0.4 * (1.0 - u * 0.5), colors, fade, Vector2.from_angle(ang), ang + u * 4.0, false)


## The startup flourish of a Special: a ring closing on the floor at the feet (call under the body) and, in
## `gather_over`, the emblem swelling at the hand (call over the body). Short: it is over with the startup.
const SP_GATHER_RING := 40.0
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


## A tapered trail with volume behind a flying emblem: a dark underside, a lit body and a bright core line, three times
## as long as the head, with a soft shadow on the floor below.
const TRAIL_LEN := 3.2
const TRAIL_BALLS := 7
const TRAIL_R := 0.42
const TRAIL_RIBBON := 0.5
const TRAIL_GLOW := 1.5
## A flying emblem's tail: a stream of shrinking, fading lit balls at its height (a comet, with volume), a glowing
## ribbon lying on the floor under it and a wash of its colour; no flat wedge.
func trail(c: Vector2, dir: Vector2, size: float, colors: Array, al: float, back_max := -1.0) -> void:
	if size < 4.0 or al <= 0.01:
		return
	size *= SP_EMBLEM_BOOST
	var back := -dir.normalized()
	var span := size * TRAIL_LEN
	# The tail never reaches back past `back_max` (px; the run's launch point), so nothing is drawn where nothing hits.
	if back_max >= 0.0:
		span = minf(span, back_max)
	var glow: Color = colors[0]
	var core: Color = colors[1]
	# The ribbon on the floor: a thin tapered strip with a lit middle, under the stream.
	var floor_c := c + Vector2(0, EMBLEM_FLOOR)
	var side := back.orthogonal() * Vector2(1.0, ArenaView.Y_SCALE)
	var w := size * TRAIL_RIBBON * 0.5
	v.draw_colored_polygon(PackedVector2Array([floor_c - side * w, floor_c + back * span - side * w * 0.2,
		floor_c + back * span + side * w * 0.2, floor_c + side * w]), Color(glow, 0.45 * al))
	v.draw_colored_polygon(PackedVector2Array([floor_c - side * w * 0.4, floor_c + back * span * 0.8, floor_c + side * w * 0.4]),
		Color(core, 0.45 * al))
	wash(c + back * span * 0.35, size * TRAIL_GLOW * 0.5, Color(glow, 0.22 * al))
	for k in range(TRAIL_BALLS, 0, -1):
		var u := float(k) / TRAIL_BALLS
		var at := c + back * span * u
		solid_ball(at, size * TRAIL_R * (1.0 - 0.7 * u), glow.lerp(core, 0.5 * (1.0 - u)), al * (0.9 - 0.55 * u), false)


## The thing that struck, kept where it landed so the motif reads in the hit frames too: the emblem sits at the hit spot
## (lifted a little, a drop shadow under it), holds LINGER_HOLD ticks and fades by the end of the impact.
const LINGER_HOLD := 8
const LINGER_LIFT := 26.0
func linger(kind: StringName, hit: Dictionary, size: float, colors: Array, al: float, dir := Vector2.RIGHT, turn := 0.0) -> void:
	if hit.is_empty():
		return
	var age: int = hit.age
	var life := 1.0 - clampf(float(age - LINGER_HOLD) / float(SP_IMPACT_TICKS - LINGER_HOLD), 0.0, 1.0)
	if life <= 0.01:
		return
	var settle := ease_out(minf(float(age) / 4.0, 1.0))
	emblem(kind, hit.foot - Vector2(0, LINGER_LIFT * (1.0 - 0.5 * settle)), size * (1.3 - 0.2 * settle), colors, al * life, dir, turn)


## Faded echoes of a flying emblem behind it, along -dir, `n` of them `gap` px apart.
func echoes(kind: StringName, c: Vector2, dir: Vector2, size: float, colors: Array, al: float, turn: float, n := 3,
		gap := 14.0, back_max := -1.0) -> void:
	trail(c, dir, size, colors, al, back_max)
	for k in range(n, 0, -1):
		if back_max >= 0.0 and gap * k > back_max:
			continue
		var f := 1.0 - float(k) / (n + 1)
		emblem(kind, c - dir * gap * k, size * (0.55 + 0.3 * f), colors, al * 0.3 * f, dir, turn - 0.4 * k, false)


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
