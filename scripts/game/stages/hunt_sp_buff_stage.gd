extends HuntStage
## The hunter's stances and steps with no hitbox of their own (Disengage, Eagle Eye, Ghost Feint, Night
## Incarnate): a short emblem on the caster and a brief ring. Disengage: floor chevrons for the leap back;
## Eagle Eye: a small eye over the head; Ghost Feint: two ghost silhouettes of the hunter beside it; Night
## Incarnate: a black crescent moon standing behind the head and a dark ring. Spaces: chevrons and rings on the
## floor (squashed), the eye and moon above the head, the ghosts standing with feet.

const LOOK := &"hunt_sp_buff"
const AFTER_TICKS := 45
const RING_RADIUS := 34.0
const EYE_WIDTH := 26.0
const EYE_LIFT := 40.0
const GHOST_GAP := 26.0
const GHOST_HEIGHT := 56.0
const MOON_RADIUS := 20.0
const CHEVRONS := 3


func after_ticks() -> int:
	return AFTER_TICKS


func _u(run: Dictionary) -> float:
	var span := float((run.action as ActionData).startup + (run.action as ActionData).active) + AFTER_TICKS * 0.5
	var t := float(int(run.at)) if not ended(run) else float(int(run.at)) + float(since_end(run))
	return clampf(t / span, 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var colors: Array = run.colors
	var fade := 1.0 - u
	floor_arc(feet, RING_RADIUS * (0.6 + 0.6 * ease_out(u)), 0.0, TAU, Color(colors[0], al * fade), 3.0)
	if kind(run) == &"leap":
		var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
		var from := to_screen(run.origin)
		for n in CHEVRONS:
			var at := from - d * (18.0 + 22.0 * n) * ease_out(minf(u * 2.0, 1.0))
			var side := d.orthogonal() * 12.0
			band_polyline(PackedVector2Array([at + side - d * 8.0, at, at - side - d * 8.0]), Color(colors[1], al * fade * (1.0 - 0.2 * n)), 3.0)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var colors: Array = run.colors
	var fade := 1.0 - u
	var head := feet - Vector2(0, head_top(f) + EYE_LIFT)
	match kind(run):
		&"eye":
			for n in 6:
				var dv := Vector2.from_angle(TAU * n / 6.0)
				band_line(head + dv * EYE_WIDTH * 0.8, head + dv * EYE_WIDTH * (0.95 + 0.3 * u), Color(colors[0], al * fade), 2.0)
			eye(head, EYE_WIDTH, clampf(ease_out(u * 3.0), 0.0, 1.0) * (1.0 - 0.5 * u), colors, al * fade)
		&"ghost":
			for s in [-1.0, 1.0]:
				var at := feet + Vector2(GHOST_GAP * s * (0.6 + 0.8 * u), 0)
				silhouette(at, GHOST_HEIGHT, Color(colors[0], 0.35 * al * fade), Color(colors[1], al * fade), 0.3 * s)
		&"night":
			var c := head + Vector2(0, -6)
			v._inked(lune(c, MOON_RADIUS, Vector2(1, 0), 0.3), Color(style().void_color, 0.95 * al * fade), 3.0)
			v.draw_line(c + Vector2(-MOON_RADIUS * 0.2, -MOON_RADIUS * 0.7), c + Vector2(MOON_RADIUS * 0.4, 0), Color(colors[0], al * fade), 2.0)
