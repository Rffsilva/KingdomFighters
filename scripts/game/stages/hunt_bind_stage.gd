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
const COIL_WIDTH := 48.0
const FLASH_R := 50.0
const LION_SIZE := 84.0
## The tamed lion stands this far behind the prey (screen px) and is this many fighter heights long.
const LION_AT := Vector2(-150.0, 14.0)
const LION_LENGTH := 2.1
const COIL_CLIMB := 36.0
## Wires: strands, their spread, a barb's size and spacing; the posts' height and how far either side.
const STRANDS := 3
const STRAND_SPREAD := 10.0
const BARB := 12.0
const BARB_EVERY := 22.0
const POST_HEIGHT := 82.0
const POST_SIDE := 110.0
## The whip: its sway; the hoop's radius and lift; the claw marks' length.
const WHIP_SWAY := 26.0
const HOOP := 95.0
const CLAWS := 3
const CLAW_LENGTH := 180.0
## The net: its size flying, cells; the trident's length.
const NET_SIZE := 190.0
const NET_CELLS := 4
const TRIDENT := 190.0
## Rain of Hooks: hooks in the ring; ticks they fly out and haul back.
const HOOKS := 8
const HOOK_OUT := 6
const HOOK_IN := 12
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const COIL_RING_W := 15.0
const PRONG_BLADE := 8.0
const WIRE_W := 9.0
## Chain of Heaven: chains drop out of the sky onto the bound prey (count, height, spread, link).
const SKY_CHAINS := 3
const SKY_HEIGHT := 150.0
const SKY_SPREAD := 70.0
const SKY_LINK := 34.0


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
	reach_mark(run, al)
	_coils(run, RING_PART_FAR, al * ((1.0 - clampf(float(since_end(run)) / 40.0, 0.0, 1.0)) if ended(run) else 1.0))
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
		drop_shadow(head + _lift(), _lift().y, 12.0, al)
		match k_name:
			&"heaven":
				var gold: Color = style().grace
				chain(from, head, LINK, colors, al, v.sim.tick * 0.1, gold, _lift().y)
				var span := from.distance_to(head)
				for n in int(span / HALO_EVERY):
					var c := from.lerp(head, (n + 0.5) * HALO_EVERY / span) - Vector2(0, 16)
					solid_loop(c, HALO, HALO * ArenaView.Y_SCALE, 0.0, 3.5, Color(colors[1], 1.0), al)
				solid_ball(head, 8.0, Color(colors[0], 1.0), al)
			&"wires":
				_wire(from, head, colors, al)
			&"tamer":
				_whip(from, head, colors, al, v.sim.tick)
				if ps.ticks_left <= 3:
					solid_ball(head, 10.0, Color(colors[0], 1.0), al)
			&"trident":
				if ps.action.id == run.chain[0]:
					var grow := clampf(float(age_of(ps) + 2) / 8.0, 0.3, 1.0)
					_flying_net(head, mark_r(run, NET_SIZE) * grow, colors, al)
					rod(from, head, Color(style().bone, 0.9 * al), 5.0)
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
		if k_name == &"heaven":
			_sky_chains(run, bound_al)
		_coils(run, RING_PART_NEAR, bound_al)
	if k_name == &"tamer":
		_slam(run, colors, al)


## Three strands of razor wire, barbed, from a to b.
## The coils (and, for the Chain of Heaven, a halo) round the bound prey: the far halves of the rings are drawn under
## it, the near halves over it.
func _coils(run: Dictionary, part_of: int, al: float) -> void:
	var k_name := kind(run)
	if not run.bound or al <= 0.01 or not k_name in [&"heaven", &"wires", &"tamer"]:
		return
	var colors: Array = run.colors
	var prey := prey_feet(run)
	var metal: Color = style().grace if k_name == &"heaven" else style().arrowhead
	for n in COILS:
		var c := prey - Vector2(0, 8.0 + COIL_CLIMB * float(n) / COILS)
		solid_loop(c, mark_r(run, COIL_WIDTH), mark_r(run, COIL_WIDTH) * ArenaView.Y_SCALE, 0.0, COIL_RING_W, Color(metal, 1.0), al, part_of)
	if k_name == &"heaven" and part_of == RING_PART_NEAR:
		solid_loop(prey - Vector2(0, 74), 16.0, 16.0 * ArenaView.Y_SCALE, 0.0, 4.0, Color(colors[0], 1.0), al)


## Gold chains falling from above onto the bound prey, drawn in over a few ticks, each ending on a lit ring.
func _sky_chains(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	var drop := ease_out(clampf(float(v.sim.tick - int(run.hit_tick)) / 8.0, 0.0, 1.0))
	for n in SKY_CHAINS:
		var x := mark_r(run, SKY_SPREAD) * (float(n) / (SKY_CHAINS - 1) - 0.5) * 2.0
		var low := prey + Vector2(x * 0.3, -34.0 - 16.0 * n)
		var top := low + Vector2(x * 0.8, -SKY_HEIGHT * drop)
		chain(top, low, SKY_LINK, colors, al, 0.0, style().grace, 0.0)
		solid_ball(low, 11.0, Color(colors[0], 1.0), al)


func _wire(a: Vector2, b: Vector2, colors: Array, al: float) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal()
	var span := a.distance_to(b)
	for s in STRANDS:
		var off := side * STRAND_SPREAD * (s - (STRANDS - 1) * 0.5)
		rod(a + off * 0.3, b + off, Color(colors[0], al), WIRE_W)
		v.draw_line(a + off * 0.3, b + off, Color(lit_tone(Color(colors[1], 1.0)), 0.9 * al), 2.0)
		for n in int(span / BARB_EVERY):
			var c := a.lerp(b, (n + 0.5) * BARB_EVERY / span) + off * lerpf(0.3, 1.0, (n + 0.5) * BARB_EVERY / span)
			solid_ball(c, BARB * 0.5, Color(colors[0], al), 1.0, false)


func _whip(a: Vector2, b: Vector2, colors: Array, al: float, t: int) -> void:
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array()
	for n in 13:
		var u := float(n) / 12.0
		pts.append(a.lerp(b, u) + side * sin(u * PI * 2.0 - t * 0.6) * WHIP_SWAY * u * (1.0 - u) * 2.0)
	band_polyline(pts, Color(style().wood_light.darkened(0.3), al), 12.0, 3.0, 0.85)
	band_polyline(pts.slice(9), Color(colors[0], al), 5.0, 2.0, 0.6)


## The net flying open toward the camera: a square of rope, sagging, weighted corners.
func _flying_net(c: Vector2, s: float, colors: Array, al: float) -> void:
	net(c, s * 0.4, NET_CELLS, colors, al, 0.0, v.sim.tick * 0.2)


func _trident(tip: Vector2, d: Vector2, length: float, colors: Array, al: float) -> void:
	drop_shadow(tip + Vector2(0, _lift().y), _lift().y, 26.0, al)
	bold_trail(tip - d * length, -d, minf(200.0, length), 22.0, colors, 0.6 * al)
	trident(tip, d, length, colors, al, _lift().y)


func _slam(run: Dictionary, colors: Array, al: float) -> void:
	var prey := prey_feet(run)
	if run.bound and not ended(run):
		# The hoop stands upright on the floor round the prey: back half here (it is over the prey, so all of
		# it shows), a shadow at its foot, flames on its rim.
		var hoop := minf(HOOP, mark_r(run, HOOP))
		var c := prey - Vector2(0, hoop)
		solid_ring(prey, hoop * 1.2, 9.0, Color(style().arrowhead, 1.0), al)
		light_pool(prey, hoop * 1.6, Color(colors[0], 1.0), al)
		var side := signf(_dir(run).x) if absf(_dir(run).x) > 0.1 else 1.0
		var lion_at := Vector2(mark_r(run, absf(LION_AT.x)) * signf(LION_AT.x) * -side, LION_AT.y)
		StageCreatures.quadruped(self, prey + lion_at, -side, LION_LENGTH, &"lion", Color(colors[0], 1.0), al, v.sim.tick * 0.05)
		var crack := PackedVector2Array([prey + lion_at + Vector2(-40.0 * side, -70.0), prey + Vector2(hoop * side * 0.6, -hoop * 0.9), chest(prey)])
		band_polyline(crack, Color(style().wood_light.darkened(0.3), al), 9.0, 3.0, 0.85)
		v.draw_line(crack[1], crack[2], Color(lit_tone(Color(colors[1], 1.0)), al), 4.0)
		impact(chest(prey), prey, mark_r(run, FLASH_R), colors, al, clampf(float(v.sim.tick - int(run.slam_tick)) / 30.0, 0.0, 1.0) if int(run.slam_tick) >= 0 else 0.3, 2)
		drop_shadow(prey, hoop * 0.5, hoop * 0.6, al)
		solid_loop(c, hoop * 0.45, hoop, 0.0, 12.0, Color(colors[0], 1.0), al)
		for n in 6:
			var ang := TAU * n / 6.0 + v.sim.tick * 0.05
			var at := c + Vector2(cos(ang) * hoop * 0.45, sin(ang) * hoop)
			solid_spike(at, 26.0 + 8.0 * sin(v.sim.tick * 0.5 + n), 14.0, Color(colors[1], al), 1.0)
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
				var claw := mark_r(run, CLAW_LENGTH * 0.5) * 2.0
				for n in CLAWS:
					var off := Vector2(0, (n - 1) * 24.0)
					var a := ground(prey, Vector2(-claw * 0.5, 0)) + off + Vector2(0, -10)
					var b := ground(prey, Vector2(claw * 0.5, 0)) + off + Vector2(0, 10)
					floor_crack(PackedVector2Array([a, a.lerp(b, u)]), 14.0, MARK_DEPTH, Color(colors[0], 1.0), al, MARK_GLOW)
		&"trident":
			if run.bound and (ended(run) or part(run) == 1):
				net(prey, mark_r(run, NET_SIZE * 0.6), NET_CELLS, colors, al, 0.0, 0.0)
				cast(prey + Vector2(46, 10), 6.0, 110.0, al)
				trident(prey + Vector2(46, -110), Vector2(-0.08, -1.0), TRIDENT * 0.85, colors, al)
				impact(chest(prey), prey, mark_r(run, FLASH_R), colors, al, 0.4, 3)
		&"wires":
			if run.bound:
				var d := _dir(run).orthogonal()
				var ps := mark_r(run, POST_SIDE)
				var offs := [d * ps, -d * ps, Vector2(0, ps * 0.5), Vector2(0, -ps * 0.5)]
				offs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
				for off: Vector2 in offs:
					var foot := prey + off
					cast(foot, 8.0, POST_HEIGHT, al)
					solid_post(foot, POST_HEIGHT, 12.0, Color(style().wood_light, al))
					solid_ball(foot - Vector2(0, POST_HEIGHT), 8.0, Color(colors[0], al), 1.0, false)
					_wire(foot - Vector2(0, POST_HEIGHT * 0.7), prey - Vector2(0, 30), colors, al * 0.9)
				impact(chest(prey), prey, mark_r(run, FLASH_R), colors, al, 0.4, 5)
		&"hooks":
			if ended(run):
				var c := to_screen(run.origin)
				var r := maxf(float(run.reach), 60.0)
				for n in HOOKS:
					var d := Vector2.from_angle(TAU * n / HOOKS)
					floor_crack(PackedVector2Array([ground(c, d * r), ground(c, d * r * 0.45)]), 4.0, MARK_DEPTH, Color(style().ink, 1.0), 0.6 * al, 0.0)


## Rain of Hooks: a ring on the floor at the reach; hooked chains fly out to it from the hand and haul back.
func _hooks(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var r := maxf(float(run.reach), 60.0)
	var at := int(run.at)
	var c := to_screen(run.origin)
	var p := ease_out(float(at + 1) / a.startup)
	wash(c, r, Color(colors[0], 0.15 * al))
	solid_ring(c, r, 3.5, Color(colors[0], 1.0), al * p)
	# Spiral of chevrons pointing in (the pull).
	for n in 12:
		var ang := TAU * n / 12.0 + at * 0.08
		var d := Vector2.from_angle(ang)
		var tip := ground(c, d * r * 0.7)
		var o := d.orthogonal()
		floor_crack(PackedVector2Array([ground(c, d * r * 0.85 + o * 10.0), tip, ground(c, d * r * 0.85 - o * 10.0)]), 3.5,
			MARK_DEPTH, Color(colors[1], 1.0), 0.8 * al * p, MARK_GLOW)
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
		chain(hand, end, LINK * 0.8, colors, al, 0.0, Color.TRANSPARENT, _lift().y * (1.0 - out * 0.6))
		hook(end, 14.0, d.angle() + PI * 0.5, colors, al)
