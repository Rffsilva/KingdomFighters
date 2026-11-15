extends HuntStage
## The Ranger's and Assassin's rushes, vaults and blinks (Afterimage Strike, Assassinate, Falcon Dive, Izuna
## Drop, Knifepoint Rush, Lunge, Moment of the Hunt, Reaper's Waltz, Scythe Vault, both Shadow Steps, Tempest
## Step, Thousand Cuts, Vaulting Shot, Rolling Volley, Wraith Thrust): the hunter's path is kept tick by tick and
## the variant's `kind` marks it differently. Spaces: the path line and cut marks on the floor (squashed),
## afterimages and figures standing on the path with feet, vault arcs and wings in the air above a floor
## point, cuts standing at the prey's chest.

const LOOK := &"hunt_sp_dash"
const AFTER_TICKS := 40
const STREAK_WIDTH := 16.0
const IMAGE_EVERY := 5
const IMAGE_LIFE := 28
const IMAGE_HEIGHT := 96.0
## How much of the run's colour the dark afterimage figures take.
const FIG_TINT := 0.16
## Ticks a vault's streak takes to fade once the move is over.
const ARC_FADE := 12.0
const ARC_HEIGHT := 90.0
const FLASH_R := 48.0
const PATH_W := 30.0
const PATH_LEN := 240.0
const BIRD_SPAN := 210.0
## Wing span px per unit of the creature kit's size, and the flap (cycles a tick).
const BIRD_SPAN_PER_SIZE := 92.0
const BIRD_FLAP := 0.12
## The falcon rides this far above the arc, clear of the fighters' health bars (px).
const BIRD_LIFT := 34.0
## How much of that lift the falcon sheds by the time it reaches the prey (a share): it stoops onto it.
const FALCON_DIVE_DROP := 0.7
const SCYTHE_R := 70.0
const VOLLEY_LEN := 120.0
const CUT_LENGTH := 96.0
const CUTS := 16
const CUT_THICK := 26.0
const HIT_TICKS := 56
## The dash lane: a dark bold blur from where the hunter left to where it ended that stays and fades this many ticks.
const LANE_FADE := 44.0
const LANE_W := 46.0
const LANE_LINES := 5
const LANE_LIFT := 28.0
## The finishing flash at the prey and the crossing slashes in it.
const END_FLASH := 92.0
const X_LEN := 150.0
const FAN_SPREAD := 0.42
const FAN_NEAR := 50.0
const FAN_FAR := 140.0
const FAN_FLY := 12.0
const X_W := 22.0
const SWIRL_R := 96.0
const SWIRL_W := 9.0
const SWIRL_TURN := 0.22
const PUFF_RADIUS := 44.0
## Izuna Drop: the landing cloud's size, how high it rises off the floor and its opacity (low, clear of the health bars).
const SLAM_CLOUD := 42.0
const SLAM_RISE := 2.0
const SLAM_CLOUD_ALPHA := 0.5
const FOOT_EVERY := 6
const WHEEL_RADIUS := 70.0
const ZIG := 22.0
const RING_W := 3.5
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const WING_DEPTH := 3.0


func after_ticks() -> int:
	return AFTER_TICKS


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.8 * yield_share()), "every": 2, "most": 7, "life": 16}


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.path = []


func _track(run: Dictionary) -> Array:
	var path: Array = run.path
	if not ended(run):
		var at := int(run.at)
		while path.size() <= at:
			path.append(run.pos)
	return path


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func _t(run: Dictionary) -> int:
	var path := _track(run)
	return int(run.at) if not ended(run) else path.size() + since_end(run)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var path := _track(run)
	var colors: Array = run.colors
	var a: ActionData = run.action
	var kind_of := kind(run)
	var from := to_screen(run.origin)
	var to := to_screen(run.pos)
	reach_mark(run, al)
	move_streak(run, al)
	# The path on the floor: a bold line while the move runs.
	if path.size() > 1 and not ended(run):
		var tail := to_screen(path[maxi(0, path.size() - 24)])
		band_line(tail, to, Color(colors[1], 0.9 * al), 16.0, 3.0, 0.5)
		if tail.distance_to(to) > 4.0:
			bold_trail(to, (to - tail).normalized(), minf(tail.distance_to(to) + 40.0, PATH_LEN), PATH_W, colors, 0.8 * al)
	match kind_of:
		&"foot":
			for n in range(0, path.size(), FOOT_EVERY):
				var u := 1.0 - clampf(float(_t(run) - n) / (IMAGE_LIFE * 2.0), 0.0, 1.0)
				var at := to_screen(path[n])
				if u > 0.0:
					floor_plate(at, 16.0, 16.0 * ArenaView.Y_SCALE, 3.0, Color(colors[0], 1.0), 0.9 * u * al)
		&"clock", &"moment":
			solid_ring(to, mark_r(run, 70.0), RING_W * 1.6, Color(colors[0], 1.0), 0.95 * al)
			light_pool(to, mark_r(run, 90.0), Color(colors[0], 1.0), al)
			var hand := _t(run) * 0.05
			floor_crack(PackedVector2Array([to, ground(to, Vector2.from_angle(hand) * mark_r(run, 60.0))]), 7.0, MARK_DEPTH, Color(colors[1], 1.0), al, MARK_GLOW)
		&"puffs":
			if not ended(run):
				solid_ring(from, PUFF_RADIUS * 1.3, RING_W * 1.5, Color(colors[0], 1.0), 0.9 * al)
				light_pool(from, PUFF_RADIUS * 1.6, Color(colors[0], 1.0), 0.8 * al)
	if int(run.hit_tick) >= 0 and kind_of == &"tempest":
		var prey := to_screen(run.hit_pos)
		var swirl_age := float(v.sim.tick - int(run.hit_tick))
		var swirl_fade := 1.0 - clampf(swirl_age / (HIT_TICKS * 1.2), 0.0, 1.0)
		light_pool(prey, mark_r(run, SWIRL_R) * 1.6, Color(colors[0], 1.0), al * swirl_fade)
		for n in 4:
			var a0 := swirl_age * SWIRL_TURN + n * TAU / 4.0
			floor_arc(prey, mark_r(run, SWIRL_R) * (0.5 + 0.17 * n), a0, a0 + 3.2, Color(lit_tone(Color(colors[n % 2], 1.0)), 0.95 * al * swirl_fade), SWIRL_W, 4.0)
		for n in 3:
			var ang := PI * (0.15 + 0.3 * n)
			var dv := ground(Vector2.ZERO, Vector2.from_angle(ang)) * mark_w(run, ZIG * 1.6)
			floor_crack(PackedVector2Array([prey - dv, prey + dv]), 8.0, MARK_DEPTH, Color(colors[n % 2], 1.0), al, MARK_GLOW)
	if kind_of == &"waltz" and not ended(run) and a != null:
		var spin := _t(run) * 0.5
		solid_ring(to, mark_r(run, WHEEL_RADIUS), RING_W + 1.0, Color(colors[0], 1.0), 0.8 * al)


func draw_over(_run: Dictionary, _f: FighterState, _feet: Vector2, _al: float) -> void:
	pass


## The dash lane: a bold dark blur from the origin to where the run ended, fading out after it.
func _lane(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var from := to_screen(run.origin) - Vector2(0, LANE_LIFT)
	var to := to_screen(run.pos) - Vector2(0, LANE_LIFT)
	var span := from.distance_to(to)
	if span < 12.0:
		return
	var fade := 1.0 - clampf(float(since_end(run)) / LANE_FADE, 0.0, 1.0) if ended(run) else 1.0
	var d := (to - from) / span
	var side := d.orthogonal()
	var layers := [[1.0, 0.0, Color(style().ink, 0.34 * al * fade)], [0.7, 0.0, Color(colors[1], 0.4 * al * fade)],
		[0.3, 0.0, Color(lit_tone(Color(colors[0], 1.0)), 0.55 * al * fade)]]
	for l in layers:
		var w: float = LANE_W * l[0] * 0.5
		v.draw_colored_polygon(PackedVector2Array([to + side * w, from + side * w * 0.2, from - side * w * 0.2, to - side * w]), l[2])
	for k in LANE_LINES:
		var off := side * LANE_W * (float(k) / (LANE_LINES - 1) - 0.5) * 0.9
		var cut := 0.25 + 0.5 * noise(k, int(run.seed))
		v.draw_line(from.lerp(to, cut * 0.4) + off, to + off, Color(lit_tone(Color(colors[k % 2], 1.0)), 0.9 * al * fade), 2.5)


## The finish: a big flash at the prey and two bold blades crossing in it.
func _finish(run: Dictionary, prey: Vector2, d: Vector2, floor_pt: Vector2, colors: Array, al: float, u: float, seed: int, cross := true) -> void:
	impact(prey, floor_pt, mark_r(run, END_FLASH), colors, al, u, seed)
	if not cross:
		return
	var fade := 1.0 - clampf(u, 0.0, 1.0)
	var grow := 0.6 + 0.4 * ease_out(clampf(u * 3.0, 0.0, 1.0))
	for k in 2:
		var dir := (d.rotated(0.75 if k == 0 else -0.75)).normalized() * mark_w(run, X_LEN * 0.5) * grow
		bold_blade(prey - dir, prey + dir, X_W, colors, fade * al, false)


func draw_air(run: Dictionary, al: float) -> void:
	var path := _track(run)
	if path.is_empty():
		return
	var colors: Array = run.colors
	var d := _dir(run)
	var t := _t(run)
	var a: ActionData = run.action
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var kind_of := kind(run)
	var hit_age := v.sim.tick - int(run.hit_tick) if int(run.hit_tick) >= 0 else (since_end(run) if ended(run) else -1)
	var prey := chest(to_screen(run.hit_pos)) if int(run.hit_tick) >= 0 else (chest(prey_feet(run)) if int(run.target) >= 0 else chest(to_screen(run.pos)) + d * 40.0)
	if kind_of in [&"stab", &"strike", &"thrust", &"wraith", &"cuts", &"tempest", &"volley"]:
		_lane(run, al)
	match kind_of:
		&"images", &"moment", &"foot":
			var step := IMAGE_EVERY if kind_of != &"moment" else IMAGE_EVERY + 3
			for n in range(0, path.size(), step):
				var u := 1.0 - clampf(float(t - n) / (IMAGE_LIFE * (1.0 if kind_of == &"images" else 2.0)), 0.0, 1.0)
				if u > 0.0 and n > 0:
					var at := to_screen(path[n])
					figure(at, IMAGE_HEIGHT, Color(style().void_color.lerp(Color(colors[1], 1.0), FIG_TINT), 0.95 * u * al), Color(lit_tone(Color(colors[0], 1.0)), u * al), 0.5, float(n % 3) - 1.0)
					if kind_of == &"foot" and n % (step * 2) == 0:
						cloud(at - Vector2(0, 20.0), at, PUFF_RADIUS * 0.6, Color(style().void_color, 1.0), 0.6 * u * al, n, 4)
		&"puffs":
			for n in range(0, path.size(), IMAGE_EVERY * 2):
				var u := 1.0 - clampf(float(t - n) / (IMAGE_LIFE * 1.4), 0.0, 1.0)
				if u > 0.0:
					figure(to_screen(path[n]), IMAGE_HEIGHT, Color(style().void_color.lerp(Color(colors[1], 1.0), FIG_TINT), 0.95 * u * al), Color(lit_tone(Color(colors[0], 1.0)), u * al), 0.5, float(n % 3) - 1.0)
			var gone := to_screen(run.origin)
			cloud(gone - Vector2(0, 14.0), gone + Vector2(0, 10.0), PUFF_RADIUS * 0.55, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.2), 1.0), 0.5 * al * (1.0 - clampf(float(t) / (IMAGE_LIFE * 1.4), 0.0, 1.0)), int(run.seed), 5)
		&"vault", &"falcon", &"pole", &"slam":
			var from := to_screen(run.origin)
			var to := to_screen(run.pos)
			var fade_arc := 1.0 - clampf(float(since_end(run)) / ARC_FADE, 0.0, 1.0) if ended(run) else 1.0
			var pts := PackedVector2Array()
			for n in 11:
				pts.append(lob(from, to, float(n) / 10.0, ARC_HEIGHT) - Vector2(0, 24))
			if kind_of != &"vault" and kind_of != &"slam":
				band_polyline(pts, Color(colors[0], 0.9 * al), 12.0)
			else:
				# A thin lit streak (not a staple): the figure leaps along it and fades with it.
				band_polyline(pts, Color(colors[0], 0.55 * al * fade_arc), 5.0)
				var u_now := clampf(float(t) / maxf(float(a.startup + a.active), 1.0), 0.0, 1.0)
				var at_f := lob(from, to, u_now, ARC_HEIGHT)
				var lifted := lob_height(u_now, ARC_HEIGHT)
				if fade_arc > 0.0 and u_now < 1.0 and kind_of == &"vault":
					drop_shadow(from.lerp(to, u_now), lifted + 24.0, 30.0, al * fade_arc)
					figure(at_f, IMAGE_HEIGHT, Color(style().void_color.lerp(Color(colors[1], 1.0), FIG_TINT), 0.95 * al * fade_arc),
						Color(lit_tone(Color(colors[0], 1.0)), al * fade_arc), d.x, sin(u_now * 9.0))
			var apex := lob(from, to, 0.5, ARC_HEIGHT) - Vector2(0, 24)
			if kind_of == &"falcon":
				# The falcon dives along its arc from the caster onto the prey, its floor shadow running under it.
				var fu := clampf(float(t) / maxf(float(a.startup + a.active), 1.0), 0.0, 1.0)
				var fpos := lob(from, to, fu, ARC_HEIGHT) - Vector2(0, 24 + BIRD_LIFT * (1.0 - FALCON_DIVE_DROP * fu))
				var fground := from.lerp(to, fu)
				var fdir := (to - from).x
				StageCreatures.bird(self, fpos, fground, signf(fdir) if absf(fdir) > 1.0 else 1.0, minf(BIRD_SPAN, mark_w(run, BIRD_SPAN * 0.5) * 2.0) / BIRD_SPAN_PER_SIZE, &"falcon",
					Color(colors[0], 1.0), al * (1.0 if not ended(run) else fade_arc), float(t) * BIRD_FLAP)
			elif kind_of == &"pole":
				var plant := from.lerp(to, 0.5)
				rod(plant, apex, Color(style().wood_light, al), 9.0)
				moon_plane(apex + Vector2(0, -6), d, mark_r(run, SCYTHE_R), 0.32, Color(style().arrowhead, al), al, ARC_HEIGHT * 0.5)
				bold_trail(apex, -d, mark_r(run, 160.0), 24.0, colors, 0.7 * al)
	if kind_of == &"vault":
		var fl := flight(run)
		if not fl.is_empty():
			var fd: Vector2 = fl.dir
			bold_trail(fl.head, fd, tail_len(fl, 160.0), 24.0, colors, al)
			arrow(fl.head, fd, tail_len(fl, 110.0), colors, al, 8.0, fl.lift)
	match kind_of:
		&"strike", &"thrust", &"wraith":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var reach: float = {&"thrust": 150.0, &"wraith": 210.0}.get(kind_of, 100.0)
				var from := prey - d * reach
				bold_trail(prey, d, minf(reach * 1.2, to_screen(run.origin).distance_to(prey) + TRAIL_PAD), PATH_W, colors, fade * al)
				impact(prey, prey_feet(run), mark_r(run, FLASH_R), colors, al, 1.0 - fade, int(run.seed))
				knife(prey, d, mark_w(run, CUT_LENGTH) * (1.7 if kind_of != &"strike" else 1.1), colors, fade * al, false)
		&"cuts":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				_finish(run, prey, d, prey_feet(run), colors, al, 1.0 - fade, int(run.seed), false)
				for n in count(CUTS):
					var ang := (noise(n, int(run.seed)) - 0.5) * 2.4 + PI * 0.25
					var off := Vector2(noise(n, 4) - 0.5, noise(n, 5) - 0.5) * mark_w(run, 64.0)
					var dv := Vector2.from_angle(ang) * mark_w(run, CUT_LENGTH) * (0.6 + 0.6 * noise(n, 6))
					cut_crescent(prey + off - dv, prey + off + dv, CUT_THICK, Color(colors[n % 2], 1.0), fade * al)
					v.draw_line(prey + off - dv, prey + off + dv, Color(lit_tone(Color(colors[(n + 1) % 2], 1.0)), fade * al), 3.0)
		&"stab":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var feet := prey + Vector2(0, 26)
				var back := feet - d * 30.0
				figure(back, IMAGE_HEIGHT, Color(style().void_color.lerp(Color(colors[1], 1.0), FIG_TINT), 0.95 * fade * al), Color(lit_tone(Color(colors[0], 1.0)), fade * al), 0.6)
				_finish(run, prey, d, prey_feet(run), colors, al, 1.0 - fade, int(run.seed))
				stuck(prey + Vector2(0, 8), 0.0, 120.0, colors, fade * al, &"needle")
		&"slam":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var feet := prey + Vector2(0, 26)
				impact(prey, prey_feet(run), mark_r(run, FLASH_R * 1.2), colors, al, 1.0 - fade, int(run.seed))
				cloud(feet - Vector2(0, SLAM_RISE), feet + Vector2(0, 8.0), mark_r(run, SLAM_CLOUD) * (1.2 - fade * 0.4), Color(style().bone, 1.0), SLAM_CLOUD_ALPHA * fade * al, int(run.seed), 7)
				for n in 6:
					var dv := ground(Vector2.ZERO, Vector2.from_angle(TAU * n / 6.0 + 0.3)) * mark_r(run, 90.0)
					floor_crack(PackedVector2Array([feet + dv * 0.3, feet + dv]), 9.0, MARK_DEPTH, Color(colors[n % 2], 1.0), fade * al, MARK_GLOW)
		&"volley":
			if not ended(run) and t >= a.startup:
				for n in 3:
					var at := to_screen(run.pos) - lift + d * (16.0 + 18.0 * n)
					bold_trail(at, d, minf(VOLLEY_LEN * 1.5, to_screen(run.origin).distance_to(at) + TRAIL_PAD), 22.0, colors, al * (1.0 - 0.2 * n))
					arrow(at + d * 40.0 * n, d, minf(VOLLEY_LEN, to_screen(run.origin).distance_to(at + d * 40.0 * n) + TRAIL_PAD), colors, al * (1.0 - 0.2 * n), 8.0, lift.y)
					impact(at - d * 20.0, at + lift - d * 20.0, 24.0, colors, al, 0.5, n)
			elif ended(run) and since_end(run) < HIT_TICKS:
				# The roll is over: three arrows fan out of the roll's end, fly and stand in a burst.
				var age := since_end(run)
				var fade := 1.0 - float(age) / HIT_TICKS
				var u := ease_out(clampf(float(age) / FAN_FLY, 0.0, 1.0))
				var root := to_screen(run.pos) - lift * 0.6
				for n in 3:
					var dir := d.rotated((n - 1) * minf(FAN_SPREAD, mark_w(run, FAN_SPREAD * (FAN_NEAR + FAN_FAR)) / (FAN_NEAR + FAN_FAR))).normalized()
					var head := root + dir * (FAN_NEAR + minf(FAN_FAR, maxf(hit_far(run, FAN_FAR) - FAN_NEAR, 0.0)) * u)
					bold_trail(head, dir, VOLLEY_LEN * 1.3 * u, 20.0, colors, al * fade)
					arrow(head, dir, VOLLEY_LEN, colors, al * fade, 9.0, 0.0)
					if u >= 1.0:
						impact(head, head + Vector2(0, lift.y * 0.6), 40.0, colors, al, 1.0 - fade, n)
		&"waltz":
			if not ended(run):
				var spin := t * 0.5
				var me := to_screen(run.pos)
				var c := me - Vector2(0, 30)
				moon_plane(c, Vector2.from_angle(spin), mark_r(run, WHEEL_RADIUS), 0.28, Color(colors[0], 0.85), al, 30.0)
