extends HuntStage
## Point-blank flurries that end on one heavy blow (Thousand Knives and its finisher, Frost Flurry and its
## Shattering Stab, Frozen Waltz's three steps). Thousand Knives: a stream of knives pours from the hand into
## the prey, spent knives heap at its feet; the finisher throws one great spinning knife through it. Frost
## Flurry: each stab grows an ice crystal standing round the prey, facet by facet; the Shattering Stab bursts
## it into shards that lie on the floor. Frozen Waltz: each step leaves a frosted footprint and sweeps a ribbon
## of ice round the dancer; the finale blooms a frozen rose on the floor.
## Spaces: the heap, the shards, footprints and the rose on the floor; the crystal standing on the prey's
## floor with a shadow, drawn translucent over it; the stream and thrown knife at chest height.

const LOOK := &"hunt_flurry"
const AFTER_TICKS := 120
## Thousand Knives: knives in the stream, a knife's length, the heap's most, the great knife's size.
const STREAM := 12
const KNIFE_LENGTH := 90.0
const FLASH_R := 56.0
const HEAP_MAX := 14
const GREAT_KNIFE := 170.0
const THROW_TICKS := 12
const THROW_PAST := 220.0
## Frost Flurry: crystal facets (one a hit), the crystal's height and width; shards when it breaks.
const FACETS := 6
const CRYSTAL_HEIGHT := 190.0
const CRYSTAL_WIDTH := 130.0
const SHARDS := 9
const BURST_SHARDS := 12
const BURST_REACH := 125.0
const BURST_LIFT := 70.0
const BURST_LEN := 60.0
const SHATTER_TICKS := 14
## Frozen Waltz: the ribbon's radius and sweep; the rose's radius and petals.
const RIBBON := 120.0
const RIBBON_SWEEP := 3.6
const ROSE := 120.0
const PETALS := 7
const PLATE_H := 3.0
const RIBBON_SAG := 4.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.steps = []
	run.finish_tick = -1


func _lift() -> Vector2:
	return Vector2(0, ArenaView.RIG.shoulder_height)


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


## Hits landed so far in the flurry (the head's rehits).
func _stabs(run: Dictionary) -> int:
	if part(run) > 0 or ended(run):
		return 99
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	return 0 if since < 0 else since / maxi(a.rehit_interval, 1) + 1


## The finisher began (sim tick), -1 before.
func _finish(run: Dictionary) -> int:
	var last := (run.chain as Array).size() - 1
	if int(run.finish_tick) < 0 and part(run) == last and last > 0 and not ended(run):
		var a: ActionData = run.action
		if int(run.at) >= a.startup:
			run.finish_tick = v.sim.tick
	return int(run.finish_tick)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)
	reach_mark(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	var fin := _finish(run)
	match kind(run):
		&"knives":
			if part(run) == 0 and not ended(run) and _stabs(run) > 0:
				var hand := to_screen(run.pos) - _lift()
				var target := chest(prey)
				for n in count(STREAM):
					var u := fposmod(float(v.sim.tick) / 5.0 + float(n) / STREAM, 1.0)
					var off := Vector2(0, (noise(n, 5) - 0.5) * 44.0)
					var at := hand.lerp(target, u) + off * (1.0 - u)
					bold_trail(at, (target - hand).normalized(), minf(KNIFE_LENGTH * 1.4, hand.distance_to(at) + TRAIL_PAD), 12.0, colors, 0.7 * al)
					knife(at, (target - hand).normalized(), minf(KNIFE_LENGTH, hand.distance_to(at) + TRAIL_PAD), colors, al, true)
				impact(target, prey, mark_r(run, FLASH_R), colors, al, fposmod(float(v.sim.tick) / 8.0, 1.0), 1)
			if fin >= 0:
				var u := clampf(float(v.sim.tick - fin) / THROW_TICKS, 0.0, 1.0)
				if u < 1.0:
					var d := _dir(run)
					var me := to_screen(run.pos) - _lift()
					var at := me.lerp(chest(prey) + d * minf(THROW_PAST, MARK_SLACK), ease_out(u))
					drop_shadow(at + _lift(), _lift().y, 20.0, al)
					bold_trail(at, d, minf(260.0, me.distance_to(at) + TRAIL_PAD), 40.0, colors, al * (1.0 - u))
					knife(at, d.rotated(u * 10.0), GREAT_KNIFE, colors, al, true)
		&"frost":
			_crystal(run, al)
			if fin >= 0:
				var u := clampf(float(v.sim.tick - fin) / SHATTER_TICKS, 0.0, 1.0)
				if u < 1.0:
					_ice_burst(run, prey, colors, u, al)
					impact(chest(prey), prey, mark_r(run, FLASH_R * 1.4), colors, al, u, 5)
		&"waltz":
			_waltz_air(run, colors, al)


## Ice shards bursting from the prey's chest in a tight ring, all icy (u 0 to 1); at 1 they lie on the floor.
func _ice_burst(run: Dictionary, prey: Vector2, colors: Array, u: float, al: float) -> void:
	var ice := Color(colors[0], 1.0)
	var e := ease_out(u)
	for k in BURST_SHARDS:
		var ang := TAU * (k + 0.5) / BURST_SHARDS + 0.3
		var dir := Vector2.from_angle(ang)
		var reach := mark_w(run, BURST_REACH) * (0.7 + 0.3 * noise(k, 61))
		var up := sin(PI * minf(u, 1.0)) * BURST_LIFT * (0.5 + 0.5 * noise(k, 63))
		var at := ground(prey, dir * reach * (0.25 + 0.75 * e)) - Vector2(0, up + (1.0 - u) * CHEST_LIFT)
		var d2 := Vector2(dir.x, dir.y * (ArenaView.Y_SCALE if u >= 1.0 else 0.7)).normalized()
		var len := BURST_LEN * (0.8 + 0.5 * noise(k, 65))
		if u < 1.0:
			cast(ground(prey, dir * reach * (0.25 + 0.75 * e)), 8.0, 30.0, al * 0.6)
		solid_blade(at - d2 * len * 0.5, at + d2 * len * 0.5, len * 0.42, Color(lit_tone(ice), al))


## The crystal round the prey (drawn over it, translucent: it encases the prey), facet by facet with the stabs.
func _crystal(run: Dictionary, al: float) -> void:
	if kind(run) != &"frost" or _finish(run) >= 0:
		return
	var n := mini(_stabs(run), FACETS)
	if n <= 0:
		return
	var colors: Array = run.colors
	var prey := prey_feet(run)
	for k in n:
		var ang := -PI * 0.5 + (float(k) / (FACETS - 1) - 0.5) * 2.2
		var h := CRYSTAL_HEIGHT * (0.6 + 0.4 * noise(k, 9)) * (1.0 if k % 2 == 0 else 0.8)
		var foot := prey + Vector2((float(k) / (FACETS - 1) - 0.5) * mark_w(run, CRYSTAL_WIDTH), 0)
		var tip := Vector2.from_angle(ang) * h
		cast(foot, 12.0, h * absf(tip.y) / h, al)
		var crystal := Color(colors[0], 0.85 * al).lerp(Color(colors[1], al), 0.25)
		solid_spike(foot, absf(tip.y), 46.0, crystal, 1.0, tip.x)
		impact(chest(prey), prey, mark_r(run, FLASH_R * 0.7), colors, al, 0.6, k)


func _waltz_air(run: Dictionary, colors: Array, al: float) -> void:
	if ended(run):
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var me := to_screen(run.pos)
	# Each step: a ribbon of ice swept round the dancer through the step's active frames.
	var u := clampf(float(at - a.startup + 3) / maxf(a.active + 3, 1.0), 0.0, 1.0)
	if u <= 0.0 or u >= 1.0 and at > a.startup + a.active + 6:
		return
	var d := _dir(run).angle()
	var turn := d - RIBBON_SWEEP * 0.5 + float(part(run)) * 0.9 * (1.0 if part(run) % 2 == 0 else -1.0)
	var r := minf(RIBBON * scale_of(run) * (1.0 + 0.2 * part(run)), hit_radius(run, RIBBON))
	var pts := PackedVector2Array()
	for n in 15:
		var ang := turn + RIBBON_SWEEP * u * float(n) / 14.0
		pts.append(ground(me, Vector2.from_angle(ang) * r) - _lift() * (0.6 + 0.4 * float(n) / 14.0))
	var floor_pts := PackedVector2Array()
	for n in pts.size():
		floor_pts.append(pts[n] + Vector2(0, _lift().y * (0.6 + 0.4 * float(n) / 14.0)))
	v.draw_polyline(floor_pts, Color(style().ink, 0.3 * al * style().shadow_alpha), 22.0)
	var ice := Color(colors[0], al)
	v.draw_polyline(_shift(pts, Vector2(0, RIBBON_SAG)), shade_tone(ice), 22.0)
	band_polyline(pts, ice, 22.0, 3.0, 0.8)
	v.draw_polyline(_shift(pts, Vector2(0, -RIBBON_SAG * 0.5)), Color(lit_tone(ice), 0.9 * al), 6.0)
	solid_ball(pts[pts.size() - 1], 12.0, Color(colors[1], 1.0), al, false)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	match kind(run):
		&"knives":
			var n := mini(_stabs(run), count(HEAP_MAX))
			for k in n:
				var at := scatter(prey, mark_w(run, 60.0), run, k, 0.1)
				var d := Vector2.from_angle(TAU * noise(k, 21))
				knife(at + Vector2(d.x, d.y * ArenaView.Y_SCALE) * 10.0, Vector2(d.x, d.y * ArenaView.Y_SCALE), KNIFE_LENGTH * 0.8, colors, al * 0.9, false)
			light_pool(prey, mark_w(run, 80.0), Color(colors[0], 1.0), 0.6 * al)
		&"frost":
			if _finish(run) >= 0 and (ended(run) or v.sim.tick - _finish(run) >= SHATTER_TICKS):
				_ice_burst(run, prey, colors, 1.0, al)
		&"waltz":
			var steps: Array = run.steps
			if not ended(run):
				var key := part(run)
				if not steps.any(func(s): return int(s[0]) == key):
					steps.append([key, run.pos])
			for s in steps:
				var foot := to_screen(s[1])
				floor_plate(foot, 30.0, 30.0 * ArenaView.Y_SCALE, PLATE_H, Color(colors[0], 1.0), 0.6 * al)
				floor_plate(foot, 6.0, 9.0 * ArenaView.Y_SCALE, PLATE_H, Color(colors[1], 1.0), al)
			var fin := _finish(run)
			if fin >= 0 or ended(run):
				var bloom := ease_out(float(v.sim.tick - fin + 1) / 10.0) if fin >= 0 else 1.0
				_rose(prey, mark_r(run, ROSE * scale_of(run)) * bloom, colors, al)


## A frozen rose on the floor: two whorls of pointed petals and a heart, squashed.
func _rose(c: Vector2, r: float, colors: Array, al: float) -> void:
	if r < 2.0:
		return
	for whorl in 2:
		var rr := r * (1.0 - 0.4 * whorl)
		for n in PETALS:
			var ang := TAU * (n + 0.5 * whorl) / PETALS
			var d := Vector2.from_angle(ang)
			var s := d.orthogonal()
			var pts := PackedVector2Array([ground(c, d * rr * 0.2 + s * rr * 0.18), ground(c, d * rr),
				ground(c, d * rr * 0.2 - s * rr * 0.18)])
			inked_thick(pts, Color(colors[whorl], al), 3.0)
			if whorl == 0:
				solid_spike(ground(c, d * rr * 0.7), r * 0.35, r * 0.18, Color(colors[1], 0.9 * al), 1.0, 0.0)
	floor_plate(c, r * 0.18, r * 0.18 * ArenaView.Y_SCALE, PLATE_H, Color(colors[1], 1.0), al)
