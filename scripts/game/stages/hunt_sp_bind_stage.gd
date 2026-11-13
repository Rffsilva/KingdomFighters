extends HuntStage
## The hunter's snares that grab a body (Chain Sash Lash, Retiarius Net, Snare Wire, Trident Hook, Javelin Pin,
## Crane's Hook): the line or missile flies out through the live projectile (a chain, a wire, a weighted net, a
## hook on a chain, a javelin, a scythe's hook), and where it lands the prey is held for a moment (chain coils,
## a net over it, a wire loop, the hook and a taut chain, a javelin standing in the floor, a hook behind it
## and pull chevrons). Spaces: coils, loops and the javelin's ring on the floor round the prey's feet; the net
## falling from above onto its floor point; chains lying from the hunter to the missile (a floor line lifted to
## the hand).

const LOOK := &"hunt_sp_bind"
const AFTER_TICKS := 50
const HOLD_TICKS := 44
const COIL_RADIUS := 46.0
const NET_RADIUS := 92.0
const NET_FALL := 110.0
const LINK := 18.0
const JAVELIN_LENGTH := 130.0
const TRIDENT_LENGTH := 150.0
const FLASH_R := 44.0
const POST_H := 54.0
const POST_R := 62.0
const WIRE_BOLD := 5.0
const PULL_CHEVRONS := 3
## A landed net drapes over the prey this many px at its middle and lies turned by NET_TURN radians.
const NET_DRAPE := 12.0
const NET_TURN := 0.0
const RING_W := 6.0
const CHEVRON_W := 3.5
const CHEVRON_DEPTH := 3.0


func after_ticks() -> int:
	return AFTER_TICKS


func _since_hit(run: Dictionary) -> int:
	return v.sim.tick - int(run.hit_tick) if int(run.hit_tick) >= 0 else -1


func _dir(run: Dictionary) -> Vector2:
	return ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var s := _since_hit(run)
	if s < 0 or s > HOLD_TICKS:
		return
	var fade := 1.0 - float(s) / HOLD_TICKS
	var colors: Array = run.colors
	var feet := prey_feet(run)
	match kind(run):
		&"coil", &"wire":
			_coil(feet, run, al * fade, RING_PART_FAR)
		&"pin":
			solid_ring(feet, COIL_RADIUS * 1.3, RING_W, Color(colors[0], 1.0), al * fade)
			shadow(feet + Vector2(14, 2), 10.0, al * fade)
		&"hook", &"scythe":
			var d := _dir(run)
			for n in PULL_CHEVRONS:
				var at := feet - d * (20.0 + 18.0 * n)
				floor_crack(PackedVector2Array([at + d * 6 + d.orthogonal() * 7, at, at + d * 6 - d.orthogonal() * 7]), CHEVRON_W,
					CHEVRON_DEPTH, Color(colors[1], 1.0), al * fade * (1.0 - 0.25 * n), 0.8)


## The rings of a coil or a wire round the prey; the far half is drawn under the prey, the near half over it.
func _coil(feet: Vector2, run: Dictionary, al: float, part: int) -> void:
	var colors: Array = run.colors
	for n in 2:
		solid_ring(feet, COIL_RADIUS * (1.0 - 0.28 * n), RING_W if kind(run) == &"coil" else RING_W * 0.5,
			Color(colors[n], 1.0), al, part)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var d := _dir(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var me := to_screen(run.pos) - lift
	var kind_of := kind(run)
	for p in shots(run):
		var head := to_screen((p as ProjectileState).pos) - lift
		drop_shadow(head + lift, lift.y, 7.0, al)
		match kind_of:
			&"coil", &"hook", &"wire", &"scythe":
				chain(me, head, LINK if kind_of != &"wire" else LINK * 0.6, colors, al, v.sim.tick * 0.05,
					style().arrowhead if kind_of != &"wire" else Color.TRANSPARENT, lift.y)
				if kind_of == &"hook":
					trident(head, d, TRIDENT_LENGTH, colors, al, lift.y)
					bold_trail(head - d * TRIDENT_LENGTH, -d, 150.0, 18.0, colors, 0.6 * al)
				elif kind_of == &"scythe":
					hook(head, 24.0, v.sim.tick * 0.2, colors, al)
			&"net":
				net(head, NET_RADIUS * 0.6, 5, colors, al, 0.0, v.sim.tick * 0.2)
				bold_trail(head, -d, 200.0, 20.0, colors, 0.6 * al)
			&"pin":
				javelin(head, d, JAVELIN_LENGTH, colors, al, lift.y)
	var s := _since_hit(run)
	if s < 0 or s > HOLD_TICKS:
		return
	var fade := 1.0 - float(s) / HOLD_TICKS
	var feet := prey_feet(run)
	var c := chest(feet)
	match kind_of:
		&"net":
			var fall := clampf(1.0 - float(s) / 8.0, 0.0, 1.0)
			if s > 6:
				impact(c, feet, FLASH_R, colors, al, float(s - 6) / HOLD_TICKS, int(run.seed))
			net(feet - Vector2(0, NET_FALL * fall), NET_RADIUS, 6, colors, al * fade, NET_DRAPE + NET_FALL * 0.2 * fall, NET_TURN)
		&"hook":
			impact(c, feet, FLASH_R, colors, al, 1.0 - fade, int(run.seed))
			cast(feet + Vector2(34, 8), 5.0, 90.0, al * fade)
			trident(feet + Vector2(34, -84), Vector2(-0.1, -1.0), TRIDENT_LENGTH * 0.85, colors, al * fade)
			chain(me, c, LINK, colors, al * fade, 0.0, style().arrowhead, lift.y * 0.6)
		&"scythe":
			var behind := c + d * 22.0
			moon_plane(behind, -d, 26.0, 0.22, Color(colors[0], 0.9), al * fade, CHEST_LIFT)
		&"pin":
			stuck(feet + Vector2(12, 2), 0.2, JAVELIN_LENGTH, colors, al * fade, &"javelin")
		&"coil":
			_coil(feet, run, al * fade, RING_PART_NEAR)
			impact(c, feet, FLASH_R, colors, al, 1.0 - fade, int(run.seed))
		&"wire":
			_wire_posts(feet, colors, al * fade)
			impact(c, feet, FLASH_R, colors, al, 1.0 - fade, int(run.seed))
			_coil(feet, run, al * fade, RING_PART_NEAR)


## Four posts round the prey with a taut glowing wire between them (a snare), the wire a little above the floor.
func _wire_posts(feet: Vector2, colors: Array, al: float) -> void:
	var posts := []
	for k in 4:
		posts.append(ground(feet, Vector2.from_angle(TAU * k / 4.0 + 0.4) * POST_R))
	posts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for p: Vector2 in posts:
		cast(p, 4.0, POST_H, al)
		solid_post(p, POST_H, 9.0, Color(style().wood_light, al))
		solid_ball(p - Vector2(0, POST_H), 6.0, Color(colors[0], al), 1.0, false)
	for k in 4:
		var a: Vector2 = ground(feet, Vector2.from_angle(TAU * k / 4.0 + 0.4) * POST_R) - Vector2(0, POST_H * 0.8)
		var b: Vector2 = ground(feet, Vector2.from_angle(TAU * (k + 1) / 4.0 + 0.4) * POST_R) - Vector2(0, POST_H * 0.8)
		band_line(a, b, Color(colors[0], 0.95 * al), WIRE_BOLD, 3.0, 0.7)
