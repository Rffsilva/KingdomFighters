extends HuntStage
## The Ranger's and Assassin's rushes, vaults and blinks (Afterimage Strike, Assassinate, Falcon Dive, Izuna
## Drop, Knifepoint Rush, Lunge, Moment of the Hunt, Reaper's Waltz, Scythe Vault, both Shadow Steps, Tempest
## Step, Thousand Cuts, Vaulting Shot, Rolling Volley, Wraith Thrust): the hunter's path is kept tick by tick and
## the variant's `kind` marks it differently. Spaces: the path line and cut marks on the floor (squashed),
## afterimages and figures standing on the path with feet, vault arcs and wings in the air above a floor
## point, cuts standing at the prey's chest.

const LOOK := &"hunt_sp_dash"
const AFTER_TICKS := 40
const STREAK_WIDTH := 10.0
const IMAGE_EVERY := 5
const IMAGE_LIFE := 18
const IMAGE_HEIGHT := 56.0
const ARC_HEIGHT := 46.0
const CUT_LENGTH := 30.0
const CUTS := 7
const HIT_TICKS := 30
const PUFF_RADIUS := 20.0
const FOOT_EVERY := 6
const WHEEL_RADIUS := 34.0
const ZIG := 22.0


func after_ticks() -> int:
	return AFTER_TICKS


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.45 * yield_share()), "every": 2, "most": 5, "life": 12}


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
	# The path on the floor: a bold line while the move runs.
	if path.size() > 1 and not ended(run):
		var tail := to_screen(path[maxi(0, path.size() - 24)])
		band_line(tail, to, Color(colors[1], 0.5 * al), 5.0, 2.0, 0.4)
	match kind_of:
		&"foot":
			for n in range(0, path.size(), FOOT_EVERY):
				var u := 1.0 - clampf(float(_t(run) - n) / (IMAGE_LIFE * 2.0), 0.0, 1.0)
				var at := to_screen(path[n])
				if u > 0.0:
					v.draw_colored_polygon(floor_disc(at, 6.0, 4), Color(colors[0], 0.8 * u * al))
		&"clock", &"moment":
			floor_arc(to, 40.0, 0.0, TAU, Color(colors[0], 0.7 * al), 3.0)
			var hand := _t(run) * 0.05
			band_line(to, ground(to, Vector2.from_angle(hand) * 34.0), Color(colors[1], al), 3.0)
		&"puffs":
			if not ended(run):
				floor_arc(from, PUFF_RADIUS * 1.2, 0.0, TAU, Color(colors[0], 0.6 * al), 3.0)
	if int(run.hit_tick) >= 0 and kind_of == &"tempest":
		var prey := to_screen(run.hit_pos)
		for n in 3:
			var ang := PI * (0.15 + 0.3 * n)
			var dv := ground(Vector2.ZERO, Vector2.from_angle(ang)) * ZIG * 1.6
			band_line(prey - dv, prey + dv, Color(colors[n % 2], 0.7 * al), 3.0)
	if kind_of == &"waltz" and not ended(run) and a != null:
		var spin := _t(run) * 0.5
		floor_arc(to, WHEEL_RADIUS, spin, spin + 2.4, Color(colors[0], 0.8 * al), 5.0)


func draw_over(_run: Dictionary, _f: FighterState, _feet: Vector2, _al: float) -> void:
	pass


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
	var hit_age := v.sim.tick - int(run.hit_tick) if int(run.hit_tick) >= 0 else -1
	var prey := chest(to_screen(run.hit_pos)) if int(run.hit_tick) >= 0 else chest(prey_feet(run))
	match kind_of:
		&"images", &"moment":
			var step := IMAGE_EVERY if kind_of == &"images" else IMAGE_EVERY + 3
			for n in range(0, path.size(), step):
				var u := 1.0 - clampf(float(t - n) / (IMAGE_LIFE * (1.0 if kind_of == &"images" else 2.0)), 0.0, 1.0)
				if u > 0.0 and n > 0:
					var at := to_screen(path[n])
					shadow(at, 12.0, al * u)
					silhouette(at, IMAGE_HEIGHT, Color(style().void_color, 0.55 * u * al), Color(colors[0], u * al), 0.2)
		&"puffs":
			for end_pt in [run.origin, run.pos]:
				var at := to_screen(end_pt)
				for n in 4:
					var c := at + Vector2(noise(n, 1) - 0.5, noise(n, 2) * 0.5 - 0.6) * PUFF_RADIUS * 2.0
					facet(c, PUFF_RADIUS * (0.5 + 0.4 * noise(n, 3)), Color(style().void_color, 0.55 * al))
		&"vault", &"falcon", &"pole":
			var from := to_screen(run.origin)
			var to := to_screen(run.pos)
			var pts := PackedVector2Array()
			for n in 11:
				pts.append(lob(from, to, float(n) / 10.0, ARC_HEIGHT) - Vector2(0, 24))
			band_polyline(pts, Color(colors[0], 0.8 * al), 3.0)
			var apex := lob(from, to, 0.5, ARC_HEIGHT) - Vector2(0, 24)
			shadow(from.lerp(to, 0.5) , 14.0, al, 0.4)
			if kind_of == &"falcon":
				for s in [-1.0, 1.0]:
					v._inked(PackedVector2Array([apex, apex + Vector2(24.0 * s, -10), apex + Vector2(34.0 * s, 4), apex + Vector2(12.0 * s, 4)]),
						Color(colors[0], al), 2.0)
			elif kind_of == &"pole":
				var plant := from.lerp(to, 0.5)
				band_line(plant, apex, Color(style().wood_light, al), 4.0, 3.0, 0.85)
	match kind_of:
		&"strike", &"thrust", &"wraith":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var reach: float = {&"thrust": 80.0, &"wraith": 130.0}.get(kind_of, 44.0)
				var from := prey - d * reach
				streak(prey, d, reach * 1.2, 9.0, Color(colors[1], 0.7 * fade * al))
				knife(prey, d, CUT_LENGTH * (1.6 if kind_of != &"strike" else 1.0), colors, fade * al, false)
		&"cuts":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				for n in count(CUTS):
					var ang := (noise(n, int(run.seed)) - 0.5) * 2.4 + PI * 0.25
					var off := Vector2(noise(n, 4) - 0.5, noise(n, 5) - 0.5) * 24.0
					var dv := Vector2.from_angle(ang) * CUT_LENGTH * (0.6 + 0.6 * noise(n, 6))
					band_line(prey + off - dv, prey + off + dv, Color(colors[n % 2], fade * al), 2.5)
		&"stab":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var feet := prey + Vector2(0, 26)
				var back := feet - d * 30.0
				silhouette(back, IMAGE_HEIGHT, Color(style().void_color, 0.7 * fade * al), Color(colors[0], fade * al), 0.0)
				stuck(prey + Vector2(0, 8), 0.0, 50.0, colors, fade * al, &"needle")
		&"slam":
			if hit_age >= 0 and hit_age < HIT_TICKS:
				var fade := 1.0 - float(hit_age) / HIT_TICKS
				var feet := prey + Vector2(0, 26)
				for n in 6:
					var dv := ground(Vector2.ZERO, Vector2.from_angle(TAU * n / 6.0 + 0.3)) * 38.0
					band_line(feet + dv * 0.3, feet + dv, Color(colors[n % 2], fade * al), 3.0)
		&"volley":
			if not ended(run) and t >= a.startup:
				for n in 3:
					var at := to_screen(run.pos) - lift + d * (16.0 + 18.0 * n)
					arrow(at, d, 36.0, colors, al * (1.0 - 0.2 * n), 2.5)
		&"waltz":
			if not ended(run):
				var spin := t * 0.5
				var me := to_screen(run.pos)
				var c := me - Vector2(0, 30)
				v._inked(lune(c, WHEEL_RADIUS, Vector2.from_angle(spin), 0.28), Color(colors[0], 0.8 * al), 2.0)
