extends HuntStage
## The Ranger's shots (Heartseeker, Pinning Shot, Snap Shot, Retreating Shot, Backflip Shot, Counter Shot, Dead
## Aim, Hamstring Bolt, Mark for Death): a quick flourish at the hand through the startup (the variant's
## `muzzle`), the arrow drawn through the live projectile with the variant's `wake`, and a mark where it lands
## (the variant's `hit`). Each Special pairs the three differently. Spaces: muzzle sights and chevrons on the
## floor or at the hand, the shot at shoulder height with a squashed shadow below, the hit marks on the floor
## under the prey or standing over its head.

const LOOK := &"hunt_sp_shot"
const AFTER_TICKS := 50
const SHOT_LENGTH := 135.0
const SHOT_W := 8.0
## How much longer the view's arrow draws than the base length (a bold read).
const HEAD_BOOST := 0.85
const LOW_LIFT := 14.0
const SIGHT_RADIUS := 56.0
## The flash where a shot lands, and the glyph on the floor under the prey.
const FLASH_R := 46.0
const GLYPH_R := 58.0
const RETICLE_W := 7.0
const WAKE_LENGTH := 330.0
const WAKE_WIDTH := 34.0
const TWIN_GAP := 26.0
const HIT_RADIUS := 64.0
const HIT_TICKS := 44
const DUST_CHEVRONS := 3
const MARK_HEIGHT := 90.0
## How much bigger the hit marks (heart, chevrons, legs, cross) draw than their base shapes.
const MARK_BOOST := 2.1
## Floor marks: their stroke width, their depth and how glowing (versus dark) their inside is.
const MARK_W := 8.0
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
## The heart over the prey: its radius, how fast it turns and how far it rises.
const HEART_R := 36.0
const HEART_TURN := 0.22
const HEART_RISE := 14.0
## The heart locks on over the prey during the draw: its share of full size at first and its alpha.
const LOCK_FROM := 0.35
const LOCK_ALPHA := 0.7
const SIGHT_W := 7.0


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
	move_streak(run, al)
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
			solid_ring(prey_feet(run), mark_r(run, HIT_RADIUS) * (1.6 - 0.6 * u), SIGHT_W, Color(colors[0], 1.0), al * u)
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
	var d := _dir(run)
	var wake := StringName(variant(run).get("wake", &"streak"))
	var fl := flight(run)
	if not fl.is_empty():
		run.shot_seen = true
		var head: Vector2 = fl.head
		var fd: Vector2 = fl.dir
		var lift_px: float = fl.lift
		var trail_len := minf(WAKE_LENGTH, (head - (fl.from as Vector2)).length() + TRAIL_PAD)
		drop_shadow(head + Vector2(0, lift_px), lift_px, 26.0, al)
		# The arrow grows out of the hand: it never reaches back past the muzzle (a short shot stays in its reach).
		var alen := minf(SHOT_LENGTH * HEAD_BOOST, trail_len)
		match wake:
			&"twin":
				for s in [-1.0, 1.0]:
					var off := fd.orthogonal() * TWIN_GAP * float(s)
					bold_trail(head + off, fd, trail_len * 0.8, WAKE_WIDTH * 0.7, colors, al)
					arrow(head + off, fd, alen, colors, al, SHOT_W, lift_px)
			&"bolt":
				bold_trail(head, fd, trail_len * 0.8, WAKE_WIDTH * 0.8, colors, al)
				bolt(head - fd * trail_len, head, Color(lit_tone(Color(colors[0], 1.0)), al), SHOT_W * 1.6, v.sim.tick)
				arrow(head, fd, alen, colors, al, SHOT_W, lift_px)
			&"line":
				band_line(head - fd * trail_len, head, Color(colors[1], 0.85 * al), 7.0, 3.0, 0.5)
				bold_trail(head, fd, trail_len, WAKE_WIDTH * 0.7, colors, al)
				arrow(head, fd, alen, colors, al, SHOT_W, lift_px)
			&"split":
				for sp in [-0.2, 0.0, 0.2]:
					bold_trail(head, fd.rotated(float(sp)), trail_len * 0.7, WAKE_WIDTH * 0.6, colors, al)
				arrow(head, fd, alen, colors, al, SHOT_W, lift_px)
			_:
				bold_trail(head, fd, trail_len, WAKE_WIDTH, colors, al)
				arrow(head, fd, alen, colors, al, SHOT_W, lift_px)
		# The muzzle flare where the shot left, a bright bloom at the hand.
		var born_at: Vector2 = fl.from
		impact(born_at - Vector2(0, ArenaView.RIG.shoulder_height), born_at, FLASH_R * 0.5, colors, al,
			clampf(float(fl.since) / 8.0, 0.0, 1.0), 1)
	if StringName(variant(run).get("muzzle", &"")) == &"flip" and not ended(run):
		var me := to_screen(run.pos)
		var u := clampf(float(int(run.at)) / maxf(a_startup(run) + 8.0, 1.0), 0.0, 1.0)
		var back := -d * 60.0
		var pts := PackedVector2Array()
		for n in 9:
			pts.append(lob(to_screen(run.origin), me, float(n) / 8.0, 44.0) - Vector2(0, 20.0) + back * 0.0)
		band_polyline(pts, Color(colors[0], al * (1.0 - u * 0.5)), 3.0)
	if StringName(variant(run).get("hit", &"")) == &"heart" and not ended(run) and int(run.hit_tick) < 0:
		var lu := clampf(float(int(run.at) + 1) / maxf(a_startup(run), 1.0), 0.0, 1.0)
		var pf := prey_feet(run)
		heart(chest(pf), HEART_R * lerpf(LOCK_FROM, 1.0, ease_out(lu)), v.sim.tick * HEART_TURN, colors, al * LOCK_ALPHA * lu, CHEST_LIFT)
	if int(run.hit_tick) >= 0:
		_hit_air(run, al)


func a_startup(run: Dictionary) -> float:
	return float((run.action as ActionData).startup)


func _since_hit(run: Dictionary) -> int:
	var land := land_tick(run)
	return v.sim.tick - land if land >= 0 else -1


## The mark standing over or inside the prey once the shot lands.
func _hit_air(run: Dictionary, al: float) -> void:
	var s := _since_hit(run)
	if s > HIT_TICKS or s < 0:
		return
	var fade := 1.0 - float(s) / HIT_TICKS
	var colors: Array = run.colors
	var feet := prey_feet(run)
	var c := chest(feet)
	impact(c, feet, mark_r(run, FLASH_R), colors, al, float(s) / HIT_TICKS, int(run.seed))
	match StringName(variant(run).get("hit", &"")):
		&"heart":
			var u := float(s) / HIT_TICKS
			heart(c - Vector2(0, HEART_RISE * ease_out(u)), HEART_R, s * HEART_TURN, colors, al * fade,
				CHEST_LIFT + HEART_RISE * ease_out(u))
		&"pin":
			arrow(feet + Vector2(-8, -2), Vector2(0.15, 1.0), SHOT_LENGTH * 0.55, colors, al * fade, SHOT_W)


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
			solid_ring(feet, mark_r(run, HIT_RADIUS), SIGHT_W, Color(colors[1], 1.0), al * fade)
		&"chevron":
			if StringName(variant(run).get("glyph", &"")) == &"skull":
				skull_floor(feet, mark_r(run, GLYPH_R), colors, al * fade)
			else:
				reticle(feet, mark_r(run, HIT_RADIUS) * (1.1 - 0.3 * u), RETICLE_W, colors, al * fade)
		&"cross":
			for sg in [-1.0, 1.0]:
				floor_crack(PackedVector2Array([feet + Vector2(-18, -9 * sg), feet + Vector2(18, 9 * sg)]), MARK_W,
					MARK_DEPTH, Color(colors[0], 1.0), al * fade, MARK_GLOW)
			solid_ring(feet, mark_r(run, HIT_RADIUS) * (0.7 + 0.5 * u), SIGHT_W * 0.8, Color(colors[0], 1.0), al * fade)
		&"legs":
			floor_crack(PackedVector2Array([feet + Vector2(-26, -7), feet + Vector2(26, -2)]), MARK_W, MARK_DEPTH,
				Color(colors[0], 1.0), al * fade, MARK_GLOW)
			floor_crack(PackedVector2Array([feet + Vector2(-19, 3), feet + Vector2(19, 6)]), MARK_W * 0.7, MARK_DEPTH,
				Color(colors[1], 1.0), al * fade, MARK_GLOW)
