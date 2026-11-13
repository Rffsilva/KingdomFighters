extends HuntStage
## Thousand Shadows and its Mark: the hunter fades and shadow selves rise round it on the floor, a ring at the
## area's reach and a second inside it as the hits go on; each hit one of them lunges in to the middle and
## back with a flash of its blade. At the Mark they all rush in at once and an eye opens on the floor, a ring
## of it flaring out to the reach; the eye fades on the floor after.
## Spaces: the shadow selves stand on the floor with feet and shadows (those behind the hunter under it, those
## in front over it); the eye, its ring and the reach on the floor.

const LOOK := &"hunt_shadows"
const AFTER_TICKS := 90
## Shadows in the outer ring and the inner ring (share of the reach), their height; ticks one rises.
const OUTER := 10
const INNER := 6
const INNER_SHARE := 0.55
const SHADE_HEIGHT := 62.0
const RISE_TICKS := 6
## A lunge: ticks it takes in and back, how far in (share of its ring).
const LUNGE_TICKS := 8
const LUNGE_IN := 0.65
## The eye on the floor at the Mark: its width (share of the reach).
const EYE_SHARE := 0.6
## How much of the hunter shows while its shadows strike.
const HIDDEN := 0.3
## The eyeball's share of the eye's width (the eye helper's own ball share).
const EYE_BALL_SHARE := 0.62


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.every = maxi((run.action as ActionData).rehit_interval, 2)


func body_alpha(run: Dictionary, _f: FighterState) -> float:
	return HIDDEN if part(run) == 0 and int(run.at) >= (run.action as ActionData).startup else 1.0


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 80.0)


## Shade k: [ring share, angle, tick (from the active start) it rises, tick it lunges].
func _shade(run: Dictionary, k: int) -> Array:
	var every := int(run.every)
	if k < OUTER:
		return [1.0, TAU * k / OUTER, k, k * every]
	var j := k - OUTER
	return [INNER_SHARE, TAU * (j + 0.5) / INNER, OUTER * every / 2 + j * 2, (OUTER + j) * every]


## Ticks since the head's active frames began (through the Mark too).
func _since(run: Dictionary) -> int:
	return run_tick(run) - SHADOW_START


const SHADOW_START := 6


func _mark_since(run: Dictionary) -> int:
	if part(run) == 1 and not ended(run):
		return int(run.at)
	if ended(run):
		return MARK_LATE + since_end(run)
	return -1


const MARK_LATE := 8


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var c := to_screen(run.origin)
	var r := _reach(run)
	var a: ActionData = run.action
	if part(run) == 0:
		var p := ease_out(float(int(run.at) + 1) / a.startup)
		wash(c, r, Color(style().void_color, 0.3 * al * p))
		solid_ring(c, r, 3.5, Color(colors[0], 1.0), al * p)
	_eye_floor(run, c, r, colors, al)
	_shades(run, c, r, feet, colors, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_shades(run, to_screen(run.origin), _reach(run), feet, run.colors, al, true)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_eye_floor(run, to_screen(run.origin), _reach(run), run.colors, al)


func _shades(run: Dictionary, c: Vector2, r: float, feet: Vector2, colors: Array, al: float, front: bool) -> void:
	var since := _since(run)
	var mark := _mark_since(run)
	var collapse := clampf(float(mark + 1) / 4.0, 0.0, 1.0) if mark >= 0 else 0.0
	for k in OUTER + INNER:
		var s := _shade(run, k)
		var rise := clampf(float(since - int(s[2])) / RISE_TICKS, 0.0, 1.0)
		if rise <= 0.0:
			continue
		var lunge := 0.0
		var l := since - int(s[3])
		if l >= 0 and l < LUNGE_TICKS:
			lunge = sin(PI * float(l) / LUNGE_TICKS)
		var share: float = float(s[0]) * (1.0 - LUNGE_IN * maxf(lunge, collapse))
		var dir := Vector2.from_angle(float(s[1]))
		var foot := ground(c, dir * r * share)
		if (foot.y > feet.y) != front:
			continue
		var sal := al * rise * ((1.0 - clampf(float(mark - 4) / 6.0, 0.0, 1.0)) if mark >= 0 else 1.0)
		if sal <= 0.01:
			continue
		var h := SHADE_HEIGHT * scale_of(run) * (0.85 + 0.15 * noise(k, 3))
		var lean := -dir.x * (0.2 + 0.6 * lunge)
		silhouette(foot, h, Color(style().void_color, 0.9 * sal), Color(colors[1], sal), lean)
		if lunge > 0.5:
			var hand := foot - Vector2(0, h * 0.5)
			var to_mid := (chest(c) - hand).normalized()
			knife(hand + to_mid * 34.0, to_mid, 30.0, colors, sal, true)
			if l == LUNGE_TICKS / 2 and not front:
				light(c, 60.0, colors[0])


## The eye opening on the floor at the Mark, a ring flaring out to the reach.
func _eye_floor(run: Dictionary, c: Vector2, r: float, colors: Array, al: float) -> void:
	var mark := _mark_since(run)
	if mark < 0:
		return
	var open := ease_out(float(mark + 1) / 6.0)
	var w := r * EYE_SHARE
	var rb := w * EYE_BALL_SHARE
	cast(c, rb * 0.9, rb, al)
	eye(c - Vector2(0, rb * 0.8), w, open, colors, al, rb * 0.8)
	var flare := clampf(float(mark) / 14.0, 0.0, 1.0)
	if flare < 1.0:
		solid_ring(c, r * ease_out(flare), 5.0, Color(colors[0], 1.0), al * (1.0 - flare))
