extends HuntStage
## Things that circle the hunter for a few seconds (Chakram Storm, Hurricane Throw, Shadow Clones, Raven
## Scout): drawn through the live projectiles (or, with none yet, on an analytic ring), each with a squashed
## shadow, over a thin orbit ellipse on the floor. Chakram: a spinning ring with a cutting edge; Hurricane: axes;
## Clones: shadow figures standing on the ring with feet; Raven: a bird (two wing chevrons) that dives.
## Spaces: orbit ellipse on the floor, circlers at shoulder height over a floor point with a shadow, clones
## standing with feet.

const LOOK := &"hunt_sp_orbit"
const AFTER_TICKS := 300
const ORBIT_RADIUS := 78.0
const ORBIT_RATE := 0.09
const CHAKRAM_RADIUS := 14.0
const AXE_RADIUS := 13.0
const CLONE_HEIGHT := 50.0
const RAVEN_SPAN := 16.0
const ANALYTIC_COUNT := {&"chakram": 2, &"hurricane": 2, &"clones": 3, &"raven": 1}


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	if ended(run) and shots(run).is_empty():
		return
	var colors: Array = run.colors
	floor_arc(to_screen(run.pos), ORBIT_RADIUS, 0.0, TAU, Color(colors[1], 0.35 * al), 2.0, 2.0)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var live := shots(run)
	var me := to_screen(run.pos)
	var kind_of := kind(run)
	var lift := Vector2(0, ArenaView.RIG.shoulder_height)
	var points := []
	for p in live:
		points.append([to_screen((p as ProjectileState).pos), age_of(p as ProjectileState)])
	if points.is_empty() and not ended(run):
		var n: int = ANALYTIC_COUNT.get(kind_of, 2)
		for k in n:
			var ang := TAU * k / n + int(run.at) * ORBIT_RATE
			points.append([ground(me, Vector2.from_angle(ang) * ORBIT_RADIUS), int(run.at)])
	var i := 0
	for entry in points:
		var floor_pt: Vector2 = entry[0]
		var age: int = entry[1]
		var spin := age * 0.45 + i
		i += 1
		var head := floor_pt - lift
		match kind_of:
			&"chakram":
				shadow(floor_pt, 9.0, al, 0.7)
				v._inked(_ring_poly(head, CHAKRAM_RADIUS, 12), Color(colors[0], 0.0), 3.0)
				arc(head, CHAKRAM_RADIUS, spin, spin + TAU * 0.85, Color(colors[0], al), 4.0)
				arc(head, CHAKRAM_RADIUS * 0.6, spin + 1.0, spin + 4.8, Color(colors[1], al), 2.0)
			&"hurricane":
				shadow(floor_pt, 8.0, al, 0.7)
				axe(head, AXE_RADIUS, spin, colors, al)
				arc(head, AXE_RADIUS * 1.5, spin - 1.2, spin, Color(colors[1], 0.6 * al), 3.0)
			&"clones":
				shadow(floor_pt, 14.0, al)
				silhouette(floor_pt, CLONE_HEIGHT, Color(style().void_color, 0.6 * al), Color(colors[0], al), sin(spin) * 0.3)
				var to_me := (me - floor_pt).normalized()
				knife(floor_pt - Vector2(0, CLONE_HEIGHT * 0.5) + to_me.orthogonal() * 12.0, to_me.orthogonal(), 20.0, colors, 0.8 * al, false)
			&"raven":
				shadow(floor_pt, 8.0, al, 0.6)
				var flap := sin(age * 0.7) * 6.0
				for s in [-1.0, 1.0]:
					v._inked(PackedVector2Array([head, head + Vector2(RAVEN_SPAN * s, -6.0 + flap), head + Vector2(RAVEN_SPAN * 1.6 * s, 4.0 + flap * 0.5),
						head + Vector2(RAVEN_SPAN * 0.5 * s, 5.0)]), Color(style().void_color, al), 2.0)
				v._inked(_ring_poly(head + Vector2(0, 2), 4.5, 6), Color(colors[0], al), 1.5)


static func _ring_poly(c: Vector2, r: float, n: int) -> PackedVector2Array:
	return _disc(c, r, n)
