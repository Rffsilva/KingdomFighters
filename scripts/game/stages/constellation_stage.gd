class_name ConstellationStage
extends SkillStage
## Starfall: a constellation is drawn in the sky over the area and a mark lights on the floor under each
## star; the stars fall one by one with tails, a great star last on the centre; star shaped scorches stay.
## Moved unchanged from SuperStages (stage every Skill, 2026-11-12); look and numbers from the skill look pass V6.

const LOOK := &"constellation"
## Ticks the after stays once the Skill is over (decals and settling pieces).
const AFTER_TICKS := 150
## Stars that fall (besides the great one) and how high the constellation hangs straight over the floor marks
## it will hit (perspective pass 2026-11-12: the sky picture is the floor's picture lifted, each star falls
## straight down the screen onto its mark), plus how much higher each star may sit.
const STARS := 9
const SKY_HEIGHT := 230.0
const SKY_JITTER := 40.0
## A falling star's shadow on its mark: its radius when the star sets off and when it lands (share of its size).
const FALL_SHADOW_FROM := 0.3
const FALL_SHADOW_TO := 1.1
## Ticks a star falls, ticks its landing rings out, its size, its tail's length; the great star's.
const STAR_FALL := 10
const STAR_LAND := 14
const STAR_RADIUS := 19.0
const STAR_TAIL := 120.0
const GREAT_STAR_RADIUS := 32.0
const GREAT_STAR_TAIL := 170.0
## A landing's star burst (px) and the ring it throws.
const LAND_BURST := 34.0
const LAND_RING := 58.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_floor(run: Dictionary, al: float) -> void:
	_constellation_floor(run, v.to_screen(run.origin), al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_constellation_after(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_constellation_air(run, al)


# --- Drawing ---

## Where star k lands on the floor (screen) and hangs in the sky; k == STARS is the great star.
func _star_spot(run: Dictionary, feet: Vector2, k: int) -> Array:
	var reach := float(run.reach)
	var floor_pt := feet
	if k < STARS:
		var ang := TAU * (k + v._hash(int(run.seed), k) * 0.8) / STARS
		floor_pt = v._ground(feet, Vector2.from_angle(ang) * reach * (0.3 + 0.62 * v._hash(k, int(run.seed) + 3)))
	var sky := floor_pt - Vector2(0, SKY_HEIGHT + SKY_JITTER * v._hash(k, 53))
	if k == STARS:
		sky = feet - Vector2(0, SKY_HEIGHT + SKY_JITTER * 1.5)
	return [floor_pt, sky]


## The tick (of the run, from its start) star k lands.
func _land_tick(a: ActionData, k: int) -> int:
	if k == STARS:
		return a.startup + a.active - 3
	return a.startup + 2 + int(float(k) * float(a.active - 8) / STARS)


func _constellation_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	wash(feet, float(run.reach), Color(colors[0], 0.16 * al))
	reach_ring(feet, run, al * (0.6 if at < a.startup else 0.8))
	var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	for k in STARS + 1:
		var spot: Vector2 = _star_spot(run, feet, k)[0]
		var shown := clampf(p * (STARS + 1) * 1.4 - k, 0.0, 1.0)
		var land := _land_tick(a, k)
		if shown <= 0.0 or at >= land:
			continue
		# A mark on the floor where the star will land, tightening as it nears.
		var near := clampf(1.0 - float(land - at) / (STAR_FALL + 4), 0.0, 1.0)
		var r := (14.0 if k < STARS else 30.0) * (1.4 - 0.5 * near)
		v.draw_set_transform(spot, PI * 0.25 * near, Vector2(1.0, ArenaView.Y_SCALE))
		var mark := PackedVector2Array()
		for n in 8:
			mark.append(Vector2.from_angle(TAU * n / 8.0) * (r if n % 2 == 0 else r * 0.35))
		mark.append(mark[0])
		v.draw_polyline(mark, Color(ArenaView.STYLE.ink, 0.6 * al * shown), 5.0)
		v.draw_polyline(mark, Color(colors[1], al * shown * (0.5 + 0.5 * near)), 2.0)
		v.draw_set_transform(Vector2.ZERO)
		# The falling star's shadow grows on its mark as it nears.
		var since := at - (land - STAR_FALL)
		if since >= 0:
			var u := float(since + 1) / STAR_FALL
			var sr := (GREAT_STAR_RADIUS if k == STARS else STAR_RADIUS) * lerpf(FALL_SHADOW_FROM, FALL_SHADOW_TO, u * u)
			contact_shadow(spot, sr, al)
	# The landings: rings and a star burst lying on the floor.
	for k in STARS + 1:
		var land := _land_tick(a, k)
		var after := at - land
		if after < 0 or after >= STAR_LAND:
			continue
		var u := float(after) / STAR_LAND
		var spot: Vector2 = _star_spot(run, feet, k)[0]
		var great := k == STARS
		var scale := 2.2 if great else 1.0
		v._draw_ring(spot, LAND_RING * scale * ease_out(u), colors, al * (1.0 - u), 4.0 if great else 3.0)
		if great:
			v._draw_ring(spot, float(run.reach) * 1.1 * ease_out(u), colors, al * (1.0 - u), 5.0)
		v.draw_set_transform(spot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		star(Vector2.ZERO, LAND_BURST * scale * (1.0 - 0.6 * u), 8, Color(colors[0], al * (1.0 - u)),
			Color(colors[1], al * (1.0 - u)), u * 0.6, 3.0)
		v.draw_set_transform(Vector2.ZERO)


func _constellation_air(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.origin)
	var a: ActionData = run.action
	var at := int(run.at) if int(run.ended) < 0 else a.startup + a.active + a.recovery + v.sim.tick - int(run.ended)
	var colors: Array = run.colors
	var p := clampf(float(at + 1) / a.startup, 0.0, 1.0)
	var done := at >= a.startup + a.active
	# The constellation: stars light one by one through the startup, lines drawn between them; a star goes
	# dark when it falls. After the shower its lines drift up and fade.
	var drift := 0.0 if not done else float(at - a.startup - a.active) * 0.8
	var line_alpha := al * (1.0 if not done else clampf(1.0 - drift / 60.0, 0.0, 1.0))
	var prev := Vector2.ZERO
	for k in STARS + 1:
		var sky: Vector2 = _star_spot(run, feet, k)[1] - Vector2(0, drift)
		var shown := clampf(p * (STARS + 1) * 1.4 - k, 0.0, 1.0)
		if k > 0 and shown > 0.0 and line_alpha > 0.01:
			v.draw_line(prev, prev.lerp(sky, shown), Color(ArenaView.STYLE.ink, 0.5 * line_alpha), 4.0)
			v.draw_line(prev, prev.lerp(sky, shown), Color(colors[1], 0.55 * line_alpha), 1.5)
		prev = sky
		var start := _land_tick(a, k) - STAR_FALL
		if shown > 0.0 and at < start:
			var twinkle := 0.85 + 0.15 * sin(v.sim.tick * 0.3 + k)
			star(sky, (7.0 if k < STARS else 13.0) * twinkle * shown, 4, Color(colors[0], al), Color(colors[1], al), 0.0, 2.0)
	if int(run.ended) >= 0:
		return
	# The fall and the landings.
	for k in STARS + 1:
		var land := _land_tick(a, k)
		var spots := _star_spot(run, feet, k)
		var since := at - (land - STAR_FALL)
		var great := k == STARS
		if since >= 0 and since < STAR_FALL:
			var u := float(since + 1) / STAR_FALL
			var head: Vector2 = (spots[1] as Vector2).lerp(spots[0], u * u)
			var along: Vector2 = ((spots[0] as Vector2) - (spots[1] as Vector2)).normalized()
			_falling_star(head, along, GREAT_STAR_RADIUS if great else STAR_RADIUS,
				GREAT_STAR_TAIL if great else STAR_TAIL, colors, al, k)
		if at == land:
			v.note_light(v, spots[0], LAND_RING * (2.2 if great else 1.0) * 2.0, colors[0])


## A falling star: a tapered tail behind it, then an inked five-point star with a bright heart.
func _falling_star(head: Vector2, along: Vector2, r: float, tail: float, colors: Array, al: float, k: int) -> void:
	var side := along.orthogonal()
	var back := head - along * tail
	v.draw_colored_polygon(PackedVector2Array([head + side * r * 0.8, back, head - side * r * 0.8]), Color(colors[0], 0.55 * al))
	v.draw_colored_polygon(PackedVector2Array([head + side * r * 0.35, head - along * tail * 0.6, head - side * r * 0.35]),
		Color(colors[1], 0.8 * al))
	v._facet(head, r * 1.6, Color(colors[0], 0.3 * al))
	star(head, r, 5, Color(colors[0], al), Color(colors[1], al), v.sim.tick * 0.2 + k, 3.0)


func _constellation_after(run: Dictionary, al: float) -> void:
	var feet := v.to_screen(run.origin)
	for k in STARS + 1:
		var spot: Vector2 = _star_spot(run, feet, k)[0]
		var r := (20.0 if k < STARS else 46.0)
		v.draw_set_transform(spot, v._hash(k, int(run.seed)) * TAU, Vector2(1.0, ArenaView.Y_SCALE))
		var pts := PackedVector2Array()
		for n in 10:
			pts.append(Vector2.from_angle(TAU * n / 10.0) * (r if n % 2 == 0 else r * 0.42))
		v.draw_colored_polygon(pts, Color(ArenaView.STYLE.ink, 0.45 * al))
		pts.append(pts[0])
		v.draw_polyline(pts, Color(run.colors[0], 0.7 * al), 2.0)
		v.draw_set_transform(Vector2.ZERO)
