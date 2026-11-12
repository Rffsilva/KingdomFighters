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
const ROCK := 26.0
const TAIL := 150.0
const FALL_HEIGHT := 320.0
const FALL_BACK := 160.0
const FALL_TICKS := 16
## Grand: the rock and crater times the plain one, the chunks after it, the sky crack's width.
const GRAND_SCALE := 2.1
const CHUNKS := 3
const CRACK_WIDTH := 150.0
const RIM_STONES := 9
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
			shadow(c, ROCK * _scale(run) * (0.4 + 0.9 * fu * fu), al)
		# The rune target tightening on the spot.
		var u := startup_share(run)
		var rr := r * (1.6 - 0.6 * u)
		floor_arc(c, rr, 0.0, TAU, Color(colors[0], al), 3.0)
		floor_arc(c, rr * 0.6, tick() * 0.05, tick() * 0.05 + TAU, Color(colors[1], 0.8 * al), 1.5, 2.0)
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
		var pts := PackedVector2Array()
		for k in 9:
			var x := (float(k) / 8.0 - 0.5) * CRACK_WIDTH * 2.0
			pts.append(top + Vector2(x, (12.0 if k % 2 == 0 else -12.0) * open - 20.0))
		band_polyline(pts, Color(colors[0], al * open), 9.0 * open + 1.0, 5.0, 0.9)
		band_polyline(pts, Color(colors[1], al * open), 3.0 * open, 0.0, 0.0)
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
		ring(c, _r(run) * SHOCK_REACH * s * ease_out(u), colors, al * (1.0 - u), 5.0)
		shards(c, _r(run) * 0.8, colors, u, al * (1.0 - u * 0.5), SHARDS, 2.2 * s, 60.0 * s, 0.35)
		if after == 0:
			light(c, _r(run) * 3.0 * s, colors[0])


## A falling rock: a tapered burning tail behind, an inked faceted stone with a molten crack.
func _rock(head: Vector2, along: Vector2, r: float, tail: float, colors: Array, al: float, seed: int) -> void:
	var side := along.orthogonal()
	var back := head - along * tail
	v.draw_colored_polygon(PackedVector2Array([head + side * r, back, head - side * r]), Color(colors[0], 0.6 * al))
	v.draw_colored_polygon(PackedVector2Array([head + side * r * 0.45, head - along * tail * 0.55, head - side * r * 0.45]),
		Color(colors[1], 0.85 * al))
	var pts := PackedVector2Array()
	for k in 7:
		pts.append(head + Vector2.from_angle(TAU * k / 7.0 + seed) * r * (0.8 + 0.25 * noise(seed, k)))
	inked(pts, Color(style().stone_light.lerp(colors[0], 0.25), al), 3.0)
	v.draw_line(head - side * r * 0.4, head + along * r * 0.3, Color(colors[1], al), 3.0)
	v.draw_line(head + along * r * 0.3, head + side * r * 0.5, Color(colors[0], al), 2.0)


## The crater left on the floor: a dark bowl with a molten rim; Grand Meteor's has rim stones standing.
func _crater(run: Dictionary, c: Vector2, al: float) -> void:
	var r := _r(run) * (1.0 if not _grand(run) else 1.15)
	var colors: Array = run.colors
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v.draw_circle(Vector2.ZERO, r, Color(style().void_color, 0.7 * al))
	v.draw_circle(Vector2(0, r * 0.15), r * 0.7, Color(colors[0], 0.25 * al))
	v.draw_set_transform(Vector2.ZERO)
	floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 3.5)
	for k in 6:
		var d := Vector2.from_angle(TAU * k / 6.0 + 0.4)
		band_line(ground(c, d * r), ground(c, d * r * (1.35 + 0.2 * noise(k, 121))), Color(colors[1], 0.8 * al), 2.0, 2.0, 0.6)
	if _grand(run):
		for k in RIM_STONES:
			var d := Vector2.from_angle(TAU * k / RIM_STONES)
			var foot := ground(c, d * r * 1.05)
			var h := 14.0 + 12.0 * noise(k, 123)
			shadow(foot, h * 0.7, al)
			inked(PackedVector2Array([foot + Vector2(-h * 0.5, 0), foot + Vector2(-h * 0.2, -h), foot + Vector2(h * 0.4, -h * 0.8),
				foot + Vector2(h * 0.5, 0)]), Color(style().stone_light, al), 2.0)
