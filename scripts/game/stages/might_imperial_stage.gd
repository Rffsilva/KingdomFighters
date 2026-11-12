extends "res://scripts/game/stages/might_parts.gd"
## The Gladiator's crowd pleasers: Ave Imperator, Pollice Verso and Colosseum Finale. Variants (VARIANTS in
## group_might.gd):
## - `eagle`: an imperial eagle standard is planted behind the caster as it salutes (a pole with a foot and a
##   shadow, gold wings over a laurel); the javelin flies as a gold streak; the dash leaves gold lines; the
##   cleave is a great gold crescent fringed with laurel; a crescent scar stays.
## - `thumb`: a giant fist hangs in the air over the prey (its shadow below), the thumb turning from the side
##   to straight down through the wind-up; it jabs down at every hit of the spear; a downward chevron is
##   branded on the floor.
## - `arches`: a ring of colosseum arches stands round the caster and turns through the spins (back arches
##   behind it, front arches before it); on the cleave they fall outward and a great crescent cuts ahead.

const LOOK := &"might_imperial"
const AFTER_TICKS := 110
## The prey is locked within this many px.
const LOCK_PX := 420.0
## The standard: pole height, how far behind the caster, the eagle's span.
const POLE_H := 150.0
const POLE_BACK := 46.0
const EAGLE := 70.0
## The javelin's streak width and the cleave's crescent radius.
const STREAK := 10.0
const CRESCENT := 120.0
const CRESCENT_TICKS := 14
## The hand of the verdict: size, how high over the prey's head, the jab at each hit (px, ticks).
const HAND := 96.0
const HAND_LIFT := 120.0
const JAB := 22.0
const JAB_TICKS := 4
## The arches: how many, their height and width.
const ARCHES := 10
const ARCH_H := 70.0
const ARCH_W := 36.0
const ARCH_SPIN := 0.012


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX)


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"eagle":
			_eagle_floor(run, feet, al)
			_standard(run, f, al, true)
		&"thumb":
			_thumb_floor(run, al)
		_:
			_arches(run, feet, al, true)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"eagle":
			_standard(run, f, al, false)
			_cleave(run, feet, al, part(run) == 2)
		&"arches":
			_arches(run, feet, al, false)
			_cleave(run, feet, al, part(run) == 1)


func draw_air(run: Dictionary, al: float) -> void:
	match run.v:
		&"eagle":
			_javelin(run, al)
		&"thumb":
			_hand_air(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var colors: Array = run.colors
	if run.v == &"thumb":
		_chevron_brand(prey_feet(run, 200.0), 46.0, Color(style().health, 0.6 * al), al)
		return
	var dir := flat_dir(run)
	var c := ground(feet, dir * CRESCENT * 0.35)
	var pts := lune(Vector2.ZERO, CRESCENT * 0.8, dir, 0.18)
	var flat := PackedVector2Array()
	for p in pts:
		flat.append(p)
	floor_poly(c, flat, Color(style().ink.lerp(colors[0], 0.3), 0.55 * al), 2.0)


# --- Ave Imperator ---

## Where the standard stands: behind the caster at the run's origin.
func _standard_foot(run: Dictionary) -> Vector2:
	return ground(to_screen(run.origin), -flat_dir(run) * POLE_BACK)


func _standard(run: Dictionary, _f: FighterState, al: float, back: bool) -> void:
	var foot := _standard_foot(run)
	var me := to_screen(run.pos)
	if behind(foot, me) != back:
		return
	var rise := ease_out(float(run_tick(run) + 1) / 10.0)
	var st := style()
	var colors: Array = run.colors
	var top := foot - Vector2(0, POLE_H * rise)
	shadow(foot, 16.0, al * rise)
	band_line(foot, top, Color(st.wood_light, al), 6.0, 4.0, 0.9)
	# A banner hanging from the crossbar, then the laurel and the eagle over it.
	var bar := top + Vector2(0, EAGLE * 0.45)
	band_line(bar - Vector2(EAGLE * 0.45, 0), bar + Vector2(EAGLE * 0.45, 0), Color(st.grace_dark, al), 5.0, 3.0, 0.9)
	var sway := sin(tick() * 0.12) * 4.0
	inked(PackedVector2Array([bar + Vector2(-EAGLE * 0.36, 0), bar + Vector2(EAGLE * 0.36, 0),
		bar + Vector2(EAGLE * 0.36 + sway, EAGLE * 0.75), bar + Vector2(sway, EAGLE * 0.6), bar + Vector2(-EAGLE * 0.36 + sway, EAGLE * 0.75)]),
		Color(st.health, al * rise), INK)
	laurel(top, EAGLE * 0.28, PI * 0.15, PI * 0.85, 4, colors, al * rise)
	laurel(top, EAGLE * 0.28, PI * 0.85, PI * 1.15 + PI * 0.7, 4, colors, al * rise)
	_eagle(top - Vector2(0, EAGLE * 0.12), EAGLE * rise, al)


## An eagle with spread wings: a gold body, two stepped wings, a hooked head.
func _eagle(c: Vector2, span: float, al: float) -> void:
	if al <= 0.01 or span < 4.0:
		return
	var st := style()
	var gold := st.grace
	for sgn in [-1.0, 1.0]:
		var wing := PackedVector2Array([c + Vector2(sgn * span * 0.08, -span * 0.05), c + Vector2(sgn * span * 0.5, -span * 0.45),
			c + Vector2(sgn * span * 0.55, -span * 0.2), c + Vector2(sgn * span * 0.42, -span * 0.12),
			c + Vector2(sgn * span * 0.46, 0.0), c + Vector2(sgn * span * 0.3, -span * 0.02), c + Vector2(sgn * span * 0.32, span * 0.12),
			c + Vector2(sgn * span * 0.1, span * 0.1)])
		inked(wing, Color(gold, al), INK)
	var body := PackedVector2Array([c + Vector2(-span * 0.1, -span * 0.12), c + Vector2(span * 0.1, -span * 0.12),
		c + Vector2(span * 0.08, span * 0.18), c + Vector2(0, span * 0.28), c + Vector2(-span * 0.08, span * 0.18)])
	inked(body, Color(st.grace_dark.lerp(gold, 0.5), al), INK)
	var head := PackedVector2Array([c + Vector2(-span * 0.07, -span * 0.12), c + Vector2(-span * 0.02, -span * 0.27),
		c + Vector2(span * 0.12, -span * 0.24), c + Vector2(span * 0.06, -span * 0.17), c + Vector2(span * 0.06, -span * 0.1)])
	inked(head, Color(st.grace_pale, al), INK_FINE)


func _eagle_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	if part(run) == 1:
		var origin := to_screen(run.origin)
		speed_lines(feet - Vector2(0, ArenaView.RIG.hip_height), (feet - origin).normalized() if feet.distance_to(origin) > 4.0 \
			else ahead(run), 8, 70.0, 50.0, al, [style().grace, style().grace_pale], int(run.seed))
	if part(run) == 0:
		ring(feet, 44.0 * (1.3 - 0.3 * startup_share(run)), [style().grace, style().grace_pale], al, 3.0)


## The javelin: a gold streak from where it flew to where it is, a laurel tip.
func _javelin(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen or ended(run) and after_t(run) > 20:
		return
	var fade := 1.0 if s.alive else clampf(1.0 - float(s.age) / 30.0, 0.0, 1.0)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var a: Vector2 = s.from - lift
	var b: Vector2 = s.pos - lift
	shadow(s.pos, 10.0, al * fade)
	band_line(a, b, Color(style().grace, 0.75 * al * fade), STREAK, 4.0, 0.7)
	v.draw_line(a.lerp(b, 0.4), b, Color(style().grace_pale, al * fade), STREAK * 0.35)
	if s.alive:
		var d := (b - a).normalized() if b.distance_to(a) > 1.0 else ahead(run)
		inked(PackedVector2Array([b + d * 22.0, b + d.orthogonal() * 8.0, b - d.orthogonal() * 8.0]), Color(style().bone, al), INK_FINE)


## The great cleave: a crescent sweeping in front of the caster, laurel leaves on its back edge.
func _cleave(run: Dictionary, feet: Vector2, al: float, on: bool) -> void:
	if not on:
		return
	var since := since_active(run)
	if since < -3:
		return
	var u := clampf(float(since + 3) / CRESCENT_TICKS, 0.0, 1.0)
	var fade := 1.0 - u * u
	var dir := ahead(run)
	var r := CRESCENT * size_of(run) * (0.6 + 0.4 * ease_out(u))
	var c := feet + dir * r * 0.3 - Vector2(0, ArenaView.RIG.hip_height)
	var colors := [style().grace, style().grace_pale]
	shadow(ground(feet, flat_dir(run) * r * 0.6), r * 0.45, al * fade)
	inked(lune(c, r, dir.rotated(-0.5 + 0.9 * ease_out(u)), 0.26), Color(colors[0], al * fade), INK_HEAVY)
	v.draw_polyline(lune(c, r * 0.9, dir.rotated(-0.5 + 0.9 * ease_out(u)), 0.06), Color(colors[1], al * fade), 3.0)
	var ang := dir.rotated(-0.5 + 0.9 * ease_out(u)).angle()
	laurel(c, r * 0.62, ang - 1.2, ang + 1.2, 6, run.colors, al * fade)
	if since == 0:
		light(c, r * 2.0, colors[0])


# --- Pollice Verso ---

func _thumb_floor(run: Dictionary, al: float) -> void:
	var prey := prey_feet(run, 200.0)
	var a: ActionData = run.action
	var u := startup_share(run)
	var red := style().health
	# The arena's judgement ring round the prey.
	ring(prey, 60.0 * (1.4 - 0.4 * u), [red, style().parry_aura_core], al * u, 4.0)
	if int(run.at) >= a.startup:
		_chevron_brand(prey, 46.0 * ease_out(clampf(float(since_active(run)) / 6.0, 0.0, 1.0)), Color(red, 0.8 * al), al)


## A downward chevron branded on the floor (pointing toward the camera).
func _chevron_brand(c: Vector2, size: float, fill: Color, al: float) -> void:
	if size < 2.0 or al <= 0.01:
		return
	floor_poly(c, PackedVector2Array([Vector2(-size, -size * 0.4), Vector2(0, size * 0.5), Vector2(size, -size * 0.4),
		Vector2(size * 0.6, -size * 0.7), Vector2(0, 0), Vector2(-size * 0.6, -size * 0.7)]), fill, INK)


func _hand_air(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var prey := prey_feet(run, 200.0)
	var at := int(run.at)
	var turn := ease_in(startup_share(run))
	var jab := 0.0
	var s := shot(run)
	if s.seen:
		var since: int = s.age if s.alive else 0
		jab = maxf(0.0, 1.0 - float(since % 5) / JAB_TICKS) if s.alive else 0.0
	var fade := 1.0
	if ended(run):
		fade = clampf(1.0 - float(after_t(run) - 30) / 30.0, 0.0, 1.0)
	elif at < a.startup:
		fade = clampf(float(at + 1) / 5.0, 0.0, 1.0)
	var c := prey - Vector2(0, HAND_LIFT + 40.0 * (1.0 - turn) - JAB * jab)
	shadow(prey, HAND * 0.35, al * fade)
	_thumb_hand(c, HAND * size_of(run), PI * 0.5 * (1.0 - turn), al * fade)


## A fist with its thumb out, drawn with the thumb pointing down and turned by `rot` (PI/2: to the side).
func _thumb_hand(c: Vector2, size: float, rot: float, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var skin := st.bone.lerp(st.grace, 0.25)
	v.draw_set_transform(c, rot, Vector2.ONE)
	var w := size * 0.5
	var h := size * 0.42
	# The thumb, straight down out of the fist.
	inked(PackedVector2Array([Vector2(-w * 0.18, h * 0.3), Vector2(w * 0.16, h * 0.3), Vector2(w * 0.14, h * 1.25),
		Vector2(0, h * 1.38), Vector2(-w * 0.16, h * 1.25)]), Color(skin, al), INK_HEAVY)
	v.draw_line(Vector2(-w * 0.1, h * 1.12), Vector2(w * 0.08, h * 1.12), Color(st.ink, 0.6 * al), INK_FINE)
	# The forearm up out of the sky, a gold cuff on it.
	inked(PackedVector2Array([Vector2(-w * 0.32, -h * 0.4), Vector2(w * 0.32, -h * 0.4), Vector2(w * 0.28, -h * 1.9),
		Vector2(-w * 0.28, -h * 1.9)]), Color(skin.darkened(0.12), al), INK)
	inked(PackedVector2Array([Vector2(-w * 0.36, -h * 0.85), Vector2(w * 0.36, -h * 0.85), Vector2(w * 0.34, -h * 1.15),
		Vector2(-w * 0.34, -h * 1.15)]), Color(st.grace, al), INK_FINE)
	# The fist: a block with four curled knuckles bulging on the far side.
	inked(PackedVector2Array([Vector2(-w * 0.5, -h * 0.5), Vector2(w * 0.45, -h * 0.5), Vector2(w * 0.5, h * 0.35),
		Vector2(-w * 0.55, h * 0.35)]), Color(skin, al), INK_HEAVY)
	for k in 4:
		var y := -h * 0.5 + h * 0.85 * (k + 0.5) / 4.0
		var bump := PackedVector2Array()
		for n in 7:
			var q := -PI * 0.5 + PI * n / 6.0
			bump.append(Vector2(w * 0.45, y) + Vector2(cos(q) * w * 0.2, sin(q) * h * 0.11))
		inked(bump, Color(skin, al), INK_FINE)
	v.draw_set_transform(Vector2.ZERO)


# --- Colosseum Finale ---

func _arches(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var reach := maxf(float(run.reach), 100.0)
	var p := part(run)
	var rise := ease_out(float(run_tick(run) + 1) / 12.0)
	var fall := 0.0
	if p == 1:
		fall = clampf(float(int(run.at)) / (a.startup + 6.0), 0.0, 1.0)
	if back:
		wash(feet, reach * 1.2, Color(style().grace_pale, 0.12 * al))
		reach_ring(feet, run, al * (1.0 - fall))
	var turn := float(run_tick(run)) * ARCH_SPIN * TAU
	var st := style()
	for k in count(ARCHES):
		var ang := turn + TAU * k / ARCHES
		var foot := ground(feet, Vector2.from_angle(ang) * reach * (1.15 + 0.3 * fall))
		if behind(foot, feet) != back:
			continue
		var h := ARCH_H * rise * (1.0 - fall)
		var lean := Vector2.from_angle(ang).x * 30.0 * fall
		var al_k := al * (1.0 - fall * fall)
		if h < 2.0 or al_k <= 0.01:
			continue
		shadow(foot, ARCH_W * 0.6, al_k)
		var w := ARCH_W
		var top := foot + Vector2(lean, -h)
		var outline := PackedVector2Array([foot + Vector2(-w * 0.5, 0), top + Vector2(-w * 0.5, 0), top + Vector2(w * 0.5, 0),
			foot + Vector2(w * 0.5, 0), foot + Vector2(w * 0.3, 0), foot + Vector2(w * 0.3 + lean * 0.5, -h * 0.55)])
		for n in 7:
			var q := TAU - PI * n / 6.0
			outline.append(foot + Vector2(lean * 0.6, -h * 0.55) + Vector2(cos(q) * w * 0.3, sin(q) * h * 0.25))
		outline.append(foot + Vector2(-w * 0.3, 0))
		# Front-facing arches lit, side-on ones shaded.
		var lit := 0.5 + 0.5 * sin(ang)
		inked(outline, Color(st.stone_light.lerp(st.bone, 0.3 * lit).lerp(run.colors[0], 0.15), al_k), INK)
		band_line(top + Vector2(-w * 0.55, 0), top + Vector2(w * 0.55, 0), Color(st.grace_dark, al_k), 4.0, 3.0, 0.9)
