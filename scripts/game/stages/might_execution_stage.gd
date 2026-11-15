extends "res://scripts/game/stages/might_parts.gd"
## The death blows: Headsman and Execution. Variants (VARIANTS in group_might.gd):
## - `headsman`: a giant executioner's axe is raised high over the caster through the long wind-up, standing
##   up out of its hands, then falls forward like a guillotine onto a chopping block's line on the floor; a
##   deep cleft and a blood pool stay.
## - `skull`: the rush leaves a dark streak; on contact a skull sentence hangs over the prey (over its
##   shadow); the Death Blow cuts it in a great X and the skull splits; an X scar stays.

const LOOK := &"might_execution"
const AFTER_TICKS := 130
## The axe: haft length, head size, how far it swings (radians from overhead to the floor ahead).
const HAFT := 170.0
const HEAD := 100.0
## The axe head is at most this many px per px of the hit's half width.
const HEAD_PER_HALF := 1.1
const SWING := 2.3
const FALL_TICKS := 4
## The sweep: how many ticks the swept crescent lingers after the fall, its alpha, steps along the arc.
const SWEEP_LINGER := 14
const SWEEP_ALPHA := 0.3
const SWEEP_STEPS := 12
## The blow's burst on the block: radius (flat px).
const STRIKE_R := 90.0
## The block line and the cleft (flat px).
const BLOCK := 100.0
## How deep the blood pool lies (px).
const POOL_DEPTH := 3.0
const CLEFT := 120.0
## The skull: size, height over the prey's head; the X: size, ticks it cuts.
const SKULL := 80.0
const SKULL_LIFT := 50.0
## The skull stands on the floor this far beside the prey, not over it.
const SKULL_SIDE := 70.0
const X_SIZE := 130.0
const X_TICKS := 14
## The sentence's skull, X and ring stay inside the hit: at most this many times its half width across.
const SENTENCE_PER_HALF := 2.0
## The block (flat px) at most this share of the hit's span from the caster, and the cleft at most this many times the hit's half width.
const CLEFT_PER_HALF := 1.7


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, 260.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"headsman":
		_block(run, feet, al)
	else:
		_dash(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"headsman":
		_axe(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v == &"skull":
		_sentence(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var st := style()
	if run.v == &"headsman":
		var c := _block_at(run)
		var d := flat_dir(run).orthogonal()
		var cleft := _cleft(run)
		floor_crack(PackedVector2Array([ground(c, -d * cleft * 0.5), ground(c, -d * cleft * 0.17 + d * 6.0), ground(c, d * cleft * 0.2 - d * 5.0), ground(c, d * cleft * 0.5)]),
			10.0, 6.0, st.void_color, al, 0.0)
		var pool := minf(30.0, hit_radius(run, 30.0) * 0.5)
		floor_pit(c, pool, pool * ArenaView.Y_SCALE, POOL_DEPTH, st.health.darkened(0.3), al)
		return
	var c2 := prey_feet(run, 60.0)
	for sgn in [-1.0, 1.0]:
		floor_crack(PackedVector2Array([ground(c2, Vector2(-1, sgn) * 40.0), ground(c2, Vector2(1, -sgn) * 40.0)]), 7.0, 4.0, st.health.darkened(0.3), al)


# --- Headsman ---

## The chopping block's line on the floor ahead, brightening as the axe nears; the cleft once it lands.
func _block_at(run: Dictionary) -> Vector2:
	return hit_center(run) if int(hit(run).kind) != HitShape.Kind.NONE else ground(to_screen(run.pos), flat_dir(run) * BLOCK)


func _cleft(run: Dictionary) -> float:
	return minf(CLEFT, hit_half(run, CLEFT) * CLEFT_PER_HALF)


func _block(run: Dictionary, _feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var c := _block_at(run)
	var cleft := _cleft(run)
	var d := flat_dir(run).orthogonal()
	var rr := hit_radius(run, STRIKE_R)
	var st := style()
	var u := startup_share(run)
	if int(run.at) < a.startup:
		band_line(ground(c, -d * cleft * 0.5), ground(c, d * cleft * 0.5), Color(st.health, al * u), 4.0, 3.0, 0.8)
		ring(c, minf(40.0, rr * 0.6) * (1.5 - 0.5 * u), [st.health, st.parry_aura_core], al * u, 3.0)
		return
	var hit := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
	floor_crack(PackedVector2Array([ground(c, -d * cleft * 0.5), ground(c, d * cleft * 0.5)]), 12.0, 6.0, st.void_color, al, 0.0)
	ring(c, rr * (0.35 + 0.65 * ease_out(hit)), run.colors, al * (1.0 - hit), 6.0)
	sp_impact(c, minf(STRIKE_R, rr), hit, al * (1.0 - hit), run.colors)
	dust(c, minf(70.0, rr), hit, al, int(run.seed), 8)


## The executioner's axe: standing up out of the caster's hands, raised higher through the wind-up, then
## swung forward down onto the block.
func _axe(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var hands := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	var fwd := ahead(run)
	var sx := -1.0 if fwd.x < -0.05 else 1.0
	var lift := ease_out(startup_share(run))
	var ang := 0.0
	var fade := 1.0
	if at >= a.startup:
		var u := clampf(float(at - a.startup + 1) / FALL_TICKS, 0.0, 1.0)
		ang = SWING * ease_in(u)
		fade = clampf(1.0 - float(at - a.startup - 10) / 12.0, 0.0, 1.0)
	# The axe falls toward the facing (not always across the screen), its sideways reach held inside the hit.
	var length := HAFT * size_of(run)
	var hs := minf(HEAD * size_of(run), hit_half(run, HEAD) * HEAD_PER_HALF)
	var squeeze := minf(1.0, hit_far(run, length) / (length * sin(SWING) + hs * 0.9))
	var fdir := ahead(run).normalized()
	var haft_dir := Vector2(sin(ang) * fdir.x * squeeze, -cos(ang) + sin(ang) * fdir.y * squeeze)
	var base := hands - Vector2(0, 30.0 * lift) * (1.0 - ang / SWING)
	var top := base + haft_dir * length
	var st := style()
	solid_blade(base, top, 11.0, st.wood_light, al * fade)
	# The head: a broad crescent blade on one side of the haft's top, a spike on the other.
	var edge := haft_dir.orthogonal() * sx
	var head := PackedVector2Array([top - haft_dir * hs * 0.1, top + edge * hs * 0.55 - haft_dir * hs * 0.45,
		top + edge * hs * 0.9 - haft_dir * hs * 0.2, top + edge * hs * 0.95 + haft_dir * hs * 0.25,
		top + edge * hs * 0.6 + haft_dir * hs * 0.4, top + haft_dir * hs * 0.15])
	thick(head, side_vec(hs * 0.14), st.stone_light.lerp(run.colors[0], 0.2), al * fade, INK_HEAVY)
	v.draw_line(top + edge * hs * 0.9 - haft_dir * hs * 0.2, top + edge * hs * 0.95 + haft_dir * hs * 0.25,
		Color(st.health, al * fade), 4.0)
	solid_blade(top - edge * hs * 0.05, top - edge * hs * 0.4, hs * 0.14, st.stone_dark, al * fade)
	if at >= a.startup and at < a.startup + FALL_TICKS + SWEEP_LINGER:
		# The swept crescent: a wide pale band from the haft's middle to past the head, over the whole arc so far.
		var life := clampf(1.0 - float(at - a.startup - FALL_TICKS) / SWEEP_LINGER, 0.0, 1.0)
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for n in SWEEP_STEPS + 1:
			var q := ang * n / SWEEP_STEPS
			var dq := Vector2(sin(q) * fdir.x * squeeze, -cos(q) + sin(q) * fdir.y * squeeze)
			inner.append(base + dq * length * 0.55)
			outer.append(base + dq * (length + hs * 0.6))
		var crescent := PackedVector2Array(outer)
		for n in range(SWEEP_STEPS, -1, -1):
			crescent.append(inner[n])
		v.draw_colored_polygon(crescent, Color(run.colors[1].lerp(st.bone, 0.5), SWEEP_ALPHA * al * life))
		band_polyline(outer, Color(st.bone, al * life), 12.0, 4.0, 0.6)


# --- Execution ---

func _dash(run: Dictionary, feet: Vector2, al: float) -> void:
	var origin := to_screen(run.origin)
	if part(run) == 0 and origin.distance_to(feet) > 6.0:
		band_line(origin, feet, Color(style().void_color, 0.7 * al), 14.0, 2.0, 0.5)
		band_line(origin, feet, Color(run.colors[0], 0.7 * al), 3.0, 0.0, 0.0)
	if part(run) == 1:
		var prey := prey_feet(run, 60.0)
		var u := startup_share(run)
		ring(prey, minf(60.0, _span(run, 1.6)) * (1.4 - 0.4 * u), [style().health, style().parry_aura_core], al * u, 4.0)


## Width the sentence's picture may take: `per` times the hit's half width (a fallback when it hits nothing).
func _span(run: Dictionary, per: float) -> float:
	return hit_half(run, 60.0) * per


## The sentence: a skull over the prey once the rush has caught it, cut in a great X by the Death Blow.
func _sentence(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0 and part(run) == 0:
		return
	var prey := prey_feet(run, 60.0)
	var t := tick() - int(run.hit_tick) if int(run.hit_tick) >= 0 else 0
	var appear := ease_out(clampf(float(t) / 6.0, 0.0, 1.0))
	var side := minf(SKULL_SIDE, _span(run, 1.0))
	var sk := minf(SKULL * size_of(run), _span(run, SENTENCE_PER_HALF))
	var c := prey + Vector2(side, -sk * 0.45)
	var cut := 0.0
	if part(run) == 1 and int(run.at) >= run.action.startup:
		cut = clampf(float(since_active(run)) / X_TICKS, 0.0, 1.0)
	elif ended(run):
		cut = 1.0
	var fade := 1.0 - cut * cut
	var size := sk * appear
	cast(prey + Vector2(side, 0), size * 0.25, size * 0.6, al * fade)
	if cut <= 0.0:
		skull(c, size, al * appear, true, prey + Vector2(side, 0))
	else:
		# The skull splits along the cut, halves sliding apart.
		var drift := 20.0 * ease_out(cut)
		skull(c + Vector2(-drift, drift * 0.5), size, al * fade * 0.9)
		skull(c + Vector2(drift, -drift * 0.3), size * 0.95, al * fade * 0.6)
	if cut > 0.0 and cut < 1.0:
		var xs := minf(X_SIZE * size_of(run), _span(run, SENTENCE_PER_HALF))
		var mid := prey - Vector2(0, ArenaView.RIG.hip_height + 10.0)
		var grow := ease_out(minf(cut * 2.5, 1.0))
		for sgn in [-1.0, 1.0]:
			var a := mid + Vector2(-xs * 0.5, sgn * -xs * 0.5)
			var b := mid + Vector2(xs * 0.5, sgn * xs * 0.5)
			solid_blade(a, a.lerp(b, grow), 22.0, style().health.lerp(style().bone, 0.25), al * (1.0 - cut))
			solid_blade(a.lerp(b, 0.5 - 0.5 * grow), a.lerp(b, 0.5 + 0.5 * grow), 8.0, lit_tone(style().health), al * (1.0 - cut))
