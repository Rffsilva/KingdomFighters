extends "res://scripts/game/stages/wild_parts.gd"
## The rising and spinning kicks (Skyward Dragon, Phoenix Dive, Cyclone Ascension, Spinning Bird Kick).
## Dragon: a lightning dragon coils up round the caster from the floor, its head roaring over it, the coil's back
## behind the body and its front before it; it drifts up and fades. Phoenix: flame wings unfurl from the back,
## spread wide with a trailing tail through the leap, and the crash throws feathers out over a binding ring.
## Cyclone: kicking feet climb a spiral round the caster over a ring of dust, a great kick ends it. Bird: two
## feathered wing blades spin flat round the caster's waist as it travels, dropping feathers on the floor.

const LOOK := &"wild_ascent"
const AFTER_TICKS := 100
## The dragon's coil: radius (px), height, turns, the body's width, the head's size a unit.
const COIL_R := 40.0
const COIL_H := 190.0
const COIL_TURNS := 1.6
const DRAGON_W := 40.0
## How much of the coil the body shows behind the head (share of the climb), and for how many ticks the whole serpent drifts up after the strike.
const DRAGON_BODY := 1.0
const DRIFT_FADE := 80.0
const COIL_W := 18.0
const COIL_STEPS := 28
const DRAGON_HEAD := 40.0
## The phoenix: wing span (px), feathers a wing, the tail's streamers and length.
const WING := 110.0
const FEATHERS := 6
const TAIL := 3
const TAIL_LEN := 120.0
## The crash: feathers thrown out, their size, how far (times the reach); the binding ring's runes.
const CRASH_FEATHERS := 12
const FEATHER := 30.0
const CRASH_REACH := 1.0
const BIND_RUNES := 8
## The cyclone: feet on the spiral, its radius, height, turns.
const CYCLONE_FEET := 8
const CYCLONE_R := 80.0
const CYCLONE_H := 190.0
const CYCLONE_TURNS := 2.0
## The tornado: loops, their width (px), the radius at the foot and the gain toward the top (shares of CYCLONE_R),
## the crescent blades (count, spin per tick, arc, width, depth px) and the debris (count, rock size).
const CYCLONE_LOOPS := 5
const CYCLONE_LOOP_W := 7.0
const CYCLONE_R_MIN := 0.45
const CYCLONE_R_GAIN := 1.0
const CYCLONE_BLADES := 7
const CYCLONE_SPIN := 0.14
const CYCLONE_BLADE_ARC := 0.9
const CYCLONE_BLADE_W := 30.0
const CYCLONE_BLADE_DEPTH := 6.0
const CYCLONE_DEBRIS := 6
const CYCLONE_ROCK := 7.0
## The bird: the blades' length (px), their height over the feet, feathers dropped along the way.
const BLADE := 128.0
## The wings: how many sweep the disc, their width (share of the reach), and the ticks the ring lingers after the kick.
const WINGS := 4
const WING_W := 0.42
const BIRD_LINGER := 14
const BLADE_HEIGHT := 34.0
const DROPPED := 10


func after_ticks() -> int:
	return AFTER_TICKS


## Whether the phoenix's crash runs (as the follow-up of the dive, or cast on its own).
func _crash(run: Dictionary) -> bool:
	return part(run) != &"" or String((run.action as ActionData).id).ends_with("_crash")


## The cyclone's base radius: its widest loop (at the top) reaches this share past the hit's radius.
const CYCLONE_FIT := 1.1
func _cr(run: Dictionary) -> float:
	return hit_radius(run, CYCLONE_R * grand(run)) * CYCLONE_FIT / (CYCLONE_R_MIN + CYCLONE_R_GAIN)


## The bird's blades: their length follows the hit's half width.
const BLADE_FIT := 2.0
const BLADE_MIN := 50.0
func _blade(run: Dictionary) -> float:
	return clampf(hit_half(run, BLADE) * BLADE_FIT, BLADE_MIN, BLADE * grand(run))


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.5 * yield_share()), "every": 2, "most": 5, "life": 14}


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match mode(run):
		&"dragon":
			shadow(feet, COIL_R * grand(run), al * 0.6)
			floor_ring(feet, COIL_R * grand(run), Color(run.colors[0], 0.6 * al), 3.0)
			_coil(run, feet, al, false)
		&"phoenix":
			_phoenix_floor(run, feet, al)
			if not _crash(run):
				_wings(run, feet, al)
		&"cyclone":
			_cyclone_floor(run, feet, al)
			_cyclone(run, feet, al, false)
		&"bird":
			_bird(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match mode(run):
		&"dragon":
			_coil(run, feet, al, true)
		&"cyclone":
			_cyclone(run, feet, al, true)
		&"bird":
			_bird(run, feet, al, true)
		&"phoenix":
			if not _crash(run):
				_tail(run, feet, al)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"dragon":
			_dragon_head(run, feet, al)
		&"cyclone":
			if part(run) != &"" and int(run.ended) < 0:
				var a: ActionData = run.action
				var u := clampf(float(int(run.at) + 1) / (a.startup + a.active), 0.0, 1.0)
				var dir := screen_dir(int(run.facing))
				foot_shape(chest(feet) + dir * 50.0 * grand(run) * ease_out(u), 70.0 * grand(run), dir, run.colors[0],
					al * (1.0 - clampf(float(since_active(run) - a.active) / 8.0, 0.0, 1.0)))


# --- The dragon (Skyward Dragon) ---

## How far the dragon has risen, 0 to 1 (its head leads), and how far it has drifted up once done.
func _lead(run: Dictionary) -> float:
	var a: ActionData = run.action
	return clampf(float(int(run.at) + 2) / (a.startup + a.active), 0.0, 1.0)


func _coil_pt(feet: Vector2, run: Dictionary, u: float) -> Vector2:
	var g := grand(run)
	var ang := u * COIL_TURNS * TAU + float(int(run.seed))
	return feet + Vector2(cos(ang) * COIL_R * g * (1.0 - 0.35 * u), sin(ang) * COIL_R * g * (1.0 - 0.35 * u) * ArenaView.Y_SCALE) \
		- Vector2(0, COIL_H * g * u)


## The coil's segments in front (or behind) of the body, from the tail to the head.
func _coil(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	if front:
		return
	var colors: Array = run.colors
	var lead := _lead(run)
	var tail := maxf(0.0, lead - DRAGON_BODY)
	var g := grand(run)
	var pts := PackedVector2Array()
	for n in COIL_STEPS + 1:
		pts.append(_coil_pt(feet, run, lerpf(tail, lead, float(n) / COIL_STEPS)))
	StageCreatures.serpent(self, pts, DRAGON_W * g, &"dragon", colors[0], al)


func _dragon_head(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var drift := float(since_end(run)) * 0.8
	var lead := _lead(run) if int(run.ended) < 0 else 1.0
	var head := _coil_pt(feet, run, lead) - Vector2(0, drift)
	var s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var open := clampf(float(since_active(run) + 3) / 6.0, 0.0, 1.0)
	# Horns swept back, lightning off the head while it strikes.
	drop_shadow(Vector2(head.x, feet.y), maxf(feet.y - head.y, 1.0), DRAGON_HEAD * g * 1.6, al * 0.8)
	if int(run.ended) < 0 and since_active(run) >= 0 and since_active(run) < a.active:
		bolt(head, head + Vector2(s * 70.0, -40.0) * g, Color(colors[1], al), 3.0, tick())
	if int(run.ended) >= 0:
		# The whole serpent, head and coil, drifts up as it fades.
		var pts := PackedVector2Array()
		for n in COIL_STEPS + 1:
			pts.append(_coil_pt(feet, run, lerpf(0.0, 1.0, float(n) / COIL_STEPS)) - Vector2(0, drift))
		StageCreatures.serpent(self, pts, DRAGON_W * g, &"dragon", colors[0], al * (1.0 - clampf(float(since_end(run)) / DRIFT_FADE, 0.0, 1.0)))


# --- The phoenix (Phoenix Dive) ---

## Flame wings standing behind the caster, unfurling through the startup and spread through the leap.
func _wings(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var spread := ease_out(startup_share(run))
	var back := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	for side: float in [-1.0, 1.0]:
		for k in FEATHERS:
			var u := float(k) / (FEATHERS - 1)
			var ang := -PI * 0.5 + side * (0.5 + 1.1 * u) * spread
			var length := WING * g * (1.0 - 0.45 * u) * spread
			var tip := back + Vector2.from_angle(ang) * length
			var sd := Vector2.from_angle(ang).orthogonal() * 12.0 * g
			solid_blade(back, tip + Vector2.from_angle(ang) * 14.0 * g, sd.length() * 2.0, colors[0].lerp(colors[1], 0.3 * u), al)
		flame(back + Vector2(side * 40.0 * g * spread, -30.0 * g * spread), 34.0 * g * spread, colors, al, int(run.seed) + int(side))


## The tail streaming behind through the leap.
func _tail(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	if int(run.at) < a.move_start:
		return
	var g := grand(run)
	var back := -screen_dir(int(run.facing))
	var root := feet - Vector2(0, ArenaView.RIG.hip_height)
	for k in TAIL:
		var pts := PackedVector2Array()
		for n in 7:
			var u := float(n) / 6.0
			var wave := sin(tick() * 0.4 + u * 5.0 + k) * 10.0 * u
			pts.append(root + back * TAIL_LEN * g * u + back.orthogonal() * ((k - 1) * 16.0 * u + wave))
		chain_blades(pts, 8.0 - 1.5 * k, colors[0], al * 0.9, true)


func _phoenix_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	if not _crash(run):
		# The leap's line on the floor ahead, where it will land.
		var a: ActionData = run.action
		var land := to_screen(run.origin) + screen_dir(int(run.facing)) * float(a.move_distance)
		floor_wave(land, 50.0 * g * (0.6 + 0.4 * startup_share(run)), 6.0, 3.0, colors[0], 0.8 * al)
		return
	# The crash: feathers thrown out on the floor over a binding ring of runes, flames at its edge.
	var reach := hit_radius(run, float(run.reach))
	var u := ease_out(float(int(run.at) + 1) / 10.0)
	wash(feet, reach * 1.2, Color(colors[0], 0.2 * al))
	floor_ring(feet, reach * u, Color(colors[0], al), 5.0)
	for n in BIND_RUNES:
		var ang := TAU * n / BIND_RUNES
		rune(ground(feet, Vector2.from_angle(ang) * reach * 0.75 * u), 18.0 * g, int(run.seed) + n, colors[1], al, true)
	for k in count(CRASH_FEATHERS):
		var ang := TAU * k / CRASH_FEATHERS + noise(k, int(run.seed)) * 0.3
		var c := ground(feet, Vector2.from_angle(ang) * reach * CRASH_REACH * u)
		plate(c, LEAF_PTS, FEATHER * g, colors[0], al, ang + PI * 0.5, ArenaView.Y_SCALE)
	for k in count(8):
		var ang := TAU * k / 8.0 + 0.2
		flame(ground(feet, Vector2.from_angle(ang) * reach * u), 30.0 * g, colors, al, int(run.seed) + k)
	if int(run.at) == 0:
		light(feet, reach * 2.0, colors[0])


# --- The cyclone (Cyclone Ascension) ---

func _cyclone_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	shadow(feet, _cr(run) * 0.8, al * 0.5)
	floor_wave(feet, _cr(run) * 1.3, 8.0, 4.0, colors[0], 0.9 * al)
	for k in 6:
		var ang := TAU * k / 6.0 - tick() * 0.25
		floor_arc(feet, _cr(run) * 1.15, ang, ang + 0.5, Color(colors[1], 0.8 * al), 2.5)


func _cyclone(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	if part(run) != &"":
		return
	var colors: Array = run.colors
	var g := grand(run)
	var climb := ease_out(clampf(float(int(run.at)) / 12.0, 0.0, 1.0))
	# The tornado: stacked tilted loops widening upward, far halves behind the caster, near halves in front.
	for n in CYCLONE_LOOPS:
		var un := (n + 1.0) / CYCLONE_LOOPS
		var r := _cr(run) * (CYCLONE_R_MIN + CYCLONE_R_GAIN * un)
		var tone: Color = colors[0].lerp(colors[1], 0.35 * un)
		solid_loop(feet - Vector2(0, CYCLONE_H * g * climb * un), r, r * ArenaView.Y_SCALE, 0.0, CYCLONE_LOOP_W * g,
			tone, al, RING_PART_NEAR if front else RING_PART_FAR)
	# Crescent blades riding the loops, one on each, turning at their own pace.
	for k in CYCLONE_BLADES:
		var un := (k % CYCLONE_LOOPS + 1.0) / CYCLONE_LOOPS
		var ang := tick() * CYCLONE_SPIN * (1.0 + 0.2 * un) + TAU * k / CYCLONE_BLADES * 1.7
		if (sin(ang) >= 0.0) != front:
			continue
		var r := _cr(run) * (CYCLONE_R_MIN + CYCLONE_R_GAIN * un)
		var sc := orbit_scale(ang)
		var c := feet - Vector2(0, CYCLONE_H * g * climb * un)
		var pts := PackedVector2Array()
		var wide := CYCLONE_BLADE_W * g * sc
		for i in 7:
			var t := ang - CYCLONE_BLADE_ARC + CYCLONE_BLADE_ARC * 1.5 * i / 6.0
			pts.append(c + Vector2(cos(t) * (r + wide * 0.5), sin(t) * (r + wide * 0.5) * ArenaView.Y_SCALE))
		for i in 7:
			var t := ang + CYCLONE_BLADE_ARC * 0.5 - CYCLONE_BLADE_ARC * 1.5 * i / 6.0
			var inner := r - wide * 0.5 + wide * 0.9 * sin(PI * (1.0 - i / 6.0))
			pts.append(c + Vector2(cos(t) * inner, sin(t) * inner * ArenaView.Y_SCALE))
		var fade := al * sin(clampf(un * 0.8 + 0.2, 0.0, 1.0) * PI * 0.5 + 0.5)
		drop_shadow(Vector2(c.x + cos(ang) * r, feet.y + sin(ang) * r * ArenaView.Y_SCALE), CYCLONE_H * g * climb * un, wide * 0.8, fade * 0.5)
		thick(pts, Vector2(0, CYCLONE_BLADE_DEPTH * g), orbit_tone(colors[0].lerp(colors[1], 0.2), ang), fade)
	# Debris carried round with a shadow each.
	for k in CYCLONE_DEBRIS:
		var un := fmod(float(k) / CYCLONE_DEBRIS + tick() * 0.012, 1.0)
		var ang := un * CYCLONE_TURNS * TAU + tick() * 0.3 + k
		if (sin(ang) >= 0.0) != front:
			continue
		var r := _cr(run) * (CYCLONE_R_MIN + CYCLONE_R_GAIN * un) * 1.1
		var h := CYCLONE_H * g * un * climb
		var at := feet + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE)
		drop_shadow(at, h, 7.0 * g, al * 0.5)
		solid_rock(at - Vector2(0, h), CYCLONE_ROCK * g * orbit_scale(ang), k, style().stone_light, al * sin(un * PI))


# --- The bird (Spinning Bird Kick) ---

## Two feathered blades spinning flat at the waist: the halves behind the body under it, the rest over.
func _bird(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var since := since_active(run)
	var c := feet - Vector2(0, BLADE_HEIGHT * g)
	if not front:
		shadow(feet, _blade(run) * 0.7, al * 0.5)
	if since < 0:
		# Coiling up: the blades fold in.
		var u := startup_share(run)
		solid_loop(feet, _blade(run) * u, _blade(run) * u * ArenaView.Y_SCALE, 0.0, 4.0, Color(colors[0], 0.7), al)
		return
	var late := since - a.active
	if late >= BIRD_LINGER:
		return
	al *= 1.0 - clampf(float(late) / BIRD_LINGER, 0.0, 1.0) if late > 0 else 1.0
	var spin := tick() * 0.7
	# The disc the blades sweep, flat at the waist: its back half behind the body, its front before it.
	solid_loop(c, _blade(run), _blade(run) * ArenaView.Y_SCALE, 0.0, 7.0, colors[0], al, RING_PART_NEAR if front else RING_PART_FAR)
	for b in WINGS:
		var ang := spin + TAU * b / WINGS
		if (sin(ang) >= 0.0) != front:
			continue
		var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var side := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE)
		# A wing: a long feather blade with a lit spine and a smear behind it.
		var tip := c + dir * _blade(run)
		solid_blade(c, tip, _blade(run) * WING_W, colors[0], al)
		solid_blade(c, tip, 10.0, colors[1], al)
		solid_blade(c + dir * _blade(run) * 0.5, tip + dir * 14.0, _blade(run) * WING_W * 0.5, colors[1], al * 0.9)
		blade_arc(c, _blade(run), ang - 0.9, ang, 8.0, Color(colors[0], 0.5), al, ArenaView.Y_SCALE, 6)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	match mode(run):
		&"bird":
			# Feathers dropped along the way.
			var from := to_screen(run.origin)
			var to := to_screen(run.pos)
			for k in count(DROPPED):
				var c := from.lerp(to, noise(k, int(run.seed))) + Vector2((noise(k, 3) - 0.5) * 60.0, (noise(k, 5) - 0.5) * 30.0)
				plate(c, LEAF_PTS, 16.0 * g, colors[0], 0.8 * al, TAU * noise(k, 7), ArenaView.Y_SCALE)
		&"phoenix":
			var feet := to_screen(run.pos)
			floor_ring(feet, hit_radius(run, float(run.reach)) * 0.8, Color(colors[0].darkened(0.4), 0.6 * al), 4.0)
			for k in 8:
				var ang := TAU * k / 8.0
				floor_pit(ground(feet, Vector2.from_angle(ang) * hit_radius(run, float(run.reach)) * 1.1), FEATHER * g * 0.6, FEATHER * g * 0.6 * ArenaView.Y_SCALE, 3.0, style().ink, 0.7 * al)
		_:
			floor_ring(to_screen(run.pos), COIL_R * g, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)
