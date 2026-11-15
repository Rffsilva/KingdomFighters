extends ArcaneStage
## Binding Litany, then Amen: a ring of the chant's words is inked on the floor round the target and closes
## on it; each blow of the flurry throws a word from the caster's hand that turns round the target at chest
## height (behind it and in front of it), holding it; Amen stamps a great cross of text onto the floor under
## the target and raises a cross of light over it for a moment; the inked cross stays on the floor.
## Variant keys: none.

const LOOK := &"arcane_litany"
const AFTER_TICKS := 110
## The target is found within this many px; the floor ring round it (radius, how much wider it starts).
const PREY_PX := 220.0
const RING := 100.0
const RING_WIDE := 0.25
## The ring's centre stands this share of its radius short of the hit's far end.
const RING_PULL := 0.9
## Words thrown: the most at once, their size, flight ticks, their orbit's radius and height.
const WORDS := 8
const WORD := 40.0
const WORD_FLY := 5
const ORBIT := 80.0
const ORBIT_HEIGHT := 40.0
## Amen: the cross's arm length on the floor and standing, the standing cross's life.
const CROSS := 130.0
const STANDING_CROSS := 120.0
const CROSS_TICKS := 60
## The standing cross sorts this many px behind its foot, so the target stands in front of it.
const CROSS_BEHIND := 2.0
## The floor cross's half width and thickness (px).
const CROSS_HALF := 16.0
const CROSS_THICK := 11.0
## The chained circle that stays round the floor cross (radius px, band width px, glow alpha).
const CIRCLE_R := 110.0
const CIRCLE_W := 10.0
const CIRCLE_GLOW := 0.35
## Chains binding the prey: how many, how many links, their size.
const CHAINS := 6
const LINKS := 7
const LINK_R := 8.0
## Chain bands wrapping the prey: how many, their radius, width, rise (px) and rise ticks.
const BANDS := 3
const BAND_R := 30.0
const BAND_W := 8.0
## A floor mark's radius is kept to the hit's half width plus this (px).
const FIT_MARGIN := 24.0
const FIT_FLOOR := 30.0


## `base` px cut to the hit's half width plus FIT_MARGIN.
func _fit(run: Dictionary, base: float) -> float:
	return minf(base, maxf(hit_half(run, base), FIT_FLOOR) + FIT_MARGIN)
const BAND_STEP := 26.0
const BAND_RISE := 14


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	run.target = prey(sim, i, f, PREY_PX)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.target_pos = sim.fighters[run.target].pos if run.target >= 0 else f.pos + Vector2i(dir * 80.0 * CombatSim.UNITS_PER_PX)


func _prey(run: Dictionary) -> Vector2:
	var t := int(run.target)
	var world: Vector2i = run.target_pos
	if t >= 0 and t < v.sim.fighters.size() and int(run.ended) < 0:
		world = v.sim.fighters[t].pos
	return _inside(run, hit_spot_world(run, world))


## The ring's centre pulled back so the ring ends about where the hit does (not a whole ring past it).
func _inside(run: Dictionary, world: Vector2i) -> Vector2:
	if int(hit(run).kind) == HitShape.Kind.NONE:
		return to_screen(world)
	var at := Vector2(world - run.pos) / CombatSim.UNITS_PER_PX
	var dir := hit_dir(run)
	var limit := hit_far(run) - _fit(run, RING) * RING_PULL
	var proj := at.dot(dir)
	if proj > limit:
		at -= dir * (proj - limit)
	return to_screen(run.pos + Vector2i(at * CombatSim.UNITS_PER_PX))


func _amen(run: Dictionary) -> bool:
	return String((run.action as ActionData).id).ends_with("_amen")


## The ring, its words and the floor cross lie at the target, under every fighter.
func draw_floor(run: Dictionary, al: float) -> void:
	var c := _prey(run)
	var colors: Array = run.colors
	var close := clampf(float(run_tick(run)) / 20.0, 0.0, 1.0)
	var r := _fit(run, RING) * (1.0 + RING_WIDE * (1.0 - close))
	if not _amen(run):
		seal_circle(c, r, colors, al, tick(), 0, 0, SEAL_SPIN, 0.16)
		for k in 10:
			floor_glyph(ground(c, Vector2.from_angle(TAU * k / 10.0 - tick() * 0.04) * r * 0.82), 20.0, k, colors[1], al)
	else:
		_floor_cross(run, c, al, clampf(float(int(run.at) + 1) / 4.0, 0.0, 1.0))


func draw_after_floor(run: Dictionary, al: float) -> void:
	if not _amen(run):
		return
	_floor_cross(run, _prey(run) if int(run.hit_tick) < 0 else to_screen(run.hit_pos), al, 1.0)


## The orbiting words and Amen's cross of light stand round the target and sort with every fighter.
func standing(run: Dictionary, al: float) -> void:
	var c := _prey(run)
	var colors: Array = run.colors
	if int(run.ended) >= 0:
		return
	var a: ActionData = run.action
	if not _amen(run):
		var every := maxi(a.rehit_interval, 2)
		var since := int(run.at) - a.startup
		var thrown := clampi(since / every + 1, 0, WORDS) if since >= 0 else 0
		var hand := to_screen(run.pos) - Vector2(0, 40.0)
		var mid := c - Vector2(0, ORBIT_HEIGHT)
		for k in thrown:
			var arrive := k * every
			var fly := clampf(float(since - arrive + 1) / WORD_FLY, 0.0, 1.0)
			var ang := tick() * 0.12 + TAU * k / WORDS
			var spot := mid + Vector2(cos(ang) * _fit(run, ORBIT), sin(ang) * _fit(run, ORBIT) * 0.35)
			var p := hand.lerp(spot, ease_out(fly))
			var foot := to_screen(run.pos).lerp(c + Vector2(0, sin(ang) * _fit(run, ORBIT) * 0.35), ease_out(fly))
			var size := WORD * (1.3 - 0.3 * fly)
			var col: Color = colors[1] if sin(ang) >= 0.0 else colors[0]
			stand(foot, func():
				drop_shadow(foot, foot.y - p.y, size * 0.6, al)
				rune_tablet(p, size * 0.7, k + 11, col, al, ang))
		var chest := c - Vector2(0, ORBIT_HEIGHT)
		for q in CHAINS:
			var ang2 := TAU * (q + 0.5) / CHAINS + 0.3
			var rim := ground(c, Vector2.from_angle(ang2) * _fit(run, RING) * 0.95) - Vector2(0, 8.0)
			var link := rim.lerp(chest, ease_out(clampf(float(int(run.at) - q) / 8.0, 0.0, 1.0)))
			ball_chain(rim, link, LINKS, LINK_R, LINK_R * 0.7, Color(colors[0], 1.0), al)
		var rise := clampf(float(int(run.at) - a.startup) / BAND_RISE, 0.0, 1.0)
		if rise > 0.0:
			for part in [RING_PART_FAR, RING_PART_NEAR]:
				var sort := -CROSS_BEHIND if part == RING_PART_FAR else CROSS_BEHIND
				stand(c + Vector2(0, sort), func():
					for b in BANDS:
						var y := 6.0 + BAND_STEP * b * ease_out(rise)
						var tilt := sin(float(tick()) * 0.1 + b) * 0.12
						solid_loop(c - Vector2(0, y), BAND_R, BAND_R * ArenaView.Y_SCALE * 0.6, tilt, BAND_W, Color(colors[0] if b % 2 == 0 else colors[1], 1.0), al, part))
		return
	# Amen: a cross of light stands over the target for a moment, its foot on the floor cross.
	var u := clampf(float(int(run.at)) / CROSS_TICKS, 0.0, 1.0)
	var h := STANDING_CROSS * ease_out(clampf(float(int(run.at) + 1) / 4.0, 0.0, 1.0))
	var fade := 1.0 - u
	if fade <= 0.0:
		return
	if int(run.at) == 0:
		light(c, 200.0, colors[0])
	stand(c - Vector2(0, CROSS_BEHIND), func():
		light_pool(c, 50.0, colors[0], al * fade)
		cast(c, 10.0, h, al * fade)
		solid_pillar(c, h, 16.0, Color(colors[0], 1.0), al * fade)
		solid_box(c - Vector2(0, h * 0.68 - 7.0), h * 0.6, 12.0, 14.0, Color(colors[0], 1.0), al * fade)
		v.draw_line(c - Vector2(0, h * 0.05), c - Vector2(0, h * 0.95), Color(colors[1], al * fade), 4.0))


## The cross of text on the floor under the target (squashed), `u` how far it is stamped.
func _floor_cross(run: Dictionary, c: Vector2, al: float, u: float) -> void:
	var colors: Array = run.colors
	wash(c, _fit(run, CIRCLE_R) * 1.1, Color(colors[0], CIRCLE_GLOW * al * u))
	solid_ring(c, _fit(run, CIRCLE_R) * u, CIRCLE_W, Color(colors[0], 1.0), al)
	solid_ring(c, _fit(run, CIRCLE_R) * u * 0.8, CIRCLE_W * 0.5, Color(colors[1], 1.0), al * 0.8)
	for q in 8:
		var ang3 := TAU * q / 8.0 + 0.2
		ball_chain(ground(c, Vector2.from_angle(ang3) * _fit(run, CIRCLE_R) * u), ground(c, Vector2.from_angle(ang3 + 0.4) * _fit(run, CIRCLE_R) * u), 3, 5.0, 5.0, Color(colors[1], 1.0), al * 0.9)
	var arm := _fit(run, CROSS) * u
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var reach := arm * (1.4 if d.y > 0.0 else 1.0)
		var n := d.orthogonal() * CROSS_HALF
		thick(PackedVector2Array([ground(c, n), ground(c, d * reach + n), ground(c, d * reach - n), ground(c, -n)]),
			Vector2(0, CROSS_THICK), Color(colors[0], 1.0), al, 3.0)
		var count_n := int(reach / 22.0)
		for k in count_n:
			floor_glyph(ground(c, d * (16.0 + 22.0 * k)), 12.0, k + int(d.x * 3.0 + d.y * 5.0) + 20, colors[1], al)
