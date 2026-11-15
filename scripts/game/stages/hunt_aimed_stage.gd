extends HuntStage
## One heavy shot down the line (Deadeye, Perfect Kill, Ballista Shot, Gale Arrow): through the startup the
## variant's emblem takes aim (a great eye opening over the hunter, a bullseye ringing the prey's floor and a
## sight line across the arena, a siege ballista standing before the hunter with its string drawn back, wind
## curling in to the bow); the shot flies with its own wake (a lightning streak, a line of light through
## everything, a bolt as long as a spear, rings of gust); and its mark stays (the eye closing to a watchful
## slit, a scar down the floor and a pierced bullseye, the bolt standing in the floor, leaves settling).
## Spaces: the sight line, bullseye and scar on the floor (squashed, along ground directions); the ballista
## standing on its foot with a shadow; the eye over the hunter's head; the shot at shoulder height with its
## shadow running on the floor below.

const LOOK := &"hunt_aimed"
const AFTER_TICKS := 110
## The eye over the head: width, height over the head; ticks it closes.
const EYE_WIDTH := 70.0
const EYE_LIFT := 46.0
const EYE_CLOSE := 30
## The bullseye's rings on the prey's floor and the sight line's length.
const BULLSEYE := 80.0
const ARROW_W := 13.0
const FLASH_R := 56.0
const SIGHT_LENGTH := 640.0
## The ballista: its arms' span, its height, how far ahead of the hunter it stands; the bolt's length.
const BALLISTA_SPAN := 250.0
const BALLISTA_HEIGHT := 95.0
const BALLISTA_AHEAD := 40.0
const BOLT_LENGTH := 260.0
## The gale: curls gathering, rings along the shot's path, their spacing.
const GALE_CURLS := 6
const GALE_RING := 80.0
const GALE_SPACING := 62.0
## The arrow drawn over a shot.
const SHOT_LENGTH := 200.0
const RING_W := 7.0
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const HALO_RX := 16.0
const HALO_RY := 42.0
const LEAF_DEPTH := 2.0
const GALE_NARROW := 0.35
const GALE_HELIX_LEN := 420.0
const GALE_HELIX_STEPS := 22
const GALE_AMP := 34.0
const GALE_TURNS := 3.0
const GALE_RIBBON := 9.0
const GALE_VORTEX_TICKS := 44


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.shot_from = f.pos
	run.shot_end = f.pos
	run.shot_seen = false


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	_floor(run, al)
	if kind(run) == &"ballista":
		var foot := ground(feet, sim_dir(int(run.facing)) * BALLISTA_AHEAD)
		if foot.y <= feet.y:
			_ballista(run, foot, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if kind(run) == &"ballista":
		var foot := ground(feet, sim_dir(int(run.facing)) * BALLISTA_AHEAD)
		if foot.y > feet.y:
			_ballista(run, foot, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)
	var colors: Array = run.colors
	var end := to_screen(run.hit_pos) if int(run.hit_tick) >= 0 else to_screen(run.shot_end)
	match kind(run):
		&"ballista":
			if run.shot_seen:
				var d := _dir(run)
				var foot := end
				band_line(foot - d * 120.0, foot, Color(style().ink, 0.4 * al), 14.0, 0.0, 0.0)
				floor_pit(foot, 20.0, 20.0 * ArenaView.Y_SCALE, 4.0, Color(style().ink, 1.0), al)
				javelin(foot, (d + Vector2(0, 0.9)).normalized(), BOLT_LENGTH * 0.8, colors, al)
		&"gale":
			for k in count(8):
				var at := scatter(end, mark_r(run, 70.0), run, k)
				var u := float(since_end(run)) / AFTER_TICKS
				_leaf(at - Vector2(0, 30.0 * (1.0 - u) * noise(k, 3)), noise(k, 9) * TAU + u * 3.0, colors, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var at := int(run.at)
	var me := chest(to_screen(run.pos))
	var live := shots(run)
	for p in live:
		run.shot_seen = true
		run.shot_end = (p as ProjectileState).pos
	# The emblem through the startup.
	if not ended(run) and at < a.startup + 2:
		var u := clampf(float(at + 1) / a.startup, 0.0, 1.0)
		match kind(run):
			&"gale":
				for n in count(GALE_CURLS):
					var ang := TAU * n / GALE_CURLS + at * 0.3
					var rr := 70.0 * (1.0 - u) + 16.0
					var c := me + Vector2(cos(ang), sin(ang) * 0.6) * rr
					arc(c, 22.0, ang, ang + 2.5, Color(colors[1], al), 8.0)
					_leaf(c, ang * 2.0, colors, al)
	if kind(run) == &"eye":
		_eye(run, al)
	# The ballista's bolt pins the prey to the floor once it hits.
	if kind(run) == &"ballista" and land_tick(run) >= 0 and v.sim.tick >= land_tick(run) and not ended(run):
		var pin := prey_feet(run)
		floor_pit(pin, 20.0, 20.0 * ArenaView.Y_SCALE, 4.0, Color(style().ink, 1.0), al)
		impact(pin - Vector2(0, 26.0), pin, mark_r(run, FLASH_R), colors, al, clampf(float(v.sim.tick - land_tick(run)) / 30.0, 0.0, 1.0), 4)
		javelin(pin, (_dir(run) + Vector2(0, 0.9)).normalized(), BOLT_LENGTH * 0.8, colors, al)
	# The shot and its wake.
	var fl := flight(run)
	for _once in ([1] if not fl.is_empty() else []):
		run.shot_seen = true
		var head: Vector2 = fl.head
		var from: Vector2 = (fl.from as Vector2) - _lift()
		var d := _dir(run)
		drop_shadow(head + _lift(), _lift().y, 20.0, al)
		var reach := tail_len(fl, INF)
		match kind(run):
			&"eye":
				bold_trail(head, d, minf(300.0, reach), 30.0, colors, al)
				bolt(from, head, Color(colors[0], al), 10.0, v.sim.tick)
				bolt(from, head, Color(lit_tone(Color(colors[1], 1.0)), al), 4.0, v.sim.tick + 7)
				arrow(head, d, minf(SHOT_LENGTH, reach), colors, al, ARROW_W, _lift().y)
			&"bullseye":
				band_line(from, head, Color(colors[1], al), 14.0, 4.0, 0.7)
				bold_trail(head, d, minf(320.0, reach), 34.0, colors, al)
				arrow(head, d, minf(SHOT_LENGTH * 1.2, reach), colors, al, ARROW_W + 2.0, _lift().y)
				solid_loop(head - d * HALO_RX * 2.0, HALO_RX, HALO_RY, 0.0, 8.0, Color(colors[0], 1.0), al)
			&"ballista":
				bold_trail(head - d * minf(BOLT_LENGTH * 0.7, reach), d, minf(380.0, reach), 44.0, colors, al)
				javelin(head, d, minf(BOLT_LENGTH, reach), colors, al, _lift().y)
			&"gale":
				var span := minf(minf(head.distance_to(from), GALE_HELIX_LEN), reach)
				var side := d.orthogonal()
				for strand in 2:
					var pts := PackedVector2Array()
					var phase := v.sim.tick * 0.45 + PI * strand
					for k in GALE_HELIX_STEPS + 1:
						var u := float(k) / GALE_HELIX_STEPS
						var amp := GALE_AMP * (0.25 + 0.75 * u)
						pts.append(head - d * span * u + side * sin(phase + u * GALE_TURNS * TAU) * amp * ArenaView.Y_SCALE * 1.4)
					band_polyline(pts, Color(style().bone if strand == 0 else colors[1], 0.95 * al), GALE_RIBBON, 3.0, 0.7)
				bold_trail(head, d, minf(260.0, reach), 30.0, colors, al)
				arrow(head, d, minf(SHOT_LENGTH, reach), colors, al, ARROW_W, _lift().y)
				for k in 3:
					var c := head - d * minf(GALE_SPACING * (k + 1.0), reach)
					solid_loop(c, GALE_RING * 0.3, GALE_RING * (0.9 - 0.15 * k), 0.0, 8.0, Color(colors[0], 1.0), al * (1.0 - 0.25 * k))
	# The gale's vortex: whirling rings and leaves stand round the prey after the hit.
	if kind(run) == &"gale" and int(run.hit_tick) >= 0:
		var age := v.sim.tick - int(run.hit_tick)
		if age >= 0 and age < GALE_VORTEX_TICKS:
			var fade := 1.0 - float(age) / GALE_VORTEX_TICKS
			var pf := prey_feet(run)
			for k in 4:
				var h := 20.0 + 34.0 * k
				var rr := minf(34.0 + 14.0 * k, mark_r(run, 34.0 + 14.0 * k)) * (0.6 + 0.4 * ease_out(clampf(float(age) / 8.0, 0.0, 1.0)))
				solid_loop(pf - Vector2(0, h), rr, rr * ArenaView.Y_SCALE, 0.0, 9.0, Color(style().bone if k % 2 == 0 else colors[1], 1.0), al * fade * 0.95)
			impact(chest(pf), pf, mark_r(run, FLASH_R * 1.5), colors, al, clampf(float(age) / 24.0, 0.0, 1.0), 7)


## The great eye over the hunter's head: opens through the startup, burns while the shot flies, then closes
## to a watchful slit and fades (Deadeye's buff).
func _eye(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var open := 0.0
	if not ended(run):
		open = ease_out(float(int(run.at) + 1) / a.startup)
	else:
		open = 1.0 - clampf(float(since_end(run)) / EYE_CLOSE, 0.0, 0.85)
	var w := EYE_WIDTH * scale_of(run)
	var feet := to_screen(run.pos)
	# A scope ring round the hunter and a bold reticle laid on the floor under the prey: nothing floats over the heads.
	light_pool(feet, mark_r(run, w), Color(colors[0], 1.0), al * open)
	solid_ring(feet, mark_r(run, w * 0.8), 7.0, Color(colors[0], 1.0), al * open)
	reticle(prey_feet(run), mark_r(run, w * 1.1), 8.0, colors, al * open)


## The ballista standing on the floor before the hunter: a trestle, the bow arms across the line, the string
## drawn back through the startup and the bolt nocked; it snaps forward on the shot and fades.
func _ballista(run: Dictionary, foot: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var draw_u := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	var fired := at >= a.startup
	var fade := 1.0 if not fired else 1.0 - clampf(float(at - a.startup) / 16.0, 0.0, 1.0)
	var bal := al * fade * minf(1.0, draw_u * 3.0)
	if bal <= 0.01:
		return
	var d := _dir(run)
	var side := d.orthogonal()
	var top := foot - Vector2(0, BALLISTA_HEIGHT)
	cast(foot, 40.0, BALLISTA_HEIGHT * 0.8, bal)
	# Trestle legs and stock.
	var wood := Color(style().wood_light, bal)
	for s in [-1.0, 1.0]:
		rod(foot + side * 30.0 * float(s) - d * 14.0, top, wood, 10.0)
	rod(top - d * 80.0, top + d * 60.0, wood, 15.0)
	# Bow arms bent back, the string drawn.
	var pull := (0.0 if fired else draw_u) * 34.0
	var arm := minf(BALLISTA_SPAN * 0.5, mark_r(run, BALLISTA_SPAN * 0.5))
	for s in [-1.0, 1.0]:
		var tip := top + d * 18.0 + side * arm * float(s) - d * (10.0 + pull * 0.3)
		rod(top + d * 24.0, tip, Color(style().wood_light.darkened(0.2), bal), 12.0)
		v.draw_line(tip, top + d * 24.0 - d * pull, Color(style().bone, bal), 4.0)
		solid_ball(tip, 8.0, Color(colors[0], bal), 1.0, false)
	if not fired:
		javelin(top + d * 40.0, d, BOLT_LENGTH * 0.7, colors, bal)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var me := to_screen(run.origin)
	var d := _dir(run)
	var p := clampf(float(int(run.at) + 1) / a.startup, 0.0, 1.0) if not ended(run) else 1.0
	match kind(run):
		&"bullseye":
			var prey := prey_feet(run)
			var target_al := al * (p if not ended(run) else 1.0)
			reticle(prey, mark_r(run, BULLSEYE * 1.25), 8.0, colors, target_al)
			for n in 3:
				solid_ring(prey, mark_r(run, BULLSEYE) * (1.0 - 0.3 * n) * (1.0 + 0.5 * (1.0 - p)), RING_W, Color(colors[n % 2], 1.0), target_al)
			# The sight line on the floor across the arena; it scars the floor after the shot.
			var sight := me + d * SIGHT_LENGTH * (p if not ended(run) else 1.0)
			if ended(run):
				band_line(me, me + d * SIGHT_LENGTH, Color(style().ink, 0.5 * al), 5.0, 0.0, 0.0)
				band_line(me, me + d * SIGHT_LENGTH, Color(colors[0], 0.6 * al), 2.0, 0.0, 0.0)
				floor_crack(PackedVector2Array([prey + Vector2(-26, -14), prey + Vector2(26, 14)]), 9.0, MARK_DEPTH, Color(colors[1], 1.0), al, MARK_GLOW)
			else:
				for n in 16:
					var u0 := float(n) / 16.0
					band_line(me.lerp(sight, u0), me.lerp(sight, u0 + 0.03), Color(colors[1], target_al), 2.0)
		&"eye", &"gale", &"ballista":
			if not ended(run) and int(run.at) < a.startup:
				var sight := me + d * 260.0 * p
				band_line(me, sight, Color(colors[0], 0.7 * al), 2.0, 2.0, 0.5)


## A leaf of the gale: a small inked almond in the glow.
func _leaf(c: Vector2, turn: float, colors: Array, al: float) -> void:
	var d := Vector2.from_angle(turn)
	var s := d.orthogonal()
	thick(PackedVector2Array([c - d * 26.0, c + s * 12.0, c + d * 26.0, c - s * 12.0]), side_vec(LEAF_DEPTH), Color(colors[0], al), 1.0, 1.5)
