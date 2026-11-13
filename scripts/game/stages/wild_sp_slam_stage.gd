extends "res://scripts/game/stages/wild_parts.gd"
## The overhead slams (Crown Breaker, Mountain Slam, Standard Stomp, Toll): a heavy thing is raised overhead through
## the startup with its shadow growing on the floor, then comes down on the strike spot ahead of the caster and the
## area bursts: a blade driven into a crown that cracks, two fists and slabs heaved up round the ring, a flag
## planted that stays, a bell tolling in rings of sound. The pieces stand on the ring (those behind the caster under
## it) and sink within a second; the ring never grows past the true reach.

const LOOK := &"wild_sp_slam"
const AFTER_TICKS := 40
const MIN_REACH := 90.0
## The raised height (px), the thing's size and how far ahead it lands (px).
const RAISE := 110.0
const SIZE := 34.0
const AHEAD := 36.0
## Pieces standing in the ring, their height and width, ticks to rise and hold.
const PIECES := 8
const PIECE_H := 40.0
const PIECE_W := 20.0
const RISE_TICKS := 5
const HOLD_TICKS := 22


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), MIN_REACH)


func _kind(run: Dictionary) -> StringName:
	return {&"crown": &"blade", &"fists": &"fist", &"standard": &"flag", &"toll": &"bell"}.get(mode(run), &"rock")


func _land(run: Dictionary, feet: Vector2) -> Vector2:
	return feet + screen_dir(int(run.facing)) * AHEAD


func _drop(run: Dictionary) -> float:
	var s := since_strike(run)
	return 1.0 if s >= 0 else ease_in(clampf((float(tl(run)) / maxf((run.action as ActionData).startup, 1.0) - 0.6) / 0.4, 0.0, 1.0))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var s := since_strike(run)
	var land := _land(run, feet)
	if s < 0:
		var w := wind_up(run)
		shadow(land, SIZE * (0.4 + 0.6 * w), al * 0.7)
		floor_ring(feet, reach * (1.3 - 0.3 * w), Color(colors[0], 0.95 * al * w), 3.0)
		return
	var u := clampf(float(s) / 14.0, 0.0, 1.0)
	var fade := 1.0 - clampf(float(s - 14) / 24.0, 0.0, 1.0)
	floor_ring(feet, reach * ease_out(u), Color(colors[0], al * fade), 5.0 * (1.0 - u) + 1.0)
	wash(feet, reach, Color(colors[0], 0.3 * al * fade))
	cracks(feet, reach * 0.8, 7 if mode(run) == &"crown" else 5, int(run.seed), colors[1], al * fade, ease_out(minf(u * 2.5, 1.0)))
	if mode(run) == &"toll":
		for k in 3:
			var uu := clampf(float(s - k * 4) / 14.0, 0.0, 1.0)
			if uu > 0.0:
				floor_ring(feet, reach * ease_out(uu), Color(colors[1], 0.95 * al * (1.0 - uu)), 2.5)
	if mode(run) == &"crown":
		var cr := PackedVector2Array()
		for k in 9:
			var ang := TAU * k / 9.0
			cr.append(Vector2(cos(ang), sin(ang)) * (24.0 if k % 2 == 0 else 15.0))
		floor_plate(land, 26.0, 26.0 * ArenaView.Y_SCALE, 3.0, style().grace, al * fade)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_pieces(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	_pieces(run, feet, al, false)
	var s := since_strike(run)
	var land := _land(run, feet)
	var colors: Array = run.colors
	var kind := _kind(run)
	if s > HOLD_TICKS + 10:
		return
	var m := mode(run)
	if s < 0 or s < 4:
		var drop := _drop(run)
		var lift := RAISE * (1.0 - drop) if s < 0 else 0.0
		var w := wind_up(run)
		if m == &"fists":
			for sd in [-1.0, 1.0]:
				_hover(land, &"fist", land + Vector2(sd * 14.0, -lift - 24.0), SIZE * 0.9, colors, al, Vector2(0, 1))
		elif m == &"crown":
			_hover(land, &"blade", land + Vector2(0, -lift - 28.0), SIZE * 1.4, colors, al, Vector2(0, 1), PI * 0.5)
		elif m == &"toll":
			_hover(land, &"bell", land + Vector2(0, -lift - 36.0 - 40.0 * (1.0 - w)), SIZE * 1.1, colors, al)
		else:
			_hover(land, kind, land + Vector2(0, -lift - 40.0), SIZE * 1.3, colors, al)
	elif m == &"standard" and s < HOLD_TICKS + 10:
		_hover(land, &"flag", land + Vector2(0, -44.0), SIZE * 1.3, colors, al * (1.0 - clampf(float(s - HOLD_TICKS) / 10.0, 0.0, 1.0)))
	elif m == &"crown" and s < HOLD_TICKS:
		_hover(land, &"blade", land + Vector2(0, -34.0), SIZE * 1.3, colors, al * (1.0 - clampf(float(s - 10) / 12.0, 0.0, 1.0)), Vector2(0, 1), PI * 0.5)
	elif m == &"toll" and s < HOLD_TICKS:
		_hover(land, &"bell", land + Vector2(sin(s * 1.2) * 3.0, -76.0), SIZE * 1.1, colors, al * (1.0 - clampf(float(s - 10) / 12.0, 0.0, 1.0)))


## A thing hanging over the floor spot `land`: its drop shadow on the floor, then the emblem.
func _hover(land: Vector2, kind: StringName, c: Vector2, size: float, colors: Array, al: float, dir := Vector2.RIGHT,
		turn := 0.0) -> void:
	drop_shadow(Vector2(c.x, land.y), maxf(land.y - c.y, 1.0), size * 0.7, al * 0.9)
	emblem(kind, c, size, colors, al, dir, turn, false)


func _pieces(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var s := since_strike(run)
	if s < 0 or s > HOLD_TICKS + 8 or mode(run) == &"toll":
		return
	var colors: Array = run.colors
	var reach := _reach(run)
	var up := ease_out(clampf(float(s + 1) / RISE_TICKS, 0.0, 1.0)) * (1.0 - clampf(float(s - HOLD_TICKS) / 8.0, 0.0, 1.0))
	if up <= 0.02:
		return
	for k in count(PIECES):
		var ang := TAU * (k + 0.3 * noise(k, int(run.seed))) / PIECES
		var foot := ground(feet, Vector2.from_angle(ang) * reach * 0.78)
		if in_front(foot, feet) != front:
			continue
		contact_shadow(foot, PIECE_W * 0.6, al)
		var h := PIECE_H * up * (0.75 + 0.5 * noise(k, 13))
		match mode(run):
			&"fists", &"standard":
				slab(foot, PIECE_W * 1.2, h, cos(ang) * 0.4, style().stone_light, al)
			_:
				spike(foot, h, PIECE_W, style().stone, al, cos(ang) * 8.0)
				solid_ball(foot - Vector2(0, h * 0.55), 3.5, colors[1], 0.8 * al * up, false)
