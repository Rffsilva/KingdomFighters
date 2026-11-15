class_name ImpactFx
extends RefCounted
## The impact ladder's look (impact pass, 2026-11-11; spec specs/impact-pass.md, "Effects"): how a
## hit of each rung (ImpactWeight) bursts, the scar it leaves on the floor, the inked arc a melee
## swing leaves behind its weapon's tip, and a Super's gather ring and release. View only: it reads
## the sim and draws on the ArenaView's canvas through the view's own helpers (`_facet`, `_arc`,
## `_draw_flame`, `_draw_floor_crack`, ...). Nothing here uses engine time or unseeded randomness:
## every scattered piece is placed by `v._hash` of its index and a seed fixed at its birth.
##
## The ladder, as it reads on screen:
##   1 Combo hit     the star and floor ring every hit had before the ladder, and a few chips
##   2 Ender, Unique  + a streak shot along the blow and a ring over the floor
##   3 Special        + the element's own detonation, dust, a scar on the floor
##   4 Super          + a big inked shockwave, radial speed lines, debris arcing out and falling
##   5 big Super      all of it larger, and a second ring that leaves late
## Rungs 1 and 2 stay cheap (a handful of single polygons); Survivor runs throw hundreds of them.

## Caps, so a crowd never costs more than this (oldest first out).
## Live impacts: past it, the oldest small one (rung 1 or 2) is dropped first.
const MAX_IMPACTS := 48
## Scars on the floor at once.
const MAX_SCARS := 10
## Swing arcs drawn in one frame, and samples (ticks) kept per arc.
const MAX_TRAILS := 24
const TRAIL_SAMPLES := 10
## Super gather rings and releases alive at once.
const MAX_RELEASES := 6
## Hits of one move on one target: the later ones draw at most this rung (a multi-hit move bursts in
## full once). Without the move's serial (a projectile still flying after its caster moved on), hits
## of the same move this close together count as the same cast.
const REPEAT_RUNG := 2
const REPEAT_WINDOW := 60
const MAX_FIRST_HITS := 64

# --- The burst ---
## Rungs 1 and 2: the star a hit has always had (radius at the hit and how much it grows over its
## life, before the rung's burst scale), and the floor ring under it. The ladder lifts the top, never
## the bottom: a Combo hit keeps the presence it had before the impact pass.
const STAR_RADIUS := 10.0
const STAR_GROW := 14.0
const STAR_POINTS := 6
const SMALL_RING_ALPHA := 0.55
## How far the chips fly (px before the burst scale) and how fast they fall.
const CHIP_FLY := 34.0
const CHIP_FALL := 46.0
## Rung 2 and up: the jagged burst's radius before the rung's burst scale, its points per rung,
## how deep its notches cut, and when it pops (share of the life) and starts drawing in.
const BURST_RADIUS := 22.0
const BURST_POINTS := [0, 6, 9, 12, 14]
const BURST_WAIST := 0.42
const BURST_POP := 0.1
const BURST_HOLD := 0.35
## Rung 2's streak along the blow: its length, width and the two thinner ones beside it.
const STREAK_LENGTH := 58.0
const STREAK_WIDTH := 9.0
const STREAK_SIDE_TURN := 0.42
## Rung 3's dust: puffs, how far they roll.
const DUST_PUFFS := 6
const DUST_REACH := 46.0
## Rung 4: the shockwave's ink and band widths, speed lines and debris.
const SHOCK_INK := 9.0
const SHOCK_BAND := 5.0
const SPEED_LINES := 12
const SPEED_LINE_LENGTH := 40.0
const SPEED_LINE_WIDTH := 3.5
const DEBRIS := 8
const DEBRIS_THROW := 70.0
const DEBRIS_HEIGHT := 70.0
## Rung 5: when the second ring leaves (share of the burst's life).
const SECOND_RING_AT := 0.3

# --- Element detonations (rung 3 and up) ---
const FIRE_FLAMES := 7
const FIRE_EMBERS := 10
const ICE_SHARDS := 10
const BOLT_FORKS := 5
const LEAVES := 9
const SPLINTERS := 7
const PILLAR_HEIGHT := 150.0
const CHUNKS := 6

# --- Scars ---
## Size of a scar at rung 3 (px), grown by the rung's ring scale; share of its life it fades over.
const SCAR_RADIUS := 26.0
const SCAR_FADE := 0.4
const SCAR_CRACKS := 5
## A scar's lit lip, so it reads on a dark floor (the Crypt's): broken arcs of pale stone over an ink
## edge, how much of the element's color they take, and the embers glowing round it early in its life.
const SCAR_LIP_ARCS := 5
const SCAR_LIP_TINT := 0.35
const SCAR_LIP_ALPHA := 0.9
const SCAR_LIP_WIDTH := 2.0
const SCAR_EMBERS := 6
const SCAR_EMBER_LIFE := 0.5

# --- Swing arcs ---
## Sub-steps between two samples (rung 1 and 2, then higher rungs): the arc turns around the grip.
const TRAIL_STEPS_SMALL := 4
const TRAIL_STEPS := 6
## The arc's samples are cut finer the more the weapon turned between two ticks (radians a sub-step).
const TRAIL_TURN_STEP := 0.12
const TRAIL_MAX_STEPS := 16
## From rung 3: a narrow glowing band inside the arc, this share of the way from the tip to the grip,
## and how bright it is at the tip's edge. Rungs 1 and 2 draw the inked line alone (never a filled fan).
const TRAIL_DEPTH := 0.22
const TRAIL_BODY_ALPHA := 0.45
## How much wider the arc's ink band is than its color band.
const TRAIL_INK := 3.0
## The arc turns around a point this share of the head's height above the feet (the shoulder).
const TRAIL_PIVOT := 0.6

# --- Super gather and release ---
const GATHER_FACETS := [14, 20]
const GATHER_REACH := 120.0
const GATHER_END := 14.0
const GATHER_TURN := 1.6
const RISE_ROCKS := 8
const RISE_HEIGHT := 56.0
const RELEASE_LIFE := 20
const RELEASE_REACH := 150.0
## The caster's rim light in the Super beat: how much of the element's core and how far it sits out.
const BEAT_RIM_ALPHA := 0.95
const BEAT_RIM_SPREAD := 2.4

# --- A staged Skill's hits (stage every Skill, 2026-11-12, requirement 4) ---
## The stage owns the peak (SuperStages): on a staged Skill's hits the shared burst and speed lines draw at
## STAGED_BURST_SCALE of their size and the floor rings at STAGED_RING_SCALE of their reach, in the Skill's own
## colours (ArenaView marks the impact `staged`), and the white core, its flash star, the white speed lines and
## the glow's white heart (EffectGlow) take the Skill's glow colour at STAGED_CORE_ALPHA; its light and glow
## shrink with it (ArenaView.impact_size). A staged Super's release ring and facets draw at
## STAGED_RELEASE_ALPHA.
const STAGED_BURST_SCALE := 0.6
const STAGED_RING_SCALE := 0.7
const STAGED_CORE_ALPHA := 0.45
const STAGED_RELEASE_ALPHA := 0.5

const ArenaView := preload("res://scripts/game/arena_view.gd")

var v: ArenaView
var scars: Array[Dictionary] = []
## Per fighter: {"serial", "rung", "colors", "pts": [[grip, tip, tick], ...]} relative to the feet.
var trails := {}
## Per fighter: {"serial", "rung", "colors", "released"}: a Super being gathered.
var gathers := {}
var releases: Array[Dictionary] = []
## "attacker:target": {"id", "serial", "tick"} of the last hit, to tell a multi-hit move's later hits.
var first_hits := {}


func _init(view: ArenaView) -> void:
	v = view


func clear() -> void:
	scars.clear()
	trails.clear()
	gathers.clear()
	releases.clear()
	first_hits.clear()


func _reduced() -> bool:
	return ViewSettings.reduced_effects_on()


## How many of `n` pieces to draw: half with Reduced effects.
func _count(n: int) -> int:
	return maxi(1, n / 2) if _reduced() else n


# --- Each sim step ---

## Ages scars and releases, and follows every fighter's Super: the gather while it starts, the
## release on its first active frame.
func step(sim: CombatSim) -> void:
	for s in scars:
		s.age += 1
	scars = scars.filter(func(s): return s.age < s.life)
	for r in releases:
		r.age += 1
	releases = releases.filter(func(r): return r.age < RELEASE_LIFE)
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var g: Dictionary = gathers.get(i, {})
		var supering := f.status == FighterState.Status.ACTION and f.action != null \
			and f.action.is_gauge_move and f.action.super_cost > 0
		if not supering:
			gathers.erase(i)
			continue
		if g.is_empty() or g.serial != f.action_serial:
			g = {"serial": f.action_serial, "rung": ImpactWeight.rung(f.action), "released": false,
				"colors": SkillShapes.colors_of(f.action, f.stats), "staged": SuperStages.owns(f.action),
				"cap": _tell_cap(sim, f)}
			gathers[i] = g
		if not g.released and f.phase() != FighterState.Phase.STARTUP:
			g.released = true
			releases.append({"pos": f.pos, "rung": g.rung, "colors": g.colors, "age": 0, "who": i,
				"staged": g.get("staged", false), "cap": g.get("cap", RELEASE_REACH)})
			if releases.size() > MAX_RELEASES:
				releases.pop_front()


## The rung a hit is drawn at: its own on the move's first hit on that target, at most REPEAT_RUNG on
## the move's later hits (multi-hit Skills and Supers burst, scar and release in full once).
func look_rung(sim: CombatSim, e: Dictionary, attacker: FighterState, rung: int) -> int:
	var key := "%d:%d" % [int(e.attacker), int(e.target)]
	var id: StringName = e.get("action", &"")
	var serial := attacker.action_serial if attacker.action != null and attacker.action.id == id else -1
	var last: Dictionary = first_hits.get(key, {})
	var repeat := false
	if not last.is_empty() and last.id == id:
		if serial >= 0 and int(last.serial) >= 0:
			repeat = int(last.serial) == serial
		else:
			repeat = sim.tick - int(last.tick) <= REPEAT_WINDOW
	if first_hits.size() >= MAX_FIRST_HITS and not first_hits.has(key):
		first_hits.clear()
	first_hits[key] = {"id": id, "serial": serial if serial >= 0 else int(last.get("serial", -1)), "tick": sim.tick}
	return mini(rung, REPEAT_RUNG) if repeat else rung


## Keeps the impact list under its cap: drops the oldest small impact first.
func cap_impacts(impacts: Array[Dictionary]) -> void:
	while impacts.size() > MAX_IMPACTS:
		var drop := 0
		for k in impacts.size():
			if int(impacts[k].get("rung", 1)) <= ImpactWeight.RUNG_ENDER:
				drop = k
				break
		impacts.remove_at(drop)


## A blow of rung 3 or more leaves a scar where it landed.
func add_scar(pos: Vector2i, type: StringName, rung: int, facing: int) -> void:
	var seconds := ImpactWeight.scar_seconds(rung)
	if seconds <= 0.0:
		return
	scars.append({"pos": pos, "type": type, "rung": rung, "age": 0, "life": int(seconds * 60.0),
		"seed": (pos.x / 7 + pos.y / 13 + rung) % 997, "facing": facing})
	if scars.size() > MAX_SCARS:
		scars.pop_front()


## A Skill's aftermath (SkillStaging, skill look pass 2026-11-12): when its active frames end, a decal where
## it struck that lingers by rung (ImpactWeight.AFTERMATH_SECONDS). It shares the scars' list and cap; a scar
## laid close by moments before is kept longer instead of doubled. None with Reduced effects.
func add_aftermath(pos: Vector2i, type: StringName, rung: int, facing: int, tick: int) -> void:
	var seconds := ImpactWeight.aftermath_seconds(rung, _reduced())
	if seconds <= 0.0:
		return
	var life := int(seconds * 60.0)
	var near := float(SkillStaging.AFTERMATH_MERGE_PX * CombatSim.UNITS_PER_PX)
	for s in scars:
		if int(s.age) <= SkillStaging.AFTERMATH_MERGE_TICKS and Vector2(s.pos - pos).length() <= near:
			s.life = maxi(int(s.life), int(s.age) + life)
			s.rung = maxi(int(s.rung), rung)
			if type == &"poison":
				s.type = type
			return
	scars.append({"pos": pos, "type": type, "rung": rung, "age": 0, "life": life,
		"seed": (pos.x / 7 + pos.y / 13 + rung + tick) % 997, "facing": facing})
	if scars.size() > MAX_SCARS:
		scars.pop_front()


# --- The burst of one impact ---

## Draws one impact, `im` from ArenaView._impacts, at `ground` (its floor point) and `center` (chest).
func draw_impact(im: Dictionary, ground: Vector2, center: Vector2) -> void:
	var rung: int = im.get("rung", ImpactWeight.RUNG_ENDER if im.big else ImpactWeight.RUNG_COMBO)
	var life := float(im.get("life", ImpactWeight.life_ticks(rung)))
	var t := clampf(float(im.age) / life, 0.0, 1.0)
	var alpha := 1.0 - t
	var staged: bool = im.get("staged", false)
	var size := ImpactWeight.burst_scale(rung) * float(im.get("scale", 1.0)) * (STAGED_BURST_SCALE if staged else 1.0)
	var reach := ImpactWeight.ring_scale(rung) * float(im.get("scale", 1.0)) * (STAGED_RING_SCALE if staged else 1.0)
	var colors: Array = im.get("colors", ArenaView.STYLE.type_colors(im.type))
	# The white of the core: the Skill's own core, quieter, on a staged Skill's hits.
	var core: Color = Color(colors[0], STAGED_CORE_ALPHA) if staged else ArenaView.STYLE.flash
	var dir := Vector2(Facing.VECTORS[im.facing]) / Facing.SCALE
	var along := Vector2(dir.x, dir.y * ArenaView.Y_SCALE).normalized()
	var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
	var seed := int(im.get("seed", 0))

	if rung >= ImpactWeight.RUNG_SUPER:
		_shockwave(ground, reach, t, colors, 0.0)
		if rung >= ImpactWeight.RUNG_BIG_SUPER and t > SECOND_RING_AT:
			_shockwave(ground, reach * 1.25, (t - SECOND_RING_AT) / (1.0 - SECOND_RING_AT), colors, 0.0)
		_speed_lines(center, size, t, colors, core)
		_debris(ground, size, t, colors, seed)
	elif rung >= ImpactWeight.RUNG_ENDER:
		v._draw_ring(ground, ArenaView.IMPACT_RING_REACH * reach * ease_out, colors, 0.75 * alpha, 2.5)
	if rung >= ImpactWeight.RUNG_ENDER:
		_burst(center, BURST_RADIUS * size, BURST_POINTS[rung - 1], t, colors, seed, core)
	if rung >= ImpactWeight.RUNG_SPECIAL:
		_dust(ground, size, t, seed)
		_detonate(im.type, ground, center, along, size, t, colors, seed, im.age)
	if rung >= ImpactWeight.RUNG_ENDER:
		_streak(center, along, size, t, colors)
	# Every rung: chips thrown along the blow, and the spark (or the element's small shape).
	var chips := _count(ImpactWeight.chip_count(rung))
	for k in chips:
		var spread := along.angle() + (v._hash(k + seed, 11) - 0.5) * 2.4
		var speed := CHIP_FLY * (0.7 + 0.8 * v._hash(k + seed, 13)) * sqrt(size)
		var at := center + Vector2.from_angle(spread) * speed * ease_out + Vector2(0, CHIP_FALL * t * t)
		_chip(at, (2.5 + 2.0 * v._hash(k, 17)) * (1.0 - 0.5 * t) * sqrt(size), spread + t * 6.0,
			Color(colors[k % 2], alpha))
	if rung < ImpactWeight.RUNG_ENDER:
		# The floor ring every hit had before the ladder (rung 2 draws its own, wider).
		v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, ArenaView.IMPACT_RING_REACH * size * ease_out, 0.0, TAU, 28,
			Color(colors[1], SMALL_RING_ALPHA * alpha), 3.0 * alpha + 1.0)
		v.draw_set_transform(Vector2.ZERO)
	if rung < ImpactWeight.RUNG_SPECIAL:
		_small_shape(im.type, ground, center, along, size, t, alpha, colors, im.age)
	# The white core, at the very first frames (ImpactWeight's flash; none with Reduced effects).
	var flash_ticks := ImpactWeight.flash_ticks(rung)
	var flash := ImpactWeight.flash_strength(rung, _reduced())
	if flash > 0.0 and im.age < flash_ticks:
		var k := 1.0 - float(im.age) / flash_ticks
		_star4(center, ArenaView.FLASH_RADIUS * size * 1.1, 0.3, along.angle() + 0.785, Color(core, core.a * flash * k), 2.0)
		v._facet(center, ArenaView.FLASH_RADIUS * size * 0.4, Color(core, core.a * flash * k))


## Today's small shapes, kept for rungs 1 and 2: a hammer's star, a blade's arc, a point's lines.
func _small_shape(type: StringName, ground: Vector2, center: Vector2, along: Vector2, size: float, t: float,
		alpha: float, colors: Array, age: int) -> void:
	match type:
		&"slash":
			var a := along.angle()
			var radius := (20.0 + 8.0 * t) * size
			v._arc(center - along * 6.0, radius, a - 1.2, a + 1.2, 16, Color(ArenaView.STYLE.ink, 0.7 * alpha), 7.0)
			v._arc(center - along * 6.0, radius, a - 1.2, a + 1.2, 16, Color(colors[1], alpha), 3.5)
		&"pierce":
			for k in 3:
				var side := along.orthogonal() * (k - 1) * 6.0
				var start := center + side + along * (4.0 + 18.0 * t)
				v.draw_line(start, start + along * 16.0 * size, Color(ArenaView.STYLE.ink, 0.6 * alpha), 4.0)
				v.draw_line(start, start + along * 16.0 * size, Color(colors[1], alpha), 2.0)
		&"thorns":
			var green: Array = ArenaView.STYLE.type_colors(&"nature")
			for k in 8:
				var ang := TAU * k / 8.0 + v._hash(k, 5) * 0.3
				var base: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * (8.0 + 16.0 * t))
				v._draw_spike(base, 3.0, (14.0 + 10.0 * v._hash(k, 2)) * (1.0 - 0.4 * t), (v._hash(k, 3) - 0.5) * 10.0,
					Color(ArenaView.STYLE.stone_dark.lerp(green[0], 0.6), alpha), Color(green[1], alpha))
		&"blunt":
			# The star a hit has always had, growing as it fades, and the crater ring under it.
			v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._arc(Vector2.ZERO, (14.0 + 40.0 * t) * size, 0.0, TAU, 32, Color(colors[0], 0.6 * alpha), 4.0)
			v.draw_set_transform(Vector2.ZERO)
			v._draw_star(center, (STAR_RADIUS + STAR_GROW * t) * size, STAR_POINTS, colors, alpha, age)
		_:
			v._facet(center, (8.0 + 20.0 * t) * size, Color(colors[0], 0.3 * alpha))
			v._draw_star(center, (STAR_RADIUS - 2.0 + (STAR_GROW + 2.0) * t) * size, 8, colors, alpha, age)


## Rung 2 and up: the blow's silhouette, a jagged inked burst of uneven points in the element's
## glow with its core inside. It pops out in two or three frames, holds, then its points draw in.
func _burst(c: Vector2, r: float, points: int, t: float, colors: Array, seed: int,
		core: Color) -> void:
	var pop := minf(t / BURST_POP, 1.0)
	var close := clampf((t - BURST_HOLD) / (1.0 - BURST_HOLD), 0.0, 1.0)
	var radius := r * (0.55 + 0.45 * pop) * (1.0 - 0.75 * close)
	var alpha := 1.0 - close * close
	if radius < 2.0 or alpha <= 0.02:
		return
	var turn := v._hash(seed, 31) * TAU
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for k in points * 2:
		var a := turn + TAU * k / (points * 2)
		var tip := k % 2 == 0
		var d := (0.7 + 0.5 * v._hash(seed + k, 33)) if tip else BURST_WAIST
		outer.append(c + Vector2(cos(a), sin(a) * 0.85) * radius * d)
		inner.append(c + Vector2(cos(a), sin(a) * 0.85) * radius * d * (0.45 if tip else 0.6))
	v._inked(outer, Color(colors[0], alpha), 3.0)
	v.draw_colored_polygon(inner, Color(colors[1], alpha))
	v._facet(c, radius * 0.22, Color(core, core.a * alpha))


## Four inked points: a hit spark or the white core's star.
func _star4(c: Vector2, r: float, waist: float, turn: float, fill: Color, ink: float) -> void:
	if r < 1.0 or fill.a <= 0.01:
		return
	var pts := PackedVector2Array()
	for k in 8:
		var a := turn + TAU * k / 8.0
		var d := r * (1.0 if k % 4 == 0 else (0.62 if k % 2 == 0 else waist))
		pts.append(c + Vector2(cos(a), sin(a) * 0.9) * d)
	v.draw_colored_polygon(pts, fill)
	if ink > 0.0:
		var ring := pts.duplicate()
		ring.append(pts[0])
		v.draw_polyline(ring, Color(ArenaView.STYLE.ink, 0.85 * fill.a), ink)


## A chip: one inked triangle, its lit face toward the light (one polygon: cheap).
func _chip(c: Vector2, r: float, spin: float, color: Color) -> void:
	if r < 0.8 or color.a <= 0.01:
		return
	var a := Vector2.from_angle(spin) * r
	var b := Vector2.from_angle(spin + 2.3) * r * 0.8
	var d := Vector2.from_angle(spin + 4.1) * r * 0.7
	v.draw_colored_polygon(PackedVector2Array([c + a, c + b, c + d]), color)
	v.draw_polyline(PackedVector2Array([c + a, c + b, c + d, c + a]), Color(ArenaView.STYLE.ink, 0.7 * color.a), 1.0)


## Rung 2: a tapered inked streak shot through the target along the blow, two thin ones beside it.
## Its head races ahead, its tail catches up, so it reads as a blow passing through.
func _streak(center: Vector2, along: Vector2, size: float, t: float, colors: Array) -> void:
	var head := minf(t * 3.5, 1.0)
	var tail := clampf((t - 0.15) * 1.6, 0.0, 1.0)
	if head <= tail:
		return
	var length := STREAK_LENGTH * size
	for s in 3:
		var turn := (s - 1) * STREAK_SIDE_TURN
		var dir := along.rotated(turn)
		var w := STREAK_WIDTH * sqrt(size) * (1.0 if s == 1 else 0.45) * (1.0 - tail)
		var from := center - along * 8.0 + dir * length * tail
		var to := center - along * 8.0 + dir * length * head * (1.0 if s == 1 else 0.7)
		var side := dir.orthogonal() * w * 0.5
		var pts := PackedVector2Array([from, from.lerp(to, 0.3) + side, to, from.lerp(to, 0.3) - side])
		v._inked(pts, Color(colors[1], 0.95 * (1.0 - tail)), 2.0)


## Rung 3 and up: dust rolling out over the floor from where the blow landed.
func _dust(ground: Vector2, size: float, t: float, seed: int) -> void:
	var dust: Color = ArenaView.STYLE.stone_light.lerp(ArenaView.STYLE.bone, 0.35)
	var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
	for k in _count(DUST_PUFFS):
		var ang := TAU * (k + v._hash(k + seed, 41)) / DUST_PUFFS
		var at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * DUST_REACH * sqrt(size) * (0.4 + 0.8 * ease_out))
		at.y -= 10.0 * t * size
		v._facet(at, (7.0 + 6.0 * v._hash(k, 43)) * sqrt(size) * (0.6 + 0.8 * t), Color(dust, 0.4 * (1.0 - t)))


## Rung 4 and up: a big inked shockwave over the floor, fast then slowing.
func _shockwave(ground: Vector2, reach: float, t: float, colors: Array, _lag: float) -> void:
	if t <= 0.0 or t >= 1.0:
		return
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var radius := ArenaView.IMPACT_RING_REACH * reach * (0.2 + 0.8 * ease_out)
	var fade := 1.0 - t
	v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(radius, Color(colors[0], 0.22 * fade))
	v._arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(ArenaView.STYLE.ink, 0.75 * fade), SHOCK_INK * fade + 2.0)
	v._arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(colors[0], fade), SHOCK_BAND * fade + 1.0)
	v._arc(Vector2.ZERO, radius - 1.0, 0.0, TAU, 40, Color(colors[1], fade), 1.5)
	v.draw_set_transform(Vector2.ZERO)


## Rung 4 and up: radial speed lines bursting out from the chest in the first part of the burst.
func _speed_lines(center: Vector2, size: float, t: float, colors: Array, core: Color) -> void:
	var u := t / 0.45
	if u >= 1.0:
		return
	var fade := 1.0 - u
	for k in _count(SPEED_LINES):
		var ang := TAU * (k + 0.5 * v._hash(k, 51)) / SPEED_LINES
		var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var near := BURST_RADIUS * size * (0.9 + 1.2 * u)
		var far := near + SPEED_LINE_LENGTH * sqrt(size) * (0.6 + 0.6 * v._hash(k, 53)) * fade
		# A wedge: a point toward the blow, wide at its outer end, inked.
		var side := dir.orthogonal().normalized() * SPEED_LINE_WIDTH * sqrt(size) * fade
		v._inked(PackedVector2Array([center + dir * near, center + dir * far + side, center + dir * far - side]),
			Color(colors[1], fade) if k % 2 == 0 else Color(core, core.a * fade), 1.5)


## Rung 4 and up: rocks thrown up from the floor, arcing out and falling back, each with its shadow.
func _debris(ground: Vector2, size: float, t: float, colors: Array, seed: int) -> void:
	for k in _count(DEBRIS):
		var ang := TAU * (k + 0.6 * v._hash(k + seed, 61)) / DEBRIS
		var out := DEBRIS_THROW * sqrt(size) * (0.5 + 0.7 * v._hash(k, 63))
		var floor_at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * out * t)
		var lift := DEBRIS_HEIGHT * sqrt(size) * (0.6 + 0.6 * v._hash(k, 65)) * 4.0 * t * (1.0 - t)
		var r := (3.5 + 3.0 * v._hash(k, 67)) * sqrt(size)
		var a := 1.0 if t < 0.8 else (1.0 - t) * 5.0
		v.draw_set_transform(floor_at, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v.draw_circle(Vector2.ZERO, r * 0.9, Color(ArenaView.STYLE.ink, 0.3 * a))
		v.draw_set_transform(Vector2.ZERO)
		v._draw_rock(floor_at - Vector2(0, lift), r, t * 9.0 + k, colors, a, k + seed)


# --- Element detonations (rung 3 and up) ---

func _detonate(type: StringName, ground: Vector2, center: Vector2, along: Vector2, size: float, t: float,
		colors: Array, seed: int, age: int) -> void:
	var alpha := 1.0 - t
	var ease_out := 1.0 - (1.0 - t) * (1.0 - t)
	var ink: Color = ArenaView.STYLE.ink
	match type:
		&"fire":
			# A bloom of flame tongues round the blow, a fireball that swells and burns out, embers rising.
			var ball := (14.0 + 26.0 * ease_out) * size * 0.7
			v._facet(center, ball, Color(colors[0], 0.55 * alpha))
			v._facet(center, ball * 0.6, Color(colors[1], 0.8 * alpha * alpha))
			for k in _count(FIRE_FLAMES):
				var ang := TAU * (k + v._hash(k + seed, 71)) / FIRE_FLAMES
				var at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * (14.0 + 24.0 * ease_out) * size * 0.6)
				v._draw_flame(at, (16.0 + 10.0 * v._hash(k, 73)) * size * 0.55 * (1.0 - 0.7 * t), colors, alpha, k + seed)
			for k in _count(FIRE_EMBERS):
				var ang := -PI * 0.5 + (v._hash(k + seed, 75) - 0.5) * 2.4
				var at := center + Vector2.from_angle(ang) * (20.0 + 60.0 * v._hash(k, 77)) * ease_out * size * 0.6
				_chip(at, 2.2 * (1.0 - t) + 0.6, t * 8.0 + k, Color(colors[1].lightened(0.3), alpha))
		&"ice":
			# Shards thrown out, turning to their flight, and spikes of frost up from the floor.
			for k in _count(ICE_SHARDS):
				var ang := TAU * (k + 0.5 * v._hash(k + seed, 81)) / ICE_SHARDS
				var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
				var at := center + dir * (10.0 + 70.0 * ease_out) * size * 0.6 + Vector2(0, 30.0 * t * t)
				var long := (9.0 + 7.0 * v._hash(k, 83)) * sqrt(size) * (1.0 - 0.5 * t)
				var side := dir.orthogonal() * long * 0.28
				v._inked(PackedVector2Array([at + dir * long, at + side, at - dir * long * 0.5, at - side]),
					Color(colors[0].lerp(colors[1], 0.4 * v._hash(k, 85)), alpha), 1.5)
			for k in _count(6):
				var ang := TAU * (k + 0.3) / 6.0
				var base: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * 20.0 * size * 0.6)
				v._draw_spike(base, 4.0 * sqrt(size), (18.0 + 12.0 * v._hash(k, 87)) * sqrt(size) * minf(t * 5.0, 1.0) * alpha,
					(v._hash(k, 89) - 0.5) * 8.0 + cos(ang) * 6.0, Color(colors[0], alpha), Color(colors[1], alpha))
		&"lightning":
			# Forked bolts out of the blow, re-struck every other tick, and a pale core.
			var strike := (age / 2) * 7 + seed
			v._facet(center, 12.0 * size * 0.6 * alpha, Color(colors[1], alpha))
			for k in _count(BOLT_FORKS):
				var ang := TAU * (k + v._hash(k + seed, 91)) / BOLT_FORKS
				var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
				var to := center + dir * (40.0 + 40.0 * v._hash(k, 93)) * size * 0.7
				v._draw_bolt(center, to, Color(ink, 0.8 * alpha), 5.0, strike + k)
				v._draw_bolt(center, to, Color(colors[1], alpha), 2.0, strike + k)
				var fork := to.lerp(center, 0.45)
				var fork_to := fork + dir.rotated(0.8 if k % 2 == 0 else -0.8) * 24.0 * size * 0.6
				v._draw_bolt(fork, fork_to, Color(colors[0], alpha), 1.5, strike + k + 11)
		&"arcane":
			# A rune ring that pulls in, then bursts out past where it began.
			var r0 := 46.0 * size * 0.7
			var r := r0 * (1.0 - 0.7 * t / 0.35) if t < 0.35 else r0 * (0.3 + 1.4 * (t - 0.35) / 0.65)
			v._draw_rune(ground, r, colors, alpha, seed * 9 + int(t * 30.0))
			if t >= 0.3 and t < 0.55:
				_star4(center, 30.0 * size * 0.6 * (1.0 - (t - 0.3) * 3.0), 0.25, 0.0, Color(colors[1], 0.9), 2.0)
		&"holy", &"sacred":
			# A pillar of light up from the floor, and a cross flare at the blow.
			var w := 20.0 * sqrt(size) * (1.0 - t)
			var top := ground - Vector2(0, PILLAR_HEIGHT * size * 0.6 * minf(t * 4.0, 1.0))
			v._inked(PackedVector2Array([ground + Vector2(-w, 0), top + Vector2(-w * 0.3, 0), top + Vector2(w * 0.3, 0),
				ground + Vector2(w, 0)]), Color(colors[0], 0.55 * alpha), 2.0)
			v.draw_colored_polygon(PackedVector2Array([ground + Vector2(-w * 0.4, 0), top, ground + Vector2(w * 0.4, 0)]),
				Color(colors[1], 0.9 * alpha))
			var flare := 44.0 * size * 0.6 * (1.0 - t)
			_star4(center, flare, 0.12, 0.0, Color(colors[1], alpha), 2.0)
		&"nature":
			# Splinters and leaves: the splinters fly, the leaves drift down swaying.
			for k in _count(SPLINTERS):
				var ang := along.angle() + (v._hash(k + seed, 101) - 0.5) * 3.0
				var dir := Vector2.from_angle(ang)
				var at := center + dir * (12.0 + 60.0 * ease_out) * size * 0.6 + Vector2(0, 26.0 * t * t)
				var long := 10.0 * sqrt(size)
				v.draw_line(at - dir * long, at + dir * long, Color(ink, 0.8 * alpha), 4.0)
				v.draw_line(at - dir * long, at + dir * long, Color(ArenaView.STYLE.stone_light.lerp(colors[0], 0.5), alpha), 2.0)
			for k in _count(LEAVES):
				var ang := TAU * v._hash(k + seed, 103)
				var at := center + Vector2(cos(ang), sin(ang) * 0.6) * (16.0 + 46.0 * ease_out) * size * 0.6
				at += Vector2(sin(age * 0.25 + k) * 6.0, 40.0 * t * t)
				_leaf(at, 5.0 * sqrt(size), age * 0.15 + k, Color(colors[k % 2], alpha))
		&"ki":
			# Two rings of spirit thrown out and flares like drops of light.
			for ring in 2:
				var u := clampf(t * 1.4 - ring * 0.25, 0.0, 1.0)
				if u > 0.0 and u < 1.0:
					v._arc(center, (16.0 + 50.0 * u) * size * 0.6, 0.0, TAU, 20, Color(colors[ring], 1.0 - u), 3.0)
			for k in _count(8):
				var dir := Vector2.from_angle(TAU * k / 8.0 + seed * 0.1)
				var at := center + dir * (18.0 + 44.0 * ease_out) * size * 0.6
				v._inked(PackedVector2Array([at + dir * 10.0 * sqrt(size), at + dir.orthogonal() * 3.5, at - dir * 4.0,
					at - dir.orthogonal() * 3.5]), Color(colors[1], alpha), 1.5)
		&"slash":
			# A wide rending slash across the target, and a thinner one behind it.
			var a := along.angle() + PI * 0.5
			for s in 2:
				var radius := (34.0 + 12.0 * t) * size * (1.0 - 0.25 * s)
				var off := center - along * (14.0 + 8.0 * s)
				var sweep := 1.1 + 0.4 * minf(t * 5.0, 1.0)
				v._arc(off, radius, a - sweep, a + sweep, 20, Color(ink, 0.8 * alpha), 10.0 - 4.0 * s)
				v._arc(off, radius, a - sweep, a + sweep, 20, Color(colors[s], alpha), 5.0 - 2.0 * s)
				v._arc(off, radius, a - sweep * 0.8, a + sweep * 0.8, 16, Color(ArenaView.STYLE.flash, alpha), 1.5)
		&"pierce":
			# A lance of light through the target and out the far side, with a burst where it leaves.
			var length := (40.0 + 60.0 * ease_out) * size * 0.7
			var w := 7.0 * sqrt(size) * alpha
			var from := center - along * 20.0
			var to := center + along * length
			v._inked(PackedVector2Array([from, from.lerp(to, 0.2) + along.orthogonal() * w, to,
				from.lerp(to, 0.2) - along.orthogonal() * w]), Color(colors[1], alpha), 2.0)
			_star4(to, 14.0 * sqrt(size) * alpha, 0.3, along.angle(), Color(colors[0], alpha), 1.5)
		_:
			# Blunt and the rest: the floor caves in a crater ring and chunks of it are thrown up.
			v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v._floor_wash((14.0 + 30.0 * ease_out) * size * 0.7, Color(ink, 0.35 * alpha))
			v._arc(Vector2.ZERO, (14.0 + 30.0 * ease_out) * size * 0.7, 0.0, TAU, 32, Color(ink, 0.7 * alpha), 4.0)
			v._arc(Vector2.ZERO, (14.0 + 30.0 * ease_out) * size * 0.7 - 2.0, 0.0, TAU, 32, Color(colors[0], 0.8 * alpha), 2.0)
			v.draw_set_transform(Vector2.ZERO)
			for k in _count(CHUNKS):
				var ang := TAU * (k + 0.5 * v._hash(k + seed, 97)) / CHUNKS
				var floor_at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * (12.0 + 36.0 * ease_out) * size * 0.6)
				var lift := 34.0 * sqrt(size) * (0.5 + 0.7 * v._hash(k, 99)) * 4.0 * t * (1.0 - t)
				v._draw_rock(floor_at - Vector2(0, lift), (3.5 + 2.5 * v._hash(k, 95)) * sqrt(size), t * 7.0 + k, colors, alpha, k + seed)


func _leaf(c: Vector2, r: float, turn: float, color: Color) -> void:
	var dir := Vector2.from_angle(turn) * r
	var side := dir.orthogonal() * 0.4
	v._inked(PackedVector2Array([c + dir, c + side, c - dir, c - side]), color, 1.0)


# --- Scars on the floor (rung 3 and up) ---

## Draws every scar under the fighters: cracks, a scorch or a frost patch by the blow's element,
## fading over the last part of its life.
func draw_scars() -> void:
	for s in scars:
		var ground: Vector2 = v.to_screen(s.pos)
		var t := float(s.age) / float(s.life)
		var alpha := 1.0 if t < 1.0 - SCAR_FADE else (1.0 - t) / SCAR_FADE
		var r := SCAR_RADIUS * ImpactWeight.ring_scale(s.rung)
		var colors: Array = ArenaView.STYLE.type_colors(s.type)
		var seed: int = s.seed
		match s.type:
			&"fire":
				# A scorched glyph: a dark wash, its rim glowing for a moment then cold, a burnt sign in it.
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r, Color(ArenaView.STYLE.ink, 0.55 * alpha))
				var heat := clampf(1.0 - t * 4.0, 0.0, 1.0)
				if heat > 0.0:
					v._arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 24, Color(colors[0], 0.6 * heat * alpha), 2.0)
				var burnt: Color = ArenaView.STYLE.ink.lerp(colors[0], 0.25 + 0.5 * heat)
				for k in 3:
					var a := TAU * k / 3.0 + seed
					v.draw_line(Vector2.from_angle(a) * r * 0.55, Vector2.from_angle(a + TAU / 3.0) * r * 0.55,
						Color(burnt, 0.7 * alpha), 2.5)
				v.draw_set_transform(Vector2.ZERO)
			&"lightning":
				# A burnt line: a jagged black streak burned along the blow, glowing at first.
				var along := Vector2(Facing.VECTORS[int(s.get("facing", 0))]) / Facing.SCALE
				var heat := clampf(1.0 - t * 4.0, 0.0, 1.0)
				var mid := PackedVector2Array()
				var widths := PackedFloat32Array()
				for n in 7:
					var u := float(n) / 6.0 - 0.5
					var jag := along.orthogonal() * (v._hash(n + seed, 141) - 0.5) * r * 0.5
					mid.append(v._ground(ground, along * r * 2.4 * u + jag))
					widths.append(3.2 * (1.0 - absf(u)) + 0.6)
				v._draw_floor_crack(mid, widths, seed, colors, alpha)
				if heat > 0.0:
					v.draw_polyline(mid, Color(colors[1], heat * alpha), 2.0)
			&"poison":
				# A wet stain: a dark green pool with glossy rims, drying (shrinking) as it fades.
				var dry := 1.0 - 0.3 * t
				var wet: Array = ArenaView.STYLE.type_colors(&"nature")
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r * dry, Color(wet[0].darkened(0.5), 0.65 * alpha))
				for k in 3:
					var c := Vector2.from_angle(TAU * k / 3.0 + seed) * r * 0.6 * dry
					v.draw_circle(c, r * 0.3 * dry, Color(wet[0].darkened(0.55), 0.45 * alpha))
					v._arc(c, r * 0.3 * dry, PI * 1.1, PI * 1.6, 6, Color(wet[1], 0.6 * alpha), 2.0)
				v._arc(Vector2.ZERO, r * 0.9 * dry, PI * 1.05, PI * 1.7, 10, Color(wet[1], 0.7 * alpha), 2.0)
				v.draw_set_transform(Vector2.ZERO)
			&"blunt":
				# A crater: a dark bowl, its far lip lit and its near lip in shadow, cracks out from it.
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r * 0.85, Color(ArenaView.STYLE.ink, 0.6 * alpha))
				v.draw_circle(Vector2.ZERO, r * 0.45, Color(ArenaView.STYLE.ink, 0.35 * alpha))
				v._arc(Vector2.ZERO, r * 0.8, PI * 1.05, PI * 1.95, 10,
					Color(ArenaView.STYLE.stone_light.lightened(0.25), 0.8 * alpha), 3.0)
				v._arc(Vector2.ZERO, r * 0.8, PI * 0.05, PI * 0.95, 10, Color(ArenaView.STYLE.ink, 0.7 * alpha), 3.0)
				v.draw_set_transform(Vector2.ZERO)
				_scar_cracks(ground, r * 1.4, seed, colors, alpha, SCAR_CRACKS)
			&"ice":
				# A frost patch: a pale wash and crystals standing in it.
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r, Color(colors[1], 0.35 * alpha))
				v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(colors[0], 0.5 * alpha), 1.5)
				v.draw_set_transform(Vector2.ZERO)
				for k in 5:
					var ang := TAU * (k + v._hash(k + seed, 111)) / 5.0
					var base: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * r * 0.6 * v._hash(k, 113))
					v._draw_spike(base, 2.5, 7.0 + 5.0 * v._hash(k, 115), 0.0, Color(colors[0], 0.8 * alpha), Color(colors[1], alpha))
			&"holy", &"sacred", &"arcane":
				# A burned sigil: a faint ring and its mark, glowing at first; holy's stays a pale sigil.
				var glow := clampf(1.0 - t * 3.0, 0.0, 1.0)
				var c: Color = ArenaView.STYLE.ink.lerp(colors[0], 0.3 + 0.5 * glow)
				if s.type != &"arcane":
					c = ArenaView.STYLE.grace_pale.lerp(colors[1], 0.3 * glow)
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r * 0.9, Color(ArenaView.STYLE.ink, 0.3 * alpha))
				v._arc(Vector2.ZERO, r * 0.75, 0.0, TAU, 24, Color(c, 0.7 * alpha), 2.0)
				if s.type == &"arcane":
					for k in 6:
						var a := TAU * k / 6.0 + seed
						v.draw_line(Vector2.from_angle(a) * r * 0.75, Vector2.from_angle(a + TAU / 3.0) * r * 0.75, Color(c, 0.6 * alpha), 1.5)
				else:
					v.draw_line(Vector2(0, -r * 0.6), Vector2(0, r * 0.6), Color(c, 0.7 * alpha), 3.0)
					v.draw_line(Vector2(-r * 0.45, -r * 0.15), Vector2(r * 0.45, -r * 0.15), Color(c, 0.7 * alpha), 3.0)
				v.draw_set_transform(Vector2.ZERO)
			_:
				# Cracks out from the blow (nature's in green-dark), over a dusty wash.
				v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v._floor_wash(r * 0.6, Color(ArenaView.STYLE.ink, 0.35 * alpha))
				v.draw_set_transform(Vector2.ZERO)
				_scar_cracks(ground, r * 1.3, seed, colors, alpha, SCAR_CRACKS)
		_scar_lip(ground, r, t, alpha, colors, seed)


## The scar's lit lip and embers: broken pale arcs on an ink edge round it, and embers in the element's
## glow that die out over the first part of its life (fewer with Reduced effects).
func _scar_lip(ground: Vector2, r: float, t: float, alpha: float, colors: Array, seed: int) -> void:
	var lip: Color = ArenaView.STYLE.stone_light.lerp(colors[1], SCAR_LIP_TINT)
	v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	for k in SCAR_LIP_ARCS:
		var a0 := TAU * (k + 0.3 * v._hash(k + seed, 161)) / SCAR_LIP_ARCS
		var a1 := a0 + TAU / SCAR_LIP_ARCS * (0.45 + 0.3 * v._hash(k + seed, 163))
		var rr := r * (0.92 + 0.16 * v._hash(k + seed, 165))
		v._arc(Vector2.ZERO, rr + 1.0, a0, a1, 8, Color(ArenaView.STYLE.ink, 0.6 * alpha), 3.5)
		v._arc(Vector2.ZERO, rr, a0, a1, 8, Color(lip, SCAR_LIP_ALPHA * alpha), SCAR_LIP_WIDTH)
	v.draw_set_transform(Vector2.ZERO)
	var heat := 1.0 - t / SCAR_EMBER_LIFE
	if heat <= 0.0:
		return
	for k in _count(SCAR_EMBERS):
		var ang := TAU * (k + v._hash(k + seed, 167)) / SCAR_EMBERS
		var at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * r * (0.5 + 0.5 * v._hash(k + seed, 169)))
		at.y -= 6.0 * (1.0 - heat) * v._hash(k + seed, 171)
		_chip(at, 1.5 + 1.5 * heat, ang + t * 4.0, Color(colors[1].lightened(0.25), heat * alpha))


func _scar_cracks(ground: Vector2, r: float, seed: int, colors: Array, alpha: float, count: int) -> void:
	for k in count:
		var ang := TAU * (k + 0.7 * v._hash(k + seed, 121)) / count
		var long := r * (0.6 + 0.6 * v._hash(k + seed, 123))
		var mid := PackedVector2Array()
		var widths := PackedFloat32Array()
		var steps := 4
		for n in steps + 1:
			var u := float(n) / steps
			var wob := (v._hash(k * 7 + n + seed, 125) - 0.5) * 0.5
			mid.append(v._ground(ground, Vector2.from_angle(ang + wob * u) * long * u))
			widths.append(2.6 * (1.0 - u) + 0.4)
		v._draw_floor_crack(mid, widths, seed + k * 5, colors, alpha)


# --- Swing arcs ---

## Records this tick's grip and tip of a fighter's swing (from its painter) while the swing is live,
## and drops samples older than the rung's trail life. Called once a fighter is drawn.
func note_swing(i: int, f: FighterState, painter: CharacterPainter, feet: Vector2, tick: int, rung: int,
		colors: Array) -> void:
	var tr: Dictionary = trails.get(i, {})
	var live := f.status == FighterState.Status.ACTION and f.action != null and swung(f, painter) \
		and f.phase() == FighterState.Phase.ACTIVE
	if live:
		if tr.is_empty() or tr.serial != f.action_serial:
			tr = {"serial": f.action_serial, "rung": maxi(rung, 1), "colors": colors, "pts": []}
			trails[i] = tr
			# The first active frame also takes the wind-up's last sample: the arc starts from the coil.
			var before: Array = painter.swing_samples(f)
			if before.size() >= 2:
				var s: Array = before[before.size() - 2]
				tr.pts.append([s[0] - feet, s[1] - feet, tick - 1])
		var pts: Array = tr.pts
		if pts.is_empty() or int(pts[pts.size() - 1][2]) != tick:
			var now: Array = painter.swing_samples(f)
			if not now.is_empty():
				var s: Array = now[now.size() - 1]
				pts.append([s[0] - feet, s[1] - feet, tick])
				if pts.size() > TRAIL_SAMPLES:
					pts.pop_front()
	if tr.is_empty():
		return
	var life := ImpactWeight.trail_ticks(tr.rung)
	tr.pts = tr.pts.filter(func(p): return tick - int(p[2]) < life)
	if tr.pts.is_empty() and not live:
		trails.erase(i)


## Whether the move swings what is in the hand (books, scrolls and bows are never smeared, nor a cast).
func swung(f: FighterState, painter: CharacterPainter) -> bool:
	var a := f.action
	if a.kind != ActionData.Kind.ATTACK:
		return false
	var main := f.main_hand()
	if main and (painter.rig.books.has(main.family_id()) or main.family_id() in painter.rig.off_hand_held):
		return false
	if a.has_melee_hitbox():
		return true
	return a.area_radius > 0 and main != null and main.melee


## Draws a fighter's swing arc: a crescent between the grip's half and the tip, thickest and
## brightest where the weapon is now, with an inked outer edge and a pale core along the tip.
## One triangle-array call per arc. `budget` counts arcs drawn this frame (MAX_TRAILS).
func draw_swing(i: int, feet: Vector2, tick: int) -> void:
	var tr: Dictionary = trails.get(i, {})
	if tr.is_empty() or tr.pts.size() < 2:
		return
	var rung: int = tr.rung
	var life := float(ImpactWeight.trail_ticks(rung))
	var width := ImpactWeight.trail_width(rung)
	var min_steps := TRAIL_STEPS if rung >= ImpactWeight.RUNG_SPECIAL else TRAIL_STEPS_SMALL
	# The samples, turned around the shoulder between ticks so the arc curves the way the weapon went.
	var pivot := Vector2(0.0, -v._painter.head_top() * TRAIL_PIVOT)
	var tips := PackedVector2Array()
	var inner := PackedVector2Array()
	var fades := PackedFloat32Array()
	var pts: Array = tr.pts
	for k in range(pts.size()):
		var p: Vector2 = pts[k][1]
		var q: Vector2 = p.lerp(pts[k][0], TRAIL_DEPTH)
		var fade := clampf(1.0 - float(tick - int(pts[k][2])) / life, 0.0, 1.0)
		if k > 0:
			var p0: Vector2 = pts[k - 1][1]
			var q0: Vector2 = p0.lerp(pts[k - 1][0], TRAIL_DEPTH)
			var f0 := clampf(1.0 - float(tick - int(pts[k - 1][2])) / life, 0.0, 1.0)
			# A big turn between two ticks (an overhead swing) is cut finer, so the arc stays round.
			var turn := absf(angle_difference((p0 - pivot).angle(), (p - pivot).angle()))
			var steps := clampi(ceili(turn / TRAIL_TURN_STEP), min_steps, TRAIL_MAX_STEPS)
			for n in range(1, steps):
				var u := float(n) / steps
				tips.append(feet + _orbit(p0, p, pivot, u))
				inner.append(feet + _orbit(q0, q, pivot, u))
				fades.append(lerpf(f0, fade, u))
		tips.append(feet + p)
		inner.append(feet + q)
		fades.append(fade)
	var n := tips.size()
	if n < 2:
		return
	var colors: Array = tr.colors
	var ink: Color = ArenaView.STYLE.ink
	var points := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	# Layer 1, from rung 3: a narrow glow inside the arc along the tip, fading to nothing inward.
	if rung >= ImpactWeight.RUNG_SPECIAL:
		_strip(points, cols, idx, tips, inner, fades, Color(colors[1], TRAIL_BODY_ALPHA), Color(colors[0], 0.0), 0.0)
	# Layer 2, 3, 4: along the tip, an ink band, the core color, a pale hot line, tapered by age.
	var outs := []
	for layer in [[width + TRAIL_INK, ink, 0.9], [width, colors[1], 1.0], [maxf(width * 0.35, 1.0), ArenaView.STYLE.flash, 1.0]]:
		var w: float = layer[0]
		var a := PackedVector2Array()
		var b := PackedVector2Array()
		for k in n:
			var prev := tips[maxi(k - 1, 0)]
			var next := tips[mini(k + 1, n - 1)]
			var nrm := (next - prev).orthogonal().normalized()
			if nrm == Vector2.ZERO:
				nrm = Vector2.UP
			# Pointed at its tail, full where the weapon is now.
			var half := w * 0.5 * fades[k] * (0.1 + 0.9 * float(k) / float(n - 1))
			a.append(tips[k] + nrm * half)
			b.append(tips[k] - nrm * half)
		var c: Color = layer[1]
		outs.append([a, b, Color(c, float(layer[2]))])
	for o in outs:
		_strip(points, cols, idx, o[0], o[1], fades, o[2], o[2], 1.0)
	RenderingServer.canvas_item_add_triangle_array(v.get_canvas_item(), idx, points, cols)


## A point `u` of the way from `a` to `b` turning around `pivot` (angle and distance eased apart).
func _orbit(a: Vector2, b: Vector2, pivot: Vector2, u: float) -> Vector2:
	var ra := a - pivot
	var rb := b - pivot
	var turn := angle_difference(ra.angle(), rb.angle())
	return pivot + Vector2.from_angle(ra.angle() + turn * u) * lerpf(ra.length(), rb.length(), u)


## Appends a strip between two edges (a then b) to one triangle array, its alpha by `fades`.
## `edge_b` is the color at the b edge, `b_fade` how much b also fades with age.
func _strip(points: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, a: PackedVector2Array,
		b: PackedVector2Array, fades: PackedFloat32Array, edge_a: Color, edge_b: Color, b_fade: float) -> void:
	var base := points.size()
	for k in a.size():
		points.append(a[k])
		cols.append(Color(edge_a, edge_a.a * fades[k]))
		points.append(b[k])
		cols.append(Color(edge_b, edge_b.a * lerpf(1.0, fades[k], b_fade)))
	for k in a.size() - 1:
		var i0 := base + k * 2
		idx.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0 + 1, i0 + 3, i0 + 2]))


# --- Super gather and release ---

## While a fighter starts a Super: a ring of inked facets pulled in to its chest, a ring closing on
## the floor, and for a big Super rocks rising round it. Drawn over the fighter.
## How far a Super's gather and release rings may reach round the caster (px): the radius of an area round the
## caster, else TELL_NEAR. The rings are round the caster, so a ring wider than the hit reads as an area the Super
## does not have (2026-11-15, the hit look rule: tools/hit_look_audit.gd).
const TELL_NEAR := 56.0
func _tell_cap(sim: CombatSim, f: FighterState) -> float:
	var shape := HitShape.of(sim, f)
	if int(shape.kind) in [HitShape.Kind.AREA, HitShape.Kind.RAIN, HitShape.Kind.ORBIT]:
		return maxf(float(shape.radius), TELL_NEAR)
	return TELL_NEAR


func draw_gather(i: int, f: FighterState, feet: Vector2, chest: Vector2) -> void:
	var g: Dictionary = gathers.get(i, {})
	if g.is_empty() or g.released or f.action == null:
		return
	var p := clampf(float(f.action_tick + 1) / float(maxi(f.action.startup, 1)), 0.0, 1.0)
	var big: bool = g.rung >= ImpactWeight.RUNG_BIG_SUPER
	var colors: Array = g.colors
	var pull := p * p
	var reach := minf(GATHER_REACH * (1.25 if big else 1.0), float(g.get("cap", GATHER_REACH)))
	var r := lerpf(reach, GATHER_END, pull)
	var count := _count(GATHER_FACETS[1 if big else 0])
	var ink: Color = ArenaView.STYLE.ink
	# The ring closing on the floor.
	v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(r * 0.9, Color(colors[0], 0.25 * p))
	v._arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 32, Color(ink, 0.6), 5.0)
	v._arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 32, Color(colors[0], 0.9), 2.5)
	v.draw_set_transform(Vector2.ZERO)
	# Rocks lifting off the floor round a big Super.
	if big:
		for k in _count(RISE_ROCKS):
			var ang := TAU * (k + 0.5 * v._hash(k, 131)) / RISE_ROCKS
			var at: Vector2 = v._ground(feet, Vector2(cos(ang), sin(ang)) * (52.0 + 26.0 * v._hash(k, 133)) * minf(reach / GATHER_REACH, 1.0))
			var lift := RISE_HEIGHT * p * (0.6 + 0.6 * v._hash(k, 135)) + sin(f.action_tick * 0.3 + k) * 2.0
			var rr := 4.0 + 3.0 * v._hash(k, 137)
			v.draw_set_transform(at, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, rr, Color(ink, 0.3))
			v.draw_set_transform(Vector2.ZERO)
			v._draw_rock(at - Vector2(0, lift), rr, f.action_tick * 0.08 + k, colors, 1.0, k)
	# Facets pulled in, turning as they come, long along the pull.
	for k in count:
		var ang := TAU * k / count + GATHER_TURN * p + v._hash(k, 139) * 0.3
		var dir := Vector2(cos(ang), sin(ang) * 0.6)
		var rk := r * (0.85 + 0.3 * v._hash(k, 141))
		var at := chest + dir * rk
		var long := (12.0 + 8.0 * v._hash(k, 143)) * (1.0 + pull)
		var side := dir.orthogonal() * 4.5
		v._inked(PackedVector2Array([at - dir * long, at + side, at + dir * long * 0.4, at - side]),
			Color(colors[1] if k % 3 == 0 else colors[0], 0.5 + 0.5 * p), 1.5)
	# The core swelling at the chest.
	v._facet(chest, 4.0 + 10.0 * pull, Color(colors[1], 0.35 + 0.5 * pull))


## Releases: the facets thrown back out on the first active frame, a ring on the floor, and a big
## Super's rocks blown away.
func draw_releases() -> void:
	for rl in releases:
		var t := float(rl.age) / RELEASE_LIFE
		var alpha := (1.0 - t) * (STAGED_RELEASE_ALPHA if rl.get("staged", false) else 1.0)
		var big: bool = rl.rung >= ImpactWeight.RUNG_BIG_SUPER
		var colors: Array = rl.colors
		var ground: Vector2 = v.to_screen(rl.pos)
		var chest := ground - Vector2(0, v._painter.head_top() * 0.5)
		var ease_out := 1.0 - pow(1.0 - t, 3.0)
		var reach := minf(RELEASE_REACH * (1.3 if big else 1.0), float(rl.get("cap", RELEASE_REACH)))
		var spread := reach / RELEASE_REACH
		v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, reach * ease_out, 0.0, TAU, 40, Color(ArenaView.STYLE.ink, 0.7 * alpha), 7.0 * alpha + 1.0)
		v._arc(Vector2.ZERO, reach * ease_out, 0.0, TAU, 40, Color(colors[1], alpha), 3.0 * alpha + 1.0)
		v.draw_set_transform(Vector2.ZERO)
		var count := _count(GATHER_FACETS[1 if big else 0])
		for k in count:
			var ang := TAU * k / count + v._hash(k, 151) * 0.4
			var dir := Vector2(cos(ang), sin(ang) * 0.6)
			var at := chest + dir * (GATHER_END + reach * 0.8 * ease_out)
			var long := 12.0 * alpha + 3.0
			var side := dir.orthogonal() * 2.5
			v._inked(PackedVector2Array([at + dir * long, at + side, at - dir * long * 0.3, at - side]),
				Color(colors[k % 2], alpha), 1.5)
		if big:
			for k in _count(RISE_ROCKS):
				var ang := TAU * (k + 0.5 * v._hash(k, 131)) / RISE_ROCKS
				var out := ((52.0 + 26.0 * v._hash(k, 133)) + 120.0 * ease_out) * minf(spread, 1.0)
				var at: Vector2 = v._ground(ground, Vector2(cos(ang), sin(ang)) * out)
				var lift := RISE_HEIGHT * (0.6 + 0.6 * v._hash(k, 135)) * (1.0 - t * t)
				v._draw_rock(at - Vector2(0, lift), 4.0 + 3.0 * v._hash(k, 137), t * 8.0 + k, colors, alpha, k)


## The caster's rim light in the Super beat: the rig's rim in the element's core, wider, while `draw`
## runs. The rig is shared, so it is put back right after.
func with_beat_rim(painter: CharacterPainter, colors: Array, draw: Callable) -> void:
	var rig: SpriteRig = painter.rig
	var color := rig.rim_color
	var offset := rig.rim_offset
	rig.rim_color = Color(colors[1], BEAT_RIM_ALPHA)
	rig.rim_offset = offset * BEAT_RIM_SPREAD
	draw.call()
	rig.rim_color = color
	rig.rim_offset = offset
