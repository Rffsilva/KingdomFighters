class_name SuperStages
extends RefCounted
## Five Supers restaged in full (skill look pass 2026-11-12, project files specs/skill-look-pass.md,
## requirement 7): each has a before (the gather through its startup), a peak (its active frames) and an
## after (what is left once it is done), and owns a good part of the screen. They are the only Skills with
## a look of their own, named in EffectLooks.super_stages (art/style/effects.tres), follow-ups included:
##   - hourglass (Time Warp): a clock face on the floor whose hands spin backward and an hourglass over the
##     head whose sand runs up, rewind afterimages; the face shatters into flying wedges as the time blast
##     rings out; the shards lie on the floor and a ring of ticks runs forward round the caster.
##   - constellation (Starfall): a constellation is drawn in the sky over the area and a mark lights on the
##     floor under each star; the stars fall one by one with tails, a great star last on the centre; star
##     shaped scorches stay.
##   - tempest (Eye of the Storm, then Harvest of Heaven): a storm cloud gathers overhead and gusts spiral
##     in; a wall of wind turns round the caster with bolts striking down into it and a calm eye of gold;
##     the reap bursts the wall out as golden blades under a column of light; spiral scratches stay.
##   - quarry (Hunt's End, its volley and finisher): a reticle locks onto the prey; the hunter flies as an
##     arrow; knives stick in a ring round the prey, one pair a rehit; a great blade is thrown through it
##     and the ring bursts; the knives lie on the floor.
##   - new_moon (Nightfall Execution): a crescent moon rises behind the caster, who fades into shadow and
##     crosses the floor as a ribbon of night; the moon becomes a giant crescent cut through the prey, which
##     splits and fades; a dark crescent stays on the floor.
## View only: the sim, hitboxes, damage and frame data never read this; everything follows sim ticks. The
## true reach of an area still shows as an inked ring. Colours come from SkillShapes.colors_of and the
## ArtStyle. Reduced effects keeps every shape and drops the floor washes and the decals left after. While a
## boss telegraphs, it yields like SkillStaging (SkillStaging.yield_share).

const ArenaView := preload("res://scripts/game/arena_view.gd")

## The named looks (values of EffectLooks.super_stages).
const HOURGLASS := &"hourglass"
const CONSTELLATION := &"constellation"
const TEMPEST := &"tempest"
const QUARRY := &"quarry"
const NEW_MOON := &"new_moon"
const LOOKS := [HOURGLASS, CONSTELLATION, TEMPEST, QUARRY, NEW_MOON]
## The Super each look starts with (its follow-ups carry the same look in EffectLooks.super_stages).
const HEADS := {HOURGLASS: &"time_warp", CONSTELLATION: &"starfall", TEMPEST: &"eye_of_the_storm",
	QUARRY: &"hunts_end", NEW_MOON: &"nightfall_execution"}
## Ticks each look's after stays once its Super is over (decals and settling pieces).
const AFTER_TICKS := {HOURGLASS: 80, CONSTELLATION: 150, TEMPEST: 120, QUARRY: 120, NEW_MOON: 140}
## A whole fade in this many ticks at the end of an after.
const AFTER_FADE := 40

# --- Hourglass (Time Warp) ---
## The clock face's radius in times the true reach, and how many turns its hands spin back in the startup.
const CLOCK_SCALE := 1.45
const CLOCK_REWIND_TURNS := 2.5
## The hourglass over the head: its height, and how far over the head it floats.
const HOURGLASS_HEIGHT := 66.0
const HOURGLASS_LIFT := 48.0
## The face shatters into this many wedges, flying over SHATTER_TICKS out to SHARD_REACH times the face,
## leaping SHARD_LIFT px.
const SHARDS := 12
const SHATTER_TICKS := 16
const SHARD_REACH := 1.25
const SHARD_LIFT := 70.0
const SHARD_SIZE := 0.26
## The ring of ticks that runs forward round the caster through its recovery (the speed-up).
const TICK_RING := 0.62

# --- Constellation (Starfall) ---
## Stars that fall (besides the great one), how high the constellation hangs and how far left it leans.
const STARS := 9
const SKY_HEIGHT := 215.0
const SKY_LEAN := -100.0
## Ticks a star falls, ticks its landing rings out, its size, its tail's length; the great star's.
const STAR_FALL := 10
const STAR_LAND := 14
const STAR_RADIUS := 19.0
const STAR_TAIL := 120.0
const GREAT_STAR_RADIUS := 32.0
const GREAT_STAR_TAIL := 170.0
## A landing's star burst (px) and the ring it throws.
const LAND_BURST := 34.0
const LAND_RING := 58.0

# --- Tempest (Eye of the Storm) ---
## The cloud: its height over the feet, radius in times the reach, how many puffs.
const CLOUD_HEIGHT := 215.0
const CLOUD_SCALE := 1.05
const CLOUD_PUFFS := 16
## How flat a billow of the cloud is.
const CLOUD_SQUASH := 0.55
## The wall of wind: levels, the rise between them, how much wider each one is, segments a level and
## their length (radians), its spin a tick.
const WALL_LEVELS := 3
const WALL_STEP := 46.0
const WALL_FLARE := 0.12
const WALL_SEGMENTS := 2
const WALL_SEGMENT := 2.1
const WALL_SPIN := 0.33
## The gust spirals of the startup: arms, how far out they start (times the reach), how far they turn.
const GUST_ARMS := 4
const GUST_FROM := 1.6
const GUST_TURN := 2.4
## A bolt into the wall lives this many ticks; the calm eye's ring in times the reach.
const BOLT_TICKS := 5
const EYE_RING := 0.28
## The reap: blades thrown out, their size, how far out they fly (times the reach), extra ticks it lasts.
const REAP_BLADES := 6
const REAP_BLADE := 36.0
const REAP_REACH := 1.7
const REAP_EXTRA := 14

# --- Quarry (Hunt's End) ---
## The prey is locked within this many px; the reticle's size, how much wider it starts, ticks to lock.
const QUARRY_LOCK_PX := 360
const RETICLE := 60.0
## The killing ground round the prey through the volley and the finisher: radius and chevrons.
const GROUND_RING := 110.0
const GROUND_CHEVRONS := 10
const RETICLE_WIDE := 1.3
const LOCK_TICKS := 9
## Knives in the ring (two a rehit at most), how far they fly in from and stick at, their length.
const KNIVES_MAX := 12
const KNIFE_FROM := 160.0
const KNIFE_STUCK := 58.0
const KNIFE_LENGTH := 44.0
const KNIFE_FLY := 4
## The great thrown blade: times a knife, how far past the prey it flies, ticks it flies.
const GREAT_BLADE := 3.0
const THROW_PAST := 230.0
const THROW_TICKS := 16

# --- New moon (Nightfall Execution) ---
## The moon behind the caster: radius, how high over the head, how far behind.
const MOON_RADIUS := 72.0
const MOON_LIFT := 70.0
const MOON_BACK := 34.0
## How much of the body still shows while it has vanished; ticks it takes to come back after the cut.
const VANISH_ALPHA := 0.22
const REAPPEAR_TICKS := 8
## The ribbon of night along the dash: its width at the caster's end.
const RIBBON_WIDTH := 40.0
## The execution cut: radius, ticks it snaps in, holds, and splits apart over; how far the halves drift.
const CUT_RADIUS := 128.0
const CUT_SNAP := 3
const CUT_HOLD := 8
const CUT_SPLIT := 24
const CUT_DRIFT := 18.0

## Before switch for shots: nothing restaged (SkillStaging.off also turns it off).
static var off := false

var v: ArenaView
## Per fighter: the run of its restaged Super, {look, head_serial, start, origin, pos, facing, colors, seed,
## reach, action, at, ended, target, target_pos, hit_tick, hit_pos, part_start}.
var runs := {}


func _init(view: ArenaView) -> void:
	v = view


func clear() -> void:
	runs.clear()


## Whether a Skill (or one of its follow-ups) is restaged here, so the generic shapes leave it alone.
static func owns(a: ActionData) -> bool:
	return not off and not SkillStaging.off and a != null and ArenaView.LOOKS.super_stage(a.id) != &""


static func look_of(a: ActionData) -> StringName:
	return ArenaView.LOOKS.super_stage(a.id) if a != null else &""


# --- Each sim step ---

func step(sim: CombatSim, events: Array[Dictionary]) -> void:
	if off or SkillStaging.off:
		runs.clear()
		return
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var look := look_of(f.action) if f.status == FighterState.Status.ACTION else &""
		var run: Dictionary = runs.get(i, {})
		if look != &"":
			var head := f.action.id == look_id(look, f.action)
			var fresh: bool = run.is_empty() or int(run.ended) >= 0 or run.look != look \
				or (head and int(run.head_serial) != f.action_serial)
			if fresh:
				run = _start(sim, i, f, look)
				runs[i] = run
			if run.action != f.action:
				run.part_start = sim.tick - f.action_tick
			run.action = f.action
			run.at = f.action_tick
			run.pos = f.pos
			run.facing = f.facing
			if f.action.area_radius > 0:
				run.reach = float(sim.area_radius_of(f))
		elif not run.is_empty() and int(run.ended) < 0:
			run.ended = sim.tick
		if not run.is_empty() and int(run.ended) < 0:
			for e in events:
				if e.get("type", "") == "hit" and int(e.get("attacker", -1)) == i and int(run.hit_tick) < 0:
					run.hit_tick = sim.tick
					var t := int(e.get("target", -1))
					run.hit_pos = sim.fighters[t].pos if t >= 0 and t < sim.fighters.size() else f.pos
	for i in runs.keys():
		var run: Dictionary = runs[i]
		if int(run.ended) >= 0 and sim.tick - int(run.ended) > int(AFTER_TICKS[run.look]):
			runs.erase(i)


## The id of a look's first action (a run starts again when it is entered anew).
static func look_id(look: StringName, a: ActionData) -> StringName:
	return HEADS.get(look, a.id)


func _start(sim: CombatSim, i: int, f: FighterState, look: StringName) -> Dictionary:
	var run := {"look": look, "head_serial": f.action_serial, "start": sim.tick - f.action_tick, "origin": f.pos,
		"pos": f.pos, "facing": f.facing, "colors": SkillShapes.colors_of(f.action, f.stats),
		"seed": f.action_serial % 997, "reach": float(sim.area_radius_of(f)) if f.action.area_radius > 0 else 0.0,
		"action": f.action, "at": f.action_tick, "ended": -1, "target": -1, "target_pos": f.pos,
		"hit_tick": -1, "hit_pos": f.pos, "part_start": sim.tick - f.action_tick}
	if look == QUARRY:
		run.target = _prey(sim, i, f)
		var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
		run.target_pos = sim.fighters[run.target].pos if run.target >= 0 \
			else f.pos + Vector2i(dir * float(f.action.move_distance) * CombatSim.UNITS_PER_PX)
	return run


## The prey Hunt's End locks: the nearest hostile fighter within QUARRY_LOCK_PX, the ones in front first.
func _prey(sim: CombatSim, i: int, f: FighterState) -> int:
	var best := -1
	var best_d := INF
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	for j in sim.fighters.size():
		var g := sim.fighters[j]
		if j == i or g.status == FighterState.Status.KO or not sim.hostile(f, g):
			continue
		var d := Vector2(g.pos - f.pos) / CombatSim.UNITS_PER_PX
		if d.length() > QUARRY_LOCK_PX:
			continue
		var score: float = d.length() + (0.0 if d.dot(dir) >= 0.0 else float(QUARRY_LOCK_PX))
		if score < best_d:
			best_d = score
			best = j
	return best


# --- Hooks the view and the painter read ---

## How much of a fighter's body shows (Nightfall Execution's caster vanishes into the night).
func body_alpha(i: int, f: FighterState) -> float:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or run.look != NEW_MOON or int(run.ended) >= 0 or f.action == null:
		return 1.0
	var a: ActionData = run.action
	var at := int(run.at)
	if int(run.hit_tick) >= 0:
		var back := clampf(float(v.sim.tick - int(run.hit_tick)) / REAPPEAR_TICKS, 0.0, 1.0)
		return lerpf(VANISH_ALPHA, 1.0, back)
	if at < a.startup:
		return lerpf(1.0, VANISH_ALPHA, clampf(float(at + 1) / a.startup, 0.0, 1.0))
	if at < a.startup + a.active:
		return VANISH_ALPHA
	return lerpf(VANISH_ALPHA, 1.0, clampf(float(at - a.startup - a.active) / REAPPEAR_TICKS, 0.0, 1.0))


## The afterimages a restaged Super leaves while it moves ({} for none), for CharacterPainter.rush_ghost.
func ghost(f: FighterState) -> Dictionary:
	var a := f.action
	var look := look_of(a)
	if look == &"" or a.move_frames <= 0:
		return {}
	var k := f.action_tick - a.move_start
	if k < 0 or k >= a.move_frames:
		return {}
	var colors := SkillShapes.colors_of(a, f.stats)
	match look:
		HOURGLASS:
			return {"color": Color(colors[0], 0.55 * v._stage.yield_share), "every": 2, "most": 6, "life": 22}
		NEW_MOON:
			return {"color": Color(ArenaView.STYLE.ink.lerp(colors[0], 0.45), 0.6 * v._stage.yield_share),
				"every": 2, "most": 7, "life": 18}
		QUARRY:
			return {"color": Color(colors[0], 0.6 * v._stage.yield_share), "every": 2, "most": 6, "life": 16}
	return {}


# --- Drawing ---

func _alpha(run: Dictionary) -> float:
	var a := v._stage.yield_share
	if int(run.ended) >= 0:
		var left := int(AFTER_TICKS[run.look]) - (v.sim.tick - int(run.ended))
		a *= clampf(float(left) / AFTER_FADE, 0.0, 1.0)
	return a


func _reduced() -> bool:
	return ViewSettings.reduced_effects_on()


## Under the fighter (drawn just before its body, so over the Super beat's dim): the floor of a running look.
func draw_under(i: int, f: FighterState, feet: Vector2) -> void:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or int(run.ended) >= 0:
		return
	var al := _alpha(run)
	match run.look:
		HOURGLASS: _hourglass_floor(run, feet, al)
		CONSTELLATION: _constellation_floor(run, v.to_screen(run.origin), al)
		TEMPEST: _tempest_floor(run, feet, al, false)
		QUARRY: _quarry_floor(run, feet, al)
		NEW_MOON: _moon_floor(run, f, feet, al)


## Over the fighter: the pieces in front of a running look's body.
func draw_over(i: int, f: FighterState, feet: Vector2) -> void:
	var run: Dictionary = runs.get(i, {})
	if run.is_empty() or int(run.ended) >= 0:
		return
	var al := _alpha(run)
	match run.look:
		HOURGLASS: _hourglass_over(run, f, feet, al)
		TEMPEST: _tempest_floor(run, feet, al, true)


## The floor pieces left after a look is over (decals), under every fighter. None with Reduced effects.
func draw_after_floor() -> void:
	if _reduced():
		return
	for i in runs:
		var run: Dictionary = runs[i]
		if int(run.ended) < 0:
			continue
		var al := _alpha(run)
		match run.look:
			HOURGLASS: _hourglass_after(run, al)
			CONSTELLATION: _constellation_after(run, al)
			TEMPEST: _tempest_after(run, al)
			QUARRY: _quarry_after(run, al)
			NEW_MOON: _moon_after(run, al)


## Over everything (after the projectiles): the sky pieces of every look, running or fading.
func draw_air() -> void:
	for i in runs:
		var run: Dictionary = runs[i]
		var al := _alpha(run)
		match run.look:
			CONSTELLATION: _constellation_air(run, al)
			TEMPEST: _tempest_air(run, al)
			QUARRY: _quarry_air(run, al)
			NEW_MOON: _moon_air(run, al)


# --- Shared pieces ---

func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


## A star of `points` points, inked, filled with `fill` and a pale heart.
func _star(c: Vector2, r: float, points: int, fill: Color, heart: Color, turn: float, ink_w := 3.0) -> void:
	var pts := PackedVector2Array()
	for k in points * 2:
		var ang := turn + TAU * k / (points * 2) - PI * 0.5
		pts.append(c + Vector2.from_angle(ang) * (r if k % 2 == 0 else r * 0.42))
	v._inked(pts, fill, ink_w)
	v._facet(c, r * 0.28, heart)


## A crescent (a lune) of radius `r` bulging toward `dir`; `thick` is its width at the middle (share of r).
func _lune(c: Vector2, r: float, dir: Vector2, thick: float, squash := 1.0) -> PackedVector2Array:
	var perp := dir.orthogonal()
	var pts := PackedVector2Array()
	var steps := 14
	for k in steps + 1:
		var phi := -PI * 0.5 + PI * k / steps
		var p := dir * cos(phi) + perp * sin(phi)
		pts.append(c + Vector2(p.x, p.y * squash) * r)
	for k in range(steps, -1, -1):
		var phi := -PI * 0.5 + PI * k / steps
		var p := dir * cos(phi) * (1.0 - 2.0 * thick) + perp * sin(phi)
		pts.append(c + Vector2(p.x, p.y * squash) * r)
	return pts


## Inked ring on the floor at the true reach (gameplay: it never grows).
func _reach_ring(feet: Vector2, run: Dictionary, al: float) -> void:
	if float(run.reach) > 0.0:
		v._draw_ring(feet, float(run.reach), run.colors, al, 3.0)


func _wash(center: Vector2, radius: float, color: Color) -> void:
	if _reduced():
		return
	v.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(radius, color)
	v.draw_set_transform(Vector2.ZERO)


# --- Hourglass (Time Warp) ---

func _hourglass_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var face := reach * CLOCK_SCALE
	if at < a.startup:
		var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		_wash(feet, face, Color(colors[0], 0.2 * al))
		_clock_face(feet, face * (0.6 + 0.4 * _ease(p)), colors, al * (0.5 + 0.5 * p), -p * p * TAU * CLOCK_REWIND_TURNS, -1)
		_reach_ring(feet, run, 0.6 * al)
		return
	var u := clampf(float(at - a.startup + 1) / SHATTER_TICKS, 0.0, 1.0)
	# The time blast: two rings race out to the reach, the second a beat behind; tick marks fly with them.
	if u < 1.0:
		var e := _ease(u)
		v._draw_ring(feet, reach * (0.3 + 0.8 * e), colors, al * (1.0 - u), 5.0)
		var brass := [ArenaView.STYLE.grace, ArenaView.STYLE.grace_pale]
		v._draw_ring(feet, reach * _ease(maxf(u * 1.4 - 0.4, 0.0)), brass, al * (1.0 - u), 3.0)
		for k in 24:
			var dir := Vector2.from_angle(TAU * k / 24.0)
			var from: Vector2 = v._ground(feet, dir * face * (0.5 + 0.8 * e))
			var to: Vector2 = v._ground(feet, dir * face * (0.58 + 0.9 * e))
			v.draw_line(from, to, Color(ArenaView.STYLE.ink, 0.7 * al * (1.0 - u)), 6.0)
			v.draw_line(from, to, Color(colors[1], al * (1.0 - u)), 2.5)
	_shards(feet, face, colors, u, al)
	_reach_ring(feet, run, al * (1.0 - u * 0.6))


## The clock face: a brass rim, hour marks, and two hands at `turn` (a sweep of the face's colour trails
## them, showing which way they spin). `stopped` >= 0 freezes the hands there.
func _clock_face(feet: Vector2, r: float, colors: Array, al: float, turn: float, _stopped: int) -> void:
	var ink := ArenaView.STYLE.ink
	var brass := ArenaView.STYLE.grace
	v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(ink, 0.75 * al), 11.0)
	v._arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(brass, al), 6.0)
	v._arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(ArenaView.STYLE.grace_pale, al), 1.5)
	v._arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 40, Color(ink, 0.6 * al), 5.0)
	v._arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 40, Color(colors[0], al), 3.0)
	for k in 12:
		var dir := Vector2.from_angle(TAU * k / 12.0 - PI * 0.5)
		var o := dir.orthogonal()
		if k % 3 == 0:
			var wedge := PackedVector2Array([dir * r * 0.97 + o * r * 0.06, dir * r * 0.97 - o * r * 0.06, dir * r * 0.82])
			v._inked(wedge, Color(brass, al), 2.5)
		else:
			v.draw_line(dir * r * 0.86, dir * r * 0.96, Color(ink, 0.7 * al), 5.0)
			v.draw_line(dir * r * 0.86, dir * r * 0.96, Color(colors[1], al), 2.5)
	# The sweep the long hand has just passed through, then the hands.
	var long := Vector2.from_angle(turn - PI * 0.5)
	var short := Vector2.from_angle(turn / 12.0 - PI * 0.5)
	var sweep := PackedVector2Array([Vector2.ZERO])
	for k in 9:
		sweep.append(Vector2.from_angle(turn - PI * 0.5 + 0.9 * k / 8.0) * r * 0.74)
	v.draw_colored_polygon(sweep, Color(colors[0], 0.35 * al))
	for hand in [[long, 0.74, 9.0, 5.0], [short, 0.5, 12.0, 7.0]]:
		var tip: Vector2 = hand[0] * r * float(hand[1])
		v.draw_line(-hand[0] * r * 0.1, tip, Color(ink, 0.85 * al), float(hand[2]))
		v.draw_line(-hand[0] * r * 0.1, tip, Color(brass, al), float(hand[3]))
	v._facet(Vector2.ZERO, 10.0, Color(ink, 0.85 * al))
	v._facet(Vector2.ZERO, 7.0, Color(brass, al))
	v.draw_set_transform(Vector2.ZERO)


## The face's wedges flying out and settling on the floor (u 0 to 1 over SHATTER_TICKS, then lying).
func _shards(feet: Vector2, face: float, colors: Array, u: float, al: float) -> void:
	var e := _ease(u)
	for k in SHARDS:
		var mid := TAU * (k + 0.5) / SHARDS - PI * 0.5
		var dir := Vector2.from_angle(mid)
		var dist := face * (0.55 + (SHARD_REACH - 0.55) * e) * (0.9 + 0.2 * v._hash(k, 41))
		var at: Vector2 = v._ground(feet, dir * dist) - Vector2(0, SHARD_LIFT * sin(PI * u) * (0.6 + 0.4 * v._hash(k, 43)))
		# A piece of the face's rim: a brass outer edge, the dial's colour behind it, a broken inner edge.
		var size := face * SHARD_SIZE * (0.8 + 0.4 * v._hash(k, 45))
		var spin := mid + PI * 0.5 + u * 5.0 * (1.0 if k % 2 == 0 else -1.0)
		var squash := ArenaView.Y_SCALE if u >= 1.0 else 1.0
		var along := Vector2(cos(spin), sin(spin) * squash)
		var inward := Vector2(cos(spin + PI * 0.5), sin(spin + PI * 0.5) * squash)
		var outer_a := at - along * size * 0.5
		var outer_b := at + along * size * 0.5
		var pts := PackedVector2Array([outer_a, outer_b, at + along * size * 0.3 + inward * size * 0.42,
			at + inward * size * (0.2 + 0.25 * v._hash(k, 47)), at - along * size * 0.32 + inward * size * 0.45])
		v._inked(pts, Color(ArenaView.STYLE.ink.lerp(colors[0], 0.6), 0.92 * al), 2.5)
		v.draw_line(outer_a, outer_b, Color(ArenaView.STYLE.grace, al), maxf(3.0, size * 0.16))
		v.draw_line(outer_a.lerp(outer_b, 0.4), outer_a.lerp(outer_b, 0.4) + inward * size * 0.25,
			Color(colors[1], al), 2.0)


func _hourglass_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var top := feet - Vector2(0, v._head_top(f) + HOURGLASS_LIFT)
	if at < a.startup + a.active:
		# The hourglass: its sand runs up through the startup (rewind), it flips over the active frames.
		var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		var flip := clampf(float(at - a.startup + 1) / a.active, 0.0, 1.0)
		_hourglass(top, HOURGLASS_HEIGHT * (0.6 + 0.4 * _ease(p * 2.0)), colors, al * clampf(p * 3.0, 0.0, 1.0), p, flip * PI)
		return
	# Recovery: a ring of ticks running forward round the caster (the speed-up), fading.
	var rec := clampf(float(at - a.startup - a.active) / maxf(a.recovery, 1.0), 0.0, 1.0)
	var r := float(run.reach) * TICK_RING
	var turn := v.sim.tick * 0.25
	for k in 12:
		var ang := turn + TAU * k / 12.0
		var at_pt: Vector2 = v._ground(feet, Vector2.from_angle(ang) * r) - Vector2(0, 30)
		var d := Vector2.from_angle(ang)
		v.draw_line(at_pt, at_pt + Vector2(d.x, d.y * ArenaView.Y_SCALE) * 10.0, Color(ArenaView.STYLE.ink, 0.6 * al * (1.0 - rec)), 5.0)
		v.draw_line(at_pt, at_pt + Vector2(d.x, d.y * ArenaView.Y_SCALE) * 10.0, Color(ArenaView.STYLE.grace, al * (1.0 - rec)), 2.5)


## An hourglass `h` tall at `c`, turned by `turn`: brass caps, glass bulbs, sand `p` of the way up.
func _hourglass(c: Vector2, h: float, colors: Array, al: float, p: float, turn: float) -> void:
	if al <= 0.01:
		return
	var ink := ArenaView.STYLE.ink
	var w := h * 0.42
	v.draw_set_transform(c, turn, Vector2.ONE)
	var upper := PackedVector2Array([Vector2(-w, -h * 0.45), Vector2(w, -h * 0.45), Vector2(w * 0.1, 0), Vector2(-w * 0.1, 0)])
	var lower := PackedVector2Array([Vector2(-w * 0.1, 0), Vector2(w * 0.1, 0), Vector2(w, h * 0.45), Vector2(-w, h * 0.45)])
	v._inked(upper, Color(colors[0], 0.3 * al), 3.0)
	v._inked(lower, Color(colors[0], 0.3 * al), 3.0)
	# Sand: the top fills as the bottom empties (it runs up: time rewinds).
	var up := clampf(p, 0.0, 1.0)
	var top_fill := 0.45 * h * up
	if top_fill > 1.0:
		var k := top_fill / (h * 0.45)
		v.draw_colored_polygon(PackedVector2Array([Vector2(-w, -h * 0.45), Vector2(w, -h * 0.45),
			Vector2(w * (1.0 - 0.9 * k), -h * 0.45 + top_fill), Vector2(-w * (1.0 - 0.9 * k), -h * 0.45 + top_fill)]),
			Color(colors[1], al))
	var low := 0.45 * h * (1.0 - up)
	if low > 1.0:
		var k := low / (h * 0.45)
		v.draw_colored_polygon(PackedVector2Array([Vector2(-w * (0.1 + 0.9 * (1.0 - k)), h * 0.45 - low),
			Vector2(w * (0.1 + 0.9 * (1.0 - k)), h * 0.45 - low), Vector2(w, h * 0.45), Vector2(-w, h * 0.45)]),
			Color(colors[1], al))
	v.draw_line(Vector2(0, h * 0.4), Vector2(0, -h * 0.4), Color(colors[1], 0.8 * al), 2.0)
	for y in [-h * 0.5, h * 0.5]:
		var cap := PackedVector2Array([Vector2(-w * 1.25, y - 4), Vector2(w * 1.25, y - 4), Vector2(w * 1.25, y + 4), Vector2(-w * 1.25, y + 4)])
		v._inked(cap, Color(ArenaView.STYLE.grace, al), 2.5)
	v.draw_line(Vector2(-w * 1.05, -h * 0.5), Vector2(-w * 1.05, h * 0.5), Color(ink, 0.8 * al), 4.0)
	v.draw_line(Vector2(w * 1.05, -h * 0.5), Vector2(w * 1.05, h * 0.5), Color(ink, 0.8 * al), 4.0)
	v.draw_set_transform(Vector2.ZERO)


func _hourglass_after(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.origin)
	var face := float(run.reach) * CLOCK_SCALE
	_shards(feet, face, run.colors, 1.0, al * 0.55)


# --- Constellation (Starfall) ---

## Where star k lands on the floor (screen) and hangs in the sky; k == STARS is the great star.
func _star_spot(run: Dictionary, feet: Vector2, k: int) -> Array:
	var reach := float(run.reach)
	var floor_pt := feet
	if k < STARS:
		var ang := TAU * (k + v._hash(int(run.seed), k) * 0.8) / STARS
		floor_pt = v._ground(feet, Vector2.from_angle(ang) * reach * (0.3 + 0.62 * v._hash(k, int(run.seed) + 3)))
	var sky := floor_pt + Vector2(SKY_LEAN + (v._hash(k, 51) - 0.5) * 60.0, -SKY_HEIGHT - 50.0 * v._hash(k, 53))
	if k == STARS:
		sky = feet + Vector2(SKY_LEAN * 0.6, -SKY_HEIGHT - 70.0)
	return [floor_pt, sky]


## The tick (of the run, from its start) star k lands.
func _land_tick(a: ActionData, k: int) -> int:
	if k == STARS:
		return a.startup + a.active - 3
	return a.startup + 2 + int(float(k) * float(a.active - 8) / STARS)


func _constellation_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	_wash(feet, float(run.reach), Color(colors[0], 0.16 * al))
	_reach_ring(feet, run, al * (0.6 if at < a.startup else 0.8))
	var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	for k in STARS + 1:
		var spot: Vector2 = _star_spot(run, feet, k)[0]
		var shown := clampf(p * (STARS + 1) * 1.4 - k, 0.0, 1.0)
		var land := _land_tick(a, k)
		if shown <= 0.0 or at >= land:
			continue
		# A mark on the floor where the star will land, tightening as it nears.
		var near := clampf(1.0 - float(land - at) / (STAR_FALL + 4), 0.0, 1.0)
		var r := (14.0 if k < STARS else 30.0) * (1.4 - 0.5 * near)
		v.draw_set_transform(spot, PI * 0.25 * near, Vector2(1.0, ArenaView.Y_SCALE))
		var mark := PackedVector2Array()
		for n in 8:
			mark.append(Vector2.from_angle(TAU * n / 8.0) * (r if n % 2 == 0 else r * 0.35))
		mark.append(mark[0])
		v.draw_polyline(mark, Color(ArenaView.STYLE.ink, 0.6 * al * shown), 5.0)
		v.draw_polyline(mark, Color(colors[1], al * shown * (0.5 + 0.5 * near)), 2.0)
		v.draw_set_transform(Vector2.ZERO)


func _constellation_air(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.origin)
	var a: ActionData = run.action
	var at := int(run.at) if int(run.ended) < 0 else a.startup + a.active + a.recovery + v.sim.tick - int(run.ended)
	var colors: Array = run.colors
	var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	var done := at >= a.startup + a.active
	# The constellation: stars light one by one through the startup, lines drawn between them; a star goes
	# dark when it falls. After the shower its lines drift up and fade.
	var drift := 0.0 if not done else float(at - a.startup - a.active) * 0.8
	var line_alpha := al * (1.0 if not done else clampf(1.0 - drift / 60.0, 0.0, 1.0))
	var prev := Vector2.ZERO
	for k in STARS + 1:
		var sky: Vector2 = _star_spot(run, feet, k)[1] - Vector2(0, drift)
		var shown := clampf(p * (STARS + 1) * 1.4 - k, 0.0, 1.0)
		if k > 0 and shown > 0.0 and line_alpha > 0.01:
			v.draw_line(prev, prev.lerp(sky, shown), Color(ArenaView.STYLE.ink, 0.5 * line_alpha), 4.0)
			v.draw_line(prev, prev.lerp(sky, shown), Color(colors[1], 0.55 * line_alpha), 1.5)
		prev = sky
		var start := _land_tick(a, k) - STAR_FALL
		if shown > 0.0 and at < start:
			var twinkle := 0.85 + 0.15 * sin(v.sim.tick * 0.3 + k)
			_star(sky, (7.0 if k < STARS else 13.0) * twinkle * shown, 4, Color(colors[0], al), Color(colors[1], al), 0.0, 2.0)
	if int(run.ended) >= 0:
		return
	# The fall and the landings.
	for k in STARS + 1:
		var land := _land_tick(a, k)
		var spots := _star_spot(run, feet, k)
		var since := at - (land - STAR_FALL)
		var great := k == STARS
		if since >= 0 and since < STAR_FALL:
			var u := float(since + 1) / STAR_FALL
			var head: Vector2 = (spots[1] as Vector2).lerp(spots[0], u * u)
			var along: Vector2 = ((spots[0] as Vector2) - (spots[1] as Vector2)).normalized()
			_falling_star(head, along, GREAT_STAR_RADIUS if great else STAR_RADIUS,
				GREAT_STAR_TAIL if great else STAR_TAIL, colors, al, k)
		var after := at - land
		if after >= 0 and after < STAR_LAND:
			var u := float(after) / STAR_LAND
			var spot: Vector2 = spots[0]
			var scale := 2.2 if great else 1.0
			v._draw_ring(spot, LAND_RING * scale * _ease(u), colors, al * (1.0 - u), 4.0 if great else 3.0)
			if great:
				v._draw_ring(spot, float(run.reach) * 1.1 * _ease(u), colors, al * (1.0 - u), 5.0)
			_star(spot - Vector2(0, 8), LAND_BURST * scale * (1.0 - 0.6 * u), 8, Color(colors[0], al * (1.0 - u)),
				Color(colors[1], al * (1.0 - u)), u * 0.6, 3.0)
			if after == 0:
				v.note_light(v, spot, LAND_RING * scale * 2.0, colors[0])


## A falling star: a tapered tail behind it, then an inked five-point star with a bright heart.
func _falling_star(head: Vector2, along: Vector2, r: float, tail: float, colors: Array, al: float, k: int) -> void:
	var side := along.orthogonal()
	var back := head - along * tail
	v.draw_colored_polygon(PackedVector2Array([head + side * r * 0.8, back, head - side * r * 0.8]), Color(colors[0], 0.55 * al))
	v.draw_colored_polygon(PackedVector2Array([head + side * r * 0.35, head - along * tail * 0.6, head - side * r * 0.35]),
		Color(colors[1], 0.8 * al))
	v._facet(head, r * 1.6, Color(colors[0], 0.3 * al))
	_star(head, r, 5, Color(colors[0], al), Color(colors[1], al), v.sim.tick * 0.2 + k, 3.0)


func _constellation_after(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.origin)
	for k in STARS + 1:
		var spot: Vector2 = _star_spot(run, feet, k)[0]
		var r := (20.0 if k < STARS else 46.0)
		v.draw_set_transform(spot, v._hash(k, int(run.seed)) * TAU, Vector2(1.0, ArenaView.Y_SCALE))
		var pts := PackedVector2Array()
		for n in 10:
			pts.append(Vector2.from_angle(TAU * n / 10.0) * (r if n % 2 == 0 else r * 0.42))
		v.draw_colored_polygon(pts, Color(ArenaView.STYLE.ink, 0.45 * al))
		pts.append(pts[0])
		v.draw_polyline(pts, Color(run.colors[0], 0.7 * al), 2.0)
		v.draw_set_transform(Vector2.ZERO)


# --- Tempest (Eye of the Storm) ---

func _reaping(run: Dictionary) -> bool:
	var a: ActionData = run.action
	return a != null and String(a.id).ends_with("_reap")


## The floor and the wall: `front` draws the half of the wall in front of the body (else the back half
## and everything on the floor).
func _tempest_floor(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var holy: Array = ArenaView.STYLE.type_colors(&"holy")
	if _reaping(run):
		if front:
			return
		# The reap: golden blades thrown out from the eye, spinning, past the reach.
		var u := clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
		_reach_ring(feet, run, al * (1.0 - u))
		for k in REAP_BLADES:
			var ang := TAU * k / REAP_BLADES + u * 2.2
			var dir := Vector2.from_angle(ang)
			var c: Vector2 = v._ground(feet, dir * reach * (0.45 + (REAP_REACH - 0.45) * _ease(u))) - Vector2(0, 26)
			var lune := _lune(c, REAP_BLADE * (1.0 - 0.3 * u), Vector2.from_angle(ang + PI * 0.5), 0.32)
			v._inked(lune, Color(holy[0], al * (1.0 - u * 0.7)), 3.0)
			v.draw_polyline(_lune(c, REAP_BLADE * (1.0 - 0.3 * u) * 0.92, Vector2.from_angle(ang + PI * 0.5), 0.1),
				Color(holy[1], al * (1.0 - u)), 1.5)
		return
	if not front:
		var gust := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		_wash(feet, reach, Color(colors[0], 0.14 * al))
		_reach_ring(feet, run, al * 0.8)
		# Gusts spiral in from beyond the reach while it gathers, and stay as the floor's swirl.
		for k in GUST_ARMS:
			var pts := PackedVector2Array()
			var n_pts := 14
			for n in n_pts:
				var u := float(n) / (n_pts - 1)
				if u > gust:
					break
				var ang := TAU * k / GUST_ARMS + (1.0 - u) * GUST_TURN + v.sim.tick * 0.07
				pts.append(v._ground(feet, Vector2.from_angle(ang) * reach * lerpf(GUST_FROM, 0.3, u)))
			if pts.size() >= 2:
				v.draw_polyline(pts, Color(ArenaView.STYLE.ink, 0.55 * al), 7.0)
				v.draw_polyline(pts, Color(colors[0], 0.85 * al), 4.0)
				v.draw_polyline(pts, Color(colors[1], al), 1.5)
		# The calm eye under the caster, in the reap's gold.
		var pulse := 0.9 + 0.1 * sin(v.sim.tick * 0.25)
		v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, reach * EYE_RING * pulse, 0.0, TAU, 24, Color(ArenaView.STYLE.ink, 0.6 * al), 6.0)
		v._arc(Vector2.ZERO, reach * EYE_RING * pulse, 0.0, TAU, 24, Color(holy[0], al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if at < a.startup:
		return
	# The wall of wind: bands turning round the caster at each level, wider as they rise.
	var since := at - a.startup
	var rise := clampf(float(since + 1) / 6.0, 0.0, 1.0)
	for l in WALL_LEVELS:
		var r := reach * (1.0 + WALL_FLARE * l)
		var h := WALL_STEP * l * rise
		var spin := v.sim.tick * WALL_SPIN * (1.0 + 0.15 * l) + l * 0.7
		v.draw_set_transform(feet - Vector2(0, h), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		for s in WALL_SEGMENTS:
			var from := spin + TAU * s / WALL_SEGMENTS
			for part in _halves(from, from + WALL_SEGMENT, front):
				v._arc(Vector2.ZERO, r, part[0], part[1], 16, Color(ArenaView.STYLE.ink, 0.65 * al), 15.0)
				v._arc(Vector2.ZERO, r, part[0], part[1], 16, Color(colors[0], 0.85 * al), 10.0)
				v._arc(Vector2.ZERO, r, part[0] + (part[1] - part[0]) * 0.4, part[1], 10, Color(colors[1], al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	# Debris whirled up the wall.
	if front:
		for k in 10:
			var up := fmod(v.sim.tick / 40.0 + v._hash(k, 61), 1.0)
			var ang := v.sim.tick * WALL_SPIN * 1.2 + TAU * v._hash(k, 63)
			if sin(ang) < 0.0:
				continue
			var at_pt: Vector2 = v._ground(feet, Vector2.from_angle(ang) * reach * (1.0 + WALL_FLARE * WALL_LEVELS * up)) \
				- Vector2(0, WALL_STEP * WALL_LEVELS * up)
			v._facet(at_pt, 3.5, Color(ArenaView.STYLE.bone, 0.8 * al * (1.0 - up)))


## The parts of the arc from..to on the front (sin >= 0, nearer the camera) or back half of a floor circle.
func _halves(from: float, to: float, front: bool) -> Array:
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


func _tempest_air(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.pos)
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var ended := int(run.ended) >= 0
	var center := feet - Vector2(0, CLOUD_HEIGHT)
	var grow := 1.0
	var spread := 0.0
	if ended:
		spread = clampf(float(v.sim.tick - int(run.ended)) / 30.0, 0.0, 1.0) + 0.6
	elif _reaping(run):
		spread = clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0) * 0.6
	else:
		grow = _ease(float(at + 1) / a.startup)
	var cloud_al := al * (1.0 - clampf(spread - 0.6, 0.0, 1.0))
	if cloud_al <= 0.01:
		return
	# The cloud: a ring of dark puffs with a lit top, round a hole (the eye) the light comes through.
	var cr := reach * CLOUD_SCALE * (0.4 + 0.6 * grow) * (1.0 + spread * 0.6)
	for k in CLOUD_PUFFS:
		var ang := TAU * k / CLOUD_PUFFS + v.sim.tick * 0.01
		var at_pt := center + Vector2(cos(ang) * cr, sin(ang) * cr * 0.32)
		var r := (22.0 + 12.0 * v._hash(k, int(run.seed))) * (0.5 + 0.5 * grow)
		# A flat billow, not a rock: squashed, dark, its underside lit by the storm's own light.
		v.draw_set_transform(at_pt, 0.0, Vector2(1.25, CLOUD_SQUASH))
		v._facet(Vector2.ZERO, r + 3.0, Color(ArenaView.STYLE.ink, 0.8 * cloud_al))
		v._facet(Vector2.ZERO, r, Color(ArenaView.STYLE.void_color.lerp(colors[0], 0.22), 0.95 * cloud_al))
		v._arc(Vector2.ZERO, r * 0.8, 0.3, PI - 0.3, 10, Color(colors[0], 0.8 * cloud_al), 3.0)
		v.draw_set_transform(Vector2.ZERO)
	if ended:
		return
	if _reaping(run):
		# A column of light comes down through the eye onto the caster.
		var holy: Array = ArenaView.STYLE.type_colors(&"holy")
		var u := clampf(float(at + 1) / (a.startup + a.active + REAP_EXTRA), 0.0, 1.0)
		var w := 46.0 * (1.0 - u) + 8.0
		v.draw_line(center, feet, Color(ArenaView.STYLE.ink, 0.4 * al * (1.0 - u)), w + 6.0)
		v.draw_line(center, feet, Color(holy[0], 0.7 * al * (1.0 - u)), w)
		v.draw_line(center, feet, Color(holy[1], al * (1.0 - u)), w * 0.35)
		if at == 0:
			v.note_light(v, feet, reach * 2.0, holy[0])
		return
	# Flickers inside the cloud through the startup; through the storm, a bolt down into the wall every rehit.
	if at < a.startup:
		if v.sim.tick % 5 < 2:
			var ang := TAU * v._hash(v.sim.tick / 5, 71)
			var p0 := center + Vector2(cos(ang) * cr * 0.8, sin(ang) * cr * 0.25)
			v._draw_bolt(p0, p0 + Vector2(cr * 0.5, 14.0), Color(colors[1], 0.7 * al), 2.5, v.sim.tick)
		return
	var since := at - a.startup
	var every := maxi(a.rehit_interval, 3)
	var n := since / every
	var age := since % every
	if age < BOLT_TICKS:
		for b in 2:
			var ang := TAU * v._hash(n * 2 + b, int(run.seed) + 7)
			var foot: Vector2 = v._ground(feet, Vector2.from_angle(ang) * reach)
			var top := center + Vector2(cos(ang) * cr * 0.7, sin(ang) * cr * 0.22)
			var fade := 1.0 - float(age) / BOLT_TICKS
			v._draw_bolt(top, foot, Color(ArenaView.STYLE.ink, 0.8 * al * fade), 13.0, n * 5 + b)
			v._draw_bolt(top, foot, Color(colors[0], al * fade), 8.0, n * 5 + b)
			v._draw_bolt(top, foot, Color(colors[1], al * fade), 3.0, n * 5 + b)
			_star(foot - Vector2(0, 6), 18.0 * fade, 6, Color(colors[0], al * fade), Color(colors[1], al * fade), ang, 2.5)
			if age == 0:
				v.note_light(v, foot, 120.0, colors[0])


func _tempest_after(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.pos)
	var reach := float(run.reach)
	for k in GUST_ARMS:
		var pts := PackedVector2Array()
		for n in 12:
			var u := float(n) / 11.0
			var ang := TAU * k / GUST_ARMS + (1.0 - u) * GUST_TURN + int(run.seed)
			pts.append(v._ground(feet, Vector2.from_angle(ang) * reach * lerpf(1.2, 0.35, u)))
		v.draw_polyline(pts, Color(ArenaView.STYLE.ink, 0.45 * al), 5.0)
		v.draw_polyline(pts, Color(run.colors[0], 0.35 * al), 2.0)


# --- Quarry (Hunt's End) ---

func _prey_feet(run: Dictionary) -> Vector2:
	var t := int(run.target)
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		return v.to_screen(v.sim.fighters[t].pos)
	return v.to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.target_pos)


## Ticks since the run started (the whole chain: the dash, the volley, the finisher).
func _run_tick(run: Dictionary) -> int:
	return v.sim.tick - int(run.start)


func _part(run: Dictionary) -> StringName:
	var a: ActionData = run.action
	if a == null:
		return &""
	var id := String(a.id)
	if id.ends_with("_volley"):
		return &"volley"
	if id.ends_with("_finisher"):
		return &"finisher"
	return &"dash"


func _quarry_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	if _part(run) != &"dash":
		# The killing ground: a ring round the prey, chevrons pointing in, closing while the knives land.
		var prey := _prey_feet(run)
		var close := clampf(float(_run_tick(run)) / 50.0, 0.0, 1.0)
		var r := GROUND_RING * (1.2 - 0.3 * close)
		_wash(prey, r, Color(colors[0], 0.16 * al))
		v._draw_ring(prey, r, colors, al, 4.0)
		for k in GROUND_CHEVRONS:
			var ang := TAU * k / GROUND_CHEVRONS - v.sim.tick * 0.03
			var dir := Vector2.from_angle(ang)
			var o := dir.orthogonal()
			var tip: Vector2 = v._ground(prey, dir * r * 0.8)
			var chev := PackedVector2Array([v._ground(prey, dir * r * 1.0 + o * 12.0), tip, v._ground(prey, dir * r * 1.0 - o * 12.0)])
			v.draw_polyline(chev, Color(ArenaView.STYLE.ink, 0.7 * al), 7.0)
			v.draw_polyline(chev, Color(colors[0], al), 3.5)
		return
	# The hunter flies as an arrow: a shaft from where it set off, fletching at the start.
	var origin := v.to_screen(run.origin)
	var k := at - a.move_start
	if k < 0:
		return
	var chest := Vector2(0, -ArenaView.RIG.hip_height)
	var from := origin + chest
	var to := feet + chest
	if from.distance_to(to) < 8.0:
		return
	var along := (to - from).normalized()
	var side := along.orthogonal()
	v.draw_line(from, to, Color(ArenaView.STYLE.ink, 0.7 * al), 8.0)
	v.draw_line(from, to, Color(colors[0], al), 4.0)
	v.draw_line(from, to, Color(colors[1], 0.8 * al), 1.5)
	for n in 3:
		var base := from + along * (6.0 + 12.0 * n)
		var vane := PackedVector2Array([base, base - along * 16.0 + side * 12.0, base - along * 6.0, base - along * 16.0 - side * 12.0])
		v._inked(vane, Color(colors[0], al), 2.0)


func _quarry_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := _prey_feet(run)
	var chest := prey - Vector2(0, ArenaView.RIG.hip_height + 8.0)
	var t := _run_tick(run)
	var part := _part(run)
	var ended := int(run.ended) >= 0
	var a: ActionData = run.action
	var at := int(run.at)
	# The reticle: brackets snapping in onto the prey, turning a quarter as they lock; at the finisher they
	# close tighter and turn again, then fade.
	var lock := _ease(float(t + 1) / LOCK_TICKS)
	var size := RETICLE * (1.0 + RETICLE_WIDE * (1.0 - lock))
	var turn := (1.0 - lock) * PI * 0.5
	var ret_al := al
	if part == &"finisher" or ended:
		var fin := clampf(float(at + 1) / 10.0, 0.0, 1.0) if not ended else 1.0
		size *= 1.0 - 0.3 * fin
		turn += PI * 0.25 * fin
		ret_al *= 1.0 - (clampf(float(v.sim.tick - int(run.ended)) / 12.0, 0.0, 1.0) if ended else 0.0)
	if ret_al > 0.01:
		v.draw_set_transform(chest, turn, Vector2.ONE)
		for c in 4:
			var corner := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c) * size
			var d1 := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c + PI * 0.75) * size * 0.45
			var d2 := Vector2.from_angle(PI * 0.25 + PI * 0.5 * c - PI * 0.75) * size * 0.45
			var bracket := PackedVector2Array([corner + d1, corner, corner + d2])
			v.draw_polyline(bracket, Color(ArenaView.STYLE.ink, 0.8 * ret_al), 9.0)
			v.draw_polyline(bracket, Color(colors[0], ret_al), 5.0)
			v.draw_polyline(bracket, Color(colors[1], ret_al), 1.5)
		var pip := PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
		v._inked(pip, Color(colors[0], ret_al), 2.0)
		v.draw_set_transform(Vector2.ZERO)
	if ended:
		return
	# Before the dash: an aim line runs from the hunter to the prey.
	if part == &"dash" and at < a.move_start + 2:
		var me := v.to_screen(run.pos) - Vector2(0, ArenaView.RIG.hip_height)
		var span := chest - me
		for n in 7:
			var u0 := fmod(n / 7.0 + v.sim.tick * 0.05, 1.0)
			var p0 := me + span * u0
			v.draw_line(p0, p0 + span * 0.07, Color(colors[1], 0.7 * al), 3.0)
	# The volley: two knives fly in each rehit and stick in a ring round the prey.
	if part == &"volley":
		var every := maxi(a.rehit_interval, 2)
		var since := at - a.startup
		var count := mini(KNIVES_MAX, (since / every + 1) * 2)
		for k in count:
			var arrive := (k / 2) * every + (k % 2) * (every / 2)
			var fly := clampf(float(since - arrive + KNIFE_FLY) / KNIFE_FLY, 0.0, 1.0)
			if fly <= 0.0:
				continue
			var ang := TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX
			var dir := Vector2.from_angle(ang)
			var dist := lerpf(KNIFE_FROM, KNIFE_STUCK, fly * fly)
			var at_pt := chest + Vector2(dir.x, dir.y * 0.7) * dist
			_knife(at_pt, (chest - at_pt).normalized(), KNIFE_LENGTH, colors, al, fly < 1.0)
	if part == &"finisher":
		# The ring of knives bursts out; the great blade is thrown through the prey.
		var u := clampf(float(at + 1) / THROW_TICKS, 0.0, 1.0)
		for k in KNIVES_MAX:
			var ang := TAU * (k + v._hash(int(run.seed), k) * 0.6) / KNIVES_MAX
			var dir := Vector2.from_angle(ang)
			var at_pt := chest + Vector2(dir.x, dir.y * 0.7) * (KNIFE_STUCK + 90.0 * _ease(u)) + Vector2(0, 50.0 * u * u)
			_knife(at_pt, Vector2(dir.x, dir.y * 0.7).normalized().rotated(u * 4.0), KNIFE_LENGTH, colors, al * (1.0 - u), false)
		var along := v._screen_dir(int(run.facing))
		var me := v.to_screen(run.pos) - Vector2(0, ArenaView.RIG.shoulder_height)
		var flight := me.lerp(chest + along * THROW_PAST, _ease(u))
		if u < 1.0:
			v.draw_line(flight - along * 90.0, flight, Color(colors[0], 0.6 * al * (1.0 - u)), 14.0)
			v.draw_line(flight - along * 60.0, flight, Color(colors[1], al * (1.0 - u)), 4.0)
			_knife(flight, along.rotated(u * 9.0), KNIFE_LENGTH * GREAT_BLADE, colors, al, true)


## A knife: an inked blade pointing along `dir`, a short guard and a wrapped grip; `flying` adds a streak.
func _knife(tip_at: Vector2, dir: Vector2, length: float, colors: Array, al: float, flying: bool) -> void:
	if al <= 0.01:
		return
	dir = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var side := dir.orthogonal()
	var w := length * 0.16
	var tip := tip_at
	var base := tip - dir * length * 0.65
	var blade := PackedVector2Array([tip, base + side * w, base - dir * 2.0, base - side * w])
	v._inked(blade, Color(ArenaView.STYLE.bone, al), maxf(2.0, length * 0.07))
	v.draw_line(tip, base, Color(colors[0], 0.8 * al), maxf(1.5, length * 0.05))
	v.draw_line(base + side * w * 1.5, base - side * w * 1.5, Color(ArenaView.STYLE.ink, al), maxf(3.0, length * 0.1))
	v.draw_line(base, base - dir * length * 0.35, Color(ArenaView.STYLE.ink, al), maxf(4.0, length * 0.16))
	v.draw_line(base, base - dir * length * 0.35, Color(colors[0], al), maxf(2.0, length * 0.09))
	if flying:
		v.draw_line(base - dir * length * 0.4, base - dir * length * 1.4, Color(colors[1], 0.5 * al), 2.0)


func _quarry_after(run: Dictionary, al: float) -> void:
	var prey := v.to_screen(run.target_pos if int(run.target) < 0 else run.hit_pos)
	for k in KNIVES_MAX:
		var ang := TAU * v._hash(int(run.seed) + k, 81)
		var at_pt: Vector2 = v._ground(prey, Vector2.from_angle(ang) * (60.0 + 70.0 * v._hash(k, 83)))
		var dir := Vector2.from_angle(ang + (v._hash(k, 85) - 0.5) * 2.0)
		_knife(at_pt, Vector2(dir.x, dir.y * ArenaView.Y_SCALE), KNIFE_LENGTH * 0.8, run.colors, al * 0.85, false)


# --- New moon (Nightfall Execution) ---

func _moon_floor(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var night := ArenaView.STYLE.void_color
	var along := v._screen_dir(int(run.facing))
	# The moon rises behind the caster through the startup and sets into the cut.
	var rise := _ease(float(at + 1) / a.startup)
	var set := 0.0
	if int(run.hit_tick) >= 0:
		set = clampf(float(v.sim.tick - int(run.hit_tick)) / 4.0, 0.0, 1.0)
	var moon_al := al * rise * (1.0 - set)
	if moon_al > 0.01:
		var c := feet + Vector2(-along.x * MOON_BACK, -(v._head_top(f) + MOON_LIFT) + (1.0 - rise) * 40.0)
		var r := MOON_RADIUS * (0.7 + 0.3 * rise) * (1.0 - 0.5 * set)
		v._facet(c, r * 1.3, Color(colors[0], 0.22 * moon_al))
		v._facet(c, r * 1.05, Color(colors[0], 0.18 * moon_al))
		var lune := _lune(c, r, Vector2(-1.0 if along.x >= 0.0 else 1.0, 0.25).normalized(), 0.36)
		v._inked(lune, Color(colors[1], moon_al), 3.5)
		v.draw_polyline(_lune(c, r * 0.86, Vector2(-1.0 if along.x >= 0.0 else 1.0, 0.25).normalized(), 0.12),
			Color(colors[0], 0.8 * moon_al), 2.0)
	# Shadow lifting off the feet as the caster vanishes.
	if at < a.startup + 4:
		for n in 8:
			var up := fmod(v.sim.tick / 18.0 + v._hash(n, 91), 1.0)
			var at_pt := feet + Vector2((v._hash(n, 93) - 0.5) * 60.0, -v._head_top(f) * 0.9 * up)
			v._facet(at_pt, 9.0 * (1.0 - up) + 2.0, Color(night, 0.7 * al * (1.0 - up)))
	# The ribbon of night along the dash, stars glinting in it.
	var k := at - a.move_start
	if k >= 0:
		var origin := v.to_screen(run.origin)
		var span := feet - origin
		if span.length() > 8.0:
			var dir := span.normalized()
			var side := dir.orthogonal()
			var fade := 1.0 if int(run.hit_tick) < 0 else 1.0 - clampf(float(v.sim.tick - int(run.hit_tick)) / 20.0, 0.0, 1.0)
			var band := PackedVector2Array([origin + side * 4.0, feet + side * RIBBON_WIDTH * 0.5,
				feet + dir * 10.0, feet - side * RIBBON_WIDTH * 0.5, origin - side * 4.0])
			v._inked(band, Color(night, 0.8 * al * fade), 3.0)
			v.draw_line(origin, feet, Color(colors[0], 0.6 * al * fade), 3.0)
			for n in 7:
				var u := v._hash(n, int(run.seed))
				var glint := origin + span * u + side * (v._hash(n, 95) - 0.5) * RIBBON_WIDTH * 0.6 * u
				var tw := 0.5 + 0.5 * sin(v.sim.tick * 0.4 + n)
				_star(glint, 4.0 + 2.0 * tw, 4, Color(colors[1], al * fade * tw), Color(colors[1], al * fade), 0.0, 1.5)


func _moon_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var hit := int(run.hit_tick)
	var a: ActionData = run.action
	var since := -1
	if hit >= 0:
		since = v.sim.tick - hit
	elif int(run.ended) < 0 and a != null and int(run.at) >= a.startup + a.active:
		# A whiff still cuts the night where the dash ended, smaller.
		since = int(run.at) - a.startup - a.active
	elif int(run.ended) >= 0:
		since = v.sim.tick - int(run.ended) + CUT_SNAP + CUT_HOLD
	if since < 0 or since >= CUT_SNAP + CUT_HOLD + CUT_SPLIT:
		return
	var at_pos: Vector2i = run.hit_pos if hit >= 0 else run.pos
	var chest := v.to_screen(at_pos) - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var along := v._screen_dir(int(run.facing))
	# The cut sweeps down across the facing, bulging forward.
	var dir := along.rotated(-0.5 if along.x >= 0.0 else 0.5)
	var r := CUT_RADIUS * (1.0 if hit >= 0 else 0.7)
	var snap := _ease(float(since + 1) / CUT_SNAP)
	var split := clampf(float(since - CUT_SNAP - CUT_HOLD) / CUT_SPLIT, 0.0, 1.0)
	var cut_al := al * (1.0 - split)
	var perp := dir.orthogonal()
	# Dark splash on the floor where the prey stood.
	if since < CUT_SNAP + CUT_HOLD:
		v._draw_ring(v.to_screen(at_pos), r * 0.9 * snap, [ArenaView.STYLE.void_color, colors[0]], al, 4.0)
	# Two copies of the cut drift apart as it splits: the night side darker, the moon side bright.
	for half in [-1.0, 1.0]:
		var c: Vector2 = chest + perp * float(half) * CUT_DRIFT * _ease(split) + dir * CUT_DRIFT * 0.3 * split
		var lune := _lune(c, r * snap, dir, 0.24)
		var fill: Color = ArenaView.STYLE.ink.lerp(colors[0], 0.55) if half < 0.0 else colors[0]
		v._inked(lune, Color(fill, 0.9 * cut_al), 4.0)
	v.draw_polyline(_lune(chest, r * snap * 0.97, dir, 0.05), Color(colors[1], cut_al), 3.0)
	if since == 0:
		v.note_light(v, v.to_screen(at_pos), r * 2.0, colors[0])


func _moon_after(run: Dictionary, al: float) -> void:
	var at_pos: Vector2i = run.hit_pos if int(run.hit_tick) >= 0 else run.pos
	var feet := v.to_screen(at_pos)
	var along := v._screen_dir(int(run.facing))
	var lune := _lune(feet, CUT_RADIUS * 0.75, along, 0.3, ArenaView.Y_SCALE)
	v.draw_colored_polygon(lune, Color(ArenaView.STYLE.void_color, 0.55 * al))
	var rim := lune.duplicate()
	rim.append(lune[0])
	v.draw_polyline(rim, Color(run.colors[0], 0.6 * al), 2.0)
