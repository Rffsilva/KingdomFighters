extends HuntStage
## The hunter's stances and steps with no hitbox of their own (Disengage, Eagle Eye, Ghost Feint, Night
## Incarnate): a short emblem on the caster and a brief ring. Disengage: floor chevrons for the leap back;
## Eagle Eye: a small eye over the head; Ghost Feint: two ghost silhouettes of the hunter beside it; Night
## Incarnate: a black crescent moon standing behind the head and a dark ring. Spaces: chevrons and rings on the
## floor (squashed), the eye and moon above the head, the ghosts standing with feet.

const LOOK := &"hunt_sp_buff"
const AFTER_TICKS := 120
## Ticks the stances fade over after their active frames; Night Incarnate holds its aura the whole AFTER_TICKS, fading to NIGHT_KEEP.
const FADE_TICKS := 34.0
const NIGHT_KEEP := 0.45
const RING_RADIUS := 72.0
const EYE_WIDTH := 84.0
const BIRD_SPAN := 170.0
const AURA_H := 120.0
const AURA_W := 40.0
const EYE_LIFT := 40.0
const GHOST_GAP := 26.0
const GHOST_HEIGHT := 90.0
const MOON_RADIUS := 46.0
const CHEVRONS := 3
## How far the swept arrow trail of the back-hop reaches away from the prey.
const LEAP_SWEEP := 270.0
const EYE_R := 74.0
const BURST_R := 74.0


func after_ticks() -> int:
	return AFTER_TICKS


func _u(run: Dictionary) -> float:
	var span := float((run.action as ActionData).startup + (run.action as ActionData).active) + (float(AFTER_TICKS) if kind(run) == &"night" else FADE_TICKS)
	var t := float(int(run.at)) if not ended(run) else float(int(run.at)) + float(since_end(run))
	return clampf(t / span, 0.0, 1.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var colors: Array = run.colors
	var fade := 1.0 - u * (1.0 - NIGHT_KEEP if kind(run) == &"night" else 1.0)
	solid_ring(feet, RING_RADIUS * (0.6 + 0.6 * ease_out(u)), 7.0, Color(colors[0], 1.0), al * fade)
	light_pool(feet, RING_RADIUS * 1.3, Color(colors[0], 1.0), al * fade)
	if kind(run) == &"leap":
		var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
		var from := to_screen(run.origin)
		cloud(from - Vector2(0, 18.0), from, 80.0, Color(style().bone.lerp(Color(colors[0], 1.0), 0.35), 1.0), 0.9 * al * fade, int(run.seed), 6)
		var tip := from - d * LEAP_SWEEP * ease_out(minf(u * 2.0, 1.0))
		bold_trail(from - Vector2(0, 40.0) + (tip - from), d, LEAP_SWEEP * 1.1, 62.0, colors, 0.95 * al * fade)
		impact(from - Vector2(0, 30.0), from, BURST_R, colors, al, clampf(u * 1.5, 0.0, 1.0), int(run.seed))
		arrow(tip - Vector2(0, 40.0), -d, 140.0, colors, al * fade, 10.0, 40.0)
		for n in CHEVRONS:
			var at := from - d * (30.0 + 36.0 * n) * ease_out(minf(u * 2.0, 1.0))
			var side := d.orthogonal() * 22.0
			floor_crack(PackedVector2Array([at + side - d * 8.0, at, at - side - d * 8.0]), 11.0, 3.0, Color(colors[1], 1.0), al * fade * (1.0 - 0.2 * n), 0.8)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var u := _u(run)
	var colors: Array = run.colors
	var fade := 1.0 - u * (1.0 - NIGHT_KEEP if kind(run) == &"night" else 1.0)
	var head := feet - Vector2(0, head_top(f) + EYE_LIFT)
	match kind(run):
		&"eye":
			reticle(feet, EYE_WIDTH * 1.2, 9.0, colors, al * fade)
			eye(head - Vector2(0, EYE_R * 0.4), EYE_R, 1.0 - 0.5 * u, colors, al * fade, EYE_R * 0.9)
			light_pool(feet, EYE_WIDTH * 1.6, Color(colors[1], 1.0), 0.9 * al * fade)
			var dx := 1.0 if sim_dir(int(run.facing)).x >= 0.0 else -1.0
			bird_solid(feet + Vector2(-dx * 30.0, -head_top(f) - 4.0), BIRD_SPAN, dx, Color(colors[0], 1.0), Color(colors[1], 1.0), al * fade, 0.0, &"eagle")
		&"ghost":
			for s in [-1.0, 1.0]:
				var at := feet + Vector2(GHOST_GAP * s * (0.6 + 0.8 * u), 0)
				silhouette(at, GHOST_HEIGHT, Color(colors[0], 0.9 * al * fade), Color(colors[1], al * fade), 0.3 * s)
		&"night":
			var base := Color(style().void_color.lerp(Color(colors[0], 1.0), 0.35), 1.0)
			var col := PackedVector2Array([feet + Vector2(-AURA_W, 0), feet + Vector2(-AURA_W * 0.8, -AURA_H), feet + Vector2(AURA_W * 0.8, -AURA_H), feet + Vector2(AURA_W, 0)])
			v.draw_colored_polygon(col, Color(base, 0.55 * al * fade))
			v.draw_polyline(PackedVector2Array([col[0], col[1]]), Color(lit_tone(Color(colors[0], 1.0)), 0.9 * al * fade), 4.0)
			v.draw_polyline(PackedVector2Array([col[3], col[2]]), Color(shade_tone(base), 0.8 * al * fade), 4.0)
			var c := head + Vector2(0, -6)
			moon_plane(c, Vector2(1, 0.2).normalized(), MOON_RADIUS, 0.3, Color(Color(colors[1], 1.0).lerp(base, 0.3), 0.95), al * fade, head_top(f) + EYE_LIFT)
			light_pool(feet, AURA_W * 2.2, Color(colors[0], 1.0), al * fade)
