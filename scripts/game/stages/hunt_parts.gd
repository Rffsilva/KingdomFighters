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


# --- Motifs ---

## An arrow: inked shaft, a steel head at `tip` pointing along `dir`, fletching in the Skill's glow.
func arrow(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float, width := 3.0) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	var tail := tip - dir * length
	band_line(tip - dir * length * 0.12, tail, Color(style().bone, al), width * 1.2, 3.0, 0.8)
	var head := length * 0.2
	v._inked(PackedVector2Array([tip, tip - dir * head + side * head * 0.55, tip - dir * head * 0.7,
		tip - dir * head - side * head * 0.55]), Color(style().arrowhead, al), 3.0)
	for s in [-1.0, 1.0]:
		var vane := PackedVector2Array([tail + dir * length * 0.22, tail + side * float(s) * length * 0.13 - dir * 2.0,
			tail + dir * length * 0.04])
		v._inked(vane, Color(colors[0], al), 1.5)


## A javelin: a long wooden shaft, a leaf head and a coloured wrap at its grip.
func javelin(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	var tail := tip - dir * length
	band_line(tip - dir * length * 0.15, tail, Color(style().wood_light, al), maxf(3.0, length * 0.05), 3.0, 0.85)
	var head := length * 0.22
	v._inked(PackedVector2Array([tip, tip - dir * head * 0.55 + side * head * 0.24, tip - dir * head,
		tip - dir * head * 0.55 - side * head * 0.24]), Color(style().arrowhead, al), 2.0)
	var wrap := tip - dir * length * 0.55
	v.draw_line(wrap - dir * length * 0.06, wrap + dir * length * 0.06, Color(colors[0], al), maxf(5.0, length * 0.08))


## A throwing axe turning round `c`: a haft and a bearded head in steel, its edge in the glow.
func axe(c: Vector2, r: float, spin: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var d := Vector2.from_angle(spin)
	var side := d.orthogonal()
	band_line(c - d * r, c + d * r * 0.8, Color(style().wood_light, al), maxf(3.0, r * 0.16), 3.0, 0.85)
	var top := c + d * r * 0.75
	var blade := PackedVector2Array([top - d * r * 0.05, top + side * r * 0.7 + d * r * 0.25, top + side * r * 0.85 - d * r * 0.2,
		top - d * r * 0.45])
	v._inked(blade, Color(style().arrowhead, al), 2.5)
	v.draw_line(top + side * r * 0.7 + d * r * 0.25, top + side * r * 0.85 - d * r * 0.2, Color(colors[0], al), 3.0)


## A needle: a thin steel sliver with a drop of the glow at its point.
func needle(tip: Vector2, dir: Vector2, length: float, colors: Array, al: float) -> void:
	if al <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	band_line(tip, tip - dir * length, Color(style().arrowhead, al), 2.0, 2.0, 0.8)
	v._facet(tip, maxf(2.5, length * 0.09), Color(colors[0], al))


## A barbed hook: a shank and a curl with a barb, turned by `turn`.
func hook(c: Vector2, r: float, turn: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var pts := PackedVector2Array()
	pts.append(c + Vector2(0, -r).rotated(turn))
	pts.append(c + Vector2(0, r * 0.35).rotated(turn))
	for k in 7:
		var ang := PI * k / 6.0
		pts.append(c + (Vector2(r * 0.4, r * 0.35) + Vector2(-cos(ang), sin(ang)) * r * 0.4).rotated(turn))
	band_polyline(pts, Color(style().arrowhead, al), maxf(2.5, r * 0.14), 3.0, 0.85)
	var barb_at := pts[pts.size() - 1]
	v._inked(PackedVector2Array([barb_at, barb_at + Vector2(r * 0.1, -r * 0.4).rotated(turn),
		barb_at + Vector2(-r * 0.12, -r * 0.1).rotated(turn)]), Color(colors[0], al), 1.5)


## A chain from a to b: links `link` px long, every other one seen edge on; `phase` (0..1) slides them.
func chain(a: Vector2, b: Vector2, link: float, colors: Array, al: float, phase := 0.0, metal := Color.TRANSPARENT) -> void:
	if al <= 0.01:
		return
	var span := b - a
	var n := int(span.length() / link)
	if n < 1:
		return
	var dir := span.normalized()
	var side := dir.orthogonal()
	var steel: Color = style().arrowhead if metal.a <= 0.0 else metal
	v.draw_line(a, b, Color(style().ink, 0.7 * al), link * 0.35)
	for k in n:
		var c := a + dir * link * (k + 0.5 + fposmod(phase, 1.0) - 0.5)
		if k % 2 == 0:
			var pts := PackedVector2Array()
			for m in 8:
				var ang := TAU * m / 8.0
				pts.append(c + dir * cos(ang) * link * 0.55 + side * sin(ang) * link * 0.3)
			v._inked(pts, Color(steel, al), 2.0)
			v._facet(c, link * 0.14, Color(style().ink, al))
		else:
			band_line(c - dir * link * 0.45, c + dir * link * 0.45, Color(colors[0], al), link * 0.22, 2.0, 0.85)


## A net on the floor round `c`: `r` across, `cells` squares a side, its knots in the glow; `lift` raises its
## middle (a net still falling sags), `turn` turns it.
func net(c: Vector2, r: float, cells: int, colors: Array, al: float, lift := 0.0, turn := 0.0) -> void:
	if al <= 0.01:
		return
	var rope := Color(style().wood_light.lerp(style().bone, 0.35), al)
	var pt := func(x: float, y: float) -> Vector2:
		var flat := Vector2(x, y).rotated(turn) * r
		var sag := lift * (1.0 - clampf(Vector2(x, y).length(), 0.0, 1.0))
		return ground(c, flat) - Vector2(0, sag)
	for k in cells + 1:
		var u := -1.0 + 2.0 * k / cells
		var row := PackedVector2Array()
		var col := PackedVector2Array()
		for m in cells + 1:
			var w := -1.0 + 2.0 * m / cells
			row.append(pt.call(w, u))
			col.append(pt.call(u, w))
		band_polyline(row, rope, 2.0, 2.5, 0.8)
		band_polyline(col, rope, 2.0, 2.5, 0.8)
	for k in 4:
		var corner: Vector2 = pt.call(-1.0 if k % 2 == 0 else 1.0, -1.0 if k < 2 else 1.0)
		v._inked(_disc(corner, 6.0, 6), Color(colors[0], al), 2.0)


## An eye: an almond `r` wide opened `open` (0..1), an iris in the glow and a slit pupil.
func eye(c: Vector2, r: float, open: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var h := r * 0.55 * clampf(open, 0.05, 1.0)
	var pts := PackedVector2Array()
	for k in 16:
		var ang := PI * k / 15.0
		pts.append(c + Vector2(-cos(ang) * r, -sin(ang) * h))
	for k in range(1, 15):
		var ang := PI * k / 15.0
		pts.append(c + Vector2(cos(ang) * r, sin(ang) * h))
	v._inked(pts, Color(style().bone, al), 3.5)
	if open > 0.25:
		var iris := minf(h * 0.95, r * 0.42)
		v._inked(_disc(c, iris, 12), Color(colors[0], al), 2.0)
		v.draw_line(c - Vector2(0, iris * 0.8), c + Vector2(0, iris * 0.8), Color(style().ink, al), maxf(2.0, iris * 0.3))


## A hooded silhouette standing at `feet`, `h` tall, leaning toward `lean` (screen x share): the hunter's
## shadow self.
func silhouette(feet: Vector2, h: float, fill: Color, rim: Color, lean := 0.0) -> void:
	if fill.a <= 0.01:
		return
	var top := feet + Vector2(lean * h * 0.3, -h)
	var cloak := PackedVector2Array([feet + Vector2(-h * 0.26, 0), feet + Vector2(h * 0.26, 0),
		top + Vector2(h * 0.17, h * 0.3), top + Vector2(h * 0.1, h * 0.08), top, top + Vector2(-h * 0.12, h * 0.1),
		top + Vector2(-h * 0.18, h * 0.3)])
	v._inked(cloak, fill, 2.5)
	v.draw_line(top + Vector2(-h * 0.05, h * 0.16), top + Vector2(h * 0.07, h * 0.16), rim, maxf(2.0, h * 0.05))


## A six-armed snowflake of radius r, each arm with two pairs of barbs; `squash` lays it on the floor.
func snowflake(c: Vector2, r: float, turn: float, colors: Array, al: float, squash := 1.0, width := 4.0) -> void:
	if al <= 0.01:
		return
	for k in 6:
		var d := Vector2.from_angle(turn + TAU * k / 6.0)
		var sq := func(p: Vector2) -> Vector2: return c + Vector2(p.x, p.y * squash)
		var tip: Vector2 = sq.call(d * r)
		band_line(c, tip, Color(colors[1], al), width, 3.0, 0.8)
		for b in [0.45, 0.72]:
			var base: Vector2 = sq.call(d * r * b)
			for s in [-1.0, 1.0]:
				var barb: Vector2 = sq.call(d * r * b + d.rotated(float(s) * 0.9) * r * 0.22)
				band_line(base, barb, Color(colors[0], al), width * 0.7, 2.5, 0.8)
	v._inked(_disc(c, r * 0.12, 6, squash), Color(colors[0], al), 2.0)


## A shaft standing in the floor at `at`, leaning by `lean` (radians from upright): the back of an arrow, a
## javelin or a needle after a volley, with a small crack where it went in.
func stuck(at: Vector2, lean: float, length: float, colors: Array, al: float, kind_of := &"arrow") -> void:
	if al <= 0.01:
		return
	var up := Vector2(0, -1).rotated(lean)
	var tail := at + up * length
	v.draw_line(at + Vector2(-length * 0.22, 0), at + Vector2(length * 0.22, 0), Color(style().ink, 0.5 * al), 2.0)
	match kind_of:
		&"javelin":
			band_line(at, tail, Color(style().wood_light, al), maxf(3.0, length * 0.07), 3.0, 0.85)
			v.draw_line(at + up * length * 0.45, at + up * length * 0.6, Color(colors[0], al), maxf(5.0, length * 0.1))
		&"needle":
			band_line(at, tail, Color(style().arrowhead, al), 2.0, 2.0, 0.8)
		_:
			band_line(at, tail, Color(style().bone, al), 2.5, 3.0, 0.8)
			var side := up.orthogonal()
			for s in [-1.0, 1.0]:
				v._inked(PackedVector2Array([tail - up * length * 0.28, tail + side * float(s) * length * 0.16,
					tail - up * length * 0.02]), Color(colors[0], al), 1.5)


## A falling streak: a tapered tail of the glow from `head` back along `-dir`.
func streak(head: Vector2, dir: Vector2, length: float, width: float, color: Color) -> void:
	if color.a <= 0.01 or dir.length() < 0.01:
		return
	dir = dir.normalized()
	var side := dir.orthogonal()
	v.draw_colored_polygon(PackedVector2Array([head + side * width * 0.5, head - dir * length, head - side * width * 0.5]), color)


## A spot a share `u` along a high arc from a to b, `height` px over the straight line at its middle.
static func lob(a: Vector2, b: Vector2, u: float, height: float) -> Vector2:
	return a.lerp(b, u) - Vector2(0, height * 4.0 * u * (1.0 - u))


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
