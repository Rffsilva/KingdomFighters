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
const WHEEL := 70.0
const BLADES := 4
const WHEEL_SPIN := 0.45
## Souls: how far from the path a foe gives up a wisp (px), the ghost scythe's size.
const SOUL_PX := 150.0
const SCYTHE := 130.0
## The knight's lane: its half width (px), chevrons on it, the lance's length.
const LANE_W := 40.0
const CHEVRONS := 6
const LANCE := 120.0
const HOOVES := 10
## The meteor: its rock's size (px), how high it starts, the crater's size, the trail's length.
const ROCK := 44.0
const METEOR_HEIGHT := 260.0
const CRATER := 90.0
const TRAIL := 160.0


func after_ticks() -> int:
	return AFTER_TICKS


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
			shadow(feet, WHEEL * 0.6 * grand(run), al)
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
			on_floor(ground(c, Vector2.from_angle(ang) * size * (0.55 - 0.2 * layer)))
			v._inked(lune(Vector2.ZERO, size * (0.5 - 0.12 * layer), Vector2.from_angle(ang), 0.42), Color(colors[layer], al), 2.0)
			upright()
	v._facet(c, size * 0.15, Color(colors[1], al))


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
	if since >= a.active:
		return
	var c := chest(feet)
	var dir := screen_dir(int(run.facing))
	var spin := tick() * WHEEL_SPIN * (1.0 if dir.x >= 0.0 else -1.0)
	var r := WHEEL * g * grow
	for b in BLADES:
		var ang := spin + TAU * b / BLADES
		var near := sin(ang) > 0.0
		if near != front:
			continue
		# The wheel stands across the way it rolls: its blades sweep up and down in the screen.
		var p := c + Vector2(cos(ang) * r * dir.x * 0.5, sin(ang) * r)
		var out := (p - c).normalized() if p.distance_to(c) > 1.0 else Vector2.UP
		var tangent := out.orthogonal() * (1.0 if dir.x >= 0.0 else -1.0)
		v._inked(lune(p, r * 0.55, tangent, 0.28), Color(colors[0], al), 3.0)
		v.draw_polyline(lune(p, r * 0.5, tangent, 0.08), Color(colors[1], al), 1.5)
		band_line(c, p - out * r * 0.3, Color(style().wood, al), 4.0, 2.0, 0.8)
	if front and since >= 0:
		for k in count(6):
			var u := fmod(tick() * 0.06 + k / 6.0, 1.0)
			var ember := c - dir * 60.0 * g * u + Vector2((noise(k, 3) - 0.5) * 40.0, -30.0 * u)
			v._facet(ember, 4.0, Color(colors[0], al * (1.0 - u)))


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
		v._inked(lune(c, SCYTHE * g * 0.6, dir, 0.24), Color(colors[0], 0.85 * al), 3.0)
		v.draw_polyline(lune(c, SCYTHE * g * 0.56, dir, 0.06), Color(colors[1], al), 2.0)
		band_line(c, c - dir * SCYTHE * g, Color(style().wood_dark, al), 5.0, 2.0, 0.8)
		shadow(c + Vector2(0, 90.0 * g), SCYTHE * 0.25 * g, al)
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
			v._facet(p, 9.0 * g, Color(colors[0], al * 0.5 * (1.0 - u)))
			v._facet(p, 5.0 * g, Color(colors[1], al * (1.0 - u)))
			band_line(p, p + (src - me).normalized() * 18.0, Color(colors[0], al * (1.0 - u)), 3.0, 0.0)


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
	band_line(from + side, tip + side, Color(colors[0], 0.8 * al), 3.0)
	band_line(from - side, tip - side, Color(colors[0], 0.8 * al), 3.0)
	for k in CHEVRONS:
		var u := float(k + 1) / (CHEVRONS + 1)
		if u > shown:
			break
		var c := from.lerp(end, u)
		var chev := PackedVector2Array([c - along * 14.0 + side * 0.7, c + along * 6.0, c - along * 14.0 - side * 0.7])
		band_polyline(chev, Color(colors[1], al), 3.0, 3.0, 0.8)


func _lance(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var u := ease_out(startup_share(run))
	if int(run.at) >= a.startup + a.active + 6:
		return
	# A ghost lance couched ahead and a kite shield before the body.
	var base := chest(feet) + dir * 10.0
	var tip := base + dir * LANCE * g * u
	var side := dir.orthogonal()
	v._inked(PackedVector2Array([base + side * 6.0, tip, base - side * 6.0]), Color(colors[0], 0.9 * al), 2.5)
	v.draw_line(base, tip, Color(colors[1], al), 2.0)
	var sc := chest(feet) + dir * 18.0 + Vector2(0, 8.0)
	var s := 30.0 * g * u
	v._inked(PackedVector2Array([sc + Vector2(-s * 0.6, -s * 0.7), sc + Vector2(s * 0.6, -s * 0.7), sc + Vector2(s * 0.5, s * 0.2),
		sc + Vector2(0, s * 0.9), sc + Vector2(-s * 0.5, s * 0.2)]), Color(colors[0].darkened(0.3), 0.85 * al), 3.0)
	v.draw_line(sc + Vector2(0, -s * 0.6), sc + Vector2(0, s * 0.7), Color(colors[1], 0.8 * al), 3.0)


# --- The meteor (Meteor Drop Kick) ---

func _meteor_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var land := _end(run) if int(run.at) < (run.action as ActionData).move_start + (run.action as ActionData).move_frames else feet
	var a: ActionData = run.action
	var fall := clampf(float(int(run.at) + 1) / (a.move_start + a.move_frames), 0.0, 1.0)
	# The landing spot: a ring closing in and the falling rock's shadow growing on it.
	floor_ring(land, CRATER * g * (1.4 - 0.4 * fall), Color(colors[0], al * (0.5 + 0.5 * fall)), 3.0)
	shadow(feet, ROCK * g * fall, al)
	var since := int(run.at) - a.move_start - a.move_frames
	if since >= 0:
		var u := clampf(float(since) / 16.0, 0.0, 1.0)
		land = run.get("crash", feet)
		run.crash = land
		floor_ring(land, CRATER * 1.6 * g * ease_out(u), Color(colors[0], al * (1.0 - u)), 5.0)
		cracks(land, CRATER * g, 7, int(run.seed), colors[0], al, ease_out(u * 2.0))
		for k in count(7):
			var ang := TAU * k / 7.0 + 0.3
			spike(ground(land, Vector2.from_angle(ang) * CRATER * 0.7 * g), 30.0 * g * (1.0 - u * 0.5), 18.0 * g,
				style().stone_light, al, cos(ang) * 10.0)
		if since == 0:
			light(land, CRATER * 3.0 * g, colors[0])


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
	var sky := land + Vector2(-screen_dir(int(run.facing)).x * 120.0, -METEOR_HEIGHT) * g * (1.0 - fall)
	var head := sky.lerp(chest(land), fall * fall)
	var along := (chest(land) - sky).normalized()
	var side := along.orthogonal()
	v.draw_colored_polygon(PackedVector2Array([head + side * ROCK * g * 0.8, head - along * TRAIL * g, head - side * ROCK * g * 0.8]),
		Color(colors[0], 0.6 * al))
	v.draw_colored_polygon(PackedVector2Array([head + side * ROCK * g * 0.4, head - along * TRAIL * g * 0.6, head - side * ROCK * g * 0.4]),
		Color(colors[1], 0.8 * al))
	var rock := PackedVector2Array()
	for n in 7:
		rock.append(head + Vector2.from_angle(TAU * n / 7.0 + tick() * 0.2) * ROCK * g * (0.75 + 0.25 * noise(n, int(run.seed))))
	v._inked(rock, Color(colors[0], al), 3.0)
	v._facet(head, ROCK * g * 0.45, Color(colors[1], al))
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
				on_floor(c)
				v._arc(Vector2.ZERO, 7.0, along.angle() - 2.0, along.angle() + 2.0, 8, Color(style().ink, 0.6 * al), 3.0)
				upright()
		&"meteor":
			end = run.get("crash", end)
			v.draw_colored_polygon(ellipse_pts(end, CRATER * 0.7 * g), Color(style().ink, 0.35 * al))
			floor_ring(end, CRATER * 0.7 * g, Color(colors[0].darkened(0.4), 0.6 * al), 3.0)
		_:
			band_line(from, end, Color(style().ink, 0.3 * al), 10.0, 0.0, 0.0)
