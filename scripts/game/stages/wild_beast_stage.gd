extends "res://scripts/game/stages/wild_parts.gd"
## The Druid's spirit beasts (Bear Form, Grizzly Rampage and its maul, Primal Hunt, Spirit Stampede, Primal
## Ascension). Bear: a giant spirit bear's head looms over the caster, its jaw dropping, and roars rings onto the
## floor, then sinks into the caster as a mantle; a paw print stays. Grizzly: a spirit bear stands up beside the
## caster and rakes three claws across each hit, then slams a paw. Wolf: a spirit wolf leaps along the pounce
## ahead of the caster; claw gashes stay where it lands. Herd: spirit stags gallop with the stampede, dust under
## their hooves. Antlers: great antlers rise from the caster's head and a stag's spirit stands over it, leaves
## burst out in a ring.

const LOOK := &"wild_beast"
const AFTER_TICKS := 120
const LOCK_PX := 260.0
const AHEAD_PX := 80.0
## The bear's head: size a unit (px), how high over the feet, how far behind.
const BEAR_HEAD := 62.0
const BEAR_HEIGHT := 150.0
## The grizzly: its height (px), how far to the caster's side and behind it stands; a rake's length.
const GRIZZLY_H := 150.0
const GRIZZLY_SIDE := 70.0
const RAKE := 80.0
const RAKE_TICKS := 8
## The wolf: head size a unit (px), its body's length.
const WOLF_HEAD := 30.0
const WOLF_BODY := 90.0
## The herd: stags, their head's size a unit (px), how far apart they run.
const STAGS := 3
const STAG_HEAD := 26.0
const STAG_GAP := 46.0
## The antlers: their size (px); the stag spirit's head size and height.
const ANTLERS := 86.0
const STAG_SPIRIT := 56.0
const SPIRIT_HEIGHT := 190.0
const LEAVES := 14


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, LOCK_PX, AHEAD_PX)


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.5 * yield_share()), "every": 2, "most": 5, "life": 14}


func _s(run: Dictionary) -> float:
	return 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	match mode(run):
		&"bear", &"antlers":
			var reach := maxf(float(run.reach), 64.0)
			wash(feet, reach * 1.2, Color(colors[0], 0.18 * al))
			var since := since_active(run)
			if since >= 0:
				var u := clampf(float(since) / 18.0, 0.0, 1.0)
				for k in 3:
					var uk := clampf(u * 1.4 - k * 0.2, 0.0, 1.0)
					if uk > 0.0 and uk < 1.0:
						floor_ring(feet, reach * 1.6 * ease_out(uk), Color(colors[0], al * (1.0 - uk)), 6.0 - k)
				if since == 0:
					light(feet, reach * 2.0, colors[0])
				if mode(run) == &"antlers":
					for k in count(LEAVES):
						var ang := TAU * k / LEAVES
						var c := ground(feet, Vector2.from_angle(ang) * reach * 1.2 * ease_out(u))
						on_floor(c)
						v._inked(lune(Vector2.ZERO, 14.0 * g, Vector2.from_angle(ang + 1.0), 0.4), Color(colors[k % 2], al * (1.0 - u)), 2.0)
						upright()
		&"grizzly":
			_grizzly(run, feet, al)
			if part(run) != &"":
				_paw(run, prey_feet(run), al, 1.4)
		&"herd":
			for p in run_projectiles(run):
				var c := to_screen(p.pos)
				for k in STAGS:
					var foot := _stag_foot(run, c, k)
					shadow(foot, 20.0 * g, al)
					var puff := fmod(tick() * 0.1 + k * 0.3, 1.0)
					v._facet(foot - screen_dir(int(run.facing)) * 30.0 * puff, 8.0 * g * (1.0 - puff), Color(style().dirt, 0.6 * al))
			if int(run.at) < (run.action as ActionData).startup:
				antlers(feet + Vector2(0, -4.0), 40.0 * g * startup_share(run), _s(run), colors, al * 0.6)
		&"wolf":
			shadow(feet + screen_dir(int(run.facing)) * 40.0, 24.0 * g, al * 0.6)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"bear":
			_bear(run, feet, al)
		&"antlers":
			_antlers(run, feet, al)
		&"grizzly":
			_rakes(run, al)
		&"wolf":
			_wolf(run, feet, al)
		&"herd":
			for p in run_projectiles(run):
				var c := to_screen(p.pos)
				for k in STAGS:
					_stag(run, _stag_foot(run, c, k), al, k)


# --- The bear (Bear Form) ---

func _bear(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var a: ActionData = run.action
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	# After the roar the head sinks into the caster as a mantle and fades.
	var sink := clampf(float(since - a.active) / 30.0, 0.0, 1.0)
	var fade := al * (1.0 - sink * 0.85)
	var c := feet - Vector2(0, BEAR_HEIGHT * g * (1.0 - 0.5 * sink) * (0.5 + 0.5 * rise))
	var open := clampf(startup_share(run) * 1.2 - 0.2, 0.0, 1.0) * (1.0 - sink)
	beast_head(&"bear", c, BEAR_HEAD * g * (0.6 + 0.4 * rise) * (1.0 - 0.4 * sink), _s(run), open, colors[0], colors[1], fade)


## A bear's paw print on the floor at `c`, `scale` times a rake.
func _paw(run: Dictionary, c: Vector2, al: float, scale: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var s := RAKE * 0.4 * g * scale
	v.draw_colored_polygon(ellipse_pts(c, s, 12), Color(colors[0], 0.7 * al))
	for k in 4:
		var toe := c + Vector2((k - 1.5) * s * 0.55, -s * 1.05 * ArenaView.Y_SCALE)
		v.draw_colored_polygon(ellipse_pts(toe, s * 0.3, 8), Color(colors[0], 0.7 * al))


# --- The grizzly (Grizzly Rampage) ---

func _grizzly_foot(run: Dictionary, feet: Vector2) -> Vector2:
	return feet + Vector2(-_s(run) * GRIZZLY_SIDE * 0.6, -GRIZZLY_SIDE * 0.5)


## A spirit bear standing on its hind legs beside and behind the caster (under its body).
func _grizzly(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var rise := ease_out(clampf(float(run_tick(run) + 1) / 8.0, 0.0, 1.0))
	var foot := _grizzly_foot(run, feet)
	var h := GRIZZLY_H * g * rise
	var s := _s(run)
	shadow(foot, 34.0 * g, al)
	var body := PackedVector2Array([foot + Vector2(-30.0, 0) * g, foot + Vector2(-38.0 * g, -h * 0.45),
		foot + Vector2(-26.0 * g, -h * 0.78), foot + Vector2(26.0 * g, -h * 0.78), foot + Vector2(38.0 * g, -h * 0.45),
		foot + Vector2(30.0, 0) * g])
	v._inked(body, Color(colors[0], 0.85 * al), 3.0)
	v._facet(foot + Vector2(0, -h * 0.4), 18.0 * g, Color(colors[1], 0.5 * al))
	# The raised arm swipes with each hit.
	var swing := sin(tick() * 0.7) * 0.8
	var shoulder := foot + Vector2(s * 26.0 * g, -h * 0.7)
	var paw := shoulder + Vector2(s * 40.0, -40.0).rotated(swing * s) * g
	band_line(shoulder, paw, Color(colors[0], al), 16.0 * g, 3.0, 0.85)
	for k in 3:
		v.draw_line(paw, paw + Vector2(s * 12.0, -6.0 + 6.0 * k).rotated(swing * s) * g, Color(style().bone, al), 3.0)
	beast_head(&"bear", foot + Vector2(s * 4.0, -h * 0.9), 28.0 * g, s, 0.5 + 0.5 * absf(swing), colors[0], colors[1], al)


## Three-claw rakes across the prey with each hit.
func _rakes(run: Dictionary, al: float) -> void:
	if int(run.ended) >= 0 or part(run) != &"":
		return
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var since := since_active(run)
	if since < 0:
		return
	var every := maxi(a.rehit_interval, 2)
	var target := chest(prey_feet(run))
	for k in range(maxi(0, since / every - 1), since / every + 1):
		var age := since - k * every
		if age < 0 or age >= RAKE_TICKS:
			continue
		var u := float(age) / RAKE_TICKS
		var ang := -0.8 + 1.6 * noise(k, int(run.seed))
		var dir := Vector2.from_angle(ang + PI * 0.5)
		for n in 3:
			var off := dir.orthogonal() * (n - 1) * 14.0 * g
			var from := target - dir * RAKE * g * 0.5 + off
			var to := from + dir * RAKE * g * ease_out(minf(u * 2.0, 1.0))
			band_line(from, to, Color(colors[0], al * (1.0 - u)), 5.0, 3.0, 0.8)
			band_line(from.lerp(to, 0.2), to, Color(colors[1], al * (1.0 - u)), 1.5, 0.0)


# --- The wolf (Primal Hunt) ---

func _wolf(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var a: ActionData = run.action
	var g := grand(run)
	var dir := screen_dir(int(run.facing))
	var s := _s(run)
	var k := int(run.at) - a.move_start
	var leap := clampf(float(k) / maxf(a.move_frames, 1.0), 0.0, 1.0)
	var fade := al * (1.0 - clampf(float(int(run.at) - a.move_start - a.move_frames) / 10.0, 0.0, 1.0))
	if int(run.at) < a.move_start:
		fade = al * startup_share(run)
	var hop := sin(leap * PI) * 40.0 * g
	var head := chest(feet) + dir * 36.0 * g - Vector2(0, hop)
	# The body: a stretched teardrop trailing behind the head, legs reaching.
	var back := head - dir * WOLF_BODY * g
	var side := dir.orthogonal() * 16.0 * g
	v._inked(PackedVector2Array([head - dir * 10.0 + side, back + side * 0.3 - Vector2(0, 6), back - dir * 30.0 * g,
		back - side * 0.3, head - dir * 10.0 - side]), Color(colors[0], 0.85 * fade), 2.5)
	for n in 2:
		var hip := head.lerp(back, 0.15 + 0.7 * n)
		band_line(hip, hip + dir * 30.0 * g * (1.0 - 2.0 * n) + Vector2(0, 26.0 * g), Color(colors[0], fade), 6.0, 2.0, 0.8)
	beast_head(&"wolf", head, WOLF_HEAD * g, s, 0.4 + 0.5 * leap, colors[0], colors[1], fade, 0.2)


# --- The herd (Spirit Stampede) ---

func _stag_foot(run: Dictionary, c: Vector2, k: int) -> Vector2:
	var dir := screen_dir(int(run.facing))
	return c - dir * STAG_GAP * k * grand(run) + dir.orthogonal() * (k - 1) * 26.0 * grand(run)


func _stag(run: Dictionary, foot: Vector2, al: float, k: int) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var s := _s(run)
	var dir := screen_dir(int(run.facing))
	var bob := absf(sin(tick() * 0.5 + k)) * 10.0 * g
	var body := foot - Vector2(0, 40.0 * g + bob)
	var side := Vector2(0, 14.0 * g)
	v._inked(PackedVector2Array([body + dir * 26.0 * g - side, body - dir * 30.0 * g - side * 0.8, body - dir * 34.0 * g + side * 0.6,
		body + dir * 24.0 * g + side]), Color(colors[0], 0.85 * al), 2.5)
	for n in 2:
		var hip := body + dir * (18.0 - 40.0 * n) * g
		var kick := sin(tick() * 0.5 + k + n * PI) * 14.0 * g
		band_line(hip, hip + Vector2(kick * s, 38.0 * g + bob), Color(colors[0], al), 5.0, 2.0, 0.8)
	var head := body + dir * 32.0 * g - Vector2(0, 22.0 * g)
	antlers(head + Vector2(-s * 6.0, -14.0) * g, 44.0 * g, s, colors, al)
	beast_head(&"stag", head, STAG_HEAD * g, s, 0.0, colors[0], colors[1], al, 0.3)


# --- The antlers (Primal Ascension) ---

func _antlers(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var a: ActionData = run.action
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)
	var fade := al * (1.0 - clampf(float(since - a.active - 20) / 60.0, 0.0, 0.8))
	var s := _s(run)
	# The stag's spirit stands over the caster.
	var spirit := feet - Vector2(0, SPIRIT_HEIGHT * g * (0.6 + 0.4 * rise))
	antlers(spirit - Vector2(s * 10.0, 34.0) * g, ANTLERS * 1.2 * g * rise, s, colors, fade * 0.7, 1.4)
	beast_head(&"stag", spirit, STAG_SPIRIT * g * rise, s, 0.0, colors[0], colors[1], fade * 0.75, 0.25)
	# Antlers crown the caster's head.
	var crown := feet - Vector2(0, ArenaView.RIG.neck_height + 24.0)
	antlers(crown, ANTLERS * 0.55 * g * rise, s, colors, fade, 1.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	match mode(run):
		&"bear", &"grizzly":
			_paw(run, to_screen(run.pos) + screen_dir(int(run.facing)) * 40.0, al * 0.7, 1.0)
		&"wolf":
			var at := to_screen(run.hit_pos if int(run.hit_tick) >= 0 else run.pos)
			for n in 3:
				var off := Vector2((n - 1) * 14.0, 0)
				band_line(at + off + Vector2(-16, -10) * g, at + off + Vector2(10, 12) * g, Color(style().ink, 0.6 * al), 4.0, 0.0)
				band_line(at + off + Vector2(-16, -10) * g, at + off + Vector2(10, 12) * g, Color(colors[0], 0.6 * al), 1.5, 0.0)
		_:
			floor_ring(to_screen(run.pos), maxf(float(run.reach), 60.0) * 0.8, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)
