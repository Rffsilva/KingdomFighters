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
const BEAM_WIDTH := 16.0
const BIND_RING := 34.0
const BIND_CHAINS := 4
const BIND_HEIGHT := 70.0
## Fireball: orb radius, tail length.
const ORB_RADIUS := 34.0
const TAIL := 150.0
const STREAK_WIDTH := 20.0
## Wave: the wall's half width (share of the shot's radius x 3), flames in it, fires left behind.
const WALL_FLAMES := 7
const WALL_HALF := 70.0
const EMBER_FIRES := 6
## Dawn: the sun's radius and height behind the caster, the fan's half angle.
const SUN_RADIUS := 44.0
const SUN_BEHIND := 60.0
const SUN_HEIGHT := 150.0
const FAN_HALF := 0.4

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
				wash(at, WALL_HALF, Color(colors[0], 0.25 * al))
		&"dawn":
			var d := _dir(run)
			var reach := (at - from).length() / maxf(absf(d.x) + absf(d.y) * ArenaView.Y_SCALE, 0.5) if age >= 0 else 60.0 * g
			reach = maxf(reach, 40.0)
			var pts := PackedVector2Array([Vector2.ZERO])
			for n in 7:
				pts.append(d.rotated(-FAN_HALF + 2.0 * FAN_HALF * n / 6.0) * reach)
			floor_poly(from, pts, Color(colors[0], 0.35 * al * fade), 2.0)
			for n in 5:
				var dd := d.rotated(-FAN_HALF + 2.0 * FAN_HALF * n / 4.0)
				band_line(ground(from, dd * 20.0), ground(from, dd * reach), Color(colors[1], 0.7 * al * fade), 2.0, 2.0)


## A ring round a body in two halves (back under, front over), on the floor.
func halves_ring(c: Vector2, r: float, colors: Array, al: float, front: bool) -> void:
	for span in halves(0.0, TAU, front):
		floor_arc(c, r, span[0], span[1], Color(colors[0], al), 6.0)
		floor_arc(c, r, span[0], span[1], Color(colors[1], al), 2.0, 0.0)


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
					var foot := ground(at, side * WALL_HALF * ((float(k) / (WALL_FLAMES - 1)) * 2.0 - 1.0))
					if is_front(run, foot) != front:
						continue
					tongue(foot, 56.0 * (0.75 + 0.5 * noise(k, 5)), 30.0, colors, al, k)
			# Small fires dying behind it along the path.
			var from := _from(run)
			var age := since_peak(run)
			for k in EMBER_FIRES:
				var u := (k + 0.5) / EMBER_FIRES
				var foot := from.lerp(at, u) + (ground(Vector2.ZERO, side * WALL_HALF * (noise(k, 7) * 1.6 - 0.8)))
				if is_front(run, foot) != front:
					continue
				var die := clampf(1.0 - float(age - int(u * 20.0)) / 70.0, 0.0, 1.0)
				tongue(foot, 22.0 * die, 16.0, colors, al * die, k + 20)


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
				band_line(from - chest, at - chest, Color(colors[0], 0.85 * al), BEAM_WIDTH)
				v.draw_line(from - chest, at - chest, Color(colors[1], al), BEAM_WIDTH * 0.35)
				cross(at - chest, 30.0, colors, al)
		&"fireball":
			if age < 0 and not ended(run):
				_orb(from - chest, ORB_RADIUS * g, _dir(run), 0.0, colors, al * g)
			elif live:
				_orb(at - chest, ORB_RADIUS, (at - from).normalized(), TAIL, colors, al)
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
		var side := dir.orthogonal()
		var back := c - dir * tail
		inked(PackedVector2Array([c + side * r * 0.9, back, c - side * r * 0.9]), Color(colors[0], 0.7 * al), 2.5)
		v.draw_colored_polygon(PackedVector2Array([c + side * r * 0.45, c - dir * tail * 0.6, c - side * r * 0.45]), Color(colors[1], 0.8 * al))
	v._facet(c, r + 4.0, Color(ArenaView.STYLE.ink, 0.8 * al))
	v._facet(c, r, Color(colors[0], al))
	v._facet(c + Vector2(-r * 0.15, -r * 0.15), r * 0.6, Color(colors[1], al))
	for k in 6:
		var ang := tick() * 0.2 + TAU * k / 6.0
		inked(PackedVector2Array([c + Vector2.from_angle(ang - 0.25) * r * 0.9, c + Vector2.from_angle(ang) * r * 1.35,
			c + Vector2.from_angle(ang + 0.25) * r * 0.9]), Color(colors[0], al), 2.0)
