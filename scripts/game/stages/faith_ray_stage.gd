extends "res://scripts/game/stages/faith_parts.gd"
## Holy shots sent forward (Ray of Absolution, Super Fireball, Cleansing Fire, Dawn of the Crusade). Each follows
## its live projectile from the caster to where it ends:
## - ray: light gathers in a cross before the caster; a straight beam joins it to the shot's head; whoever it
##   strikes is bound in chains (a chain ring round its feet, chains standing up round it).
## - fireball: a fire orb swells before the caster; it flies as a great inked orb at chest height over its
##   shadow with a comet tail; a burnt streak stays on the floor along its path.
## - wave: a wall of flame tongues rolls along the floor across the shot's path, leaving small fires dying
##   behind it.
## - dawn: a sun rises in the sky behind the caster, its long rays pointing ahead; a fan of fire widens over the
##   floor following the shot.
## Perspective: shadows, the streak, the chain ring and the fan on the floor; the wall's flames and the chains
## stand on their foot; the orb, beam and sun are in the air over their shadows.

const LOOK := &"faith_ray"
const AFTER_TICKS := 100
## Where shots ride (over the floor) and the gather's size.
const CHEST := 34.0
const GATHER_SIZE := 30.0
const GATHER_AHEAD := 30.0
## Ray: the beam's width, the bound chains' ring and height.
const BEAM_WIDTH := 34.0
const BEAM_GLOW := 1.6
const BEAM_GLOWS := 4
const BURN_WIDTH := 34.0
const IMPACT_CROSS := 80.0
## The cross's spin per tick.
const CROSS_TURN := 0.03
const BIND_RING := 34.0
const BIND_CHAINS := 4
const BIND_HEIGHT := 70.0
## Fireball: orb radius, tail length.
const ORB_RADIUS := 34.0
const TAIL := 150.0
const STREAK_WIDTH := 20.0
## Wave: the wall's half width (share of the shot's radius x 3), flames in it, fires left behind.
const WALL_FLAMES := 11
const WALL_HALF := 130.0
const EMBER_FIRES := 10
const EMBER_LIFE := 120.0
const EMBER_H := 58.0
## Dawn: the sun's radius and height behind the caster, the fan's half angle.
const SUN_RADIUS := 44.0
const SUN_BEHIND := 60.0
const SUN_HEIGHT := 150.0
const FAN_HALF := 0.4
## A picture's half width is kept within the hit's half width plus this (px).
const FIT_MARGIN := 24.0


## `base` px, cut to the hit's half width plus FIT_MARGIN.
func _fit(run: Dictionary, base: float) -> float:
	var half := maxf(hit_half(run, 0.0) - 20.0, hit_radius(run, 0.0))
	return base if half <= 0.0 else minf(base, half + FIT_MARGIN)

## Per Super: form (ray, fireball, wave, dawn).
const VARIANTS := {
	&"ray_of_absolution": {"form": &"ray"},
	&"super_fireball": {"form": &"fireball"},
	&"cleansing_fire": {"form": &"wave"},
	&"dawn_of_the_crusade": {"form": &"dawn"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"ray")


func _dir(run: Dictionary) -> Vector2:
	return Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE


## The shot's head now (screen, on the floor) and whether it is live; remembers the last spot it reached.
func _head(run: Dictionary) -> Array:
	var live := projs(run)
	if not live.is_empty():
		run.last = (live[0] as ProjectileState).pos
		return [to_screen(run.last), true]
	if run.has("last"):
		return [to_screen(run.last), false]
	return [to_screen(run.origin), false]


func _from(run: Dictionary) -> Vector2:
	return ground(to_screen(run.origin), _dir(run) * GATHER_AHEAD)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var head := _head(run)
	var at: Vector2 = head[0]
	var live: bool = head[1]
	var from := _from(run)
	var age := since_peak(run)
	var g := gather(run)
	var fade := 1.0 if live else clampf(1.0 - float(age - zone_life(run)) / 40.0, 0.0, 1.0)
	match _form(run):
		&"ray":
			if age < 0:
				shadow(from, GATHER_SIZE * g, al * g)
			elif live:
				shadow(at, 14.0, al)
				# The floor burn under the beam: a bright rimmed crack from the caster to the shot's head.
				floor_crack(PackedVector2Array([from, at]), BURN_WIDTH, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.8 * al, 1.0)
				floor_crack(PackedVector2Array([from, at]), BURN_WIDTH * 0.4, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 1.0)
			if int(run.hit_tick) >= 0:
				var bound := to_screen(run.hit_pos)
				var t := run_tick(run) - (int(run.hit_tick) - int(run.start))
				var a := al * clampf(1.0 - float(t - 40) / 30.0, 0.0, 1.0)
				halves_ring(bound, BIND_RING, colors, a, false)
		&"fireball":
			if age < 0:
				shadow(from, ORB_RADIUS * g, al * g)
				return
			if (run.has("last")):
				# The burnt streak along its path.
				var o := _dir(run).orthogonal() * STREAK_WIDTH * 0.5
				floor_poly(from, PackedVector2Array([o, (at - from) * Vector2(1, 1.0 / ArenaView.Y_SCALE) + o * 0.4,
					(at - from) * Vector2(1, 1.0 / ArenaView.Y_SCALE) - o * 0.4, -o]), Color(ArenaView.STYLE.ink, 0.4 * al * maxf(fade, 0.5)), 0.0)
			if live:
				shadow(at, ORB_RADIUS, al)
		&"wave":
			if live:
				wash(at, _fit(run, WALL_HALF) * 1.3, Color(colors[0], 0.5 * al))
				floor_oval(at, _fit(run, WALL_HALF) * 0.55, colors, al * 0.6)
			if live or age >= 0:
				# The lit scorch the wave leaves: a wide glowing crack along its whole path.
				var keep := 1.0 if live else clampf(1.0 - float(age - zone_life(run)) / 90.0, 0.0, 1.0)
				floor_crack(PackedVector2Array([from, at]), 58.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.55 * al * keep, 1.0)
				floor_crack(PackedVector2Array([from, at]), 24.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), 0.7 * al * keep, 1.0)
		&"dawn":
			var d := _dir(run)
			var reach := (at - from).length() / maxf(absf(d.x) + absf(d.y) * ArenaView.Y_SCALE, 0.5) if age >= 0 else 60.0 * g
			reach = maxf(reach, 40.0)
			var pts := PackedVector2Array([Vector2.ZERO])
			for n in 7:
				pts.append(d.rotated(-FAN_HALF + 2.0 * FAN_HALF * n / 6.0) * reach)
			floor_poly(from, pts, Color(colors[0], 0.18 * al * fade), 2.0)
			for n in 5:
				var dd := d.rotated(-FAN_HALF + 2.0 * FAN_HALF * n / 4.0)
				floor_crack(PackedVector2Array([ground(from, dd * 20.0), ground(from, dd * reach)]), 3.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), 0.8 * al * fade, 0.6)


## A ring round a body in two halves (back under, front over), on the floor.
func halves_ring(c: Vector2, r: float, colors: Array, al: float, front: bool) -> void:
	solid_ring(c, r, 6.0, Color(colors[0], 1.0), al, RING_PART_NEAR if front else RING_PART_FAR)


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var head := _head(run)
	var at: Vector2 = head[0]
	var live: bool = head[1]
	match _form(run):
		&"ray":
			if int(run.hit_tick) >= 0:
				var bound := to_screen(run.hit_pos)
				var t := run_tick(run) - (int(run.hit_tick) - int(run.start))
				var a := al * clampf(1.0 - float(t - 40) / 30.0, 0.0, 1.0)
				if front:
					halves_ring(bound, BIND_RING, colors, a, true)
				for k in BIND_CHAINS:
					var d := Vector2.from_angle(TAU * (k + 0.5) / BIND_CHAINS)
					var foot := ground(bound, d * BIND_RING)
					if (d.y >= 0.0) != front:
						continue
					chain(foot, foot.lerp(bound - Vector2(0, BIND_HEIGHT), 0.8), colors, a, 5, 8.0)
		&"wave":
			var d := _dir(run)
			var side := d.orthogonal()
			if live:
				for k in WALL_FLAMES:
					var foot := ground(at, side * _fit(run, WALL_HALF) * ((float(k) / (WALL_FLAMES - 1)) * 2.0 - 1.0))
					if is_front(run, foot) != front:
						continue
					tongue(foot, 112.0 * (0.75 + 0.5 * noise(k, 5)), minf(56.0, _fit(run, WALL_HALF) * 0.5), colors, al, k)
			# Small fires dying behind it along the path.
			var from := _from(run)
			var age := since_peak(run)
			for k in EMBER_FIRES:
				var u := (k + 0.5) / EMBER_FIRES
				var foot := from.lerp(at, u) + (ground(Vector2.ZERO, side * _fit(run, WALL_HALF) * (noise(k, 7) * 1.6 - 0.8)))
				if is_front(run, foot) != front:
					continue
				var die := clampf(1.0 - float(age - int(u * 20.0)) / EMBER_LIFE, 0.0, 1.0)
				tongue(foot, EMBER_H * die, 34.0, colors, al * die, k + 20)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var head := _head(run)
	var at: Vector2 = head[0]
	var live: bool = head[1]
	var from := _from(run)
	var age := since_peak(run)
	var g := gather(run)
	var chest := Vector2(0, CHEST)
	match _form(run):
		&"ray":
			if age < 0 and not ended(run):
				cross(from - chest, GATHER_SIZE * 1.6 * g, colors, al * g, g * PI)
			elif live:
				for n in BEAM_GLOWS:
					wash((from - chest).lerp(at - chest, (n + 0.5) / BEAM_GLOWS), BEAM_WIDTH * BEAM_GLOW * 0.5, Color(colors[1], 0.12 * al))
				solid_blade(from - chest, at - chest, BEAM_WIDTH * 1.4, Color(colors[0], 0.9), al)
				solid_blade(from - chest, at - chest, BEAM_WIDTH * 0.5, Color(colors[1], 1.0), al)
				solid_ball(at - chest, BEAM_WIDTH * 0.8, Color(colors[1], 1.0), al)
				cross(at - chest, _fit(run, IMPACT_CROSS), colors, al, tick() * CROSS_TURN)
		&"fireball":
			if age < 0 and not ended(run):
				_orb(from - chest, _fit(run, ORB_RADIUS) * g, _dir(run), 0.0, colors, al * g)
			elif live:
				_orb(at - chest, _fit(run, ORB_RADIUS), (at - from).normalized(), TAIL, colors, al)
		&"dawn":
			var up := ease_out(g) * clampf(1.0 - float(age - 40) / 30.0, 0.0, 1.0)
			if up <= 0.01:
				return
			var behind := ground(to_screen(run.origin), -_dir(run) * SUN_BEHIND) - Vector2(0, SUN_HEIGHT * up)
			sun(behind, SUN_RADIUS * up, 16, 2.2, colors, al * up, tick() * 0.01)


## A fire orb at `c` flying along `dir` with a comet tail `tail` px long.
func _orb(c: Vector2, r: float, dir: Vector2, tail: float, colors: Array, al: float) -> void:
	if r <= 1.0 or al <= 0.01:
		return
	if tail > 0.0:
		solid_blade(c - dir * tail, c, r * 1.6, Color(colors[0], 0.75), al)
		solid_blade(c - dir * tail * 0.6, c, r * 0.8, Color(colors[1], 0.85), al)
	spikes(c, r * 0.9, r * 1.35, 6, colors, al * 0.9, tick() * 0.2)
	solid_ball(c, r, Color(colors[0], 1.0), al)
	v._facet(c + Vector2(-r * 0.15, -r * 0.15), r * 0.6, Color(colors[1], al))
