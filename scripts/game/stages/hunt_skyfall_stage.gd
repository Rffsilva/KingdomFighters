extends HuntStage
## Volleys from the sky onto a zone (Arrow Eclipse, both Arrow Storms, Rain of Spears, Hunt of the Beasts): the
## caster looses missiles up through its startup while a target closes on the floor; the variant's emblem
## hangs over the zone (an eclipse blotting a burning sun, a high arc of arrows, a wheel of arrows, javelins
## hanging point down, a great net), the missiles fall one by one with their shadows tightening below and
## stand in the floor where they land; the field of shafts stays a moment. The zone follows the volley's
## projectile (a storm that rains on the nearest enemy moves with it).
## Spaces: the target and the shadows on the floor (squashed), the shafts standing on it, the emblem and the
## falling missiles in the air over the zone with its shadow under it.

const LOOK := &"hunt_skyfall"
const AFTER_TICKS := 220
## The emblem's height over the zone and its radius by the zone's radius.
const SKY_HEIGHT := 165.0
const EMBLEM_SHARE := 0.62
## Ticks a missile falls, its length; the height it falls from.
const FALL_TICKS := 9
const MISSILE_LENGTH := {&"arrow": 120.0, &"javelin": 210.0}
const FALL_HEIGHT := 240.0
## Missiles fired up from the caster through the startup.
const UP_SHOTS := 7
const UP_LENGTH := 90.0
const ARROW_W := 8.0
const FLASH_R := 30.0
const BEAST_SIZE := 86.0
const BEASTS := 3
## Drops when the variant gives none; the shafts standing after (most).
const DROPS := 24
const STUCK_MAX := 40
## The arc variant: how high its arc of arrows rises.
const ARC_HEIGHT := 190.0
## The cloud variant: arrows in its wheel, its turn a tick.
const WHEEL_ARROWS := 14
const WHEEL_TURN := 0.06
## The net variant: cells a side, how high it falls from, ticks it falls.
const NET_CELLS := 6
const NET_FALL_HEIGHT := 150.0
const NET_FALL_TICKS := 14
## The net once the beasts have run: after this many ticks lying it settles over this many ticks to this share of its
## alpha and this share of its rope width, so the fighters read.
const NET_SETTLE_AT := 26
const NET_SETTLE_TICKS := 12
const NET_SETTLE_ALPHA := 0.4
const NET_SETTLE_THIN := 0.45
const RING_W := 5.0
const MARK_DEPTH := 3.0
const RAY_W := 0.28


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return 600


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	var head: ActionData = run.action
	var data := head.projectile
	run.zone = f.pos + Vector2i(sim_dir(f.facing) * float(data.spawn_distance if data else 160) * CombatSim.UNITS_PER_PX)
	run.zone_r = float(data.radius if data else 100)
	run.life = data.lifetime if data else 40
	run.spawn = head.startup


## The zone follows the live volley.
func _zone(run: Dictionary) -> Vector2:
	var live := shots(run)
	if not live.is_empty():
		run.zone = (live[0] as ProjectileState).pos
	return to_screen(run.zone)


## The zone's radius as drawn: the rung's size, never past what the volley covers.
func _zone_r(run: Dictionary) -> float:
	return minf(float(run.zone_r) * scale_of(run), hit_radius(run, float(run.zone_r) * scale_of(run)))


func _missile(run: Dictionary) -> StringName:
	return StringName(variant(run).get("missile", &"arrow"))


func _drops(run: Dictionary) -> int:
	return int(variant(run).get("drops", DROPS))


## The tick (from the run's start) drop k lands, spread over the volley's life.
func _land(run: Dictionary, k: int) -> int:
	var n := _drops(run)
	var span := maxi(int(run.life) - 4, 4)
	return int(run.spawn) + 2 + int(float(k) * span / maxf(n, 1.0)) + int(noise(k, int(run.seed)) * 3.0)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_air(run, al)


# --- Drawing ---

func _floor(run: Dictionary, al: float) -> void:
	var zone := _zone(run)
	var colors: Array = run.colors
	var r := _zone_r(run)
	var t := run_tick(run)
	var raining := t < int(run.spawn) + int(run.life)
	var k_name := kind(run)
	if raining:
		var p := clampf(float(t + 1) / float(run.spawn), 0.0, 1.0)
		# The emblem's shadow on the zone, deepening as it comes on.
		var sky := k_name in [&"eclipse", &"cloud"]
		wash(zone, r * 1.15, Color(style().ink if sky else colors[0], (0.3 if sky else 0.14) * al * p))
		# The target: a ring closing in, four ticks pointing at the centre (all on the floor).
		var close := 1.0 + 0.4 * (1.0 - ease_out(p))
		solid_ring(zone, r * close, RING_W, Color(colors[0], 1.0), 0.9 * al)
		for n in 4:
			var d := Vector2.from_angle(TAU * n / 4.0 + PI * 0.25)
			floor_crack(PackedVector2Array([ground(zone, d * r * close * 1.12), ground(zone, d * r * close * 0.78)]), 8.0, MARK_DEPTH,
				Color(colors[1], 1.0), al, 0.8)
		if k_name == &"net":
			_net_floor(run, zone, r, colors, al, t)
	# The shafts standing where the drops landed.
	var stuck_n := mini(_drops(run), count(STUCK_MAX))
	var length: float = MISSILE_LENGTH.get(_missile(run), 46.0) * 0.55
	for k in stuck_n:
		if t < _land(run, k):
			continue
		var at := scatter(zone, r, run, k)
		var lean := (noise(k, 17) - 0.5) * 0.7
		stuck(at, lean, length, colors, al, &"javelin" if _missile(run) == &"javelin" else &"arrow")


func _net_floor(run: Dictionary, zone: Vector2, r: float, colors: Array, al: float, t: int) -> void:
	var u := clampf(float(t - int(run.spawn) + NET_FALL_TICKS) / NET_FALL_TICKS, 0.0, 1.0)
	if u >= 1.0:
		var settle := clampf(float(t - int(run.spawn) - NET_SETTLE_AT) / NET_SETTLE_TICKS, 0.0, 1.0)
		net(zone, r * 0.95, NET_CELLS, colors, al * lerpf(1.0, NET_SETTLE_ALPHA, settle), 0.0, 0.0, lerpf(1.0, NET_SETTLE_THIN, settle))
	else:
		drop_shadow(zone, NET_FALL_HEIGHT * (1.0 - u), r * 0.9, al)


func _air(run: Dictionary, al: float) -> void:
	var zone := _zone(run)
	var colors: Array = run.colors
	var r := _zone_r(run)
	var t := run_tick(run)
	var spawn := int(run.spawn)
	var life := int(run.life)
	var k_name := kind(run)
	var sky := zone - Vector2(0, SKY_HEIGHT * scale_of(run))
	# The caster looses its missiles up through the startup (while it still stands there).
	if t < spawn + 4 and not ended(run):
		var me := chest(to_screen(run.pos))
		for n in count(UP_SHOTS):
			var u := fposmod(float(t) / 6.0 + float(n) / UP_SHOTS, 1.0)
			var tip := me + Vector2((float(n) - UP_SHOTS * 0.5) * 6.0 * u, -40.0 - 260.0 * u)
			arrow(tip, Vector2(0.08 * (n - UP_SHOTS * 0.5), -1.0), UP_LENGTH, colors, al * (1.0 - u), ARROW_W)
	var fade := 1.0 - clampf(float(t - spawn - life) / 20.0, 0.0, 1.0)
	match k_name:
		&"eclipse":
			_eclipse(sky, r, colors, al * fade, t, spawn, int(run.seed))
		&"arc":
			_arc_volley(run, zone, r, colors, al, t, spawn)
		&"cloud":
			_wheel(sky, r, colors, al * fade, t, spawn)
		&"hang":
			_hang(run, zone, r, colors, al, t)
		&"net":
			_net_air(run, zone, r, colors, al, t, spawn)
	# The drops fall, their shadows tightening below.
	if k_name == &"hang":
		return
	var missile := _missile(run)
	var length: float = MISSILE_LENGTH.get(missile, 46.0) * scale_of(run)
	for k in _drops(run):
		var land := _land(run, k)
		var since := t - (land - FALL_TICKS)
		if since < 0 or since >= FALL_TICKS + 3:
			continue
		var at := scatter(zone, r, run, k)
		if since >= FALL_TICKS:
			impact(at - Vector2(0, 10.0), at, FLASH_R, colors, al, float(since - FALL_TICKS) / 3.0, k)
			continue
		var u := float(since + 1) / FALL_TICKS
		var height := FALL_HEIGHT * (1.0 - u * u)
		var slant := Vector2((noise(k, 23) - 0.5) * 0.4, 1.0).normalized()
		var tip := at - Vector2(0, height) - slant * 0.0
		drop_shadow(at, height, 16.0, al)
		bold_trail(tip - slant * length * 0.8, -slant, 160.0, 16.0, colors, 0.7 * al)
		if missile == &"javelin":
			javelin(tip, slant, length, colors, al, height)
		else:
			arrow(tip, slant, length, colors, al, ARROW_W, height)


## A burning sun over the zone that a black disc slides across through the startup; the corona flares.
func _eclipse(sky: Vector2, r: float, colors: Array, al: float, t: int, spawn: int, seed: int) -> void:
	if al <= 0.01:
		return
	var p := ease_out(float(t + 1) / spawn)
	var sun := r * EMBLEM_SHARE
	# The corona: blade flames in a ring lying parallel to the floor round the sun (far ones behind it, near ones in
	# front), longer once it is covered; the sun and the black moon are balls.
	drop_shadow(sky + Vector2(0, SKY_HEIGHT), SKY_HEIGHT, sun, al)
	var rays := 16
	for near in [false, true]:
		if near:
			solid_ball(sky, sun, Color(colors[1], 1.0), al)
			var cover := sky + Vector2((1.0 - p) * sun * 1.9, -(1.0 - p) * sun * 0.4)
			solid_ball(cover, sun * 0.96, Color(style().void_color, 1.0), al)
		for n in rays:
			var ang := TAU * n / rays + t * 0.01
			if (sin(ang) >= 0.0) != near:
				continue
			var long := sun * (1.25 + 0.35 * p + 0.15 * noise(n, seed + t / 4))
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			solid_blade(sky + d * sun * 0.9, sky + d * long, sun * RAY_W, Color(colors[0], 1.0), al)


func _arc_volley(run: Dictionary, zone: Vector2, r: float, colors: Array, al: float, t: int, spawn: int) -> void:
	var me := chest(to_screen(run.origin))
	var length := MISSILE_LENGTH[&"arrow"] * scale_of(run)
	# The arc's path as a dashed line on the way.
	var p := clampf(float(t + 1) / spawn, 0.0, 1.0)
	if t < spawn + 12:
		var dash_al := al * (1.0 if t < spawn else 1.0 - float(t - spawn) / 12.0)
		for n in 14:
			var u0 := float(n) / 14.0
			if u0 > p:
				break
			band_line(lob(me, zone, u0, ARC_HEIGHT), lob(me, zone, u0 + 0.035, ARC_HEIGHT), Color(colors[1], dash_al), 8.0)
	# A sheaf of arrows rides the arc.
	if t >= 2 and t < spawn + 2:
		var u := clampf(float(t - 2) / spawn, 0.0, 1.0)
		for n in count(9):
			var uu := clampf(u - n * 0.025, 0.0, 1.0)
			var off := Vector2((noise(n, 31) - 0.5) * r, (noise(n, 33) - 0.5) * 30.0) * uu
			var at := lob(me, zone, uu, ARC_HEIGHT) + off
			var dir := lob(me, zone, minf(uu + 0.03, 1.0), ARC_HEIGHT) + off - at
			var high := CHEST_LIFT + lob_height(uu, ARC_HEIGHT)
			arrow(at, dir, length, colors, al, ARROW_W, high)
			drop_shadow(me.lerp(zone, uu) + Vector2(0, CHEST_LIFT) + off * 0.5, high, 6.0, al)


## A wheel of arrows turning over the zone, nocked tail to tip, raining while it lasts.
func _wheel(sky: Vector2, r: float, colors: Array, al: float, t: int, spawn: int) -> void:
	if al <= 0.01:
		return
	var p := ease_out(float(t + 1) / spawn)
	var rr := r * EMBLEM_SHARE * (0.5 + 0.5 * p) * 1.2
	var length := MISSILE_LENGTH[&"arrow"]
	drop_shadow(sky + Vector2(0, SKY_HEIGHT), SKY_HEIGHT, rr, al)
	solid_disc(sky, rr * 0.35, acos(0.45), Color(style().ink.lerp(colors[0], 0.3), 0.9), al)
	for n in count(WHEEL_ARROWS):
		var ang := TAU * n / WHEEL_ARROWS + t * WHEEL_TURN
		var at := sky + Vector2(cos(ang), sin(ang) * 0.45) * rr
		var tangent := Vector2(-sin(ang), cos(ang) * 0.45)
		arrow(at, tangent, length * 0.8, colors, al * (0.6 + 0.4 * (sin(ang) * 0.5 + 0.5)), ARROW_W)
	solid_loop(sky, rr * 1.05, rr * 1.05 * 0.45, 0.0, 8.0, Color(colors[0], 1.0), 0.6 * al)


## Javelins hang point down in a ring over the zone through the startup, then drop one each hit.
func _hang(run: Dictionary, zone: Vector2, r: float, colors: Array, al: float, t: int) -> void:
	var n_drops := _drops(run)
	var length: float = MISSILE_LENGTH[&"javelin"] * scale_of(run)
	var p := ease_out(float(t + 1) / int(run.spawn))
	for k in n_drops:
		var at := ground(zone, Vector2.from_angle(TAU * k / n_drops + 0.4) * r * 0.62)
		var land := _land(run, k)
		var since := t - (land - FALL_TICKS)
		var down := Vector2(0.0, 1.0)
		if since < 0:
			var hang_y := FALL_HEIGHT * 0.85 + 10.0 * sin(t * 0.15 + k)
			drop_shadow(at, hang_y, 18.0, al * p)
			javelin(at - Vector2(0, hang_y) + down * length * 0.5 * p, down, length, colors, al * p, hang_y)
		elif since < FALL_TICKS:
			var u := float(since + 1) / FALL_TICKS
			var tip := at - Vector2(0, FALL_HEIGHT * 0.85 * (1.0 - u * u))
			drop_shadow(at, FALL_HEIGHT * 0.85 * (1.0 - u * u), 20.0, al)
			bold_trail(tip - down * length * 0.8, -down, 180.0, 18.0, colors, 0.7 * al)
			javelin(tip, down, length, colors, al, FALL_HEIGHT * 0.85 * (1.0 - u * u))
		elif since < FALL_TICKS + 6:
			impact(at - Vector2(0, 10.0), at, FLASH_R * 1.3, colors, al, float(since - FALL_TICKS) / 6.0, k)


## The great net: thrown up over the zone through the startup, it falls and lands (the floor half draws it
## lying); javelins come in from its edges.
func _net_air(run: Dictionary, zone: Vector2, r: float, colors: Array, al: float, t: int, spawn: int) -> void:
	var u := clampf(float(t - spawn + NET_FALL_TICKS) / NET_FALL_TICKS, 0.0, 1.0)
	if u < 1.0 and t >= 2:
		var rise := clampf(float(t) / maxf(spawn - NET_FALL_TICKS, 1.0), 0.0, 1.0)
		var h := NET_FALL_HEIGHT * (rise if u <= 0.0 else 1.0 - u * u)
		var c := zone - Vector2(0, h)
		drop_shadow(zone, h, r * 0.6, al)
		net(c, r * (0.5 + 0.45 * maxf(u, rise * 0.6)), NET_CELLS, colors, al, -18.0 * (1.0 - u), 0.0)
	# Spectral beasts charge across the net once it lies: wolves and a great cat.
	if t >= spawn - 2 and not ended(run):
		var run_t := t - spawn + 2
		for b in BEASTS:
			var lane := (float(b) / (BEASTS - 1) - 0.5) * r * 1.3
			var bu := fposmod(float(run_t) * 0.025 + float(b) * 0.27, 1.0)
			var from := ground(zone, Vector2(-r * 1.1, lane))
			var to := ground(zone, Vector2(r * 1.1, lane))
			var foot := from.lerp(to, bu)
			var size := BEAST_SIZE * (1.0 if b == 1 else 0.8)
			var ghost := Color(colors[0], 1.0).lerp(Color(colors[1], 1.0), 0.2)
			cast(foot, size * 0.4, size * 0.6, al)
			if b == 1:
				lion_solid(foot - Vector2(0, size * 0.65), size, 1.0, ghost, ghost.darkened(0.35), colors[1], al, sin(run_t * 0.5) * size * 0.2)
			else:
				wolf_solid(foot - Vector2(0, size * 0.6), size, 1.0, ghost, colors[1], al, sin(run_t * 0.5 + b) * size * 0.2)
