class_name ArcaneStage
extends SkillStage
## The arcane group's shared stage parts (stage every Skill, 2026-11-12; plan in docs/content/skill-stages.md): every
## Wizard and Scholar stage extends this. It adds to the run who cast it (`caster`), its variant (`variant`,
## from VARIANTS in group_arcane.gd) and where a zone Skill will sit (`zone`, a sim position), and draws the
## group's motifs: beast emblems, books, runes, clock dials, floor polygons. View only, like every stage.

## The group file that holds VARIANTS (read at run time, so it and the stages do not preload each other).
const GROUP_PATH := "res://scripts/game/stages/group_arcane.gd"
## A zone Skill's spot before its zone exists: its prey within its spawn distance, else this share of it ahead.
const ZONE_AHEAD_SHARE := 1.0
## Beast emblems: how dark their fill is toward the ink, their outline, the rim of the core inside.
const BEAST_DARK := 0.28
const BEAST_INK := 3.5
const BEAST_EYE := 0.09
## A rune glyph's stroke width as a share of its size.
const GLYPH_STROKE := 0.14
## Contact shadows: how dark, how much flatter than the floor squash; a light pool's fill.
const SHADOW_ALPHA := 0.45
const SHADOW_SQUASH := 0.7
const POOL_ALPHA := 0.16

## Beast models, built from solids (Skill depth pass, 2026-11-13): a list of parts per kind on a 2 by 2 box, facing
## right, y down, drawn in order (far parts first). A part is [shape, ...numbers, tone]: ["b", x, y, r, tone] a ball,
## ["k", x, y, height, width, lean, tone] a spike standing at (x, y), ["l", x0, y0, x1, y1, width, tone] a blade
## (a wing, a tail, a beak), ["p", x, y, height, width, tone] a post (a leg) standing at (x, y). Tones: 0 body, 1 accent
## (the glow), 2 core (eyes), 3 dark body, 4 bone.
const BEAST_PARTS := {
	&"owl": [["w", -0.25, -0.1, -1.05, 0.55, 3], ["w", 0.25, -0.1, 1.05, 0.55, 3],
		["g", [-0.35, -0.2, -0.3, -0.5, 0.0, -0.62, 0.3, -0.5, 0.35, -0.2, 0.25, 0.5, 0.0, 0.7, -0.25, 0.5], 1],
		["g", [-0.2, 0.0, 0.2, 0.0, 0.15, 0.45, 0.0, 0.58, -0.15, 0.45], 4],
		["k", -0.27, -0.55, 0.38, 0.17, -0.1, 3], ["k", 0.27, -0.55, 0.38, 0.17, 0.1, 3],
		["b", -0.14, -0.3, 0.16, 4], ["b", 0.14, -0.3, 0.16, 4], ["b", -0.14, -0.3, 0.08, 2], ["b", 0.14, -0.3, 0.08, 2],
		["g", [-0.06, -0.22, 0.06, -0.22, 0.0, -0.08], 2]],
	&"wolf": [["p", -0.55, 0.75, 0.5, 0.15, 3], ["p", 0.45, 0.75, 0.5, 0.15, 3],
		["g", [-0.55, 0.15, -1.15, 0.0, -1.1, -0.15, -0.5, -0.1], 3],
		["g", [-0.6, -0.2, -0.3, -0.42, 0.25, -0.45, 0.5, -0.25, 0.5, 0.2, 0.2, 0.38, -0.4, 0.34, -0.6, 0.1], 1],
		["p", -0.3, 0.78, 0.5, 0.15, 0], ["p", 0.6, 0.78, 0.5, 0.15, 0],
		["g", [0.35, -0.45, 0.5, -0.7, 0.65, -0.75, 0.95, -0.55, 1.2, -0.5, 1.2, -0.38, 0.9, -0.3, 0.55, -0.2, 0.4, -0.2], 1],
		["g", [0.62, -0.4, 0.95, -0.52, 1.18, -0.48, 1.0, -0.3, 0.7, -0.28], 0],
		["k", 0.52, -0.72, 0.35, 0.15, 0.0, 3], ["k", 0.74, -0.72, 0.35, 0.14, 0.05, 3],
		["b", 1.2, -0.46, 0.06, 3], ["b", 0.8, -0.55, 0.06, 2]],
	&"bear": [["p", -0.5, 0.78, 0.5, 0.3, 3], ["p", 0.5, 0.78, 0.5, 0.3, 3],
		["g", [-0.75, 0.2, -0.65, -0.35, -0.2, -0.55, 0.3, -0.4, 0.55, -0.1, 0.5, 0.45, -0.1, 0.55, -0.6, 0.5], 1],
		["g", [-0.55, -0.3, -0.2, -0.52, 0.2, -0.38, -0.1, -0.2], 0],
		["p", -0.2, 0.8, 0.5, 0.3, 0], ["p", 0.3, 0.8, 0.5, 0.3, 0],
		["b", 0.5, -0.62, 0.15, 3], ["b", 0.82, -0.6, 0.14, 3],
		["g", [0.4, -0.45, 0.55, -0.7, 0.85, -0.72, 1.0, -0.5, 1.15, -0.32, 1.1, -0.15, 0.7, -0.12, 0.45, -0.2], 1],
		["g", [0.5, -0.62, 0.85, -0.68, 1.0, -0.5, 0.7, -0.42], 0],
		["b", 1.13, -0.3, 0.09, 3], ["b", 0.78, -0.5, 0.06, 2]],
	&"cat": [["g", [-0.55, 0.05, -1.05, -0.3, -1.1, -0.55, -1.0, -0.6, -0.9, -0.4, -0.5, -0.12], 3],
		["p", -0.4, 0.68, 0.45, 0.13, 3], ["p", 0.35, 0.68, 0.45, 0.13, 3],
		["g", [-0.65, 0.0, -0.4, -0.25, 0.3, -0.28, 0.55, -0.1, 0.5, 0.25, 0.1, 0.35, -0.5, 0.28], 1],
		["p", -0.15, 0.7, 0.45, 0.13, 0], ["p", 0.6, 0.7, 0.45, 0.13, 0],
		["g", [0.45, -0.25, 0.55, -0.55, 0.7, -0.62, 0.78, -0.72, 0.9, -0.55, 1.05, -0.42, 0.95, -0.28, 0.6, -0.18], 1],
		["g", [0.6, -0.5, 0.9, -0.5, 1.0, -0.4, 0.7, -0.3], 0], ["b", 0.78, -0.45, 0.05, 2]],
	&"raven": [["w", -0.1, -0.05, -1.0, -0.7, 3], ["w", 0.1, -0.05, 0.9, -0.9, 3],
		["g", [-0.55, 0.15, -0.3, -0.1, 0.2, -0.15, 0.4, 0.0, 0.2, 0.3, -0.2, 0.4], 1],
		["g", [-0.5, 0.2, -1.0, 0.45, -0.9, 0.55, -0.4, 0.35], 3],
		["g", [0.2, -0.15, 0.4, -0.4, 0.62, -0.4, 0.7, -0.22, 0.95, -0.15, 0.7, -0.08, 0.4, 0.0], 1],
		["b", 0.55, -0.3, 0.05, 2]],
	&"serpent": [["g", [-0.5, 0.9, -0.1, 0.8, 0.3, 0.55, 0.1, 0.35, -0.3, 0.45, -0.5, 0.65], 3],
		["g", [-0.35, 0.4, 0.2, 0.25, 0.4, -0.1, 0.1, -0.35, -0.3, -0.1, -0.1, 0.05, -0.15, 0.25], 1],
		["g", [0.1, -0.2, 0.45, -0.5, 0.55, -0.85, 0.75, -0.9, 0.8, -0.65, 0.65, -0.3, 0.35, 0.0], 1],
		["g", [0.5, -0.9, 0.9, -0.95, 1.1, -0.8, 0.9, -0.65, 0.55, -0.68], 1],
		["g", [0.6, -0.85, 0.95, -0.9, 1.05, -0.8, 0.7, -0.72], 0],
		["l", 1.05, -0.78, 1.25, -0.7, 0.05, 2], ["b", 0.75, -0.82, 0.05, 2]],
	&"dragon": [["w", -0.2, -0.3, -1.05, -0.95, 1], ["p", -0.35, 0.8, 0.5, 0.2, 3],
		["g", [-0.45, 0.25, -1.2, 0.5, -1.35, 0.42, -0.5, 0.05], 3], ["k", -1.3, 0.45, 0.2, 0.1, -0.1, 1],
		["g", [-0.55, 0.1, -0.35, -0.25, 0.15, -0.3, 0.35, -0.05, 0.3, 0.4, -0.1, 0.52, -0.5, 0.4], 1],
		["g", [-0.35, 0.3, 0.3, 0.3, 0.25, 0.48, -0.1, 0.52, -0.4, 0.42], 0],
		["p", 0.1, 0.8, 0.5, 0.2, 0], ["w", 0.0, -0.3, -0.35, -1.1, 1],
		["g", [0.15, -0.25, 0.35, -0.9, 0.62, -1.0, 0.7, -0.8, 0.5, -0.3, 0.35, -0.02], 1],
		["g", [0.55, -1.12, 0.9, -1.1, 1.25, -0.92, 1.25, -0.8, 0.9, -0.76, 0.6, -0.8], 1],
		["g", [0.7, -0.98, 1.2, -0.84, 0.95, -0.76, 0.65, -0.8], 4],
		["k", 0.55, -1.1, 0.5, 0.1, -0.25, 4], ["k", 0.72, -1.12, 0.5, 0.1, -0.15, 4],
		["b", 0.85, -1.0, 0.06, 2], ["g", [-0.1, -0.3, 0.0, -0.5, 0.1, -0.3], 4]],
	&"phoenix": [["w", -0.1, -0.1, -1.05, -0.8, 1], ["w", 0.1, -0.1, 0.5, -1.0, 1],
		["g", [-0.2, 0.2, -0.55, 1.0, -0.4, 1.05, -0.05, 0.45], 1], ["g", [-0.05, 0.25, -0.1, 1.1, 0.1, 1.0, 0.1, 0.3], 2],
		["g", [0.05, 0.2, 0.4, 0.95, 0.5, 0.85, 0.25, 0.2], 1],
		["g", [-0.35, -0.1, -0.2, -0.35, 0.25, -0.35, 0.4, -0.05, 0.2, 0.35, -0.2, 0.35], 1],
		["g", [0.25, -0.35, 0.4, -0.6, 0.6, -0.6, 0.65, -0.4, 0.95, -0.3, 0.65, -0.25, 0.4, -0.1], 2],
		["b", 0.5, -0.5, 0.05, 4]],
}
## Beast tones: how far the body leans from ink to the glow, the dark parts' lean, the aura wash behind it.
const BEAST_BODY := 0.5
## Beast models: depth vector of a polygon (x size); a wing's bone width, feather rows and their length, tone step.
const BEAST_DEPTH_X := 0.07
const BEAST_DEPTH_Y := 0.06
const BWING_BONE := 0.1
const BWING_FEATHER_W := 0.3
const BWING_ROWS := 3
const BWING_FEATHERS := 5
const BWING_FEATHER_LEN := 0.5
const BWING_ROW_DARK := 0.18
const BEAST_DARKER := 0.2
const BEAST_LIGHTEN := 0.15
const BEAST_AURA := 0.14


# --- Depth pass (2026-11-13): solids for the emblems, books, pages, stones, seals, eyes and stars ---
## A book: a page's half height as a share of its width (the page lies tilted, so it is short), how far the outer edge
## rises (share of the width) when open, the cover's lean to the glow, its rim and thickness, the pages' thickness and
## how much the right page is shaded.
const BOOK_HALF_H := 0.42
const BOOK_RISE := 0.22
const BOOK_COVER_MIX := 0.7
const BOOK_RIM := 2.5
const BOOK_COVER_D := 6.0
const BOOK_PAGE_D := 2.5
const BOOK_PAGE_SHADE := 0.45
## A loose page: its least tip (share of its height), the pace it tips at (radians per turn), its edge (px, share of size).
const PAGE_TIP_MIN := 0.22
const PAGE_TIP_PACE := 0.5
const PAGE_EDGE := 2.0
const PAGE_EDGE_SHARE := 0.1
## A rune stone: depth (share of width), tint toward the glow, where its glyph sits (share of height), glyph size, and
## the ring's stone height and width (shares of the ring's size).
const STONE_DEPTH := 0.5
const STONE_TINT := 0.35
const STONE_FACE_AT := 0.5
const STONE_GLYPH := 0.7
const STONE_H := 1.6
const STONE_W := 0.9
## A seal circle: the plate's thickness, the wall's height, how much lower and fainter the far wall is, its segments
## (both halves), its alphas, the spin, the wash, the inner ring and star and polygon radii (shares), ticks.
const SEAL_PLATE := 3.0
const SEAL_WALL_H := 26.0
const SEAL_WALL_FAR := 0.7
const SEAL_WALL_SEGS := 24
const SEAL_WALL_ALPHA := 0.8
const SEAL_WALL_TOP := 0.05
const SEAL_SPIN := 0.03
const SEAL_WASH := 0.18
const SEAL_PLATE_MIX := 0.3
const SEAL_INNER := 0.78
const SEAL_STAR := 0.72
const SEAL_POLY := 0.86
const SEAL_TICKS := 16
const SEAL_TICK_LONG := 0.92
const SEAL_TICK_SHORT := 0.86
## An eye: how low the iris sits on the ball, its size, the pupil's and the shine's (shares of the ball).
const EYE_LOW := 0.38
const EYE_IRIS := 0.55
const EYE_PUPIL := 0.24
const EYE_SHINE := 0.1
## A star: the rays' reach and width (shares of the radius), the ball's size, how pale it is.
const STAR_RAY := 1.6
const STAR_RAY_W := 0.5
const STAR_BALL := 0.7
const STAR_PALE := 0.35
## An upright ring: its points, how far its back rim sits behind the front (px).
const RING_PTS := 28
const RING_BACK := 3.5
const RING_MIN_WIDTH := 0.5
## A tube of light: its underside and lit top's offset (share of the width), core share, floor shadow alpha.
const TUBE_UNDER := 0.22
const TUBE_TOP := 0.16
const TUBE_CORE := 0.38
const TUBE_SHADOW := 0.3
## A flame: the tallest, its height factor, sway (share of size), width (share), alpha.
const FLAME_TALL := 80.0
const FLAME_BASE_H := 1.15
const FLAME_SWAY := 0.22
const FLAME_WIDTH := 0.9
const FLAME_ALPHA := 0.92

static var _variants := {}
static var _variants_read := false


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	run.caster = i
	run.variant = variant_of(f.action.id)
	run.zone = zone_spot(sim, f)


## The VARIANTS entry of a Skill id (its chain's head carries it; {} for none).
static func variant_of(id: StringName) -> Dictionary:
	if not _variants_read:
		_variants_read = true
		var script: Script = load(GROUP_PATH)
		if script != null:
			_variants = script.get_script_constant_map().get("VARIANTS", {})
	return _variants.get(id, {})


## A key of the run's variant, or `fallback`.
static func vk(run: Dictionary, key: String, fallback: Variant) -> Variant:
	var d: Dictionary = run.get("variant", {})
	return d.get(key, fallback)


## Where a ground cast will land (sim position): the sim's own pick (its prey in range), else its spawn
## distance ahead; the caster's feet for a Skill with no projectile.
func zone_spot(sim: CombatSim, f: FighterState) -> Vector2i:
	var a := f.action
	if a == null or a.projectile == null:
		return f.pos
	var data := a.projectile
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var ahead := f.pos + Vector2i(dir * float(data.spawn_distance) * ZONE_AHEAD_SHARE * CombatSim.UNITS_PER_PX)
	if sim.is_ground_cast(a):
		var t := sim.ground_cast_target(f, data.spawn_distance)
		if t != null:
			return t.pos
	return ahead


## The live projectiles of this run (its caster's, from any action of its chain).
func live(run: Dictionary) -> Array:
	var out := []
	var chain: Array = run.get("chain", [])
	for p in v.sim.projectiles:
		if p.owner == int(run.get("caster", -1)) and p.action != null and p.action.id in chain:
			out.append(p)
	return out


## The zone's screen spot: its live projectile when it stands still, else where it will land.
func zone_screen(run: Dictionary) -> Vector2:
	for p in live(run):
		if p.action.projectile != null and p.action.projectile.speed == 0:
			return to_screen(p.pos)
	return to_screen(run.zone)


## The radius (px) of the run's projectile zone, or `fallback`.
static func zone_radius(run: Dictionary, fallback: float) -> float:
	var a: ActionData = run.action
	var chain_head: ActionData = a
	if chain_head != null and chain_head.projectile != null:
		return float(chain_head.projectile.radius)
	return fallback


## Ticks since the run's current action began, through the after too (keeps counting once it ended).
func at_now(run: Dictionary) -> int:
	var a: ActionData = run.action
	if int(run.ended) < 0:
		return int(run.at)
	return a.startup + a.active + a.recovery + tick() - int(run.ended)


## Ticks since the run ended (0 while it runs).
func since_end(run: Dictionary) -> int:
	return 0 if int(run.ended) < 0 else tick() - int(run.ended)


# --- Motifs ---

## A polygon on the floor round `c`: `pts` are flat offsets (px), squashed by the camera.
func floor_poly(c: Vector2, pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(ground(c, p))
	return out


## A beast `size` px from its centre to its edge, facing `dir_x` (1 right, -1 left), in [glow, core]: a model of balls,
## spikes, blades and posts (BEAST_PARTS), lit like every solid. Its shadow is the caller's.
func beast(kind: StringName, c: Vector2, size: float, dir_x: float, colors: Array, al: float, turn := 0.0) -> void:
	if al <= 0.01 or not BEAST_PARTS.has(kind):
		return
	var ink: Color = style().ink
	var tones := [Color(ink.lerp(colors[0], BEAST_BODY), 1.0), Color(colors[0], 1.0).lightened(BEAST_LIGHTEN), Color(colors[1], 1.0),
		Color(ink.lerp(colors[0], BEAST_DARKER), 1.0), Color(style().bone, 1.0)]
	if not reduced():
		facet(c, size * 0.9, Color(colors[0], BEAST_AURA * al))
	for part: Array in BEAST_PARTS[kind]:
		var tone: Color = tones[int(part[part.size() - 1])]
		match String(part[0]):
			"b":
				solid_ball(_beast_at(c, part[1], part[2], size, dir_x, turn), maxf(1.5, float(part[3]) * size), tone, al)
			"k":
				solid_spike(_beast_at(c, part[1], part[2], size, dir_x, turn), float(part[3]) * size, float(part[4]) * size, tone, al,
					float(part[5]) * size * dir_x)
			"l":
				solid_blade(_beast_at(c, part[1], part[2], size, dir_x, turn), _beast_at(c, part[3], part[4], size, dir_x, turn),
					maxf(2.0, float(part[5]) * size), tone, al)
			"p":
				solid_post(_beast_at(c, part[1], part[2], size, dir_x, turn), float(part[3]) * size, float(part[4]) * size, tone, al)
			"g":
				var pts := PackedVector2Array()
				var flat: Array = part[1]
				for i in range(0, flat.size(), 2):
					pts.append(_beast_at(c, flat[i], flat[i + 1], size, dir_x, turn))
				thick(pts, Vector2(size * BEAST_DEPTH_X, size * BEAST_DEPTH_Y), tone, al)
			"w":
				_beast_wing(c, Vector2(part[1], part[2]), Vector2(part[3], part[4]), size, dir_x, turn, tone, al)


## A wing: a thick tapered leading-edge bone root to tip, three rows of overlapping feather blades hanging from it,
## each row shorter and a tone darker.
func _beast_wing(c: Vector2, root: Vector2, tip: Vector2, size: float, dir_x: float, turn: float, tone: Color, al: float) -> void:
	var r0 := _beast_at(c, root.x, root.y, size, dir_x, turn)
	var r1 := _beast_at(c, tip.x, tip.y, size, dir_x, turn)
	var hang := Vector2(0.0, 1.0).rotated(turn)
	var span := (r1 - r0)
	var back := span.orthogonal().normalized()
	if back.y < 0.0:
		back = -back
	for row in range(BWING_ROWS - 1, -1, -1):
		var len := size * BWING_FEATHER_LEN * (1.0 - 0.22 * row)
		var col := tone.lerp(style().ink, BWING_ROW_DARK * row)
		for i in BWING_FEATHERS:
			var t := (i + 1.0) / BWING_FEATHERS
			var at := r0 + span * t
			var tipf := at + (back * 0.8 + hang * 0.2).normalized() * len * (0.55 + 0.45 * t) + span.normalized() * size * 0.06 * row
			solid_blade(at, tipf, size * BWING_FEATHER_W, col, al)
	solid_blade(r0, r1, size * BWING_BONE * 1.6, tone.lightened(0.1), al)
	solid_ball(r1, size * BWING_BONE, tone.lightened(0.2), al, false)


func _beast_at(c: Vector2, x: float, y: float, size: float, dir_x: float, turn: float) -> Vector2:
	return c + Vector2(x * dir_x, y).rotated(turn) * size


## A rune glyph of `size` px: a stem and two strokes picked by `seed`, inked.
func glyph(c: Vector2, size: float, seed: int, color: Color, al: float) -> void:
	if al <= 0.01:
		return
	var w := maxf(1.5, size * GLYPH_STROKE)
	var top := c + Vector2(0, -size * 0.5)
	var bot := c + Vector2(0, size * 0.5)
	var strokes: Array = [[top, bot]]
	var a := noise(seed, 3)
	var b := noise(seed, 5)
	var y1 := lerpf(-0.4, 0.1, a) * size
	var y2 := lerpf(-0.1, 0.4, b) * size
	strokes.append([c + Vector2(0, y1), c + Vector2(size * (0.45 if a > 0.5 else -0.45), y1 - size * 0.25)])
	strokes.append([c + Vector2(0, y2), c + Vector2(size * (-0.4 if b > 0.4 else 0.4), y2 + size * 0.2 * (1.0 if a > 0.3 else -1.0))])
	for s in strokes:
		v.draw_line(s[0], s[1], Color(style().ink, 0.75 * al), w + 2.5)
	for s in strokes:
		v.draw_line(s[0], s[1], Color(color, al), w)


## A book `w` px across one page, hanging in the air at `c`, `open` 0 shut to 1 flat: a box. Its cover is a slab in the glow,
## its two pages (bone, the left lit, the right in shade) are tilted slabs that rise from the spine toward the camera,
## each with an edge, and `lines` of text on them foreshortened. The drop shadow is the caller's.
func book(c: Vector2, w: float, open: float, colors: Array, al: float, lines := 4) -> void:
	if al <= 0.01:
		return
	var hh := w * BOOK_HALF_H
	var spread := w * clampf(open, 0.08, 1.0)
	var lift := w * BOOK_RISE * open
	var cover := Color(style().ink.lerp(colors[0], BOOK_COVER_MIX), 1.0)
	var bone: Color = style().bone
	for side: float in [-1.0, 1.0]:
		var quad := PackedVector2Array([c + Vector2(0, -hh), c + Vector2(0, hh), c + Vector2(side * spread, hh - lift),
			c + Vector2(side * spread, -hh - lift)])
		var cov := PackedVector2Array([c + Vector2(0, -hh - BOOK_RIM), c + Vector2(0, hh + BOOK_RIM),
			c + Vector2(side * (spread + BOOK_RIM), hh - lift + BOOK_RIM), c + Vector2(side * (spread + BOOK_RIM), -hh - lift - BOOK_RIM)])
		thick(cov, Vector2(0, BOOK_COVER_D), cover, al)
		var page_tone := bone if side < 0.0 else bone.lerp(shade_tone(bone), BOOK_PAGE_SHADE)
		thick(quad, Vector2(0, BOOK_PAGE_D), page_tone, al, 2.0)
		for n in lines:
			var y := -hh * 0.72 + hh * 1.44 * float(n) / maxf(lines - 1, 1)
			var x0 := side * spread * 0.14
			var x1 := side * spread * (0.86 - 0.25 * noise(n, int(side) + 7))
			v.draw_line(c + Vector2(x0, y - lift * 0.14 - BOOK_PAGE_D), c + Vector2(x1, y - lift * 0.86 - BOOK_PAGE_D),
				Color(colors[0], 0.85 * al), maxf(1.5, w * 0.05))
	v.draw_line(c + Vector2(0, -hh - 1.0), c + Vector2(0, hh + 1.0), Color(style().ink, 0.8 * al), 2.5)


## A loose page: a thin slab, a rect lying nearly flat turned `turn` round the vertical and tipped by its own spin, so
## its face and its thin edge alternate; `size` px across, text lines on its face, `al` fade.
func page(c: Vector2, size: float, turn: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var tip := lerpf(PAGE_TIP_MIN, 1.0, absf(sin(turn * PAGE_TIP_PACE)))
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.5, -0.65), Vector2(0.5, -0.65), Vector2(0.5, 0.65), Vector2(-0.5, 0.65)]:
		var q := (p * size).rotated(turn)
		pts.append(c + Vector2(q.x, q.y * tip))
	thick(pts, Vector2(0, maxf(PAGE_EDGE, size * PAGE_EDGE_SHARE)), style().bone, al, 2.0)
	for n in 2:
		var q0 := (Vector2(-0.3, -0.25 + 0.5 * n) * size).rotated(turn)
		var q1 := (Vector2(0.3, -0.25 + 0.5 * n) * size).rotated(turn)
		v.draw_line(c + Vector2(q0.x, q0.y * tip), c + Vector2(q1.x, q1.y * tip), Color(colors[0], al), 1.5)




## How far a dial's face is raised off the floor (a seal with an edge), px.
const DIAL_HEIGHT := 10.0
## How far the hands float over the dial's face.
const DIAL_HAND_UP := 3.0

## A clock dial on the floor round `c`, radius `r`, 12 ticks, hands at `hour` and `minute` (radians, 0 up).
func dial(c: Vector2, r: float, hour: float, minute: float, colors: Array, al: float, rim_w := 4.0) -> void:
	if al <= 0.01:
		return
	floor_plate(c, r, r * ArenaView.Y_SCALE, DIAL_HEIGHT, Color(style().stone_dark.lerp(colors[0], 0.3), 0.85), al)
	floor_arc(c - Vector2(0, DIAL_HEIGHT), r, 0.0, TAU, Color(colors[0], al), rim_w)
	floor_arc(c, r * 0.86, 0.0, TAU, Color(colors[1], 0.7 * al), 1.5, 2.0)
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12.0 - PI * 0.5)
		var long := 0.74 if k % 3 == 0 else 0.8
		band_line(ground(c, d * r * long), ground(c, d * r * 0.94), Color(colors[1], al), 7.0 if k % 3 == 0 else 3.0)
	var hub := c - Vector2(0, DIAL_HEIGHT + DIAL_HAND_UP)
	for hand in [[hour, 0.55, 20.0], [minute, 0.82, 13.0]]:
		var d := Vector2.from_angle(float(hand[0]) - PI * 0.5)
		solid_blade(hub, ground(hub, d * r * float(hand[1])), float(hand[2]), Color(colors[0], 1.0), al)
	_seal_wall(c - Vector2(0, DIAL_HEIGHT), r, 0.0, PI, colors[0], al, true)
	solid_ball(hub, r * 0.08, Color(colors[1], 1.0), al)


## A rune stone: a small standing slab at `foot`, `h` px tall, with a glyph glowing on its face and a shadow along the
## light. `turn` spins it round the vertical.
func rune_stone(foot: Vector2, h: float, w: float, seed: int, color: Color, al: float, turn := 0.0) -> void:
	if al <= 0.01:
		return
	cast(foot, w * 0.5, h, al)
	solid_box(foot, w, w * STONE_DEPTH, h, style().stone_dark.lerp(color, STONE_TINT), al, turn)
	glyph(foot - Vector2(0, h * STONE_FACE_AT), minf(w, h) * STONE_GLYPH, seed, color, al)


## Rune stones standing round `c` on a floor circle of radius `r`, the near ones drawn after the far ones.
func glyph_ring(c: Vector2, r: float, n: int, size: float, turn: float, color: Color, al: float, seed: int, _lift := 0.0) -> void:
	var order := []
	for k in n:
		order.append(k)
	order.sort_custom(func(a, b): return sin(turn + TAU * a / n) < sin(turn + TAU * b / n))
	for k: int in order:
		var d := Vector2.from_angle(turn + TAU * k / n)
		rune_stone(ground(c, d * r), size * STONE_H, size * STONE_W, seed + k, color, al)


## A magic circle as a built thing, not a decal (replaces ArenaView._draw_rune): a raised plate with an edge, a wall of
## glow rising from its rim (the far half behind the lines, the near half over them), a bright rim, tick marks, an inner
## ring and a star, `sides` corners for a polygon (0 none), `star_pts` for the star (0 none).
func seal_circle(c: Vector2, r: float, colors: Array, al: float, t: int, sides := 0, star_pts := 5, spin := SEAL_SPIN,
		wash_alpha := SEAL_WASH) -> void:
	if r < 4.0 or al <= 0.01:
		return
	var top := c - Vector2(0, SEAL_PLATE)
	wash(c, r * 1.1, Color(colors[0], wash_alpha * al))
	floor_plate(c, r, r * ArenaView.Y_SCALE, SEAL_PLATE, Color(style().stone_dark.lerp(colors[0], SEAL_PLATE_MIX), 0.9), al)
	_seal_wall(top, r, PI, TAU, colors[0], al, false)
	floor_arc(top, r, 0.0, TAU, Color(colors[0], al), 7.0)
	floor_arc(top, r * SEAL_INNER, 0.0, TAU, Color(colors[1], 0.9 * al), 3.0, 2.0)
	var turn := t * spin
	for k in SEAL_TICKS:
		var d := Vector2.from_angle(turn + TAU * k / SEAL_TICKS)
		var long := SEAL_TICK_LONG if k % 2 == 0 else SEAL_TICK_SHORT
		band_line(ground(top, d * r * SEAL_INNER), ground(top, d * r * long), Color(colors[1], al), 4.0, 1.0, 0.5)
	if sides >= 3:
		var poly := floor_poly(top, ngon(Vector2.ZERO, r * SEAL_POLY, sides, -turn))
		poly.append(poly[0])
		band_polyline(poly, Color(colors[1], 0.9 * al), 4.0)
	if star_pts >= 3:
		var pts := PackedVector2Array()
		var skip := 2 if star_pts >= 5 else 1
		for k in star_pts + 1:
			pts.append(ground(top, Vector2.from_angle(-turn * 2.0 + TAU * (k * skip % star_pts) / star_pts) * r * SEAL_STAR))
		band_polyline(pts, Color(colors[1], 0.95 * al), 5.0)
		v.draw_polyline(pts + PackedVector2Array(), Color(lit_tone(colors[1]), 0.5 * al), 1.0)
	_seal_wall(top, r, 0.0, PI, colors[0], al, true)


## A curtain of glow standing on the circle's line from angle a0 to a1: dense at the line, clear at the top, a lit top edge.
func _seal_wall(top: Vector2, r: float, a0: float, a1: float, color: Color, al: float, near: bool) -> void:
	var h := SEAL_WALL_H * (1.0 if near else SEAL_WALL_FAR)
	var lo := Color(color, SEAL_WALL_ALPHA * al * (1.0 if near else SEAL_WALL_FAR))
	var hi := Color(color, SEAL_WALL_TOP * al)
	var edge := PackedVector2Array()
	var prev := Vector2.ZERO
	for k in SEAL_WALL_SEGS / 2 + 1:
		var a := lerpf(a0, a1, float(k) / (SEAL_WALL_SEGS / 2))
		var p := ground(top, Vector2.from_angle(a) * r)
		edge.append(p - Vector2(0, h))
		if k > 0:
			v.draw_polygon(PackedVector2Array([prev, p, p - Vector2(0, h), prev - Vector2(0, h)]), PackedColorArray([lo, lo, hi, hi]))
		prev = p
	v.draw_polyline(edge, Color(lit_tone(color), (0.85 if near else 0.45) * al), 2.0 if near else 1.2)


## An eye: a ball of bone with an iris and a pupil on the side that faces the camera (`look` shifts them sideways, px).
func eye(c: Vector2, r: float, colors: Array, al: float, look := 0.0) -> void:
	if al <= 0.01:
		return
	solid_ball(c, r, style().bone, al)
	var at := c + Vector2(look, r * EYE_LOW)
	solid_ball(at, r * EYE_IRIS, Color(colors[0], 1.0), al, false)
	v.draw_circle(at + Vector2(0, r * 0.04), r * EYE_PUPIL, Color(style().ink, al))
	v.draw_circle(at + light_dir() * r * 0.1, r * EYE_SHINE, Color(style().bone, al))


## A star as a thing: a glowing ball with `points` blade rays in a ring parallel to the floor (an ellipse of rays), the
## far rays drawn before the ball and the near ones after, spinning with `spin`.
func star_solid(c: Vector2, r: float, points: int, spin: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var near := []
	for k in points:
		var ang := spin + TAU * k / points
		var tip := c + Vector2(cos(ang) * r * STAR_RAY, sin(ang) * r * STAR_RAY * ArenaView.Y_SCALE)
		if sin(ang) < 0.0:
			solid_blade(c, tip, r * STAR_RAY_W, Color(colors[0], 1.0), al * 0.85)
		else:
			near.append(tip)
	solid_ball(c, r * STAR_BALL, Color(colors[0], 1.0).lerp(style().bone, STAR_PALE), al)
	solid_ball(c + light_dir() * r * 0.08, r * STAR_BALL * 0.45, Color(colors[1], 1.0), al, false)
	for tip: Vector2 in near:
		solid_blade(c, tip, r * STAR_RAY_W, Color(colors[0], 1.0), al)


# --- Perspective (brief's Perspective section): floor, standing, air ---

## A contact shadow on the floor at `foot`: an inked ellipse squashed by the camera, `r` px wide.
func shadow(foot: Vector2, r: float, al: float) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	cast(foot, r, r * SHADOW_REACH, al)



## A light pool on the floor under something glowing in the air at `foot` (squashed), in the glow.
func light_pool(foot: Vector2, r: float, color: Color, al: float) -> void:
	if al <= 0.01:
		return
	v.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v.draw_circle(Vector2.ZERO, r, Color(color, POOL_ALPHA * al))
	v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(color, 0.5 * al), 2.0)
	v.draw_set_transform(Vector2.ZERO)


## A rune glyph lying on the floor (squashed with it).
func floor_glyph(c: Vector2, size: float, seed: int, color: Color, al: float, turn := 0.0) -> void:
	v.draw_set_transform_matrix(Transform2D(turn, Vector2.ZERO).scaled(Vector2(1.0, ArenaView.Y_SCALE)).translated(c))
	glyph(Vector2.ZERO, size, seed, color, al)
	v.draw_set_transform(Vector2.ZERO)


## Whether a floor point is behind the caster's feet (further up the screen): standing things there draw
## in draw_under, the rest in draw_over.
static func behind(foot: Vector2, feet: Vector2) -> bool:
	return foot.y < feet.y


# --- Specials (stage the Specials, 2026-11-13): quick, one bold named shape, sized from the data ---

## Chest height over the feet where a Special leaves the hand; the cast flourish's floor ring and glyphs.
const SP_CHEST := 44.0
const SP_FLOURISH_R := 44.0
const SP_FLOURISH_GLYPHS := 4
const SP_FLOURISH_GLYPH := 14.0
## Ticks a hit ring stays and how far it grows (share of the hit radius).
const SP_HIT_TICKS := 18
const SP_HIT_R := 50.0
## Every motif's size is drawn this much larger, and its fill leans this far from ink to the run's colour.
## The hit ring's band width and height, and the share of its life the hit flash lasts.
const SP_HIT_WAVE_W := 14.0
const SP_HIT_WAVE_H := 10.0
const SP_HIT_FLASH_U := 0.4
const SP_MOTIF_BOOST := 2.2
const SP_MOTIF_FILL := 0.9
## A motif's drop shadow strength, and a shadow's reach (share of its radius).
const SP_MOTIF_SHADOW := 0.8
const SHADOW_REACH := 0.9


## A regular polygon of `n` corners round `c`, radius `r`, turned `turn`.
static func ngon(c: Vector2, r: float, n: int, turn: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		pts.append(c + Vector2.from_angle(turn + TAU * k / n) * r)
	return pts


## The chest point of the run's caster.
func sp_chest(run: Dictionary) -> Vector2:
	return to_screen(run.pos) - Vector2(0, SP_CHEST)


## Screen direction a live projectile flies (the aim assist's vector when it has one).
func sp_dir(p: ProjectileState) -> Vector2:
	if p.dir != Vector2i.ZERO:
		return v._screen_vector(p.dir).normalized()
	return screen_dir(p.facing).normalized()


## The cast flourish through the startup: a small rune ring on the floor under the caster that spins in.
func sp_flourish(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if ended(run) or int(run.at) >= a.startup:
		return
	var u := startup_share(run)
	var r := SP_FLOURISH_R * (0.4 + 0.6 * ease_out(u))
	var col := Color(run.colors[0], al * (0.4 + 0.6 * u))
	solid_ring(feet, r, 4.0, Color(run.colors[0], 1.0), col.a)
	floor_arc(feet, r * 0.6, u * TAU, u * TAU + PI * 1.4, Color(run.colors[1], al * u), 2.0, 2.0)
	for k in count(SP_FLOURISH_GLYPHS):
		var ang := TAU * k / SP_FLOURISH_GLYPHS + u * PI
		floor_glyph(ground(feet, Vector2.from_angle(ang) * r), SP_FLOURISH_GLYPH, int(run.seed) + k, col, al * u)


## A ring on the floor where the Skill first hit, for a moment (the shape on the hit).
func sp_hit_ring(run: Dictionary, al: float, size: float) -> void:
	if int(run.hit_tick) < 0:
		return
	var u := float(tick() - int(run.hit_tick)) / SP_HIT_TICKS
	if u > 1.0:
		return
	var at := to_screen(run.hit_pos)
	var r := size * (0.5 + 0.5 * ease_out(u))
	floor_wave(at, r, SP_HIT_WAVE_W, SP_HIT_WAVE_H, Color(run.colors[0], 1.0), al * (1.0 - u))
	if u < SP_HIT_FLASH_U:
		var fl := 1.0 - u / SP_HIT_FLASH_U
		facet(at - Vector2(0, SP_CHEST * 0.7), size * 0.5 * (0.6 + 0.4 * fl), Color(run.colors[0], 0.5 * al * fl))
		solid_ball(at - Vector2(0, SP_CHEST * 0.7), size * 0.2 * fl, Color(run.colors[1], 1.0), al * fl, false)
	floor_arc(at, r * 0.55, 0.0, TAU, Color(run.colors[1], al * (1.0 - u)), 2.0, 2.0)


## Share (0 to 1) of a live projectile's life that is left, 1 for none.
static func life_left(p: ProjectileState) -> float:
	if p.action == null or p.action.projectile == null:
		return 1.0
	return clampf(float(p.ticks_left) / maxf(float(p.action.projectile.lifetime), 1.0), 0.0, 1.0)


## A small named motif at `c` (screen), `size` px, pointing along `d`, in [glow, core]; `t` animates it. Every one is a
## solid (balls, blades, spikes, slabs, a lathe funnel) with a drop shadow at its ground point.
## Kinds: orb, glyph, ink, missile, spark, card, lance, wall, funnel, mote, shard, wasp, page, tome, leaf,
## thorn, icicle (the last two stand with their foot at `c`).
func sp_motif(kind: StringName, c: Vector2, size: float, d: Vector2, colors: Array, al: float, t: int, seed: int) -> void:
	if al <= 0.01:
		return
	size *= SP_MOTIF_BOOST
	var ink: Color = style().ink
	var fill := Color(ink.lerp(colors[0], SP_MOTIF_FILL), 1.0)
	var glow := Color(colors[0], 1.0)
	var side := d.orthogonal()
	# The floor under it: a standing thorn or icicle casts along the light, the rest drop a shadow.
	if kind == &"thorn" or kind == &"icicle":
		cast(c, size * 0.5, size * 2.4, al)
	else:
		drop_shadow(c + Vector2(0, SP_CHEST), SP_CHEST, size * 1.2, al * SP_MOTIF_SHADOW)
	match kind:
		&"orb":
			facet(c, size * 1.5, Color(colors[0], 0.25 * al))
			solid_ball(c, size, fill, al)
			solid_ball(c + light_dir() * size * 0.1, size * 0.45, Color(colors[1], 1.0), al, false)
		&"glyph":
			# A rune tablet: a slab turning on its foot with the glyph on its face.
			var foot := c + Vector2(0, size * 0.8)
			solid_box(foot, size * 1.5, size * 0.5, size * 1.6, fill, al, t * 0.15)
			glyph(c, size * 0.9, seed, Color(colors[1], al), al)
		&"ink":
			solid_ball(c, size * 0.8, Color(ink.lerp(colors[0], 0.25), 1.0), al)
			solid_ball(c - d * size * 1.4, size * 0.4, glow, al)
			solid_ball(c - d * size * 2.1 + side * size * 0.3, size * 0.3, glow, al)
		&"missile":
			solid_blade(c - d * size * 1.0, c + d * size * 1.8, size * 1.1, fill, al)
			solid_ball(c - d * size * 0.9, size * 0.45, Color(colors[1], 1.0), al, false)
		&"spark":
			bolt(c - d * size * 2.6, c + d * size * 0.4, Color(colors[1], al), 3.0, seed + t / 2)
			solid_ball(c, size * 0.7, glow, al)
		&"card":
			page(c, size * 2.0, t * 0.35 + seed, colors, al)
		&"lance":
			solid_blade(c - d * size * 1.6, c + d * size * 2.8, size * 0.9, fill, al)
			v.draw_line(c - d * size * 1.2, c + d * size * 2.2, Color(colors[1], al), 2.0)
		&"wall":
			# Three slabs standing in a plane across the way, turned with it.
			for k in 3:
				var foot := c - d * size * 0.7 * k + Vector2(0, size * 0.9)
				var h := size * (1.7 - 0.2 * k)
				var local := PackedVector2Array([Vector2(-size * 1.4, 0), Vector2(size * 1.4, 0), Vector2(size * 1.1, -h), Vector2(-size * 1.1, -h)])
				inked_thick(turned(foot, d, local), Color(colors[0].lerp(ink, 0.15 * k), al * (1.0 - 0.3 * k)), 3.0)
		&"funnel":
			var tip := c + Vector2(0, size * 1.4)
			solid_lathe(tip, [Vector2(size * 0.12, 0.0), Vector2(size * 0.45, size * 1.1), Vector2(size * 1.0, size * 2.4)], fill, al,
				Vector2.ZERO, 0.0, true, true)
			solid_ball(tip, size * 0.35, Color(colors[1], 1.0), al, false)
		&"mote":
			solid_rock(c, size * 0.9, seed, glow.lerp(style().bone, 0.2), al)
			solid_ball(c + Vector2(0, size * 0.1), size * 0.4, Color(colors[1], 1.0), al, false)
		&"shard":
			var rot := Vector2.from_angle(t * 0.1 + seed)
			solid_blade(c - rot * size * 1.4, c + rot * size * 1.4, size * 0.9, colors[0].lerp(style().bone, 0.4), al)
		&"wasp":
			var j := Vector2(noise(seed, t / 3) - 0.5, noise(seed, t / 3 + 9) - 0.5) * size * 0.8
			var b := c + j
			for s in [-1.0, 1.0]:
				solid_blade(b, b + Vector2(s * size * 1.1, -size * 0.8), size * 0.5, Color(style().bone, 0.75), al)
			solid_ball(b + Vector2(0, size * 0.4), size * 0.55, Color(colors[1], 1.0), al)
			solid_ball(b - Vector2(0, size * 0.2), size * 0.42, Color(ink, 1.0), al)
		&"page":
			page(c, size * 2.0, t * 0.2 + seed, colors, al)
		&"tome":
			book(c, size * 1.7, 0.75 + 0.25 * sin(t * 0.3), colors, al, 3)
		&"leaf":
			page_leaf(c, size, t * 0.25 + seed, colors, al)
		&"thorn":
			solid_spike(c, size * 2.2, size * 0.8, fill, al, size * 0.2)
		&"icicle":
			solid_spike(c, size * 2.6, size * 1.0, colors[0].lerp(style().bone, 0.45), al)


## A leaf: a thin pointed slab that tumbles (turned round the vertical, tipped by its own spin).
func page_leaf(c: Vector2, size: float, spin: float, colors: Array, al: float) -> void:
	var tip := lerpf(PAGE_TIP_MIN, 1.0, absf(sin(spin * PAGE_TIP_PACE)))
	var e := Vector2.from_angle(spin) * size * 1.2
	var n := Vector2.from_angle(spin + PI * 0.5) * size * 0.45
	var pts := PackedVector2Array()
	for p: Vector2 in [-e, -n, e, n]:
		pts.append(c + Vector2(p.x, p.y * tip))
	thick(pts, Vector2(0, PAGE_EDGE), Color(colors[0], 1.0), al, 2.0)
	v.draw_line(pts[0], pts[2], Color(colors[1], al), 1.5)


## A tongue of fire standing at `base` as a volume: three solid spikes, the dark outer flame, a mid one and a pale core,
## swaying with the tick, a glow round its foot and a shadow along the light. Never taller than FLAME_TALL.
func flame(base: Vector2, size: float, colors: Array, al: float, seed: int) -> void:
	size = minf(size, FLAME_TALL)
	if size < 1.0 or al <= 0.01:
		return
	var tt := tick() + seed * 7
	var height := size * (FLAME_BASE_H + 0.2 * sin(tt * 0.45 + seed * 1.7))
	var sway := sin(tt * 0.3 + seed) * size * FLAME_SWAY
	cast(base, size * 0.3, height * 0.8, al * 0.6)
	var layers := [[1.0, Color(colors[0], 1.0)], [0.68, Color(colors[0], 1.0).lerp(colors[1], 0.55)], [0.38, Color(colors[1], 1.0).lightened(0.35)]]
	for layer in layers:
		var k: float = layer[0]
		solid_spike(base, height * (0.55 + 0.45 * k), size * FLAME_WIDTH * k, layer[1], al * FLAME_ALPHA, sway * k)


## A rune tablet hanging in the air at `c` (a glyph on a small standing slab, turning on its foot): what a rune in the air is.
func rune_tablet(c: Vector2, size: float, seed: int, color: Color, al: float, turn := 0.0) -> void:
	if al <= 0.01 or size < 2.0:
		return
	solid_box(c + Vector2(0, size * STONE_FACE_AT * 1.4), size, size * STONE_DEPTH, size * 1.4,
		style().stone_dark.lerp(color, STONE_TINT), al, turn)
	glyph(c, size * STONE_GLYPH, seed, color, al)


## A tube of light from `from` to `to`, `w` wide, lying in the air: a shaded underside, the body in the glow, a lit top and a
## core in the second colour; with `drop` px it has its shadow on the floor that far under it.
func light_tube(from: Vector2, to: Vector2, w: float, base: Color, core: Color, al: float, drop := 0.0) -> void:
	if from.distance_to(to) < 2.0 or al <= 0.01:
		return
	var n := (to - from).normalized().orthogonal()
	var h := w * 0.5
	if drop > 0.0:
		var down := Vector2(0, drop)
		var sn := n * h * ArenaView.Y_SCALE
		v.draw_colored_polygon(PackedVector2Array([from + down + sn, to + down + sn, to + down - sn, from + down - sn]),
			Color(style().ink, TUBE_SHADOW * al))
	var under := Vector2(0, w * TUBE_UNDER)
	var top := Vector2(0, -w * TUBE_TOP)
	v.draw_colored_polygon(PackedVector2Array([from + n * h + under, to + n * h + under, to - n * h + under, from - n * h + under]),
		Color(shade_tone(base), al))
	inked(PackedVector2Array([from + n * h, to + n * h, to - n * h, from - n * h]), Color(base, 0.95 * al), 3.0)
	v.draw_colored_polygon(PackedVector2Array([from + n * h * 0.6 + top, to + n * h * 0.6 + top, to - n * h * 0.6 + top, from - n * h * 0.6 + top]),
		Color(lit_tone(base), 0.9 * al))
	v.draw_colored_polygon(PackedVector2Array([from + n * h * TUBE_CORE, to + n * h * TUBE_CORE, to - n * h * TUBE_CORE, from - n * h * TUBE_CORE]),
		Color(core, al))


## A chain of balls from `from` to `to` that thin out (a vine, an ember trail): `n` balls, the first `r0` px, the last `r1`.
func ball_chain(from: Vector2, to: Vector2, n: int, r0: float, r1: float, base: Color, al: float) -> void:
	for k in n:
		var u := float(k) / maxf(n - 1, 1)
		solid_ball(from.lerp(to, u), lerpf(r0, r1, u), base, al * lerpf(0.55, 1.0, u), false)


## An upright ring standing at `foot` in the plane across the way `dir` (a door, a hoop): `h` tall, as wide as the way
## shows it, `width` px of band, a back rim a little behind and a front rim, a glow filling it, a shadow along the light.
func upright_ring(foot: Vector2, dir: Vector2, h: float, w_share: float, width: float, color: Color, glow: Color, al: float) -> void:
	if al <= 0.01 or h < 2.0:
		return
	var sp := turn_span(dir)
	# Never edge on: a ring across a sideways way keeps at least this much of its width on the screen.
	sp.x = signf(sp.x) * maxf(absf(sp.x), RING_MIN_WIDTH) if sp.x != 0.0 else RING_MIN_WIDTH
	var c := foot - Vector2(0, h * 0.5)
	var back := PackedVector2Array()
	var front := PackedVector2Array()
	for q in RING_PTS + 1:
		var t := TAU * q / RING_PTS
		var off := sp * cos(t) * h * 0.5 * w_share + Vector2(0, sin(t) * h * 0.5)
		back.append(c + off - dir * RING_BACK)
		front.append(c + off + dir * RING_BACK)
	cast(foot, h * 0.25, h, al)
	v.draw_colored_polygon(front, Color(glow, glow.a * al))
	v.draw_polyline(back, Color(style().ink, 0.7 * al), width + 3.0)
	v.draw_polyline(back, Color(shade_tone(color), al), width)
	v.draw_polyline(front, Color(style().ink, 0.7 * al), width + 3.0)
	v.draw_polyline(front, Color(color, al), width)
	v.draw_polyline(front, Color(lit_tone(color), 0.7 * al), maxf(1.0, width * 0.3))


const FLAME_CONE_STEPS := 9


## A burning tail behind a falling thing at `head`: three nested jagged cones tapering back along `-along`, `r` wide at the
## head, `tail` long, with a few embers; the outer one inked.
func flame_cone(head: Vector2, along: Vector2, r: float, tail: float, colors: Array, al: float, seed: int) -> void:
	# The burning tail: three nested flame cones tapering back from the stone, jagged edges, then a few embers.
	var side0 := along.orthogonal()
	for layer in 3:
		var k := 1.0 - 0.3 * layer
		var col := Color(colors[0], 1.0).lerp(colors[1], 0.35 * layer).lerp(style().bone, 0.15 * layer)
		var pts := PackedVector2Array([head + side0 * r * k])
		for q in range(1, FLAME_CONE_STEPS):
			var u := float(q) / FLAME_CONE_STEPS
			var wob := (noise(seed + layer, q + tick() / 3) - 0.5) * r * 0.5
			pts.append(head - along * tail * u * k + side0 * (r * k * (1.0 - u) + wob))
		pts.append(head - along * tail * k)
		for q in range(FLAME_CONE_STEPS - 1, 0, -1):
			var u := float(q) / FLAME_CONE_STEPS
			var wob := (noise(seed + layer + 5, q + tick() / 3) - 0.5) * r * 0.5
			pts.append(head - along * tail * u * k - side0 * (r * k * (1.0 - u) + wob))
		pts.append(head - side0 * r * k)
		if layer == 0:
			inked(pts, Color(col, 0.92 * al), 3.0)
		else:
			v.draw_colored_polygon(pts, Color(col, 0.95 * al))
	for q in 4:
		var u := 0.2 + 0.2 * q
		solid_ball(head - along * tail * u + side0 * (noise(seed + q, 7) - 0.5) * r * 1.6, r * 0.14, Color(colors[1], 1.0), al, false)
