extends ArcaneStage
## Black Hole, built as a hole IN the room (Skill depth pass demo, 2026-11-13; Ricardo: "This is a 3 d game please
## make skills all 3d or at least 3d emulating"). The floor under the zone sinks into a pit (`floor_pit`: a raised
## rim, a dark inside that gets darker toward the middle, a lit far inner wall). On the pit lies an accretion disc:
## spiral arms drawn as tapered bands, bright and wide at the rim, thin and dark toward the middle, turning with the
## sim tick, flattened by the camera. Pull lines run in along the floor. Over the pit hangs the event horizon: a
## black sphere (`solid_ball`) with a bright rim light and a purple lensing ring round it tilted like a planet's
## ring (`solid_loop`: its far half is drawn before the sphere, its near half after it). Debris (`solid_rock`) rises
## off the rim on spiral paths, shrinks toward the sphere and vanishes, each with a small shadow on the floor;
## the pieces behind the sphere are drawn before it, those in front after. A dark pool and a drop shadow sit
## under the sphere. The zone's radius, colours and duration are the Skill's; view only. The other fields
## (arcane_sp_field) keep their looks; the zone helper is the field stage's, copied here.

const LOOK := &"arcane_sp_blackhole3d"
const AFTER_TICKS := 300
const RADIUS_DEFAULT := 70.0
## The zone fades in over this many ticks and out over this share of its life.
const FADE_IN_TICKS := 8.0
const FADE_SHARE := 0.08
const DRAW_CAP_HOLE := 200
## The pit: how deep it is (px), its base colour's push toward ink, the dark pools inside (count, step in share of the
## radius, alpha of each).
const PIT_DEPTH := 16.0
const PIT_DEEP := 0.5
const PIT_POOLS := 3
const PIT_POOL_STEP := 0.22
const PIT_POOL_ALPHA := 0.28
## The accretion disc: arms, their turn over the radius (radians), the spin per tick, their widest width (px) at the
## rim and the share of it left at the middle, where they start and end (share of the radius), the segments of each
## band and how dark the middle gets (toward ink).
const ARMS_3D := 5
const ARM_TURN := 2.6
const ARM_SPIN := 0.045
const ARM_WIDTH := 0.34
const ARM_TIP := 0.12
const ARM_OUTER := 0.94
const ARM_INNER := 0.2
const ARM_SEGMENTS := 7
const ARM_DARK := 0.75
const ARM_ALPHA := 0.95
## The pull lines on the floor: how many, how fast they run in (per tick), their length (share of radius), width.
const PULLS := 10
const PULL_PACE := 0.012
const PULL_LENGTH := 0.3
const PULL_WIDTH := 2.0
const PULL_ALPHA := 0.75
## The sphere: radius, its height over the pit's middle, its bob (px) and pace, its black, the rim light's width and
## alphas, the lensing ring's size (share of the sphere), flattening, tilt and width, and the second ring's.
const SPHERE_R := 25.0
const SPHERE_UP := 42.0
const SPHERE_BOB := 3.0
const SPHERE_BOB_PACE := 0.07
const SPHERE_BLACK := 0.9
const RIM_W := 2.0
const RIM_LIT_ALPHA := 0.9
const RIM_ALL_ALPHA := 0.6
const RIM_LIT_INNER := 0.8
## The glow of the disc on the sphere's underside: how far in it reaches (share) and its alpha.
const SPHERE_GLOW_INNER := 0.82
const SPHERE_GLOW := 0.32
const LENS_RX := 2.3
const LENS_RY := 0.3
const LENS_TILT := -0.42
const LENS_WOBBLE := 0.06
const LENS_W := 4.0
const LENS2_RX := 3.0
const LENS2_W := 2.0
## The sphere's dark pool under it on the floor: radius, alpha; its drop shadow's size.
const SPHERE_POOL_R := 30.0
const SPHERE_POOL_DARK := 0.55
const POOL_GLOW := 0.45
## Debris: pieces, the time one takes to fall in (ticks), its turns round the middle, size at the rim, the share it
## keeps at the end, how long it fades in and out (share of its life), its colour's push toward bone.
const DEBRIS := 9
const DEBRIS_LIFE := 150.0
const DEBRIS_TURNS := 1.3
const DEBRIS_R := 10.0
const DEBRIS_END := 0.25
const DEBRIS_FADE := 0.12
const DEBRIS_PALE := 0.55
const DEBRIS_SHADOW := 14.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_HOLE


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
	var s := clampf(age / FADE_IN_TICKS, 0.0, 1.0) * clampf(life_left(p) / FADE_SHARE, 0.0, 1.0)
	return [true, s, to_screen(p.pos), r]


## Where debris piece k is: [flat floor offset (px), height over the floor, life 0..1, size, alpha 0..1].
func _debris(k: int, t: int, r: float, run: Dictionary) -> Array:
	var u := fmod(float(t) / DEBRIS_LIFE + float(k) / DEBRIS, 1.0)
	var a0 := TAU * noise(k, int(run.seed) + 5)
	var ang := a0 + u * DEBRIS_TURNS * TAU
	var rad := r * ARM_OUTER * pow(1.0 - u, 1.2) + r * 0.04
	var h := SPHERE_UP * pow(u, 1.8)
	var size := DEBRIS_R * (1.0 - (1.0 - DEBRIS_END) * u) * (0.8 + 0.4 * noise(k, 11))
	var fade := clampf(u / DEBRIS_FADE, 0.0, 1.0) * clampf((1.0 - u) / DEBRIS_FADE, 0.0, 1.0)
	return [Vector2.from_angle(ang) * rad, h, u, size, fade]


func _pit_base(run: Dictionary) -> Color:
	return Color(run.colors[0], 1.0).lerp(style().ink, PIT_DEEP)


func draw_floor(run: Dictionary, al: float) -> void:
	var z := _zone(run)
	if not z[0]:
		if not ended(run):
			var u0 := startup_share(run)
			floor_arc(z[2], float(z[3]) * (1.5 - 0.5 * u0), 0.0, TAU, Color(run.colors[0], 0.6 * al * u0), 2.0, 2.0)
		return
	var spot: Vector2 = z[2]
	var r: float = z[3]
	var s: float = z[1]
	var a := al * s
	var t := tick() - int(run.start)
	var colors: Array = run.colors
	var rr := r * s
	wash(spot, rr * 1.15, Color(colors[0], 0.16 * a))
	floor_pit(spot, rr, rr * ArenaView.Y_SCALE, PIT_DEPTH * s, _pit_base(run), a)
	# Darker toward the middle: pools stepping in.
	for k in PIT_POOLS:
		var f := 1.0 - PIT_POOL_STEP * (k + 1)
		v.draw_colored_polygon(_ell(spot + Vector2(0, PIT_DEPTH * s * 0.4), rr * f * 0.78, rr * f * 0.78 * ArenaView.Y_SCALE, 18),
			Color(style().ink, PIT_POOL_ALPHA * a))
	# Pull lines: short strokes running in along the floor.
	for k in PULLS:
		var ang := TAU * (k + 0.5 * noise(k, 3)) / PULLS - t * ARM_SPIN * 0.3
		var u := fmod(float(t) * PULL_PACE + noise(k, 9), 1.0)
		var r0 := rr * (ARM_OUTER - (ARM_OUTER - ARM_INNER) * u)
		var r1 := r0 - rr * PULL_LENGTH * (1.0 - u * 0.6)
		band_line(ground(spot, Vector2.from_angle(ang) * r0), ground(spot, Vector2.from_angle(ang - 0.08) * maxf(r1, rr * 0.1)),
			Color(colors[1], PULL_ALPHA * a * (1.0 - u * 0.6)), PULL_WIDTH, 1.5, 0.5)
	# The accretion disc: spiral arms, tapered.
	for k in ARMS_3D:
		_arm(spot, rr, TAU * k / ARMS_3D + t * ARM_SPIN, colors, a)
	# The disc's rim: a thick lit edge, the near half heavier.
	solid_ring(spot, rr * 0.99, 4.0, Color(colors[0], 1.0), a)
	# Debris shadows: a small shadow on the pit floor under each piece.
	if not reduced():
		for k in count(DEBRIS):
			var d := _debris(k, t, rr, run)
			drop_shadow(ground(spot, d[0]), d[1], DEBRIS_SHADOW * d[3] / DEBRIS_R, a * d[4])
	# Where the sphere's glow lands on the pit floor: a faint lit ring round a dark pool.
	floor_arc(spot, SPHERE_POOL_R * s * 0.9, 0.0, TAU, Color(colors[1], POOL_GLOW * a), 2.0, 2.0)
	# The sphere's pool: dark under it.
	var bob := SPHERE_BOB * sin(t * SPHERE_BOB_PACE)
	v.draw_colored_polygon(_ell(spot, SPHERE_POOL_R * s, SPHERE_POOL_R * s * ArenaView.Y_SCALE, 16), Color(style().ink, SPHERE_POOL_DARK * a))
	drop_shadow(spot, SPHERE_UP + bob, SPHERE_POOL_R * s, a)


## One spiral arm as a tapered band, bright and wide at the rim, thin and dark toward the middle.
func _arm(spot: Vector2, rr: float, a0: float, colors: Array, a: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var pts := []
	for n in ARM_SEGMENTS + 1:
		var u := float(n) / ARM_SEGMENTS
		var rad := rr * lerpf(ARM_OUTER, ARM_INNER, u)
		var ang := a0 + u * ARM_TURN
		var half := rr * ARM_WIDTH * lerpf(1.0, ARM_TIP, u) * 0.5 * 0.5
		var c := Vector2.from_angle(ang) * rad
		var nrm := Vector2.from_angle(ang + PI * 0.5) * half
		pts.append([c, nrm, u])
		left.append(ground(spot, c + nrm))
		right.append(ground(spot, c - nrm))
	var outline := left.duplicate()
	var rev := right.duplicate()
	rev.reverse()
	outline.append_array(rev)
	v.draw_colored_polygon(outline, Color(style().ink, 0.55 * a))
	for n in ARM_SEGMENTS:
		var u := (float(n) + 0.5) / ARM_SEGMENTS
		var col := Color(colors[1], 1.0).lerp(colors[0], u * 0.7).lerp(style().ink, ARM_DARK * u)
		col.a = ARM_ALPHA * a
		var quad := PackedVector2Array([left[n], left[n + 1], right[n + 1], right[n]])
		v.draw_colored_polygon(quad, col)
	# The lit lip on the arm's edge toward the light (its upper side).
	v.draw_polyline(left, Color(lit_tone(colors[1]), 0.5 * a), 1.5)


## The zone outlives the caster's action: once the run is over the floor is drawn here, under every fighter.
func draw_after_floor(run: Dictionary, al: float) -> void:
	draw_floor(run, al)


func standing(_run: Dictionary, _al: float) -> void:
	pass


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
	var rr := r * s
	var bob := SPHERE_BOB * sin(t * SPHERE_BOB_PACE)
	var c := spot - Vector2(0, SPHERE_UP * s + bob)
	var sr := SPHERE_R * s
	var tilt := LENS_TILT + LENS_WOBBLE * sin(t * 0.04)
	# Behind: the far half of the lensing rings and the debris further up the screen than the sphere.
	solid_loop(c, sr * LENS2_RX, sr * LENS_RY * LENS2_RX, tilt, LENS2_W, Color(colors[1], 1.0), a * 0.7, RING_PART_FAR)
	solid_loop(c, sr * LENS_RX, sr * LENS_RY * LENS_RX, tilt, LENS_W, Color(colors[0], 1.0), a, RING_PART_FAR)
	var front := []
	for k in count(DEBRIS):
		var d := _debris(k, t, rr, run)
		if (d[0] as Vector2).y < 0.0:
			_piece(run, k, spot, d, a)
		else:
			front.append(k)
	# The event horizon: black, a thin bright rim.
	var black := style().ink.lerp(Color.BLACK, SPHERE_BLACK)
	v.draw_colored_polygon(_ell(c, sr, sr, 24), Color(black, a))
	# The disc's glow on the sphere's underside, then the event horizon's rim light on the side toward the light.
	v.draw_colored_polygon(_crescent(c, sr, -light_dir(), SPHERE_GLOW_INNER), Color(colors[0], SPHERE_GLOW * a))
	v.draw_polyline(_ell(c, sr, sr, 24) + PackedVector2Array([c + Vector2(sr, 0)]), Color(colors[1], RIM_ALL_ALPHA * a), RIM_W)
	v.draw_colored_polygon(_crescent(c, sr, light_dir(), RIM_LIT_INNER), Color(colors[1], RIM_LIT_ALPHA * a))
	# In front: the near half of the lensing rings and the debris nearer than the sphere.
	solid_loop(c, sr * LENS_RX, sr * LENS_RY * LENS_RX, tilt, LENS_W, Color(colors[0], 1.0), a, RING_PART_NEAR)
	solid_loop(c, sr * LENS2_RX, sr * LENS_RY * LENS2_RX, tilt, LENS2_W, Color(colors[1], 1.0), a * 0.7, RING_PART_NEAR)
	for k in front:
		_piece(run, k, spot, _debris(k, t, rr, run), a)


func _piece(run: Dictionary, k: int, spot: Vector2, d: Array, a: float) -> void:
	var at := ground(spot, d[0]) - Vector2(0, d[1] * 1.0)
	var rock := style().ink.lerp(style().bone, DEBRIS_PALE).lerp(run.colors[0], 0.35)
	solid_rock(at, d[3], int(run.seed) + k, rock, a * d[4])
