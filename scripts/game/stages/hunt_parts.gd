class_name HuntStage
extends SkillStage
## The hunt group's shared stage parts (stage every Skill, 2026-11-12): the base of every Ranger and Assassin
## Super stage. It reads the Skill's variant (VARIANTS in group_hunt.gd: what sets two Supers of one stage
## apart, its emblem, missile, count or arrangement), keeps the caster and the prey in the run, finds the
## run's live projectiles (a Super whose volley or orbit outlives its action is drawn through them), and draws
## the hunt's motifs: arrows, javelins, axes, needles, hooks, chains, nets, an eye, a hooded silhouette, a
## snowflake and shafts standing in the floor. View only; everything follows sim ticks and the run's seed.

const GROUP_PATH := "res://scripts/game/stages/group_hunt.gd"
## Every size scales by the rung: a Special (3), a Super (4), a big Super (5).
const RUNG_SCALE := {3: 0.75, 4: 1.0, 5: 1.25}
## The prey is the nearest hostile fighter within this many px (those in front first).
const PREY_PX := 420
## Where a fighter's chest is over its feet (px), for pieces aimed at a body.
const CHEST_LIFT := 26.0

static var _variants := {}
static var _loaded := false


## Every hunt Skill id -> its variant (a Dictionary of the keys its stage reads), from group_hunt.gd.
static func variants() -> Dictionary:
	if not _loaded:
		_loaded = true
		var script: Script = load(GROUP_PATH)
		if script != null:
			_variants = script.get_script_constant_map().get("VARIANTS", {})
	return _variants


## The run's variant (keys its stage reads), {} for none.
func variant(run: Dictionary) -> Dictionary:
	return run.get("variant", {})


## The run's variant kind (e.g. &"eclipse"), or `fallback`.
func kind(run: Dictionary, fallback := &"") -> StringName:
	return StringName(variant(run).get("kind", fallback))


## Keeps the caster's index, the variant and the prey (with none, a spot `PREY_PX` / 2 ahead).
func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	run.caster = i
	run.variant = variants().get(StringName(run.chain[0]), {})
	run.target = prey(sim, i, f, PREY_PX)
	run.target_pos = sim.fighters[run.target].pos if run.target >= 0 \
		else f.pos + Vector2i(sim_dir(f.facing) * PREY_PX * 0.5 * CombatSim.UNITS_PER_PX)
	run.marks = {}


# --- Reading the run ---

## The size share of the run's rung.
func scale_of(run: Dictionary) -> float:
	return RUNG_SCALE.get(int(run.rung), 1.0)


## A facing's unit direction in sim space (before the camera squash).
static func sim_dir(facing: int) -> Vector2:
	return Vector2(Facing.VECTORS[facing]) / Facing.SCALE


## The screen point `px` (flat px) ahead of the run's origin along its facing.
func ahead(run: Dictionary, px: float) -> Vector2:
	return ground(to_screen(run.origin), sim_dir(int(run.facing)) * px)


## Which action of the chain is running: 0 the head, 1 its first follow-up ...
func part(run: Dictionary) -> int:
	var a: ActionData = run.action
	return maxi(0, (run.chain as Array).find(a.id)) if a != null else 0


## Ticks since the current action's active frames began (negative in its startup).
func since_active(run: Dictionary) -> int:
	var a: ActionData = run.action
	return int(run.at) - a.startup


## Ticks since the run ended, -1 while it runs.
func since_end(run: Dictionary) -> int:
	return v.sim.tick - int(run.ended) if ended(run) else -1


## The run's live projectiles (spawned by its caster from an action of its chain), oldest first.
func shots(run: Dictionary) -> Array:
	var out := []
	var who := int(run.get("caster", -1))
	for p in v.sim.projectiles:
		if p.owner == who and p.action != null and p.action.id in run.chain:
			out.append(p)
	return out


## A projectile's age in ticks.
static func age_of(p: ProjectileState) -> int:
	return p.action.projectile.lifetime - p.ticks_left


## The prey's feet on screen (live while the run is on, its last place after).
func prey_feet(run: Dictionary) -> Vector2:
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and not ended(run):
		run.target_pos = v.sim.fighters[t].pos
		return to_screen(v.sim.fighters[t].pos)
	return to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.target_pos)


## A fighter's chest over its feet.
static func chest(feet: Vector2) -> Vector2:
	return feet - Vector2(0, CHEST_LIFT)


# --- Flights (round 3: the sim's projectile lands within a few ticks, so the view flies its own missile) ---

## Ticks a view flight takes from the hand to the prey, and the ticks it hangs at the prey before it is gone.
const FLIGHT_TICKS := 16
const FLIGHT_HOLD := 3
## The longest a flight's trail draws (px) and how far its head starts ahead of the caster's feet.
const FLIGHT_TRAIL := 300.0
const FLIGHT_MUZZLE := 24.0


## The run's current flight: {u (0..1 travel), s (ticks since it landed, negative in the air), head (screen, the
## missile tip), dir (screen unit), lift (px over the floor), ground (the point under the head), since (ticks in
## the air)}, or {} before the active frames and once it is gone. The hand and the prey are kept when it is born.
func flight(run: Dictionary) -> Dictionary:
	var key := "fl%d" % part(run)
	if not run.has(key):
		if ended(run) or since_active(run) < 0:
			return {}
		var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
		run[key] = {"born": v.sim.tick - since_active(run), "from": to_screen(run.pos) + d * FLIGHT_MUZZLE}
	var fl: Dictionary = run[key]
	var since := v.sim.tick - int(fl.born)
	if since < 0 or since > FLIGHT_TICKS + FLIGHT_HOLD:
		return {}
	var to_g := prey_feet(run)
	var from_g: Vector2 = fl.from
	var u := clampf(float(since) / FLIGHT_TICKS, 0.0, 1.0)
	var g := from_g.lerp(to_g, u)
	var lift := lerpf(ArenaView.RIG.shoulder_height, CHEST_LIFT, u)
	var dir := to_g - from_g
	dir = dir.normalized() if dir.length() > 1.0 else Vector2.RIGHT
	return {"u": u, "s": since - FLIGHT_TICKS, "head": g - Vector2(0, lift), "dir": dir, "lift": lift, "ground": g,
		"since": since, "from": from_g}


## A volley the view owns (the sim's belts and fans are gone in a few ticks): `n` missiles, one every `every` ticks from the
## hand, each flying `fly` ticks to a floor point scattered `spread` px round the prey and then standing there `life`
## ticks. Returns [{u (0..1 travel), s (ticks since it landed, negative in the air), head (screen), dir, lift, from, land, j}].
func volley(run: Dictionary, n: int, every: int, fly: int, spread: float, life: int, side_gap := 0.0) -> Array:
	var key := "vb%d" % part(run)
	if not run.has(key):
		if ended(run) or since_active(run) < 0:
			return []
		var d0 := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
		run[key] = {"born": v.sim.tick - since_active(run), "from": to_screen(run.pos) + d0 * FLIGHT_MUZZLE}
	var rec: Dictionary = run[key]
	var out := []
	var prey := prey_feet(run)
	var hand: Vector2 = rec.from
	for j in count(n):
		var age: int = v.sim.tick - int(rec.born) - j * every
		if age < 0 or age > fly + life:
			continue
		var land := prey + ground(Vector2.ZERO, Vector2((noise(j, int(run.seed)) - 0.5) * 0.6, noise(j, int(run.seed) + 3) - 0.5) * spread * 2.0)
		var from := hand + ground(Vector2.ZERO, sim_dir(int(run.facing)).orthogonal() * (float(j) - n * 0.5) * side_gap)
		var u := clampf(float(age) / fly, 0.0, 1.0)
		var g := from.lerp(land, u)
		var lift := lerpf(ArenaView.RIG.shoulder_height, 0.0, u * u)
		var dir := (land - from).normalized() if land.distance_to(from) > 1.0 else Vector2.RIGHT
		out.append({"u": u, "s": age - fly, "head": g - Vector2(0, lift), "dir": dir, "lift": lift, "from": from, "land": land, "j": j,
			"fade": clampf(1.0 - float(age - fly - life + 20) / 20.0, 0.0, 1.0)})
	return out


## The tick the view's missile lands (not before the sim's hit), -1 with no hit.
func land_tick(run: Dictionary) -> int:
	if int(run.hit_tick) < 0:
		return -1
	flight(run)
	var key := "fl%d" % part(run)
	if run.has(key):
		return maxi(int(run.hit_tick), int((run[key] as Dictionary).born) + FLIGHT_TICKS)
	return int(run.hit_tick)


# --- Motifs (Skill depth pass D2, 2026-11-13: solids, shadows and tilted planes, no flat icons) ---

## Pixels a shaft's shaded underside hangs below its body, and the lit line's rise.
## A needle's thickness as a share of its length.
const NEEDLE_W := 0.07
const SHAFT_SAG := 2.0
const SHAFT_LIT_ALPHA := 0.7
const SHAFT_SHADOW_ALPHA := 0.32
## A spinning axe's plane is tilted toward the floor: its sideways reach is this share of its length.
const AXE_TILT := 0.62
const AXE_DEPTH := 4.0
## A chakram disc: the ratio of its height to its width at its flattest and its roundest, and its hole's share.
const CHAKRAM_FLAT := 0.34
const CHAKRAM_ROUND := 0.78
const CHAKRAM_HOLE := 0.52
const CHAKRAM_RIM := 0.22
## A heart: its lobes' share of its radius and the depth of its point.
const HEART_LOBE := 0.56
const HEART_POINT := 1.25
const HEART_DEPTH := 0.3
## An eye: the eyeball's share of the radius, the iris and pupil shares of the eyeball.
const EYE_BALL := 0.62
const EYE_IRIS := 0.56
const EYE_PUPIL := 0.42
const EYE_LID_STEPS := 8
## A net on the floor: its footprint's alpha, its corner weights, the rope's lit line alpha.
const NET_FOOT_ALPHA := 0.22
const NET_WEIGHT := 11.0
const NET_ROPE_W := 5.0
const NET_SHADE_DROP := 2.5
## A cloaked figure: widths and heights as shares of its height.
const CLOAK_PROFILE := [[0.3, 0.0], [0.27, 0.3], [0.2, 0.6], [0.15, 0.76]]
const CLOAK_HOOD := 0.16
const CLOAK_HOOD_AT := 0.86
## Crescent planes: the least share of their width they show, and their edge thickness (px).
const MOON_MIN_SPAN := 0.4
const MOON_DEPTH := 3.0


## A shaft's shadow on the floor: the line from `a` to `b` (in the air, `lift` px up) laid on the ground along the light.
func shaft_shadow(a: Vector2, b: Vector2, lift: float, width: float, al: float) -> void:
	if lift <= 0.5 or al <= 0.01:
		return
	var off := Vector2(0, lift) + style().shadow_dir * lift * DROP_SLIDE
	v.draw_line(a + off, b + off, Color(style().ink, SHAFT_SHADOW_ALPHA * al * style().shadow_alpha), maxf(2.0, width * 1.4))


## A shaft drawn as a round rod: a shaded underside, the body, a lit line on top (inked).
func rod(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var sag := Vector2(0, SHAFT_SAG)
	v.draw_line(a + sag, b + sag, shade_tone(color), width)
	band_line(a, b, color, width, 3.0, 0.8)
	v.draw_line(a - sag * 0.5, b - sag * 0.5, Color(lit_tone(color), SHAFT_LIT_ALPHA * color.a), maxf(1.0, width * 0.3))


## An arrow: a rod shaft, a steel head at `tip` pointing along `dir`, fletching in the Skill's glow (a lit vane and a
## shaded one). `lift` is how many px it flies over the floor: its shadow lies on the ground.
func arrow(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float, width := 3.0, lift := 0.0) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	var tail := tip - dir * length
	shaft_shadow(tip, tail, lift, width, al)
	rod(tip - dir * length * 0.12, tail, Color(style().bone, al), width * 1.2)
	var head := length * 0.2
	solid_blade(tip - dir * head, tip, head * 1.1, Color(style().arrowhead, al))
	var lit_side := 1.0 if light_dir().dot(side) >= 0.0 else -1.0
	for s in [-1.0, 1.0]:
		var vane := PackedVector2Array([tail + dir * length * 0.22, tail + side * float(s) * length * 0.13 - dir * 2.0,
			tail + dir * length * 0.04])
		var tone := Color(colors[0], al)
		inked_thick(vane, lit_tone(tone) if float(s) == lit_side else shade_tone(tone), 1.5)


## A javelin: a long wooden rod, a leaf head and a coloured wrap round its grip.
func javelin(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var tail := tip - dir * length
	shaft_shadow(tip, tail, lift, 5.0, al)
	rod(tip - dir * length * 0.15, tail, Color(style().wood_light, al), maxf(3.0, length * 0.05))
	var head := length * 0.22
	solid_blade(tip - dir * head, tip, head * 0.5, Color(style().arrowhead, al))
	var wrap := tip - dir * length * 0.55
	rod(wrap - dir * length * 0.06, wrap + dir * length * 0.06, Color(colors[0], al), maxf(5.0, length * 0.08))


## A throwing axe turning round `c` in a plane tilted to the floor (its head swings round an ellipse, so its face and
## its edge alternate): a rod haft and a thick bearded head in steel, its edge in the glow; `lift` px over the floor.
func axe(c: Vector2, r: float, spin: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01:
		return
	var d := Vector2(cos(spin), sin(spin) * AXE_TILT)
	var side := Vector2(-sin(spin), cos(spin) * AXE_TILT)
	if lift > 0.5:
		drop_shadow(c + Vector2(0, lift), lift, r * 0.9, al)
	rod(c - d * r, c + d * r * 0.8, Color(style().wood_light, al), maxf(3.0, r * 0.16))
	var top := c + d * r * 0.75
	var blade := PackedVector2Array([top - d * r * 0.05, top + side * r * 0.7 + d * r * 0.25, top + side * r * 0.85 - d * r * 0.2,
		top - d * r * 0.45])
	thick(blade, side_vec(maxf(AXE_DEPTH, r * 0.22)), Color(style().arrowhead, al), 1.0, 2.5)
	v.draw_line(top + side * r * 0.7 + d * r * 0.25, top + side * r * 0.85 - d * r * 0.2, Color(colors[0], al), 3.0)


## A chakram: a steel disc with an edge, a hole and a glowing rim, tilted by `spin` (its face and its thin edge
## alternate); `lift` px over the floor with its shadow below.
func chakram(c: Vector2, r: float, spin: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01:
		return
	if lift > 0.5:
		drop_shadow(c + Vector2(0, lift), lift, r, al)
	var ratio := lerpf(CHAKRAM_FLAT, CHAKRAM_ROUND, 0.5 + 0.5 * sin(spin))
	var tilt := acos(clampf(ratio, 0.0, 1.0))
	solid_disc(c, r, tilt, Color(style().arrowhead, al))
	var ry := r * ratio
	var hole := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in 14:
		var ang := TAU * k / 14.0
		hole.append(c + Vector2(cos(ang) * r * CHAKRAM_HOLE, sin(ang) * ry * CHAKRAM_HOLE))
	v.draw_colored_polygon(hole, Color(style().ink, 0.92 * al))
	for k in 15:
		var ang := PI * k / 14.0
		rim.append(c + Vector2(cos(ang) * r * CHAKRAM_HOLE, sin(ang) * ry * CHAKRAM_HOLE))
	v.draw_polyline(rim, Color(colors[0], al), maxf(2.0, r * CHAKRAM_RIM * 0.5))
	var edge := PackedVector2Array()
	for k in 15:
		var ang := PI * (0.05 + 0.9 * k / 14.0)
		edge.append(c + Vector2(cos(ang) * r * 0.97, sin(ang) * ry * 0.97))
	v.draw_polyline(edge, Color(colors[1], 0.9 * al), 2.0)


## A crescent as a solid plane standing upright and running along `dir` (its bulge leads, its horns point up and down):
## the plane foreshortens with the facing (never thinner than MOON_MIN_SPAN of its width) and has a thick edge, a
## shadow on the floor under it and `height` px of air.
func moon_plane(c: Vector2, dir: Vector2, r: float, body: float, fill: Color, al: float, height := 0.0) -> void:
	if al <= 0.01 or fill.a <= 0.01:
		return
	var axis := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	if absf(axis.x) < MOON_MIN_SPAN:
		axis = Vector2(MOON_MIN_SPAN * (1.0 if axis.x >= 0.0 else -1.0), axis.y).normalized()
	var local := lune(Vector2.ZERO, r, Vector2.RIGHT, body, 1.0)
	var pts := PackedVector2Array()
	for p in local:
		pts.append(c + axis * p.x + Vector2(0, p.y))
	drop_shadow(c + Vector2(0, height), height, r * 0.9, al)
	thick(pts, side_vec(maxf(MOON_DEPTH, r * 0.12)), Color(fill, fill.a * al), 1.0, 2.5)


## A crescent lying tilted toward the floor (`squash` its height share): a thick raised blade.
func moon_flat(c: Vector2, dir: Vector2, r: float, body: float, fill: Color, al: float, squash := ArenaView.Y_SCALE) -> void:
	if al <= 0.01 or fill.a <= 0.01:
		return
	thick(lune(c, r, dir, body, squash), side_vec(maxf(MOON_DEPTH, r * 0.1)), Color(fill, fill.a * al), 1.0, 2.5)


## A heart as a faceted low-poly object, spun about its vertical axis by `spin` (it narrows and widens), `lift` px over
## the floor with a shadow under it, pierced by an arrow (a shaft with its head out one side and fletching the other).
const HEART_OUTLINE := [Vector2(0.0, -0.5), Vector2(-0.5, -0.95), Vector2(-1.0, -0.45), Vector2(-0.8, 0.3), Vector2(0.0, 1.15),
	Vector2(0.8, 0.3), Vector2(1.0, -0.45), Vector2(0.5, -0.95)]
const HEART_PIERCE_FROM := Vector2(-1.35, -0.55)
const HEART_PIERCE_TO := Vector2(1.45, 0.65)
func heart(c: Vector2, r: float, spin: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01:
		return
	var wide := 0.55 + 0.45 * absf(cos(spin))
	if lift > 0.5:
		drop_shadow(c + Vector2(0, lift), lift, r, al)
	var col := Color(colors[0], al)
	var at := func(p: Vector2) -> Vector2:
		return c + Vector2(p.x * wide, p.y) * r
	var outline := PackedVector2Array()
	for p: Vector2 in HEART_OUTLINE:
		outline.append(at.call(p))
	thick(outline, side_vec(r * HEART_DEPTH), col, 1.0, 2.5)
	# Facets: the lit left half, the shaded right half, a bright upper ridge.
	var l: Array = [Vector2(0.0, -0.5), Vector2(-0.5, -0.95), Vector2(-1.0, -0.45), Vector2(-0.8, 0.3), Vector2(0.0, 1.15), Vector2(0.0, 0.1)]
	var rr: Array = [Vector2(0.0, -0.5), Vector2(0.5, -0.95), Vector2(1.0, -0.45), Vector2(0.8, 0.3), Vector2(0.0, 1.15), Vector2(0.0, 0.1)]
	var ridge: Array = [Vector2(-0.5, -0.95), Vector2(-0.95, -0.45), Vector2(-0.4, -0.2), Vector2(0.0, -0.5)]
	for pair in [[l, lit_tone(col), 0.7], [rr, shade_tone(col), 0.8], [ridge, lit_tone(lit_tone(col)), 0.8]]:
		var pts := PackedVector2Array()
		for p: Vector2 in pair[0]:
			pts.append(at.call(p))
		v.draw_colored_polygon(pts, Color(pair[1], pair[2] * al))
	var from: Vector2 = at.call(HEART_PIERCE_FROM)
	var to: Vector2 = at.call(HEART_PIERCE_TO)
	var dir := (to - from).normalized()
	solid_blade(from, to, r * 0.2, Color(style().bone, al), al)
	solid_blade(to - dir * r * 0.2, to + dir * r * 0.35, r * 0.4, Color(colors[1], al), al)
	for k in 2:
		var fl := from + dir * r * 0.25 * k
		solid_blade(fl, fl + dir.orthogonal() * r * 0.5 - dir * r * 0.2, r * 0.18, Color(colors[1], al), al)
		solid_blade(fl, fl - dir.orthogonal() * r * 0.5 - dir * r * 0.2, r * 0.18, Color(colors[1], al), al)


## An eye as an object: a round eyeball in bone with an iris and a pupil on its front, two lids closing over it as
## `open` (0..1) falls; `r` is the old almond's half width, `height` px over the floor (a shadow below).
func eye(c: Vector2, r: float, open: float, colors: Array, al: float, height := 0.0) -> void:
	if al <= 0.01:
		return
	var rb := r * EYE_BALL
	if height > 0.5:
		drop_shadow(c + Vector2(0, height), height, rb * 1.3, al)
	solid_ball(c, rb, Color(style().bone, al))
	var open_k := clampf(open, 0.05, 1.0)
	if open_k > 0.2:
		var iris := rb * EYE_IRIS
		var at := c + Vector2(0, rb * 0.2)
		solid_ball(at, iris, Color(colors[0], al), 1.0, false)
		solid_ball(at + Vector2(0, iris * 0.1), iris * EYE_PUPIL, Color(style().ink, al), 1.0, false)
	var cover := rb * (1.0 - open_k) * 1.1
	for top in [true, false]:
		var line_y := c.y + (-rb + cover if top else rb - cover)
		var pts := PackedVector2Array()
		for k in EYE_LID_STEPS + 1:
			var ang := PI * k / EYE_LID_STEPS
			pts.append(c + Vector2(cos(ang) * rb, (-sin(ang) if top else sin(ang)) * rb))
		if cover > 1.5:
			var lid := PackedVector2Array()
			for p in pts:
				var py := p.y
				lid.append(Vector2(p.x, minf(py, line_y) if top else maxf(py, line_y)))
			inked_thick(lid, shade_tone(Color(colors[1], al)), 2.0)


## A needle: a thin steel rod with a drop of the glow at its point; `lift` px over the floor.
func needle(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var w := maxf(2.0, length * NEEDLE_W)
	shaft_shadow(tip, tip - dir * length, lift, w, al)
	rod(tip, tip - dir * length, Color(style().arrowhead, al), w)
	solid_ball(tip, maxf(2.5, length * 0.09), Color(colors[0], al), 1.0, false)


## A hook: a rod shank and a curl with a barb, turned by `turn`.
func hook(c: Vector2, r: float, turn: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var pts := PackedVector2Array()
	pts.append(c + Vector2(0, -r).rotated(turn))
	pts.append(c + Vector2(0, r * 0.35).rotated(turn))
	for k in 7:
		var ang := PI * k / 6.0
		pts.append(c + (Vector2(r * 0.4, r * 0.35) + Vector2(-cos(ang), sin(ang)) * r * 0.4).rotated(turn))
	var steel := Color(style().arrowhead, al)
	var sag := Vector2(0, SHAFT_SAG)
	v.draw_polyline(_shift(pts, sag), shade_tone(steel), maxf(2.5, r * 0.14))
	band_polyline(pts, steel, maxf(2.5, r * 0.14), 3.0, 0.85)
	v.draw_polyline(_shift(pts, -sag * 0.5), Color(lit_tone(steel), SHAFT_LIT_ALPHA * al), 1.2)
	var barb_at := pts[pts.size() - 1]
	var barb := PackedVector2Array([barb_at, barb_at + Vector2(r * 0.1, -r * 0.4).rotated(turn),
		barb_at + Vector2(-r * 0.12, -r * 0.1).rotated(turn)])
	solid_blade(barb[0], barb[1], r * 0.18, Color(colors[0], al))


static func _shift(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


## A chain from a to b: links `link` px long, every other one seen edge on; `phase` (0..1) slides them; `lift` px
## over the floor (its shadow lies on the ground).
func chain(a: Vector2, b: Vector2, link: float, colors: Array, al: float, phase := 0.0, metal := Color.TRANSPARENT,
		lift := 0.0) -> void:
	if al <= 0.01:
		return
	var span := b - a
	var n := int(span.length() / link)
	if n < 1:
		return
	var dir := span.normalized()
	var side := dir.orthogonal()
	var steel: Color = style().arrowhead if metal.a <= 0.0 else metal
	shaft_shadow(a, b, lift, link * 0.35, al)
	v.draw_line(a, b, Color(style().ink, 0.7 * al), link * 0.35)
	for k in n:
		var c := a + dir * link * (k + 0.5 + fposmod(phase, 1.0) - 0.5)
		if k % 2 == 0:
			var pts := PackedVector2Array()
			for m in 8:
				var ang := TAU * m / 8.0
				pts.append(c + dir * cos(ang) * link * 0.55 + side * sin(ang) * link * 0.3)
			inked_thick(pts, Color(steel, al), 2.0)
			solid_ball(c, link * 0.14, Color(style().ink, al), 1.0, false)
		else:
			rod(c - dir * link * 0.45, c + dir * link * 0.45, Color(colors[0], al), link * 0.22)


## A net lying on the floor round `c`: `r` across, `cells` squares a side. A dark footprint, rope with a shaded
## underside and a lit top, a thick border cord, and a weight (a stone) at each corner. `lift` raises its middle
## (a net still falling sags and has a shadow on the floor), `turn` turns it.
func net(c: Vector2, r: float, cells: int, colors: Array, al: float, lift := 0.0, turn := 0.0) -> void:
	if al <= 0.01:
		return
	var rope := Color(style().wood_light.lerp(style().bone, 0.35), al)
	var pt := func(x: float, y: float) -> Vector2:
		var flat := Vector2(x, y).rotated(turn) * r
		var sag := lift * (1.0 - clampf(Vector2(x, y).length(), 0.0, 1.0))
		return ground(c, flat) - Vector2(0, sag)
	var border := PackedVector2Array()
	for k in 4:
		border.append(pt.call(-1.0 if k % 3 == 0 else 1.0, -1.0 if k < 2 else 1.0))
	if lift > 1.0:
		var ground_b := PackedVector2Array()
		for p in border:
			ground_b.append(p + Vector2(0, lift * 0.5) + style().shadow_dir * lift * DROP_SLIDE)
		v.draw_colored_polygon(ground_b, Color(style().ink, NET_FOOT_ALPHA * al))
	v.draw_colored_polygon(border, Color(style().ink, NET_FOOT_ALPHA * al))
	var drop := Vector2(0, NET_SHADE_DROP)
	for k in cells + 1:
		var u := -1.0 + 2.0 * k / cells
		var row := PackedVector2Array()
		var col := PackedVector2Array()
		for m in cells + 1:
			var w := -1.0 + 2.0 * m / cells
			row.append(pt.call(w, u))
			col.append(pt.call(u, w))
		v.draw_polyline(_shift(row, drop), shade_tone(rope), NET_ROPE_W)
		v.draw_polyline(_shift(col, drop), shade_tone(rope), NET_ROPE_W)
		band_polyline(row, rope, NET_ROPE_W, 2.5, 0.8)
		band_polyline(col, rope, NET_ROPE_W, 2.5, 0.8)
		v.draw_polyline(row, Color(lit_tone(rope), SHAFT_LIT_ALPHA * al), 1.0)
	var loop := border.duplicate()
	loop.append(border[0])
	band_polyline(loop, rope, NET_ROPE_W * 1.6, 3.0, 0.85)
	for k in 4:
		solid_rock(border[k] - Vector2(0, 2.0), NET_WEIGHT, k + int(r), Color(colors[0], al))


## A hooded silhouette standing at `feet`, `h` tall, leaning toward `lean` (screen x share): the hunter's shadow
## self as a body of revolution (a cloak), a round hood, a glowing slit, and a cast shadow along the light.
func silhouette(feet: Vector2, h: float, fill: Color, rim: Color, lean := 0.0) -> void:
	if fill.a <= 0.01:
		return
	cast(feet, h * 0.2, h, fill.a)
	var profile := []
	for p in CLOAK_PROFILE:
		profile.append(Vector2(p[0] * h, p[1] * h))
	var lean_v := Vector2(lean * 0.3, 0.0)
	solid_lathe(feet, profile, fill, 1.0, lean_v, 0.0, false, false)
	var top := feet + Vector2(lean * h * 0.3 * CLOAK_HOOD_AT, -h * CLOAK_HOOD_AT)
	solid_ball(top, h * CLOAK_HOOD, fill)
	v.draw_line(top + Vector2(-h * 0.06, h * 0.03), top + Vector2(h * 0.06, h * 0.03), rim, maxf(2.0, h * 0.05))


## A fighter-shaped afterimage standing at `feet`, `h` tall: two legs, a torso with shoulders, an arm out toward `lean`
## (-1..1, the way it runs), a round head, a lit rim down the lit side and a cast shadow. `fill` is its body tone
## (fading with its alpha), `rim` the glow; `stride` (-1..1) opens the legs.
const FIG_SHOULDER := 0.21
const FIG_WAIST := 0.11
const FIG_HIP_AT := 0.5
const FIG_SHOULDER_AT := 0.76
const FIG_HEAD_R := 0.12
const FIG_HEAD_AT := 0.87
const FIG_GLOW := 0.045
func figure(feet: Vector2, h: float, fill: Color, rim: Color, lean := 0.0, stride := 0.0) -> void:
	if fill.a <= 0.01:
		return
	cast(feet, h * 0.2, h, fill.a)
	var lx := lean * h * 0.22
	var at := func(x: float, y: float) -> Vector2:
		return feet + Vector2(x * h + lx * y, -y * h)
	var glow := Color(rim, rim.a * 0.45)
	var legs := []
	for sg in [-1.0, 1.0]:
		var foot_x: float = float(sg) * (0.09 + 0.09 * stride * float(sg))
		legs.append(PackedVector2Array([at.call(float(sg) * 0.0, FIG_HIP_AT), at.call(float(sg) * 0.13, FIG_HIP_AT), at.call(foot_x + 0.06, 0.0),
			at.call(foot_x - 0.06, 0.0)]))
	var torso := PackedVector2Array([at.call(-FIG_SHOULDER, FIG_SHOULDER_AT), at.call(-FIG_SHOULDER * 0.7, FIG_SHOULDER_AT + 0.05),
		at.call(FIG_SHOULDER * 0.7, FIG_SHOULDER_AT + 0.05), at.call(FIG_SHOULDER, FIG_SHOULDER_AT), at.call(FIG_WAIST, FIG_HIP_AT - 0.02),
		at.call(-FIG_WAIST, FIG_HIP_AT - 0.02)])
	var arm := PackedVector2Array([at.call(FIG_SHOULDER, FIG_SHOULDER_AT), at.call(FIG_SHOULDER + 0.24, FIG_SHOULDER_AT - 0.08 + 0.1 * lean),
		at.call(FIG_SHOULDER + 0.22, FIG_SHOULDER_AT - 0.17), at.call(FIG_SHOULDER - 0.03, FIG_SHOULDER_AT - 0.17)])
	# A glow halo round the whole figure (the same shapes, fatter, in the rim colour), then the dark body.
	for shape in [legs[0], legs[1], torso, arm]:
		v.draw_polyline(shape + PackedVector2Array([shape[0]]), glow, h * FIG_GLOW * 2.0)
	var hc: Vector2 = at.call(0.0, FIG_HEAD_AT)
	solid_ball(hc, h * (FIG_HEAD_R + FIG_GLOW), glow, 1.0, false)
	var body := fill
	inked(legs[0], shade_tone(body), 2.0)
	inked(legs[1], shade_tone(body), 2.0)
	inked(arm, shade_tone(body), 2.0)
	inked(torso, body, 2.5)
	solid_ball(hc, h * FIG_HEAD_R, body)
	v.draw_line(at.call(-FIG_SHOULDER, FIG_SHOULDER_AT), at.call(-FIG_WAIST, FIG_HIP_AT - 0.02), Color(rim, rim.a), maxf(2.5, h * 0.035))
	v.draw_line(at.call(-FIG_SHOULDER, FIG_SHOULDER_AT), at.call(-FIG_SHOULDER * 0.7, FIG_SHOULDER_AT + 0.05), Color(rim, rim.a), maxf(2.5, h * 0.035))
	v.draw_line(hc + Vector2(-h * FIG_HEAD_R * 0.95, h * 0.01), hc + Vector2(-h * FIG_HEAD_R * 0.55, -h * FIG_HEAD_R * 0.85), Color(rim, rim.a), maxf(2.5, h * 0.035))


## A six-armed snowflake of radius r lying on the floor (`squash`), each arm a raised crystal rod with two pairs of
## barbs and a shaded underside.
func snowflake(c: Vector2, r: float, turn: float, colors: Array, al: float, squash := 1.0, width := 4.0) -> void:
	if al <= 0.01:
		return
	var drop := Vector2(0, maxf(2.0, width * 0.6))
	for pass_i in 2:
		var at := c + (drop if pass_i == 0 else Vector2.ZERO)
		for k in 6:
			var d := Vector2.from_angle(turn + TAU * k / 6.0)
			var sq := func(p: Vector2) -> Vector2: return at + Vector2(p.x, p.y * squash)
			var tip: Vector2 = sq.call(d * r)
			if pass_i == 0:
				v.draw_line(at, tip, shade_tone(Color(colors[1], al)), width)
			else:
				band_line(at, tip, Color(colors[1], al), width, 3.0, 0.8)
				v.draw_line(at, tip, Color(lit_tone(Color(colors[1], al)), 0.7 * al), maxf(1.0, width * 0.3))
			for b in [0.45, 0.72]:
				var base: Vector2 = sq.call(d * r * b)
				for s in [-1.0, 1.0]:
					var barb: Vector2 = sq.call(d * r * b + d.rotated(float(s) * 0.9) * r * 0.22)
					if pass_i == 0:
						v.draw_line(base, barb, shade_tone(Color(colors[0], al)), width * 0.7)
					else:
						band_line(base, barb, Color(colors[0], al), width * 0.7, 2.5, 0.8)
	inked_thick(_disc(c, r * 0.12, 6, squash), Color(colors[0], al), 2.0)


## A shaft standing in the floor at `at`, leaning by `lean` (radians from upright): the back of an arrow, a
## javelin or a needle after a volley, in a small crater with a cast shadow.
func stuck(at: Vector2, lean: float, length: float, colors: Array, al: float, kind_of := &"arrow") -> void:
	if al <= 0.01:
		return
	var up := Vector2(0, -1).rotated(lean)
	var tail := at + up * length
	cast(at, maxf(2.0, length * 0.04), length * 0.7, al)
	floor_pit(at, length * 0.1, length * 0.1 * ArenaView.Y_SCALE, 2.0, Color(style().ink, 1.0), al)
	match kind_of:
		&"javelin":
			rod(at, tail, Color(style().wood_light, al), maxf(3.0, length * 0.07))
			rod(at + up * length * 0.45, at + up * length * 0.6, Color(colors[0], al), maxf(5.0, length * 0.1))
		&"needle":
			rod(at, tail, Color(style().arrowhead, al), 2.0)
		_:
			rod(at, tail, Color(style().bone, al), 2.5)
			var side := up.orthogonal()
			var lit_side := 1.0 if light_dir().dot(side) >= 0.0 else -1.0
			for s in [-1.0, 1.0]:
				var tone := Color(colors[0], al)
				inked_thick(PackedVector2Array([tail - up * length * 0.28, tail + side * float(s) * length * 0.16,
					tail - up * length * 0.02]), lit_tone(tone) if float(s) == lit_side else shade_tone(tone), 1.5)


## A falling streak: a tapered tail of the glow from `head` back along `-dir`.
func streak(head: Vector2, dir: Vector2, length: float, width: float, color: Color) -> void:
	if color.a <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	v.draw_colored_polygon(PackedVector2Array([head + side * width * 0.5, head - dir * length, head - side * width * 0.5]), color)


## A floor point of an irregular scatter round `c`: piece k of a run's seed, out to `r`.
func scatter(c: Vector2, r: float, run: Dictionary, k: int, inner := 0.15) -> Vector2:
	var ang := TAU * noise(int(run.seed) + k, 7)
	var dist := r * (inner + (1.0 - inner) * sqrt(noise(k, int(run.seed) + 11)))
	return ground(c, Vector2.from_angle(ang) * dist)


## The squashed ink shadow on the floor under something in the air (or at the foot of something standing):
## an ellipse `r` across at `floor_pt`, darker as `near` (0..1) grows (a falling thing's shadow tightens).
func shadow(floor_pt: Vector2, r: float, al: float, near := 1.0) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	v.draw_colored_polygon(floor_disc(floor_pt, r * (1.3 - 0.3 * near), 14), Color(style().ink, (0.18 + 0.27 * near) * al))


## A disc's outline (n points), squashed by `squash`.
static func _disc(c: Vector2, r: float, n: int, squash := 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var ang := TAU * k / n
		pts.append(c + Vector2(cos(ang) * r, sin(ang) * r * squash))
	return pts


## A floor disc (squashed by the camera) outline of radius r round c.
static func floor_disc(c: Vector2, r: float, n := 24) -> PackedVector2Array:
	return _disc(c, r, n, ArenaView.Y_SCALE)


## A low-poly wolf at `c` (its body's centre), `s` px long, facing `dir_x` (1 right, -1 left): a body wedge, a neck and a
## head wedge with a lit brow plane, two ear cones, a tail wedge and four legs mid stride (`stride` px), `howl` raises
## the muzzle. Fur is the Skill's colour, bold and lit.
const WOLF_DEPTH := Vector2(0.07, 0.06)
const WOLF_LEG_W := 0.16
const WOLF_HOWL_TILT := 0.7
func wolf_solid(c: Vector2, s: float, dir_x: float, fur: Color, eye: Color, al: float, stride := 0.0, howl := 0.0) -> void:
	if al <= 0.01 or s < 3.0:
		return
	var dark := fur.darkened(0.3)
	var at := func(p: Vector2) -> Vector2:
		return c + Vector2(p.x * dir_x, p.y) * s
	var hat := func(p: Vector2) -> Vector2:
		var q := (p - Vector2(0.4, -0.3)).rotated(-howl * WOLF_HOWL_TILT) + Vector2(0.4, -0.3)
		return c + Vector2(q.x * dir_x, q.y) * s
	var poly := func(pts: Array, tone: Color, fn: Callable) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in pts:
			out.append(fn.call(p))
		thick(out, WOLF_DEPTH * s, tone, al)
	# Far legs, then tail, body, near legs, neck and head.
	for k in 2:
		var hip: Vector2 = at.call(Vector2(-0.35 + 0.8 * k, 0.1))
		var paw := hip + Vector2((stride if k == 0 else -stride) * dir_x, s * 0.5)
		solid_blade(hip, paw, s * WOLF_LEG_W, dark, al)
	poly.call([Vector2(-0.5, -0.05), Vector2(-1.05, -0.35 + 0.2 * howl), Vector2(-1.1, -0.22 + 0.2 * howl), Vector2(-0.5, 0.12)], dark, at)
	poly.call([Vector2(-0.58, -0.02), Vector2(-0.42, -0.3), Vector2(0.2, -0.34), Vector2(0.48, -0.22), Vector2(0.5, 0.1), Vector2(0.2, 0.22), Vector2(-0.42, 0.16)], fur, at)
	for k in 2:
		var hip: Vector2 = at.call(Vector2(-0.15 + 0.7 * k, 0.12))
		var paw := hip + Vector2((-stride if k == 0 else stride) * dir_x, s * 0.5)
		solid_blade(hip, paw, s * WOLF_LEG_W, fur, al)
	poly.call([Vector2(0.25, -0.3), Vector2(0.4, -0.62), Vector2(0.62, -0.55), Vector2(0.55, -0.15), Vector2(0.3, 0.0)], fur, at)
	var ear_l: Vector2 = hat.call(Vector2(0.5, -0.55))
	solid_cone(ear_l, s * 0.3, s * 0.16, dark, al)
	solid_cone(hat.call(Vector2(0.64, -0.55)), s * 0.28, s * 0.14, fur, al)
	poly.call([Vector2(0.4, -0.62), Vector2(0.62, -0.72), Vector2(0.95, -0.55), Vector2(1.2, -0.5), Vector2(1.2, -0.38), Vector2(0.95, -0.32), Vector2(0.6, -0.2), Vector2(0.4, -0.3)], fur, hat)
	var brow := PackedVector2Array()
	for p: Vector2 in [Vector2(0.45, -0.6), Vector2(0.62, -0.7), Vector2(0.95, -0.54), Vector2(1.18, -0.5), Vector2(0.9, -0.46), Vector2(0.55, -0.45)]:
		brow.append(hat.call(p))
	v.draw_colored_polygon(brow, Color(lit_tone(fur), 0.85 * al))
	solid_ball(hat.call(Vector2(1.2, -0.45)), s * 0.07, style().ink, al, false)
	solid_ball(hat.call(Vector2(0.72, -0.5)), s * 0.06, eye, al, false)


## A cut in the air as a thick crescent from `a` to `b` (a plane turned with the line, bulging to the lit side), up to
## `width` px at its belly, tapering to points, with thickness and a lit edge: not a line.
const CUT_BULGE := 0.16
const CUT_STEPS := 8
const CUT_DEPTH := 0.5
func cut_crescent(a: Vector2, b: Vector2, width: float, col: Color, al: float) -> void:
	if al <= 0.01 or a.distance_to(b) < 2.0:
		return
	var d := b - a
	var side := d.orthogonal().normalized()
	if side.y > 0.0:
		side = -side
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in CUT_STEPS + 1:
		var u := float(k) / CUT_STEPS
		var belly := sin(u * PI)
		var p := a.lerp(b, u)
		outer.append(p + side * (d.length() * CUT_BULGE * belly))
		inner.append(p + side * (d.length() * CUT_BULGE * belly - width * belly))
	inner.reverse()
	outer.append_array(inner)
	thick(outer, Vector2(width * 0.2, width * CUT_DEPTH), col, al)


# --- Bold pieces (skill fix round, 2026-11-13): solid, big and bright enough for the rank ---

## Every Special's thin shapes draw this much bigger than their old base size.
const BOLD := 1.9
const TRAIL_INK_ALPHA := 0.55
const TRAIL_CORE := 0.38
const IMPACT_SPIKES := 9
const IMPACT_INNER := 0.46
const IMPACT_POOL := 1.7
const PUFF_FLAT := 0.28
const PUFF_ROUND := 0.78
const BLADE_GLOW := 0.8


## A trail with volume behind `head` along `-dir`: a dark inked body, the glow in the middle and a lit core.
func bold_trail(head: Vector2, dir: Vector2, length: float, width: float, colors: Array, al: float) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	var layers := [[1.25, 1.0, Color(style().ink, TRAIL_INK_ALPHA * al)], [1.0, 0.92, Color(colors[1], 0.85 * al)],
		[TRAIL_CORE, 0.7, Color(lit_tone(Color(colors[0], 1.0)), 0.95 * al)]]
	for l in layers:
		var w: float = width * l[0] * 0.5
		var len: float = length * l[1]
		v.draw_colored_polygon(PackedVector2Array([head + side * w, head + side * w * 0.6 - dir * len * 0.3, head - dir * len,
			head - side * w * 0.6 - dir * len * 0.3, head - side * w]), l[2])


## A flash where something lands, in the Skill's colours: a floor pool, a spiked burst in two tones and a bright core.
## `u` runs 0 (at the moment) to 1 (gone). `floor_pt` is the floor under `c`.
func impact(c: Vector2, floor_pt: Vector2, r: float, colors: Array, al: float, u: float, seed := 0) -> void:
	var fade := 1.0 - clampf(u, 0.0, 1.0)
	if al * fade <= 0.01 or r < 2.0:
		return
	var grow := 0.55 + 0.45 * ease_out(clampf(u * 2.0, 0.0, 1.0))
	light_pool(floor_pt, r * IMPACT_POOL * grow, Color(colors[0], 1.0), al * fade)
	var rr := r * grow
	for layer in 2:
		var pts := PackedVector2Array()
		for k in IMPACT_SPIKES * 2:
			var ang := PI * k / IMPACT_SPIKES + seed * 0.7 + layer * 0.2
			var rad := rr * (1.0 if k % 2 == 0 else IMPACT_INNER) * (1.0 - 0.45 * layer) * (0.8 + 0.4 * noise(k + layer, seed + 3))
			pts.append(c + Vector2(cos(ang), sin(ang) * 0.8) * rad)
		inked(pts, Color(colors[1], 0.92 * al * fade) if layer == 0 else Color(lit_tone(Color(colors[0], 1.0)), 0.95 * al * fade), 3.0)
	solid_ball(c, rr * 0.22, Color(lit_tone(Color(colors[0], 1.0)), al * fade), 1.0, false)


## A thick lit blade from `from` to `tip`: a solid blade with a glowing edge line.
func bold_blade(from: Vector2, tip: Vector2, width: float, colors: Array, al: float, steel := true) -> void:
	if al <= 0.01:
		return
	var body := Color(style().arrowhead, al) if steel else Color(colors[0], al)
	solid_blade(from, tip, width, body)
	v.draw_line(from.lerp(tip, 0.15), tip, Color(colors[0], BLADE_GLOW * al), maxf(2.0, width * 0.14))


## A puff of cloud, smoke or sand: overlapping shaded balls with a flat lit top and a soft shadow on the floor under
## it. `c` is the cluster's middle in the air, `floor_pt` the floor under it, `r` the cluster's radius.
func cloud(c: Vector2, floor_pt: Vector2, r: float, color: Color, al: float, seed := 0, n := 6) -> void:
	if al <= 0.01 or r < 3.0:
		return
	v.draw_colored_polygon(floor_disc(floor_pt, r * 1.25, 16), Color(style().ink, 0.26 * al))
	var pts := []
	for k in count(n):
		var ang := TAU * k / maxi(n, 1) + seed
		pts.append([Vector2(cos(ang) * r * 0.55, sin(ang) * r * 0.2 - r * 0.08 * noise(k, seed)), r * (0.46 + 0.14 * noise(k, seed + 1))])
	pts.sort_custom(func(a, b) -> bool: return a[0].y < b[0].y)
	for p in pts:
		var pc: Vector2 = c + p[0]
		var pr: float = p[1]
		v.draw_colored_polygon(floor_disc(pc + Vector2(0, pr * 0.35), pr * 0.95, 10), Color(style().ink, 0.18 * al))
		v.draw_colored_polygon(_disc(pc, pr, 12, PUFF_ROUND), Color(shade_tone(color), al))
		v.draw_colored_polygon(_disc(pc + Vector2(-pr * 0.12, -pr * 0.2), pr * 0.82, 12, PUFF_ROUND), Color(color, al))
		v.draw_colored_polygon(_disc(pc + Vector2(-pr * 0.2, -pr * 0.42), pr * 0.5, 10, PUFF_ROUND), Color(lit_tone(color), 0.8 * al))


## A big caltrop-free "creature" family. A bird (falcon, raven) seen from the camera: a body wedge, a round head with a
## beak, two thick wings each with a leading-edge bone and a row of feather blades a tone darker, and a tail fan.
## `s` is its wing span in px; `dir_x` faces it (1 right, -1 left); `flap` -1..1.
func bird_solid(c: Vector2, s: float, dir_x: float, body: Color, accent: Color, al: float, flap := 0.0) -> void:
	if al <= 0.01 or s < 4.0:
		return
	var dark := body.darkened(0.3)
	var at := func(p: Vector2) -> Vector2:
		return c + Vector2(p.x * dir_x, p.y) * s
	# Tail fan behind, far wing, body, near wing, head.
	var tail := PackedVector2Array([at.call(Vector2(-0.2, 0.02)), at.call(Vector2(-0.62, -0.06)), at.call(Vector2(-0.68, 0.1)),
		at.call(Vector2(-0.18, 0.12))])
	thick(tail, Vector2(0.0, 0.05) * s, dark, al, 2.0)
	for side in [-1.0, 1.0]:
		var lift: float = (-0.34 - 0.2 * flap) * float(side)
		var bone := [Vector2(0.05, -0.02), Vector2(-0.05, lift * 0.55), Vector2(-0.12, lift * 1.1)]
		var wing := PackedVector2Array([at.call(Vector2(0.15, 0.0)), at.call(Vector2(0.0, lift * 0.9)), at.call(Vector2(-0.18, lift * 1.15)),
			at.call(Vector2(-0.42, lift * 0.75)), at.call(Vector2(-0.3, lift * 0.1))])
		var tone := dark if side < 0.0 else body
		thick(wing, Vector2(0.0, 0.05) * s, tone, al, 2.0)
		var feather := PackedVector2Array([at.call(Vector2(-0.05, lift * 0.8)), at.call(Vector2(-0.18, lift * 1.15)), at.call(Vector2(-0.42, lift * 0.75)),
			at.call(Vector2(-0.3, lift * 0.4))])
		inked_thick(feather, lit_tone(tone) if side > 0.0 else shade_tone(tone), 1.5)
		v.draw_polyline(PackedVector2Array([at.call(bone[0]), at.call(bone[1]), at.call(bone[2])]), Color(accent, al), maxf(2.0, s * 0.05))
	var torso := PackedVector2Array([at.call(Vector2(0.35, -0.06)), at.call(Vector2(0.18, -0.14)), at.call(Vector2(-0.25, -0.05)),
		at.call(Vector2(-0.3, 0.08)), at.call(Vector2(0.15, 0.14)), at.call(Vector2(0.36, 0.04))])
	thick(torso, Vector2(0.0, 0.06) * s, body, al, 2.0)
	var head: Vector2 = at.call(Vector2(0.42, -0.1))
	solid_ball(head, s * 0.11, body, al)
	solid_blade(head + Vector2(dir_x * s * 0.08, 0.0), head + Vector2(dir_x * s * 0.24, s * 0.04), s * 0.07, Color(style().arrowhead, al))
	solid_ball(head + Vector2(dir_x * s * 0.03, -s * 0.02), maxf(1.5, s * 0.025), Color(accent, al), 1.0, false)


## A lion: the wolf's body with a big lit mane round the head and a tufted tail. Fur and mane in the Skill's colours.
func lion_solid(c: Vector2, s: float, dir_x: float, fur: Color, mane: Color, eye: Color, al: float, stride := 0.0) -> void:
	if al <= 0.01 or s < 4.0:
		return
	solid_ball(c + Vector2(0.72 * dir_x, -0.42) * s, s * 0.42, mane.darkened(0.25), al)
	wolf_solid(c, s, dir_x, fur, eye, al, stride)
	solid_ball(c + Vector2(0.78 * dir_x, -0.5) * s, s * 0.34, mane, al, false)
	solid_ball(c + Vector2(-1.12 * dir_x, -0.3) * s, s * 0.13, mane, al)
	solid_ball(c + Vector2(1.15 * dir_x, -0.42) * s, s * 0.05, style().ink, al, false)


## A fox tail: a fat tapered curl of fur from `root` toward `tip`, bulging to `bend`, fur in the Skill's colour with a
## pale tip, thick and lit.
func fox_tail(root: Vector2, tip: Vector2, bend: float, width: float, fur: Color, flame: Color, al: float) -> void:
	if al <= 0.01:
		return
	var d := tip - root
	var side := d.orthogonal().normalized()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 9:
		var u := float(k) / 8.0
		var p := root.lerp(tip, u) + side * bend * sin(u * PI)
		var w := width * sin(minf(u * 0.9 + 0.15, 1.0) * PI) * 0.5 + 1.0
		left.append(p + side * w)
		right.append(p - side * w)
	right.reverse()
	left.append_array(right)
	thick(left, Vector2(width * 0.25, width * 0.3), fur, al, 2.5)
	var tip_poly := PackedVector2Array([tip - d * 0.28 + side * width * 0.2, tip + d * 0.05, tip - d * 0.28 - side * width * 0.2])
	inked_thick(tip_poly, Color(flame, 0.95 * al), 1.5)


const SKULL_SQUASH := 0.62
## A skull glyph glowing on the floor (laid flat, squashed by the camera): a raised plate, a light pool, a bone cranium
## and jaw with dark sockets.
func skull_floor(c: Vector2, r: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	floor_plate(c, r * 1.35, r * 1.35 * ArenaView.Y_SCALE, 3.0, Color(colors[1], 1.0).lerp(style().ink, 0.4), 0.85 * al)
	light_pool(c, r * 1.8, Color(colors[0], 1.0), al)
	var q := func(x: float, y: float) -> Vector2:
		return c + Vector2(x * r, y * r * SKULL_SQUASH)
	var cranium := PackedVector2Array()
	for k in 14:
		var ang := TAU * k / 14.0
		cranium.append(q.call(cos(ang) * 0.85, sin(ang) * 0.8 - 0.25))
	var bone := Color(style().bone, al)
	inked_thick(PackedVector2Array([q.call(-0.5, 0.35), q.call(0.5, 0.35), q.call(0.42, 0.95), q.call(-0.42, 0.95)]), shade_tone(bone), 3.0)
	inked_thick(cranium, bone, 3.0)
	for s in [-1.0, 1.0]:
		var eye := PackedVector2Array()
		for k in 8:
			var ang := TAU * k / 8.0
			eye.append(q.call(0.38 * float(s) + cos(ang) * 0.24, -0.15 + sin(ang) * 0.24))
		v.draw_colored_polygon(eye, Color(colors[0], al).darkened(0.55))
	v.draw_colored_polygon(PackedVector2Array([q.call(0.0, 0.1), q.call(-0.1, 0.3), q.call(0.1, 0.3)]), Color(style().ink, 0.9 * al))
	for k in 3:
		v.draw_line(q.call(-0.25 + 0.25 * k, 0.55), q.call(-0.25 + 0.25 * k, 0.93), Color(style().ink, 0.8 * al), 2.0)


## A bold reticle on the floor: a thick ring with four ticks crossing it and a bright centre dot.
func reticle(c: Vector2, r: float, width: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	solid_ring(c, r, width, Color(colors[0], 1.0), al)
	solid_ring(c, r * 0.55, width * 0.7, Color(colors[1], 1.0), al)
	for k in 4:
		var d := ground(Vector2.ZERO, Vector2.from_angle(PI * 0.5 * k)).normalized()
		band_line(c + d * r * 0.3, c + d * r * 1.3, Color(lit_tone(Color(colors[0], 1.0)), al), width * 0.7, 3.0, 0.6)
	solid_ball(c, width * 0.9, Color(lit_tone(Color(colors[0], 1.0)), al), 1.0, false)


const TRIDENT_PRONG := 0.22
const TRIDENT_SPREAD := 0.09
## A trident: a thick wooden shaft and a steel head of three lit prongs on a crossbar, `length` px long, tip at `tip`
## pointing along `dir`; `lift` px over the floor (its shadow lies on the ground).
func trident(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float, lift := 0.0) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	var tail := tip - dir * length
	shaft_shadow(tip, tail, lift, maxf(5.0, length * 0.05), al)
	rod(tip - dir * length * TRIDENT_PRONG, tail, Color(style().wood_light, al), maxf(5.0, length * 0.05))
	var bar := tip - dir * length * TRIDENT_PRONG
	var steel := Color(style().arrowhead, al)
	for k in [-1.0, 0.0, 1.0]:
		var base := bar + side * float(k) * length * TRIDENT_SPREAD * 1.6
		var end := base + dir * length * (TRIDENT_PRONG * (1.0 if k == 0.0 else 0.85))
		solid_blade(base, end, length * TRIDENT_SPREAD * 0.9, steel)
	rod(bar - side * length * TRIDENT_SPREAD * 1.7, bar + side * length * TRIDENT_SPREAD * 1.7, steel, maxf(4.0, length * 0.035))
	rod(bar - dir * length * 0.05, bar + dir * length * 0.03, Color(colors[0], al), maxf(6.0, length * 0.06))
