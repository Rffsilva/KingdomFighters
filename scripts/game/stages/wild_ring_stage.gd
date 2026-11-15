extends "res://scripts/game/stages/wild_parts.gd"
## The trophy rings (Ashen Whirl, Axe Storm, Wyrm's Sweep, Hexing Ring, Grasping Dead). Cinders: a scythe sweeps
## the ring at the reach while cinders spiral out. Axes: two greataxes orbit at the reach, their back halves
## behind the caster. Tail: a spiked, scaled tail sweeps the whole circle along the floor. Hex: runes of curse
## stand up round the ring and burst outward. Hands: skeletal hands claw up out of the floor round the ring and
## hold; the ring of graves stays.

const LOOK := &"wild_ring"
const AFTER_TICKS := 120
## Cinders spiralling out, the scythe's size (px).
const CINDERS := 24
## The ember ring: its floor ring width (px), the cinder size and the flame size (px), and how long the cinders glow (share of the sweep).
const EMBER_RING_W := 9.0
const CINDER_R := 9.0
const EMBER_FLAME := 38.0
const EMBER_HOLD := 0.7
const SCYTHE := 100.0
## The ring closes in from this much past the reach (share) while it gathers.
const RING_GATHER := 0.1
## Axes orbiting, their size (px), height over the floor.
const AXES := 4
const AXE := 70.0
const AXE_HEIGHT := 34.0
## The tail: its segments and their spikes.
const TAIL_SEGMENTS := 14
const TAIL_W := 40.0
## Runes standing round the hex ring, their size; hands round the graves' ring, their size.
const RUNES := 10
const RUNE := 46.0
const HANDS := 10
const HAND := 66.0


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	if mode(run) == &"hands":
		for p in run_projectiles(run):
			return float(p.action.projectile.radius) if p.action.projectile != null else 120.0
		return 120.0
	return hit_radius(run, maxf(float(run.reach), 90.0))


func _since(run: Dictionary) -> int:
	var a: ActionData = run.action
	return since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)


## 0 to 1 through the active frames (and a little after).
func _sweep(run: Dictionary) -> float:
	var a: ActionData = run.action
	return clampf(float(_since(run) + 1) / (a.active + 6), 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var since := _since(run)
	var m := mode(run)
	var gather := ease_out(startup_share(run)) if since < 0 else 1.0
	wash(feet, reach, Color(colors[0], 0.16 * al * gather))
	floor_ring(feet, reach * (1.0 + RING_GATHER * (1.0 - gather)), Color(colors[0], al * gather * (0.6 if since < 0 else 1.0)), EMBER_RING_W if m == &"cinders" else 3.0)
	if since == 0:
		light(feet, reach * 2.0, colors[0])
	match m:
		&"cinders":
			if since >= 0:
				_cinders(run, feet, al)
		&"tail":
			if since >= 0:
				_tail(run, feet, al)
		&"hex":
			for k in RUNES:
				rune(ground(feet, Vector2.from_angle(TAU * k / RUNES) * reach * 0.8), RUNE * 0.6, int(run.seed) + k, colors[1], al * gather, true)
			_runes(run, feet, al, false)
		&"hands":
			_hands(run, feet, al, false)
		&"axes":
			_axes(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match mode(run):
		&"axes":
			_axes(run, feet, al, true)
		&"hex":
			_runes(run, feet, al, true)
		&"hands":
			_hands(run, feet, al, true)
		&"cinders":
			if _since(run) >= 0:
				_scythe(run, feet, al)


func _cinders(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var u := _sweep(run)
	for k in count(CINDERS):
		var ang := TAU * k / CINDERS + u * 3.0
		var c := ground(feet, Vector2.from_angle(ang) * reach * (0.4 + 0.8 * u)) - Vector2(0, 20.0 * sin(u * PI + k))
		solid_ball(c, CINDER_R, colors[k % 2], al * (1.0 - u * 0.3 * EMBER_HOLD), false)
	for k in count(8):
		flame(ground(feet, Vector2.from_angle(TAU * k / 8.0 + u) * reach * 0.95), EMBER_FLAME * grand(run), colors, al * (1.0 - u * 0.3), k + tick() / 3)


func _scythe(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var u := _sweep(run)
	if u >= 1.0:
		return
	var ang := u * TAU * 1.2
	var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
	var tip := feet - Vector2(0, 30.0) + dir * _reach(run) * 0.85
	solid_blade(chest(feet), tip, 7.0, style().wood_dark.lightened(0.1), al)
	thick(lune(tip, SCYTHE * g * 0.5, dir.orthogonal(), 0.3), side_vec(7.0), colors[0], al, 3.0)
	blade_arc(feet, _reach(run) * 0.85, ang - 1.2, ang, 9.0, Color(colors[0], 0.8), al, ArenaView.Y_SCALE)


## An orbiting axe is the kit's axe (haft, thick iron head) this share of the old size.
const AXE_EMBLEM := 0.78
## The axes orbit at this share of the reach, each at most this share of it in size.
const AXE_ORBIT := 0.6
const AXE_PER_REACH := 0.3
## The axes keep spinning this many ticks past the active frames.
const AXE_HOLD := 30


func _axes(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var since := _since(run)
	var a: ActionData = run.action
	if since < -4 or since > a.active + AXE_HOLD:
		return
	var r := _reach(run) * AXE_ORBIT
	var axe_size := minf(AXE * g * AXE_EMBLEM, _reach(run) * AXE_PER_REACH)
	var spin := tick() * 0.5
	for k in AXES:
		var ang := spin + TAU * k / AXES
		if (sin(ang) >= 0.0) != front:
			continue
		var dir := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
		var c := feet + dir * r - Vector2(0, AXE_HEIGHT * g)
		var tangent := Vector2(-sin(ang), cos(ang) * ArenaView.Y_SCALE).normalized()
		drop_shadow(Vector2(c.x, feet.y + dir.y * r), AXE_HEIGHT * g, axe_size * 1.3, al * 0.7)
		emblem(&"axe", c, axe_size, colors, al, tangent, spin + k * 1.7, false)
		blade_arc(feet - Vector2(0, AXE_HEIGHT * g), r, ang - 0.9, ang, 7.0, Color(colors[1], 0.5), al, ArenaView.Y_SCALE, 6)


func _tail(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var u := _sweep(run)
	if u >= 1.0:
		return
	var head := u * TAU * 1.1
	var reach := _reach(run)
	for n in TAIL_SEGMENTS:
		var s := float(n) / TAIL_SEGMENTS
		var ang := head - 1.6 * s
		var r := reach * (0.2 + 0.75 * (1.0 - s * 0.2))
		var c := ground(feet, Vector2.from_angle(ang) * r * (0.3 + 0.7 * (1.0 - s)) + Vector2.from_angle(ang) * reach * 0.2)
		var w := TAIL_W * g * (1.0 - 0.7 * (1.0 - s))
		solid_ball(c, w * 0.55, colors[0], al)
		if n % 2 == 0:
			spike(c - Vector2(0, w * 0.3), w * 0.9, w * 0.5, colors[1], al)


func _runes(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var since := _since(run)
	if since < 0:
		return
	var u := ease_out(clampf(float(since) / 14.0, 0.0, 1.0))
	var fade := al * (1.0 - clampf(float(since - 14) / 14.0, 0.0, 1.0))
	for k in RUNES:
		var ang := TAU * k / RUNES
		var foot := ground(feet, Vector2.from_angle(ang) * _reach(run) * (0.7 + 0.3 * u))
		if in_front(foot, feet) != front:
			continue
		cast(foot, 9.0, RUNE * 1.3, fade)
		solid_box(foot, RUNE * 0.9, RUNE * 0.4, RUNE * 1.3, style().stone_light, fade)
		rune(foot - Vector2(0, RUNE * 0.55), RUNE * 0.7 * grand(run), int(run.seed) + k, colors[0], fade, false)


func _hands(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var g := grand(run)
	var since := _since(run)
	if since < 0:
		return
	var origin := to_screen(run.origin)
	var up := ease_out(clampf(float(since + 1) / 8.0, 0.0, 1.0))
	for k in HANDS:
		var ang := TAU * (k + 0.5 * noise(k, int(run.seed))) / HANDS
		var foot := ground(origin, Vector2.from_angle(ang) * _reach(run) * (0.6 + 0.35 * noise(k, 3)))
		if in_front(foot, feet) != front:
			continue
		var curl := 0.3 + 0.5 * (0.5 + 0.5 * sin(tick() * 0.2 + k))
		floor_pit(foot, 12.0 * g, 12.0 * g * ArenaView.Y_SCALE, 4.0, style().ink, al)
		bone_hand(foot, HAND * g * up, curl, al, 1.0 if k % 2 == 0 else -1.0)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.origin)
	var reach := _reach(run)
	if mode(run) == &"hands":
		# The grasping dead stay while the zone holds.
		if not run_projectiles(run).is_empty():
			_hands(run, feet + Vector2(0, -10000), al, true)
		floor_wave(feet, reach * 0.9, 8.0, 3.0, style().stone, 0.8 * al)
		return
	floor_ring(feet, reach * 0.85, Color((colors[0] as Color).darkened(0.5), 0.6 * al), 4.0)
	cracks(feet, reach * 0.6, 6, int(run.seed), (colors[0] as Color).darkened(0.5), al * 0.5)
