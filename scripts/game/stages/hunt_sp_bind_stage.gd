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
const COIL_RADIUS := 72.0
const NET_RADIUS := 92.0
const NET_FALL := 110.0
const LINK := 36.0
const JAVELIN_LENGTH := 210.0
const TRIDENT_LENGTH := 220.0
const FLASH_R := 80.0
## The cage closes in on the prey during the last share of the flight (from this travel on), at most this alpha.
const CAGE_FROM := 0.35
const CAGE_ALPHA := 0.8
const POST_H := 74.0
const POST_R := 76.0
const WIRE_BOLD := 9.0
const PULL_CHEVRONS := 3
## A landed net drapes over the prey this many px at its middle and lies turned by NET_TURN radians.
const NET_DRAPE := 12.0
const NET_TURN := 0.0
const HOOK_R := 70.0
const RING_W := 11.0
const CHEVRON_W := 8.0
const CHEVRON_DEPTH := 3.0


func after_ticks() -> int:
	return AFTER_TICKS


func _since_hit(run: Dictionary) -> int:
	var land := land_tick(run)
	return v.sim.tick - land if land >= 0 else -1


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
			solid_ring(feet, mark_w(run, COIL_RADIUS * 1.3), RING_W, Color(colors[0], 1.0), al * fade)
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
		solid_ring(feet, mark_w(run, COIL_RADIUS) * (1.0 - 0.28 * n), RING_W if kind(run) == &"coil" else RING_W * 0.5,
			Color(colors[n], 1.0), al, part)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var d := _dir(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var me := to_screen(run.pos) - lift
	var kind_of := kind(run)
	var fl := flight(run)
	if not fl.is_empty():
		var head: Vector2 = fl.head
		var fd: Vector2 = fl.dir
		drop_shadow(head + lift, lift.y, 14.0, al)
		match kind_of:
			&"coil", &"hook", &"wire", &"scythe":
				chain(me, head, LINK if kind_of != &"wire" else LINK * 0.7, colors, al, v.sim.tick * 0.05,
					style().arrowhead if kind_of != &"wire" else Color(lit_tone(Color(colors[0], 1.0)), 1.0), lift.y)
				if kind_of == &"coil" or kind_of == &"wire":
					solid_ball(head, LINK * 0.8, Color(colors[0], al))
					bold_trail(head, -fd, tail_len(fl, 170.0), 22.0, colors, 0.6 * al)
				if kind_of == &"hook":
					trident(head, fd, tail_len(fl, TRIDENT_LENGTH), colors, al, lift.y)
					bold_trail(head - fd * tail_len(fl, TRIDENT_LENGTH), -fd, tail_len(fl, 150.0), 18.0, colors, 0.6 * al)
				elif kind_of == &"scythe":
					hook(head, mark_w(run, HOOK_R), v.sim.tick * 0.2, colors, al)
					bold_trail(head, -fd, tail_len(fl, 170.0), 26.0, colors, 0.7 * al)
			&"net":
				net(head, mark_w(run, NET_RADIUS * 0.6), 5, colors, al, 0.0, v.sim.tick * 0.2)
				bold_trail(head, -fd, tail_len(fl, 200.0), 20.0, colors, 0.6 * al)
			&"pin":
				bold_trail(head, fd, tail_len(fl, 200.0), 22.0, colors, 0.8 * al)
				javelin(head, fd, tail_len(fl, JAVELIN_LENGTH), colors, al, lift.y)
	if not fl.is_empty() and (kind_of == &"coil" or kind_of == &"wire") and float(fl.u) > CAGE_FROM and _since_hit(run) < 0:
		var ramp := clampf((float(fl.u) - CAGE_FROM) / (1.0 - CAGE_FROM), 0.0, 1.0) * CAGE_ALPHA
		var pf := prey_feet(run)
		if kind_of == &"wire":
			_wire_posts(run, pf, colors, al * ramp)
		_coil(pf, run, al * ramp, RING_PART_NEAR)
	var s := _since_hit(run)
	if s < 0 or s > HOLD_TICKS:
		return
	var fade := 1.0 - float(s) / HOLD_TICKS
	var feet := prey_feet(run)
	var c := chest(feet)
	if kind_of == &"coil" or kind_of == &"wire" or kind_of == &"scythe":
		chain(me, c, LINK if kind_of != &"wire" else LINK * 0.7, colors, al * fade, 0.0,
			style().arrowhead if kind_of != &"wire" else Color(lit_tone(Color(colors[0], 1.0)), 1.0), lift.y * 0.6)
		if kind_of == &"scythe":
			hook(c + d * 10.0, mark_w(run, HOOK_R), 0.4, colors, al * fade)
	match kind_of:
		&"net":
			var fall := clampf(1.0 - float(s) / 8.0, 0.0, 1.0)
			if s > 6:
				impact(c, feet, mark_r(run, FLASH_R), colors, al, float(s - 6) / HOLD_TICKS, int(run.seed))
			net(feet - Vector2(0, NET_FALL * fall), mark_w(run, NET_RADIUS), 6, colors, al * fade, NET_DRAPE + NET_FALL * 0.2 * fall, NET_TURN)
		&"hook":
			impact(c, feet, mark_r(run, FLASH_R), colors, al, 1.0 - fade, int(run.seed))
			cast(feet + Vector2(34, 8), 5.0, 90.0, al * fade)
			trident(feet + Vector2(34, -84), Vector2(-0.1, -1.0), TRIDENT_LENGTH * 0.85, colors, al * fade)
			chain(me, c, LINK, colors, al * fade, 0.0, style().arrowhead, lift.y * 0.6)
		&"scythe":
			var behind := c + d * 22.0
			moon_plane(behind, -d, mark_w(run, HOOK_R) * 1.1, 0.3, Color(colors[0], 1.0), al * fade, CHEST_LIFT)
		&"pin":
			stuck(feet + Vector2(12, 2), 0.2, JAVELIN_LENGTH * 0.72, colors, al * fade, &"javelin")
		&"coil":
			_coil(feet, run, al * fade, RING_PART_NEAR)
			impact(c, feet, mark_r(run, FLASH_R), colors, al, 1.0 - fade, int(run.seed))
		&"wire":
			_wire_posts(run, feet, colors, al * fade)
			impact(c, feet, mark_r(run, FLASH_R), colors, al, 1.0 - fade, int(run.seed))
			_coil(feet, run, al * fade, RING_PART_NEAR)


## Four posts round the prey with a taut glowing wire between them (a snare), the wire a little above the floor.
func _wire_posts(run: Dictionary, feet: Vector2, colors: Array, al: float) -> void:
	var posts := []
	for k in 4:
		posts.append(ground(feet, Vector2.from_angle(TAU * k / 4.0 + 0.4) * mark_w(run, POST_R)))
	posts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for p: Vector2 in posts:
		cast(p, 4.0, POST_H, al)
		solid_post(p, POST_H, 14.0, Color(style().wood_light, al))
		solid_ball(p - Vector2(0, POST_H), 10.0, Color(colors[0], al), 1.0, false)
	for k in 4:
		var a: Vector2 = ground(feet, Vector2.from_angle(TAU * k / 4.0 + 0.4) * mark_w(run, POST_R)) - Vector2(0, POST_H * 0.8)
		var b: Vector2 = ground(feet, Vector2.from_angle(TAU * (k + 1) / 4.0 + 0.4) * mark_w(run, POST_R)) - Vector2(0, POST_H * 0.8)
		band_line(a, b, Color(colors[0], 0.95 * al), WIRE_BOLD, 3.0, 0.7)
