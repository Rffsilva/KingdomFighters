extends HuntStage
## Several shots down the line (Bolt Storm, Twin Fangs, Hunter's Verdict and its kick, Wolf Pack Volley, Hail
## of Knives): the variant's emblem arms the volley in the startup and each shot is drawn as what the name
## promises. Bolt Storm: a drum crossbow before the hunter turns and pours a belt of bolts down the line.
## Twin Fangs: two great fangs open over the prey and close one with each arrow, leaving two punctures.
## Hunter's Verdict: five tally strokes hang over the prey, one a hit, the fifth struck across; the kick stamps
## a boot on the floor and the tally drops. Wolf Pack Volley: a howling wolf's head rises over the hunter and
## each seeking arrow runs as a wolf with a spirit trail, leaving paw prints. Hail of Knives: a fan of ice
## knives spreads before the hunter and flies as a fan, leaving knives frozen in the floor.
## Spaces: punctures, paw prints, the boot and frozen knives on the floor; the crossbow and the fan held at the
## hunter's chest; the fangs, tally and wolf's head in the air over a fighter (its body is the anchor); shots at
## shoulder height with their shadow on the floor below.

const LOOK := &"hunt_salvo"
const AFTER_TICKS := 110
## Bolt Storm: bolts drawn along the stream, their spacing and length; the crossbow's size.
const STREAM_BOLTS := 7
const STREAM_SPACING := 40.0
const BOLT_LENGTH := 44.0
const CROSSBOW := 64.0
## Twin Fangs: the fangs' length over the prey, ticks one takes to close.
const FANG_LENGTH := 80.0
const FANG_CLOSE := 5
## Hunter's Verdict: tally strokes, their height, the gap; the boot's size.
const TALLY := 5
const TALLY_HEIGHT := 56.0
const TALLY_GAP := 18.0
const BOOT := 44.0
## Wolf Pack Volley: the howling head's size; a running wolf's size; paw prints left.
const HOWL := 56.0
const WOLF := 32.0
const PAWS := 10
## Hail of Knives: knives in the fan, its spread (radians), a knife's length.
const FAN_KNIVES := 7
const FAN_SPREAD := 1.1
const FAN_KNIFE := 44.0
## Over a fighter's head (px from its feet).
const OVER_HEAD := 112.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.shot_end = run.target_pos
	run.kick_tick = -1


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var live := shots(run)
	for p in live:
		run.shot_end = (p as ProjectileState).pos
	match kind(run):
		&"crossbow":
			_crossbow(run, live, colors, al)
		&"fangs":
			_fangs(run, live, colors, al)
		&"verdict":
			_verdict(run, live, colors, al)
		&"wolves":
			_wolves(run, live, colors, al)
		&"hail":
			_hail(run, live, colors, al)


# --- Bolt Storm ---

func _crossbow(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var d := _dir(run)
	var side := d.orthogonal()
	var me := to_screen(run.pos) - _lift()
	var at := int(run.at)
	if not ended(run):
		var hold := minf(1.0, float(at + 1) / 4.0) * (1.0 - clampf(float(at - a.startup - 12) / 10.0, 0.0, 1.0))
		if hold > 0.01:
			var c := me + d * 26.0
			var cal := al * hold
			band_line(c - d * CROSSBOW * 0.5, c + d * CROSSBOW * 0.6, Color(style().wood_light, cal), 7.0, 3.0, 0.85)
			var bow := PackedVector2Array([c + d * 12.0 + side * CROSSBOW * 0.6, c + d * 22.0, c + d * 12.0 - side * CROSSBOW * 0.6])
			band_polyline(bow, Color(style().arrowhead, cal), 4.0, 3.0, 0.85)
			# The drum magazine turns.
			var drum := c - d * 4.0 - Vector2(0, 10)
			v._inked(_disc(drum, 11.0, 10), Color(colors[0], cal), 2.0)
			for n in 4:
				var ang := at * 0.6 + TAU * n / 4.0
				v.draw_line(drum, drum + Vector2.from_angle(ang) * 10.0, Color(style().ink, cal), 2.0)
	for p in live:
		var head := to_screen((p as ProjectileState).pos) - _lift()
		var span := head.distance_to(me)
		shadow(head + _lift(), 8.0, al, 0.6)
		for n in mini(STREAM_BOLTS, int(span / STREAM_SPACING) + 1):
			var tip := head - d * STREAM_SPACING * n + side * (noise(n, v.sim.tick / 3) - 0.5) * 8.0
			streak(tip - d * BOLT_LENGTH, d, 30.0, 5.0, Color(colors[0], 0.4 * al))
			arrow(tip, d, BOLT_LENGTH, colors, al * (1.0 - 0.08 * n), 3.0)


# --- Twin Fangs ---

func _fangs(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var prey := prey_feet(run)
	var top := prey - Vector2(0, OVER_HEAD)
	var a: ActionData = run.action
	var t := run_tick(run)
	var head: ActionData = run.action
	# Each fang closes when its arrow reaches the prey (the second follows the first part's end).
	var first_shut := clampf(float(t - (head.startup + 6)) / FANG_CLOSE, 0.0, 1.0) if part(run) == 0 and not ended(run) else 1.0
	var second_shut := 0.0
	if part(run) == 1 and not ended(run):
		second_shut = clampf(float(int(run.at) - a.startup - 6) / FANG_CLOSE, 0.0, 1.0)
	elif ended(run):
		second_shut = 1.0
	var fade := 1.0 - clampf(float(since_end(run)) / 24.0, 0.0, 1.0) if ended(run) else 1.0
	var open_al := al * fade * minf(1.0, float(t + 1) / 5.0)
	if open_al > 0.01:
		_fang(prey, top + Vector2(-28, 0), -1.0, first_shut, colors, open_al)
		_fang(prey, top + Vector2(28, 0), 1.0, second_shut, colors, open_al)
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		shadow(h + _lift(), 7.0, al, 0.6)
		streak(h - _dir(run) * 40.0, _dir(run), 60.0, 8.0, Color(colors[0], 0.5 * al))
		arrow(h, _dir(run), 44.0, colors, al, 3.5)


## A fang hanging over the prey, curved in toward its middle; `shut` 0 open (high and out), 1 bitten (down).
func _fang(prey: Vector2, root: Vector2, s: float, shut: float, colors: Array, al: float) -> void:
	var drop := ease_in(shut) * 52.0
	var r := root + Vector2(s * 10.0 * (1.0 - shut), drop)
	var tip := r + Vector2(-s * 14.0, FANG_LENGTH)
	var pts := PackedVector2Array([r + Vector2(-14, 0), r + Vector2(14, 0), r + Vector2(s * 4.0, FANG_LENGTH * 0.6), tip,
		r + Vector2(-s * 10.0, FANG_LENGTH * 0.5)])
	v._inked(pts, Color(style().bone, al), 3.0)
	v.draw_line(r + Vector2(0, 6), tip, Color(colors[0], al), 2.0)
	if shut >= 1.0:
		ring(prey, 30.0, colors, al, 3.0)


# --- Hunter's Verdict ---

func _verdict(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var prey := prey_feet(run)
	var top := prey - Vector2(0, OVER_HEAD + 10.0)
	var t := run_tick(run)
	var head_startup := 6
	# One stroke a shot, one a hit interval after the arrow sets off.
	var strokes := clampf(float(t - head_startup - 4) / 4.0, 0.0, TALLY) if part(run) == 0 and not ended(run) else float(TALLY)
	var drop := 0.0
	if part(run) == 1 and not ended(run):
		var since := int(run.at) - a.startup
		if since >= 0:
			if int(run.kick_tick) < 0:
				run.kick_tick = v.sim.tick
			drop = clampf(float(since) / 10.0, 0.0, 1.0)
	elif ended(run):
		drop = 1.0
	var tal := al * (1.0 - drop)
	var w := TALLY_GAP * (TALLY - 2)
	for n in mini(int(strokes) + (1 if strokes > int(strokes) else 0), TALLY):
		var grow := clampf(strokes - n, 0.0, 1.0)
		var x := -w * 0.5 + TALLY_GAP * n
		var off := Vector2(0, drop * 60.0)
		if n < TALLY - 1:
			var b := top + Vector2(x, TALLY_HEIGHT * 0.5) + off
			band_line(b, b - Vector2(0, TALLY_HEIGHT * grow), Color(colors[0], tal), 8.0, 4.0, 0.9)
		else:
			var b := top + Vector2(-w * 0.5 - 8.0, TALLY_HEIGHT * 0.35) + off
			var e := top + Vector2(w * 0.5 + 8.0, -TALLY_HEIGHT * 0.35) + off
			band_line(b, b.lerp(e, grow), Color(colors[1], tal), 8.0, 4.0, 0.9)
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		shadow(h + _lift(), 6.0, al, 0.6)
		arrow(h, _dir(run), 40.0, colors, al, 3.0)
	# The kick lands: a star of the glow at the prey's chest.
	if int(run.kick_tick) >= 0:
		var since_kick := v.sim.tick - int(run.kick_tick)
		if since_kick < 10:
			var u := float(since_kick) / 10.0
			star(chest(prey), BOOT * (1.2 - 0.5 * u), 6, Color(colors[0], al * (1.0 - u)), Color(colors[1], al * (1.0 - u)), u)


# --- Wolf Pack Volley ---

func _wolves(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var me := to_screen(run.pos)
	# The howling head rises over the hunter through the startup and stays while the pack runs.
	var rise := ease_out(float(run_tick(run) + 1) / maxf(a.startup, 1.0))
	var stay := 1.0 if not live.is_empty() or not ended(run) else 1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0)
	_howl(me - Vector2(0, OVER_HEAD + 20.0 * rise), HOWL * scale_of(run), colors, al * rise * stay)
	var k := 0
	for p in live:
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var dir := _screen_vector_of(ps, run)
		shadow(h + _lift(), 9.0, al, 0.6)
		streak(h - dir * WOLF, dir, 70.0, 14.0, Color(colors[0], 0.45 * al))
		_wolf_head(h, dir, WOLF, colors, al)
		k += 1


func _screen_vector_of(p: ProjectileState, run: Dictionary) -> Vector2:
	if p.dir != Vector2i.ZERO:
		return v._screen_vector(p.dir)
	return _dir(run)


## A howling wolf's head in profile, muzzle raised.
func _howl(c: Vector2, s: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var pts := PackedVector2Array([c + Vector2(-s * 0.6, s * 0.8), c + Vector2(-s * 0.55, -s * 0.1), c + Vector2(-s * 0.35, -s * 0.75),
		c + Vector2(-s * 0.15, -s * 0.35), c + Vector2(s * 0.15, -s * 0.5), c + Vector2(s * 0.75, -s * 1.15),
		c + Vector2(s * 0.85, -s * 0.95), c + Vector2(s * 0.3, -s * 0.1), c + Vector2(s * 0.5, s * 0.8)])
	v._inked(pts, Color(style().ink.lerp(colors[0], 0.35), al), 3.0)
	v._facet(c + Vector2(s * 0.1, -s * 0.25), s * 0.08, Color(colors[1], al))
	for n in 3:
		arc(c + Vector2(s * 0.9, -s * 1.2), s * (0.35 + 0.22 * n), -1.6, -0.4, Color(colors[1], al * (1.0 - 0.25 * n)), 2.5)


## A running wolf's head at a seeking arrow's tip: ears back, muzzle forward along `dir`.
func _wolf_head(c: Vector2, dir: Vector2, s: float, colors: Array, al: float) -> void:
	var side := dir.orthogonal()
	if side.y > 0.0:
		side = -side
	var pts := PackedVector2Array([c + dir * s, c + dir * s * 0.2 + side * s * 0.35, c - dir * s * 0.2 + side * s * 0.75,
		c - dir * s * 0.45 + side * s * 0.4, c - dir * s * 0.6 - side * s * 0.25, c + dir * s * 0.3 - side * s * 0.3])
	v._inked(pts, Color(colors[0], al), 2.5)
	v._facet(c + dir * s * 0.1 + side * s * 0.15, s * 0.1, Color(colors[1], al))


# --- Hail of Knives ---

func _hail(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var d := _dir(run)
	var me := to_screen(run.pos) - _lift()
	if not ended(run) and at < a.startup + 2:
		var open := ease_out(float(at + 1) / a.startup)
		for n in FAN_KNIVES:
			var ang := (float(n) / (FAN_KNIVES - 1) - 0.5) * FAN_SPREAD * open
			var kd := d.rotated(ang)
			knife(me + kd * (24.0 + FAN_KNIFE), kd, FAN_KNIFE, colors, al, false)
			star(me + kd * (24.0 + FAN_KNIFE * 1.1), 5.0 * open, 4, Color(colors[1], al), Color(colors[1], al), at * 0.2, 1.5)
	for p in live:
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var travelled := h.distance_to(me)
		shadow(h + _lift(), 14.0, al, 0.6)
		for n in FAN_KNIVES:
			var ang := (float(n) / (FAN_KNIVES - 1) - 0.5) * FAN_SPREAD * 0.35
			var kd := d.rotated(ang)
			var tip := me + kd * travelled
			streak(tip - kd * FAN_KNIFE, kd, 40.0, 4.0, Color(colors[0], 0.5 * al))
			knife(tip, kd, FAN_KNIFE, colors, al, true)


# --- The floor ---

func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var end := to_screen(run.shot_end)
	var prey := prey_feet(run)
	var t := run_tick(run)
	match kind(run):
		&"fangs":
			if ended(run) or part(run) == 1:
				for s in [-1.0, 1.0]:
					var at := ground(prey, Vector2(float(s) * 16.0, 4.0))
					v._inked(floor_disc(at, 6.0, 8), Color(style().health, 0.9 * al), 2.0)
		&"wolves":
			var me := to_screen(run.origin)
			for n in count(PAWS):
				var u := (float(n) + 0.5) / PAWS
				if not ended(run) and u * 40.0 > float(t - 10):
					continue
				var at := me.lerp(end, u) + ground(Vector2.ZERO, _dir(run).orthogonal() * (8.0 if n % 2 == 0 else -8.0))
				_paw(at, colors, al)
		&"verdict":
			if int(run.kick_tick) >= 0:
				var at := prey + Vector2(-BOOT * 0.6, 6.0)
				v.draw_set_transform(at, -0.3, Vector2(1.0, ArenaView.Y_SCALE))
				v._inked(PackedVector2Array([Vector2(-BOOT * 0.5, -BOOT * 0.22), Vector2(BOOT * 0.45, -BOOT * 0.28),
					Vector2(BOOT * 0.6, 0), Vector2(BOOT * 0.45, BOOT * 0.25), Vector2(-BOOT * 0.5, BOOT * 0.2)]),
					Color(style().ink, 0.5 * al), 2.0)
				v.draw_set_transform(Vector2.ZERO)
		&"hail":
			if ended(run):
				for n in count(6):
					var at := scatter(end, 50.0, run, n)
					stuck(at, (noise(n, 5) - 0.5) * 0.8, 20.0, colors, al, &"needle")
					star(at, 5.0, 4, Color(colors[1], al), Color(colors[1], al), 0.0, 1.5)
		&"crossbow":
			if ended(run):
				for n in count(6):
					stuck(scatter(end, 44.0, run, n), (noise(n, 7) - 0.5) * 0.8, 16.0, colors, al)


## A paw print on the floor: a pad and four toes, squashed.
func _paw(at: Vector2, colors: Array, al: float) -> void:
	v._inked(floor_disc(at, 5.0, 8), Color(colors[0], 0.8 * al), 1.5)
	for n in 4:
		v.draw_colored_polygon(floor_disc(at + Vector2(-6.0 + 4.0 * n, -6.0 - 2.0 * sin(PI * n / 3.0)), 2.0, 6),
			Color(colors[0], 0.8 * al))
