extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's blows that land on a spot ahead (Ground Slam, Leap Slam, Titan Drop, Hammer of Faith, Heartwood
## Slam, Morning Star Crush, Colossus Fist, Colossus Overhead, Executioner Drop, Mountain Shove, Oak Bash, Skull
## Cracker, Chain Snap, Mauling Frenzy, Shatter the Wicked). A shadow grows on the floor and the named thing falls
## down the screen onto it; on landing an ellipse ring spreads, cracks run out and dust lifts. A smaller cousin
## of the Supers' craters, gone in under a second. Variants (`v`): `slam` four cracks; `leap` a grown shadow and
## two rings; `titan` a huge shadow, two rings and stones; `faith` a spiked ball and a cross of light; `roots`
## spires in the nature colour; `crush` a spiked ball; `fist` a fist falling; `split` one long crack through the
## spot; `axe` an axe falling; `shove` chevrons thrown ahead; `oak` a club swung down; `knee` a skull and short
## cracks; `chain` a chain snapping out to a ball; `maul` three staggered blows; `shatter` two crossed cracks.

const LOOK := &"might_sp_crater"
const AFTER_TICKS := 30
const FALL := 150.0
## The most the object falls (px), so it never leaves the top of the screen on a big rung.
const FALL_MAX := 130.0
## The most the guessed landing spot lies ahead of the caster while no target is locked (px), so a big rung's object stays in the picture.
const SPOT_MAX := 170.0
const FALL_START := 0.35
## The holy hammer and the heartwood club (px long) and the glow round them.
const HEAVY_LEN := 120.0
const HEAVY_GLOW := 90.0
## The glow and the falling shadow are at most these shares of the hit's radius.
const GLOW_FIT := 0.5
const SHADOW_FIT := 0.8
const OBJECT := 60.0
const SHADOW := 34.0
const CRACKS := {&"slam": 4, &"leap": 2, &"titan": 5, &"faith": 4, &"crush": 3, &"fist": 4, &"knee": 3, &"shatter": 2, &"axe": 3, &"oak": 3}
const CRACK_LEN := 0.8
const SPIRES := 5
const ROOT_CRACKS := 5
const SPIRE_H := 52.0
const STONES := 3
const MAUL_BLOWS := 3
const MAUL_CLAWS := 3
const MAUL_GAP := 5
const AHEAD := {&"leap": 150.0, &"titan": 190.0, &"faith": 170.0, &"roots": 170.0}
const DEFAULT_AHEAD := 90.0
## The shoved wall's turn, so a top and a side show.
const SHOVE_ANGLE := 0.5
## The falling object is at most this many times the hit's half width; a spot on a box hit is held this far (px) inside its far end.
const OBJECT_PER_HALF := 3.0
const SPOT_INSET := 30.0


func after_ticks() -> int:
	return AFTER_TICKS


func _spot(run: Dictionary) -> Vector2:
	return hit_inset(run, sp_spot(run, minf(float(AHEAD.get(run.v, DEFAULT_AHEAD)) * sp_size(run), SPOT_MAX)), SPOT_INSET)


## Where the object comes down: the hit's centre, or a little ahead inside an area round the caster (so it
## does not fall on the caster's head while the ring stays round the caster).
func _drop(run: Dictionary) -> Vector2:
	if hit_round_caster(run):
		return ground(_spot(run), flat_dir(run) * hit_radius(run) * HitShape.AREA_SPOT_SHARE)
	return _spot(run)


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := _spot(run)
	var r := sp_radius(run, 0.8)
	var land := clampf(float(act_age(run)) / 1.0, 0.0, 1.0) if act_age(run) >= 0 else 0.0
	var a: ActionData = run.action
	var wind := startup_share(run) if act_age(run) < 0 else 1.0
	if act_age(run) < 0:
		solid_ring(spot, r * 0.5 * wind, 2.5, colors[0], 0.8 * al * wind)
	if land <= 0.0:
		return
	var u := burst_u(run)
	var fade := burst_fade(run) * al
	var e := ease_out(u)
	solid_ring(spot, r * (0.25 + 0.75 * e), 6.0, colors[1], fade)
	if run.v in [&"leap", &"titan", &"faith"]:
		solid_ring(spot, r * (0.15 + 0.5 * e), 3.0, colors[0], fade)
	sp_impact(spot, r, u, fade, colors)
	var n := int(CRACKS.get(run.v, 0))
	for k in count(n):
		var ang := TAU * k / maxi(n, 1) + noise(int(run.seed), k) * 0.6
		crack(spot, Vector2.ZERO, Vector2.from_angle(ang), r * CRACK_LEN, 9.0 * sp_size(run) + 3.0, colors, fade, int(run.seed) + k, e, false)
	match run.v:
		&"split":
			crack(spot, -flat_dir(run) * r * 0.9, flat_dir(run), r * 1.9, 9.0, colors, fade, int(run.seed), e, true)
		&"shatter":
			crack(spot, -flat_dir(run) * r * 0.6, flat_dir(run).rotated(0.7), r * 1.2, 7.0, colors, fade, int(run.seed) + 5, e, false)
		&"roots":
			for k in count(ROOT_CRACKS):
				crack(spot, Vector2.ZERO, Vector2.from_angle(TAU * k / ROOT_CRACKS + 0.4), r * 0.9, 10.0, colors, fade, int(run.seed) + k, e, true)
			for k in count(SPIRES):
				var ang := TAU * k / SPIRES + 0.3
				var base := ground(spot, Vector2.from_angle(ang) * r * 0.6 * e)
				spire(base, SPIRE_H * e * sp_size(run) + 8.0, 12.0, fade, colors[0], 0.0)
		&"faith":
			for k in 2:
				var d := Vector2.from_angle(k * PI * 0.5)
				floor_crack(PackedVector2Array([ground(spot, -d * r * e), ground(spot, d * r * e)]), 5.0, 3.0, colors[1], fade, 0.8)
		&"shove":
			chevrons(spot, r * (0.4 + 0.5 * e), 3, fade, colors, atan2(flat_dir(run).y, flat_dir(run).x) + PI, false, 12.0)
		&"maul":
			for k in MAUL_BLOWS:
				var t := act_age(run) - k * MAUL_GAP
				if t >= 0 and t < SP_LIFE:
					var o := Vector2(cos(k * 2.1), sin(k * 2.1)) * r * 0.4
					solid_ring(spot + Vector2(o.x, o.y * ArenaView.Y_SCALE), r * 0.4 * ease_out(float(t) / SP_LIFE), 3.0, colors[1], fade)
	if run.v in [&"titan", &"leap", &"shove", &"crush"]:
		dust(spot, r, u, al, int(run.seed), 6)
	if run.v == &"titan":
		for k in count(STONES):
			rock(spot + Vector2((noise(k, int(run.seed)) - 0.5) * r, -sin(PI * u) * 50.0 * (0.5 + noise(k, 9)) + 4.0), 10.0, k, fade, colors[0])


## The heavy hammer's glow, at most half the hit's radius.
func _glow(run: Dictionary) -> float:
	return minf(HEAVY_GLOW, sp_radius(run, GLOW_FIT))


func _fall_h(run: Dictionary) -> float:
	return minf(FALL * sp_size(run), FALL_MAX)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := _drop(run)
	var age := act_age(run)
	# The object is in the picture from the first frame (it starts FALL_START of the way down) and falls from there.
	var fall := lerpf(FALL_START, 1.0, ease_in(startup_share(run))) if age < 0 else 1.0
	var show := age < SP_LIFE
	var s := minf(OBJECT * sp_size(run) * 1.3, hit_half(run, OBJECT) * OBJECT_PER_HALF)
	if age < 0:
		drop_shadow(spot, _fall_h(run) * (1.0 - fall) + 8.0, minf(SHADOW * (0.4 + 0.6 * fall) * sp_size(run) * (1.6 if run.v == &"titan" else 1.0) * 1.8, sp_radius(run, SHADOW_FIT)), al * 0.9)
	if not show:
		return
	var c := spot - Vector2(0, _fall_h(run) * (1.0 - fall) + 8.0)
	var a_al := al if age < 0 else al * (1.0 - clampf(float(age) / (24.0 if run.v == &"shove" else 14.0), 0.0, 1.0))
	a_al = clampf(a_al * 1.8, 0.0, 1.0)
	var down := Vector2(0.12, 1.0)
	var st := style()
	match run.v:
		&"slam", &"split", &"shatter":
			hammer(c - down * s * 0.7, down, s * 0.7, st.stone_light.lerp(colors[0], 0.35), a_al)
		&"roots":
			wash(c, _glow(run), Color(colors[1], 0.3 * a_al))
			hammer(c - down * HEAVY_LEN, down, HEAVY_LEN, st.wood_light.lerp(colors[0], 0.3), a_al)
			solid_ball(c - down * HEAVY_LEN * 0.55, 14.0, lit_tone(colors[0]), a_al)
		&"titan", &"leap":
			fist_front(c - Vector2(0, 10), s * (0.95 if run.v == &"titan" else 0.75), st.stone_light.lerp(colors[0], 0.4).lerp(st.bone, 0.2), a_al)
		&"shove":
			var slab_c := spot - flat_dir(run) * 20.0 * (1.0 - ease_out(clampf(float(age + 10) / 10.0, 0.0, 1.0)))
			cast(slab_c, s * 0.5, s * 0.9, a_al)
			solid_box(slab_c, s * 0.75, s * 0.3, s * 0.6, lit_tone(st.stone_light.lerp(colors[0], 0.2)), a_al, SHOVE_ANGLE)
		&"maul":
			# Three claw rakes in turn, each three thick curved cuts in the side plane, red sparks at their ends.
			var side := Vector2(1.0 if ahead(run).x >= 0.0 else -1.0, ahead(run).y * 0.35)
			for k in MAUL_BLOWS:
				var t := age - k * MAUL_GAP
				if t >= 0 and t < SP_LIFE:
					var tilt := -0.9 + 0.9 * k
					var rake := a_al * (1.0 - clampf(float(t) / SP_LIFE, 0.0, 1.0))
					for q in MAUL_CLAWS:
						var o := Vector2((q - 1) * s * 0.3, (q - 1) * 4.0)
						var pts := lune(Vector2.ZERO, s * 0.7 * ease_out(clampf(float(t) / 4.0, 0.0, 1.0)), Vector2.from_angle(tilt + PI * 0.5), 0.2)
						var shown := PackedVector2Array()
						for pp in pts:
							shown.append(spot - Vector2(0, s * 0.55) + o + side * pp.x + Vector2(0, pp.y))
						thick(shown, side_vec(s * 0.08), lit_tone(colors[k % 2]), minf(1.0, rake * 1.6), 3.5)
					cast(spot, s * 0.5, s * 0.5, rake * 0.8)
		&"faith":
			wash(c, _glow(run) * 1.3, Color(colors[1], 0.4 * a_al))
			hammer(c - down * HEAVY_LEN, down, HEAVY_LEN, lit_tone(st.bone.lerp(colors[1], 0.35)), a_al)
			wash(c, _glow(run) * 0.6, Color(lit_tone(colors[1]), 0.45 * a_al))
		&"crush":
			spiked_ball(c, s * 0.28, 8, style().stone_light.lerp(colors[0], 0.3), a_al)
			bar(c, c - Vector2(0, 90), 6.0, style().wood_light, a_al)
		&"fist":
			fist_front(c - Vector2(0, 6), s * 0.9, style().stone_light.lerp(colors[0], 0.4).lerp(style().bone, 0.2), a_al)
		&"axe":
			chop_axe(c - down * s * 0.65, down, s * 0.65, colors, a_al)
		&"oak":
			hammer(c - down * s * 0.7, down, s * 0.7, st.wood_light.lerp(colors[0], 0.2), a_al)
		&"knee":
			skull(c, s * 0.7, a_al, false, spot)
			cast(spot, s * 0.3, s * 0.4, a_al)
		&"chain":
			chain_line(to_screen(run.pos) - Vector2(0, 40), c, 5, colors, a_al, 10.0)
			spiked_ball(c, s * 0.16, 6, style().stone_light.lerp(colors[0], 0.3), a_al)
