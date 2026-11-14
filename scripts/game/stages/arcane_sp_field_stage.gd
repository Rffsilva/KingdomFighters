extends ArcaneStage
## The arcane fields at the target (Black Hole, Gravity Well, Mist Veil, Thunder Dome, Meteor Shower), for as
## long as the Skill's zone lives. Black Hole: a dark disc on the floor with arms spiralling in and a black
## sphere hanging over it (a light pool under it). Gravity Well: rings on the floor that keep closing in with
## chevrons pointing at the centre. Mist Veil: low puffs of cold fog drifting round the spot. Thunder Dome:
## pylons stand round the rim (sorted against the fighters) with bolts between them and one to the sky.
## Meteor Shower: small meteors fall onto the spot one after another, each with a shadow that grows as it
## nears and a ring where it lands. A reticle closes in on the spot in the startup.
## Variant keys: kind (hole, well, mist, dome, rain), pieces.

const LOOK := &"arcane_sp_field"
const AFTER_TICKS := 300
const RADIUS_DEFAULT := 70.0
const FADE_SHARE := 0.08
const ARMS := 4
const RINGS := 3
const SPHERE := 26.0
const SPHERE_LIFT := 70.0
const PUFFS := 12
const PUFF_R := 26.0
const PYLONS := 6
const PYLON_H := 68.0
const METEORS := 5
const METEOR_CYCLE := 40
const METEOR_FALL := 22
const METEOR_HEIGHT := 190.0
const METEOR_SIZE := 46.0
## A meteor's glow (x its size) and the tail's length (px).
const METEOR_GLOW := 2.0
const METEOR_TAIL := Vector2(40, 170)
const PIT_DEPTH := 10.0
const CRATER_R := 26.0
const FOG_ALPHA := 0.08
## The well: its sunken whirlpool's share of the field, the debris pulled in.
const WELL_PIT := 0.7
const DEBRIS := 8
const DRAW_CAP_SP := 90
## How much bigger (or smaller) each field is drawn than its zone, by kind (view only).
const FIELD_SCALE := {&"hole": 1.0, &"well": 1.7, &"mist": 0.75, &"dome": 1.45, &"rain": 1.0}
## The well's dark core (share of its field), the glow over it, and its pull streaks.
const WELL_CORE := 0.45
const WELL_GLOW := 0.3
## A mist puff's flat disc alphas (the banks must stay thin over the fighters).
const FOG_DISC := 0.3
const FOG_CAP := 0.22
## The dome's glass shell: loops stacked up the pylons (count), how thick, how clear.
const SHELL_LOOPS := 3
const SHELL_ALPHA := 0.55
const SHELL_WIDTH := 4.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"hole"))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)


## [alive, strength 0..1 (the fade at the zone's start and end), screen spot, radius] of the zone.
func _zone(run: Dictionary) -> Array:
	var live_p := live(run)
	var r := zone_radius(run, RADIUS_DEFAULT) * float(FIELD_SCALE.get(_kind(run), 1.0))
	if live_p.is_empty():
		return [false, 0.0, zone_screen(run), r]
	var p: ProjectileState = live_p[0]
	var age := float(p.action.projectile.lifetime - p.ticks_left)
	var s := clampf(age / 8.0, 0.0, 1.0) * clampf(life_left(p) / FADE_SHARE, 0.0, 1.0)
	return [true, s, to_screen(p.pos), r]


func draw_floor(run: Dictionary, al: float) -> void:
	var z := _zone(run)
	var spot: Vector2 = z[2]
	var r: float = z[3]
	if not z[0]:
		if not ended(run):
			var u := startup_share(run)
			floor_arc(spot, r * (1.5 - 0.5 * u), 0.0, TAU, Color(run.colors[0], 0.6 * al * u), 2.0, 2.0)
		return
	var s: float = z[1]
	var a := al * s
	var t := tick() - int(run.start)
	var colors: Array = run.colors
	match _kind(run):
		&"hole":
			floor_pit(spot, r * s, r * s * ArenaView.Y_SCALE, PIT_DEPTH * s, style().ink.lerp(colors[0], 0.3), a)
			solid_ring(spot, r * s, 4.0, Color(colors[0], 1.0), a)
			for k in ARMS:
				var pts := PackedVector2Array()
				for n in 10:
					var u2 := float(n) / 9.0
					pts.append(ground(spot, Vector2.from_angle(TAU * k / ARMS - t * 0.06 + u2 * 2.2) * r * s * (1.0 - 0.85 * u2)))
				band_polyline(pts, Color(colors[1], 0.9 * a), 3.0, 2.0, 0.5)
		&"well":
			floor_pit(spot, r * s * WELL_PIT, r * s * WELL_PIT * ArenaView.Y_SCALE, PIT_DEPTH * 1.5 * s, style().void_color.lerp(colors[0], 0.3), a)
			floor_pit(spot, r * s * WELL_CORE, r * s * WELL_CORE * ArenaView.Y_SCALE, PIT_DEPTH * 2.0 * s, style().void_color, a)
			wash(spot, r * s, Color(colors[0], WELL_GLOW * a))
			solid_ring(spot, r * s, 5.0, Color(colors[0], 1.0), a)
			for k in RINGS:
				var u3 := fmod(float(t) / 50.0 + float(k) / RINGS, 1.0)
				floor_wave(spot, r * s * (1.0 - u3), 8.0, 6.0, Color(colors[0], 1.0), a * (1.0 - u3 * 0.5))
			for k in count(6):
				var d := Vector2.from_angle(TAU * k / 6.0 + 0.3)
				var rr := r * s * 0.9
				var tip := ground(spot, d * rr * 0.55)
				band_line(ground(spot, d.rotated(0.16) * rr), tip, Color(colors[1], a), 3.0, 2.0, 0.5)
				band_line(ground(spot, d.rotated(-0.16) * rr), tip, Color(colors[1], a), 3.0, 2.0, 0.5)
		&"mist":
			solid_ring(spot, r * s, 12.0, Color(colors[0].lerp(style().bone, 0.2), 1.0), a)
			wash(spot, r * s, Color(colors[0], 0.26 * a))
		&"dome":
			seal_circle(spot, r * s, colors, a, t, 0, 0)
		&"rain":
			solid_ring(spot, r * s, 3.0, Color(colors[0], 1.0), 0.7 * a)
			var pieces: int = int(vk(run, "pieces", METEORS))
			for k in pieces:
				_craters(run, k, spot, r * s, t, a)
				var m := _meteor(run, k, spot, r * s, t)
				if m[2] > 0.0:
					floor_wave(m[1], 10.0 + 22.0 * m[2], 6.0, 5.0, Color(colors[1], 1.0), a * (1.0 - m[2]))
				elif m[3] > 0.0:
					drop_shadow(m[1], METEOR_HEIGHT * (1.0 - ease_in(m[3])), METEOR_SIZE * (0.6 + m[3]), a)


## One meteor of the shower: [head screen point, landing spot, ring progress after landing (0 none), fall
## progress while falling (0 none)].
func _meteor(run: Dictionary, k: int, spot: Vector2, r: float, t: int) -> Array:
	var cyc := t - k * (METEOR_CYCLE / 3)
	var round_n := cyc / METEOR_CYCLE if cyc >= 0 else -1
	var local := cyc % METEOR_CYCLE if cyc >= 0 else -1
	var land := ground(spot, Vector2.from_angle(TAU * noise(k, round_n + 3)) * r * 0.8 * noise(k + 5, round_n))
	var fall := clampf(float(local) / METEOR_FALL, 0.0, 1.0) if local >= 0 else 0.0
	var after := clampf(float(local - METEOR_FALL) / 12.0, 0.0, 1.0) if local > METEOR_FALL else 0.0
	var head := land - Vector2(0, METEOR_HEIGHT * (1.0 - ease_in(fall)))
	return [head, land, after, fall if (local >= 0 and local <= METEOR_FALL) else 0.0]


## Craters the earlier meteors of one slot left: the last two rounds' landing spots, small pits with a molten rim.
func _craters(run: Dictionary, k: int, spot: Vector2, r: float, t: int, a: float) -> void:
	var cyc := t - k * (METEOR_CYCLE / 3)
	var now_n := cyc / METEOR_CYCLE if cyc >= 0 else -1
	var landed := cyc >= 0 and cyc % METEOR_CYCLE > METEOR_FALL
	var last := now_n if landed else now_n - 1
	for n in range(maxi(last - 1, 0), last + 1):
		var land := ground(spot, Vector2.from_angle(TAU * noise(k, n + 3)) * r * 0.8 * noise(k + 5, n))
		var cr := CRATER_R * (1.0 - 0.25 * float(last - n))
		floor_pit(land, cr, cr * ArenaView.Y_SCALE, PIT_DEPTH * 0.8, style().void_color.lerp(run.colors[0], 0.25), a)
		solid_ring(land, cr, 3.0, Color(run.colors[0], 1.0), a * 0.8)


func standing(run: Dictionary, al: float) -> void:
	var z := _zone(run)
	if not z[0] or _kind(run) != &"dome":
		return
	var spot: Vector2 = z[2]
	var r: float = z[3] * float(z[1])
	var a: float = al * float(z[1])
	for k in PYLONS:
		var foot := ground(spot, Vector2.from_angle(TAU * (k + 0.5) / PYLONS) * r)
		var nxt := ground(spot, Vector2.from_angle(TAU * (k + 1.5) / PYLONS) * r)
		stand(foot, func(): _pylon(run, foot, nxt, k, a))


func _pylon(run: Dictionary, foot: Vector2, nxt: Vector2, k: int, a: float) -> void:
	var top := foot - Vector2(0, PYLON_H)
	cast(foot, 7.0, PYLON_H, a)
	solid_pillar(foot, PYLON_H, 12.0, Color(style().ink.lerp(run.colors[0], 0.5), 1.0), a)
	solid_ball(top, 5.0, Color(run.colors[1], 1.0), a)
	bolt(top, nxt - Vector2(0, PYLON_H), Color(run.colors[1], 0.9 * a), 2.5, int(run.seed) + k + tick() / 3)


func draw_air(run: Dictionary, al: float) -> void:
	var z := _zone(run)
	if not z[0]:
		return
	var spot: Vector2 = z[2]
	var r: float = z[3]
	var s: float = z[1]
	var a: float = al * s
	var t := tick() - int(run.start)
	var colors: Array = run.colors
	match _kind(run):
		&"hole":
			var c := spot - Vector2(0, SPHERE_LIFT)
			light_pool(spot, SPHERE * 1.8, colors[0], a)
			facet(c, SPHERE * 1.3, Color(colors[0], 0.5 * a))
			drop_shadow(spot, SPHERE_LIFT, SPHERE * 1.6, a)
			solid_ball(c, SPHERE, style().ink.lerp(Color.BLACK, 0.7), a)
			solid_loop(c, SPHERE * 1.9, SPHERE * 0.5, -0.4, 3.0, Color(colors[1], 1.0), a)
		&"mist":
			for k in count(PUFFS):
				var ang := TAU * k / PUFFS + t * 0.012
				var at := ground(spot, Vector2.from_angle(ang) * r * s * (0.35 + 0.5 * noise(k, 3)))
				var pr := PUFF_R * (0.8 + 0.4 * noise(k, 9))
				at.y -= 4.0 * sin(t * 0.05 + k)
				# Low flat banks of fog: soft layers hugging the floor, so the prey stays readable.
				var fog := Color(colors[0].lerp(style().bone, 0.55), 1.0)
				# Each bank is a stack of flat ellipses: a shaded base, a body and a lit cap.
				v.draw_set_transform(at + Vector2(0, pr * 0.2), 0.0, Vector2(1.0, 0.5))
				v.draw_circle(Vector2.ZERO, pr * 1.1, Color(style().stone_dark.lerp(fog, 0.4), FOG_DISC * a))
				v.draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
				v.draw_circle(Vector2.ZERO, pr * 0.9, Color(fog, FOG_DISC * a))
				v.draw_set_transform(at - Vector2(pr * 0.2, pr * 0.3), 0.0, Vector2(1.0, 0.55))
				v.draw_circle(Vector2.ZERO, pr * 0.6, Color(style().bone, FOG_CAP * a))
				v.draw_set_transform(Vector2.ZERO)
				wash(at, pr * 2.4, Color(fog, FOG_ALPHA * a))
				wash(at - Vector2(0, pr * 0.25), pr * 1.6, Color(fog, FOG_ALPHA * 0.8 * a))
		&"well":
			# Stones and glass pulled in along a spiral toward the middle.
			for k in count(DEBRIS):
				var u4 := fmod(float(t) / 60.0 + float(k) / DEBRIS, 1.0)
				var ang2 := TAU * k / DEBRIS + u4 * 3.0
				var foot2 := ground(spot, Vector2.from_angle(ang2) * r * s * (1.0 - u4))
				var h2 := 18.0 * (1.0 - u4) + 6.0
				drop_shadow(foot2, h2, 9.0, a)
				solid_rock(foot2 - Vector2(0, h2), 7.0 + 5.0 * noise(k, 7), k, style().stone_light.lerp(colors[0], 0.3), a * (1.0 - u4 * 0.6))
		&"dome":
			for k in SHELL_LOOPS:
				var hu := float(k + 1) / (SHELL_LOOPS + 1)
				var rr := r * s * cos(hu * PI * 0.5)
				solid_loop(spot - Vector2(0, PYLON_H * 1.6 * hu), rr, rr * ArenaView.Y_SCALE, 0.0, SHELL_WIDTH, Color(colors[1], 1.0), a * SHELL_ALPHA)
			bolt(spot, spot - Vector2(0, PYLON_H * 2.6), Color(colors[1], a), 3.5, int(run.seed) + t / 3)
			solid_ball(spot - Vector2(0, PYLON_H * 2.6), 7.0, Color(colors[0], 1.0), a)
		&"rain":
			for k in int(vk(run, "pieces", METEORS)):
				var m := _meteor(run, k, spot, r * s, t)
				if m[3] > 0.0:
					var head: Vector2 = m[1]
					head = m[0]
					facet(head, METEOR_SIZE * METEOR_GLOW, Color(colors[0], 0.35 * a))
					flame_cone(head, METEOR_TAIL.normalized(), METEOR_SIZE * 0.8, METEOR_TAIL.length(), colors, a, k)
					solid_rock(head, METEOR_SIZE, k, colors[0].lerp(style().ink, 0.25), a)
					solid_ball(head, METEOR_SIZE * 0.4, Color(colors[1], 1.0), a, false)
