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

## Beast silhouettes on a 2 by 2 box, facing right, y down (the emblem a summon leaps out as). Eyes in EYES.
const BEASTS := {
	&"owl": [Vector2(-0.35, -0.95), Vector2(-0.2, -0.7), Vector2(0.2, -0.7), Vector2(0.35, -0.95), Vector2(0.45, -0.5),
		Vector2(1.0, -0.65), Vector2(0.85, -0.1), Vector2(0.45, 0.2), Vector2(0.35, 0.7), Vector2(0.0, 0.92),
		Vector2(-0.35, 0.7), Vector2(-0.45, 0.2), Vector2(-0.85, -0.1), Vector2(-1.0, -0.65), Vector2(-0.45, -0.5)],
	&"wolf": [Vector2(1.0, -0.35), Vector2(0.75, -0.55), Vector2(0.62, -0.88), Vector2(0.5, -0.55), Vector2(0.2, -0.4),
		Vector2(-0.5, -0.35), Vector2(-1.0, -0.72), Vector2(-0.7, -0.25), Vector2(-0.6, 0.1), Vector2(-0.92, 0.52),
		Vector2(-0.6, 0.45), Vector2(-0.35, 0.1), Vector2(0.25, 0.1), Vector2(0.55, 0.52), Vector2(0.72, 0.45),
		Vector2(0.55, 0.0), Vector2(0.75, -0.15)],
	&"bear": [Vector2(0.95, -0.1), Vector2(0.85, -0.45), Vector2(0.72, -0.6), Vector2(0.62, -0.78), Vector2(0.45, -0.62),
		Vector2(0.1, -0.78), Vector2(-0.5, -0.72), Vector2(-0.88, -0.4), Vector2(-0.92, 0.1), Vector2(-0.8, 0.62),
		Vector2(-0.52, 0.62), Vector2(-0.48, 0.25), Vector2(0.2, 0.25), Vector2(0.3, 0.62), Vector2(0.58, 0.62),
		Vector2(0.55, 0.1), Vector2(0.8, 0.05)],
	&"cat": [Vector2(1.0, -0.3), Vector2(0.86, -0.5), Vector2(0.84, -0.78), Vector2(0.7, -0.56), Vector2(0.55, -0.6),
		Vector2(0.5, -0.4), Vector2(-0.4, -0.3), Vector2(-0.8, -0.5), Vector2(-1.0, -0.98), Vector2(-0.86, -0.4),
		Vector2(-0.6, 0.0), Vector2(-0.76, 0.52), Vector2(-0.55, 0.52), Vector2(-0.4, 0.1), Vector2(0.3, 0.05),
		Vector2(0.45, 0.52), Vector2(0.64, 0.52), Vector2(0.55, 0.0), Vector2(0.8, -0.15)],
	&"raven": [Vector2(1.0, -0.05), Vector2(0.7, -0.2), Vector2(0.55, -0.35), Vector2(0.3, -0.25), Vector2(0.0, -0.98),
		Vector2(-0.22, -0.9), Vector2(-0.1, -0.3), Vector2(-0.5, -0.25), Vector2(-1.0, -0.1), Vector2(-0.55, 0.05),
		Vector2(-0.95, 0.32), Vector2(-0.4, 0.2), Vector2(0.2, 0.15), Vector2(0.55, 0.05)],
	&"serpent": [Vector2(0.0, 1.0), Vector2(-0.32, 0.4), Vector2(-0.25, -0.2), Vector2(0.0, -0.6), Vector2(0.35, -0.82),
		Vector2(1.0, -0.72), Vector2(0.9, -0.52), Vector2(0.55, -0.5), Vector2(0.95, -0.36), Vector2(0.4, -0.3),
		Vector2(0.15, -0.1), Vector2(0.15, 0.4), Vector2(0.38, 1.0)],
	&"dragon": [Vector2(1.0, -0.2), Vector2(0.8, -0.45), Vector2(0.55, -0.35), Vector2(0.35, -0.2), Vector2(0.3, -0.55),
		Vector2(0.1, -1.0), Vector2(-0.1, -0.6), Vector2(-0.35, -0.95), Vector2(-0.45, -0.45), Vector2(-0.82, -0.75),
		Vector2(-0.6, -0.2), Vector2(-0.4, 0.0), Vector2(-0.75, 0.25), Vector2(-1.0, 0.62), Vector2(-0.5, 0.35),
		Vector2(-0.15, 0.3), Vector2(0.2, 0.35), Vector2(0.15, 0.68), Vector2(0.35, 0.4), Vector2(0.45, 0.1),
		Vector2(0.75, -0.1)],
	&"phoenix": [Vector2(0.92, -0.4), Vector2(0.65, -0.45), Vector2(0.45, -0.3), Vector2(0.15, -1.0), Vector2(0.05, -0.35),
		Vector2(-0.2, -0.95), Vector2(-0.15, -0.25), Vector2(-0.2, 0.1), Vector2(-0.7, 0.4), Vector2(-1.0, 0.95),
		Vector2(-0.55, 0.55), Vector2(-0.65, 0.95), Vector2(-0.3, 0.5), Vector2(-0.2, 0.95), Vector2(0.0, 0.35),
		Vector2(0.35, 0.05), Vector2(0.6, -0.2)],
}
const EYES := {
	&"owl": [Vector2(-0.17, -0.45), Vector2(0.17, -0.45)],
	&"wolf": [Vector2(0.68, -0.42)],
	&"bear": [Vector2(0.72, -0.38)],
	&"cat": [Vector2(0.78, -0.42)],
	&"raven": [Vector2(0.62, -0.22)],
	&"serpent": [Vector2(0.45, -0.65)],
	&"dragon": [Vector2(0.78, -0.32)],
	&"phoenix": [Vector2(0.68, -0.38)],
}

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


## A beast emblem `size` px from its centre to its edge, facing `dir_x` (1 right, -1 left), in [glow, core].
func beast(kind: StringName, c: Vector2, size: float, dir_x: float, colors: Array, al: float, turn := 0.0) -> void:
	if al <= 0.01 or not BEASTS.has(kind):
		return
	var pts := PackedVector2Array()
	for p: Vector2 in BEASTS[kind]:
		pts.append(c + Vector2(p.x * dir_x, p.y).rotated(turn) * size)
	var ink: Color = style().ink
	facet(c, size * 0.9, Color(colors[0], 0.22 * al))
	inked_thick(pts, Color(ink.lerp(colors[0], BEAST_DARK), 0.95 * al), BEAST_INK)
	var rim := pts.duplicate()
	rim.append(pts[0])
	v.draw_polyline(rim, Color(colors[0], al), 3.0)
	for e: Vector2 in EYES.get(kind, []):
		facet(c + Vector2(e.x * dir_x, e.y).rotated(turn) * size, maxf(2.5, size * BEAST_EYE), Color(colors[1], al))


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


## An open book seen from the front at `c`, `w` px across one page, `open` 0 shut to 1 flat, its cover in the
## glow and its pages bone; `lines` of text on each page.
func book(c: Vector2, w: float, open: float, colors: Array, al: float, lines := 4) -> void:
	if al <= 0.01:
		return
	var h := w * 1.25
	var spread := w * clampf(open, 0.05, 1.0)
	var lift := h * 0.08 * open
	var cover_l := PackedVector2Array([c + Vector2(0, -h * 0.5 - 3), c + Vector2(0, h * 0.5 + 3),
		c + Vector2(-spread - 5, h * 0.5 - lift + 3), c + Vector2(-spread - 5, -h * 0.5 - lift - 3)])
	var cover_r := PackedVector2Array([c + Vector2(0, -h * 0.5 - 3), c + Vector2(0, h * 0.5 + 3),
		c + Vector2(spread + 5, h * 0.5 - lift + 3), c + Vector2(spread + 5, -h * 0.5 - lift - 3)])
	var cover := Color(style().ink.lerp(colors[0], 0.55), al)
	inked_thick(cover_l, cover, 3.0)
	inked_thick(cover_r, cover, 3.0)
	for side: float in [-1.0, 1.0]:
		var page := PackedVector2Array([c + Vector2(0, -h * 0.5), c + Vector2(0, h * 0.5),
			c + Vector2(side * spread, h * 0.5 - lift), c + Vector2(side * spread, -h * 0.5 - lift)])
		inked_thick(page, Color(style().bone, al), 2.0)
		for n in lines:
			var y := -h * 0.36 + h * 0.72 * float(n) / maxf(lines - 1, 1)
			var x0 := side * spread * 0.15
			var x1 := side * spread * (0.85 - 0.25 * noise(n, int(side) + 7))
			v.draw_line(c + Vector2(x0, y - lift * absf(x0) / maxf(spread, 1.0)),
				c + Vector2(x1, y - lift * absf(x1) / maxf(spread, 1.0)), Color(colors[0], 0.85 * al), maxf(1.5, w * 0.05))


## A loose page (a small inked card) at `c`, `size` px, turned `turn`, with two text lines.
func page(c: Vector2, size: float, turn: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var x := Vector2.from_angle(turn) * size * 0.5
	var y := Vector2.from_angle(turn + PI * 0.5) * size * 0.65
	inked_thick(PackedVector2Array([c - x - y, c + x - y, c + x + y, c - x + y]), Color(style().bone, al), 2.0)
	for n in 2:
		var o := y * (-0.4 + 0.5 * n)
		v.draw_line(c - x * 0.6 + o, c + x * 0.6 + o, Color(colors[0], al), 1.5)


## How far a dial's face is raised off the floor (a seal with an edge), px.
const DIAL_HEIGHT := 4.0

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
		band_line(ground(c, d * r * long), ground(c, d * r * 0.94), Color(colors[1], al), 4.0 if k % 3 == 0 else 2.0)
	for hand in [[hour, 0.55, 13.0], [minute, 0.82, 8.0]]:
		var d := Vector2.from_angle(float(hand[0]) - PI * 0.5)
		band_line(c, ground(c, d * r * float(hand[1])), Color(colors[0], al), float(hand[2]), 4.0, 0.8)
	facet(c, r * 0.07, Color(colors[1], al))


## A floor circle of `n` rune glyphs standing round `c` at radius r (an upright ring of letters).
func glyph_ring(c: Vector2, r: float, n: int, size: float, turn: float, color: Color, al: float, seed: int, lift := 0.0) -> void:
	for k in n:
		var d := Vector2.from_angle(turn + TAU * k / n)
		glyph(ground(c, d * r) - Vector2(0, lift), size, seed + k, color, al)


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
const SP_MOTIF_BOOST := 1.5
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
	floor_arc(feet, r, 0.0, TAU, col, 3.0)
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
	floor_arc(at, r, 0.0, TAU, Color(run.colors[0], al * (1.0 - u)), 4.0)
	floor_arc(at, r * 0.55, 0.0, TAU, Color(run.colors[1], al * (1.0 - u)), 2.0, 2.0)


## Share (0 to 1) of a live projectile's life that is left, 1 for none.
static func life_left(p: ProjectileState) -> float:
	if p.action == null or p.action.projectile == null:
		return 1.0
	return clampf(float(p.ticks_left) / maxf(float(p.action.projectile.lifetime), 1.0), 0.0, 1.0)


## A small named motif at `c` (screen), `size` px, pointing along `d`, in [glow, core]; `t` animates it.
## Kinds: orb, glyph, ink, missile, spark, card, lance, wall, funnel, mote, shard, wasp, page, tome, leaf,
## thorn, icicle (the last two stand with their foot at `c`).
func sp_motif(kind: StringName, c: Vector2, size: float, d: Vector2, colors: Array, al: float, t: int, seed: int) -> void:
	if al <= 0.01:
		return
	size *= SP_MOTIF_BOOST
	var ink: Color = style().ink
	var fill := Color(ink.lerp(colors[0], SP_MOTIF_FILL), al)
	var side := d.orthogonal()
	# The floor under it: a standing thorn or icicle casts along the light, the rest drop a shadow.
	if kind == &"thorn" or kind == &"icicle":
		cast(c, size * 0.5, size * 2.4, al)
	else:
		drop_shadow(c + Vector2(0, SP_CHEST), SP_CHEST, size * 1.2, al * SP_MOTIF_SHADOW)
	match kind:
		&"orb":
			facet(c, size * 1.5, Color(colors[0], 0.25 * al))
			solid_ball(c, size, fill)
			facet(c + light_dir() * size * 0.1, size * 0.45, Color(colors[1], al))
		&"glyph":
			inked_thick(ngon(c, size, 4, t * 0.15), fill, 3.0)
			glyph(c, size * 1.1, seed, Color(colors[1], al), al)
		&"ink":
			var pts := PackedVector2Array()
			for k in 7:
				pts.append(c + Vector2.from_angle(TAU * k / 7.0) * size * (0.7 + 0.5 * noise(seed, k)))
			inked_thick(pts, Color(ink.lerp(colors[0], 0.25), al), 3.0)
			facet(c - d * size * 1.4, size * 0.35, Color(colors[0], al))
			facet(c - d * size * 2.1 + side * size * 0.3, size * 0.25, Color(colors[0], al))
		&"missile":
			inked_thick(PackedVector2Array([c + d * size * 1.8, c + side * size * 0.5 - d * size * 0.4, c - d * size * 1.0,
				c - side * size * 0.5 - d * size * 0.4]), fill, 3.0)
			facet(c, size * 0.4, Color(colors[1], al))
		&"spark":
			bolt(c - d * size * 2.6, c + d * size * 0.4, Color(colors[1], al), 3.0, seed + t / 2)
			facet(c, size * 0.7, Color(colors[0], al))
		&"card":
			var x := Vector2.from_angle(t * 0.35) * size
			var y := Vector2.from_angle(t * 0.35 + PI * 0.5) * size * 1.3
			inked_thick(PackedVector2Array([c - x - y, c + x - y, c + x + y, c - x + y]), Color(style().bone, al), 2.5)
			glyph(c, size * 0.9, seed, Color(colors[0], al), al)
		&"lance":
			inked_thick(PackedVector2Array([c + d * size * 2.8, c + side * size * 0.45, c - d * size * 1.6, c - side * size * 0.45]), fill, 3.0)
			v.draw_line(c - d * size * 1.4, c + d * size * 2.4, Color(colors[1], al), 2.0)
		&"wall":
			for k in 3:
				inked_thick(lune(c - d * size * 0.7 * k, size * 1.6, d, 0.22), Color(colors[0].lerp(ink, 0.15 * k), al * (1.0 - 0.3 * k)), 3.0)
		&"funnel":
			inked_thick(PackedVector2Array([c + Vector2(-size * 0.9, -size), c + Vector2(size * 0.9, -size), c + Vector2(0, size * 1.3)]), fill, 3.0)
			facet(c + Vector2(0, size * 1.3), size * 0.4, Color(colors[1], al))
		&"mote":
			inked_thick(PackedVector2Array([c + Vector2(0, -size * 1.5), c + Vector2(size * 0.8, 0), c + Vector2(0, size * 0.7),
				c + Vector2(-size * 0.8, 0)]), Color(colors[0], al), 3.0)
			facet(c + Vector2(0, size * 0.1), size * 0.45, Color(colors[1], al))
		&"shard":
			var rot := t * 0.1 + seed
			var pts2 := PackedVector2Array()
			for p: Vector2 in [Vector2(0, -1.4), Vector2(0.7, 0), Vector2(0, 1.4), Vector2(-0.7, 0)]:
				pts2.append(c + (p * size).rotated(sin(rot) * 0.5))
			inked_thick(pts2, Color(colors[0].lerp(style().bone, 0.4), al), 2.5)
		&"wasp":
			var j := Vector2(noise(seed, t / 3) - 0.5, noise(seed, t / 3 + 9) - 0.5) * size * 0.8
			var b := c + j
			for s in [-1.0, 1.0]:
				inked_thick(ngon(b + Vector2(s * size * 0.6, -size * 0.7), size * 0.5, 5, 0.0), Color(style().bone, 0.7 * al), 1.5)
			inked_thick(ngon(b, size * 0.7, 6, 0.0), Color(colors[1], al), 2.5)
			v.draw_line(b + Vector2(-size * 0.3, 0), b + Vector2(size * 0.3, 0), Color(ink, al), 2.0)
		&"page":
			page(c, size * 2.0, t * 0.2 + seed, colors, al)
		&"tome":
			book(c, size * 1.3, 0.2 + 0.1 * sin(t * 0.2), colors, al, 3)
		&"leaf":
			var ang := t * 0.25 + seed
			var e := Vector2.from_angle(ang) * size * 1.2
			var n := Vector2.from_angle(ang + PI * 0.5) * size * 0.45
			inked_thick(PackedVector2Array([c - e, c - n, c + e, c + n]), Color(colors[0], al), 2.0)
			v.draw_line(c - e, c + e, Color(colors[1], al), 1.5)
		&"thorn":
			inked_thick(PackedVector2Array([c + Vector2(-size * 0.4, 0), c + Vector2(size * 0.1, -size * 2.2), c + Vector2(size * 0.4, 0)]), fill, 2.5)
		&"icicle":
			inked_thick(PackedVector2Array([c + Vector2(-size * 0.5, 0), c + Vector2(0, -size * 2.6), c + Vector2(size * 0.5, 0)]),
				Color(colors[0].lerp(style().bone, 0.45), al), 2.5)
			v.draw_line(c + Vector2(-size * 0.1, -size * 0.2), c + Vector2(0, -size * 2.0), Color(style().bone, al), 1.5)
