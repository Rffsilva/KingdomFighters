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
## What stays round the caster itself (the crossbow, the howling head): within this many px.
const NEAR_CAP := 55.0
## Bolt Storm: bolts drawn along the stream, their spacing and length; the crossbow's size.
const STREAM_BOLTS := 7
const STREAM_SPACING := 72.0
const BOLT_W := 8.0
const FLASH_R := 56.0
const PACK := 3
const BOLT_LENGTH := 100.0
## The view's belt of bolts: how many, ticks between, ticks in flight, scatter round the prey, ticks they stand.
const BELT_BOLTS := 16
const BELT_EVERY := 2
const BELT_FLY := 9
const BELT_SPREAD := 62.0
const BELT_LIFE := 70
const CROSSBOW := 100.0
## Twin Fangs: the fangs' length over the prey, ticks one takes to close.
const FANG_LENGTH := 170.0
## The fangs stand this far apart (px each side), their half span, the width pad past the hit, the least fit.
const FANG_APART := 28.0
const FANG_SPAN := 62.0
const FANG_SIDE_PAD := 15.0
const FANG_FIT_MIN := 0.4
const FANG_CLOSE := 5
const FANG_DROP := 70.0
## The tooth's girth against its old profile, and its bite flash (times the flash radius).
const FANG_GIRTH := 1.5
const FANG_FLASH := 0.8
## Hunter's Verdict: tally strokes, their height, the gap; the boot's size.
const TALLY := 5
const TALLY_HEIGHT := 90.0
const TALLY_GAP := 28.0
const BOOT := 70.0
## Wolf Pack Volley: the howling head's size; a running wolf's size; paw prints left.
const HOWL := 84.0
const WOLF := 50.0
const PAWS := 10
## The wolves' body scale (x the size): the howler and the runners.
const HOWL_BODY := 0.9
## The creature kit's size per old wolf unit, the howler's feet below its centre (share of its size) and the stride (cycles a tick).
const CREATURE_PER_PX := 1.45
const HOWL_FOOT := 0.5
const WOLF_STRIDE := 0.09
const RUN_BODY := 1.1
## Hail of Knives: knives in the fan, its spread (radians), a knife's length.
const FAN_KNIVES := 7
const FAN_SPREAD := 1.4
const FAN_KNIFE := 92.0
## Hail of Knives in flight: knives, ticks in flight, scatter, ticks they stand, sideways gap at the hand, a knife's length.
const HAIL_KNIVES := 9
const HAIL_FLY := 12
const HAIL_SPREAD := 55.0
const HAIL_LIFE := 80
const HAIL_GAP := 12.0
const HAIL_KNIFE := 120.0
## Over a fighter's head (px from its feet).
const OVER_HEAD := 130.0
const FANG_PROFILE := [[2.0, 0.0], [9.0, 0.3], [17.0, 0.62], [24.0, 1.0]]
const BAR_W := 15.0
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
			var cb := minf(CROSSBOW, NEAR_CAP * 1.8)
			var cal := al * hold
			var wood := Color(style().wood_light, cal)
			rod(c - d * cb * 0.5, c + d * cb * 0.6, wood, 12.0)
			var tip_a := c + d * 12.0 + side * cb * 0.6
			var tip_b := c + d * 12.0 - side * cb * 0.6
			rod(tip_a, c + d * 22.0, Color(style().arrowhead, cal), 7.0)
			rod(c + d * 22.0, tip_b, Color(style().arrowhead, cal), 7.0)
			# The drum magazine: a standing drum on the stock.
			var drum := c - d * 4.0 - Vector2(0, 6)
			solid_pillar(drum, 18.0, 34.0, Color(colors[0], cal))
	for b in volley(run, BELT_BOLTS, BELT_EVERY, BELT_FLY, mark_w(run, BELT_SPREAD), BELT_LIFE):
		if int(b.s) < 0:
			drop_shadow((b.head as Vector2) + Vector2(0, float(b.lift)), float(b.lift), 18.0, al)
			var tl := minf(BOLT_LENGTH * 1.8, (b.head as Vector2).distance_to(b.from) + TRAIL_PAD)
			bold_trail(b.head, b.dir, tl, 20.0, colors, al)
			arrow(b.head, b.dir, minf(BOLT_LENGTH * 1.1, tl), colors, al, BOLT_W, b.lift)
		else:
			if int(b.s) < 8:
				impact((b.land as Vector2) - Vector2(0, 8.0), b.land, 26.0, colors, al, float(b.s) / 8.0, int(b.j))
			stuck(b.land, 0.3 * (noise(int(b.j), 2) - 0.5), 66.0, colors, al * float(b.fade))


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
		_fang(run, prey, top + Vector2(-FANG_APART * _fang_fit(run), 0), -1.0, first_shut, colors, open_al)
		_fang(run, prey, top + Vector2(FANG_APART * _fang_fit(run), 0), 1.0, second_shut, colors, open_al)
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		drop_shadow(h + _lift(), _lift().y, 7.0, al)
		var tl := minf(160.0, h.distance_to(to_screen(run.origin) - _lift()) + TRAIL_PAD)
		bold_trail(h, _dir(run), tl, 26.0, colors, al)
		arrow(h, _dir(run), minf(100.0, tl), colors, al, 8.0, _lift().y)


## How much of its width a fang keeps so the pair stays about as wide as the hit.
func _fang_fit(run: Dictionary) -> float:
	return clampf((hit_half(run, FANG_SPAN) + FANG_SIDE_PAD) / FANG_SPAN, FANG_FIT_MIN, 1.0)


## A fang hanging over the prey, curved in toward its middle; `shut` 0 open (high and out), 1 bitten (down).
func _fang(run: Dictionary, prey: Vector2, root: Vector2, s: float, shut: float, colors: Array, al: float) -> void:
	var fit := _fang_fit(run)
	var drop := ease_in(shut) * FANG_DROP
	var r := root + Vector2(s * 16.0 * fit * (1.0 - shut), drop)
	var tip := r + Vector2(-s * 14.0 * fit, FANG_LENGTH)
	# The tooth is a lathe-turned cone, pale bone, so it reads as one fang at any size.
	var profile := []
	for q in FANG_PROFILE:
		profile.append(Vector2(q[0] * FANG_GIRTH * fit, q[1] * FANG_LENGTH))
	drop_shadow(Vector2(tip.x, prey.y), OVER_HEAD - drop, 18.0, al)
	solid_lathe(tip, profile, Color(style().bone.lerp(Color(colors[0], 1.0), 0.1), al), 1.0, Vector2(s * 0.12, 0.0), 0.0, false, true)
	v.draw_line(r + Vector2(0, 6), tip, Color(colors[0], al * 0.8), 5.0)
	if shut >= 1.0:
		solid_ring(prey, mark_r(run, 66.0) * fit, 9.0, Color(colors[0], 1.0), al)
		floor_pit(Vector2(tip.x, prey.y), 9.0, 6.0, 4.0, Color(colors[1], 1.0).darkened(0.5), al)
		impact(prey - Vector2(0, 26.0), prey, mark_r(run, FLASH_R * FANG_FLASH), colors, al * 0.7, 0.3, int(s))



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
	drop_shadow(prey, OVER_HEAD, 40.0, tal)
	reticle(prey, mark_r(run, 84.0), 8.0, colors, al * clampf(strokes / TALLY, 0.0, 1.0))
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		drop_shadow(h + _lift(), _lift().y, 16.0, al)
		var tl := minf(220.0, h.distance_to(to_screen(run.origin) - _lift()) + TRAIL_PAD)
		bold_trail(h, _dir(run), tl, 28.0, colors, al)
		arrow(h, _dir(run), minf(130.0, tl), colors, al, 9.0, _lift().y)
	# The kick lands: a star of the glow at the prey's chest.
	if int(run.kick_tick) >= 0:
		var since_kick := v.sim.tick - int(run.kick_tick)
		if since_kick < 10:
			var u := float(since_kick) / 10.0
			floor_wave(prey, mark_r(run, BOOT) * (0.6 + 0.8 * u), 12.0, 10.0, Color(colors[0], 1.0), al * (1.0 - u))
			impact(prey - Vector2(0, 28.0), prey, mark_r(run, FLASH_R * 1.3), colors, al, u, 3)
			arrow(prey + Vector2(-6, -8), Vector2(0.1, 1.0), 110.0, colors, al * (1.0 - u * 0.5), 9.0)


# --- Wolf Pack Volley ---

func _wolves(run: Dictionary, live: Array, colors: Array, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var me := to_screen(run.pos)
	# The howling head rises over the hunter through the startup and stays while the pack runs.
	var rise := ease_out(float(run_tick(run) + 1) / maxf(a.startup, 1.0))
	var stay := 1.0 if not live.is_empty() or not ended(run) else 1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0)
	_howl(me - Vector2(0, OVER_HEAD + 50.0 * rise), minf(HOWL * scale_of(run), NEAR_CAP * 1.4), colors, al * rise * stay)
	var k := 0
	for p in live:
		var ps := p as ProjectileState
		var h := to_screen(ps.pos) - _lift()
		var dir := _screen_vector_of(ps, run)
		drop_shadow(h + _lift(), _lift().y, 22.0, al)
		bold_trail(h - dir * WOLF * 0.6, dir, minf(220.0, h.distance_to(me - _lift()) + TRAIL_PAD), 34.0, colors, 0.8 * al)
		var side := dir.orthogonal()
		var per := maxi(1, ceili(float(PACK) / maxf(live.size(), 1.0)))
		for w in per:
			var slot := float(w) - (per - 1) * 0.5 + float(k) * 0.37
			var off := side * slot * WOLF * 1.5 - dir * absf(slot) * WOLF * 1.3
			var wc := h + off
			cast(wc + _lift(), WOLF * 0.4, WOLF * 0.6, al)
			_wolf_head(wc, dir, WOLF * (1.0 - 0.1 * absf(slot)), colors, al)
		k += 1


func _screen_vector_of(p: ProjectileState, run: Dictionary) -> Vector2:
	if p.dir != Vector2i.ZERO:
		return v._screen_vector(p.dir)
	return _dir(run)


## A howling wolf rising over the hunter: the whole wolf, muzzle raised.
func _howl(c: Vector2, s: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	drop_shadow(c + Vector2(0, OVER_HEAD + 50.0), OVER_HEAD + 50.0, s, al)
	StageCreatures.quadruped(self, c + Vector2(0, s * HOWL_FOOT), 1.0, s * HOWL_BODY / StageCreatures.FIGHTER_H * CREATURE_PER_PX,
		&"wolf", Color(colors[0], 1.0), al, 0.0)


func _wolf_head(c: Vector2, dir: Vector2, s: float, colors: Array, al: float) -> void:
	var dx := 1.0 if dir.x >= 0.0 else -1.0
	StageCreatures.quadruped(self, c + _lift(), dx, s * RUN_BODY / StageCreatures.FIGHTER_H * CREATURE_PER_PX, &"wolf",
		Color(colors[0], 1.0), al, float(tick()) * WOLF_STRIDE)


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
	for kn in volley(run, HAIL_KNIVES, 1, HAIL_FLY, mark_w(run, HAIL_SPREAD), HAIL_LIFE, HAIL_GAP):
		if int(kn.s) < 0:
			drop_shadow((kn.head as Vector2) + Vector2(0, float(kn.lift)), float(kn.lift), 20.0, al)
			var tl := minf(150.0, (kn.head as Vector2).distance_to(kn.from) + TRAIL_PAD)
			bold_trail(kn.head, kn.dir, tl, 16.0, colors, 0.85 * al)
			knife(kn.head, kn.dir, minf(HAIL_KNIFE, tl), colors, al, true)
		else:
			if int(kn.s) < 6:
				impact((kn.land as Vector2) - Vector2(0, 8.0), kn.land, 22.0, colors, al, float(kn.s) / 6.0, int(kn.j))
			stuck(kn.land, (noise(int(kn.j), 5) - 0.5) * 0.8, 72.0, colors, al * float(kn.fade), &"needle")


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
					var at := scatter(end, mark_w(run, 70.0), run, n)
					stuck(at, (noise(n, 5) - 0.5) * 0.8, 70.0, colors, al, &"needle")
				light_pool(end, mark_w(run, 90.0), Color(colors[0], 1.0), 0.8 * al)
		&"crossbow":
			if ended(run):
				for n in count(6):
					stuck(scatter(end, mark_w(run, 60.0), run, n), (noise(n, 7) - 0.5) * 0.8, 60.0, colors, al)


## A paw print on the floor: a pad and four toes, squashed.
func _paw(at: Vector2, colors: Array, al: float) -> void:
	var c := Color(colors[0], 1.0)
	floor_plate(at, 5.0, 5.0 * ArenaView.Y_SCALE, PRINT_H, c, 0.85 * al)
	for n in 4:
		var toe := at + Vector2(-6.0 + 4.0 * n, -6.0 - 2.0 * sin(PI * n / 3.0))
		floor_plate(toe, 2.2, 2.2 * ArenaView.Y_SCALE, PRINT_H, c, 0.85 * al)
