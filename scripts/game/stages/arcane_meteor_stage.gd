extends ArcaneStage
## The arcane meteors (Meteor, Grand Meteor): a rune target is drawn on the floor where it will land,
## tightening; high in the sky a burning rock comes down at a slant toward it, its shadow on the target
## growing as it nears; it lands with the hit: a shock ring, the stone of the floor thrown up in shards; a
## crater with a molten rim stays. Grand Meteor first splits the sky over the spot with a jagged crack the
## rock falls out of, is far bigger, drags burning chunks after it and leaves rim stones standing round a
## wider crater.
## Variant keys: grand (bool).

const LOOK := &"arcane_meteor"
const AFTER_TICKS := 130
## The rock: its radius, its tail, how high it starts and how far back along the slant, ticks it falls.
const ROCK := 44.0
const TAIL := 240.0
const FALL_HEIGHT := 200.0
const FALL_BACK := 55.0
const FALL_TICKS := 16
## Grand: the rock and crater times the plain one, the chunks after it, the sky crack's width.
const GRAND_SCALE := 2.1
const CHUNKS := 3
const CRACK_WIDTH := 110.0
const RIM_STONES := 9
## The sky ring's flattening, the tail's embers, the crater's depth.
const CRACK_FLAT := 0.3
const TAIL_EMBERS := 9
const CRATER_DEPTH := 20.0
## The landing: shock ring ticks and size (times the zone), shards.
const SHOCK_TICKS := 18
const SHOCK_REACH := 1.8
const SHARDS := 8


func after_ticks() -> int:
	return AFTER_TICKS


func _grand(run: Dictionary) -> bool:
	return bool(vk(run, "grand", false))


func _scale(run: Dictionary) -> float:
	return GRAND_SCALE if _grand(run) else 1.0


func _r(run: Dictionary) -> float:
	return zone_radius(run, 60.0)


## Ticks from the run's action start the rock lands (its first active frame).
func _land(run: Dictionary) -> int:
	return (run.action as ActionData).startup


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var c := zone_screen(run)
	var at := int(run.at)
	var land := _land(run)
	var colors: Array = run.colors
	var r := _r(run)
	if at < land:
		# The rock's shadow on the target, growing as it falls (the rock is in draw_air).
		var fall := mini(FALL_TICKS + (8 if _grand(run) else 0), land)
		var fu := clampf(float(at - (land - fall) + 1) / fall, 0.0, 1.0)
		if fu > 0.0:
			drop_shadow(c, FALL_HEIGHT * (1.0 - fu * fu) + ROCK, ROCK * _scale(run) * 1.6, al)
		# The rune target tightening on the spot.
		var u := startup_share(run)
		var rr := r * (1.6 - 0.6 * u)
		seal_circle(c, rr, colors, al, tick(), 4, 0, 0.01, 0.12)
		for k in 4:
			var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * k + u * PI * 0.5)
			band_line(ground(c, d * rr * 1.15), ground(c, d * rr * 0.7), Color(colors[0], al), 4.0)
		for k in 6:
			floor_glyph(ground(c, Vector2.from_angle(TAU * k / 6.0 - tick() * 0.03) * rr * 0.8), 10.0, k, colors[1], al)
	else:
		_crater(run, c, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_crater(run, zone_screen(run), al)


func draw_air(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var at := at_now(run)
	var land := _land(run)
	var colors: Array = run.colors
	var s := _scale(run)
	var fall := mini(FALL_TICKS + (8 if _grand(run) else 0), land)
	var top := c + Vector2(FALL_BACK * s, -FALL_HEIGHT)
	if _grand(run) and at < land + 6:
		# The sky splits over the spot: a jagged crack that opens through the startup.
		var open := ease_out(clampf(float(at + 1) / float(maxi(land - fall, 1) + 4), 0.0, 1.0)) * (1.0 if at < land else 1.0 - float(at - land) / 6.0)
		var w := CRACK_WIDTH * open
		solid_loop(top, w, w * CRACK_FLAT, 0.0, 9.0 * open + 2.0, Color(colors[0], 1.0), al * open, RING_PART_FAR)
		solid_loop(top, w, w * CRACK_FLAT, 0.0, 9.0 * open + 2.0, Color(colors[0], 1.0), al * open, RING_PART_NEAR)
		solid_loop(top, w * 0.6, w * 0.6 * CRACK_FLAT, 0.0, 3.0, Color(colors[1], 1.0), al * open)
	var since := at - (land - fall)
	if since >= 0 and at < land:
		var u := float(since + 1) / fall
		var head := top.lerp(c, u * u)
		var along := (c - top).normalized()
		if _grand(run):
			for k in CHUNKS:
				var lag := float(k + 1) * 0.12
				var hu := clampf(u - lag, 0.0, 1.0)
				var ch := top.lerp(c, hu * hu) + along.orthogonal() * (k - 1) * 30.0
				_rock(ch, along, ROCK * 0.45, TAIL * 0.5, colors, al, k + 3)
		_rock(head, along, ROCK * s, TAIL * s, colors, al, 0)
	var after := at - land
	if after >= 0 and after < SHOCK_TICKS:
		var u := float(after) / SHOCK_TICKS
		ring(c, _r(run) * SHOCK_REACH * s * ease_out(u), colors, al * (1.0 - u), 12.0)
		shards(c, _r(run) * 0.8, colors, u, al * (1.0 - u * 0.5), SHARDS, 2.2 * s, 60.0 * s, 0.35)
		if after == 0:
			light(c, _r(run) * 3.0 * s, colors[0])


## A falling rock: a tapered burning tail behind, an inked faceted stone with a molten crack.
func _rock(head: Vector2, along: Vector2, r: float, tail: float, colors: Array, al: float, seed: int) -> void:
	# The burning tail: three nested flame cones tapering back from the stone, jagged edges, then a few embers.
	var side0 := along.orthogonal()
	for layer in 3:
		var k := 1.0 - 0.3 * layer
		var col := Color(colors[0], 1.0).lerp(colors[1], 0.35 * layer).lerp(style().bone, 0.15 * layer)
		var pts := PackedVector2Array([head + side0 * r * k])
		for q in range(1, TAIL_EMBERS):
			var u := float(q) / TAIL_EMBERS
			var wob := (noise(seed + layer, q + tick() / 3) - 0.5) * r * 0.5
			pts.append(head - along * tail * u * k + side0 * (r * k * (1.0 - u) + wob))
		pts.append(head - along * tail * k)
		for q in range(TAIL_EMBERS - 1, 0, -1):
			var u := float(q) / TAIL_EMBERS
			var wob := (noise(seed + layer + 5, q + tick() / 3) - 0.5) * r * 0.5
			pts.append(head - along * tail * u * k - side0 * (r * k * (1.0 - u) + wob))
		pts.append(head - side0 * r * k)
		if layer == 0:
			inked(pts, Color(col, 0.92 * al), 3.0)
		else:
			v.draw_colored_polygon(pts, Color(col, 0.95 * al))
	for q in 4:
		var u := 0.2 + 0.2 * q
		solid_ball(head - along * tail * u + side0 * (noise(seed + q, 7) - 0.5) * r * 1.6, r * 0.14, Color(colors[1], 1.0), al, false)
	solid_rock(head, r, seed + 1, style().stone_light.lerp(colors[0], 0.25), al)
	var side := along.orthogonal()
	v.draw_line(head - side * r * 0.4, head + along * r * 0.3, Color(colors[1], al), 3.0)
	v.draw_line(head + along * r * 0.3, head + side * r * 0.5, Color(colors[0], al), 2.0)


## The crater left on the floor: a dark bowl with a molten rim; Grand Meteor's has rim stones standing.
func _crater(run: Dictionary, c: Vector2, al: float) -> void:
	var r := _r(run) * (1.0 if not _grand(run) else 1.15)
	var colors: Array = run.colors
	floor_pit(c, r, r * ArenaView.Y_SCALE, CRATER_DEPTH, style().void_color.lerp(colors[0], 0.25), al)
	solid_ring(c, r, 4.0, Color(colors[0], 1.0), al)
	for k in 6:
		var d := Vector2.from_angle(TAU * k / 6.0 + 0.4)
		band_line(ground(c, d * r), ground(c, d * r * (1.35 + 0.2 * noise(k, 121))), Color(colors[1], 0.8 * al), 2.0, 2.0, 0.6)
	if _grand(run):
		for k in RIM_STONES:
			var d := Vector2.from_angle(TAU * k / RIM_STONES)
			var foot := ground(c, d * r * 1.05)
			var h := 14.0 + 12.0 * noise(k, 123)
			cast(foot, h * 0.5, h, al)
			solid_rock(foot - Vector2(0, h * 0.4), h * 0.6, k, style().stone_light, al)
