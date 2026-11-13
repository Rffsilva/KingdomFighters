extends HuntStage
## The Ranger's shots (Heartseeker, Pinning Shot, Snap Shot, Retreating Shot, Backflip Shot, Counter Shot, Dead
## Aim, Hamstring Bolt, Mark for Death): a quick flourish at the hand through the startup (the variant's
## `muzzle`), the arrow drawn through the live projectile with the variant's `wake`, and a mark where it lands
## (the variant's `hit`). Each Special pairs the three differently. Spaces: muzzle sights and chevrons on the
## floor or at the hand, the shot at shoulder height with a squashed shadow below, the hit marks on the floor
## under the prey or standing over its head.

const LOOK := &"hunt_sp_shot"
const AFTER_TICKS := 50
const SHOT_LENGTH := 105.0
const LOW_LIFT := 14.0
const SIGHT_RADIUS := 40.0
const WAKE_LENGTH := 150.0
const WAKE_WIDTH := 18.0
const TWIN_GAP := 14.0
const HIT_RADIUS := 46.0
const HIT_TICKS := 44
const DUST_CHEVRONS := 3
const MARK_HEIGHT := 90.0
## How much bigger the hit marks (heart, chevrons, legs, cross) draw than their base shapes.
const MARK_BOOST := 1.6
## Floor marks: their stroke width, their depth and how glowing (versus dark) their inside is.
const MARK_W := 5.0
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
## The heart over the prey: its radius, how fast it turns and how far it rises.
const HEART_R := 13.0
const HEART_TURN := 0.22
const HEART_RISE := 14.0
const SIGHT_W := 4.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.shot_seen = false
	run.shot_end = f.pos


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func _lift(run: Dictionary) -> Vector2:
	return Vector2(0, LOW_LIFT if variant(run).get("wake", &"") == &"low" else ArenaView.RIG.shoulder_height)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if ended(run) or int(run.at) > a_startup(run) + 4:
		return
	var colors: Array = run.colors
	var u := clampf(float(int(run.at) + 1) / a_startup(run), 0.0, 1.0)
	var d := _dir(run)
	match StringName(variant(run).get("muzzle", &"")):
		&"dust":
			for n in DUST_CHEVRONS:
				var at := feet - d * (22.0 + 20.0 * n) * ease_out(u)
				var side := d.orthogonal() * 12.0
				floor_crack(PackedVector2Array([at + side - d * 8.0, at, at - side - d * 8.0]), 3.5, MARK_DEPTH,
					Color(colors[1], 1.0), al * (1.0 - 0.25 * n), MARK_GLOW)
		&"sight":
			solid_ring(prey_feet(run), HIT_RADIUS * (1.6 - 0.6 * u), SIGHT_W, Color(colors[0], 1.0), al * u)
		&"cross":
			var at := ground(feet, sim_dir(int(run.facing)) * 34.0)
			for s in [-1.0, 1.0]:
				floor_crack(PackedVector2Array([at + Vector2(-14, -7 * s), at + Vector2(14, 7 * s)]), 3.5, MARK_DEPTH,
					Color(colors[0], 1.0), al * u, MARK_GLOW)


func draw_after_floor(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0:
		return
	_hit_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var lift := _lift(run)
	var d := _dir(run)
	var live := shots(run)
	var wake := StringName(variant(run).get("wake", &"streak"))
	for p in live:
		run.shot_seen = true
		run.shot_end = (p as ProjectileState).pos
		var head := to_screen((p as ProjectileState).pos) - lift
		drop_shadow(head + lift, lift.y, 8.0, al)
		match wake:
			&"twin":
				for s in [-1.0, 1.0]:
					var off := d.orthogonal() * TWIN_GAP * float(s)
					streak(head + off, d, WAKE_LENGTH, WAKE_WIDTH * 0.6, Color(colors[1], 0.55 * al))
					arrow(head + off - d * 14.0 * float(s) * -0.5, d, SHOT_LENGTH * 0.8, colors, al, 5.0, lift.y)
			&"bolt":
				bolt(head - d * WAKE_LENGTH, head, Color(colors[0], al), 6.0, v.sim.tick)
				arrow(head, d, SHOT_LENGTH * 0.8, colors, al, 6.0, lift.y)
			&"line":
				band_line(head - d * WAKE_LENGTH * 2.2, head, Color(colors[1], 0.8 * al), 3.0, 2.0, 0.5)
				arrow(head, d, SHOT_LENGTH, colors, al, 5.0, lift.y)
			&"split":
				for s in [-0.2, 0.0, 0.2]:
					streak(head, d.rotated(float(s)), WAKE_LENGTH * 0.7, WAKE_WIDTH * 0.5, Color(colors[1], 0.5 * al))
				arrow(head, d, SHOT_LENGTH, colors, al, 5.0, lift.y)
			_:
				streak(head, d, WAKE_LENGTH, WAKE_WIDTH, Color(colors[1], 0.5 * al))
				arrow(head, d, SHOT_LENGTH, colors, al, 5.0, lift.y)
	if StringName(variant(run).get("muzzle", &"")) == &"flip" and not ended(run):
		var me := to_screen(run.pos)
		var u := clampf(float(int(run.at)) / maxf(a_startup(run) + 8.0, 1.0), 0.0, 1.0)
		var back := -d * 60.0
		var pts := PackedVector2Array()
		for n in 9:
			pts.append(lob(to_screen(run.origin), me, float(n) / 8.0, 44.0) - Vector2(0, 20.0) + back * 0.0)
		band_polyline(pts, Color(colors[0], al * (1.0 - u * 0.5)), 3.0)
	if int(run.hit_tick) >= 0:
		_hit_air(run, al)


func a_startup(run: Dictionary) -> float:
	return float((run.action as ActionData).startup)


func _since_hit(run: Dictionary) -> int:
	return v.sim.tick - int(run.hit_tick)


## The mark standing over or inside the prey once the shot lands.
func _hit_air(run: Dictionary, al: float) -> void:
	var s := _since_hit(run)
	if s > HIT_TICKS or s < 0:
		return
	var fade := 1.0 - float(s) / HIT_TICKS
	var colors: Array = run.colors
	var feet := prey_feet(run)
	var c := chest(feet)
	match StringName(variant(run).get("hit", &"")):
		&"heart":
			var u := float(s) / HIT_TICKS
			heart(c - Vector2(0, HEART_RISE * ease_out(u)), HEART_R, s * HEART_TURN, colors, al * fade,
				CHEST_LIFT + HEART_RISE * ease_out(u))
		&"pin":
			stuck(feet + Vector2(0, 4), 0.25, 54.0 * MARK_BOOST, colors, al * fade)


func _hit_floor(run: Dictionary, al: float) -> void:
	var s := _since_hit(run)
	if s > HIT_TICKS or s < 0 or reduced():
		return
	var fade := 1.0 - float(s) / HIT_TICKS
	var feet := prey_feet(run)
	var colors: Array = run.colors
	var u := float(s) / HIT_TICKS
	var along := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
	match StringName(variant(run).get("hit", &"")):
		&"pin":
			solid_ring(feet, HIT_RADIUS, SIGHT_W, Color(colors[1], 1.0), al * fade)
		&"chevron":
			for n in 3:
				var at := feet - along * (10.0 + 16.0 * n) * (0.6 + u)
				var side := along.orthogonal() * 12.0
				floor_crack(PackedVector2Array([at - along * 6.0 + side, at + along * 5.0, at - along * 6.0 - side]), MARK_W,
					MARK_DEPTH, Color(colors[n % 2], 1.0), al * fade, MARK_GLOW)
			solid_ring(feet, HIT_RADIUS * (0.7 + 0.5 * u), SIGHT_W * 0.8, Color(colors[0], 1.0), al * fade)
		&"cross":
			for sg in [-1.0, 1.0]:
				floor_crack(PackedVector2Array([feet + Vector2(-18, -9 * sg), feet + Vector2(18, 9 * sg)]), MARK_W,
					MARK_DEPTH, Color(colors[0], 1.0), al * fade, MARK_GLOW)
			solid_ring(feet, HIT_RADIUS * (0.7 + 0.5 * u), SIGHT_W * 0.8, Color(colors[0], 1.0), al * fade)
		&"legs":
			floor_crack(PackedVector2Array([feet + Vector2(-26, -7), feet + Vector2(26, -2)]), MARK_W, MARK_DEPTH,
				Color(colors[0], 1.0), al * fade, MARK_GLOW)
			floor_crack(PackedVector2Array([feet + Vector2(-19, 3), feet + Vector2(19, 6)]), MARK_W * 0.7, MARK_DEPTH,
				Color(colors[1], 1.0), al * fade, MARK_GLOW)
