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
const OBJECT := 60.0
const SHADOW := 34.0
const CRACKS := {&"slam": 4, &"leap": 2, &"titan": 5, &"faith": 2, &"crush": 3, &"fist": 4, &"knee": 3, &"shatter": 2, &"axe": 3, &"oak": 3}
const CRACK_LEN := 0.8
const SPIRES := 5
const SPIRE_H := 52.0
const STONES := 3
const MAUL_BLOWS := 3
const MAUL_GAP := 5
const AHEAD := {&"leap": 150.0, &"titan": 190.0, &"faith": 170.0, &"roots": 170.0}
const DEFAULT_AHEAD := 90.0


func after_ticks() -> int:
	return AFTER_TICKS


func _spot(run: Dictionary) -> Vector2:
	return sp_spot(run, float(AHEAD.get(run.v, DEFAULT_AHEAD)) * sp_size(run))


func draw_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := _spot(run)
	var r := sp_radius(run, 0.8)
	var land := clampf(float(act_age(run)) / 1.0, 0.0, 1.0) if act_age(run) >= 0 else 0.0
	var a: ActionData = run.action
	var wind := startup_share(run) if act_age(run) < 0 else 1.0
	if act_age(run) < 0:
		floor_arc(spot, r * 0.5 * wind, 0.0, TAU, Color(colors[0], 0.8 * al * wind), 2.5)
	if land <= 0.0:
		return
	var u := burst_u(run)
	var fade := burst_fade(run) * al
	var e := ease_out(u)
	floor_arc(spot, r * (0.25 + 0.75 * e), 0.0, TAU, Color(colors[1], fade), 6.0)
	if run.v in [&"leap", &"titan", &"faith"]:
		floor_arc(spot, r * (0.15 + 0.5 * e), 0.0, TAU, Color(colors[0], fade), 3.0)
	wash(spot, r * 0.8, Color(colors[0], 0.32 * fade))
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
			for k in count(SPIRES):
				var ang := TAU * k / SPIRES + 0.3
				var base := ground(spot, Vector2.from_angle(ang) * r * 0.6 * e)
				spire(base, SPIRE_H * e * sp_size(run) + 8.0, 12.0, fade, colors[0], 0.0)
		&"faith":
			for k in 2:
				var d := Vector2.from_angle(k * PI * 0.5)
				band_line(ground(spot, -d * r * e), ground(spot, d * r * e), Color(colors[1], 0.8 * fade), 4.0, 3.0, 0.5)
		&"shove":
			chevrons(spot, r * (0.4 + 0.5 * e), 3, fade, colors, atan2(flat_dir(run).y, flat_dir(run).x) + PI, false, 12.0)
		&"maul":
			for k in MAUL_BLOWS:
				var t := act_age(run) - k * MAUL_GAP
				if t >= 0 and t < SP_LIFE:
					var o := Vector2(cos(k * 2.1), sin(k * 2.1)) * r * 0.4
					floor_arc(spot + Vector2(o.x, o.y * ArenaView.Y_SCALE), r * 0.4 * ease_out(float(t) / SP_LIFE), 0.0, TAU, Color(colors[1], fade), 3.0)
	if run.v in [&"titan", &"leap", &"shove", &"crush"]:
		dust(spot, r, u, al, int(run.seed), 6)
	if run.v == &"titan":
		for k in count(STONES):
			rock(spot + Vector2((noise(k, int(run.seed)) - 0.5) * r, -sin(PI * u) * 50.0 * (0.5 + noise(k, 9)) + 4.0), 10.0, k, fade, colors[0])


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var spot := _spot(run)
	var age := act_age(run)
	var fall := ease_in(startup_share(run)) if age < 0 else 1.0
	var show := age < SP_LIFE
	var s := OBJECT * sp_size(run) * 1.3
	if age < 0:
		shadow(spot, SHADOW * (0.4 + 0.6 * fall) * sp_size(run) * (1.6 if run.v == &"titan" else 1.0), al * 0.9)
	if not show or run.v in [&"slam", &"split", &"roots", &"shove", &"shatter", &"maul", &"leap", &"titan"]:
		return
	var c := spot - Vector2(0, FALL * (1.0 - fall) * sp_size(run) + 8.0)
	var a_al := al if age < 0 else al * (1.0 - clampf(float(age) / 8.0, 0.0, 1.0))
	match run.v:
		&"faith", &"crush":
			spiked_ball(c, s * 0.28, 8, style().stone_light.lerp(colors[0], 0.3), a_al)
			band_line(c, c - Vector2(0, 90), Color(style().wood_light, a_al), 5.0, 3.0, 0.8)
		&"fist":
			fist_front(c - Vector2(0, 6), s * 0.9, style().stone_light.lerp(colors[0], 0.35), a_al)
		&"axe":
			axe(c, Vector2(0.15, -1.0), s * 1.2, colors, a_al)
		&"oak":
			band_line(c + Vector2(-26, -50), c + Vector2(8, 4), Color(style().wood_light, a_al), 13.0, 4.0, 0.8)
		&"knee":
			skull(c, s * 0.5, a_al, false)
		&"chain":
			chain_line(to_screen(run.pos) - Vector2(0, 40), c, 5, colors, a_al)
			spiked_ball(c, s * 0.16, 6, style().stone_light.lerp(colors[0], 0.3), a_al)
