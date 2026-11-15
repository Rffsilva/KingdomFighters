extends "res://scripts/game/stages/faith_parts.gd"
## The Cleric's and Crusader's dashes, as a Special (Special motif, 2026-11-13): a mark left along the path the
## caster ran. Incense trail: censers of burning incense are left along a looping path, each with a wisp of
## smoke. Lightwing dash: wings open on the caster's back and feathers fall along the path. Burning charge:
## the caster wears a wreath of flame and leaves a trail of fire that dies behind it.
## Perspective: the path's glow and the scorch marks on the floor; censers, feathers and flames stand on
## their foot along the path and sort with the fighters; the wings hang over the caster's back.

const LOOK := &"faith_sp_rush"
const AFTER_TICKS := 50
const FADE_TICKS := 36
const MARKS := 4
const WISP_HEIGHT := 70.0
const CENSER := 34.0
const FEATHERS := 7
const FEATHER_LENGTH := 39.0
const WING_SPAN := 78.0
const TRAIL_FLAMES := 7
const FLAME_HEIGHT := 80.0
const WREATH := 5
const PATH_WIDTH := 30.0
## The path is drawn at least this long behind the caster; the incense smoke puffs along it; the wing streak's width.
const MIN_PATH := 150.0
## The path's far end is this much short of the hit's (the target's body); the shortest it is made.
const BODY_INSET := 20.0
const MIN_REACH := 40.0
## Wings and the censer stay within the hit's half width plus this (px).
const SIDE_MARGIN := 24.0
const SMOKE_PUFFS := 9
const EMBER_POOL := 22.0
const EMBER_R := 7.0
const WISP_LINE_H := 64.0
const WISP_W := 6.0
const WISP_INK_W := 10.0
const FEATHER_FAN := 3
const FAN_STEP := 0.075
const FAN_LEN := 74.0
const SMOKE_R := 13.0
const SMOKE_GREY := 0.85
const SMOKE_LIFT := 26.0
const SMOKE_ALPHA_MIN := 0.25
const SMOKE_ALPHA_GAIN := 0.45
## The censer on its chain: size, where the chain hangs from (over the feet), how far beside the caster it hangs, its swing, its rate, links.
const CHAIN_PIVOT := 64.0
const CHAIN_DROP := 56.0
const CENSER_OUT := 58.0
const CENSER_SWING := 22.0
const SWING_RATE := 0.22
const CHAIN_LINKS := 5
const CHAIN_LINK := 5.0
const STREAK_WIDTH := 46.0
const STREAK_HEIGHT := 40.0

## Per Special: form.
const VARIANTS := {
	&"incense_trail": {"form": &"incense"},
	&"lightwing_dash": {"form": &"wings"},
	&"burning_charge": {"form": &"charge"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"incense")


## 1 while the dash runs, fading over FADE_TICKS once it is over.
func _alive(run: Dictionary) -> float:
	if not ended(run):
		return 1.0
	return clampf(1.0 - float(tick() - int(run.ended)) / FADE_TICKS, 0.0, 1.0)


## Screen point `u` (0..1) of the way along the path from where the dash began to where the caster is.
func _side(run: Dictionary, base: float) -> float:
	return minf(base, maxf(hit_half(run, base) - 20.0, MIN_REACH) + SIDE_MARGIN)


func _along(run: Dictionary, u: float) -> Vector2:
	var a := to_screen(run.origin)
	var b := feet_of(run)
	# A path shorter than MIN_PATH runs on ahead (never behind), but only as far as the blow reaches.
	var need := minf(MIN_PATH, maxf(hit_far(run, MIN_PATH) - BODY_INSET, MIN_REACH))
	if a.distance_to(b) < need:
		var fwd := (b - a).normalized() if a.distance_to(b) > 1.0 else screen_dir(int(run.facing))
		b = a + fwd * need
	var p := a.lerp(b, u)
	if _form(run) == &"incense":
		# A loop of prayer: the path bows out sideways and back.
		var side := (b - a).orthogonal().normalized()
		p += side * sin(u * PI * 2.0) * 22.0
	return p


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var live := _alive(run)
	if live <= 0.0:
		return
	var g := gather(run)
	if since_peak(run) < 0:
		floor_ring(feet_of(run), 24.0 * g, colors, al * g * 0.7, 2.5)
		return
	var pts := PackedVector2Array()
	for n in MARKS * 2 + 1:
		pts.append(_along(run, float(n) / (MARKS * 2)))
	floor_crack(pts, PATH_WIDTH if _form(run) == &"charge" else PATH_WIDTH * 0.35, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.5 * al * live, 1.0)
	for n in MARKS:
		var at := _along(run, (n + 0.5) / MARKS)
		floor_oval(at, 6.0, colors, al * live * 0.8)


func stands_itself() -> bool:
	return true


func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var live := _alive(run)
	if live <= 0.0 or since_peak(run) < 0:
		return
	var a := al * live
	var seed := int(run.seed)
	match form:
		&"incense":
			# Glowing embers on the floor along the path, and a thin wisp of smoke curling up from each.
			for n in SMOKE_PUFFS:
				var u := (n + 0.5) / SMOKE_PUFFS
				var at := _along(run, u)
				var age := 1.0 - u
				var curl := Vector2(sin(tick() * 0.08 + n * 1.3) * 5.0, 0.0)
				var lift := Vector2(0, -SMOKE_LIFT * (1.0 - u) - 6.0) + curl
				var puff := Color(Color(colors[1]).lerp(Color(0.66, 0.64, 0.62), SMOKE_GREY), 1.0)
				var rad := SMOKE_R * (0.55 + 0.9 * (1.0 - u))
				stand(at, func():
					# The thick shaded puff of smoke first, then the ember and its wisp over it.
					solid_ball(at + lift, rad, puff, a * (SMOKE_ALPHA_MIN + SMOKE_ALPHA_GAIN * u))
					light_pool(at, EMBER_POOL, colors[0], a * (1.0 - age * 0.5))
					v._facet(at, EMBER_R, Color(colors[0].lightened(0.2), 0.95 * a))
					v._facet(at - Vector2(0, 1), EMBER_R * 0.5, Color(colors[1], a))
					_wisp_line(at, WISP_LINE_H * (0.6 + 0.6 * age), n, colors, a * (SMOKE_ALPHA_MIN + 0.6 * u)))
			# The censer on its chain swings beside the caster, a puff of smoke rising from its lid.
			if not ended(run):
				var feet := feet_of(run)
				var side := Vector2(-1.0 if screen_dir(int(run.facing)).x >= 0.0 else 1.0, 0.0)
				var pivot := feet - Vector2(0, CHAIN_PIVOT)
				var swing := sin(float(tick() - int(run.start)) * SWING_RATE)
				var swinger := pivot + side * (minf(CENSER_OUT, _side(run, CENSER_OUT) - CENSER_SWING) + swing * CENSER_SWING) + Vector2(0, CHAIN_DROP - absf(swing) * 6.0)
				stand(feet + side * minf(CENSER_OUT, _side(run, CENSER_OUT) - CENSER_SWING), func():
					chain(pivot + side * 6.0, swinger - Vector2(0, CENSER * 0.5), colors, a, CHAIN_LINKS, CHAIN_LINK)
					solid_lathe(swinger, [Vector2(CENSER * 0.3, 0.0), Vector2(CENSER * 0.6, CENSER * 0.4), Vector2(CENSER * 0.75, CENSER * 0.95)],
						Color(colors[0], 1.0), a, Vector2.ZERO, 0.0, true, false)
					solid_ball(swinger - Vector2(0, CENSER * 0.9), CENSER * 0.28, Color(colors[1], 1.0), a)
					solid_ball(swinger - Vector2(0, CENSER * 1.4), SMOKE_R * 0.6, Color(Color(colors[1]).lerp(Color(0.66, 0.64, 0.62), SMOKE_GREY), 1.0), a * 0.6))
		&"wings":
			var tail := _along(run, 0.0) - Vector2(0, STREAK_HEIGHT)
			var head := feet_of(run) - Vector2(0, STREAK_HEIGHT)
			var foot0 := feet_of(run)
			stand(foot0, func():
				solid_blade(head, tail, STREAK_WIDTH, Color(colors[0], 0.85), a * 0.8)
				solid_blade(head, tail, STREAK_WIDTH * 0.35, Color(colors[1], 1.0), a * 0.9))
			for n in FEATHERS:
				var u := (n + 0.5) / FEATHERS
				var at := _along(run, u)
				var fall := fmod(float(tick() - int(run.start)) * 0.02 + noise(n, seed), 1.0)
				var p := at - Vector2(0, 30.0 * (1.0 - fall))
				stand(at, func():
					drop_shadow(at, 30.0 * (1.0 - fall) + 4.0, 12.0, a)
					feather(p, FEATHER_LENGTH, -PI * 0.5 + (noise(n, seed + 3) - 0.5) * 2.0, colors, a * (0.5 + 0.5 * fall)))
		&"charge":
			for n in TRAIL_FLAMES:
				var u := (n + 0.5) / TRAIL_FLAMES
				var at := _along(run, u)
				var heat := clampf(u + 0.2, 0.0, 1.0) * (1.0 if not ended(run) else 0.8)
				stand(at, func():
					tongue(at, FLAME_HEIGHT * heat, 20.0, colors, a, n))


## A thin curling wisp of pale smoke rising `h` from `base`: a line that sways with the tick, a bright core.
func _wisp_line(base: Vector2, h: float, seed: int, colors: Array, al: float) -> void:
	var pts := PackedVector2Array()
	for n in 8:
		var t := n / 7.0
		pts.append(base - Vector2(0, h * t) + Vector2(sin(tick() * 0.07 + seed * 1.3 + t * 5.0) * 7.0 * t, 0.0))
	var smoke := Color(colors[1]).lerp(Color(0.84, 0.82, 0.8), SMOKE_GREY)
	v.draw_polyline(pts, Color(style().ink, 0.35 * al), WISP_INK_W)
	v.draw_polyline(pts, Color(smoke, 0.95 * al), WISP_W)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var live := _alive(run)
	if live <= 0.0 or since_peak(run) < 0 or ended(run):
		return
	var c := feet_of(run)
	var a := al * live
	var open := ease_out(float(since_peak(run) + 1) / 5.0)
	match form:
		&"wings":
			for side in [-1.0, 1.0]:
				wing(c - Vector2(0, 52.0), side, _side(run, WING_SPAN), open, 0.15 * sin(tick() * 0.5), colors, a, 6, screen_dir(int(run.facing)))
			# Wing feathers streak out BEHIND the caster along the path, fanned in pairs, body left clear.
			for k in FEATHER_FAN:
				var u := 1.0 - FAN_STEP * (k + 1) * open
				var root := _along(run, clampf(u, 0.0, 1.0)) - Vector2(0, STREAK_HEIGHT)
				var back := (_along(run, 0.0) - c).normalized()
				var len := FAN_LEN * (1.0 - 0.12 * k) * open
				for side in [-1.0, 1.0]:
					var tip := root + back.rotated(side * (0.35 + 0.1 * k)) * len
					solid_blade(root, tip, 22.0, Color(colors[0], 1.0).lerp(Color(colors[1], 1.0), 0.15 * k), a)
		&"charge":
			for n in WREATH:
				var ang := tick() * 0.3 + TAU * n / WREATH
				var p := c + Vector2(cos(ang) * 22.0, sin(ang) * 7.0 - 34.0)
				tongue(p + Vector2(0, 10.0), 26.0, 14.0, colors, a * (0.5 if sin(ang) < 0.0 else 1.0), n)
