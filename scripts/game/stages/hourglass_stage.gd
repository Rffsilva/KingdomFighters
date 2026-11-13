class_name HourglassStage
extends SkillStage
## Time Warp: a clock face on the floor whose hands spin backward and an hourglass over the head whose sand
## runs up, rewind afterimages; the face shatters into flying wedges as the time blast rings out; the shards lie
## on the floor and a ring of ticks runs forward round the caster.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"hourglass"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 80
## The clock face's radius in times the true reach, and how many turns its hands spin back in the startup.
const CLOCK_SCALE := 1.45
const CLOCK_REWIND_TURNS := 2.5
## The hourglass stands on the floor at the clock's twelve (behind the caster, perspective pass 2026-11-12):
## its height, where on the face it stands (share of the face's radius, up the screen), how high it leaps
## while it flips over the active frames, and its contact shadow's width (share of its height).
const HOURGLASS_HEIGHT := 150.0
## Ticks it stays after the flip, fading.
const HOURGLASS_HOLD := 16
const HOURGLASS_AT := 1.0
const HOURGLASS_FLIP_LIFT := 26.0
const HOURGLASS_SHADOW := 0.42
## The face shatters into this many wedges, flying over SHATTER_TICKS out to SHARD_REACH times the face,
## leaping SHARD_LIFT px.
const SHARDS := 12
const SHATTER_TICKS := 16
const SHARD_REACH := 1.25
const SHARD_LIFT := 70.0
const SHARD_SIZE := 0.26
## The ring of ticks that runs forward round the caster through its recovery (the speed-up).
const TICK_RING := 0.62


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_hourglass_floor(run, feet, al)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	_hourglass_over(run, f, feet, al)


## The hourglass stands on the clock's far rim and sorts against every fighter by its foot.
func standing(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	if ended(run) or at >= a.startup + a.active + HOURGLASS_HOLD:
		return
	var feet := to_screen(run.pos)
	var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	var flip := clampf(float(at - a.startup + 1) / a.active, 0.0, 1.0)
	var face := float(run.reach) * CLOCK_SCALE * (0.6 + 0.4 * ease_out(p))
	var foot := ground(feet, Vector2(0, -face * HOURGLASS_AT))
	var h := HOURGLASS_HEIGHT * (0.6 + 0.4 * ease_out(p * 2.0))
	var shown := al * clampf(p * 3.0, 0.0, 1.0) * clampf(1.0 - float(at - a.startup - a.active) / HOURGLASS_HOLD, 0.0, 1.0)
	var lift := HOURGLASS_FLIP_LIFT * sin(PI * flip)
	var colors: Array = run.colors
	stand(foot, func():
		contact_shadow(foot, h * HOURGLASS_SHADOW * (1.0 - 0.3 * lift / HOURGLASS_FLIP_LIFT), shown)
		_hourglass(foot - Vector2(0, h * 0.5 + 4.0 + lift), h, colors, shown, p, flip * PI))


func draw_after_floor(run: Dictionary, al: float) -> void:
	_hourglass_after(run, al)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.55 * yield_share()), "every": 2, "most": 6, "life": 22}


# --- Drawing ---

func _hourglass_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var reach := float(run.reach)
	var face := reach * CLOCK_SCALE
	if at < a.startup:
		var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		wash(feet, face, Color(colors[0], 0.2 * al))
		_clock_face(feet, face * (0.6 + 0.4 * ease_out(p)), colors, al * (0.5 + 0.5 * p), -p * p * TAU * CLOCK_REWIND_TURNS, -1)
		reach_ring(feet, run, 0.6 * al)
		return
	var u := clampf(float(at - a.startup + 1) / SHATTER_TICKS, 0.0, 1.0)
	# The time blast: two rings race out to the reach, the second a beat behind; tick marks fly with them.
	if u < 1.0:
		var e := ease_out(u)
		v._draw_ring(feet, reach * (0.3 + 0.8 * e), colors, al * (1.0 - u), 5.0)
		var brass := [ArenaView.STYLE.grace, ArenaView.STYLE.grace_pale]
		v._draw_ring(feet, reach * ease_out(maxf(u * 1.4 - 0.4, 0.0)), brass, al * (1.0 - u), 3.0)
		for k in 24:
			var dir := Vector2.from_angle(TAU * k / 24.0)
			var from: Vector2 = v._ground(feet, dir * face * (0.5 + 0.8 * e))
			var to: Vector2 = v._ground(feet, dir * face * (0.58 + 0.9 * e))
			v.draw_line(from, to, Color(ArenaView.STYLE.ink, 0.7 * al * (1.0 - u)), 6.0)
			v.draw_line(from, to, Color(colors[1], al * (1.0 - u)), 2.5)
	shards(feet, face, colors, u, al, SHARDS, SHARD_REACH, SHARD_LIFT, SHARD_SIZE)
	reach_ring(feet, run, al * (1.0 - u * 0.6))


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


func _hourglass_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	if at < a.startup + a.active:
		return  # The hourglass stands on the clock's rim (standing).
	# Recovery: a ring of ticks running forward round the caster (the speed-up), fading.
	var rec := clampf(float(at - a.startup - a.active) / maxf(a.recovery, 1.0), 0.0, 1.0)
	var r := float(run.reach) * TICK_RING
	var turn := v.sim.tick * 0.25
	for k in 12:
		var ang := turn + TAU * k / 12.0
		var at_pt: Vector2 = v._ground(feet, Vector2.from_angle(ang) * r)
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
	shards(feet, face, run.colors, 1.0, al * 0.55, SHARDS, SHARD_REACH, SHARD_LIFT, SHARD_SIZE)
