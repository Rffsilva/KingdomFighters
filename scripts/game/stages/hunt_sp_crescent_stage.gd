extends HuntStage
## The Ranger's and Assassin's crescents and ground bursts (Frost Crescent, Moon Fang, Death Sentence, Crescent
## Moon Flash, Shatter, Sand Kick): a crescent flies through the live projectile (frost: a twin with flakes; Moon
## Fang: one long ki comet; Death Sentence: it falls from the sky on the prey with a growing shadow); the Flash
## lays three crossed crescents on the floor where the prey stood; Shatter cracks the floor round the hunter with
## ice shards; Sand Kick fans a dust arc. Spaces: flying crescents upright at shoulder height with a shadow, the
## falling one from the air, the crossed ones flat on the floor (squashed), cracks and shards on the floor.

const LOOK := &"hunt_sp_crescent"
const AFTER_TICKS := 50
const CRESCENT_RADIUS := 26.0
const THICK := 0.3
const COMET_LENGTH := 120.0
const FALL_HEIGHT := 200.0
const FALL_TICKS := 14
const CROSS_RADIUS := 42.0
const CROSS_COUNT := 3
const SHATTER_RAYS := 7
const SHATTER_REACH := 78.0
const DUST_PUFFS := 7
const DUST_REACH := 90.0
const BURST_TICKS := 34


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
			if int(run.hit_tick) >= 0 or ended(run):
				var c := to_screen(run.hit_pos) if int(run.hit_tick) >= 0 else prey_feet(run)
				for n in CROSS_COUNT:
					var ang := PI * n / CROSS_COUNT + 0.3
					var dv := Vector2.from_angle(ang)
					v._inked(lune(c, CROSS_RADIUS, dv, THICK, ArenaView.Y_SCALE), Color(colors[n % 2], 0.8 * al * (1.0 - u)), 2.0)
		&"shatter":
			if u < 1.0 and not ended(run) or u < 1.0:
				for n in SHATTER_RAYS:
					var ang := TAU * n / SHATTER_RAYS + 0.2
					var tip := ground(feet, Vector2.from_angle(ang) * SHATTER_REACH * ease_out(u))
					var mid := ground(feet, Vector2.from_angle(ang + 0.15) * SHATTER_REACH * 0.5 * ease_out(u))
					band_polyline(PackedVector2Array([feet, mid, tip]), Color(colors[n % 2], al * (1.0 - u * 0.6)), 3.0)
				floor_arc(feet, SHATTER_REACH * 0.7 * ease_out(u), 0.0, TAU, Color(colors[1], al * (1.0 - u)), 2.0)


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
				shadow(head + lift, 10.0, al, 0.6)
				for s in [-1.0, 1.0]:
					var at := head + Vector2(0, 8.0 * s)
					v._inked(lune(at, CRESCENT_RADIUS * 0.8, d, THICK), Color(colors[0], al), 2.5)
				snowflake(head - d * 36.0, 9.0, age * 0.1, colors, 0.8 * al, 1.0, 2.0)
			&"comet":
				shadow(head + lift, 10.0, al, 0.6)
				streak(head, d, COMET_LENGTH, 24.0, Color(colors[1], 0.55 * al))
				v._inked(lune(head, CRESCENT_RADIUS * 1.2, d, THICK), Color(colors[0], al), 3.0)
			&"sentence":
				var u := clampf(float(age) / FALL_TICKS, 0.0, 1.0)
				var at := to_screen(ps.pos)
				var top := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u) + 26.0)
				shadow(at, 18.0, al * u, u)
				v._inked(lune(top, CRESCENT_RADIUS, Vector2(0, 1), THICK), Color(colors[0], al), 3.0)
	if kind_of == &"sentence" and shots(run).is_empty() and int(run.hit_tick) >= 0:
		var u := _burst_u(run)
		if u < 1.0:
			var c := chest(prey_feet(run))
			v._inked(lune(c + Vector2(0, 6), CRESCENT_RADIUS, Vector2(0, 1), THICK), Color(colors[0], al * (1.0 - u)), 3.0)
	if kind_of == &"sand":
		var u := _burst_u(run)
		if u < 1.0 and not ended(run) or u < 1.0:
			var me := to_screen(run.pos)
			for n in count(DUST_PUFFS):
				var ang := (float(n) / (DUST_PUFFS - 1) - 0.5) * 1.6
				var dv := d.rotated(ang) * DUST_REACH * ease_out(u) * (0.7 + 0.3 * noise(n, 4))
				facet(me - lift * 0.4 + dv - Vector2(0, 8.0 * u), 9.0 * (1.0 - 0.4 * u), Color(colors[0], 0.7 * al * (1.0 - u)))
