class_name SkillStage
extends StageSolids
## A Skill stage (stage every Skill, 2026-11-12, project files specs/skill-stages-all.md): the whole look of a
## Skill, its before (the gather through its startup), its peak (its active frames) and its after (what is
## left once it is done), drawn in place of the shared cast mark, strike shape, area shape and aftermath.
## Read this file and one example stage (constellation_stage.gd is the plainest) before writing a stage;
## the guide is scripts/game/stages/README.md. The solids (ball, pillar, spike, rock, ring, pit, crack, cast,
## drop_shadow, lob, thick...) are in stage_solids.gd, the depth kit this class extends (README: Depth kit).
##
## A stage is one file `scripts/game/stages/<name>_stage.gd` that extends SkillStage, declares
## `const LOOK := &"<look>"` and overrides the hooks it needs. It is registered in its group file
## (`stages/group_<group>.gd`: its STAGES entry, look -> preload of the file) and every Skill that uses it
## (follow-ups included) is a SKILLS entry there (id -> look). SuperStages, the dispatcher, keeps one run per
## fighter and calls the hooks; one instance of a stage serves every run of its look, so a stage keeps no
## state of its own: everything about a run is in the `run` dictionary.
##
## The run (filled by the dispatcher; `start` may add keys of its own):
##   look, action (the ActionData now running, a follow-up once the chain moves on), at (ticks into it),
##   start (sim tick the run began), part_start (ticks into the chain the current action began), origin and
##   pos (Vector2i sim positions: where it began, where the caster is), facing, colors ([glow, core] from
##   SkillShapes.colors_of), archetype (SkillShapes.archetype_of), element (EffectLooks.element), rung
##   (ImpactWeight.rung), hits (the Skill's hits: its rehits over its active frames, at least 1), reach (an
##   area's true radius in px, 0 without one), seed (0..996), ended (sim tick it ended, -1 while running),
##   hit_tick and hit_pos (its first hit, -1 / origin before), target and target_pos (-1 / origin unless
##   `start` sets them, e.g. with `prey`), hit (the HitShape of the action now running: where it can hit),
##   shot_pos / shot_live / shot_seen (the run's projectile: where it is, whether it is alive, whether there
##   was one). Place and size by the hit: `hit_center`, `hit_radius`, `hit_far`, `hit_half`, `hit_spot`.
##
## One stage for several Skills: take every size that should differ from the run, never from the Skill's
## id. The colours already follow the element and archetype; scale by the rung and count by the hits, e.g.
##   const SPIKES_PER_HIT := 3
##   const HEIGHT_BY_RUNG := {3: 60.0, 4: 90.0, 5: 130.0}
##   func draw_under(run, f, feet, al):
##       var n := count(SPIKES_PER_HIT * int(run.hits))
##       var h: float = HEIGHT_BY_RUNG.get(int(run.rung), 90.0)
##       ...  # draw n spikes h tall in run.colors, out to run.reach
## then map each Skill to the look in the group's SKILLS ({&"stone_spikes": &"spires", &"ice_spires":
## &"spires"}): Stone Spikes draws brown and short, Ice Spires blue and tall, from one file. Two Supers of one
## archetype must still not look the same: give the second its own stage when the data alone does not set
## them apart.
##
## Rules: view only (the sim, hitboxes, damage, frame data and gameplay .tres never change); every size and
## time a named constant or from the run; deterministic from sim ticks (`tick()`, `noise()`, never randf or
## engine time); Reduced effects (`reduced()`) keeps the shapes and drops washes, camera moves and decals
## (`wash` and the after floor already obey it); colours from the run or ArenaView.STYLE; ink outlined, flat,
## bold, never a white starburst; cap what it draws (`count`, `DRAW_CAP`).

## A whole fade in this many ticks at the end of an after.
const AFTER_FADE := 40
## Ticks an after stays when a stage does not say (`after_ticks`).
const AFTER_TICKS_DEFAULT := 60
## The most pieces (polygons, lines, arcs) one run of a stage may draw in a frame, unless the stage sets its
## own `draw_cap`; tests read it. With more than CROWD_RUNS runs alive at once, `count` halves decorative
## counts, so a horde of casters does not multiply the cost.
const DRAW_CAP := 400
const CROWD_RUNS := 3
## A contact shadow's flattening (on top of Y_SCALE) and darkness; a light pool's wash, its ring's size (share
## of the pool) and the ring's opacity.
const CONTACT_SHADOW_SQUASH := 0.45
const CONTACT_SHADOW_ALPHA := 0.5
const LIGHT_POOL_WASH := 0.22
const LIGHT_POOL_RING := 0.8
const LIGHT_POOL_RING_ALPHA := 0.55
## A `facet` at least this opaque and this big (px) is drawn as a solid ball; the rest are glows.
const FACET_SOLID_ALPHA := 0.8
const FACET_SOLID_R := 5.0
## The floor ring's soft band behind it (share of the width, alpha) and the core line's alpha.
const RING_BAND := 2.4
const RING_BAND_ALPHA := 0.18
const RING_CORE_ALPHA := 0.6
## A star's shaded half (and its highlight's size, share of its heart) and a knife's blade width and facets.
const STAR_SHINE := 0.45
const KNIFE_WIDTH := 0.16
## Shards: the shaded half of a wedge, and a standing part's shadow size (share of its height, width).
const STAND_SHADOW_WIDTH := 0.3

## Set by the dispatcher each frame: more than CROWD_RUNS runs are alive.
var crowded := false


# --- Hooks (override what the stage needs; all view only) ---

## Ticks the after stays once the Skill (and its chain) is over; 0 for none.
func after_ticks() -> int:
	return AFTER_TICKS_DEFAULT


## The most pieces one run draws in a frame (see DRAW_CAP); a stage that draws more says so here.
func draw_cap() -> int:
	return DRAW_CAP


## A run begins (the chain's first action, or a fresh cast): add keys to `run`, e.g. a target with `prey`.
func start(_run: Dictionary, _sim: CombatSim, _i: int, _f: FighterState) -> void:
	pass


## Under the caster's body (over the Super beat's dim) while the run is on: floor marks, the back of walls.
func draw_under(_run: Dictionary, _f: FighterState, _feet: Vector2, _al: float) -> void:
	pass


## Over the caster's body while the run is on: pieces in front of it (the front of a wall, a held prop).
func draw_over(_run: Dictionary, _f: FighterState, _feet: Vector2, _al: float) -> void:
	pass


## After the run has ended, under every fighter: decals left on the floor (not called with Reduced effects).
func draw_after_floor(_run: Dictionary, _al: float) -> void:
	pass


## Over everything (after projectiles), while running and through the after: sky pieces, falling things.
func draw_air(_run: Dictionary, _al: float) -> void:
	pass


## Under every fighter while the run is on (drawn with the floor, before any body): floor marks at a spot
## away from the caster, such as a target's ring or a reticle on the ground, that must never cover a fighter
## standing behind them.
func draw_floor(_run: Dictionary, _al: float) -> void:
	pass


## Standing parts (upright things with a foot on the floor away from the caster: a funnel, a cross, a column
## at a target's spot) sorted by depth against every fighter: call `stand(foot, drawer)` for each here. Called
## once a frame before the fighters are drawn, while running and through the after.
func standing(_run: Dictionary, _al: float) -> void:
	pass


## Whether the shared projectile look (its head, trail, area shape, sky strike and end burst) still draws over
## the projectiles this stage's Skills spawn. The default hides it: the stage draws its own picture at each
## projectile. A stage that draws THROUGH the live projectiles and wants the generic head as well, or draws
## nothing where a projectile is, returns true so the player still sees where it is.
func keep_projectiles() -> bool:
	return false


## How much of the caster's body shows (1.0 whole) while the run is on.
func body_alpha(_run: Dictionary, _f: FighterState) -> float:
	return 1.0


## The afterimages the caster leaves this tick while its Skill moves it ({} for none), for
## CharacterPainter.rush_ghost: {color, every, most, life}. `colors` is the Skill's [glow, core].
func ghost(_f: FighterState, _colors: Array) -> Dictionary:
	return {}


# --- Reading the run, the data and the settings ---

## The sim tick now.
func tick() -> int:
	return v.sim.tick


## Ticks since the run began (the whole chain).
func run_tick(run: Dictionary) -> int:
	return v.sim.tick - int(run.start)


## Whether the run's Skill is over (its after is playing).
func ended(run: Dictionary) -> bool:
	return int(run.ended) >= 0


## 0 to 1 through the startup of the run's current action (the gather).
func startup_share(run: Dictionary) -> float:
	var a: ActionData = run.action
	return clampf(float(int(run.at) + 1) / maxf(a.startup, 1.0), 0.0, 1.0)


## Whether Settings > Display > Reduced effects is on (keep shapes, drop washes, camera moves and decals).
func reduced() -> bool:
	return ViewSettings.reduced_effects_on()


## The share of opacity players' staging is drawn at (SkillStaging.TELEGRAPH_YIELD, 0.4, while a boss
## telegraphs). The dispatcher already folds it into each hook's `al`; use it for anything drawn elsewhere.
func yield_share() -> float:
	return v._stage.yield_share


## How many of `n` decorative pieces to draw: all of them, half while crowded. Never use it for pieces whose
## index sets a time or place that matters (a star that lands on a hit).
func count(n: int) -> int:
	return maxi(1, n / 2) if crowded else n


## [glow, core] of an action used by `stats` (archetype accent for physical Skills, else the element's).
static func colors_of(a: ActionData, stats: FighterStats) -> Array:
	return SkillShapes.colors_of(a, stats)


## The archetype of an action (its requirements, else its caster): &"barbarian" ... &"" for none.
static func archetype_of(a: ActionData, stats: FighterStats = null) -> StringName:
	return SkillShapes.archetype_of(a, stats)


## The rung of an action (3 Special, 4 Super, 5 big Super; ImpactWeight).
static func rung_of(a: ActionData) -> int:
	return ImpactWeight.rung(a)


## A colour of the art style by name, e.g. style().ink, style().grace, style().type_colors(&"holy").
static func style() -> ArtStyle:
	return ArenaView.STYLE


# --- Easing and noise ---

## Ease out (fast then settling), u clamped to 0..1.
static func ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


## Ease in (slow then fast), u clamped to 0..1.
static func ease_in(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u


## A fixed number 0..1 for two ints: deterministic noise (positions, sizes, turns).
func noise(a: int, b: int) -> float:
	return v._hash(a, b)


# --- Where things are on screen ---

## Screen point of a sim position (feet).
func to_screen(p: Vector2i) -> Vector2:
	return v.to_screen(p)


## A floor offset from `center` squashed by the camera (Y_SCALE): `ground(feet, dir * r)`.
func ground(center: Vector2, offset: Vector2) -> Vector2:
	return v._ground(center, offset)


## The screen direction a facing points (unit).
func screen_dir(facing: int) -> Vector2:
	return v._screen_dir(facing)


## The height of a fighter's head over its feet (px).
func head_top(f: FighterState) -> float:
	return v._head_top(f)


# --- Where the Skill hits (HitShape; the dispatcher keeps `run.hit` and the run's projectile) ---
# The rule (2026-11-15): a picture lands where the blow lands and is as big as what it hits. Place by
# `hit_center`, size by `hit_radius` / `hit_far` / `hit_half`, and pull any prey or "spot ahead" through
# `hit_spot` before drawing there. tools/hit_look_audit.gd measures every Skill against it.

## The run's hit shape (HitShape: kind, radius, ahead, near, far, half, travel, burst).
func hit(run: Dictionary) -> Dictionary:
	return run.get("hit", HitShape.none())


## The run's facing as a floor unit vector.
func hit_dir(run: Dictionary) -> Vector2:
	return (Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE).normalized()


## Whether the hit is a circle round the caster (an area, a rain, an orbit).
func hit_round_caster(run: Dictionary) -> bool:
	return int(hit(run).kind) in [HitShape.Kind.AREA, HitShape.Kind.RAIN, HitShape.Kind.ORBIT]


## The screen point of the hit's centre now: the caster's feet for an area round it, the middle of a box, the
## run's projectile while there is or was one (a zone where it lies, a shot where it flies), else where it will
## appear.
func hit_center(run: Dictionary) -> Vector2:
	var shape := hit(run)
	if int(shape.kind) in [HitShape.Kind.SHOT, HitShape.Kind.ZONE, HitShape.Kind.SEEK] and bool(run.get("shot_seen", false)):
		return to_screen(run.shot_pos)
	return ground(to_screen(run.pos), HitShape.center(shape, hit_dir(run)))


## The radius of the hit's circle in px (an area's, a zone's, a shot's, a burst's when it is larger), half the
## length of a box; `fallback` when the Skill hits nothing (a buff).
func hit_radius(run: Dictionary, fallback := 0.0) -> float:
	var shape := hit(run)
	if int(shape.kind) == HitShape.Kind.NONE:
		return fallback
	return maxf(float(shape.radius), float(shape.burst))


## How far in front of the caster the hit reaches (px, a shot's whole flight), and its half width.
func hit_far(run: Dictionary, fallback := 0.0) -> float:
	var shape := hit(run)
	return fallback if int(shape.kind) == HitShape.Kind.NONE else float(shape.far)


func hit_half(run: Dictionary, fallback := 0.0) -> float:
	var shape := hit(run)
	return fallback if int(shape.kind) == HitShape.Kind.NONE else float(shape.half)


## A sim position pulled into the hit: where a picture aimed at `world` (a prey, a spot ahead) may land at
## most. A prey the Skill can reach keeps its place; one it cannot is not flown to.
func hit_spot_world(run: Dictionary, world: Vector2i) -> Vector2i:
	var shape := hit(run)
	if int(shape.kind) == HitShape.Kind.NONE:
		return world
	var at := Vector2(world - run.pos) / CombatSim.UNITS_PER_PX
	return run.pos + Vector2i(HitShape.clamp(shape, at, hit_dir(run)) * CombatSim.UNITS_PER_PX)


## The same on screen.
func hit_spot(run: Dictionary, world: Vector2i) -> Vector2:
	return to_screen(hit_spot_world(run, world))


## The run's live projectiles (every one its fighter owns that an action of the chain fired).
func hit_shots(run: Dictionary) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	for p in v.sim.projectiles:
		if p.owner == int(run.fighter) and p.action != null and p.action.id in run.chain:
			out.append(p)
	return out


## The nearest hostile fighter within `within_px` of fighter i, those in front first; -1 for none.
func prey(sim: CombatSim, i: int, f: FighterState, within_px: float) -> int:
	var best := -1
	var best_d := INF
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	for j in sim.fighters.size():
		var g := sim.fighters[j]
		if j == i or g.status == FighterState.Status.KO or not sim.hostile(f, g):
			continue
		var d := Vector2(g.pos - f.pos) / CombatSim.UNITS_PER_PX
		if d.length() > within_px:
			continue
		var score: float = d.length() + (0.0 if d.dot(dir) >= 0.0 else float(within_px))
		if score < best_d:
			best_d = score
			best = j
	return best


# --- Drawing: primitives (all through the view, so they land in the right layer) ---

## A filled polygon with an ink outline `width` px.
func inked(pts: PackedVector2Array, fill: Color, width := 3.0) -> void:
	v._inked(pts, fill, width)


## A faceted disc (a glow or a heart). An opaque one of any size is a solid ball (shaded crescent, rim light,
## highlight, no ink: an orb); a see-through or tiny one stays the view's flat faceted disc (a glow).
func facet(c: Vector2, r: float, color: Color) -> void:
	if color.a >= FACET_SOLID_ALPHA and r >= FACET_SOLID_R:
		solid_ball(c, r, color, 1.0, false)
	else:
		v._facet(c, r, color)


## An arc from..to (radians) of radius r round c, in screen space (wrap in a floor transform for the floor).
func arc(c: Vector2, r: float, from: float, to: float, color: Color, width: float, points := 24) -> void:
	v._arc(c, r, from, to, points, color, width)


## A line with an ink band under it: ink `width + ink_extra` at `ink_alpha`, then the colour at `width`.
func band_line(a: Vector2, b: Vector2, color: Color, width: float, ink_extra := 3.0, ink_alpha := 0.7) -> void:
	v.draw_line(a, b, Color(ArenaView.STYLE.ink, ink_alpha * color.a), width + ink_extra)
	v.draw_line(a, b, color, width)


## A polyline with an ink band under it (as band_line).
func band_polyline(pts: PackedVector2Array, color: Color, width: float, ink_extra := 3.0, ink_alpha := 0.7) -> void:
	if pts.size() < 2:
		return
	v.draw_polyline(pts, Color(ArenaView.STYLE.ink, ink_alpha * color.a), width + ink_extra)
	v.draw_polyline(pts, color, width)


## A floor circle's arc from..to (radians) round `feet`, inked band then colour (squashed by Y_SCALE).
func floor_arc(feet: Vector2, r: float, from: float, to: float, color: Color, width: float, ink_extra := 4.0) -> void:
	v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._arc(Vector2.ZERO, r, from, to, 32, Color(ArenaView.STYLE.ink, 0.7 * color.a), width + ink_extra)
	v._arc(Vector2.ZERO, r, from, to, 32, color, width)
	v.draw_set_transform(Vector2.ZERO)


## An inked ring on the floor in [glow, core] colours: a soft band, the far half thin and dim, the near half
## thick and bright with a lit edge and an inner shade (`solid_ring`), a core line on the near half.
func ring(center: Vector2, r: float, colors: Array, al: float, width := 3.0) -> void:
	if al <= 0.01 or r < 1.0:
		return
	if not reduced():
		v.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, maxf(r - width * RING_BAND * 0.5, 1.0), 0.0, TAU, 48, Color(colors[0], RING_BAND_ALPHA * al), width * RING_BAND)
		v.draw_set_transform(Vector2.ZERO)
	solid_ring(center, r, width, Color(colors[0], 1.0), al)
	var near := _ell_arc(center, r, r * ArenaView.Y_SCALE, 0.0, PI, int(clampf(r * RING_SIDES_PER_PX, 6.0, 24.0)))
	v.draw_polyline(near, Color(colors[1], RING_CORE_ALPHA * al), maxf(width * 0.4, 1.0))


## The inked ring at an area's true reach (gameplay: never grows); nothing without an area.
func reach_ring(feet: Vector2, run: Dictionary, al: float) -> void:
	if float(run.reach) > 0.0:
		ring(feet, float(run.reach), run.colors, al, 3.0)


## A soft wash on the floor (no ink); none with Reduced effects.
func wash(center: Vector2, radius: float, color: Color) -> void:
	if reduced():
		return
	v.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(radius, color)
	v.draw_set_transform(Vector2.ZERO)


## A jagged bolt from a to b (seeded, so it holds still for a tick).
func bolt(a: Vector2, b: Vector2, color: Color, width: float, seed: int) -> void:
	v._draw_bolt(a, b, color, width, seed)


## Lights the scene (SceneLight) at `spot` for a moment: call once, on the tick something flares.
func light(spot: Vector2, radius: float, color: Color) -> void:
	v.note_light(v, spot, radius, color)


# --- Drawing: the three spaces (floor, standing, air; specs/stage-group-brief.md "Perspective") ---

## Queues an upright part whose foot is the screen point `foot`: `drawer` (no arguments) is called in depth
## order with the fighters and props, so it stands behind a fighter further down the screen and in front of
## one further up. Call it from `standing`; draw with the usual helpers inside `drawer`. With a `height` the
## part is `height` px tall (and `half_width` wide, by default a share of the height): a shadow is cast along
## the one light under it first.
func stand(foot: Vector2, drawer: Callable, height := 0.0, half_width := 0.0) -> void:
	if height > 0.0:
		var w := half_width if half_width > 0.0 else height * STAND_SHADOW_WIDTH
		var inner := drawer
		drawer = func() -> void:
			cast(foot, w, height)
			inner.call()
	v._supers.queue_stand(foot, drawer)


## A contact shadow: a squashed ink ellipse `r` px wide at a standing part's foot (kept with Reduced effects).
## With a `height` (px the part stands over the floor) it is a cast shadow along the one light instead.
func contact_shadow(foot: Vector2, r: float, al: float, height := 0.0) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	if height > 0.0:
		cast(foot, r, height, al)
		return
	v.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE * CONTACT_SHADOW_SQUASH))
	v._facet(Vector2.ZERO, r, Color(ArenaView.STYLE.ink, CONTACT_SHADOW_ALPHA * al))
	v.draw_set_transform(Vector2.ZERO)


## A light pool on the floor under something in the air: a soft wash (none with Reduced effects) and a thin
## squashed ring that stays, so the eye can place the thing over its floor point.
func light_pool(foot: Vector2, r: float, color: Color, al: float) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	wash(foot, r, Color(color, LIGHT_POOL_WASH * al))
	floor_arc(foot, r * LIGHT_POOL_RING, 0.0, TAU, Color(color, LIGHT_POOL_RING_ALPHA * al), 2.0, 2.0)


# --- Drawing: shared motifs ---

## A star of `points` points, inked, filled with `fill` and a pale heart.
func star(c: Vector2, r: float, points: int, fill: Color, heart: Color, turn: float, ink_w := 3.0) -> void:
	var pts := PackedVector2Array()
	for k in points * 2:
		var ang := turn + TAU * k / (points * 2) - PI * 0.5
		pts.append(c + Vector2.from_angle(ang) * (r if k % 2 == 0 else r * 0.42))
	var cut := PackedVector2Array([c - Vector2(r, 0) * 3.0 + Vector2(0, r * 0.0), c + Vector2(r, 0) * 3.0,
		c + Vector2(r, 0) * 3.0 + Vector2(0, r * 3.0), c - Vector2(r, 0) * 3.0 + Vector2(0, r * 3.0)])
	v._inked(pts, fill, ink_w)
	for part in Geometry2D.intersect_polygons(pts, cut):
		if part.size() >= 3:
			v.draw_colored_polygon(part, shade_tone(fill))
	v._facet(c, r * 0.28, heart)
	solid_ball(c + light_dir() * r * 0.06, r * 0.28 * STAR_SHINE, Color(_st().bone, 0.8 * fill.a), 1.0, false)


## A crescent (a lune) of radius `r` bulging toward `dir`; `body` is its width at the middle (share of r);
## `squash` flattens it onto the floor (ArenaView.Y_SCALE). Returns the outline to fill or stroke.
static func lune(c: Vector2, r: float, dir: Vector2, body: float, squash := 1.0) -> PackedVector2Array:
	var perp := dir.orthogonal()
	var pts := PackedVector2Array()
	var steps := 14
	for k in steps + 1:
		var phi := -PI * 0.5 + PI * k / steps
		var p := dir * cos(phi) + perp * sin(phi)
		pts.append(c + Vector2(p.x, p.y * squash) * r)
	for k in range(steps, -1, -1):
		var phi := -PI * 0.5 + PI * k / steps
		var p := dir * cos(phi) * (1.0 - 2.0 * body) + perp * sin(phi)
		pts.append(c + Vector2(p.x, p.y * squash) * r)
	return pts


## A knife: an inked blade pointing along `dir`, a short guard and a wrapped grip; `flying` adds a streak.
func knife(tip_at: Vector2, dir: Vector2, length: float, colors: Array, al: float, flying: bool) -> void:
	if al <= 0.01:
		return
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var w := length * KNIFE_WIDTH
	var tip := tip_at
	var base := tip - dir * length * 0.65
	var bone := Color(ArenaView.STYLE.bone, al)
	var ink_w := maxf(2.0, length * 0.07)
	# Two facets along the ridge: the one toward the light lit, the other shaded.
	var a_lit := light_dir().dot(side) >= 0.0
	v.draw_colored_polygon(PackedVector2Array([tip, base + side * w, base - dir * 2.0]), lit_tone(bone) if a_lit else shade_tone(bone))
	v.draw_colored_polygon(PackedVector2Array([tip, base - dir * 2.0, base - side * w]), shade_tone(bone) if a_lit else lit_tone(bone))
	var blade := PackedVector2Array([tip, base + side * w, base - dir * 2.0, base - side * w, tip])
	v.draw_polyline(blade, Color(ArenaView.STYLE.ink, 0.85 * al), ink_w)
	v.draw_line(tip, base, Color(colors[0], 0.8 * al), maxf(1.5, length * 0.05))
	v.draw_line(base + side * w * 1.5, base - side * w * 1.5, Color(ArenaView.STYLE.ink, al), maxf(3.0, length * 0.1))
	v.draw_line(base, base - dir * length * 0.35, Color(ArenaView.STYLE.ink, al), maxf(4.0, length * 0.16))
	v.draw_line(base, base - dir * length * 0.35, Color(colors[0], al), maxf(2.0, length * 0.09))
	if flying:
		v.draw_line(base - dir * length * 0.4, base - dir * length * 1.4, Color(colors[1], 0.5 * al), 2.0)


## Shards of a broken disc of radius `face` round `feet` flying out (u 0 to 1) and lying on the floor (u 1):
## `pieces` wedges out to `reach` times the face, leaping `lift` px, each `size` times the face; a brass edge
## (ArtStyle grace), the glow behind it, a broken inner edge.
func shards(feet: Vector2, face: float, colors: Array, u: float, al: float, pieces: int, reach: float,
		lift: float, size_share: float) -> void:
	var e := ease_out(u)
	for k in pieces:
		var mid := TAU * (k + 0.5) / pieces - PI * 0.5
		var dir := Vector2.from_angle(mid)
		var dist := face * (0.55 + (reach - 0.55) * e) * (0.9 + 0.2 * v._hash(k, 41))
		var at: Vector2 = v._ground(feet, dir * dist) - Vector2(0, lift * sin(PI * u) * (0.6 + 0.4 * v._hash(k, 43)))
		var size := face * size_share * (0.8 + 0.4 * v._hash(k, 45))
		var spin := mid + PI * 0.5 + u * 5.0 * (1.0 if k % 2 == 0 else -1.0)
		var squash := ArenaView.Y_SCALE if u >= 1.0 else 1.0
		var along := Vector2(cos(spin), sin(spin) * squash)
		var inward := Vector2(cos(spin + PI * 0.5), sin(spin + PI * 0.5) * squash)
		var outer_a := at - along * size * 0.5
		var outer_b := at + along * size * 0.5
		var pts := PackedVector2Array([outer_a, outer_b, at + along * size * 0.3 + inward * size * 0.42,
			at + inward * size * (0.2 + 0.25 * v._hash(k, 47)), at - along * size * 0.32 + inward * size * 0.45])
		var tone := Color(ArenaView.STYLE.ink.lerp(colors[0], 0.6), 0.92 * al)
		# Two facets: split from the middle of the outer edge to the inner notch; the one toward the light lit.
		var mid_edge := (outer_a + outer_b) * 0.5
		var left_f := PackedVector2Array([outer_a, mid_edge, pts[3], pts[4]])
		var right_f := PackedVector2Array([mid_edge, outer_b, pts[2], pts[3]])
		var left_lit := light_dir().dot(((left_f[0] + left_f[3]) * 0.5) - ((right_f[1] + right_f[2]) * 0.5)) >= 0.0
		v.draw_colored_polygon(left_f, lit_tone(tone) if left_lit else shade_tone(tone))
		v.draw_colored_polygon(right_f, shade_tone(tone) if left_lit else lit_tone(tone))
		var ring_pts := pts.duplicate()
		ring_pts.append(pts[0])
		v.draw_polyline(ring_pts, Color(ArenaView.STYLE.ink, 0.85 * tone.a), 2.5)
		v.draw_line(outer_a, outer_b, Color(ArenaView.STYLE.grace, al), maxf(3.0, size * 0.16))
		v.draw_line(outer_a.lerp(outer_b, 0.4), outer_a.lerp(outer_b, 0.4) + inward * size * 0.25,
			Color(colors[1], al), 2.0)


## The parts of the arc from..to on the front (sin >= 0, nearer the camera) or back half of a floor circle:
## draw the back half in draw_under and the front half in draw_over, so a wall wraps round the body.
static func halves(from: float, to: float, front: bool) -> Array:
	var out := []
	var steps := 12
	var open := false
	var start := 0.0
	for n in steps + 1:
		var ang := lerpf(from, to, float(n) / steps)
		var want := (sin(ang) >= 0.0) == front
		if want and not open:
			open = true
			start = ang
		elif not want and open:
			out.append([start, ang])
			open = false
	if open:
		out.append([start, to])
	return out
