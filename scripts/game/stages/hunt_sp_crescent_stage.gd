extends HuntStage
## The Ranger's and Assassin's crescents and ground bursts (Frost Crescent, Moon Fang, Death Sentence, Crescent
## Moon Flash, Shatter, Sand Kick): a crescent flies through the live projectile (frost: a twin with flakes; Moon
## Fang: one long ki comet; Death Sentence: it falls from the sky on the prey with a growing shadow); the Flash
## lays three crossed crescents on the floor where the prey stood; Shatter cracks the floor round the hunter with
## ice shards; Sand Kick fans a dust arc. Spaces: flying crescents upright at shoulder height with a shadow, the
## falling one from the air, the crossed ones flat on the floor (squashed), cracks and shards on the floor.

const LOOK := &"hunt_sp_crescent"
const AFTER_TICKS := 50
const CRESCENT_RADIUS := 70.0
const FLASH_R := 50.0
const TRAIL_W := 40.0
const THICK := 0.3
const COMET_LENGTH := 280.0
const FALL_HEIGHT := 240.0
const FALL_TICKS := 14
const CROSS_RADIUS := 76.0
const CROSS_COUNT := 3
const SAND_GRAINS := 16
const SHATTER_RAYS := 7
const SHATTER_REACH := 125.0
const DUST_PUFFS := 5
const DUST_REACH := 150.0
const BURST_TICKS := 34
## How flat a falling crescent lies (its height share).
const TILT_FALL := 0.7


func after_ticks() -> int:
	return AFTER_TICKS


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func _burst_u(run: Dictionary) -> float:
	var s := v.sim.tick - int(run.hit_tick) if int(run.hit_tick) >= 0 else v.sim.tick - int(run.start) - 8
	return clampf(float(s) / BURST_TICKS, 0.0, 1.0)


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var u := _burst_u(run)
	var d := _dir(run)
	match kind(run):
		&"flash":
			if int(run.hit_tick) >= 0 or ended(run) or since_active(run) >= 0:
				var c := to_screen(run.hit_pos) if int(run.hit_tick) >= 0 else hit_center(run)
				for n in CROSS_COUNT:
					var ang := PI * n / CROSS_COUNT + 0.3
					var dv := Vector2.from_angle(ang)
					moon_flat(c, dv, minf(CROSS_RADIUS * 1.6, hit_radius(run, CROSS_RADIUS)), THICK, Color(colors[n % 2], 0.85), al * (1.0 - u))
		&"shatter":
			if u < 1.0 and not ended(run) or u < 1.0:
				for n in SHATTER_RAYS:
					var ang := TAU * n / SHATTER_RAYS + 0.2
					var tip := ground(feet, Vector2.from_angle(ang) * hit_radius(run, SHATTER_REACH) * ease_out(u))
					var mid := ground(feet, Vector2.from_angle(ang + 0.15) * hit_radius(run, SHATTER_REACH) * 0.5 * ease_out(u))
					floor_crack(PackedVector2Array([feet, mid, tip]), 9.0, 4.0, Color(colors[n % 2], 1.0), al * (1.0 - u * 0.6), 0.8)
				light_pool(feet, hit_radius(run, SHATTER_REACH) * 0.9, Color(colors[0], 1.0), al * (1.0 - u))
				solid_ring(feet, hit_radius(run, SHATTER_REACH) * ease_out(u), 6.0, Color(colors[1], 1.0), al * (1.0 - u))


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var d := _dir(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var kind_of := kind(run)
	for p in shots(run):
		var ps := p as ProjectileState
		var head := to_screen(ps.pos) - lift
		var age := age_of(ps)
		match kind_of:
			&"frost":
				for s in [-1.0, 1.0]:
					var at := head + Vector2(0, 8.0 * s)
					moon_plane(at, d, mark_r(run, CRESCENT_RADIUS) * 0.8, THICK, Color(colors[0], 1.0), al, lift.y - 8.0 * s)
				bold_trail(head, d, minf(COMET_LENGTH * 0.8, tail_len({"head": head, "from": to_screen(run.origin) - lift}, COMET_LENGTH)), TRAIL_W, colors, al)
				snowflake(head - d * minf(90.0, tail_len({"head": head, "from": to_screen(run.origin) - lift}, 90.0)), 22.0, age * 0.1, colors, 0.9 * al, ArenaView.Y_SCALE, 4.0)
			&"comet":
				bold_trail(head, d, minf(COMET_LENGTH, tail_len({"head": head, "from": to_screen(run.origin) - lift}, COMET_LENGTH)), TRAIL_W, colors, al)
				moon_plane(head, d, mark_r(run, CRESCENT_RADIUS) * 1.2, THICK, Color(colors[0], 1.0), al, lift.y)
				impact(head + d * CRESCENT_RADIUS, head + lift + d * CRESCENT_RADIUS, FLASH_R * 0.6, colors, al, 0.4, age)
			&"sentence":
				var u := clampf(float(age) / FALL_TICKS, 0.0, 1.0)
				var at := to_screen(ps.pos)
				var top := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u) + 26.0)
				drop_shadow(at, FALL_HEIGHT * (1.0 - u * u) + 26.0, 18.0, al * u)
				moon_flat(top, Vector2(0, 1), CRESCENT_RADIUS, THICK, Color(colors[0], 1.0), al, TILT_FALL)
	if kind_of == &"sentence" and shots(run).is_empty() and int(run.hit_tick) >= 0:
		var u := _burst_u(run)
		if u < 1.0:
			var c := chest(prey_feet(run))
			impact(c, prey_feet(run), FLASH_R, colors, al, u, int(run.seed))
			moon_flat(c + Vector2(0, 6), Vector2(0, 1), CRESCENT_RADIUS, THICK, Color(colors[0], 1.0), al * (1.0 - u), TILT_FALL)
	if kind_of == &"comet" and int(run.hit_tick) >= 0:
		var hu := _burst_u(run)
		if hu < 1.0:
			var pc := chest(prey_feet(run))
			impact(pc, prey_feet(run), FLASH_R, colors, al, hu, int(run.seed))
			moon_plane(pc, d, CRESCENT_RADIUS * 1.1, THICK, Color(colors[0], 1.0), al * (1.0 - hu), CHEST_LIFT)
	if kind_of == &"shatter":
		var su := _burst_u(run)
		if su < 1.0:
			var sc := to_screen(run.pos)
			impact(sc - Vector2(0, 20.0), sc, FLASH_R, colors, al, su, int(run.seed))
			for n in SHATTER_RAYS:
				var ang := TAU * n / SHATTER_RAYS + 0.2
				var foot := ground(sc, Vector2.from_angle(ang) * hit_radius(run, SHATTER_REACH) * 0.6 * ease_out(su))
				var rise := 40.0 * sin(PI * clampf(su * 1.3, 0.0, 1.0)) + 10.0
				cast(foot, 6.0, rise, al * (1.0 - su))
				solid_spike(foot - Vector2(0, 10.0 * sin(su * PI)), rise, 14.0, Color(colors[n % 2], 1.0), al * (1.0 - su * 0.5), 0.0)
	if kind_of == &"sand":
		var u := _burst_u(run)
		if u < 1.0 and not ended(run) or u < 1.0:
			var me := to_screen(run.pos)
			var sand := Color(style().wood_light.lerp(style().bone, 0.4), 1.0)
			for n in count(DUST_PUFFS):
				var ang := (float(n) / (DUST_PUFFS - 1) - 0.5) * 1.6
				var dv := d.rotated(ang) * minf(DUST_REACH, hit_far(run, DUST_REACH)) * ease_out(u) * (0.7 + 0.3 * noise(n, 4))
				var at := me - lift * 0.4 + dv - Vector2(0, 8.0 * u)
				cloud(at, at + Vector2(0, 30.0), 38.0 * (1.0 - 0.3 * u), sand, 0.9 * al * (1.0 - u), n, 4)
			for n in count(SAND_GRAINS):
				var gv := d.rotated((noise(n, 9) - 0.5) * 1.8) * minf(DUST_REACH, hit_far(run, DUST_REACH)) * 1.2 * ease_out(u) * (0.4 + 0.6 * noise(n, 10))
				solid_ball(me - lift * 0.4 + gv - Vector2(0, 14.0 * noise(n, 11)), 5.0, Color(sand.darkened(0.15), al * (1.0 - u)), 1.0, false)
