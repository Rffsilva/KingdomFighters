extends "res://scripts/game/stages/wild_parts.gd"
## The body Supers that change the caster (Iron Body, Inner Awakening, Thousand Palms, Samsara). Bell: an iron
## bell drops over the caster (its shadow growing below), rings with waves on the floor, then lifts away. Eye:
## a third eye opens over the head while a lotus opens on the floor, its petals blast out. Arms: a fan of
## burning arms opens behind the caster, palms out, flames ringing the floor. Wheel: a great spoked wheel stands
## behind the caster and turns, then lays itself down on the floor as the orbit the crescents ride.

const LOOK := &"wild_aura"
const AFTER_TICKS := 120
## The bell: height and lip width (px), how high it starts, waves on the floor (times the reach).
const BELL_H := 140.0
const BELL_W := 120.0
const BELL_DROP := 160.0
const BELL_WAVES := 3
const WAVE_REACH := 1.5
## The third eye: its length (px) and height over the head; the lotus's petals and size (times the reach).
const EYE := 46.0
const EYE_LIFT := 34.0
const PETALS := 8
const PETAL := 0.42
## The arms: how many, their length (px), the fan's half angle, the shoulder height they rise from.
const ARMS := 12
const ARM := 124.0
const ARM_FAN := 1.45
## The wheel: radius (px), spokes, how high its hub stands.
const WHEEL_R := 74.0
const SPOKES := 8
const WHEEL_HUB := 104.0
## The wheel lies on the floor at the crescents' orbit (px) once cast.
const ORBIT_R := 110.0


func after_ticks() -> int:
	return AFTER_TICKS


## 0 to 1 through the startup, 1 after.
func _gather(run: Dictionary) -> float:
	return ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var since := since_active(run)
	match mode(run):
		&"bell":
			var drop := 1.0 - _gather(run)
			shadow(feet, BELL_W * 0.5 * g * (1.0 - 0.5 * drop), al)
			_waves(run, feet, al, since)
			_bell(run, feet, al, false)
		&"eye":
			_lotus(run, feet, al, since)
			_waves(run, feet, al, since)
		&"arms":
			wash(feet, float(run.reach), Color(colors[0], 0.18 * al * _gather(run)))
			reach_ring(feet, run, al * 0.7)
			_arms(run, feet, al)
			if since >= 0:
				var u := clampf(float(since) / 14.0, 0.0, 1.0)
				for k in count(10):
					var ang := TAU * k / 10.0
					v._draw_flame(ground(feet, Vector2.from_angle(ang) * float(run.reach) * ease_out(u)), 34.0 * g,
						colors, al * (1.0 - u * 0.6), int(run.seed) + k)
		&"wheel":
			shadow(feet, WHEEL_R * 0.6 * g, al)
			if since < 0:
				_wheel_up(run, feet, al)
			else:
				_wheel_floor(run, feet, al, clampf(float(since + 1) / 6.0, 0.0, 1.0))


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"bell":
		_bell(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	match mode(run):
		&"eye":
			_eye(run, feet, al)
		&"bell":
			if int(run.ended) >= 0:
				_bell_lift(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.pos)
	match mode(run):
		&"wheel":
			# The wheel keeps turning on the floor while the crescents still ride it.
			if not run_projectiles(run).is_empty():
				_wheel_floor(run, to_screen(v.sim.fighters[caster(run)].pos), al, 1.0)
		&"eye":
			for k in PETALS:
				var ang := TAU * k / PETALS
				on_floor(ground(feet, Vector2.from_angle(ang) * float(run.reach) * 0.7))
				v._inked(lune(Vector2.ZERO, 16.0 * g, Vector2.from_angle(ang), 0.35), Color(colors[0], 0.5 * al), 2.0)
				upright()
		_:
			floor_ring(feet, maxf(float(run.reach), 60.0) * 0.8, Color(colors[0].darkened(0.4), 0.5 * al), 3.0)


## Rings going out on the floor once it strikes.
func _waves(run: Dictionary, feet: Vector2, al: float, since: int) -> void:
	var colors: Array = run.colors
	var reach := maxf(float(run.reach), 60.0)
	if since < 0:
		return
	var u := clampf(float(since) / 22.0, 0.0, 1.0)
	for k in BELL_WAVES:
		var uk := clampf(u * 1.5 - k * 0.25, 0.0, 1.0)
		if uk > 0.0 and uk < 1.0:
			floor_ring(feet, reach * WAVE_REACH * ease_out(uk), Color(colors[0], al * (1.0 - uk)), 6.0 - k)
	if since == 0:
		light(feet, reach * 2.0, colors[0])


# --- The bell (Iron Body) ---

## The bell's outline round `c` (its lip's middle), `h` tall and `w` wide at the lip.
static func _bell_pts(lip: Vector2, h: float, w: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var half := w * 0.5
	var shape := [Vector2(-1.0, 0.0), Vector2(-0.86, -0.12), Vector2(-0.72, -0.4), Vector2(-0.66, -0.75),
		Vector2(-0.5, -0.94), Vector2(-0.2, -1.0), Vector2(0.2, -1.0), Vector2(0.5, -0.94), Vector2(0.66, -0.75),
		Vector2(0.72, -0.4), Vector2(0.86, -0.12), Vector2(1.0, 0.0)]
	for p: Vector2 in shape:
		pts.append(lip + Vector2(p.x * half, p.y * h))
	return pts


func _bell(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	if int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var g := grand(run)
	var drop := 1.0 - _gather(run)
	var lip := feet + Vector2(0, 8.0) - Vector2(0, BELL_DROP * drop)
	var h := BELL_H * g
	var w := BELL_W * g
	var iron: Color = style().iron.lerp(colors[0], 0.25)
	var shake := sin(tick() * 1.3) * 3.0 if since_active(run) >= 0 else 0.0
	lip.x += shake
	if not front:
		v._inked(_bell_pts(lip, h, w), Color(iron, 0.95 * al), 4.0)
		# Bands round the bell and a pale shine down its side.
		for k in 2:
			var y := h * (0.3 + 0.35 * k)
			band_line(lip + Vector2(-w * 0.36, -y), lip + Vector2(w * 0.36, -y), Color(colors[0], al), 3.0, 2.0, 0.6)
		band_line(lip + Vector2(-w * 0.25, -h * 0.85), lip + Vector2(-w * 0.32, -h * 0.15), Color(colors[1], 0.8 * al), 3.0, 0.0)
		# The crown's loop.
		var top := lip - Vector2(0, h)
		v._arc(top - Vector2(0, 10.0 * g), 10.0 * g, PI, TAU, 8, Color(style().ink, al), 7.0)
		v._arc(top - Vector2(0, 10.0 * g), 10.0 * g, PI, TAU, 8, Color(iron, al), 4.0)
	else:
		# The front: a see-through skirt over the body, and the lip's front half.
		var skirt := PackedVector2Array([lip + Vector2(-w * 0.5, 0), lip + Vector2(-w * 0.36, -h * 0.4),
			lip + Vector2(w * 0.36, -h * 0.4), lip + Vector2(w * 0.5, 0)])
		v.draw_colored_polygon(skirt, Color(iron, 0.35 * al))
		v.draw_set_transform(lip, 0.0, Vector2(1.0, 0.3))
		v._arc(Vector2.ZERO, w * 0.5, 0.0, PI, 12, Color(style().ink, 0.8 * al), 8.0)
		v._arc(Vector2.ZERO, w * 0.5, 0.0, PI, 12, Color(colors[0], al), 4.0)
		v.draw_set_transform(Vector2.ZERO)


func _bell_lift(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var up := float(since_end(run)) * 3.0
	var lip := feet - Vector2(0, up)
	v._inked(_bell_pts(lip, BELL_H * g, BELL_W * g), Color(style().iron.lerp(colors[0], 0.25), 0.6 * al), 3.0)


# --- The eye and the lotus (Inner Awakening) ---

func _eye(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var since := since_active(run) if int(run.ended) < 0 else 30 + since_end(run)
	var open := _gather(run) * (1.0 - clampf(float(since - 20) / 30.0, 0.0, 1.0))
	if open <= 0.02:
		return
	var c := feet - Vector2(0, ArenaView.RIG.neck_height + 30.0 + EYE_LIFT * g)
	var half := EYE * g
	var lid := half * 0.45 * open
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for n in 11:
		var u := float(n) / 10.0
		var x := lerpf(-half, half, u)
		var y := sin(u * PI) * lid
		top.append(c + Vector2(x, -y))
		bot.append(c + Vector2(x, y))
	var shape := top.duplicate()
	var back := bot.duplicate()
	back.reverse()
	shape.append_array(back.slice(1, back.size() - 1))
	v._inked(shape, Color(colors[1], al), 3.5)
	v._facet(c, lid * 0.85, Color(colors[0], al))
	v._facet(c, lid * 0.4, Color(style().ink, al))
	# Rays round the eye once it is open.
	if since >= 0:
		for k in 10:
			var ang := TAU * k / 10.0 + tick() * 0.03
			var r0 := half * 1.15
			band_line(c + Vector2.from_angle(ang) * r0, c + Vector2.from_angle(ang) * (r0 + 18.0 * g), Color(colors[0], al), 3.0, 2.0, 0.6)


## A lotus opening on the floor at the feet, its petals blasting out when it strikes.
func _lotus(run: Dictionary, feet: Vector2, al: float, since: int) -> void:
	var colors: Array = run.colors
	var reach := maxf(float(run.reach), 60.0)
	var open := _gather(run)
	var out := 0.0 if since < 0 else ease_out(clampf(float(since) / 14.0, 0.0, 1.0))
	wash(feet, reach, Color(colors[0], 0.18 * al))
	for layer in 2:
		for k in PETALS:
			var ang := TAU * (k + 0.5 * layer) / PETALS
			var dist := reach * (0.25 + 0.2 * layer) * open + reach * 0.9 * out
			var c := ground(feet, Vector2.from_angle(ang) * dist)
			on_floor(c)
			var size := reach * PETAL * (1.0 - 0.25 * layer) * open
			v._inked(lune(Vector2.ZERO, size, Vector2.from_angle(ang), 0.42), Color(colors[layer], al * (1.0 - out * 0.7)), 2.5)
			upright()


# --- The arms (Thousand Palms) ---

func _arms(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var open := _gather(run)
	var root := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	for k in count(ARMS):
		var u := float(k) / (ARMS - 1)
		var ang := -PI * 0.5 + (u * 2.0 - 1.0) * ARM_FAN * open
		var length := ARM * g * (0.75 + 0.25 * sin(u * PI)) * open
		var wave := sin(tick() * 0.3 + k) * 0.06
		var dir := Vector2.from_angle(ang + wave)
		var hand := root + dir * length
		band_line(root + dir * 14.0, hand - dir * 12.0, Color(colors[0], al), 5.0 * g, 3.0, 0.85)
		palm(hand, 32.0 * g * open, dir, colors[1] if k % 2 == 0 else colors[0], al)
		if since_active(run) >= 0 and k % 2 == 0:
			v._draw_flame(hand - Vector2(0, 8.0), 20.0 * g, colors, al, int(run.seed) + k)


# --- The wheel (Samsara) ---

func _wheel_up(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var rise := _gather(run)
	var hub := feet - Vector2(0, WHEEL_HUB * g * rise)
	_wheel(hub, WHEEL_R * g * rise, 1.0, tick() * 0.08, colors, al)


func _wheel_floor(run: Dictionary, feet: Vector2, al: float, lay: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	# Laying down: the hub sinks to the floor and the wheel flattens to the floor's squash.
	var hub := feet - Vector2(0, WHEEL_HUB * g * (1.0 - lay))
	var r := lerpf(WHEEL_R * g, ORBIT_R, lay)
	_wheel(hub, r, lerpf(1.0, ArenaView.Y_SCALE, lay), tick() * 0.08, colors, al)


## A spoked wheel round `c`: a rim, spokes, a hub; `squash` flattens it onto the floor.
func _wheel(c: Vector2, r: float, squash: float, turn: float, colors: Array, al: float) -> void:
	v.draw_set_transform(c, 0.0, Vector2(1.0, squash))
	v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(style().ink, 0.8 * al), 12.0)
	v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(colors[0], al), 7.0)
	v._arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 24, Color(colors[1], 0.8 * al), 2.0)
	for k in SPOKES:
		var dir := Vector2.from_angle(turn + TAU * k / SPOKES)
		v.draw_line(dir * r * 0.18, dir * r * 0.95, Color(style().ink, 0.8 * al), 7.0)
		v.draw_line(dir * r * 0.18, dir * r * 0.95, Color(colors[0], al), 3.5)
		v._facet(dir * r, r * 0.08, Color(colors[1], al))
	v._facet(Vector2.ZERO, r * 0.2, Color(style().ink, 0.85 * al))
	v._facet(Vector2.ZERO, r * 0.14, Color(colors[0], al))
	v.draw_set_transform(Vector2.ZERO)
