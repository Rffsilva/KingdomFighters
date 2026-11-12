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
const CLOUD_HEIGHT := 220.0
const CLOUD_SHARE := 0.8
const BOLT_TICKS := 8
const SCORCHES := 9
## Spears: one lands every this many ticks, how long it falls, its length, at most this many stand.
const SPEAR_EVERY := 6
const SPEAR_FALL := 6
const SPEAR_LENGTH := 90.0
const SPEARS_MAX := 30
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
				band_polyline(pts, Color(colors[1], 0.9 * mark), 3.0)
		&"thunder":
			floor_arc(c, r * CLOUD_SHARE, 0.0, TAU, Color(colors[1], 0.6 * mark), 2.0)
			for s in _bolts(run):
				var u := float(s.age) / BOLT_TICKS
				var spot: Vector2 = s.spot
				if u < 1.0:
					floor_arc(spot, 34.0 * ease_out(u), 0.0, TAU, Color(colors[1], mark * (1.0 - u)), 4.0)
				v.draw_set_transform(spot, noise(int(s.k), 7) * TAU, Vector2(1.0, ArenaView.Y_SCALE))
				v._facet(Vector2.ZERO, 12.0, Color(ArenaView.STYLE.ink, 0.5 * mark))
				v.draw_set_transform(Vector2.ZERO)
		&"spears":
			for s in _spears(run):
				if int(s.age) >= SPEAR_FALL:
					var u := float(int(s.age) - SPEAR_FALL) / 10.0
					if u < 1.0:
						floor_arc(s.foot, 26.0 * ease_out(u), 0.0, TAU, Color(colors[1], mark * (1.0 - u)), 3.0)
					shadow(s.foot, 7.0, mark)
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
	band_line(tip, butt, Color(colors[0], al), 7.0)
	v.draw_line(tip, butt, Color(colors[1], al), 1.5)
	inked(PackedVector2Array([tip, tip + slant * 24.0 + slant.orthogonal() * 10.0, tip + slant * 24.0 - slant.orthogonal() * 10.0]),
		Color(colors[1], al), 2.0)


## Two door leaves under an arch, standing on `foot`, swinging open with `open` (each leaf narrows as it turns).
func _doors(foot: Vector2, w: float, h: float, open: float, colors: Array, al: float) -> void:
	var half := w * 0.5
	# The light in the doorway.
	inked(PackedVector2Array([foot + Vector2(-half, 0), foot + Vector2(half, 0), foot + Vector2(half, -h * 0.75),
		foot + Vector2(0, -h), foot + Vector2(-half, -h * 0.75)]), Color(colors[1], 0.85 * al), 3.0)
	for side in [-1.0, 1.0]:
		var hinge := foot + Vector2(side * half, 0)
		var leaf := half * (1.0 - 0.85 * open)
		var swing := Vector2(-side * leaf, 10.0 * open)
		inked(PackedVector2Array([hinge, hinge + swing, hinge + swing + Vector2(0, -h * 0.72), hinge + Vector2(0, -h * 0.75)]),
			Color(colors[0], al), 3.0)
	# The arch and posts.
	var arch := PackedVector2Array()
	for n in 9:
		var ang := PI + PI * n / 8.0
		arch.append(foot + Vector2(0, -h * 0.75) + Vector2(cos(ang) * (half + 8.0), sin(ang) * h * 0.3))
	band_polyline(arch, Color(colors[0], al), 9.0)
	band_line(foot + Vector2(-half - 8.0, 0), foot + Vector2(-half - 8.0, -h * 0.75), Color(colors[0], al), 9.0)
	band_line(foot + Vector2(half + 8.0, 0), foot + Vector2(half + 8.0, -h * 0.75), Color(colors[0], al), 9.0)
	cross(foot + Vector2(0, -h * 1.12), 34.0, colors, al)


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
	cloud_ring(sky, r * CLOUD_SHARE, maxf(open, 0.3 * g), colors, a)
	# The small gate at the cloud's heart.
	inked(PackedVector2Array([sky + Vector2(-18, 10), sky + Vector2(18, 10), sky + Vector2(18, -10), sky + Vector2(0, -24),
		sky + Vector2(-18, -10)]), Color(colors[1], a * maxf(open, 0.4)), 3.0)
	for s in _bolts(run):
		var age := int(s.age)
		if age < 0 or age >= BOLT_TICKS:
			continue
		var u := float(age) / BOLT_TICKS
		var spot: Vector2 = s.spot
		var from := sky + (spot - c) * 0.5
		bolt(from, spot, Color(ArenaView.STYLE.ink, 0.7 * al * (1.0 - u)), 9.0, int(s.k) + tick())
		bolt(from, spot, Color(colors[0], al * (1.0 - u)), 5.0, int(s.k) + tick())
		bolt(from, spot, Color(colors[1], al * (1.0 - u)), 2.0, int(s.k) + tick())
		if age == 0:
			light(spot, 120.0, colors[0])
