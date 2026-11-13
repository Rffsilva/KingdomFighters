extends HuntStage
## Transformations (Wild Hunt, Umbral Ascension): the moment the hunter takes its form. Wild Hunt: great
## antlers rise over the hunter's head while a spectral pack runs a ring round it on the floor; at the peak
## the pack howls and a ring of the hunt bursts out to the reach; the antlers settle as a crown and fade, the
## pack's paw prints stay in a ring. Umbral Ascension: a lotus of shadow opens on the floor under the hunter as
## it sinks into the dark; at the peak the petals flare up standing round it and a crown of kris blades rises
## over its head; the lotus stays on the floor a moment.
## Spaces: the ring, prints and lotus on the floor (squashed); the standing petals and the running wolves on
## their feet with shadows (back half under the hunter, front half over); antlers and crown over its head.

const LOOK := &"hunt_form"
const AFTER_TICKS := 100
## The antlers: span, height over the feet; the crown (blades) over the head.
const ANTLER_SPAN := 70.0
const HEAD_LIFT := 84.0
const CROWN_BLADES := 7
const CROWN_RADIUS := 34.0
## The pack: wolves running the ring, their size, the ring (share of the reach), their pace (radians a tick).
const WOLVES := 5
const WOLF_SIZE := 46.0
const PACK_RING := 0.75
const PACK_PACE := 0.09
const PRINTS := 18
## The lotus: petals, radius (share of the reach), standing petals' height; how much of the hunter shows.
const PETALS := 8
const LOTUS_SHARE := 0.9
const PETAL_HEIGHT := 84.0
const SUNK := 0.35
const RING_W := 3.0
const PLATE_H := 2.0
const PETAL_W := 28.0


func after_ticks() -> int:
	return AFTER_TICKS


func body_alpha(run: Dictionary, _f: FighterState) -> float:
	if kind(run) != &"umbral":
		return 1.0
	var a: ActionData = run.action
	var at := int(run.at)
	if at < a.startup:
		return lerpf(1.0, SUNK, float(at + 1) / a.startup)
	return lerpf(SUNK, 1.0, clampf(float(at - a.startup) / 8.0, 0.0, 1.0))


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 80.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var c := to_screen(run.origin)
	var colors: Array = run.colors
	var r := _reach(run)
	var a: ActionData = run.action
	var at := int(run.at)
	var p := ease_out(float(at + 1) / a.startup)
	var since := at - a.startup
	match kind(run):
		&"wild":
			wash(c, r, Color(colors[0], 0.16 * al * p))
			solid_ring(c, r * PACK_RING, RING_W, Color(colors[0], 1.0), 0.7 * al * p)
			_prints(run, c, r, colors, al)
			_pack(run, c, r, feet, colors, al * p, false)
		&"umbral":
			_lotus(c, r * LOTUS_SHARE * p, colors, al, at * 0.01)
			if since >= 0:
				_petals(run, c, r, feet, colors, al, false)
	if since >= 0 and since < 14:
		var u := float(since) / 14.0
		solid_ring(c, r * ease_out(u), 5.0, Color(colors[0], 1.0), al * (1.0 - u))


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var c := to_screen(run.origin)
	var colors: Array = run.colors
	var r := _reach(run)
	var a: ActionData = run.action
	var p := ease_out(float(int(run.at) + 1) / a.startup)
	match kind(run):
		&"wild":
			_pack(run, c, r, feet, colors, al * p, true)
			_antlers(feet - Vector2(0, head_top(f) + 4.0), ANTLER_SPAN * scale_of(run) * p, colors, al * p)
		&"umbral":
			if int(run.at) >= a.startup:
				_petals(run, c, r, feet, colors, al, true)
			_crown(feet - Vector2(0, head_top(f) + 14.0), colors, al * p, int(run.at))


func draw_after_floor(run: Dictionary, al: float) -> void:
	var c := to_screen(run.origin)
	var colors: Array = run.colors
	var r := _reach(run)
	match kind(run):
		&"wild":
			_prints(run, c, r, colors, al)
		&"umbral":
			_lotus(c, r * LOTUS_SHARE, colors, al * 0.8, 0.0)


func draw_air(run: Dictionary, al: float) -> void:
	if not ended(run):
		return
	# The crown or antlers settle over the hunter and fade.
	var i := int(run.caster)
	if i < 0 or i >= v.sim.fighters.size():
		return
	var f := v.sim.fighters[i]
	var feet := to_screen(f.pos)
	var u := clampf(float(since_end(run)) / 40.0, 0.0, 1.0)
	if u >= 1.0:
		return
	var colors: Array = run.colors
	if kind(run) == &"wild":
		_antlers(feet - Vector2(0, head_top(f) + 4.0), ANTLER_SPAN * scale_of(run) * (1.0 - 0.4 * u), colors, al * (1.0 - u))
	else:
		_crown(feet - Vector2(0, head_top(f) + 14.0), colors, al * (1.0 - u), v.sim.tick)


## Two branching antlers over a head: beams curving up and out, three tines each.
func _antlers(head: Vector2, span: float, colors: Array, al: float) -> void:
	if al <= 0.01 or span < 4.0:
		return
	var bone := Color(style().bone, al)
	drop_shadow(head + Vector2(0, HEAD_LIFT), HEAD_LIFT, span * 0.35, al)
	for s in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for n in 7:
			var u := float(n) / 6.0
			pts.append(head + Vector2(float(s) * span * (0.15 + 0.55 * u), -span * (0.1 + 0.9 * u * (1.2 - 0.4 * u))))
		for n in 6:
			rod(pts[n], pts[n + 1], bone, maxf(3.0, span * 0.07))
		for t in [2, 4, 6]:
			var base: Vector2 = pts[t]
			solid_blade(base, base + Vector2(-float(s) * span * 0.08, -span * 0.3), maxf(4.0, span * 0.07), bone)
		solid_ball(pts[6], span * 0.05, Color(colors[0], al), 1.0, false)


func _pack(run: Dictionary, c: Vector2, r: float, feet: Vector2, colors: Array, al: float, front: bool) -> void:
	if al <= 0.01:
		return
	var t := run_tick(run)
	for n in WOLVES:
		var ang := TAU * n / WOLVES + t * PACK_PACE
		var foot := ground(c, Vector2.from_angle(ang) * r * PACK_RING)
		if (foot.y > feet.y) != front:
			continue
		var run_dir := 1.0 if cos(ang + PI * 0.5) >= 0.0 else -1.0
		_wolf(foot, WOLF_SIZE, run_dir, colors, al, t + n * 3)


## A running wolf in profile standing at `foot`: body, head forward, tail back, legs mid stride.
func _wolf(foot: Vector2, s: float, dir: float, colors: Array, al: float, t: int) -> void:
	var stride := sin(t * 0.6) * s * 0.2
	var body_y := foot.y - s * 0.55
	var x := foot.x
	var fill := Color(style().ink.lerp(colors[0], 0.55), al)
	cast(foot, s * 0.4, s * 0.7, al)
	for k in 2:
		var hip := Vector2(x + dir * s * (0.35 if k == 0 else -0.4), body_y + s * 0.1)
		rod(hip, Vector2(hip.x + (stride if k == 0 else -stride) * dir, foot.y), fill, 4.0)
	solid_blade(Vector2(x - dir * s * 0.5, body_y), Vector2(x - dir * s * 1.0, body_y - s * 0.4), s * 0.16, fill)
	solid_ball(Vector2(x - dir * s * 0.3, body_y), s * 0.32, fill)
	solid_ball(Vector2(x + dir * s * 0.2, body_y - s * 0.05), s * 0.34, fill)
	solid_ball(Vector2(x + dir * s * 0.55, body_y - s * 0.38), s * 0.22, fill)
	solid_blade(Vector2(x + dir * s * 0.55, body_y - s * 0.36), Vector2(x + dir * s * 0.98, body_y - s * 0.3), s * 0.16, fill)
	solid_spike(Vector2(x + dir * s * 0.5, body_y - s * 0.5), s * 0.2, s * 0.14, fill)
	solid_ball(Vector2(x + dir * s * 0.62, body_y - s * 0.42), s * 0.05, Color(colors[1], al), 1.0, false)


func _prints(run: Dictionary, c: Vector2, r: float, colors: Array, al: float) -> void:
	var t := run_tick(run) if not ended(run) else 999
	var n := mini(PRINTS, t / 2)
	for k in count(n):
		var ang := TAU * k / PRINTS
		var at := ground(c, Vector2.from_angle(ang) * r * (PACK_RING + (0.06 if k % 2 == 0 else -0.06)))
		floor_plate(at, 4.0, 4.0 * ArenaView.Y_SCALE, PLATE_H, Color(colors[0], 1.0), 0.8 * al)


## The shadow lotus lying on the floor: pointed petals round a dark heart, squashed.
func _lotus(c: Vector2, r: float, colors: Array, al: float, turn: float) -> void:
	if r < 3.0 or al <= 0.01:
		return
	for whorl in 2:
		var rr := r * (1.0 - 0.35 * whorl)
		for n in PETALS:
			var ang := turn + TAU * (n + 0.5 * whorl) / PETALS
			var d := Vector2.from_angle(ang)
			var s := d.orthogonal()
			inked_thick(PackedVector2Array([ground(c, d * rr * 0.15 + s * rr * 0.2), ground(c, d * rr),
				ground(c, d * rr * 0.15 - s * rr * 0.2)]),
				Color(style().void_color.lerp(colors[0], 0.25 + 0.3 * whorl), 0.9 * al), 2.0)
	floor_pit(c, r * 0.22, r * 0.22 * ArenaView.Y_SCALE, 4.0, Color(style().void_color, 1.0), al)


## The petals flaring up standing round the hunter at the peak, then folding down.
func _petals(run: Dictionary, c: Vector2, r: float, feet: Vector2, colors: Array, al: float, front: bool) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	var up := sin(PI * clampf(float(since + 1) / 18.0, 0.0, 1.0))
	if up <= 0.01:
		return
	for n in PETALS:
		var d := Vector2.from_angle(TAU * n / PETALS + 0.2)
		var foot := ground(c, d * r * LOTUS_SHARE * 0.8)
		if (foot.y > feet.y) != front:
			continue
		var h := PETAL_HEIGHT * scale_of(run) * up
		var lean := d.x * 0.35
		cast(foot, 8.0, h, al)
		solid_spike(foot, h, PETAL_W, Color(style().void_color.lerp(colors[0], 0.45), al), 1.0, lean * h)


func _crown(c: Vector2, colors: Array, al: float, t: int) -> void:
	if al <= 0.01:
		return
	solid_ring(c, CROWN_RADIUS, 3.0, Color(colors[0], 1.0), al)
	for n in CROWN_BLADES:
		var ang := TAU * n / CROWN_BLADES + t * 0.03
		var base := c + Vector2(cos(ang) * CROWN_RADIUS, sin(ang) * CROWN_RADIUS * ArenaView.Y_SCALE)
		var h := 36.0 if n % 2 == 0 else 26.0
		solid_spike(base, h, 9.0, Color(style().bone, al * (0.6 + 0.4 * (sin(ang) * 0.5 + 0.5))), 1.0)
