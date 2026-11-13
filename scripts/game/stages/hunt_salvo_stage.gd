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
const FANG_PROFILE := [[1.0, 0.0], [5.0, 0.3], [10.0, 0.62], [14.0, 1.0]]
const BAR_W := 8.0
const PRINT_H := 2.0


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
			var wood := Color(style().wood_light, cal)
			rod(c - d * CROSSBOW * 0.5, c + d * CROSSBOW * 0.6, wood, 7.0)
			var tip_a := c + d * 12.0 + side * CROSSBOW * 0.6
			var tip_b := c + d * 12.0 - side * CROSSBOW * 0.6
			rod(tip_a, c + d * 22.0, Color(style().arrowhead, cal), 4.0)
			rod(c + d * 22.0, tip_b, Color(style().arrowhead, cal), 4.0)
			# The drum magazine: a standing drum on the stock.
			var drum := c - d * 4.0 - Vector2(0, 6)
			solid_pillar(drum, 10.0, 20.0, Color(colors[0], cal))
	for p in live:
		var head := to_screen((p as ProjectileState).pos) - _lift()
		var span := head.distance_to(me)
		drop_shadow(head + _lift(), _lift().y, 8.0, al)
		for n in mini(STREAM_BOLTS, int(span / STREAM_SPACING) + 1):
			var tip := head - d * STREAM_SPACING * n + side * (noise(n, v.sim.tick / 3) - 0.5) * 8.0
			streak(tip - d * BOLT_LENGTH, d, 30.0, 5.0, Color(colors[0], 0.4 * al))
			arrow(tip, d, BOLT_LENGTH, colors, al * (1.0 - 0.08 * n), 3.0, _lift().y)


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
		drop_shadow(h + _lift(), _lift().y, 7.0, al)
		streak(h - _dir(run) * 40.0, _dir(run), 60.0, 8.0, Color(colors[0], 0.5 * al))
		arrow(h, _dir(run), 44.0, colors, al, 3.5, _lift().y)


## A fang hanging over the prey, curved in toward its middle; `shut` 0 open (high and out), 1 bitten (down).
func _fang(prey: Vector2, root: Vector2, s: float, shut: float, colors: Array, al: float) -> void:
	var drop := ease_in(shut) * 52.0
	var r := root + Vector2(s * 10.0 * (1.0 - shut), drop)
	var tip := r + Vector2(-s * 14.0, FANG_LENGTH)
	var profile := []
	for q in FANG_PROFILE:
		profile.append(Vector2(q[0], q[1] * FANG_LENGTH))
	drop_shadow(Vector2(tip.x, prey.y), OVER_HEAD - drop, 12.0, al)
	solid_lathe(tip, profile, Color(style().bone, al), 1.0, Vector2(s * 0.12, 0.0), 0.0, false, true)
	v.draw_line(r + Vector2(0, 6), tip, Color(colors[0], al * 0.7), 2.0)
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
			solid_pillar(b, TALLY_HEIGHT * grow, BAR_W, Color(colors[0], 1.0), tal)
		else:
			var b := top + Vector2(-w * 0.5 - 8.0, TALLY_HEIGHT * 0.35) + off
			var e := top + Vector2(w * 0.5 + 8.0, -TALLY_HEIGHT * 0.35) + off
			solid_blade(b, b.lerp(e, grow), BAR_W * 1.2, Color(colors[1], 1.0), tal)
	drop_shadow(prey, OVER_HEAD, 26.0, tal)
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		drop_shadow(h + _lift(), _lift().y, 6.0, al)
		arrow(h, _dir(run), 40.0, colors, al, 3.0, _lift().y)
	# The kick lands: a star of the glow at the prey's chest.
	if int(run.kick_tick) >= 0:
		var since_kick := v.sim.tick - int(run.kick_tick)
		if since_kick < 10:
			var u := float(since_kick) / 10.0
			floor_wave(prey, BOOT * (0.6 + 0.8 * u), 8.0, 8.0, Color(colors[0], 1.0), al * (1.0 - u))


# --- Wolf Pack Volley ---

func _wolves(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var me := to_screen(run.pos)
	# The howling head rises over the hunter through the startup and stays while the pack runs.
	var rise := ease_out(float(run_tick(run) + 1) / maxf(a.startup, 1.0))
	var stay := 1.0 if not live.is_empty() or not ended(run) else 1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0)
	_howl(me - Vector2(0, OVER_HEAD + 50.0 * rise), HOWL * scale_of(run), colors, al * rise * stay)
	var k := 0
	for p in live:
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var dir := _screen_vector_of(ps, run)
		drop_shadow(h + _lift(), _lift().y, 9.0, al)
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
	var fur := Color(style().ink.lerp(colors[0], 0.5), al)
	drop_shadow(c + Vector2(0, OVER_HEAD + 50.0), OVER_HEAD + 50.0, s, al)
	solid_spike(c + Vector2(-s * 0.35, -s * 0.2), s * 0.6, s * 0.34, fur, 1.0, -s * 0.08)
	solid_spike(c + Vector2(s * 0.05, -s * 0.3), s * 0.6, s * 0.34, fur, 1.0, s * 0.04)
	solid_ball(c, s * 0.52, fur)
	solid_blade(c + Vector2(s * 0.2, s * 0.05), c + Vector2(s * 0.95, -s * 0.9), s * 0.5, fur)
	solid_blade(c + Vector2(s * 0.15, s * 0.2), c + Vector2(s * 0.7, -s * 0.4), s * 0.22, fur.darkened(0.3))
	solid_ball(c + Vector2(s * 0.1, -s * 0.18), s * 0.08, Color(colors[1], al), 1.0, false)


func _wolf_head(c: Vector2, dir: Vector2, s: float, colors: Array, al: float) -> void:
	var side := dir.orthogonal()
	if side.y > 0.0:
		side = -side
	var fur := Color(colors[0], al)
	solid_spike(c + side * s * 0.4 - dir * s * 0.1, s * 0.4, s * 0.25, fur, 1.0)
	solid_ball(c - dir * s * 0.1, s * 0.5, fur)
	solid_blade(c, c + dir * s, s * 0.45, fur)
	solid_ball(c + dir * s * 0.1 + side * s * 0.15, s * 0.1, Color(colors[1], al), 1.0, false)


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
	for p in live:
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var travelled := h.distance_to(me)
		drop_shadow(h + _lift(), _lift().y, 14.0, al)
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
					floor_pit(at, 6.0, 6.0 * ArenaView.Y_SCALE, 2.0, Color(style().health, 1.0), al)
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
				floor_plate(at, BOOT * 0.55, BOOT * 0.25 * ArenaView.Y_SCALE * 1.4, PRINT_H, Color(style().ink, 1.0), 0.6 * al)
		&"hail":
			if ended(run):
				for n in count(6):
					var at := scatter(end, 50.0, run, n)
					stuck(at, (noise(n, 5) - 0.5) * 0.8, 20.0, colors, al, &"needle")
		&"crossbow":
			if ended(run):
				for n in count(6):
					stuck(scatter(end, 44.0, run, n), (noise(n, 7) - 0.5) * 0.8, 16.0, colors, al)


## A paw print on the floor: a pad and four toes, squashed.
func _paw(at: Vector2, colors: Array, al: float) -> void:
	var c := Color(colors[0], 1.0)
	floor_plate(at, 5.0, 5.0 * ArenaView.Y_SCALE, PRINT_H, c, 0.85 * al)
	for n in 4:
		var toe := at + Vector2(-6.0 + 4.0 * n, -6.0 - 2.0 * sin(PI * n / 3.0))
		floor_plate(toe, 2.2, 2.2 * ArenaView.Y_SCALE, PRINT_H, c, 0.85 * al)
