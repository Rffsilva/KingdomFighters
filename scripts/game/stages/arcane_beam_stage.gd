extends ArcaneStage
## The arcane shots down the line (Hyper Beam, Prismatic Ray, Thousand Verses, Arcane Barrage). Hyper Beam:
## both hands charge an orb each, light spiralling into them, then a beam as wide as a house runs from the
## chest down the line to the shot's head, its track lit on the floor under it. Prismatic Ray: a prism stands
## on the floor ahead (a foot and a shadow), a thin ray enters it and fans out in bands of every element's
## colour that close back into one ray chasing the shot. Thousand Verses: a scroll unrolls upright ahead and a
## stream of glyphs runs off it down the line. Arcane Barrage: three rune circles stand stacked ahead, facing
## down the line; each part of the chain fires a bolt through one, the last circle the largest.
## Variant keys: kind (hyper, prism, verses, barrage).

const LOOK := &"arcane_beam"
const AFTER_TICKS := 50
## Where the shot leaves the caster: chest height; how far ahead the props stand.
const CHEST := 44.0
const PROP_AHEAD := 60.0
## The beam: its width when the shot has none, the most it reaches, ticks it fades once the shot is gone.
const BEAM_WIDTH := 40.0
const BEAM_REACH := 720.0
const BEAM_FADE := 14
## Hyper Beam: the orbs' size and their spacing either side of the chest, the charge spirals.
const ORB := 18.0
const ORB_SPACING := 26.0
const CHARGE_LINES := 6
## Chevrons racing down Hyper Beam's rails.
const CHEVRONS := 7
## The scorched track the shot leaves on the floor (fades through the after).
const TRACK_ALPHA := 0.4
## Prism: its height and the bands it fans into.
const PRISM := 48.0
const BANDS := [&"fire", &"holy", &"nature", &"ice", &"arcane"]
const FAN := 0.22
## Verses: the scroll's height, glyphs in the stream, their size.
const SCROLL := 70.0
const STREAM_GLYPHS := 14
const STREAM_SIZE := 16.0
## Barrage: the circles' radius and spacing along the line, the last one's growth.
const CIRCLE := 26.0
const CIRCLE_STEP := 30.0
const LAST_GROWTH := 1.4


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"hyper"))


func _dir(run: Dictionary) -> Vector2:
	return screen_dir(int(run.facing))


## The chest point of the caster (in the air over its feet).
func _chest(run: Dictionary) -> Vector2:
	return to_screen(run.pos) - Vector2(0, CHEST)


## The head of the shot (screen, at chest height) and how much of it is left (0 gone .. 1), or [null, 0].
func _head(run: Dictionary) -> Array:
	var best = null
	var left := 0.0
	for p in live(run):
		var data: ProjectileData = p.action.projectile
		if data == null or data.speed == 0:
			continue
		best = to_screen(p.pos) - Vector2(0, CHEST)
		left = float(p.ticks_left) / maxf(data.lifetime, 1.0)
	return [best, left]


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	# The shot's track on the floor: a lit band from the feet down the line.
	var head: Array = _head(run)
	if head[0] == null:
		return
	var tip: Vector2 = head[0] + Vector2(0, CHEST)
	var w := _width(run) * 0.5
	var side := _dir(run).orthogonal() * w * ArenaView.Y_SCALE
	v.draw_colored_polygon(PackedVector2Array([feet + side, tip + side, tip - side, feet - side]), Color(run.colors[0], 0.16 * al))


## The track left on the floor down the line: a scorched band that fades.
func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var dir := _dir(run)
	var reach := BEAM_REACH * (0.8 if _kind(run) == &"hyper" else 0.45)
	var w := _width(run) * 0.5
	var side := dir.orthogonal() * w * ArenaView.Y_SCALE
	var to := feet + Vector2(dir.x, dir.y) * reach
	v.draw_colored_polygon(PackedVector2Array([feet + side * 0.5, to + side, to - side, feet - side * 0.5]),
		Color(style().ink, TRACK_ALPHA * al))
	band_line(feet, to, Color(run.colors[0], 0.5 * al), 2.0, 1.0, 0.3)


func _width(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a != null and a.projectile != null:
		return float(a.projectile.radius) * 2.0
	return BEAM_WIDTH


func draw_air(run: Dictionary, al: float) -> void:
	match _kind(run):
		&"hyper":
			_hyper(run, al)
		&"prism":
			_prism(run, al)
		&"verses":
			_verses(run, al)
		&"barrage":
			_barrage(run, al)


## A beam band from `from` to `to`, `w` wide, in [glow, core] with an ink edge.
func _band(from: Vector2, to: Vector2, w: float, colors: Array, al: float) -> void:
	if from.distance_to(to) < 2.0 or al <= 0.01:
		return
	var side := (to - from).normalized().orthogonal() * w * 0.5
	inked(PackedVector2Array([from + side, to + side * 1.1, to - side * 1.1, from - side]), Color(colors[0], 0.85 * al), 4.0)
	v.draw_colored_polygon(PackedVector2Array([from + side * 0.45, to + side * 0.5, to - side * 0.5, from - side * 0.45]),
		Color(colors[1], al))
	facet(to, w * 0.6, Color(colors[1], al))


## How the beam fades once the shot is gone (1 while it flies).
func _fade(run: Dictionary, left: float) -> float:
	if left > 0.0:
		return 1.0
	return clampf(1.0 - float(since_end(run)) / BEAM_FADE, 0.0, 1.0)


func _hyper(run: Dictionary, al: float) -> void:
	var chest := _chest(run)
	var dir := _dir(run)
	var colors: Array = run.colors
	var a: ActionData = run.action
	var at := at_now(run)
	if at < a.startup:
		var u := startup_share(run)
		for side: float in [-1.0, 1.0]:
			var orb := chest + dir.orthogonal() * side * ORB_SPACING + dir * 10.0
			facet(orb, ORB * 2.0 * u, Color(colors[0], 0.25 * al))
			v.draw_circle(orb, ORB * u + 3.0, Color(style().ink, 0.8 * al))
			v.draw_circle(orb, ORB * u, Color(colors[0], al))
			facet(orb, ORB * 0.5 * u, Color(colors[1], al))
		for k in CHARGE_LINES:
			var ang := TAU * k / CHARGE_LINES + tick() * 0.2
			var from := chest + Vector2.from_angle(ang) * 90.0 * (1.0 - u)
			band_line(from, from.lerp(chest, 0.35), Color(colors[1], al * u), 2.0)
		return
	var head: Array = _head(run)
	var to: Vector2 = head[0] if head[0] != null else chest + dir * BEAM_REACH
	var f := _fade(run, head[1])
	# The shot itself already fills the width: the stage draws its edges as inked rails and chevrons racing
	# down it, so the picture stays ink and colour, never a white sheet.
	var from := chest + dir * 20.0
	var rail := dir.orthogonal() * _width(run) * 0.5 * (0.7 + 0.3 * f)
	for s: float in [-1.0, 1.0]:
		band_line(from + rail * s * 0.4, to + rail * s, Color(colors[0], al * f), 5.0, 4.0, 0.9)
	var span := to - from
	for k in count(CHEVRONS):
		var u := fmod(float(k) / CHEVRONS + tick() * 0.06, 1.0)
		var p := from + span * u
		var w := rail * (0.4 + 0.6 * u) * 0.6
		band_polyline(PackedVector2Array([p - dir * 18.0 + w, p, p - dir * 18.0 - w]), Color(colors[1], al * f), 3.0)
	for side: float in [-1.0, 1.0]:
		v.draw_circle(chest + dir.orthogonal() * side * ORB_SPACING + dir * 10.0, ORB * f, Color(colors[1], al * f))


func _prism(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var dir := _dir(run)
	var colors: Array = run.colors
	var a: ActionData = run.action
	var at := at_now(run)
	var foot := feet + dir * PROP_AHEAD
	var c := foot - Vector2(0, CHEST)
	var grow := ease_out(startup_share(run)) if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 30.0, 0.0, 1.0)
	if grow <= 0.02:
		return
	shadow(foot, PRISM * 0.6 * grow, al)
	var tri := PackedVector2Array([c + Vector2(0, -PRISM * grow), c + Vector2(PRISM * 0.55, PRISM * 0.45) * grow,
		c + Vector2(-PRISM * 0.55, PRISM * 0.45) * grow])
	inked(tri, Color(colors[1], 0.85 * al), 3.0)
	v.draw_line(tri[0], c + Vector2(0, PRISM * 0.45) * grow, Color(colors[0], al), 2.0)
	# The thin ray into the prism.
	band_line(_chest(run), c, Color(style().bone, al * grow), 3.0)
	var head: Array = _head(run)
	var to: Vector2 = head[0] if head[0] != null else c + dir * BEAM_REACH * 0.4 * startup_share(run)
	var fade := _fade(run, head[1]) if at >= a.startup else 1.0
	var span := to - c
	if span.length() < 4.0:
		return
	# The fan: bands of every element leaving the prism, spread wide at first and closing on the head.
	var close := clampf(float(at - a.startup) / 10.0, 0.0, 1.0)
	for b in BANDS.size():
		var off := (float(b) - (BANDS.size() - 1) * 0.5) * FAN * (1.0 - close)
		var end := c + span.rotated(off)
		var bc: Array = style().type_colors(BANDS[b])
		band_line(c, end, Color(bc[0], al * fade), 6.0 - 3.0 * close, 2.0, 0.6)
	if close > 0.0:
		_band(c, to, _width(run) * close, colors, al * fade)


func _verses(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var dir := _dir(run)
	var colors: Array = run.colors
	var a: ActionData = run.action
	var at := at_now(run)
	var foot := feet + dir * PROP_AHEAD
	var c := foot - Vector2(0, CHEST)
	var open := ease_out(startup_share(run)) if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 30.0, 0.0, 1.0)
	if open <= 0.02:
		return
	# The scroll: two upright rollers, the sheet between them as wide as it has unrolled.
	shadow(foot, SCROLL * 0.5, al)
	var w := SCROLL * 0.9 * open
	var sheet := PackedVector2Array([c + Vector2(-w * 0.5, -SCROLL * 0.5), c + Vector2(w * 0.5, -SCROLL * 0.5),
		c + Vector2(w * 0.5, SCROLL * 0.5), c + Vector2(-w * 0.5, SCROLL * 0.5)])
	inked(sheet, Color(style().bone, al), 2.5)
	for n in 5:
		var y := -SCROLL * 0.35 + SCROLL * 0.17 * n
		v.draw_line(c + Vector2(-w * 0.38, y), c + Vector2(w * (0.38 - 0.2 * noise(n, 131)), y), Color(colors[0], al), 2.0)
	for side: float in [-1.0, 1.0]:
		band_line(c + Vector2(side * w * 0.5, -SCROLL * 0.6), c + Vector2(side * w * 0.5, SCROLL * 0.6), Color(colors[0], al), 6.0)
	if at < a.startup:
		return
	# The stream of verses: glyphs running off the scroll down the line to the shot's head.
	var head: Array = _head(run)
	var to: Vector2 = head[0] if head[0] != null else c + dir * BEAM_REACH * 0.5
	var fade := _fade(run, head[1])
	var span := to - c
	v.draw_line(c, to, Color(colors[0], 0.35 * al * fade), _width(run))
	for k in count(STREAM_GLYPHS):
		var u := fmod(float(k) / STREAM_GLYPHS + tick() * 0.03, 1.0)
		var wob := sin(tick() * 0.3 + k) * _width(run) * 0.25
		glyph(c + span * u + span.normalized().orthogonal() * wob, STREAM_SIZE, k + tick() / 20, colors[1], al * fade)


func _barrage(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var dir := _dir(run)
	var colors: Array = run.colors
	var part := 0
	var id := String((run.action as ActionData).id)
	if id.ends_with("_second"):
		part = 1
	elif id.ends_with("_third"):
		part = 2
	var grow := ease_out(clampf(float(run_tick(run) + 1) / 10.0, 0.0, 1.0))
	var fade := 1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 24.0, 0.0, 1.0)
	for k in 3:
		var foot := feet + dir * (PROP_AHEAD * 0.6 + CIRCLE_STEP * k)
		var c := foot - Vector2(0, CHEST)
		var r := CIRCLE * (LAST_GROWTH if k == 2 else 1.0) * grow
		var lit := 1.0 if k <= part else 0.55
		light_pool(foot, r * 0.7, colors[0], al * fade * lit)
		# Each circle faces down the line: an upright ellipse, narrow across the line.
		v.draw_set_transform(c, 0.0, Vector2(0.45, 1.0))
		v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(style().ink, 0.7 * al * fade), 7.0)
		v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(colors[0], al * fade * lit), 4.0)
		v._arc(Vector2.ZERO, r * 0.65, tick() * 0.1 * (1 + k), tick() * 0.1 * (1 + k) + PI * 1.4, 16, Color(colors[1], al * fade * lit), 2.0)
		v.draw_set_transform(Vector2.ZERO)
	for p in live(run):
		var data: ProjectileData = p.action.projectile
		if data == null or data.speed == 0:
			continue
		var head := to_screen(p.pos) - Vector2(0, CHEST)
		var tail := head - dir * 70.0
		band_line(tail, head, Color(colors[0], al), 9.0, 3.0, 0.8)
		v.draw_line(tail.lerp(head, 0.4), head, Color(colors[1], al), 3.0)
		facet(head, 10.0, Color(colors[1], al))
		shadow(to_screen(p.pos), 10.0, al)
