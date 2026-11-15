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
const POLE_H := 190.0
const POLE_BACK := 10.0
const EAGLE := 110.0
## The javelin's streak width and the cleave's crescent radius.
const STREAK := 10.0
const CRESCENT := 190.0
const CRESCENT_TICKS := 14
## The hand of the verdict: size, how high over the prey's head, the jab at each hit (px, ticks).
const HAND := 80.0
const HAND_LIFT := 125.0
const JAB := 22.0
## The verdict hand hangs this far beside the prey, not over it.
const HAND_BESIDE := 0.0
const JAB_TICKS := 4
## The arches: how many, their height and width.
const ARCHES := 10
const ARCH_H := 84.0
const ARCH_W := 36.0
const ARCH_SPIN := 0.012
## An arch's leg width and its lintel's thickness (share of the arch width).
const ARCH_LEG := 0.3
const ARCH_LINTEL := 0.3
## The arch wall's width (share of the arch width), side depth, the opening's half width, spring height, rise, and arc segments.
const ARCH_WALL := 1.5
const ARCH_DEPTH := 0.3
const ARCH_HOLE := 0.28
const ARCH_SPRING := 0.5
const ARCH_RISE := 0.3
const ARCH_ARC := 8
## The arches stand at this share of the hit's radius (rising to ARCH_FALL_SHARE as they fall outward), never outside the hit.
const ARCH_SHARE := 0.8
const ARCH_FALL_SHARE := 0.95
## The cleave's crescent reaches at most this share of the hit's far end (its centre is 0.3 of its radius ahead), and the
## hand of the verdict is held this far (px) inside the hit's far end.
const CLEAVE_SHARE := 1.0
## The crescent's centre is this share of its radius ahead of the caster.
const CLEAVE_AHEAD := 0.6
const HAND_INSET := 60.0


## The crescent's radius: its size, at most as far as the hit reaches.
func _cleave_r(run: Dictionary) -> float:
	return minf(CRESCENT * size_of(run), hit_far(run, CRESCENT) * CLEAVE_SHARE)


## The run's action is the cleave itself (also when it is cast alone, as the Training Room's hit boxes show it).
func _is_cleave(run: Dictionary) -> bool:
	return String(run.action.id).ends_with("_cleave")


func _thumb_prey(run: Dictionary) -> Vector2:
	return hit_inset(run, prey_feet(run, 200.0), HAND_INSET)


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
			_cleave(run, feet, al, part(run) == 2 or _is_cleave(run))
		&"arches":
			_arches(run, feet, al, false)
			_cleave(run, feet, al, part(run) == 1 or _is_cleave(run))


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
		return
	var dir := flat_dir(run)
	var c := ground(feet, dir * _cleave_r(run) * CLEAVE_AHEAD)
	var pts := lune(Vector2.ZERO, _cleave_r(run) * 0.8, dir, 0.18)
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
	cast(foot, 8.0, POLE_H * rise, al * rise)
	solid_pillar(foot, POLE_H * rise, 7.0, st.wood_light, al)
	# A banner hanging from the crossbar, then the laurel and the eagle over it.
	var bar := top + Vector2(0, EAGLE * 0.45)
	solid_blade(bar - Vector2(EAGLE * 0.45, 0), bar + Vector2(EAGLE * 0.45, 0), 7.0, st.grace_dark, al)
	var sway := sin(tick() * 0.12) * 4.0
	thick(PackedVector2Array([bar + Vector2(-EAGLE * 0.36, 0), bar + Vector2(EAGLE * 0.36, 0),
		bar + Vector2(EAGLE * 0.36 + sway, EAGLE * 0.75), bar + Vector2(sway, EAGLE * 0.6), bar + Vector2(-EAGLE * 0.36 + sway, EAGLE * 0.75)]),
		side_vec(EAGLE * 0.06), st.health, al * rise, INK)
	laurel(top, EAGLE * 0.28, PI * 0.15, PI * 0.85, 4, colors, al * rise, ArenaView.Y_SCALE)
	laurel(top, EAGLE * 0.28, PI * 0.85, PI * 1.85, 4, colors, al * rise, ArenaView.Y_SCALE)
	_eagle(top - Vector2(0, EAGLE * 0.12), EAGLE * rise, al)


## An eagle with spread wings as solids: two stepped wings with thickness (tilted up from the body), a ball body, a
## ball head and a hooked beak.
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
		thick(wing, side_vec(span * 0.08), gold, al, INK)
	solid_ball(c + Vector2(0, span * 0.08), span * 0.15, st.grace_dark.lerp(gold, 0.5), al)
	solid_ball(c + Vector2(0, -span * 0.16), span * 0.09, st.grace_pale, al)
	solid_blade(c + Vector2(span * 0.02, -span * 0.15), c + Vector2(span * 0.14, -span * 0.1), span * 0.07, st.bone, al)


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
	drop_shadow(s.pos, ArenaView.RIG.shoulder_height, 24.0, al * fade)
	band_line(a, b, Color(style().grace, 0.75 * al * fade), STREAK, 4.0, 0.7)
	v.draw_line(a.lerp(b, 0.4), b, Color(style().grace_pale, al * fade), STREAK * 0.35)
	if s.alive:
		var d := (b - a).normalized() if b.distance_to(a) > 1.0 else ahead(run)
		solid_blade(b - d * 4.0, b + d * 24.0, 14.0, style().bone, al)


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
	var r := _cleave_r(run) * (0.6 + 0.4 * ease_out(u))
	var c := feet + dir * r * CLEAVE_AHEAD - Vector2(0, ArenaView.RIG.hip_height)
	var colors := [style().grace, style().grace_pale]
	shadow(ground(feet, flat_dir(run) * r * 0.6), r * 0.45, al * fade)
	thick(lune(c, r, dir.rotated(-0.5 + 0.9 * ease_out(u)), 0.26), side_vec(r * 0.07), colors[0], al * fade, INK_HEAVY)
	v.draw_polyline(lune(c, r * 0.9, dir.rotated(-0.5 + 0.9 * ease_out(u)), 0.06), Color(colors[1], al * fade), 3.0)
	var ang := dir.rotated(-0.5 + 0.9 * ease_out(u)).angle()
	laurel(c, r * 0.62, ang - 1.2, ang + 1.2, 6, run.colors, al * fade)
	if since == 0:
		light(c, r * 2.0, colors[0])


# --- Pollice Verso ---

func _thumb_floor(run: Dictionary, al: float) -> void:
	var prey := _thumb_prey(run)
	var a: ActionData = run.action
	var u := startup_share(run)
	var red := style().health
	# The arena's judgement ring round the prey.
	ring(prey, 60.0 * (1.4 - 0.4 * u), [red, style().parry_aura_core], al * u, 4.0)
	if int(run.at) >= a.startup:
		sp_impact(prey, 80.0, clampf(float(since_active(run)) / 10.0, 0.0, 1.0), al * 0.9, [red, style().parry_aura_core])


## A downward chevron branded on the floor (pointing toward the camera).
func _chevron_brand(c: Vector2, size: float, fill: Color, al: float) -> void:
	if size < 2.0 or al <= 0.01:
		return
	floor_poly(c, PackedVector2Array([Vector2(-size, -size * 0.4), Vector2(0, size * 0.5), Vector2(size, -size * 0.4),
		Vector2(size * 0.6, -size * 0.7), Vector2(0, 0), Vector2(-size * 0.6, -size * 0.7)]), fill, INK)


func _hand_air(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var prey := _thumb_prey(run)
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
	var c := prey + Vector2(HAND_BESIDE, -(HAND_LIFT + 40.0 * (1.0 - turn) - JAB * jab))
	drop_shadow(prey, HAND_LIFT, HAND * 0.6, al * fade)
	_thumb_hand(c, HAND * size_of(run), PI * 0.5 * (1.0 - turn), al * fade)


## A fist with its thumb out and hanging down, with the forearm and a gold cuff coming down out of the sky: a pillar
## arm, a ring cuff and the fist solid. `_rot` (the verdict's turn) no longer matters: it is a solid.
func _thumb_hand(c: Vector2, size: float, _rot: float, al: float) -> void:
	if al <= 0.01:
		return
	var st := style()
	var skin := st.bone.lerp(st.grace, 0.4)
	thumb_down(c + Vector2(0, size * 0.1), size * 1.0, skin, al)


# --- Colosseum Finale ---

func _arches(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var reach := hit_radius(run, 100.0)
	var p := part(run)
	var rise := ease_out(float(run_tick(run) + 1) / 12.0)
	var fall := 0.0
	if p == 1:
		fall = clampf(float(int(run.at)) / (a.startup + 6.0), 0.0, 1.0)
	if back:
		wash(feet, reach, Color(style().grace_pale, 0.12 * al))
		reach_ring(feet, run, al * (1.0 - fall))
	var turn := float(run_tick(run)) * ARCH_SPIN * TAU
	var st := style()
	for k in count(ARCHES):
		var ang := turn + TAU * k / ARCHES
		var foot := ground(feet, Vector2.from_angle(ang) * reach * lerpf(ARCH_SHARE, ARCH_FALL_SHARE, fall))
		if behind(foot, feet) != back:
			continue
		var h := ARCH_H * rise * (1.0 - fall)
		var lean := Vector2.from_angle(ang).x * 30.0 * fall
		var al_k := al * (1.0 - fall * fall)
		if h < 2.0 or al_k <= 0.01:
			continue
		cast(foot, ARCH_W * 0.6, h, al_k)
		var w := ARCH_W
		var top := foot + Vector2(lean, -h)
		var tang := Vector2.from_angle(ang).orthogonal()
		var tone := st.stone_light.lerp(st.bone, 0.3).lerp(run.colors[0], 0.15)
		# An arch: a thick stone wall facing along the radius with a round-headed opening cut into it, a keystone
		# and a dark inside (the wall stands across the radius, so its face runs along `tang`).
		var wf := w * ARCH_WALL
		var wall := PackedVector2Array([foot - tang * wf * 0.5, foot + tang * wf * 0.5, foot + tang * wf * 0.5 + Vector2(lean, -h),
			foot - tang * wf * 0.5 + Vector2(lean, -h)])
		thick(wall, side_vec(w * ARCH_DEPTH), tone, al_k, INK, true)
		var hole := PackedVector2Array()
		var spring := h * ARCH_SPRING
		hole.append(foot - tang * wf * ARCH_HOLE)
		for j in ARCH_ARC + 1:
			var t := PI * float(j) / ARCH_ARC
			hole.append(foot + Vector2(lean * (spring + sin(t) * h * 0.2) / h, -spring - sin(t) * h * ARCH_RISE) - tang * cos(t) * wf * ARCH_HOLE)
		hole.append(foot + tang * wf * ARCH_HOLE)
		v.draw_colored_polygon(hole, Color(st.void_color, 0.9 * al_k))
		v.draw_polyline(hole, Color(st.ink, al_k), 2.0)
		var key := foot + Vector2(lean, 0.0) - Vector2(0, spring + h * ARCH_RISE + h * 0.05)
		solid_box(key, wf * 0.16, wf * 0.12, h * 0.12, lit_tone(tone), al_k)
