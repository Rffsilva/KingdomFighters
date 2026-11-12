extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's grabs: Rage Grab, Hundred-Ton Hold, Final Atomic Drop and Giant Swing. Variants
## (VARIANTS in group_might.gd):
## - `rage`: a giant red claw opens in front of the charging caster and closes on the prey; then horns of rage
##   burn over the caster's head with a red ring at its feet.
## - `ton`: a chain and shackle seize the prey; a hundred-ton iron weight falls out of the sky onto it (its
##   shadow grows as it nears); the throw whirls it round an orbit; a square dent stays.
## - `atomic`: a chain lifts the prey; a column of light climbs to the sky through the drop's wind-up; at the
##   impact a mushroom cloud rises over a blast ring; a scorched ring stays.
## - `swing`: a chain on the prey; the spin's orbit track on the floor with comet swooshes round the caster;
##   an arrow on the floor flings it away; a spiral scuff stays.

const LOOK := &"might_grapple"
const AFTER_TICKS := 90
## The prey is locked within this many px.
const LOCK_PX := 240.0
## The claw: size, height over the floor (chest), how far ahead of the caster.
const CLAW := 120.0
const CLAW_LIFT := 52.0
const CLAW_AHEAD := 42.0
## Rage horns over the head: size, flame size, the ring at the feet.
const HORNS := 100.0
const RAGE_FLAME := 30.0
const RAGE_RING := 70.0
## Flames along each horn; the rage burst's star size and ticks at the hit; ticks the claw holds the prey.
const HORN_FLAMES := 3
const RAGE_BURST := 90.0
const RAGE_BURST_TICKS := 12
const CLAW_HOLD := 16
## The weight: width, how high it falls from, ticks it lies on the prey before fading.
const WEIGHT := 100.0
const WEIGHT_FROM := 300.0
const WEIGHT_STAY := 14
## The chain's links and their size.
const LINKS := 9
const LINK := 9.0
## The light column: width, height. The mushroom: stem height, cap width, ticks it rises.
const COLUMN_W := 46.0
const COLUMN_H := 330.0
const STEM_H := 130.0
const CAP_W := 170.0
const MUSHROOM_TICKS := 26
## The swing's comets: count, waist height, tail length (radians).
const COMETS := 3
const COMET_LIFT := 30.0
const COMET_TAIL := 1.6
## The fling arrow's length.
const ARROW := 170.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX)


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"rage":
			_rage_floor(run, f, feet, al)
		&"ton":
			_ton_floor(run, feet, al)
		&"atomic":
			_atomic_floor(run, feet, al)
		_:
			_swing_floor(run, feet, al)
	if run.v == &"swing" or (run.v == &"ton" and part(run) == 2):
		_comets(run, feet, al, true)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"rage":
		_claw_at(run, f, feet, al)
	if run.v == &"swing" or (run.v == &"ton" and part(run) == 2):
		_comets(run, feet, al, false)
	if part(run) == 0 and run.v != &"rage":
		_chain(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	match run.v:
		&"rage":
			_rage_air(run, al)
		&"ton":
			_ton_air(run, al)
		&"atomic":
			_atomic_air(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var at := prey_feet(run, 60.0)
	var colors: Array = run.colors
	match run.v:
		&"ton":
			var flat := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
			for k in 4:
				flat[k] *= WEIGHT * 0.5
			floor_poly(at, flat, Color(style().ink, 0.5 * al), 3.0)
			for k in 4:
				var dir := Vector2.from_angle(PI * 0.25 + PI * 0.5 * k)
				crack(at, dir * WEIGHT * 0.6, dir, 60.0, 3.0, colors, al * 0.8, int(run.seed) + k, 1.0, false)
		&"atomic":
			var feet := to_screen(run.pos)
			ring(feet, maxf(float(run.reach), 80.0) * 1.1, [style().ink, colors[0]], al * 0.7, 6.0)
			for k in 10:
				var dir := Vector2.from_angle(TAU * k / 10.0)
				crack(feet, dir * 30.0, dir, maxf(float(run.reach), 80.0), 3.0, colors, al * 0.7, int(run.seed) + k, 1.0, false)
		&"swing":
			var feet := to_screen(run.pos)
			v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			for k in 3:
				v._arc(Vector2.ZERO, maxf(float(run.reach), 80.0) * (0.55 + 0.2 * k), k * 1.7, k * 1.7 + 3.4, 24,
					Color(style().ink, 0.35 * al), 6.0)
			v.draw_set_transform(Vector2.ZERO)


# --- Rage Grab ---

## The claw rides the caster's front hand through the charge, opens, and closes on the hit.
func _claw_at(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var dir := ahead(run)
	var open := ease_out(startup_share(run))
	var shut := 0.0
	if int(run.hit_tick) >= 0:
		shut = clampf(float(tick() - int(run.hit_tick)) / 4.0, 0.0, 1.0)
	elif int(run.at) >= a.startup + a.active:
		shut = clampf(float(int(run.at) - a.startup - a.active) / 6.0, 0.0, 1.0)
	var foot := ground(feet, flat_dir(run) * CLAW_AHEAD)
	var hold := 1.0
	if int(run.hit_tick) >= 0:
		# Closed on the prey: the claw sits on its chest a moment, then lets go.
		foot = foot.lerp(prey_feet(run, CLAW_AHEAD), 0.6)
		hold = clampf(1.0 - float(tick() - int(run.hit_tick) - CLAW_HOLD) / 8.0, 0.0, 1.0)
	var size := CLAW * size_of(run)
	shadow(foot, size * 0.4, al * hold)
	_claw(foot - Vector2(0, CLAW_LIFT), size, dir, open * (1.0 - shut), al * hold, run.colors)


## A clawed hand: a red palm and four bone talons spreading by `open`, curling shut as it falls to 0.
func _claw(c: Vector2, size: float, dir: Vector2, open: float, al: float, colors: Array) -> void:
	if al <= 0.01:
		return
	var st := style()
	var f := dir.normalized()
	var s := f.orthogonal()
	var palm := PackedVector2Array()
	for k in 10:
		var ang := TAU * k / 10.0
		palm.append(c + f * cos(ang) * size * 0.3 + s * sin(ang) * size * 0.27)
	# The forearm back toward the caster.
	inked(PackedVector2Array([c - f * size * 0.1 + s * size * 0.17, c - f * size * 0.62 + s * size * 0.13,
		c - f * size * 0.62 - s * size * 0.13, c - f * size * 0.1 - s * size * 0.17]), Color(st.health.darkened(0.35), al), INK)
	for j in 4:
		var q := float(j) - 1.5
		var base := c + f * size * 0.2 + s * q * size * 0.17
		var fdir := f.rotated(q * 0.32 * (0.3 + open))
		var mid := base + fdir * size * (0.25 + 0.2 * open)
		var bend := -q * 0.25 + (1.0 - open) * 1.5 * (1.0 if q >= 0.0 else -1.0) * 0.6
		var tip := mid + fdir.rotated(bend + (1.0 - open) * 1.2) * size * 0.32
		var w := size * 0.085
		var o := fdir.orthogonal()
		var talon := PackedVector2Array([base + o * w, mid + o * w * 0.8, tip, mid - o * w * 0.8, base - o * w])
		inked(talon, Color(st.bone.lerp(colors[1], 0.3), al), INK)
	var thumb_base := c + s * size * 0.26
	var thumb_tip := thumb_base + (f * 0.6 + s * 0.6 * (0.3 + open)).normalized() * size * 0.38
	inked(PackedVector2Array([thumb_base + f * size * 0.08, thumb_tip, thumb_base - f * size * 0.1]),
		Color(st.bone.lerp(colors[1], 0.3), al), INK)
	inked(palm, Color(st.health.lerp(colors[0], 0.25), al), INK_HEAVY)
	v.draw_line(c - f * size * 0.1, c + f * size * 0.12, Color(st.health.darkened(0.4), al), 3.0)


func _rage_floor(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var red := [style().health, style().parry_aura_core]
	# The charge's furrow: a red streak torn along the floor behind the caster.
	var origin := to_screen(run.origin)
	if origin.distance_to(feet) > 10.0:
		band_line(origin, feet, Color(red[0], 0.7 * al), 10.0, 4.0, 0.6)
	if int(run.at) < a.startup:
		ring(feet, RAGE_RING * (1.4 - 0.4 * startup_share(run)), red, al * startup_share(run), 4.0)


func _rage_air(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0:
		return
	var f := caster(run)
	if f == null:
		return
	var feet := to_screen(f.pos)
	var since := tick() - int(run.hit_tick)
	var grow := ease_out(float(since) / 10.0)
	var red := [style().health, style().parry_aura_core]
	var pulse := 0.85 + 0.15 * sin(tick() * 0.4)
	ring(feet, RAGE_RING * (0.6 + 0.4 * grow) * pulse, red, al * grow, 4.0)
	var head := feet - Vector2(0, head_top(f) + 4.0)
	var hs := HORNS * size_of(run) * grow
	shadow(feet, RAGE_RING * 0.5, al * grow)
	if since < RAGE_BURST_TICKS:
		var b := float(since) / RAGE_BURST_TICKS
		star(feet - Vector2(0, head_top(f) * 0.5), RAGE_BURST * ease_out(b), 10, Color(red[0], al * (1.0 - b)),
			Color(red[1], al * (1.0 - b)), b, INK)
	horns(head, hs, style().health.lerp(style().bone, 0.2), al * grow)
	for sgn in [-1.0, 1.0]:
		for k in HORN_FLAMES:
			var u := (k + 1.0) / HORN_FLAMES
			var at := head + Vector2(sgn * hs * (0.18 + 0.5 * u), -hs * (0.05 + 0.55 * u * u) + hs * 0.12 * sin(PI * u))
			flame(at, RAGE_FLAME * (0.6 + 0.4 * u) * grow, red, al * grow, k * 7 + int(sgn) + 3)


# --- Hundred-Ton Hold ---

func _ton_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var prey := prey_feet(run, 50.0)
	var colors: Array = run.colors
	if part(run) == 0:
		ring(prey, 30.0, colors, al, 4.0)
	elif part(run) == 1:
		var a: ActionData = run.action
		var u := startup_share(run)
		if int(run.at) < a.startup:
			ring(prey, WEIGHT * (1.2 - 0.5 * u), colors, al * u, 3.0)
		else:
			var hit := clampf(float(since_active(run)) / 10.0, 0.0, 1.0)
			ring(prey, WEIGHT * (0.7 + 1.2 * ease_out(hit)), colors, al * (1.0 - hit), 6.0)
			dust(prey, WEIGHT, hit, al, int(run.seed), 8)
	else:
		reach_ring(feet, run, al)


func _ton_air(run: Dictionary, al: float) -> void:
	if part(run) != 1 or ended(run):
		return
	var a: ActionData = run.action
	var prey := prey_feet(run, 50.0)
	var at := int(run.at)
	var h: float
	var fade := 1.0
	if at < a.startup:
		h = WEIGHT_FROM * (1.0 - ease_in(startup_share(run)))
	else:
		var since := since_active(run)
		h = 6.0 * absf(sin(since * 0.9)) * maxf(0.0, 1.0 - since / 6.0)
		fade = clampf(1.0 - float(since - WEIGHT_STAY) / 8.0, 0.0, 1.0)
	var near := 1.0 - h / WEIGHT_FROM
	shadow(prey, WEIGHT * 0.55 * (0.4 + 0.6 * near), al * (0.4 + 0.6 * near))
	_weight(prey - Vector2(0, h), WEIGHT * size_of(run), run.colors, al * fade)


## An iron weight standing on `foot`: a trapezoid block, a band and rivets, a ring handle on top.
func _weight(foot: Vector2, w: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var h := w * 0.78
	var block := PackedVector2Array([foot + Vector2(-w * 0.5, 0), foot + Vector2(-w * 0.36, -h), foot + Vector2(w * 0.36, -h),
		foot + Vector2(w * 0.5, 0)])
	var iron := st.stone_dark.lerp(st.ink, 0.2)
	v._arc(foot + Vector2(0, -h - w * 0.06), w * 0.18, PI, TAU, 10, Color(st.ink, al), 11.0)
	v._arc(foot + Vector2(0, -h - w * 0.06), w * 0.18, PI, TAU, 10, Color(st.stone_light, al), 5.0)
	inked(block, Color(iron, al), INK_HEAVY)
	v.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 0.36, -h), foot + Vector2(-w * 0.1, -h),
		foot + Vector2(-w * 0.18, 0), foot + Vector2(-w * 0.5, 0)]), Color(st.stone_light, 0.6 * al))
	band_line(foot + Vector2(-w * 0.44, -h * 0.35), foot + Vector2(w * 0.44, -h * 0.35), Color(colors[0], al), 7.0, 3.0, 0.9)
	for k in 4:
		facet(foot + Vector2(-w * 0.3 + w * 0.2 * k, -h * 0.35), 3.0, Color(colors[1], al))


## A chain from the caster's hand to the prey's chest, links alternating flat and edge on.
func _chain(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var u := ease_out(startup_share(run))
	if int(run.at) >= a.startup + a.active + 4:
		return
	var from := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	var to := prey_feet(run, 50.0) - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var span := (to - from) * u
	var along := span.normalized() if span.length() > 0.0 else Vector2.RIGHT
	for k in LINKS:
		var p := from + span * (k + 0.5) / LINKS
		if k % 2 == 0:
			v.draw_set_transform(p, along.angle(), Vector2(1.0, 0.6))
			v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, Color(style().ink, al), 6.0)
			v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, Color(style().stone_light.lerp(run.colors[0], 0.3), al), 3.0)
			v.draw_set_transform(Vector2.ZERO)
		else:
			band_line(p - along * LINK, p + along * LINK, Color(style().stone_light, al), 3.0, 3.0, 0.9)
	if u >= 1.0:
		v.draw_set_transform(to + Vector2(0, ArenaView.RIG.hip_height + 10.0), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, 22.0, 0.0, TAU, 16, Color(style().ink, al), 8.0)
		v._arc(Vector2.ZERO, 22.0, 0.0, TAU, 16, Color(run.colors[0], al), 4.0)
		v.draw_set_transform(Vector2.ZERO)


# --- Final Atomic Drop ---

func _atomic_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		return
	var a: ActionData = run.action
	var fire: Array = style().type_colors(&"fire")
	var reach: float = maxf(float(run.reach), 80.0)
	if int(run.at) < a.startup:
		var u := startup_share(run)
		wash(feet, reach, Color(fire[0], 0.15 * al * u))
		ring(feet, reach * (1.3 - 0.3 * u), fire, al * u, 3.0)
		chevrons(feet, reach * 1.1, 8, al * u, fire, 0.0, true)
	else:
		var hit := clampf(float(since_active(run)) / 18.0, 0.0, 1.0)
		wash(feet, reach * 1.4, Color(fire[0], 0.3 * al * (1.0 - hit)))
		ring(feet, reach * (0.6 + 0.9 * ease_out(hit)), fire, al * (1.0 - hit), 8.0)
		dust(feet, reach * 1.2, hit, al, int(run.seed), 12)


func _atomic_air(run: Dictionary, al: float) -> void:
	if part(run) != 1:
		return
	var a: ActionData = run.action
	var feet := to_screen(run.pos)
	var fire: Array = style().type_colors(&"fire")
	var at := int(run.at)
	if at < a.startup and not ended(run):
		# The column of light: the pair rises into the sky.
		var u := startup_share(run)
		var top := feet - Vector2(0, COLUMN_H * ease_out(u * 1.6))
		var w := COLUMN_W * (1.0 - 0.5 * u)
		inked(PackedVector2Array([feet + Vector2(-w * 0.5, 0), top + Vector2(-w * 0.3, 0), top + Vector2(w * 0.3, 0),
			feet + Vector2(w * 0.5, 0)]), Color(fire[0], 0.45 * al), INK)
		v.draw_line(feet, top, Color(fire[1], 0.8 * al), w * 0.25)
		speed_lines(feet - Vector2(0, COLUMN_H * 0.4), Vector2.DOWN, 7, 60.0, COLUMN_W * 2.5, al, fire, int(run.seed))
		return
	# The mushroom cloud: a stem climbing, a cap swelling over it, then drifting up and fading.
	var since := since_active(run) if not ended(run) else a.active + a.recovery + after_t(run)
	var u := clampf(float(since) / MUSHROOM_TICKS, 0.0, 1.0)
	var fade := clampf(1.0 - float(since - MUSHROOM_TICKS * 2) / 30.0, 0.0, 1.0)
	var e := ease_out(u)
	var sz := size_of(run)
	var stem_top := feet - Vector2(0, STEM_H * sz * e)
	var sw := 26.0 * sz
	inked(PackedVector2Array([feet + Vector2(-sw * 1.4, 0), stem_top + Vector2(-sw * 0.6, 0), stem_top + Vector2(sw * 0.6, 0),
		feet + Vector2(sw * 1.4, 0)]), Color(fire[0], 0.85 * al * fade), INK)
	v.draw_line(feet, stem_top, Color(fire[1], 0.7 * al * fade), sw * 0.4)
	var cap_w := CAP_W * sz * (0.3 + 0.7 * e)
	var cap_c := stem_top - Vector2(0, cap_w * 0.12)
	cloud(cap_c, cap_w, cap_w * 0.5, 6, style().ink.lerp(fire[0], 0.8), al * fade, int(run.seed))
	cloud(cap_c - Vector2(0, cap_w * 0.12), cap_w * 0.55, cap_w * 0.3, 4, fire[1], al * fade, int(run.seed) + 5)
	if since == 0:
		light(feet, CAP_W * 2.0, fire[0])


# --- Giant Swing ---

func _swing_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		if part(run) == 0:
			ring(prey_feet(run, 50.0), 30.0, run.colors, al, 4.0)
		return
	var a: ActionData = run.action
	var reach: float = maxf(float(run.reach), 80.0)
	v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._arc(Vector2.ZERO, reach * 0.8, 0.0, TAU, 32, Color(style().ink, 0.4 * al), 10.0)
	v.draw_set_transform(Vector2.ZERO)
	reach_ring(feet, run, al)
	# The fling: a big arrow on the floor once the spin lets go.
	var left := a.startup + a.active - int(run.at)
	if left < 8:
		var u := clampf(1.0 - left / 8.0, 0.0, 1.0)
		var d := flat_dir(run)
		var o := d.orthogonal()
		var base := d * reach * 0.6
		var tip := d * (reach * 0.6 + ARROW * ease_out(u))
		floor_poly(feet, PackedVector2Array([base + o * 12.0, tip - d * 30.0 + o * 12.0, tip - d * 30.0 + o * 32.0, tip,
			tip - d * 30.0 - o * 32.0, tip - d * 30.0 - o * 12.0, base - o * 12.0]), Color(run.colors[0], al), INK)


## Comet swooshes round the caster at waist height, each over its shadow, split by depth.
func _comets(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	if int(run.at) < a.startup:
		return
	var reach: float = maxf(float(run.reach), 80.0) * 0.75
	var turn := float(since_active(run)) * 0.42
	for k in COMETS:
		var head_ang := turn + TAU * k / COMETS
		var foot := ground(feet, Vector2.from_angle(head_ang) * reach)
		if behind(foot, feet) != back:
			continue
		var pts := PackedVector2Array()
		for n in 9:
			var ang := head_ang - COMET_TAIL * n / 8.0
			pts.append(ground(feet, Vector2.from_angle(ang) * reach) - Vector2(0, COMET_LIFT))
		shadow(foot, 16.0, al)
		band_polyline(pts, Color(run.colors[0], al), 12.0, 5.0, 0.8)
		v.draw_polyline(pts, Color(run.colors[1], al), 4.0)
		facet(pts[0], 14.0, Color(run.colors[1], al))
