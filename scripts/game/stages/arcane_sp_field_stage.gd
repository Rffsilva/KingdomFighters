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
const SPHERE := 16.0
const SPHERE_LIFT := 46.0
const PUFFS := 7
const PUFF_R := 24.0
const PYLONS := 6
const PYLON_H := 44.0
const METEORS := 3
const METEOR_CYCLE := 40
const METEOR_FALL := 22
const METEOR_HEIGHT := 190.0
const METEOR_SIZE := 11.0
const DRAW_CAP_SP := 90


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
	var r := zone_radius(run, RADIUS_DEFAULT)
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
			v.draw_set_transform(spot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, r * s, Color(style().ink, 0.6 * a))
			v.draw_set_transform(Vector2.ZERO)
			floor_arc(spot, r * s, 0.0, TAU, Color(colors[0], a), 4.0)
			for k in ARMS:
				var pts := PackedVector2Array()
				for n in 10:
					var u2 := float(n) / 9.0
					pts.append(ground(spot, Vector2.from_angle(TAU * k / ARMS - t * 0.06 + u2 * 2.2) * r * s * (1.0 - 0.85 * u2)))
				band_polyline(pts, Color(colors[1], 0.9 * a), 3.0, 2.0, 0.5)
		&"well":
			for k in RINGS:
				var u3 := fmod(float(t) / 50.0 + float(k) / RINGS, 1.0)
				floor_arc(spot, r * s * (1.0 - u3), 0.0, TAU, Color(colors[0], a * (1.0 - u3 * 0.5)), 3.0)
			for k in count(6):
				var d := Vector2.from_angle(TAU * k / 6.0 + 0.3)
				var rr := r * s * 0.9
				var tip := ground(spot, d * rr * 0.55)
				band_line(ground(spot, d.rotated(0.16) * rr), tip, Color(colors[1], a), 3.0, 2.0, 0.5)
				band_line(ground(spot, d.rotated(-0.16) * rr), tip, Color(colors[1], a), 3.0, 2.0, 0.5)
		&"mist":
			floor_arc(spot, r * s, 0.0, TAU, Color(colors[0], 0.6 * a), 2.0, 2.0)
			wash(spot, r * s, Color(colors[0], 0.18 * a))
		&"dome":
			floor_arc(spot, r * s, 0.0, TAU, Color(colors[0], a), 4.0)
			floor_arc(spot, r * s * 0.5, 0.0, TAU, Color(colors[1], 0.7 * a), 2.0, 2.0)
		&"rain":
			floor_arc(spot, r * s, 0.0, TAU, Color(colors[0], 0.7 * a), 3.0)
			var pieces: int = int(vk(run, "pieces", METEORS))
			for k in pieces:
				var m := _meteor(run, k, spot, r * s, t)
				if m[2] > 0.0:
					floor_arc(m[1], 10.0 + 22.0 * m[2], 0.0, TAU, Color(colors[1], a * (1.0 - m[2])), 3.0)
				elif m[3] > 0.0:
					v.draw_set_transform(m[1], 0.0, Vector2(1.0, ArenaView.Y_SCALE * CONTACT_SHADOW_SQUASH))
					v._facet(Vector2.ZERO, METEOR_SIZE * (0.4 + m[3]), Color(style().ink, 0.5 * a))
					v.draw_set_transform(Vector2.ZERO)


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
	contact_shadow(foot, 9.0, a)
	var top := foot - Vector2(0, PYLON_H)
	inked(PackedVector2Array([foot + Vector2(-6, 0), top + Vector2(-2.5, 0), top + Vector2(2.5, 0), foot + Vector2(6, 0)]),
		Color(style().ink.lerp(run.colors[0], 0.5), a), 2.5)
	facet(top, 5.0, Color(run.colors[1], a))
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
			inked(ngon(c, SPHERE, 10, t * 0.05), Color(style().ink, a), 3.0)
			v.draw_polyline(ngon(c, SPHERE, 10, t * 0.05) + PackedVector2Array([c + Vector2.from_angle(t * 0.05) * SPHERE]), Color(colors[1], a), 2.0)
		&"mist":
			for k in count(PUFFS):
				var ang := TAU * k / PUFFS + t * 0.012
				var at := ground(spot, Vector2.from_angle(ang) * r * s * (0.35 + 0.5 * noise(k, 3)))
				var pr := PUFF_R * (0.8 + 0.4 * noise(k, 9))
				at.y -= pr * 0.5 + 4.0 * sin(t * 0.05 + k)
				inked(ngon(at, pr, 8, k), Color(colors[0].lerp(style().bone, 0.5), 0.55 * a), 2.0)
				facet(at + Vector2(-pr * 0.25, -pr * 0.25), pr * 0.4, Color(style().bone, 0.5 * a))
		&"dome":
			bolt(spot, spot - Vector2(0, PYLON_H * 2.6), Color(colors[1], a), 3.5, int(run.seed) + t / 3)
			facet(spot - Vector2(0, PYLON_H * 2.6), 7.0, Color(colors[0], a))
		&"rain":
			for k in int(vk(run, "pieces", METEORS)):
				var m := _meteor(run, k, spot, r * s, t)
				if m[3] > 0.0:
					var head: Vector2 = m[1]
					head = m[0]
					band_line(head - Vector2(10, 40) * 0.8, head, Color(colors[0], 0.6 * a), 6.0, 2.0, 0.5)
					inked(ngon(head, METEOR_SIZE, 7, k), Color(style().ink.lerp(colors[0], 0.6), a), 2.5)
					facet(head, METEOR_SIZE * 0.45, Color(colors[1], a))
