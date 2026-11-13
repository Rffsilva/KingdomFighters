extends HuntStage
## Eclipse: through the startup a pale sun rises over the spot ahead and a black moon slides across it; when
## it is swallowed only a thin ring of fire and a diamond flare are left, and its umbra falls on the floor, a
## vast dark plate ringed in the Skill's glow. While the eclipse holds, each of its hits cuts a crescent of
## night across the umbra and frost stars prick the plate; it fades when the eclipse is over.
## Spaces: the umbra, its rim and the cuts on the floor (squashed); the sun and moon in the air high over the
## umbra's centre (the umbra is their shadow).

const LOOK := &"hunt_eclipse"
const AFTER_TICKS := 400
## The sun over the umbra: radius, height over the floor.
const SUN_RADIUS := 62.0
const SUN_HEIGHT := 175.0
## The corona's ring and the diamond flare (share of the sun) and its rays.
const CORONA_RAYS := 12
const CORONA_LONG := 0.55
const DIAMOND := 0.35
## A cut across the umbra each hit: ticks it lasts, its radius share.
const CUT_TICKS := 10
const CUT_SHARE := 0.8
## Frost stars pricking the plate.
const STARS_ON_PLATE := 10
## Ticks the eclipse fades in at its start and out at its end.
const FADE := 16
const RING_W := 4.0
const PIT_DEPTH := 5.0
const BEAM_W := 14.0
const RAY_W := 8.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	var data: ProjectileData = (run.action as ActionData).projectile
	run.zone = f.pos + Vector2i(sim_dir(f.facing) * float(data.spawn_distance if data else 200) * CombatSim.UNITS_PER_PX)
	run.zone_r = float(data.radius if data else 190)
	run.life = data.lifetime if data else 360
	run.every = maxi(data.hit_interval if data else 24, 4)
	run.spawn = (run.action as ActionData).startup


func _zone(run: Dictionary) -> Vector2:
	var live := shots(run)
	if not live.is_empty():
		run.zone = (live[0] as ProjectileState).pos
	return to_screen(run.zone)


## 0..1 how much the eclipse holds now (fading in at its start, out at its end).
func _hold(run: Dictionary) -> float:
	var t := run_tick(run) - int(run.spawn)
	if t < 0:
		return 0.0
	var left := int(run.life) - t
	return clampf(float(t + 1) / FADE, 0.0, 1.0) * clampf(float(left) / FADE, 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var zone := _zone(run)
	var colors: Array = run.colors
	var t := run_tick(run)
	var spawn := int(run.spawn)
	if t >= spawn + int(run.life):
		return
	var p := ease_out(float(t + 1) / spawn)
	var hold := _hold(run)
	var sun_r := SUN_RADIUS * scale_of(run)
	var sun := zone - Vector2(0, SUN_HEIGHT * scale_of(run) * (0.75 + 0.25 * p))
	var a2 := al * maxf(p if t < spawn else 0.0, hold)
	if a2 <= 0.01:
		return
	# The corona: blade rays in a ring lying parallel to the floor round the swallowed sun (an ellipse of rays): the
	# far ones behind the sun, the near ones in front of it.
	var slide := clampf(float(t + 1) / spawn, 0.0, 1.0)
	var moon := sun + Vector2(-(1.0 - slide) * sun_r * 2.0, (1.0 - slide) * sun_r * 0.3)
	# A beam of night from the moon down to the umbra while it gathers.
	if t < spawn + 4:
		solid_pillar(zone, maxf(zone.y - sun.y - sun_r, 1.0), BEAM_W * p, Color(style().void_color, 0.6), a2)
	drop_shadow(zone, SUN_HEIGHT * scale_of(run), sun_r, a2)
	_rays(run, sun, sun_r, p, a2, false)
	solid_ball(sun, sun_r * 1.06, Color(colors[1], 1.0), a2)
	# The moon slides across, then sits; a flare burns on its edge once it covers the sun.
	solid_ball(moon, sun_r, Color(style().void_color, 1.0), a2)
	v.draw_arc(moon, sun_r * 0.9, PI * 0.9, PI * 1.9, 24, Color(colors[0], 0.5 * a2), 2.0)
	if slide >= 1.0:
		var flare := sun + Vector2.from_angle(-PI * 0.75) * sun_r * 1.02
		solid_ball(flare, sun_r * DIAMOND * (0.45 + 0.1 * sin(t * 0.3)), Color(style().flash, 1.0), a2, false)
	_rays(run, sun, sun_r, p, a2, true)


## The corona's rays: `near` picks the half of the ring in front of the sun (drawn over it) or behind it.
func _rays(run: Dictionary, sun: Vector2, sun_r: float, p: float, a2: float, near: bool) -> void:
	var colors: Array = run.colors
	for n in CORONA_RAYS:
		var ang := TAU * n / CORONA_RAYS + 0.13
		if (sin(ang) >= 0.0) != near:
			continue
		var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var long := sun_r * (1.1 + CORONA_LONG * (0.6 + 0.4 * noise(n, int(run.seed))) * p)
		solid_blade(sun + d * sun_r * 0.95, sun + d * long, RAY_W, Color(colors[0], 1.0), a2)


func _floor(run: Dictionary, al: float) -> void:
	var zone := _zone(run)
	var colors: Array = run.colors
	var t := run_tick(run)
	var spawn := int(run.spawn)
	var r := float(run.zone_r)
	var hold := _hold(run)
	if t < spawn:
		# The umbra closing on the spot as the moon covers the sun.
		var p := ease_out(float(t + 1) / spawn)
		v.draw_colored_polygon(floor_disc(zone, r * p, 28), Color(style().void_color, 0.2 * al * p))
		solid_ring(zone, r * p, RING_W, Color(colors[0], 1.0), al)
		return
	if hold <= 0.0:
		return
	var a2 := al * hold
	wash(zone, r * 1.1, Color(style().void_color, 0.18 * a2))
	floor_pit(zone, r, r * ArenaView.Y_SCALE, PIT_DEPTH, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.3), 1.0), 0.38 * a2 * (1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0)))
	solid_ring(zone, r, RING_W, Color(colors[0], 1.0), a2)
	solid_ring(zone, r * 1.08, RING_W * 0.5, Color(colors[1], 1.0), 0.5 * a2)
	# Each hit: a crescent of night cut across the umbra, flashing in the glow.
	var since := t - spawn
	var every := int(run.every)
	var k := since / every
	var in_cut := since - k * every
	if in_cut < CUT_TICKS:
		var u := float(in_cut) / CUT_TICKS
		var dir := Vector2.from_angle(TAU * noise(k, int(run.seed) + 5))
		var cut := lune(zone, r * CUT_SHARE * (0.7 + 0.3 * ease_out(u * 2.0)), dir, 0.22, ArenaView.Y_SCALE)
		thick(cut, side_vec(3.0), Color(colors[0], 1.0), a2 * (1.0 - u), 2.5)
	# Frost stars pricking the plate, on the floor.
	for n in count(STARS_ON_PLATE):
		var at := scatter(zone, r * 0.9, run, n + 3)
		var tw := 0.5 + 0.5 * sin(t * 0.2 + n * 1.7)
		v.draw_set_transform(at, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		star(Vector2.ZERO, 6.0 + 5.0 * tw, 4, Color(colors[1], a2 * tw), Color(colors[1], a2), 0.0, 1.5)
		v.draw_set_transform(Vector2.ZERO)
