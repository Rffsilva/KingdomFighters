class_name NewMoonStage
extends SkillStage
## Nightfall Execution: a crescent moon rises behind the caster, who fades into shadow and crosses the floor
## as a ribbon of night; the moon becomes a giant crescent cut through the prey, which splits and fades; a dark
## crescent stays on the floor.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"new_moon"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 140
## The moon in the sky behind the caster (perspective pass 2026-11-12: high and smaller, far behind the
## fight, sorted behind every fighter within MOON_DEPTH px up the screen): radius, how high over the head,
## how far behind; the moonlight's pool on the floor round the caster (px).
const MOON_RADIUS := 58.0
const MOON_LIFT := 120.0
const MOON_BACK := 0.0
const MOON_DEPTH := 120.0
const MOONLIGHT_POOL := 55.0
## How much of the body still shows while it has vanished; ticks it takes to come back after the cut.
const VANISH_ALPHA := 0.22
const REAPPEAR_TICKS := 8
## The ribbon of night along the dash: its width at the caster's end.
const RIBBON_WIDTH := 40.0
## The execution cut: radius, ticks it snaps in, holds, and splits apart over; how far the halves drift.
const CUT_RADIUS := 128.0
## The cut is at most the hit's half width plus this many px.
const CUT_SLACK := 40.0
const CUT_SNAP := 3
const CUT_HOLD := 8
const CUT_SPLIT := 24
const CUT_DRIFT := 18.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	_moon_floor(run, f, feet, al)


## The moonlight on the floor round the caster, and the cut's dark splash where the prey stood.
func draw_floor(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var rise := ease_out(float(int(run.at) + 1) / a.startup)
	light_pool(to_screen(run.pos), MOONLIGHT_POOL, run.colors[1], al * rise * (1.0 - _moon_set(run)))
	var since := _cut_since(run)
	if since >= 0 and since < CUT_SNAP + CUT_HOLD:
		var at_pos: Vector2i = run.hit_pos if int(run.hit_tick) >= 0 else run.pos
		var r := _cut_r(run)
		v._draw_ring(to_screen(at_pos), r * 0.9 * ease_out(float(since + 1) / CUT_SNAP),
			[ArenaView.STYLE.void_color, run.colors[0]], al, 4.0)


## The moon stands in the sky far behind the caster: it sorts behind every fighter near it.
func standing(run: Dictionary, al: float) -> void:
	if ended(run):
		return
	var a: ActionData = run.action
	var rise := ease_out(float(int(run.at) + 1) / a.startup)
	var moon_al := al * rise * (1.0 - _moon_set(run))
	if moon_al <= 0.01:
		return
	var me := int(run.get("me", -1))
	var f: FighterState = v.sim.fighters[me] if me >= 0 and me < v.sim.fighters.size() else null
	var feet := to_screen(run.pos)
	var head := head_top(f) if f != null else float(ArenaView.RIG.shoulder_height)
	var along := screen_dir(int(run.facing))
	var colors: Array = run.colors
	stand(feet - Vector2(0, MOON_DEPTH), func():
		var c := feet + Vector2(-along.x * MOON_BACK, -(head + MOON_LIFT) + (1.0 - rise) * 40.0)
		var r := MOON_RADIUS * (0.7 + 0.3 * rise) * (1.0 - 0.5 * _moon_set(run))
		var bulge := Vector2(-1.0 if along.x >= 0.0 else 1.0, 0.25).normalized()
		v._facet(c, r * 1.3, Color(colors[0], 0.22 * moon_al))
		v._facet(c, r * 1.05, Color(colors[0], 0.18 * moon_al))
		v._inked(lune(c, r, bulge, 0.36), Color(colors[1], moon_al), 3.5)
		v.draw_polyline(lune(c, r * 0.86, bulge, 0.12), Color(colors[0], 0.8 * moon_al), 2.0))


func start(run: Dictionary, _sim: CombatSim, i: int, _f: FighterState) -> void:
	run.me = i


## 0 to 1: the moon setting into the cut.
func _moon_set(run: Dictionary) -> float:
	if int(run.hit_tick) >= 0:
		return clampf(float(v.sim.tick - int(run.hit_tick)) / 4.0, 0.0, 1.0)
	return 0.0


## Ticks into the cut (-1 before it).
func _cut_since(run: Dictionary) -> int:
	var hit := int(run.hit_tick)
	var a: ActionData = run.action
	if hit >= 0:
		return v.sim.tick - hit
	if int(run.ended) < 0 and a != null and int(run.at) >= a.startup + a.active:
		return int(run.at) - a.startup - a.active
	if int(run.ended) >= 0:
		return v.sim.tick - int(run.ended) + CUT_SNAP + CUT_HOLD
	return -1


func draw_after_floor(run: Dictionary, al: float) -> void:
	_moon_after(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_moon_air(run, al)


## The caster vanishes into the night through the dash and comes back after the cut.
func body_alpha(run: Dictionary, _f: FighterState) -> float:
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


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(ArenaView.STYLE.ink.lerp(colors[0], 0.45), 0.6 * yield_share()),
		"every": 2, "most": 7, "life": 18}


# --- Drawing ---

func _moon_floor(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var night := ArenaView.STYLE.void_color
	# (The moon rises in the sky behind the caster: standing.)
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
				star(glint, 4.0 + 2.0 * tw, 4, Color(colors[1], al * fade * tw), Color(colors[1], al * fade), 0.0, 1.5)


func _moon_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var hit := int(run.hit_tick)
	# A whiff still cuts the night where the dash ended, smaller.
	var since := _cut_since(run)
	if since < 0 or since >= CUT_SNAP + CUT_HOLD + CUT_SPLIT:
		return
	var at_pos: Vector2i = run.hit_pos if hit >= 0 else run.pos
	var chest := v.to_screen(at_pos) - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var along := v._screen_dir(int(run.facing))
	# The cut sweeps down across the facing, bulging forward.
	var dir := along.rotated(-0.5 if along.x >= 0.0 else 0.5)
	var r := _cut_r(run)
	var snap := ease_out(float(since + 1) / CUT_SNAP)
	var split := clampf(float(since - CUT_SNAP - CUT_HOLD) / CUT_SPLIT, 0.0, 1.0)
	var cut_al := al * (1.0 - split)
	var perp := dir.orthogonal()
	# (The dark splash on the floor where the prey stood: draw_floor.)
	# Two copies of the cut drift apart as it splits: the night side darker, the moon side bright.
	for half in [-1.0, 1.0]:
		var c: Vector2 = chest + perp * float(half) * CUT_DRIFT * ease_out(split) + dir * CUT_DRIFT * 0.3 * split
		var lune := lune(c, r * snap, dir, 0.24)
		var fill: Color = ArenaView.STYLE.ink.lerp(colors[0], 0.55) if half < 0.0 else colors[0]
		v._inked(lune, Color(fill, 0.9 * cut_al), 4.0)
	v.draw_polyline(lune(chest, r * snap * 0.97, dir, 0.05), Color(colors[1], cut_al), 3.0)
	if since == 0:
		v.note_light(v, v.to_screen(at_pos), r * 2.0, colors[0])


## The cut's radius: its look size, never past what the blow covers (a box's half width plus a body's reach).
func _cut_r(run: Dictionary) -> float:
	var r := CUT_RADIUS * (1.0 if int(run.hit_tick) >= 0 else 0.7)
	return minf(r, hit_half(run, r) + CUT_SLACK)


func _moon_after(run: Dictionary, al: float) -> void:
	var at_pos: Vector2i = run.hit_pos if int(run.hit_tick) >= 0 else run.pos
	var feet := v.to_screen(at_pos)
	var along := v._screen_dir(int(run.facing))
	var lune := lune(feet, _cut_r(run) * 0.75, along, 0.3, ArenaView.Y_SCALE)
	v.draw_colored_polygon(lune, Color(ArenaView.STYLE.void_color, 0.55 * al))
	var rim := lune.duplicate()
	rim.append(lune[0])
	v.draw_polyline(rim, Color(run.colors[0], 0.6 * al), 2.0)
