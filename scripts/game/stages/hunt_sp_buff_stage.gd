extends HuntStage
## The hunter's stances and steps with no hitbox of their own (Disengage, Eagle Eye, Ghost Feint, Night
## Incarnate): a short emblem on the caster and a brief ring. Disengage: floor chevrons for the leap back;
## Eagle Eye: a small eye over the head; Ghost Feint: two ghost silhouettes of the hunter beside it; Night
## Incarnate: a black crescent moon standing behind the head and a dark ring. Spaces: chevrons and rings on the
## floor (squashed), the eye and moon above the head, the ghosts standing with feet.

const LOOK := &"hunt_sp_buff"
const AFTER_TICKS := 45
const RING_RADIUS := 47.6
const EYE_WIDTH := 36.4
const EYE_LIFT := 40.0
const GHOST_GAP := 26.0
const GHOST_HEIGHT := 56.0
const MOON_RADIUS := 28.0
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
	solid_ring(feet, RING_RADIUS * (0.6 + 0.6 * ease_out(u)), 3.5, Color(colors[0], 1.0), al * fade)
	if kind(run) == &"leap":
		var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
		var from := to_screen(run.origin)
		for n in CHEVRONS:
			var at := from - d * (18.0 + 22.0 * n) * ease_out(minf(u * 2.0, 1.0))
			var side := d.orthogonal() * 12.0
			floor_crack(PackedVector2Array([at + side - d * 8.0, at, at - side - d * 8.0]), 3.5, 3.0, Color(colors[1], 1.0), al * fade * (1.0 - 0.2 * n), 0.8)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var colors: Array = run.colors
	var fade := 1.0 - u
	var head := feet - Vector2(0, head_top(f) + EYE_LIFT)
	match kind(run):
		&"eye":
			light_pool(feet, EYE_WIDTH, Color(colors[0], 1.0), al * fade)
			eye(head, EYE_WIDTH, clampf(ease_out(u * 3.0), 0.0, 1.0) * (1.0 - 0.5 * u), colors, al * fade, head_top(f) + EYE_LIFT)
		&"ghost":
			for s in [-1.0, 1.0]:
				var at := feet + Vector2(GHOST_GAP * s * (0.6 + 0.8 * u), 0)
				silhouette(at, GHOST_HEIGHT, Color(colors[0], 0.9 * al * fade), Color(colors[1], al * fade), 0.3 * s)
		&"night":
			var c := head + Vector2(0, -6)
			moon_plane(c, Vector2(0, 1), MOON_RADIUS, 0.3, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.3), 0.95), al * fade, head_top(f) + EYE_LIFT)
