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
## Prismatic Ray: the band of rainbow lines is this share of the hit's half width across.
const PRISM_HIT_SHARE := 1.0
const BEAM_REACH := 720.0
const BEAM_FADE := 14
## Hyper Beam: the orbs' size and their spacing either side of the chest, the charge spirals.
const ORB := 18.0
## The orb core's tint toward the beam colour; the narrowest a barrage circle's span gets (so it never goes edge-on).
const ORB_CORE_TINT := 0.75
const RING_MIN_SPAN := 0.55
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
## Prismatic Ray's beam: its least full width, the solid white core under the bands (share of it), the glow along it.
const PRISM_BEAM := 68.0
const PRISM_CORE := 0.7
const PRISM_GLOW := 0.35
## Verses: the scroll's height, glyphs in the stream, their size.
const SCROLL := 120.0
const STREAM_GLYPHS := 32
const STREAM_SIZE := 16.0
## Barrage: the circles' radius and spacing along the line, the last one's growth.
const CIRCLE := 48.0
const CIRCLE_STEP := 50.0
const LAST_GROWTH := 1.4
## A standing ring: its depth along the line (px), points; a verse tablet's size.
const RING_DEPTH := 4.0
const RING_POINTS := 28
const TABLET := 30.0
## Verses: how much of the stream's colour the tablets take (brighter than dark stone), the glow round each roller.
const VERSE_TABLET_TINT := 0.5
const VERSE_GLOW := 0.12
## The prism's width (share of its height) and the roller's width.
const PRISM_WIDE := 0.9
const ROLLER_W := 18.0
## A volley's missiles: how many fly side by side, their spread, width, head and tail length.
const VOLLEY := 3
const VOLLEY_SPREAD := 30.0
const MISSILE_W := 24.0
const MISSILE_HEAD := 14.0
const MISSILE_TAIL := 140.0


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
	floor_crack(PackedVector2Array([feet, to]), maxf(w * 0.5, 3.0), 3.0, Color(run.colors[0], 1.0), al * 0.7)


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


## A tube of light from `from` to `to`, `w` wide, lying in the air: a shaded underside, the body in the glow, a lit top and a
## core in the second colour, with its shadow on the floor under it (CHEST px down).
func _tube(from: Vector2, to: Vector2, w: float, base: Color, core: Color, al: float, shadowed := true) -> void:
	if from.distance_to(to) < 2.0 or al <= 0.01:
		return
	var n := (to - from).normalized().orthogonal()
	var h := w * 0.5
	if shadowed:
		var down := Vector2(0, CHEST)
		var sn := n * h * ArenaView.Y_SCALE
		v.draw_colored_polygon(PackedVector2Array([from + down + sn, to + down + sn, to + down - sn, from + down - sn]),
			Color(style().ink, TUBE_SHADOW * al))
	var under := Vector2(0, w * TUBE_UNDER)
	var top := Vector2(0, -w * TUBE_TOP)
	v.draw_colored_polygon(PackedVector2Array([from + n * h + under, to + n * h * 1.1 + under, to - n * h * 1.1 + under, from - n * h + under]),
		Color(shade_tone(base), al))
	inked(PackedVector2Array([from + n * h, to + n * h * 1.1, to - n * h * 1.1, from - n * h]), Color(base, 0.95 * al), 3.0)
	v.draw_colored_polygon(PackedVector2Array([from + n * h * 0.6 + top, to + n * h * 0.66 + top, to - n * h * 0.66 + top, from - n * h * 0.6 + top]),
		Color(lit_tone(base), 0.9 * al))
	v.draw_colored_polygon(PackedVector2Array([from + n * h * TUBE_CORE, to + n * h * TUBE_CORE, to - n * h * TUBE_CORE, from - n * h * TUBE_CORE]),
		Color(core, al))


func _band(from: Vector2, to: Vector2, w: float, colors: Array, al: float) -> void:
	_tube(from, to, w, Color(colors[0], 1.0), Color(colors[1], 1.0), al)
	solid_ball(to, w * 0.5, Color(colors[1], 1.0), al, false)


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
			facet(orb, ORB * 2.2 * u, Color(colors[0], 0.4 * al))
			drop_shadow(orb + Vector2(0, CHEST), CHEST, ORB * u, al)
			solid_ball(orb, ORB * u, Color(colors[0].darkened(0.12), 1.0), al)
			solid_ball(orb, ORB * 0.5 * u, Color(colors[1].lerp(colors[0], ORB_CORE_TINT), 1.0), al, false)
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
		_tube(from + rail * s * 0.4, to + rail * s, 9.0, Color(colors[0], 1.0), Color(colors[1], 1.0), al * f)
	var span := to - from
	for k in count(CHEVRONS):
		var u := fmod(float(k) / CHEVRONS + tick() * 0.06, 1.0)
		var p := from + span * u
		var w := rail * (0.4 + 0.6 * u) * 0.6
		band_polyline(PackedVector2Array([p - dir * 18.0 + w, p, p - dir * 18.0 - w]), Color(colors[1], al * f), 3.0)
	for side: float in [-1.0, 1.0]:
		solid_ball(chest + dir.orthogonal() * side * ORB_SPACING + dir * 10.0, ORB * f, Color(colors[1].lerp(colors[0], ORB_CORE_TINT), 1.0), al * f)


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
	drop_shadow(foot, CHEST, PRISM * 0.7 * grow, al)
	solid_blade(c + Vector2(0, -PRISM * grow), c + Vector2(0, PRISM * 0.5 * grow), PRISM * PRISM_WIDE * grow, Color(colors[1], 1.0), al)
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
		# The fan never opens wider than the hit.
		var lim := hit_half(run, 1000.0) / maxf(span.length(), 1.0)
		off = clampf(off, -lim, lim)
		var end := c + span.rotated(off)
		var bc: Array = style().type_colors(BANDS[b])
		_tube(c, end, 8.0 - 4.0 * close, Color(bc[0], 1.0), Color(bc[1], 1.0), al * fade, false)
	if close > 0.0:
		# One beam split in rainbow bands lying side by side, glowing, with a flare at the head.
		var side := span.normalized().orthogonal()
		var total := minf(maxf(_width(run), PRISM_BEAM), hit_half(run, 1000.0) * PRISM_HIT_SHARE) * close
		var bw := total / BANDS.size()
		v.draw_colored_polygon(PackedVector2Array([c + side * total * 1.2, to + side * total * 1.2, to - side * total * 1.2, c - side * total * 1.2]),
			Color(style().bone, PRISM_GLOW * al * fade * 0.5))
		_tube(c, to, total * PRISM_CORE, Color(style().bone, 1.0), Color(style().bone, 1.0), al * fade, false)
		for b in BANDS.size():
			var bc: Array = style().type_colors(BANDS[b])
			var o := side * (float(b) - (BANDS.size() - 1) * 0.5) * bw
			_tube(c + o, to + o, bw * 1.15, Color(bc[0], 1.0), Color(bc[1], 1.0), al * fade, b == 2)
		solid_ball(to, bw * 2.6, Color(style().bone, 1.0), al * fade * close)
		facet(to, bw * 5.0, Color(colors[0], 0.3 * al * fade * close))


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
	drop_shadow(foot, CHEST, SCROLL * 0.6, al)
	var w := SCROLL * 0.9 * open
	var local := PackedVector2Array([Vector2(-w * 0.5, -SCROLL * 0.5), Vector2(w * 0.5, -SCROLL * 0.5),
		Vector2(w * 0.5, SCROLL * 0.5), Vector2(-w * 0.5, SCROLL * 0.5)])
	var sheet := turned(c, dir, local)
	thick(sheet, Vector2(3.0, 0), style().bone, al, 2.5)
	var span := turn_span(dir)
	for n in 5:
		var y := -SCROLL * 0.35 + SCROLL * 0.17 * n
		v.draw_line(c + span * -w * 0.38 + Vector2(0, y), c + span * w * (0.38 - 0.2 * noise(n, 131)) + Vector2(0, y), Color(colors[0], al), 2.0)
	for side: float in [-1.0, 1.0]:
		facet(c + span * side * w * 0.5, SCROLL * 0.5, Color(colors[1], VERSE_GLOW * al))
		solid_post(c + span * side * w * 0.5 + Vector2(0, SCROLL * 0.6), SCROLL * 1.2, ROLLER_W, Color(colors[1].lerp(colors[0], 0.3), 1.0), al)
	if at < a.startup:
		return
	# The stream of verses: glyphs running off the scroll down the line to the shot's head.
	var head: Array = _head(run)
	var to: Vector2 = head[0] if head[0] != null else c + dir * BEAM_REACH * 0.5
	var fade := _fade(run, head[1])
	var run_span := to - c
	_tube(c, to, _width(run) * 1.2, Color(colors[0], 1.0), Color(colors[1], 1.0), 0.9 * al * fade)
	for k in count(STREAM_GLYPHS):
		var u := fmod(float(k) / STREAM_GLYPHS + tick() * 0.03, 1.0)
		var wob := sin(tick() * 0.3 + k) * _width(run) * 0.25
		var p := c + run_span * u + run_span.normalized().orthogonal() * wob
		solid_box(p + Vector2(0, TABLET * 0.7), TABLET, TABLET * 0.5, TABLET * 1.4, style().stone_light.lerp(colors[0], VERSE_TABLET_TINT), al * fade, tick() * 0.1 + k)
		glyph(p, TABLET * 0.8, k + tick() / 20, colors[1], al * fade)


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
		# Each circle stands facing down the line: a ring in the plane across it, with a back rim a little behind.
		var sp := turn_span(dir)
		# Never edge on: the circle keeps at least this much width on the screen.
		sp.x = (signf(sp.x) if sp.x != 0.0 else 1.0) * maxf(absf(sp.x), RING_MIN_SPAN)
		var back := PackedVector2Array()
		var front := PackedVector2Array()
		for q in RING_POINTS + 1:
			var t := TAU * q / RING_POINTS
			var off := sp * cos(t) * r + Vector2(0, sin(t) * r)
			back.append(c + off - dir * RING_DEPTH)
			front.append(c + off + dir * RING_DEPTH)
		v.draw_colored_polygon(front, Color(colors[0], 0.14 * al * fade * lit))
		v.draw_polyline(back, Color(style().ink, 0.7 * al * fade), 7.0)
		v.draw_polyline(back, Color(shade_tone(colors[0]), al * fade * lit), 4.0)
		v.draw_polyline(front, Color(style().ink, 0.7 * al * fade), 7.0)
		v.draw_polyline(front, Color(colors[0], al * fade * lit), 4.0)
		v.draw_polyline(front, Color(lit_tone(colors[0]), 0.7 * al * fade * lit), 1.5)
		cast(foot, r * 0.5, r * 1.2, al * fade * lit)
	for p in live(run):
		var data: ProjectileData = p.action.projectile
		if data == null or data.speed == 0:
			continue
		var head := to_screen(p.pos) - Vector2(0, CHEST)
		var side := dir.orthogonal()
		for q in VOLLEY:
			var off := side * (float(q) - (VOLLEY - 1) * 0.5) * VOLLEY_SPREAD + dir * (q % 2) * 24.0
			var h := head + off
			var tail := h - dir * MISSILE_TAIL
			_tube(tail, h, MISSILE_W, Color(colors[0], 1.0), Color(colors[1], 1.0), al, false)
			solid_ball(h, MISSILE_HEAD, Color(colors[1], 1.0), al)
			facet(h, MISSILE_HEAD * 2.2, Color(colors[0], 0.3 * al))
			drop_shadow(to_screen(p.pos) + off, CHEST, MISSILE_W, al)
