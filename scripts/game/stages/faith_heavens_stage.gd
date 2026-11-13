extends "res://scripts/game/stages/faith_parts.gd"
## Heaven opened over the foe for a while (Heaven's Gate, Heaven's Thunder, Rain of Light). Before: the spot is
## marked on the floor and the sky over it starts to open. Then, for the zone's life:
## - gate: a great arched double door stands behind the foe and swings open; a spiral on the floor turns in
##   toward it (it drags them in); it shuts and sinks at the end.
## - thunder: a ring of storm cloud with a small gate at its heart hangs over the spot; a bolt falls on a
##   new point of the zone every hit, each leaving a scorch.
## - spears: spears of light fall slanting from the sky and stand in the floor where they land, more and more,
##   each with a ring; they fade at the end.
## Perspective: marks, spiral and scorches on the floor; the doors and the spears stand on their foot and sort
## with the caster; the clouds hang in the air over their light pool.

const LOOK := &"faith_heavens"
const AFTER_TICKS := 300
const FADE_TICKS := 30
## Gate: door height and width (share of the zone's radius), ticks to open, spiral arms.
const DOOR_HEIGHT := 150.0
const DOOR_WIDTH := 0.9
const OPEN_TICKS := 16
const SPIRAL_ARMS := 4
## Thunder: the cloud ring's height and size (share of radius), a bolt's life, scorches kept.
const CLOUD_HEIGHT := 270.0
const CLOUD_SHARE := 0.8
const BOLT_TICKS := 14
const STORM := Color(0.3, 0.32, 0.45)
const BOLT_FLASH := 46.0
const SCORCHES := 9
## Spears: one lands every this many ticks, how long it falls, its length, at most this many stand.
const SPEAR_EVERY := 3
const SPEAR_FALL := 6
const SPEAR_LENGTH := 160.0
const SPEARS_MAX := 36
## Doors: thickness, the light pool's offset; the cross's spin per tick; a bolt's steps, jag and width.
const DOOR_DEPTH := 8.0
const DOOR_POOL := 12.0
const CROSS_TURN := 0.03
const ZAP_STEPS := 5
const ZAP_JAG := 56.0
const ZAP_WIDTH := 30.0
## The storm cloud: puffs in a flat bottomed bank, its width (share of radius), puff size, and the lit top tint.
const STORM_PUFFS := 9
const STORM_WIDTH := 1.7
const STORM_PUFF := 0.15
const STORM_BANK := 3
const SPEAR_WIDTH := 18.0
const SPEAR_SLANT := Vector2(70.0, -220.0)

## Per Super: form (gate, thunder, spears).
const VARIANTS := {
	&"heavens_gate": {"form": &"gate"},
	&"heavens_thunder": {"form": &"thunder"},
	&"rain_of_light": {"form": &"spears"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"gate")


func _spot(run: Dictionary) -> Vector2:
	var me := int(run.get("me", -1))
	var f: FighterState = v.sim.fighters[me] if not ended(run) and me >= 0 and me < v.sim.fighters.size() else null
	return track_spot(run, f)


func _r(run: Dictionary) -> float:
	var a: ActionData = run.head
	return float(a.projectile.radius) if a.projectile != null else 110.0


## 0..1 the zone is open (opens after the peak, shuts at its end).
func _open(run: Dictionary) -> float:
	return ease_out(float(since_peak(run) + 1) / OPEN_TICKS) * zone_alpha(run, FADE_TICKS)


func floor_layer(run: Dictionary, al: float) -> void:
	var c := _spot(run)
	var r := _r(run)
	var colors: Array = run.colors
	var g := gather(run)
	var open := _open(run)
	var form := _form(run)
	var mark := al * (g if since_peak(run) < 0 else open)
	if mark <= 0.01:
		return
	wash(c, r, Color(colors[0], 0.2 * mark))
	floor_ring(c, r * (1.3 - 0.3 * g), colors, mark, 4.0)
	match form:
		&"gate":
			# The spiral turning in toward the door.
			for k in SPIRAL_ARMS:
				var pts := PackedVector2Array()
				for n in 10:
					var t := n / 9.0
					var ang := TAU * k / SPIRAL_ARMS - tick() * 0.06 + t * 2.4
					pts.append(ground(c, Vector2.from_angle(ang) * r * (1.0 - 0.85 * t)))
				floor_crack(pts, 4.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), mark, 0.6)
		&"thunder":
			floor_ring(c, r * CLOUD_SHARE, colors, mark * 0.7, 2.5)
			for s in _bolts(run):
				var u := float(s.age) / BOLT_TICKS
				var spot: Vector2 = s.spot
				if u < 1.0:
					floor_wave(spot, 34.0 * ease_out(u), 7.0, 5.0, Color(colors[1], 1.0), mark * (1.0 - u))
				floor_pit(spot, 12.0, 12.0 * ArenaView.Y_SCALE, 2.0, ArenaView.STYLE.ink.lerp(colors[0], 0.15), mark)
		&"spears":
			for s in _spears(run):
				if int(s.age) >= SPEAR_FALL:
					var u := float(int(s.age) - SPEAR_FALL) / 10.0
					if u < 1.0:
						floor_wave(s.foot, 46.0 * ease_out(u), 8.0, 5.0, Color(colors[1], 1.0), mark * (1.0 - u))
					light_pool(s.foot, 30.0, colors[1], mark * (1.0 - u))
					shadow(s.foot, 10.0, mark)
				else:
					shadow(s.foot, 4.0 + 6.0 * float(s.age) / SPEAR_FALL, mark * 0.6)


## The bolts of the thunder so far: {spot, age, k}, newest SCORCHES only.
func _bolts(run: Dictionary) -> Array:
	var out := []
	var a: ActionData = run.head
	if a.projectile == null:
		return out
	var every := maxi(a.projectile.hit_interval, 1)
	var age := since_peak(run)
	var last := mini(age, a.projectile.lifetime - 1)
	if age < 0:
		return out
	var c := _spot(run)
	var r := _r(run)
	for k in range(maxi(0, last / every - SCORCHES + 1), last / every + 1):
		var d := Vector2.from_angle(TAU * noise(k, int(run.seed) + 11))
		var spot := ground(c, d * r * 0.85 * sqrt(noise(k, int(run.seed) + 13)))
		out.append({"spot": spot, "age": age - k * every, "k": k})
	return out


## The spears so far: {foot, age}.
func _spears(run: Dictionary) -> Array:
	var out := []
	var a: ActionData = run.head
	var age := since_peak(run)
	if a.projectile == null or age < 0:
		return out
	var c := _spot(run)
	var r := _r(run)
	var last := mini(age, a.projectile.lifetime - 1)
	for k in range(maxi(0, last / SPEAR_EVERY - SPEARS_MAX + 1), last / SPEAR_EVERY + 1):
		var d := Vector2.from_angle(TAU * noise(k, int(run.seed) + 21))
		out.append({"foot": ground(c, d * r * sqrt(noise(k, int(run.seed) + 23))), "age": age - k * SPEAR_EVERY, "k": k})
	return out


func stands_itself() -> bool:
	return true


## The doors and the spears stand on their feet and sort with every fighter (SkillStage.stand).
func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	var form := _form(run)
	var colors: Array = run.colors
	var open := _open(run)
	if open <= 0.01:
		return
	if form == &"gate":
		var c := _spot(run)
		var foot := ground(c, Vector2(0, -_r(run) * 0.55))
		stand(foot, func(): _doors(foot, _r(run) * DOOR_WIDTH, DOOR_HEIGHT * minf(1.0, open * 1.5), open, colors, al))
	elif form == &"spears":
		for s in _spears(run):
			var foot: Vector2 = s.foot
			var u := clampf(float(int(s.age) + 1) / SPEAR_FALL, 0.0, 1.0)
			stand(foot, func(): _spear(foot, u, colors, al * open))


func _spear(foot: Vector2, u: float, colors: Array, al: float) -> void:
	var slant := SPEAR_SLANT.normalized()
	var tip := foot + SPEAR_SLANT * (1.0 - u)
	var butt := tip + slant * SPEAR_LENGTH
	# Into the floor a little once it lands.
	if u >= 1.0:
		tip = foot - slant * 6.0
		butt = tip + slant * SPEAR_LENGTH
	cast(foot, 9.0, SPEAR_LENGTH * 0.5, al * u)
	solid_blade(butt, tip, SPEAR_WIDTH, Color(colors[0], 1.0), al)
	solid_blade(tip + slant * 50.0, tip - slant * 6.0, SPEAR_WIDTH * 2.2, Color(colors[1], 1.0), al)


## Two door leaves under an arch, standing on `foot`, swinging open with `open` (each leaf narrows as it turns):
## slabs with thickness over a lit doorway, two posts and a lintel box, a cross standing on top, a light pool in front.
func _doors(foot: Vector2, w: float, h: float, open: float, colors: Array, al: float) -> void:
	var half := w * 0.5
	floor_oval(foot + Vector2(0, DOOR_POOL), half * 1.1, colors, al * open * 0.8)
	# The light in the doorway: a plane in the door's frame, thick.
	thick(PackedVector2Array([foot + Vector2(-half, 0), foot + Vector2(half, 0), foot + Vector2(half, -h * 0.75),
		foot + Vector2(0, -h * 0.95), foot + Vector2(-half, -h * 0.75)]), Vector2(0, DOOR_DEPTH), Color(colors[1], 1.0), al * 0.9)
	for side in [-1.0, 1.0]:
		var hinge := foot + Vector2(side * half, 0)
		var leaf := half * (1.0 - 0.85 * open)
		var swing := Vector2(-side * leaf, 10.0 * open)
		thick(PackedVector2Array([hinge, hinge + swing, hinge + swing + Vector2(0, -h * 0.72), hinge + Vector2(0, -h * 0.75)]),
			side_vec(DOOR_DEPTH), Color(colors[0], 1.0), al)
	for side in [-1.0, 1.0]:
		solid_post(foot + Vector2(side * (half + 8.0), 0), h * 0.75, 14.0, Color(colors[0], 1.0), al)
	solid_box(foot + Vector2(0, -h * 0.75 + 8.0), (half + 8.0) * 2.0 + 14.0, 14.0, 14.0, Color(colors[0], 1.0), al)
	cross(foot + Vector2(0, -h * 1.0), 34.0, colors, al, tick() * CROSS_TURN)


func sky_layer(run: Dictionary, al: float) -> void:
	if _form(run) != &"thunder":
		return
	var c := _spot(run)
	var r := _r(run)
	var colors: Array = run.colors
	var g := gather(run)
	var open := _open(run) if since_peak(run) >= 0 else 0.0
	var sky := c - Vector2(0, CLOUD_HEIGHT)
	var a := al * maxf(g, open)
	_storm(sky, r * STORM_WIDTH, maxf(open, 0.3 * g), colors, a)
	for s in _bolts(run):
		var age := int(s.age)
		if age < 0 or age >= BOLT_TICKS:
			continue
		var u := float(age) / BOLT_TICKS
		var spot: Vector2 = s.spot
		var from := sky + Vector2((spot.x - c.x) * 0.5, 26.0)
		_zap(from, spot, int(s.k) + int(s.age), colors, al * minf(1.0, 2.0 * (1.0 - u)))
		solid_ball(spot - Vector2(0, 8.0), BOLT_FLASH * (1.0 - u), Color(colors[1], 1.0), al * (1.0 - u), false)
		solid_ball(from, BOLT_FLASH * 0.5 * (1.0 - u), Color(colors[1], 1.0), al * (1.0 - u), false)
		if age == 0:
			light(spot, 120.0, colors[0])


## A bolt: one forked, jagged strip from `a` down to `b` (a glowing wide body, a bright core), with a branch.
func _zap(a: Vector2, b: Vector2, seed: int, colors: Array, al: float) -> void:
	var pts := [a]
	var side := (b - a).orthogonal().normalized()
	for n in range(1, ZAP_STEPS + 1):
		var t := float(n) / ZAP_STEPS
		pts.append(a.lerp(b, t) + (side * (noise(seed, n) - 0.5) * ZAP_JAG if n < ZAP_STEPS else Vector2.ZERO))
	bolt_strip(pts, ZAP_WIDTH, Color(colors[0], 1.0), al, true)
	bolt_strip(pts, ZAP_WIDTH * 0.4, Color(colors[1], 1.0).lightened(0.4), al, false)
	var mid: Vector2 = pts[2]
	var fork := [mid, mid + side * ZAP_JAG * (1.0 if noise(seed, 21) > 0.5 else -1.0) + Vector2(0, (b.y - a.y) * 0.25)]
	bolt_strip(fork, ZAP_WIDTH * 0.45, Color(colors[0], 1.0), al, true)


## A cloud of storm: a flat dark belly, two banks of big overlapping shaded puffs above it (the lit top lighter),
## and a glow in the belly while it opens.
func _storm(c: Vector2, w: float, open: float, colors: Array, al: float) -> void:
	if al <= 0.01 or open <= 0.01:
		return
	var dark := STORM.lerp(Color(colors[0]), CLOUD_TINT)
	var half := w * 0.5 * (0.6 + 0.4 * open)
	var pr := w * STORM_PUFF
	for row in 2:
		var n := STORM_PUFFS - row * 3
		for k in n:
			var t := (float(k) + 0.5) / n
			var hump := 1.0 - pow(absf(t - 0.5) * 2.0, 2.0)
			var x := lerpf(-half, half, t) * (1.0 - 0.2 * row)
			var size := pr * (0.7 + 0.5 * hump) * (0.9 + 0.2 * noise(k + row * 9, 61))
			var y := -row * pr * 0.8 - size * 0.4
			var tone := dark.lerp(Color(colors[1]), 0.05 + 0.25 * row)
			solid_ball(c + Vector2(x, y), size, Color(tone, 1.0), al)
	var belly := PackedVector2Array([c + Vector2(-half * 1.05, -pr * 0.55), c + Vector2(half * 1.05, -pr * 0.55),
		c + Vector2(half * 0.95, pr * 0.05), c + Vector2(-half * 0.95, pr * 0.05)])
	inked(belly, Color(dark.darkened(0.35), al), 2.5)
	v._facet(c + Vector2(0, -pr * 0.25), half * 0.55, Color(colors[1], 0.4 * al * open))
