extends "res://scripts/game/stages/might_parts.gd"
## The fire Supers: Meteor Flail and Hellfire Slam. Variants (VARIANTS in group_might.gd):
## - `flail`: a spiked ball whirls round the caster on its chain with a ring of fire trailing it (over its
##   shadow, back half behind the caster); then it is hurled up and falls from the sky as a meteor, its shadow
##   growing, onto the leap's landing; a scorched crater stays.
## - `hellfire`: the leap leaves an arc of fire; the landing is a burning crater; the Wave is a wall of flame
##   tongues rolling ahead with the shot; scorch marks stay along its way.

const LOOK := &"might_meteor"
const AFTER_TICKS := 140
## The flail: ball size, orbit radius (share of the reach), its height, turns a tick, fire trail length.
const BALL := 34.0
const ORBIT := 0.75
const ORBIT_LIFT := 34.0
const ORBIT_SPIN := 0.5
const TRAIL := 1.8
## The meteor: size, how high it falls from.
const METEOR := 84.0
const METEOR_FROM := 320.0
## Hellfire: flames in the landing ring, the wall's flames and width (flat px).
const RING_FLAMES := 10
const WALL_FLAMES := 7
const WALL_W := 170.0
## The wall stays translucent and its upper tongues short, so it never hides the health bars.
const WALL_ALPHA := 0.45
const WALL_UPPER := 14.0
## Scorch marks along the wave's way.
const SCORCH_EVERY := 40.0
## The scorch hollow's radius and depth (px).
const SCORCH_R := 60.0
const SCORCH_DEPTH := 5.0
## How far the flail's chain sags (px).
const CHAIN_SAG := 12.0


func after_ticks() -> int:
	return AFTER_TICKS


func _fire() -> Array:
	return style().type_colors(&"fire")


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"flail":
		_orbit(run, feet, al, true)
		_meteor_floor(run, feet, al)
	else:
		_hellfire_floor(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"flail":
		_orbit(run, feet, al, false)
	else:
		_ring_flames(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v == &"flail":
		_meteor(run, al)
	else:
		_wall(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var st := style()
	floor_pit(feet, SCORCH_R, SCORCH_R * ArenaView.Y_SCALE, SCORCH_DEPTH, st.ink, al * 0.8)
	if run.v == &"hellfire":
		var s := shot(run)
		if s.seen:
			var from: Vector2 = s.from
			var to: Vector2 = s.pos
			var n := int(from.distance_to(to) / SCORCH_EVERY)
			for k in n:
				var c := from.lerp(to, (k + 0.5) / maxf(n, 1))
				var sr := 20.0 + 8.0 * noise(k, 3)
				floor_pit(c, sr, sr * ArenaView.Y_SCALE, SCORCH_DEPTH * 0.6, st.ink, al * 0.8)


# --- Meteor Flail ---

func _orbit(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 0:
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var reach := maxf(float(run.reach), 80.0) * ORBIT
	var turn := float(at) * ORBIT_SPIN
	var fire := _fire()
	if back:
		reach_ring(feet, run, al * 0.7)
	# The fire trail: an arc behind the ball at its height, split by depth.
	var pts := PackedVector2Array()
	for n in 13:
		var ang := turn - TRAIL * n / 12.0
		var p := ground(feet, Vector2.from_angle(ang) * reach) - Vector2(0, ORBIT_LIFT)
		if (sin(ang) >= 0.0) != back:
			pts.append(p)
		elif pts.size() > 1:
			band_polyline(pts, Color(fire[0], al * (1.0 - n / 13.0)), 12.0, 4.0, 0.5)
			pts = PackedVector2Array()
		else:
			pts = PackedVector2Array()
	if pts.size() > 1:
		band_polyline(pts, Color(fire[0], 0.7 * al), 12.0, 4.0, 0.5)
	if (sin(turn) >= 0.0) == back:
		return
	var foot := ground(feet, Vector2.from_angle(turn) * reach)
	var ball := foot - Vector2(0, ORBIT_LIFT)
	drop_shadow(foot, ORBIT_LIFT, BALL * 1.6, al)
	chain_line(feet - Vector2(0, ArenaView.RIG.shoulder_height), ball, 7, [style().stone_light, style().stone_light], al, CHAIN_SAG)
	flame(ball - Vector2(0, BALL * 0.4), BALL * 1.2, fire, al, at)
	_spiked(ball, BALL * size_of(run), al)


func _spiked(c: Vector2, r: float, al: float) -> void:
	spiked_ball(c, r, 8, style().stone_light.lerp(_fire()[0], 0.35), al)


func _meteor_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	if part(run) != 1:
		return
	var fire := _fire()
	var reach := maxf(float(run.reach), 80.0)
	if int(run.at) < run.action.startup:
		var u := startup_share(run)
		ring(feet, reach * (1.3 - 0.3 * u), fire, al * u, 4.0)
		return
	var hit := clampf(float(since_active(run)) / 16.0, 0.0, 1.0)
	wash(feet, reach * 1.2, Color(fire[0], 0.3 * al * (1.0 - hit)))
	ring(feet, reach * (0.5 + 0.8 * ease_out(hit)), fire, al * (1.0 - hit), 8.0)
	dust(feet, reach, hit, al, int(run.seed), 10)
	for k in 6:
		var d := Vector2.from_angle(TAU * (k + noise(k, 3)) / 6.0)
		crack(feet, d * 20.0, d, reach, 5.0, fire, al, k + int(run.seed), ease_out(hit * 2.0), false)


## The meteor falling onto the landing through the leap, its shadow growing beneath.
func _meteor(run: Dictionary, al: float) -> void:
	if part(run) != 1 or ended(run):
		return
	var a: ActionData = run.action
	var at := int(run.at)
	if at >= a.startup + 2:
		return
	var origin := to_screen(run.origin)
	var land := ground(origin, flat_dir(run) * float(a.move_distance))
	var u := ease_in(clampf(float(at + 1) / a.startup, 0.0, 1.0))
	var h := METEOR_FROM * (1.0 - u)
	var fire := _fire()
	var sz := size_of(run)
	var c := land - Vector2(-60.0 * (1.0 - u), h + METEOR * 0.5)
	drop_shadow(land, h + METEOR * 0.5, METEOR * 1.4, al * (0.3 + 0.7 * u))
	var back := Vector2(-0.35, -1.0).normalized()
	v.draw_colored_polygon(PackedVector2Array([c + back.orthogonal() * METEOR * 0.7 * sz, c + back * 150.0,
		c - back.orthogonal() * METEOR * 0.7 * sz]), Color(fire[0], 0.6 * al))
	_spiked(c, METEOR * 0.6 * sz, al)
	flame(c, 30.0, fire, al, at)


# --- Hellfire Slam ---

func _hellfire_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var fire := _fire()
	var a: ActionData = run.action
	var reach := maxf(float(run.reach), 80.0)
	if part(run) == 0:
		var origin := to_screen(run.origin)
		if int(run.at) >= a.move_start and origin.distance_to(feet) > 6.0:
			var n := 8
			for k in n:
				var u := (k + 0.5) / n
				var p := origin.lerp(feet, u) - Vector2(0, 70.0 * 4.0 * u * (1.0 - u))
				facet(p, 6.0, Color(fire[0], al))
		if int(run.at) >= a.startup:
			var hit := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
			wash(feet, reach, Color(fire[0], 0.3 * al))
			ring(feet, reach * (0.4 + 0.6 * ease_out(hit)), fire, al, 6.0)
		else:
			ring(ground(origin, flat_dir(run) * float(a.move_distance)), reach * 0.7, fire, al * startup_share(run), 3.0)
	else:
		wash(feet, reach, Color(fire[0], 0.2 * al))
		ring(feet, reach * 0.8, fire, al * 0.6, 4.0)


## Flames round the burning crater: back ones are not split (they are short), drawn over the caster's feet.
func _ring_flames(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if part(run) == 0 and int(run.at) < a.startup:
		return
	var reach := maxf(float(run.reach), 80.0)
	for k in count(RING_FLAMES):
		var ang := TAU * k / RING_FLAMES
		if sin(ang) < 0.0:
			continue
		var foot := ground(feet, Vector2.from_angle(ang) * reach * 0.8)
		flame(foot, 26.0, _fire(), al, k + tick() / 3)


## The wall of flame rolling ahead with the shot.
func _wall(run: Dictionary, al: float) -> void:
	var s := shot(run)
	if not s.seen:
		return
	var fade := 1.0 if s.alive else clampf(1.0 - float(tick() - int(run.get("shot_end", tick()))) / 10.0, 0.0, 1.0)
	if fade <= 0.0:
		return
	var head: Vector2 = s.pos
	var side := flat_dir(run).orthogonal()
	var fire := _fire()
	var wall_w := minf(WALL_W, hit_half(run, WALL_W) * 1.6)
	shadow(head, wall_w * 0.4, al * fade * 0.6)
	for k in WALL_FLAMES:
		var o := (float(k) / (WALL_FLAMES - 1) - 0.5) * wall_w
		var foot := ground(head, side * o)
		flame(foot, 26.0 * (1.0 - 0.4 * absf(o) / wall_w), fire, al * fade * WALL_ALPHA, k + tick() / 2)
		flame(foot - Vector2(0, WALL_UPPER), 16.0, fire, al * fade * WALL_ALPHA * 0.6, k + 5 + tick() / 2)
