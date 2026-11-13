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
const COIL_RADIUS := 22.0
const NET_RADIUS := 36.0
const NET_FALL := 60.0
const LINK := 11.0
const JAVELIN_LENGTH := 64.0
const PULL_CHEVRONS := 3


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
			for n in 2:
				floor_arc(feet, COIL_RADIUS * (1.0 - 0.28 * n), 0.4 * n, TAU - 0.5 * n, Color(colors[n], al * fade), 4.0 if kind(run) == &"coil" else 2.0)
		&"pin":
			floor_arc(feet, COIL_RADIUS * 1.3, 0.0, TAU, Color(colors[0], al * fade), 3.0)
			shadow(feet + Vector2(14, 2), 10.0, al * fade)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var d := _dir(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var me := to_screen(run.pos) - lift
	var kind_of := kind(run)
	for p in shots(run):
		var head := to_screen((p as ProjectileState).pos) - lift
		shadow(head + lift, 7.0, al, 0.6)
		match kind_of:
			&"coil", &"hook", &"wire", &"scythe":
				chain(me, head, LINK if kind_of != &"wire" else LINK * 0.6, colors, al, v.sim.tick * 0.05,
					style().arrowhead if kind_of != &"wire" else Color.TRANSPARENT)
				if kind_of == &"hook" or kind_of == &"scythe":
					hook(head, 12.0, v.sim.tick * 0.2, colors, al)
			&"net":
				net(head, NET_RADIUS * 0.6, 5, colors, al, 0.0, v.sim.tick * 0.2)
			&"pin":
				javelin(head, d, JAVELIN_LENGTH, colors, al)
	var s := _since_hit(run)
	if s < 0 or s > HOLD_TICKS:
		return
	var fade := 1.0 - float(s) / HOLD_TICKS
	var feet := prey_feet(run)
	var c := chest(feet)
	match kind_of:
		&"net":
			var fall := clampf(1.0 - float(s) / 8.0, 0.0, 1.0)
			net(feet - Vector2(0, 14 + NET_FALL * fall), NET_RADIUS, 6, colors, al * fade, fall, 0.0)
		&"hook":
			hook(c, 14.0, 0.5, colors, al * fade)
			chain(me, c, LINK, colors, al * fade, 0.0, style().arrowhead)
			for n in PULL_CHEVRONS:
				var at := c - d * (20.0 + 18.0 * n)
				band_polyline(PackedVector2Array([at + d * 6 + d.orthogonal() * 7, at - d * 0.0, at + d * 6 - d.orthogonal() * 7]),
					Color(colors[1], al * fade * (1.0 - 0.25 * n)), 3.0)
		&"scythe":
			var behind := c + d * 22.0
			v._inked(lune(behind, 26.0, -d, 0.22), Color(colors[0], al * fade * 0.85), 2.0)
			for n in PULL_CHEVRONS:
				var at := c - d * (14.0 + 16.0 * n)
				band_polyline(PackedVector2Array([at + d * 6 + d.orthogonal() * 7, at, at + d * 6 - d.orthogonal() * 7]),
					Color(colors[1], al * fade * (1.0 - 0.25 * n)), 3.0)
		&"pin":
			stuck(feet + Vector2(12, 2), 0.2, JAVELIN_LENGTH, colors, al * fade, &"javelin")
		&"wire":
			band_line(c + Vector2(-14, 8), c + Vector2(14, 12), Color(colors[0], al * fade), 2.0)
