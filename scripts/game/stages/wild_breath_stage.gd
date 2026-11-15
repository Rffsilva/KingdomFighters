extends "res://scripts/game/stages/wild_parts.gd"
## The trophy breaths (Fire Breath, Frost Breath): a dragon's breath in a player's hands. Through the startup a
## wyrm's head rears up over the caster's shoulder, its chest glowing; on the strike its jaws open and a cone of
## breath rolls out along the floor to the reach (flame tongues for fire, ice shards and flakes for frost), the
## cone's floor scorched or frosted; the head stands at mouth height with its shadow, behind the caster when it
## faces away; a decal of scorch or rime stays.

const LOOK := &"wild_breath"
const AFTER_TICKS := 110
## The wyrm's head: its size (px a unit), its height over the feet, how far ahead of the caster it sits.
const HEAD := 34.0
const HEAD_HEIGHT := 64.0
const HEAD_AHEAD := 22.0
## The cone: its half angle (radians), the lobes (flames or shards) along it, rows across.
const HALF_ANGLE := 0.42
const LOBES := 7
const ROWS := 3
const LOBE := 26.0
## The least reach (px) and the share of the hit's far end a body's radius takes off.
const MIN_REACH := 120.0
const BODY_R := 20.0


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	# The breath rolls out to where the cone really hits (the far end less a body's radius).
	return maxf(hit_far(run, float(run.reach)) - BODY_R, MIN_REACH)


func _since(run: Dictionary) -> int:
	var a: ActionData = run.action
	return since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)


## The floor direction the breath goes (unit, floor coordinates).
func _dir(run: Dictionary) -> Vector2:
	return (Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE).normalized()


## 0 to 1: how far the breath has rolled out.
func _roll(run: Dictionary) -> float:
	var a: ActionData = run.action
	return ease_out(clampf(float(_since(run) + 1) / maxf(a.active * 0.5, 1.0), 0.0, 1.0))


## 1 while breathing, fading after the active frames.
func _fade(run: Dictionary) -> float:
	var a: ActionData = run.action
	return 1.0 - clampf(float(_since(run) - a.active) / 10.0, 0.0, 1.0)


func _head_spot(run: Dictionary, feet: Vector2) -> Vector2:
	return ground(feet, _dir(run) * HEAD_AHEAD * grand(run))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var since := _since(run)
	var d := _dir(run)
	var reach := _reach(run)
	if since < 0:
		var u := ease_out(startup_share(run))
		# The cone's floor marked ahead while the chest fills.
		_cone_floor(feet, d, reach * u, Color(colors[0], 0.25 * al * u), al * u, colors)
	else:
		var r := reach * _roll(run)
		var fade := _fade(run)
		if fade > 0.0:
			wash(ground(feet, d * r * 0.5), r * 0.6, Color(colors[0], 0.18 * al * fade))
			_cone_floor(feet, d, r, Color(colors[0].darkened(0.4), 0.45 * al * fade), al * fade, colors)
		if since == 0:
			light(ground(feet, d * reach * 0.5), reach, colors[0])
	if d.y < 0.0:
		_head(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if _dir(run).y >= 0.0:
		_head(run, feet, al)
	if _since(run) >= 0 and int(run.ended) < 0:
		_breath(run, feet, al)


## The cone on the floor: a squashed wedge from the feet to `r`, inked edges.
func _cone_floor(feet: Vector2, d: Vector2, r: float, fill: Color, al: float, colors: Array) -> void:
	if r < 4.0:
		return
	var pts := PackedVector2Array([ground(feet, d * 10.0)])
	for k in 9:
		var ang := -HALF_ANGLE + 2.0 * HALF_ANGLE * k / 8.0
		pts.append(ground(feet, d.rotated(ang) * r))
	v.draw_colored_polygon(pts, fill)
	for side: float in [-1.0, 1.0]:
		band_line(ground(feet, d * 10.0), ground(feet, d.rotated(side * HALF_ANGLE) * r), Color(colors[0], 0.7 * al), 2.0, 2.0, 0.5)


## The wyrm's head over the caster's shoulder: rears through the startup, jaws open on the breath.
func _head(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var since := _since(run)
	var g := grand(run)
	var rise := ease_out(startup_share(run)) if since < 0 else 1.0
	var fade := al * _fade(run) * rise
	if fade <= 0.01:
		return
	var s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var spot := _head_spot(run, feet)
	shadow(spot, HEAD * g * 0.8, fade)
	var c := spot - Vector2(0, (HEAD_HEIGHT + 10.0 * (1.0 - rise)) * g)
	# The neck: a scaled band from behind the shoulder up to the head.
	var neck := PackedVector2Array([chest(feet) - Vector2(s * 10.0, -6.0), chest(feet) - Vector2(s * 4.0, 16.0 * g), c - Vector2(s * HEAD * g * 0.4, -6.0)])
	chain_blades(neck, 12.0 * g, colors[0].darkened(0.35), fade)
	var open := 0.0 if since < 0 else clampf(0.4 + 0.6 * _roll(run), 0.0, 1.0)
	var fill: Color = colors[0].darkened(0.25) if mode(run) == &"fire" else style().stone_light.lerp(colors[0], 0.4)
	beast_head(&"dragon", c, HEAD * g, s, open, fill, colors[1], fade)
	if mode(run) == &"frost":
		# Horns swept forward, frost-white.
		for k in 2:
			var root := c + Vector2(-s * HEAD * g * (0.1 + 0.2 * k), -HEAD * g * 0.3)
			spike(root, HEAD * g * 0.7, 7.0 * g, style().bone, fade, s * 10.0)
	if since < 0:
		# The chest glows as the breath gathers.
		solid_ball(chest(feet), 6.0 + 10.0 * rise * g, colors[1], 0.8 * fade, false)


## The breath rolling out of the jaws: flame tongues or ice shards in the cone, each standing on its floor spot.
func _breath(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var d := _dir(run)
	var r := _reach(run) * _roll(run)
	var fade := al * _fade(run)
	if fade <= 0.01:
		return
	var s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var mouth := _head_spot(run, feet) - Vector2(0, HEAD_HEIGHT * g) + Vector2(s * HEAD * g * 0.8, HEAD * g * 0.2)
	var frost := mode(run) == &"frost"
	var spots := []
	for k in count(LOBES):
		for row in ROWS:
			var u := (float(k) + 1.0 - 0.5 * noise(k, row)) / LOBES
			var ang := HALF_ANGLE * (float(row) - (ROWS - 1) * 0.5) / ((ROWS - 1) * 0.5) * u * 0.9
			var foot := ground(feet, d.rotated(ang) * r * u + d * 12.0)
			spots.append([foot, u, k + row * LOBES])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	# The stream from the jaws, falling to the floor as it goes.
	var stream := PackedVector2Array()
	for n in 6:
		var u := float(n) / 5.0
		var foot := ground(feet, d * r * u + d * 12.0)
		stream.append(mouth.lerp(foot - Vector2(0, 14.0 * g), ease_out(u)))
	chain_blades(stream, 16.0 * g, Color(colors[0], 0.85), fade)
	for k in stream.size() - 1:
		solid_blade(stream[k], stream[k + 1], 7.0 * g, colors[1], fade)
	for e: Array in spots:
		var foot: Vector2 = e[0]
		var u: float = e[1]
		var k: int = e[2]
		var size := LOBE * g * (0.5 + 0.8 * u)
		if frost:
			shadow(foot, size * 0.35, fade)
			crystal(foot, size * 1.1, size * 0.4, colors, fade, (foot.x - feet.x) * 0.05)
			if k % 3 == 0:
				var flake := foot - Vector2(0, size * 1.6 + 8.0 * sin(tick() * 0.2 + k))
				solid_ball(flake, 4.5 * g, style().bone, fade, false)
				drop_shadow(foot, size * 1.6, 6.0 * g, fade * 0.7)
		else:
			flame(foot, size * 1.3, colors, fade, int(run.seed) + k + tick() / 3)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := to_screen(run.origin)
	var d := _dir(run)
	var reach := _reach(run)
	var tone: Color = (colors[0] as Color).darkened(0.6) if mode(run) == &"fire" else style().bone.lerp(colors[0], 0.3)
	_cone_floor(feet, d, reach * 0.9, Color(tone, 0.35 * al), 0.5 * al, [tone, tone])
	if mode(run) == &"frost":
		for k in 5:
			var at := ground(feet, d.rotated(HALF_ANGLE * (noise(k, int(run.seed)) - 0.5)) * reach * (0.3 + 0.6 * noise(k, 7)))
			crystal(at, 12.0 * grand(run), 7.0 * grand(run), colors, al * 0.6)
