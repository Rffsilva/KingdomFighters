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
			floor_arc(c, r * PACK_RING, 0.0, TAU, Color(colors[0], 0.7 * al * p), 2.0)
			_prints(run, c, r, colors, al)
			_pack(run, c, r, feet, colors, al * p, false)
		&"umbral":
			_lotus(c, r * LOTUS_SHARE * p, colors, al, at * 0.01)
			if since >= 0:
				_petals(run, c, r, feet, colors, al, false)
	if since >= 0 and since < 14:
		var u := float(since) / 14.0
		floor_arc(c, r * ease_out(u), 0.0, TAU, Color(colors[0], al * (1.0 - u)), 5.0)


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
	var bone: Color = style().bone
	for s in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for n in 7:
			var u := float(n) / 6.0
			pts.append(head + Vector2(float(s) * span * (0.15 + 0.55 * u), -span * (0.1 + 0.9 * u * (1.2 - 0.4 * u))))
		band_polyline(pts, Color(bone, al), maxf(3.0, span * 0.07), 3.0, 0.9)
		for t in [2, 4, 6]:
			var base: Vector2 = pts[t]
			band_line(base, base + Vector2(-float(s) * span * 0.08, -span * 0.3), Color(bone, al), maxf(2.5, span * 0.05), 3.0, 0.9)
		v._facet(pts[6], span * 0.06, Color(colors[0], al))


## The spectral pack running the ring: wolves in profile at their feet, with shadows; `front` only those whose
## feet are lower on screen than the hunter's.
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
		shadow(foot, WOLF_SIZE * 0.5, al)
		_wolf(foot, WOLF_SIZE, run_dir, colors, al, t + n * 3)


## A running wolf in profile standing at `foot`: body, head forward, tail back, legs mid stride.
func _wolf(foot: Vector2, s: float, dir: float, colors: Array, al: float, t: int) -> void:
	var stride := sin(t * 0.6) * s * 0.2
	var body_y := foot.y - s * 0.55
	var x := foot.x
	var pts := PackedVector2Array([Vector2(x - dir * s * 0.6, body_y - s * 0.1), Vector2(x + dir * s * 0.35, body_y - s * 0.2),
		Vector2(x + dir * s * 0.55, body_y - s * 0.55), Vector2(x + dir * s * 0.95, body_y - s * 0.35),
		Vector2(x + dir * s * 0.6, body_y + s * 0.05), Vector2(x - dir * s * 0.5, body_y + s * 0.2),
		Vector2(x - dir * s * 1.0, body_y - s * 0.35)])
	var fill := Color(style().ink.lerp(colors[0], 0.55), al)
	for k in 2:
		var hip := Vector2(x + dir * s * (0.35 if k == 0 else -0.4), body_y + s * 0.1)
		band_line(hip, Vector2(hip.x + (stride if k == 0 else -stride) * dir, foot.y), fill, 3.0, 2.0, 0.8)
	v._inked(pts, fill, 2.0)
	v._facet(Vector2(x + dir * s * 0.6, body_y - s * 0.35), s * 0.06, Color(colors[1], al))


## Paw prints in a ring on the floor, as many as the pack has run so far.
func _prints(run: Dictionary, c: Vector2, r: float, colors: Array, al: float) -> void:
	var t := run_tick(run) if not ended(run) else 999
	var n := mini(PRINTS, t / 2)
	for k in count(n):
		var ang := TAU * k / PRINTS
		var at := ground(c, Vector2.from_angle(ang) * r * (PACK_RING + (0.06 if k % 2 == 0 else -0.06)))
		v._inked(floor_disc(at, 4.0, 8), Color(colors[0], 0.8 * al), 1.5)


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
			v._inked(PackedVector2Array([ground(c, d * rr * 0.15 + s * rr * 0.2), ground(c, d * rr),
				ground(c, d * rr * 0.15 - s * rr * 0.2)]),
				Color(style().void_color.lerp(colors[0], 0.25 + 0.3 * whorl), 0.9 * al), 2.0)
	v._inked(floor_disc(c, r * 0.22, 12), Color(style().void_color, al), 2.0)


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
		var tip := foot + Vector2(lean * h, -h)
		shadow(foot, 10.0, al)
		v._inked(PackedVector2Array([foot + Vector2(-14, 0), foot + Vector2(-13, -h * 0.5), tip, foot + Vector2(13, -h * 0.5),
			foot + Vector2(14, 0)]), Color(style().void_color.lerp(colors[0], 0.35), al), 2.5)
		v.draw_line(foot, tip, Color(colors[1], al), 2.0)


## A crown of kris blades over the head, wavy blades pointing up in a ring.
func _crown(c: Vector2, colors: Array, al: float, t: int) -> void:
	if al <= 0.01:
		return
	floor_arc(c, CROWN_RADIUS, 0.0, TAU, Color(colors[0], al), 3.0)
	for n in CROWN_BLADES:
		var ang := TAU * n / CROWN_BLADES + t * 0.03
		var base := c + Vector2(cos(ang) * CROWN_RADIUS, sin(ang) * CROWN_RADIUS * ArenaView.Y_SCALE)
		var h := 36.0 if n % 2 == 0 else 26.0
		var pts := PackedVector2Array([base + Vector2(-4, 0), base + Vector2(-5, -h * 0.35), base + Vector2(-2, -h * 0.65),
			base + Vector2(0, -h), base + Vector2(3, -h * 0.6), base + Vector2(1, -h * 0.35), base + Vector2(4, 0)])
		v._inked(pts, Color(style().bone, al * (0.6 + 0.4 * (sin(ang) * 0.5 + 0.5))), 1.5)
