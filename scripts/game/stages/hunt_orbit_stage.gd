extends HuntStage
## Blades and beasts circling the caster for seconds (Infinite Blades, Blade Tornado, Reaping Season, Nine
## Tails), drawn through the orbit's live projectiles for as long as they last. Infinite Blades: knives burst
## up out of the caster into three wheels turning against each other, their tracks cut on the floor. Blade
## Tornado: a funnel of knives spirals up over the caster, wind turning on the floor. Reaping Season: ki
## crescents swing round like scythes through a ring of standing sheaves that lie cut where they pass. Nine
## Tails: nine wisps of foxfire gather and the fox runs round with nine tails fanned and lashing, a ring of
## foxfire under it.
## Spaces: the wheel tracks, wind and foxfire rings on the floor; the sheaves standing with feet; the funnel
## rising over the caster from its floor ring; the knives, crescents and tails at the orbit's height with
## their shadows below.

const LOOK := &"hunt_orbit"
## Long enough for the longest orbit (six seconds) and its fade.
const AFTER_TICKS := 380
## Knives: their length; the wheels' radii (share of the orbit), knives in each extra wheel.
const KNIFE_LENGTH := 68.0
const WHEELS := [0.55, 1.0, 1.45]
const WHEEL_KNIVES := 14
## The tornado: tiers, how high the top tier rises, how wide it opens at the top.
const TIERS := 5
const FUNNEL_HEIGHT := 210.0
const FUNNEL_OPEN := 1.6
const TIER_KNIVES := 8
## Reaping: the crescent's radius; sheaves in the ring (share of the orbit's radius), their height.
const SCYTHE := 56.0
const SHEAVES := 12
const SHEAF_RING := 1.3
const SHEAF_HEIGHT := 34.0
## The fox: tails, their length and fan.
const TAILS := 9
const TAIL_LENGTH := 120.0
const FOX_SIZE := 52.0
const TAIL_W := 34.0
const TAIL_FAN := 2.0
## The gather in the startup: pieces flying in.
const GATHER := 9
const RING_W := 6.0
const LOOP_FLAT := 0.3
const DIM_FAR := 0.75


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return 700


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _caster_feet(run: Dictionary) -> Vector2:
	var i := int(run.caster)
	if i >= 0 and i < v.sim.fighters.size():
		return to_screen(v.sim.fighters[i].pos)
	return to_screen(run.pos)


func _orbit_r(run: Dictionary) -> float:
	var data: ProjectileData = (run.action as ActionData).projectile
	return float(data.orbit_radius) if data != null and data.orbit_radius > 0 else 90.0


## 0..1 how strongly the orbit shows: up while its projectiles live, fading a little after the last.
func _live_share(run: Dictionary, live: Array) -> float:
	if not live.is_empty():
		run.last_live = v.sim.tick
		return 1.0
	if run.has("last_live"):
		return 1.0 - clampf(float(v.sim.tick - int(run.last_live)) / 20.0, 0.0, 1.0)
	return 0.0


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)
	_orbit(run, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var live := shots(run)
	var share := _live_share(run, live)
	var colors: Array = run.colors
	var c := _caster_feet(run)
	var r := _orbit_r(run)
	var t := run_tick(run)
	var a: ActionData = run.action
	# The gather: pieces fly in to the caster through the startup.
	if not ended(run) and int(run.at) < a.startup:
		var u := ease_in(float(int(run.at) + 1) / a.startup)
		for n in count(GATHER):
			var d := Vector2.from_angle(TAU * n / GATHER + 0.3)
			var at := ground(c, d * r * 1.8 * (1.0 - u)) - _lift() * u
			match kind(run):
				&"fox":
					_wisp(at, 10.0, colors, al, t + n)
				&"reap":
					moon_plane(at, d, 12.0, 0.3, Color(colors[0], 1.0), al, _lift().y * u)
				_:
					knife(at, -d, KNIFE_LENGTH * 0.8, colors, al, true)
	_orbit(run, al, true)


## The orbiting pieces: the far half of the orbit (`near` false) is drawn under the body, the near half over it.
func _orbit(run: Dictionary, al: float, near: bool) -> void:
	var live := shots(run)
	var share := _live_share(run, live)
	var colors: Array = run.colors
	var c := _caster_feet(run)
	var r := _orbit_r(run)
	var t := run_tick(run)
	if share <= 0.0:
		return
	var sal := al * share
	match kind(run):
		&"rings":
			_rings(run, c, r, live, colors, sal, t, near)
		&"tornado":
			_tornado(run, c, r, live, colors, sal, t, near)
		&"reap":
			for p in live:
				var ps := p as ProjectileState
				var h := to_screen(ps.pos) - _lift()
				if (h.y + _lift().y >= c.y) != near:
					continue
				var tangent := (h - (c - _lift())).orthogonal().normalized()
				moon_plane(h, (h - (c - _lift())).normalized(), SCYTHE * scale_of(run), 0.3, Color(colors[0], 1.0), sal, _lift().y)
				streak(h - tangent * 6.0, -tangent, 50.0, 10.0, Color(colors[1], 0.4 * sal))
		&"fox":
			for p in live:
				var ps := p as ProjectileState
				var h := to_screen(ps.pos) - _lift()
				if (h.y + _lift().y >= c.y) != near:
					continue
				var run_dir := (h - (c - _lift())).orthogonal().normalized()
				drop_shadow(h + _lift(), _lift().y, 26.0, sal)
				light_pool(h + _lift(), 90.0, Color(colors[0], 1.0), 0.8 * sal)
				_tails(h, run_dir, colors, sal, t)


func _rings(run: Dictionary, c: Vector2, r: float, live: Array, colors: Array, al: float, t: int, near: bool) -> void:
	var lift := _lift()
	# The true knives (the projectiles) and two more wheels of phantom knives turning the other way.
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - lift
		if (h.y + lift.y >= c.y) != near:
			continue
		var tangent := (h - (c - lift)).orthogonal().normalized()
		drop_shadow(h + lift, lift.y, 8.0, al)
		knife(h + tangent * KNIFE_LENGTH * 0.5, tangent, KNIFE_LENGTH * scale_of(run), colors, al, true)
	for w in [0, 2]:
		var rr := r * float(WHEELS[w])
		var turn := t * 0.05 * (1.0 if w == 0 else -0.7)
		var height := lift * (1.4 if w == 0 else 0.7)
		for n in count(WHEEL_KNIVES):
			var ang := TAU * n / WHEEL_KNIVES + turn
			if orbit_near(ang) != near:
				continue
			var at := ground(c, Vector2.from_angle(ang) * rr) - height
			drop_shadow(at + height, height.y, 7.0, al)
			var tangent := ground(Vector2.ZERO, Vector2.from_angle(ang + PI * 0.5 * (1.0 if w == 0 else -1.0))).normalized()
			knife(at, tangent, KNIFE_LENGTH * 0.8 * orbit_scale(ang), colors, al * 0.85 * (1.0 if near else DIM_FAR), false)


func _tornado(run: Dictionary, c: Vector2, r: float, live: Array, colors: Array, al: float, t: int, near: bool) -> void:
	if not near:
		drop_shadow(c, FUNNEL_HEIGHT * 0.5, r * 1.1, al)
		var top := c - Vector2(0, FUNNEL_HEIGHT + ArenaView.RIG.shoulder_height * 0.5)
		var base_r := r * 0.5
		var top_r := r * FUNNEL_OPEN
		var funnel := PackedVector2Array([c + Vector2(-base_r, 0), top + Vector2(-top_r, 0), top + Vector2(top_r, 0), c + Vector2(base_r, 0)])
		v.draw_colored_polygon(funnel, Color(shade_tone(Color(colors[1], 1.0)), 0.4 * al))
		v.draw_polyline(PackedVector2Array([funnel[0], funnel[1]]), Color(lit_tone(Color(colors[0], 1.0)), 0.85 * al), 5.0)
		v.draw_polyline(PackedVector2Array([funnel[3], funnel[2]]), Color(shade_tone(Color(colors[1], 1.0)), 0.85 * al), 5.0)
	# Tiers of knives spiralling up, each wider, the whole leaning a little as it turns.
	for k in TIERS:
		var u := float(k) / (TIERS - 1)
		var rr := r * (0.5 + (FUNNEL_OPEN - 0.5) * u)
		var hc := c - Vector2(0, FUNNEL_HEIGHT * u + ArenaView.RIG.shoulder_height * 0.5) + Vector2(sin(t * 0.07) * 10.0 * u, 0)
		var turn := t * (0.12 + 0.04 * k)
		solid_loop(hc, rr, rr * LOOP_FLAT, 0.0, 8.0, Color(colors[1], 1.0), 0.7 * al, RING_PART_NEAR if near else RING_PART_FAR)
		for n in count(TIER_KNIVES):
			var ang := TAU * n / TIER_KNIVES + turn
			if orbit_near(ang) != near:
				continue
			var at := hc + Vector2(cos(ang) * rr, sin(ang) * rr * 0.3)
			var tangent := Vector2(-sin(ang), cos(ang) * 0.3).normalized()
			knife(at, tangent, KNIFE_LENGTH * (0.7 + 0.3 * u), colors, al * (0.6 + 0.4 * (sin(ang) * 0.5 + 0.5)), false)
	for p in live:
		var h := to_screen((p as ProjectileState).pos) - _lift()
		if (h.y + _lift().y >= c.y) != near:
			continue
		var tangent := (h - (c - _lift())).orthogonal().normalized()
		drop_shadow(h + _lift(), _lift().y, 8.0, al)
		knife(h + tangent * KNIFE_LENGTH * 0.5, tangent, KNIFE_LENGTH * scale_of(run), colors, al, true)


func _floor(run: Dictionary, al: float) -> void:
	var live := shots(run)
	var share := _live_share(run, live)
	var colors: Array = run.colors
	var c := _caster_feet(run)
	var r := _orbit_r(run)
	var t := run_tick(run)
	var a: ActionData = run.action
	var p := ease_out(float(int(run.at) + 1) / a.startup) if not ended(run) else 1.0
	var sal := al * maxf(share, 0.0 if ended(run) else p)
	if sal <= 0.01:
		return
	match kind(run):
		&"rings":
			for w in WHEELS.size():
				solid_ring(c, r * float(WHEELS[w]) * p, RING_W, Color(colors[0], 1.0), 0.6 * sal)
		&"tornado":
			wash(c, r * 1.2, Color(colors[0], 0.14 * sal))
			for n in 3:
				solid_ring(c, r * (0.5 + 0.3 * n) * p, RING_W, Color(colors[1], 1.0), 0.7 * sal)
		&"reap":
			solid_ring(c, r, RING_W, Color(colors[0], 1.0), 0.6 * sal)
			_sheaves(run, c, r, live, colors, sal)
		&"fox":
			wash(c, r * 1.1, Color(colors[0], 0.16 * sal))
			solid_ring(c, r, 3.0, Color(colors[0], 1.0), 0.8 * sal)
			for n in 9:
				var at := ground(c, Vector2.from_angle(TAU * n / 9.0 + t * 0.02) * r)
				_wisp(at - Vector2(0, 6), 7.0, colors, sal, t + n * 5)


## Sheaves standing in a ring; one lies cut once a crescent has swept past it.
func _sheaves(run: Dictionary, c: Vector2, r: float, live: Array, colors: Array, al: float) -> void:
	var cut_until: float = run.get("cut", 0.0)
	var since := run_tick(run) - (run.action as ActionData).startup
	if since > 0 and not live.is_empty():
		cut_until = minf(float(SHEAVES), float(since) / 10.0)
		run.cut = cut_until
	var straw: Color = style().grace_pale
	for n in count(SHEAVES):
		var ang := TAU * n / SHEAVES
		var foot := ground(c, Vector2.from_angle(ang) * r * SHEAF_RING)
		if float(n) < cut_until:
			rod(foot, foot + Vector2(SHEAF_HEIGHT * 0.8, -4.0), Color(straw, 0.8 * al), 4.0)
			continue
		cast(foot, 5.0, SHEAF_HEIGHT, al)
		for s in [-1.0, 0.0, 1.0]:
			var top := foot + Vector2(float(s) * 7.0 + sin(v.sim.tick * 0.08 + n) * 3.0, -SHEAF_HEIGHT)
			rod(foot, top, Color(straw, al), 2.5)
			solid_ball(top, 3.5, Color(style().grace, al), 1.0, false)
		rod(foot + Vector2(-5, -SHEAF_HEIGHT * 0.4), foot + Vector2(5, -SHEAF_HEIGHT * 0.4), Color(colors[0], al), 3.0)


func _wisp(at: Vector2, s: float, colors: Array, al: float, seed: int) -> void:
	var sway := sin(seed * 0.4) * s * 0.3
	solid_spike(at, s * 1.7, s, Color(colors[0], al), 1.0, sway)
	solid_ball(at - Vector2(0, s * 0.3), s * 0.28, Color(colors[1], al), 1.0, false)


func _tails(h: Vector2, run_dir: Vector2, colors: Array, al: float, t: int) -> void:
	var back := -run_dir
	var dx := 1.0 if run_dir.x >= 0.0 else -1.0
	var rump := h + Vector2(-dx * FOX_SIZE * 0.55, -FOX_SIZE * 0.2)
	var fur := Color(colors[0], 1.0)
	for n in TAILS:
		var spread := (float(n) / (TAILS - 1) - 0.5) * TAIL_FAN
		var lash := sin(t * 0.25 + n * 0.8) * 0.2
		var d := (back + Vector2(0, -0.35)).normalized().rotated(spread + lash)
		var tip := rump + d * TAIL_LENGTH * (0.8 + 0.2 * noise(n, 3))
		fox_tail(rump, tip, sin(t * 0.2 + n) * 14.0, TAIL_W, fur.lerp(Color(colors[1], 1.0), 0.15 * (n % 2)), Color(colors[1], 1.0), al)
	wolf_solid(h, FOX_SIZE, dx, fur, Color(colors[1], 1.0), al, sin(t * 0.5) * FOX_SIZE * 0.2)
