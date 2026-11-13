extends ArcaneStage
## The arcane fires on the floor (Sea of Flames, Fire Carpet). Sea of Flames: through the startup the floor
## round the caster floods ring by ring with standing flame tongues (each on its foot, the ones behind the
## caster under it), a wave rolling out to the edge; scorched rings and embers stay. Fire Carpet: a carpet of
## fire unrolls behind the dash along the floor, its border woven, a rolled front turning under the caster's
## feet and flames standing along it; the burnt carpet stays.
## Variant keys: kind (sea, carpet).

const LOOK := &"arcane_fire"
const AFTER_TICKS := 150
## Sea: rings of flames, flames on the outer ring, their height by rung, the radius with no zone.
const SEA_RINGS := 3
const SEA_FLAMES := 14
const FLAME_HEIGHT := {3: 40.0, 4: 52.0, 5: 66.0}
const SEA_RADIUS := 170.0
## The wave at the edge of the flood: its height and how long it rolls after the startup.
const WAVE_HEIGHT := 40.0
const WAVE_TICKS := 14
## Carpet: its width, the rolled front's radius, flames standing along it (one each this many px).
const CARPET_WIDTH := 100.0
const ROLL_RADIUS := 20.0
## The scorched plate's and the carpet's thickness (px).
const SCORCH_H := 3.0
const CARPET_THICK := 4.0
const CARPET_FLAME_EVERY := 18.0


func after_ticks() -> int:
	return AFTER_TICKS


func _sea(run: Dictionary) -> bool:
	return StringName(vk(run, "kind", &"sea")) == &"sea"


func _h(run: Dictionary) -> float:
	return float(FLAME_HEIGHT.get(int(run.rung), 34.0))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if _sea(run):
		_sea_floor(run, al, 1.0)
		_sea_flames(run, feet, al, true)
	else:
		_carpet(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if _sea(run):
		_sea_flames(run, feet, al, false)
	else:
		_carpet(run, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	if _sea(run):
		_sea_floor(run, al, 1.0)
		# Embers: low flames still licking the floor, smaller as the after goes on.
		var c := zone_screen(run)
		var r := zone_radius(run, SEA_RADIUS)
		var fade := 1.0 - float(since_end(run)) / AFTER_TICKS
		for k in count(10):
			var d := Vector2.from_angle(TAU * noise(int(run.seed), k + 111)) * r * (0.2 + 0.75 * noise(k, 113))
			flame(ground(c, d), _h(run) * 0.6 * fade, run.colors, al, k + tick() / 6)
	else:
		_carpet_floor(run, to_screen(run.pos), al, true)


# --- Sea of Flames ---

## How far the flood has spread (0 to 1).
func _spread(run: Dictionary) -> float:
	if int(run.ended) >= 0:
		return 1.0
	return ease_out(clampf(float(int(run.at) + 1) / float((run.action as ActionData).startup + 4), 0.0, 1.0))


func _sea_floor(run: Dictionary, al: float, _u: float) -> void:
	var c := zone_screen(run)
	var r := zone_radius(run, SEA_RADIUS) * _spread(run)
	var colors: Array = run.colors
	floor_plate(c, r, r * ArenaView.Y_SCALE, SCORCH_H, Color(style().ink.lerp(colors[0], 0.25), 0.7), al)
	wash(c, r, Color(colors[0], 0.3 * al))
	for k in SEA_RINGS:
		if k == SEA_RINGS - 1:
			solid_ring(c, r, 5.0, Color(colors[0], 1.0), al)
		else:
			floor_arc(c, r * (k + 1) / SEA_RINGS, 0.0, TAU, Color(colors[1], 0.8 * al), 1.5)


func _sea_flames(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var c := zone_screen(run)
	var full := zone_radius(run, SEA_RADIUS)
	var spread := _spread(run)
	var colors: Array = run.colors
	var a: ActionData = run.action
	for ring_i in SEA_RINGS:
		var rr := full * float(ring_i + 1) / SEA_RINGS
		if rr > full * spread + 1.0:
			continue
		var n := count(maxi(4, SEA_FLAMES * (ring_i + 1) / SEA_RINGS))
		for k in n:
			var ang := TAU * (k + 0.5 * (ring_i % 2)) / n
			var foot := ground(c, Vector2.from_angle(ang) * rr)
			if behind(foot, feet) != back:
				continue
			var h := _h(run) * (0.7 + 0.5 * noise(k, ring_i + 115))
			flame(foot, h, colors, al, k + ring_i * 31 + tick() / 4)
	# The wave at the edge: a tall crest rolling out at the end of the startup.
	var since := int(run.at) - a.startup
	if since >= 0 and since < WAVE_TICKS:
		var u := float(since) / WAVE_TICKS
		for k in 24:
			var ang := TAU * k / 24.0
			var foot := ground(c, Vector2.from_angle(ang) * full * (0.9 + 0.15 * u))
			if behind(foot, feet) != back:
				continue
			flame(foot, WAVE_HEIGHT * (1.0 - u * 0.6), colors, al, k + tick())
		if since == 0:
			light(c, full * 1.5, colors[0])


# --- Fire Carpet ---

func _carpet(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if back:
		_carpet_floor(run, feet, al, false)
	var colors: Array = run.colors
	var origin := to_screen(run.origin)
	var span := feet - origin
	var span_len := span.length()
	if span_len < 4.0:
		# Before the dash: the rolled carpet lies at the caster's feet, smouldering.
		if not back:
			_roll(feet, screen_dir(int(run.facing)), colors, al)
		return
	var along := span / span_len
	for k in int(span_len / CARPET_FLAME_EVERY):
		var d := float(k) * CARPET_FLAME_EVERY + CARPET_FLAME_EVERY * 0.5
		for side: float in [-1.0, 1.0]:
			var foot := origin + along * d + Vector2(-along.y, along.x * ArenaView.Y_SCALE) * side * CARPET_WIDTH * 0.35
			if behind(foot, feet) != back:
				continue
			flame(foot, _h(run) * (0.6 + 0.4 * noise(k, int(side) + 117)), colors, al, k + tick() / 4)
	if not back:
		_roll(feet + along * 18.0, along, colors, al)


## The carpet lying on the floor from where the dash began to `to`: a band with a woven border.
func _carpet_floor(run: Dictionary, to: Vector2, al: float, burnt: bool) -> void:
	var colors: Array = run.colors
	var from := to_screen(run.origin)
	var span := to - from
	if span.length() < 4.0:
		return
	var along := span.normalized()
	var side := Vector2(-along.y, along.x)
	side = Vector2(side.x, side.y * ArenaView.Y_SCALE).normalized() * CARPET_WIDTH * 0.5 * maxf(absf(along.x), 0.5)
	var fill := Color(style().ink.lerp(colors[0], 0.25 if burnt else 0.7), 0.85 * al)
	thick(PackedVector2Array([from + side, to + side, to - side, from - side]), Vector2(0, CARPET_THICK), Color(fill, 1.0), fill.a, 3.0)
	from -= Vector2(0, CARPET_THICK)
	to -= Vector2(0, CARPET_THICK)
	band_line(from + side * 0.7, to + side * 0.7, Color(colors[1], al), 2.0, 1.0, 0.4)
	band_line(from - side * 0.7, to - side * 0.7, Color(colors[1], al), 2.0, 1.0, 0.4)
	var n := int(span.length() / 24.0)
	for k in n:
		var p := from + along * (12.0 + 24.0 * k)
		var diamond := PackedVector2Array([p + along * 8.0, p + side * 0.35, p - along * 8.0, p - side * 0.35])
		v.draw_colored_polygon(diamond, Color(colors[1] if not burnt else colors[0], 0.8 * al))


## The rolled front of the carpet: an upright disc (seen end on) turning, rolling along `dir`.
func _roll(at: Vector2, _dir: Vector2, colors: Array, al: float) -> void:
	# A rolled carpet lying across the way: a slab with its coils drawn on the lit top.
	var w := CARPET_WIDTH * 0.8
	cast(at, w * 0.5, ROLL_RADIUS * 1.6, al)
	solid_box(at, w, ROLL_RADIUS * 1.6, ROLL_RADIUS * 1.6, Color(colors[0], 1.0), al)
	for k in 3:
		var y := -ROLL_RADIUS * 1.6 - ROLL_RADIUS * 0.3 + ROLL_RADIUS * 0.3 * k
		v.draw_line(at + Vector2(-w * 0.45, y * 0.0 - ROLL_RADIUS * 1.6 + 4.0 * k), at + Vector2(w * 0.45, -ROLL_RADIUS * 1.6 + 4.0 * k), Color(colors[1], al), 2.0)
