extends "res://scripts/game/stages/might_parts.gd"
## The mantles, Supers that change the caster: Jotun Wrath, Unbreakable and Champion of the Sands. Variants
## (VARIANTS in group_might.gd):
## - `jotun`: a frost giant's horned head and shoulders rise behind the caster, its eyes lit; the shockwave
##   rings out with ice spires round it; a frost ring and crystals stay.
## - `iron`: riveted iron plates slide in and close round the body (back plates behind it, front plates before
##   it), a clang rings off an anvil ring on the floor, sparks fly; an iron rim stays a moment.
## - `sands`: a sun medallion of gold rays spreads on the sand, a laurel crown comes down onto the caster's head
##   and the crowd's roses rain round it (each over its shadow); the crown stays a moment.

const LOOK := &"might_mantle"
const AFTER_TICKS := 120
## The giant: height of the head over the floor, its head size, how far behind the caster it stands.
const GIANT_H := 150.0
const GIANT_HEAD := 56.0
const GIANT_BACK := 40.0
## Ice spires round the shockwave.
const ICE_SPIRES := 10
const ICE_H := 60.0
## The plates: how many, the ring they close on (flat px), how far out they start, their height.
const PLATES := 6
const PLATE_R := 26.0
const PLATE_FROM := 90.0
const PLATE_H := 110.0
## A plate's thickness (px).
const PLATE_T := 16.0
## Ticks the plates hold after the clang; sparks.
const PLATE_HOLD := 22
const SPARKS := 10
## The sun's rays and their reach (share of the reach); the crown's size and fall; roses.
const SUN_RAYS := 16
## How high the sun medallion stands off the sand (px).
const MEDALLION_H := 18.0
const CROWN := 46.0
const CROWN_FROM := 140.0
const ROSES := 12
const ROSE_FALL := 40
## A rose's size (px).
const ROSE_R := 6.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"jotun":
			_giant(run, f, feet, al)
			_frost(run, feet, al, true)
		&"iron":
			_anvil(run, feet, al)
			_plates(run, feet, al, true)
		_:
			_sun(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"jotun":
			_frost(run, feet, al, false)
		&"iron":
			_plates(run, feet, al, false)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v == &"sands":
		_crown(run, al)
		_roses(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var reach := maxf(float(run.reach), 100.0)
	match run.v:
		&"jotun":
			var ice: Array = style().type_colors(&"ice")
			ring(feet, reach * 0.9, ice, al * 0.6, 5.0)
			for k in 8:
				var p := ground(feet, Vector2.from_angle(TAU * (k + 0.5) / 8.0) * reach * 0.9)
				solid_spike(p, 16.0, 9.0, ice[0], al)
		&"sands":
			_sun_rays(feet, reach, 0.6 * al)


# --- Jotun Wrath ---

func _ice() -> Array:
	return style().type_colors(&"ice")


## The frost giant behind the caster: shoulders, a bearded head, a horned helm, eyes lit.
func _giant(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var rise := ease_out(float(at + 1) / (a.startup + 4.0))
	var fade := clampf(1.0 - float(at - a.startup - a.active - 6) / 14.0, 0.0, 1.0)
	var gal := al * fade * rise
	if gal <= 0.01:
		return
	var ice := _ice()
	var st := style()
	var foot := ground(feet, -flat_dir(run) * GIANT_BACK) - Vector2(0, 8.0)
	var sz := size_of(run)
	var head := foot - Vector2(0, GIANT_H * sz * rise)
	var hs := GIANT_HEAD * sz
	var skin := st.stone.lerp(ice[0], 0.75).lightened(0.1)
	shadow(foot, hs * 1.2, gal * 0.6)
	# The torso below the shoulders and two arms hanging to big fists, so the giant is a body.
	solid_pillar(foot, GIANT_H * sz * rise - hs * 0.5, hs * 2.4, skin.darkened(0.1), gal * 0.85)
	for sgn in [-1.0, 1.0]:
		var hand := foot + Vector2(sgn * hs * 2.5, -hs * 0.4)
		bar(head + Vector2(sgn * hs * 1.7, hs * 1.3), hand, hs * 0.75, skin.darkened(0.05), gal * 0.9)
		solid_ball(hand, hs * 0.55, skin.lightened(0.1), gal)
	# The shoulders and chest (a thick slab), the beard, the face and the helm (balls), the horns (curved solids).
	thick(PackedVector2Array([head + Vector2(-hs * 1.9, hs * 1.4), head + Vector2(-hs * 1.2, hs * 0.75), head + Vector2(hs * 1.2, hs * 0.75),
		head + Vector2(hs * 1.9, hs * 1.4), head + Vector2(hs * 1.5, hs * 2.6), head + Vector2(-hs * 1.5, hs * 2.6)]),
		side_vec(hs * 0.3), skin.darkened(0.15), gal * 0.9, INK_HEAVY)
	# The shoulders' lit top plane and two round pauldrons, so the bust is a body, not a slab.
	thick(PackedVector2Array([head + Vector2(-hs * 1.8, hs * 1.4), head + Vector2(-hs * 1.2, hs * 0.75), head + Vector2(hs * 1.2, hs * 0.75),
		head + Vector2(hs * 1.8, hs * 1.4), head + Vector2(hs * 1.3, hs * 1.7), head + Vector2(-hs * 1.3, hs * 1.7)]),
		Vector2.ZERO, lit_tone(skin), gal, 0.0, false)
	for sgn in [-1.0, 1.0]:
		solid_ball(head + Vector2(sgn * hs * 1.7, hs * 1.3), hs * 0.6, skin.lightened(0.05), gal)
	thick(PackedVector2Array([head + Vector2(-hs * 0.55, hs * 0.2), head + Vector2(hs * 0.55, hs * 0.2), head + Vector2(hs * 0.3, hs * 1.2),
		head + Vector2(0, hs * 1.45), head + Vector2(-hs * 0.3, hs * 1.2)]), side_vec(hs * 0.15), ice[1].lerp(st.bone, 0.4), gal, INK)
	horns(head - Vector2(0, hs * 0.45), hs * 2.0, st.bone, gal)
	solid_ball(head + Vector2(0, hs * 0.05), hs * 0.62, skin, gal)
	solid_ball(head + Vector2(0, -hs * 0.3), hs * 0.6, st.stone_light.lerp(ice[0], 0.3), gal)
	for sgn in [-1.0, 1.0]:
		facet(head + Vector2(sgn * hs * 0.22, hs * 0.08), hs * 0.09, Color(ice[1], gal))


## The shockwave: a frost ring out to the reach with ice spires standing up round it.
func _frost(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var ice := _ice()
	var reach := maxf(float(run.reach), 100.0)
	if at < a.startup:
		if back:
			ring(feet, reach * (1.3 - 0.3 * startup_share(run)), ice, al * startup_share(run), 3.0)
		return
	var u := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
	if back:
		wash(feet, reach, Color(ice[0], 0.22 * al * (1.0 - u * 0.5)))
		ring(feet, reach * ease_out(u), ice, al, 6.0)
	var melt := clampf(float(since_active(run) - 24) / 12.0, 0.0, 1.0)
	for k in count(ICE_SPIRES):
		var ang := TAU * (k + 0.4 * noise(int(run.seed), k)) / ICE_SPIRES
		var foot := ground(feet, Vector2.from_angle(ang) * reach * ease_out(u) * 0.92)
		if behind(foot, feet) != back:
			continue
		var h := ICE_H * size_of(run) * ease_out(u) * (1.0 - melt) * (0.6 + 0.6 * noise(k, 3))
		shadow(foot, 12.0, al * (1.0 - melt))
		spire(foot, h, 22.0, al * (1.0 - melt), ice[0], cos(ang) * h * 0.3)


# --- Unbreakable ---

func _anvil(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var since := since_active(run)
	var st := style()
	var iron := [st.stone_light, st.bone]
	ring(feet, PLATE_R * 2.2, iron, al, 6.0)
	if since >= 0 and since < 16:
		var u := float(since) / 16.0
		ring(feet, PLATE_R * (2.2 + 3.0 * ease_out(u)), [st.hyperarmor_rim, st.bone], al * (1.0 - u), 5.0)
		for k in count(SPARKS):
			var d := Vector2.from_angle(TAU * noise(k, 7))
			var p := feet - Vector2(0, ArenaView.RIG.hip_height) + Vector2(d.x, d.y * 0.6 - 0.4) * 90.0 * ease_out(u)
			band_line(p, p - d * 12.0, Color(st.hyperarmor_rim, al * (1.0 - u)), 3.0, 2.0, 0.6)
	if int(run.at) < a.startup:
		ring(feet, PLATE_FROM * (1.0 - 0.6 * startup_share(run)), iron, al * startup_share(run), 3.0)


## The plates closing round the body: each a curved iron panel on the floor circle, riveted.
func _plates(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var close := ease_in(clampf(float(at + 1) / a.startup, 0.0, 1.0))
	var hold := clampf(1.0 - float(at - a.startup - PLATE_HOLD) / 12.0, 0.0, 1.0)
	var pal := al * hold
	if pal <= 0.01:
		return
	var st := style()
	var r := lerpf(PLATE_FROM, PLATE_R, close)
	var h := PLATE_H * size_of(run)
	for k in PLATES:
		var a0 := TAU * k / PLATES + 0.06
		var a1 := TAU * (k + 1) / PLATES - 0.06
		var mid := (a0 + a1) * 0.5
		if (sin(mid) >= 0.0) == back:
			continue
		var p0 := ground(feet, Vector2.from_angle(a0) * r)
		var p1 := ground(feet, Vector2.from_angle(a1) * r)
		var lit := 0.5 + 0.5 * cos(mid - PI * 0.25)
		var fill := st.stone_dark.lerp(st.hyperarmor, 0.35 + 0.4 * lit)
		var q0 := ground(feet, Vector2.from_angle(a0) * (r - PLATE_T))
		var q1 := ground(feet, Vector2.from_angle(a1) * (r - PLATE_T))
		inked(PackedVector2Array([p0, p1, p1 - Vector2(0, h), p0 - Vector2(0, h)]), Color(fill, pal), INK)
		inked(PackedVector2Array([p0 - Vector2(0, h), p1 - Vector2(0, h), q1 - Vector2(0, h), q0 - Vector2(0, h)]),
			Color(lit_tone(fill), pal), INK_FINE)
		band_line(p0 - Vector2(0, h * 0.85), p1 - Vector2(0, h * 0.85), Color(st.hyperarmor_rim, pal), 3.0, 2.0, 0.8)
		for n in 2:
			facet(p0.lerp(p1, 0.25 + 0.5 * n) - Vector2(0, h * 0.5), 2.5, Color(st.bone, pal))


# --- Champion of the Sands ---

func _sun(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var reach := maxf(float(run.reach), 100.0)
	var grow := ease_out(float(int(run.at) + 1) / (a.startup + 6.0))
	var gold := [style().grace, style().grace_pale]
	wash(feet, reach * grow, Color(style().grace_pale, 0.2 * al))
	_sun_rays(feet, reach * grow, al)
	floor_plate(feet, reach * 0.35 * grow, reach * 0.35 * grow * ArenaView.Y_SCALE, MEDALLION_H, gold[0], al)
	ring(feet, reach * 0.35 * grow, gold, al, 5.0)
	if int(run.at) >= a.startup:
		var u := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
		ring(feet, reach * (0.4 + 0.7 * ease_out(u)), gold, al * (1.0 - u), 7.0)


func _sun_rays(feet: Vector2, r: float, al: float) -> void:
	for k in SUN_RAYS:
		var d := Vector2.from_angle(TAU * k / SUN_RAYS + tick() * 0.004)
		var o := d.orthogonal()
		var len := r * (1.0 if k % 2 == 0 else 0.7)
		floor_poly(feet, PackedVector2Array([d * r * 0.38 + o * 9.0, d * len, d * r * 0.38 - o * 9.0]),
			Color(style().grace.lerp(style().grace_pale, 0.3 * (k % 2)), 0.8 * al), INK_FINE)


## The laurel crown coming down onto the caster's head and resting there a moment.
func _crown(run: Dictionary, al: float) -> void:
	var me := caster(run)
	if me == null:
		return
	var feet := to_screen(me.pos)
	var a: ActionData = run.action
	var at := int(run.at)
	var fall := ease_out(clampf(float(at + 1) / (a.startup + 4.0), 0.0, 1.0))
	var fade := 1.0 if not ended(run) else clampf(1.0 - float(after_t(run)) / 50.0, 0.0, 1.0)
	var head := feet - Vector2(0, head_top(me) + 4.0 + CROWN_FROM * (1.0 - fall))
	var r := CROWN * size_of(run)
	laurel(head, r * 0.5, PI * 0.05, PI * 0.95, 5, run.colors, al * fade, ArenaView.Y_SCALE)
	laurel(head, r * 0.5, PI * 1.05, PI * 1.95, 5, run.colors, al * fade * 0.8, ArenaView.Y_SCALE)


## The crowd's roses raining round the caster, each falling onto its shadow.
func _roses(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var t := run_tick(run)
	var reach := maxf(float(run.reach), 100.0)
	var st := style()
	for k in count(ROSES):
		var start := int(noise(k, int(run.seed)) * 40.0)
		var u := float(t - start) / ROSE_FALL
		if u < 0.0 or u > 1.4:
			continue
		var foot := ground(feet, Vector2.from_angle(TAU * noise(k, 3)) * reach * (0.4 + 0.8 * noise(k, 4)))
		var lying := u >= 1.0
		var h := 0.0 if lying else 200.0 * (1.0 - u)
		var fade := 1.0 if not lying else clampf(1.0 - (u - 1.0) / 0.4, 0.0, 1.0)
		drop_shadow(foot, h + 4.0, 14.0, al * fade)
		var c := foot - Vector2(0, h + 4.0)
		var spin := u * 6.0 + k
		solid_ball(c, ROSE_R, st.health, al * fade)
		solid_blade(c + Vector2(0, ROSE_R * 0.6), c + Vector2(sin(spin) * ROSE_R, ROSE_R * 2.4), ROSE_R * 0.5, st.stamina, al * fade)
