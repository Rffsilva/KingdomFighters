extends HuntStage
## Things that bind and drag (Chain of Heaven, Hunting Wires, Lion Tamer and its slam, Net and Trident and its
## javelin, Rain of Hooks). Chain of Heaven: a golden chain flies from the hand hung with halos, wraps the
## prey and a halo crowns it. Hunting Wires: three strands of razor wire run out taut and barbed, then stake
## the prey down between two posts that stand a while. Lion Tamer: a whip snakes out and cracks, a burning hoop
## stands round the prey, the slam rakes three claw marks into the floor. Net and Trident: a net flies open,
## then a trident follows it; the net lies on the floor. Rain of Hooks: hooked chains fly out in a ring and
## haul back in, leaving drag marks.
## Spaces: drag marks, claw marks, the lying net and wire on the floor; the posts and the hoop stand on their
## feet with shadows; chains and the flying net at shoulder height with shadows below.

const LOOK := &"hunt_bind"
const AFTER_TICKS := 120
## A chain's link length; the halos along the heaven chain, their spacing and size.
const LINK := 18.0
const HALO_EVERY := 70.0
const HALO := 18.0
## Coils wrapped round a bound prey: count, width, the height they climb.
const COILS := 3
const COIL_WIDTH := 30.0
const COIL_CLIMB := 36.0
## Wires: strands, their spread, a barb's size and spacing; the posts' height and how far either side.
const STRANDS := 3
const STRAND_SPREAD := 9.0
const BARB := 5.0
const BARB_EVERY := 22.0
const POST_HEIGHT := 40.0
const POST_SIDE := 60.0
## The whip: its sway; the hoop's radius and lift; the claw marks' length.
const WHIP_SWAY := 26.0
const HOOP := 62.0
const CLAWS := 3
const CLAW_LENGTH := 110.0
## The net: its size flying, cells; the trident's length.
const NET_SIZE := 110.0
const NET_CELLS := 4
const TRIDENT := 110.0
## Rain of Hooks: hooks in the ring; ticks they fly out and haul back.
const HOOKS := 8
const HOOK_OUT := 6
const HOOK_IN := 12


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.shot_end = run.target_pos
	run.bound = false
	run.slam_tick = -1


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func _hand(run: Dictionary) -> Vector2:
	return to_screen(run.pos) - _lift() + _dir(run) * 14.0


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	_floor(run, al)
	if kind(run) == &"hooks":
		_hooks(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var live := shots(run)
	for p in live:
		run.shot_end = (p as ProjectileState).pos
	if int(run.hit_tick) >= 0:
		run.bound = true
	var k_name := kind(run)
	if k_name == &"hooks":
		return
	for p in live:
		var ps := p as ProjectileState
		var head := to_screen(ps.pos) - _lift()
		var from := _hand(run)
		shadow(head + _lift(), 12.0, al, 0.6)
		match k_name:
			&"heaven":
				var gold: Color = style().grace
				chain(from, head, LINK, colors, al, v.sim.tick * 0.1, gold)
				var span := from.distance_to(head)
				for n in int(span / HALO_EVERY):
					var c := from.lerp(head, (n + 0.5) * HALO_EVERY / span) - Vector2(0, 16)
					floor_arc(c, HALO, 0.0, TAU, Color(colors[1], al), 3.0)
				star(head, 14.0, 4, Color(colors[0], al), Color(colors[1], al), v.sim.tick * 0.2, 2.0)
			&"wires":
				_wire(from, head, colors, al)
			&"tamer":
				_whip(from, head, colors, al, v.sim.tick)
				if ps.ticks_left <= 3:
					star(head, 20.0, 6, Color(colors[0], al), Color(colors[1], al), 0.0, 2.5)
			&"trident":
				if ps.action.id == run.chain[0]:
					var grow := clampf(float(age_of(ps) + 2) / 8.0, 0.3, 1.0)
					_flying_net(head, NET_SIZE * grow, colors, al)
					band_line(from, head, Color(style().bone, 0.8 * al), 1.5)
				else:
					_trident(head, _dir(run), TRIDENT, colors, al)
	# While the prey is held the line stays taut from the hand to it.
	if run.bound and not ended(run) and live.is_empty() and k_name in [&"heaven", &"wires", &"tamer"]:
		var held := chest(prey_feet(run))
		match k_name:
			&"heaven":
				chain(_hand(run), held, LINK, colors, al, v.sim.tick * 0.1, style().grace)
			&"wires":
				_wire(_hand(run), held, colors, al)
			&"tamer":
				_whip(_hand(run), held, colors, al, 0)
	# The prey once bound: coils round it (heaven, wires, tamer), a halo or the hoop over it.
	var bound_al := al * ((1.0 - clampf(float(since_end(run)) / 40.0, 0.0, 1.0)) if ended(run) else 1.0)
	if run.bound and bound_al > 0.01 and k_name in [&"heaven", &"wires", &"tamer"]:
		var prey := prey_feet(run)
		var metal: Color = style().grace if k_name == &"heaven" else style().arrowhead
		for n in COILS:
			var c := prey - Vector2(0, 8.0 + COIL_CLIMB * float(n) / COILS)
			v.draw_set_transform(c, 0.0, Vector2(1.0, 0.35))
			v.draw_arc(Vector2.ZERO, COIL_WIDTH, 0.0, PI, 16, Color(style().ink, 0.8 * bound_al), 7.0)
			v.draw_arc(Vector2.ZERO, COIL_WIDTH, 0.0, PI, 16, Color(metal, bound_al), 4.0)
			v.draw_set_transform(Vector2.ZERO)
		if k_name == &"heaven":
			floor_arc(prey - Vector2(0, 74), 16.0, 0.0, TAU, Color(colors[0], bound_al), 4.0)
	if k_name == &"tamer":
		_slam(run, colors, al)


## Three strands of razor wire, barbed, from a to b.
func _wire(a: Vector2, b: Vector2, colors: Array, al: float) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal()
	var span := a.distance_to(b)
	for s in STRANDS:
		var off := side * STRAND_SPREAD * (s - (STRANDS - 1) * 0.5)
		band_line(a + off * 0.3, b + off, Color(style().arrowhead, al), 1.5, 2.0, 0.8)
		for n in int(span / BARB_EVERY):
			var c := a.lerp(b, (n + 0.5) * BARB_EVERY / span) + off * lerpf(0.3, 1.0, (n + 0.5) * BARB_EVERY / span)
			v.draw_line(c - d * BARB + side * BARB, c + d * BARB - side * BARB, Color(colors[0], al), 2.0)
			v.draw_line(c + d * BARB + side * BARB, c - d * BARB - side * BARB, Color(colors[0], al), 2.0)


## A whip snaking from a to b, its sway travelling down it.
func _whip(a: Vector2, b: Vector2, colors: Array, al: float, t: int) -> void:
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for n in 13:
		var u := float(n) / 12.0
		pts.append(a.lerp(b, u) + side * sin(u * PI * 2.0 - t * 0.6) * WHIP_SWAY * u * (1.0 - u) * 2.0)
	band_polyline(pts, Color(style().wood_light.darkened(0.3), al), 6.0, 3.0, 0.85)
	band_polyline(pts.slice(9), Color(colors[0], al), 2.0, 2.0, 0.6)


## The net flying open toward the camera: a square of rope, sagging, weighted corners.
func _flying_net(c: Vector2, s: float, colors: Array, al: float) -> void:
	var rope := Color(style().wood_light.lerp(style().bone, 0.35), al)
	for k in NET_CELLS + 1:
		var u := -0.5 + float(k) / NET_CELLS
		var row := PackedVector2Array()
		var col := PackedVector2Array()
		for m in NET_CELLS + 1:
			var w := -0.5 + float(m) / NET_CELLS
			var sag_r := 10.0 * cos(w * PI)
			var sag_c := 10.0 * cos(u * PI)
			row.append(c + Vector2(w * s * 0.7, u * s + sag_r))
			col.append(c + Vector2(u * s * 0.7, w * s + sag_c))
		band_polyline(row, rope, 2.0, 2.5, 0.8)
		band_polyline(col, rope, 2.0, 2.5, 0.8)
	for k in 4:
		v._inked(_disc(c + Vector2((-0.5 if k % 2 == 0 else 0.5) * s * 0.7, (-0.5 if k < 2 else 0.5) * s + 10.0), 5.0, 6),
			Color(colors[0], al), 1.5)


## A trident: a shaft and three barbed prongs at `tip`.
func _trident(tip: Vector2, d: Vector2, length: float, colors: Array, al: float) -> void:
	var side := d.orthogonal()
	var base := tip - d * length * 0.25
	band_line(base, tip - d * length, Color(style().wood_light, al), 4.0, 3.0, 0.85)
	band_line(base - side * 12.0, base + side * 12.0, Color(style().arrowhead, al), 4.0, 3.0, 0.85)
	for s in [-1.0, 0.0, 1.0]:
		var root := base + side * 12.0 * float(s)
		var point := tip + side * 12.0 * float(s) - d * absf(float(s)) * 6.0
		band_line(root, point, Color(style().arrowhead, al), 3.0, 3.0, 0.85)
		v._inked(PackedVector2Array([point + d * 6.0, point + side * 4.0, point - side * 4.0]), Color(colors[0], al), 1.5)


## Lion Tamer: the burning hoop stands round the prey while it is held; the slam rakes the floor.
func _slam(run: Dictionary, colors: Array, al: float) -> void:
	var prey := prey_feet(run)
	if run.bound and not ended(run):
		# The hoop stands upright on the floor round the prey: back half here (it is over the prey, so all of
		# it shows), a shadow at its foot, flames on its rim.
		var c := prey - Vector2(0, HOOP)
		shadow(prey, HOOP * 0.6, al)
		v.draw_set_transform(c, 0.0, Vector2(0.45, 1.0))
		v.draw_arc(Vector2.ZERO, HOOP, 0.0, TAU, 32, Color(style().ink, 0.8 * al), 9.0)
		v.draw_arc(Vector2.ZERO, HOOP, 0.0, TAU, 32, Color(colors[0], al), 5.0)
		v.draw_set_transform(Vector2.ZERO)
		for n in 6:
			var ang := TAU * n / 6.0 + v.sim.tick * 0.05
			var at := c + Vector2(cos(ang) * HOOP * 0.45, sin(ang) * HOOP)
			v._inked(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(0, -12.0 - 4.0 * sin(v.sim.tick * 0.5 + n)),
				at + Vector2(4, 0)]), Color(colors[1], al), 1.5)
	if part(run) == 1 and not ended(run) and int(run.at) >= (run.action as ActionData).startup and int(run.slam_tick) < 0:
		run.slam_tick = v.sim.tick
		light(prey, 120.0, colors[0])


## Lion Tamer's claw marks (floor), Net and Trident's net lying, the wires staked, the hooks' drag marks.
func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	match kind(run):
		&"tamer":
			if int(run.slam_tick) >= 0:
				var u := clampf(float(v.sim.tick - int(run.slam_tick)) / 6.0, 0.0, 1.0)
				for n in CLAWS:
					var off := Vector2(0, (n - 1) * 14.0)
					var a := ground(prey, Vector2(-CLAW_LENGTH * 0.5, 0)) + off + Vector2(0, -10)
					var b := ground(prey, Vector2(CLAW_LENGTH * 0.5, 0)) + off + Vector2(0, 10)
					v.draw_line(a, a.lerp(b, u), Color(style().ink, 0.7 * al), 9.0)
					v.draw_line(a, a.lerp(b, u), Color(colors[0], al), 3.0)
		&"trident":
			if run.bound and (ended(run) or part(run) == 1):
				net(prey, NET_SIZE * 0.6, NET_CELLS, colors, al, 0.0, 0.3)
		&"wires":
			if run.bound:
				var d := _dir(run).orthogonal()
				for s in [-1.0, 1.0]:
					var foot := prey + d * POST_SIDE * float(s)
					shadow(foot, 8.0, al)
					band_line(foot, foot - Vector2(0, POST_HEIGHT), Color(style().wood_light, al), 5.0, 3.0, 0.85)
					_wire(foot - Vector2(0, POST_HEIGHT * 0.7), prey - Vector2(0, 24), colors, al * 0.8)
		&"hooks":
			if ended(run):
				var c := to_screen(run.origin)
				var r := maxf(float(run.reach), 60.0)
				for n in HOOKS:
					var d := Vector2.from_angle(TAU * n / HOOKS)
					band_line(ground(c, d * r), ground(c, d * r * 0.45), Color(style().ink, 0.45 * al), 4.0, 0.0, 0.0)


## Rain of Hooks: a ring on the floor at the reach; hooked chains fly out to it from the hand and haul back.
func _hooks(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var r := maxf(float(run.reach), 60.0)
	var at := int(run.at)
	var c := to_screen(run.origin)
	var p := ease_out(float(at + 1) / a.startup)
	wash(c, r, Color(colors[0], 0.15 * al))
	floor_arc(c, r, 0.0, TAU, Color(colors[0], al * p), 3.0)
	# Spiral of chevrons pointing in (the pull).
	for n in 12:
		var ang := TAU * n / 12.0 + at * 0.08
		var d := Vector2.from_angle(ang)
		var tip := ground(c, d * r * 0.7)
		var o := d.orthogonal()
		band_polyline(PackedVector2Array([ground(c, d * r * 0.85 + o * 10.0), tip, ground(c, d * r * 0.85 - o * 10.0)]),
			Color(colors[1], 0.8 * al * p), 3.0)
	var since := at - a.startup + HOOK_OUT
	var out := 0.0
	if since >= 0:
		out = ease_out(float(since) / HOOK_OUT) if since < HOOK_OUT else 1.0 - ease_in(float(since - HOOK_OUT) / HOOK_IN)
	if out <= 0.0:
		return
	var hand := feet - _lift()
	for n in HOOKS:
		var d := Vector2.from_angle(TAU * n / HOOKS + 0.2)
		var end := ground(c, d * r * out) - _lift() * (1.0 - out * 0.6)
		chain(hand, end, LINK * 0.8, colors, al)
		hook(end, 14.0, d.angle() + PI * 0.5, colors, al)
