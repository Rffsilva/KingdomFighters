extends HuntStage
## Rain in a ring round the caster after a leap (Hunter's Moon, Death From Above, Needle Rain): a ring closes
## on the floor at the area's true reach while the variant's emblem rises over the caster (a great red moon, a
## wheel of spinning axes, a green cloud of needles); each hit drops a wave of missiles round the ring, each
## with its shadow tightening below; they stay where they land (arrows standing in a ring, axes bitten into
## the floor, poison puddles).
## Spaces: the ring, shadows and puddles on the floor; the moon, the wheel and the falling missiles in the air
## over the caster and the ring; the shafts and axes standing in the floor.

const LOOK := &"hunt_ring_rain"
const AFTER_TICKS := 110
## The emblem's height over the caster and size.
const EMBLEM_HEIGHT := 150.0
const MOON_RADIUS := 58.0
const WHEEL_RADIUS := 100.0
const CLOUD_RADIUS := 100.0
## A thrown axe's size.
const AXE_SIZE := 78.0
const FLASH_R := 36.0
## Missiles a hit (by the variant), ticks one falls, the height it falls from.
const PER_HIT := 6
const FALL_TICKS := 8
## Axes fall slower, so each one reads; the red ring they land in.
const AXE_FALL_TICKS := 14
const AXE_RING := 46.0
## At most this many axes fall, one every AXE_GAP ticks.
const AXE_MAX := 8
const AXE_GAP := 5
## Landing dust of an axe: ticks it lingers, its radius, the share of the impact's life, its alpha.
const DUST_TICKS := 22
const DUST_R := 62.0
const DUST_ALPHA := 0.85
const IMPACT_TICKS := 4
const FALL_HEIGHT := 200.0
## Most missiles left lying after.
const LEFT_MAX := 36
## Arrows and needles left standing: at most this many, kept this many ticks after landing, then fading over FADE.
const STUCK_MAX := 18
const STUCK_HOLD := 14
const STUCK_FADE := 26
## Needle Rain's cloud: share of its old size and alpha.
const CLOUD_SIZE := 0.8
const CLOUD_ALPHA := 0.55
const RING_W := 6.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return 600


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	var c := to_screen(run.origin)
	var colors: Array = run.colors
	var a: ActionData = (run.action as ActionData) if not ended(run) else null
	var t := run_tick(run)
	var head := _head(run)
	var p := ease_out(float(t + 1) / maxf(head.startup, 1.0))
	var end_fade := 1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0) if ended(run) else 1.0
	var sky := c - Vector2(0, EMBLEM_HEIGHT * scale_of(run) * (0.6 + 0.4 * p))
	var ea := al * p * end_fade
	match kind(run):
		&"moon":
			var mr := MOON_RADIUS * scale_of(run)
			v._facet(sky, mr * 1.5, Color(colors[0], 0.25 * ea))
			drop_shadow(c, c.y - sky.y, mr, ea)
			solid_ball(sky, mr, Color(style().health, 1.0), ea)
			for n in 3:
				solid_ball(sky + Vector2(mr * (0.2 + 0.25 * n) - mr * 0.3, mr * (0.15 * n - 0.2)), mr * 0.1, Color(style().ink, 0.45), ea, false)
		&"axes":
			pass
		&"needles":
			var cr := CLOUD_RADIUS * scale_of(run)
			cloud(sky, c, cr * 1.3 * CLOUD_SIZE, style().ink.lerp(colors[0], 0.22), CLOUD_ALPHA * ea, int(run.seed), 8)
			for n in count(12):
				var o := Vector2((noise(n, 9) - 0.5) * 2.0 * cr, (noise(n, 11) - 0.5) * cr * 0.3)
				needle(sky + o + Vector2(0, 30), Vector2(0, 1), 64.0, colors, ea, c.y - sky.y)
	if a == null:
		return
	# The waves fall.
	var since := t - head.startup
	var length := 96.0 * scale_of(run)
	for k in _total(run):
		var land := _land(run, k)
		var fall := AXE_FALL_TICKS if kind(run) == &"axes" else FALL_TICKS
		var s := since - (land - fall)
		if s < 0 or s >= fall + (DUST_TICKS if kind(run) == &"axes" else IMPACT_TICKS):
			continue
		var at := _spot(run, c, k)
		if s >= fall:
			var lu := float(s - fall)
			if lu < IMPACT_TICKS:
				impact(at - Vector2(0, 10.0), at, FLASH_R * (1.6 if kind(run) == &"axes" else 1.0), colors, al, lu / IMPACT_TICKS, k)
			if kind(run) == &"axes":
				var du := lu / DUST_TICKS
				cloud(at - Vector2(0, 12.0 + 14.0 * du), at, DUST_R * (0.7 + 0.5 * ease_out(du)), Color(style().bone, 1.0), DUST_ALPHA * al * (1.0 - du), k, 7)
			continue
		var u := float(s + 1) / fall
		var drop := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u))
		if kind(run) == &"axes":
			solid_ring(at, AXE_RING * (1.4 - 0.5 * u), RING_W, Color(colors[0], 1.0), al * (0.4 + 0.6 * u))
			light_pool(at, AXE_RING * 1.3, Color(colors[0], 1.0), 0.7 * al * u)
		var slant := (at - sky).normalized() if kind(run) != &"needles" else Vector2(0, 1)
		var high := FALL_HEIGHT * (1.0 - u * u)
		drop_shadow(at, high, 30.0 if kind(run) == &"axes" else 16.0, al)
		match kind(run):
			&"axes":
				axe(drop, AXE_SIZE * scale_of(run), t * 0.9 + k, colors, al, high)
			&"needles":
				bold_trail(drop, -slant, length * 1.2, 12.0, colors, 0.6 * al)
				needle(drop, slant, length * 0.8, colors, al, high)
			_:
				bold_trail(drop, -slant, length * 1.3, 14.0, colors, 0.6 * al)
				arrow(drop, slant, length, colors, al, 8.0, high)


func _head(run: Dictionary) -> ActionData:
	return run.action if part(run) == 0 or ended(run) else run.action


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 60.0)


func _total(run: Dictionary) -> int:
	var n := int(run.hits) * int(variant(run).get("per_hit", PER_HIT))
	return mini(n, AXE_MAX) if kind(run) == &"axes" else n


## The tick (from the active start) missile k lands: one wave a hit, spread a little.
func _land(run: Dictionary, k: int) -> int:
	if kind(run) == &"axes":
		return k * AXE_GAP
	var per := int(variant(run).get("per_hit", PER_HIT))
	var a: ActionData = run.action
	var every := maxi(a.rehit_interval, 2)
	return (k / per) * every + int(noise(k, int(run.seed)) * every * 0.8)


## Where missile k lands: arrows fill the ring from its rim in, axes a ring at the rim turning each wave,
## needles anywhere inside.
func _spot(run: Dictionary, c: Vector2, k: int) -> Vector2:
	var r := _reach(run)
	var per := int(variant(run).get("per_hit", PER_HIT))
	var wave := k / per
	match kind(run):
		&"axes":
			return ground(c, Vector2.from_angle(TAU * (k % per) / per + wave * 0.5) * r * 0.85)
		&"needles":
			return scatter(c, r, run, k, 0.25)
		_:
			var waves := maxi(int(run.hits), 1)
			var dist := r * (0.95 - 0.6 * float(wave) / waves)
			return ground(c, Vector2.from_angle(TAU * (k % per + 0.5 * (wave % 2)) / per) * dist)


func _floor(run: Dictionary, al: float) -> void:
	var c := to_screen(run.origin)
	var colors: Array = run.colors
	var r := _reach(run)
	var a: ActionData = run.action
	var t := run_tick(run)
	var p := ease_out(float(t + 1) / maxf(a.startup, 1.0)) if part(run) == 0 and not ended(run) else 1.0
	var since := t - a.startup if not ended(run) else 999 + since_end(run)
	if not ended(run):
		var tint: Color = style().health if kind(run) == &"moon" else colors[0]
		wash(c, r, Color(tint, 0.18 * al))
		solid_ring(c, r * (1.3 - 0.3 * p), RING_W, Color(colors[0], 1.0), al)
		solid_ring(c, r * 0.5, RING_W * 0.6, Color(colors[1], 1.0), 0.5 * al * p)
	# What landed stays.
	var n := mini(_total(run), count(LEFT_MAX if kind(run) == &"axes" else STUCK_MAX))
	for k in n:
		if since < _land(run, k):
			continue
		var at := _spot(run, c, k)
		var keep := 1.0
		if kind(run) != &"axes":
			keep = clampf(1.0 - float(since - _land(run, k) - STUCK_HOLD) / STUCK_FADE, 0.0, 1.0)
			if keep <= 0.0:
				continue
		match kind(run):
			&"axes":
				_bitten_axe(at, k, colors, al)
			&"needles":
				stuck(at, (noise(k, 17) - 0.5) * 0.6, 60.0, colors, al * keep, &"needle")
			_:
				stuck(at, (at - c).x * 0.003, 60.0, colors, al * keep)


## An axe bitten into the floor: the head buried, the haft standing up and leaning.
func _bitten_axe(at: Vector2, k: int, colors: Array, al: float) -> void:
	var lean := (noise(k, 19) - 0.5) * 0.9
	var up := Vector2(0, -1).rotated(lean)
	var steel := Color(style().arrowhead, al)
	cast(at, 9.0, 60.0, al)
	floor_pit(at, 18.0, 18.0 * ArenaView.Y_SCALE, 3.0, Color(style().ink, 1.0), al)
	rod(at, at + up * 60.0, Color(style().wood_light, al), 8.0)
	var side := up.orthogonal()
	var head := at + up * 50.0
	thick(PackedVector2Array([head - side * 20.0, head + side * 20.0, head + up * 12.0 + side * 8.0, head + up * 12.0 - side * 8.0]),
		side_vec(8.0), steel, 1.0, 2.0)
	v.draw_line(head - side * 20.0, head + side * 20.0, Color(colors[0], al), 4.0)
