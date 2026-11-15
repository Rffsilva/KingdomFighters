extends "res://scripts/game/stages/wild_parts.gd"
## The rushes (Nirvana Rush, Reaper's Tempest, Harvest of Souls, Knight's Run, Meteor Drop Kick). Lotus: lotuses
## bloom on the floor along the dash, a chain of lightning links them and a great lotus opens under the flurry.
## Reaper: an upright wheel of scythe blades rolls forward round the caster, throwing embers. Souls: a ghost
## scythe sweeps over the vault and each foe near its path gives up a wisp that flies to the caster. Knight: the
## lane is marked ahead with chevrons, a ghost lance and shield lead the charge, hoof prints stay. Meteor: a
## burning rock falls from the sky onto the landing point (its shadow growing below) and leaves a crater.

const LOOK := &"wild_rush"
const AFTER_TICKS := 110
## Lotuses along the dash: how many, their size (px); the great lotus's size.
const LOTUSES := 5
const LOTUS := 26.0
const GREAT_LOTUS := 70.0
const LOTUS_PETALS := 8
## The reaper's wheel: radius (px), blades, its spin a tick.
const WHEEL := 100.0
const WHEEL_HOLD := 14
const BLADE_W := 9.0
const BLADE_SIZE := 0.8
const BLADES := 4
const WHEEL_SPIN := 0.45
## Souls: how far from the path a foe gives up a wisp (px), the ghost scythe's size.
const SOUL_PX := 150.0
const SCYTHE := 130.0
## The knight's lane: its half width (px), chevrons on it, the lance's length.
const LANE_W := 40.0
const CHEVRONS := 6
const LANCE := 120.0
## The charger: length (fighter heights), how far ahead and down the lane it runs (px).
const KNIGHT_LEN := 1.3
const KNIGHT_AHEAD := 40.0
const KNIGHT_LANE := 30.0
const HOOVES := 10
## The meteor: its rock's size (px), how high it starts, the crater's size, the trail's length.
const ROCK := 44.0
const METEOR_HEIGHT := 260.0
const CRATER := 90.0
const TRAIL := 160.0
## The crater reaches at most the hit's radius plus this (px); the wheel its half width plus this; the rock falls from
## this far behind (px).
const CRATER_PAD := 30.0
const WHEEL_PAD := 40.0
const METEOR_BACK := 40.0


func after_ticks() -> int:
	return AFTER_TICKS


## The crater's radius: what the landing really hits (plus a little), never more than CRATER.
func _crater(run: Dictionary, g: float) -> float:
	return minf(CRATER * g, hit_radius(run, CRATER * g) + CRATER_PAD)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.55 * yield_share()), "every": 2, "most": 6, "life": 14}


## Where the dash will end (screen): its move distance ahead of where it began.
func _end(run: Dictionary) -> Vector2:
	var a: ActionData = run.action
	return to_screen(run.origin) + screen_dir(int(run.facing)) * float(a.move_distance)


## 0 to 1 through the move.
func _moved(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a.move_frames <= 0:
		return 1.0
	return clampf(float(int(run.at) - a.move_start) / a.move_frames, 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match mode(run):
		&"lotus":
			_lotuses(run, feet, al)
		&"knight":
			_lane(run, al)
		&"meteor":
			_meteor_floor(run, feet, al)
		&"souls":
			shadow(feet, SCYTHE * 0.3 * grand(run), al * 0.5)
		&"reaper":
			shadow(feet, minf(WHEEL * grand(run), hit_half(run, WHEEL) + WHEEL_PAD) * 0.6, al)
			_wheel(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match mode(run):
		&"reaper":
			_wheel(run, feet, al, true)
		&"knight":
			_lance(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"lotus":
			_chain(run, feet, al)
		&"souls":
			_souls(run, feet, al)
		&"meteor":
			_meteor(run, feet, al)


# --- Lotus (Nirvana Rush) ---

func _lotus(c: Vector2, size: float, colors: Array, al: float, turn: float) -> void:
	for layer in 2:
		for k in LOTUS_PETALS:
			var ang := turn + TAU * (k + 0.5 * layer) / LOTUS_PETALS
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			var sz := size * (0.5 - 0.12 * layer)
			solid_blade(c + d * size * 0.12, c + d * size * (0.6 - 0.2 * layer) + Vector2(0, -sz * 0.4), sz * 0.8, colors[layer], al)
	solid_ball(c - Vector2(0, size * 0.1), size * 0.16, colors[1], al, false)


func _lotuses(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var from := to_screen(run.origin)
	var moved := _moved(run)
	for k in LOTUSES:
		var u := float(k + 1) / (LOTUSES + 1)
		if u > moved:
			break
		_lotus(from.lerp(feet, u / maxf(moved, 0.01)), LOTUS * g, colors, al, u * 2.0)
	if moved >= 1.0:
		var since := int(run.at) - (run.action as ActionData).move_start - (run.action as ActionData).move_frames
		_lotus(feet, GREAT_LOTUS * g * ease_out(clampf(float(since) / 8.0, 0.0, 1.0)), colors, al, tick() * 0.02)


func _chain(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var from := to_screen(run.origin)
	var moved := _moved(run)
	if moved <= 0.0:
		return
	var lift := Vector2(0, ArenaView.RIG.hip_height)
	bolt(from - lift, feet - lift, Color(colors[1], al), 3.0, tick() / 2)
	bolt(from - lift, feet - lift, Color(colors[0], 0.7 * al), 6.0, tick() / 2 + 5)


# --- The reaper's wheel (Reaper's Tempest) ---

## An upright wheel of scythe blades round the caster's chest, facing the way it rolls: the blades on its
## near side over the body, the rest under it.
func _wheel(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var since := since_active(run)
	var grow := ease_out(startup_share(run))
	if since >= a.active + WHEEL_HOLD:
		return
	al *= 1.0 - clampf(float(since - a.active) / WHEEL_HOLD, 0.0, 1.0) if since > a.active else 1.0
	var c := chest(feet)
	var dir := screen_dir(int(run.facing))
	var spin := tick() * WHEEL_SPIN * (1.0 if dir.x >= 0.0 else -1.0)
	var r := minf(WHEEL * g, hit_half(run, WHEEL * g) + WHEEL_PAD) * grow
	for b in BLADES:
		var ang := spin + TAU * b / BLADES
		var near := sin(ang) > 0.0
		if near != front:
			continue
		# The wheel stands across the way it rolls: its blades sweep up and down in the screen.
		var p := c + Vector2(cos(ang) * r * dir.x * 0.5, sin(ang) * r)
		var out := (p - c).normalized() if p.distance_to(c) > 1.0 else Vector2.UP
		var tangent := out.orthogonal() * (1.0 if dir.x >= 0.0 else -1.0)
		solid_blade(c, p - out * r * 0.3, BLADE_W, style().wood, al)
		thick(lune(p, r * BLADE_SIZE, tangent, 0.28), side_vec(10.0), style().iron.lightened(0.3).lerp(colors[0], 0.5), al, 3.0)
	if front and since >= 0:
		for k in count(6):
			var u := fmod(tick() * 0.06 + k / 6.0, 1.0)
			var ember := c - dir * 60.0 * g * u + Vector2((noise(k, 3) - 0.5) * 40.0, -30.0 * u)
			solid_ball(ember, 4.5, colors[0], al * (1.0 - u), false)


# --- Souls (Harvest of Souls) ---

func _souls(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var from := to_screen(run.origin)
	var end := _end(run)
	if int(run.ended) < 0 and int(run.at) < a.startup + a.active:
		# The ghost scythe over the vault: a great blade sweeping along the path.
		var u := clampf(float(int(run.at) + 1) / (a.startup + a.active), 0.0, 1.0)
		var c := from.lerp(end, u) - Vector2(0, 90.0 * g)
		var sweep := lerpf(-1.2, 1.2, u)
		var dir := screen_dir(int(run.facing)).rotated(sweep * (1.0 if end.x >= from.x else -1.0))
		drop_shadow(c + Vector2(0, 90.0 * g), 90.0 * g, SCYTHE * 0.5 * g, al)
		solid_blade(c, c - dir * SCYTHE * g, 8.0, style().wood_dark.lightened(0.1), al)
		thick(lune(c, SCYTHE * g * 0.6, dir, 0.24), side_vec(8.0), Color(colors[0], 0.95), al, 3.0)
	# Wisps: each foe near the path gives up a soul that flies to the caster.
	var me := chest(feet)
	var who := caster(run)
	if who < 0:
		return
	var f := v.sim.fighters[who]
	var since := run_tick(run)
	for j in v.sim.fighters.size():
		var other := v.sim.fighters[j]
		if j == who or not v.sim.hostile(f, other):
			continue
		var at := to_screen(other.pos)
		if Geometry2D.get_closest_point_to_segment(at, from, end).distance_to(at) > SOUL_PX:
			continue
		for k in 3:
			var u := fmod(float(since) / 30.0 + k / 3.0, 1.0)
			var src := chest(at)
			var mid := src.lerp(me, 0.5) - Vector2(0, 70.0 * g)
			var p := src.lerp(mid, u).lerp(mid.lerp(me, u), u)
			solid_blade(p, p + (src - me).normalized() * 18.0, 6.0, colors[0], al * (1.0 - u))
			solid_ball(p, 11.0 * g, colors[0], al * (1.0 - u))
			solid_ball(p, 3.5 * g, colors[1], al * (1.0 - u), false)


# --- The knight (Knight's Run) ---

func _lane(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var from := to_screen(run.origin)
	var end := _end(run)
	var along := (end - from).normalized()
	var side := Vector2(-along.y, along.x)
	side = Vector2(side.x, side.y * ArenaView.Y_SCALE).normalized() * LANE_W * g
	var shown := ease_out(startup_share(run))
	var tip := from.lerp(end, shown)
	floor_crack(PackedVector2Array([from + side, tip + side]), 3.5, 2.0, colors[0], 0.9 * al, 0.7)
	floor_crack(PackedVector2Array([from - side, tip - side]), 3.5, 2.0, colors[0], 0.9 * al, 0.7)
	for k in CHEVRONS:
		var u := float(k + 1) / (CHEVRONS + 1)
		if u > shown:
			break
		var c := from.lerp(end, u)
		var chev := PackedVector2Array([c - along * 14.0 + side * 0.7, c + along * 6.0, c - along * 14.0 - side * 0.7])
		floor_crack(chev, 3.0, 2.0, colors[1], al, 0.8)


func _lance(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var u := ease_out(startup_share(run))
	if int(run.at) >= a.startup + a.active + 6:
		return
	# The charger: a bull of the creature kit on the lane ahead of the caster, its rider's lance couched over it.
	var lane_foot := feet + dir * KNIGHT_AHEAD + Vector2(0, KNIGHT_LANE)
	drop_shadow(lane_foot, 6.0, 44.0 * KNIGHT_LEN, al * 0.8)
	StageCreatures.quadruped(self, lane_foot, 1.0 if dir.x >= 0.0 else -1.0, KNIGHT_LEN * u, &"bull", colors[0], al * 0.95, tick() * 0.25)
	for d in 4:
		solid_ball(lane_foot - dir * (30.0 + 18.0 * d) + Vector2(0, -4.0), 9.0 * (1.0 - 0.15 * d), style().dirt, 0.7 * al, false)
	# A ghost lance couched ahead and a kite shield before the body.
	var base := chest(feet) + dir * 10.0
	var tip := base + dir * LANCE * g * u
	var side := dir.orthogonal()
	solid_blade(base, tip, 12.0, Color(colors[0], 0.95), al)
	solid_blade(base, tip, 3.5, colors[1], al)
	var sc := chest(feet) + dir * 18.0 + Vector2(0, 8.0)
	var s := 30.0 * g * u
	var shield := [Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0.5, 0.2), Vector2(0, 0.9), Vector2(-0.5, 0.2)]
	plate(sc, shield, s, colors[0].darkened(0.3), 0.95 * al, 0.0, 0.85)
	solid_ball(sc + Vector2(0, -s * 0.1), s * 0.18, colors[1], al, false)


# --- The meteor (Meteor Drop Kick) ---

func _meteor_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var land := _end(run) if int(run.at) < (run.action as ActionData).move_start + (run.action as ActionData).move_frames else feet
	var a: ActionData = run.action
	var fall := clampf(float(int(run.at) + 1) / (a.move_start + a.move_frames), 0.0, 1.0)
	# The landing spot: a ring closing in and the falling rock's shadow growing on it.
	floor_ring(land, _crater(run, g) * (1.4 - 0.4 * fall), Color(colors[0], al * (0.5 + 0.5 * fall)), 3.0)
	shadow(feet, ROCK * g * fall, al)
	var since := int(run.at) - a.move_start - a.move_frames
	if since >= 0:
		var u := clampf(float(since) / 16.0, 0.0, 1.0)
		land = run.get("crash", feet)
		run.crash = land
		floor_ring(land, _crater(run, g) * 1.6 * ease_out(u), Color(colors[0], al * (1.0 - u)), 5.0)
		cracks(land, _crater(run, g), 7, int(run.seed), colors[0], al, ease_out(u * 2.0))
		for k in count(7):
			var ang := TAU * k / 7.0 + 0.3
			spike(ground(land, Vector2.from_angle(ang) * _crater(run, g) * 0.7), 30.0 * g * (1.0 - u * 0.5), 18.0 * g,
				style().stone_light, al, cos(ang) * 10.0)
		if since == 0:
			light(land, _crater(run, g) * 3.0, colors[0])


func _meteor(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var land := feet
	var fall := clampf(float(int(run.at) + 1) / (a.move_start + a.move_frames), 0.0, 1.0)
	if fall >= 1.0:
		return
	# A burning rock falls from high behind the caster down onto the landing point.
	var sky := land + Vector2(-screen_dir(int(run.facing)).x * METEOR_BACK, -METEOR_HEIGHT) * g * (1.0 - fall)
	var head := sky.lerp(chest(land), fall * fall)
	var along := (chest(land) - sky).normalized()
	var side := along.orthogonal()
	solid_blade(head - along * TRAIL * g, head, ROCK * g * 1.6, Color(colors[0], 0.7), al)
	solid_blade(head - along * TRAIL * g * 0.6, head, ROCK * g * 0.8, Color(colors[1], 0.9), al)
	solid_rock(head, ROCK * g, int(run.seed), colors[0], al)
	solid_ball(head, ROCK * g * 0.35, colors[1], al, false)
	foot_shape(head - along * 6.0, ROCK * 1.4 * g, along, colors[0], al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var from := to_screen(run.origin)
	var end := to_screen(run.pos)
	match mode(run):
		&"lotus":
			for k in LOTUSES:
				var c := from.lerp(end, float(k + 1) / (LOTUSES + 1))
				floor_ring(c, LOTUS * 0.6 * g, Color(colors[0], 0.5 * al), 2.0)
		&"knight":
			var along := (end - from).normalized() if from.distance_to(end) > 4.0 else screen_dir(int(run.facing))
			for k in HOOVES:
				var c := from.lerp(end, float(k) / HOOVES) + along.orthogonal() * (8.0 if k % 2 == 0 else -8.0)
				floor_pit(c, 6.0, 4.0, 2.0, style().ink, 0.8 * al)
		&"meteor":
			end = run.get("crash", end)
			floor_pit(end, _crater(run, g) * 0.7, _crater(run, g) * 0.7 * ArenaView.Y_SCALE, 7.0, colors[0].darkened(0.4), al)
		_:
			if from.distance_to(end) > 4.0:
				floor_crack(PackedVector2Array([from, end]), 10.0, 3.0, style().ink, 0.7 * al, 0.0)
