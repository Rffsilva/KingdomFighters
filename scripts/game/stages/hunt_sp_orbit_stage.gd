extends HuntStage
## Things that circle the hunter for a few seconds (Chakram Storm, Hurricane Throw, Shadow Clones, Raven
## Scout): drawn through the live projectiles (or, with none yet, on an analytic ring), each with a squashed
## shadow, over a thin orbit ellipse on the floor. Chakram: a spinning ring with a cutting edge; Hurricane: axes;
## Clones: shadow figures standing on the ring with feet; Raven: a bird (two wing chevrons) that dives.
## Spaces: orbit ellipse on the floor, circlers at shoulder height over a floor point with a shadow, clones
## standing with feet.

const LOOK := &"hunt_sp_orbit"
const AFTER_TICKS := 300
const ORBIT_RADIUS := 100.0
const ORBIT_RATE := 0.09
const CHAKRAM_RADIUS := 40.0
const AXE_RADIUS := 38.0
const CLONE_HEIGHT := 90.0
const RAVEN_SPAN := 100.0
const RAVEN_BODY := 5.0
const RAVEN_DEPTH := 3.0
const ORBIT_W := 7.0
const ORBIT_ALPHA := 0.75
const ANALYTIC_COUNT := {&"chakram": 2, &"hurricane": 2, &"clones": 3, &"raven": 1}


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	if ended(run) and shots(run).is_empty():
		return
	var colors: Array = run.colors
	var me := to_screen(run.pos)
	solid_ring(me, ORBIT_RADIUS, ORBIT_W, Color(colors[1], 1.0), ORBIT_ALPHA * al)
	light_pool(me, ORBIT_RADIUS * 1.2, Color(colors[0], 1.0), 0.8 * al)
	_pieces(run, al, false)


func draw_air(run: Dictionary, al: float) -> void:
	_pieces(run, al, true)


## Every circler: the far half of the orbit is drawn before the body (`near` false), the near half over it.
func _pieces(run: Dictionary, al: float, near: bool) -> void:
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
		if (floor_pt.y >= me.y) != near:
			continue
		var k := depth_scale(floor_pt.y, me.y)
		var head := floor_pt - lift
		match kind_of:
			&"chakram":
				arc(head, CHAKRAM_RADIUS * 1.3 * k, spin - 1.4, spin, Color(colors[1], 0.7 * al), 8.0)
				chakram(head, CHAKRAM_RADIUS * k, spin, colors, al, lift.y)
			&"hurricane":
				axe(head, AXE_RADIUS * k, spin, colors, al, lift.y)
				arc(head, AXE_RADIUS * 1.5 * k, spin - 1.6, spin, Color(colors[1], 0.85 * al), 9.0)
			&"clones":
				silhouette(floor_pt, CLONE_HEIGHT * k, Color(style().void_color, 0.6 * al), Color(colors[0], al), sin(spin) * 0.3)
				var to_me := (me - floor_pt).normalized()
				knife(floor_pt - Vector2(0, CLONE_HEIGHT * 0.5) + to_me.orthogonal() * 12.0, to_me.orthogonal(), 20.0, colors, 0.8 * al, false)
			&"raven":
				_raven(head, floor_pt, lift.y, age, colors, al)


## The raven: a black bird solid circling, a glowing eye, a soft glow under it.
func _raven(head: Vector2, floor_pt: Vector2, height: float, age: int, colors: Array, al: float) -> void:
	drop_shadow(floor_pt, height, RAVEN_SPAN * 0.4, al)
	light_pool(floor_pt, RAVEN_SPAN * 0.5, Color(colors[0], 1.0), 0.6 * al)
	var dx := 1.0 if cos(age * ORBIT_RATE) < 0.0 else -1.0
	bird_solid(head, RAVEN_SPAN, dx, Color(style().void_color.lerp(Color(colors[0], 1.0), 0.18), 1.0), Color(colors[0], 1.0), al, sin(age * 0.5))


static func _ring_poly(c: Vector2, r: float, n: int) -> PackedVector2Array:
	return _disc(c, r, n)
