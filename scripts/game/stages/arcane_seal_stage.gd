extends ArcaneStage
## The arcane seals at range (The Forbidden Chapter, Sigil of Judgment, Apocrypha, Bullet Hell). Forbidden
## Chapter: a seal circle is inked on the floor and over it a closed book hangs in the air bound in chains
## (its shadow on the seal); the chains snap at the peak, the book flies open and flames erupt from the seal;
## the burnt seal stays. Sigil of Judgment: a sigil is drawn on the floor stroke by stroke while a great sword
## comes down point first out of the sky, its shadow tightening, and drives into the sigil with the hits; it
## stands there after. Apocrypha: two great wings made of glyphs rise behind the field and beat once, light
## pooling under them, glyph feathers falling. Bullet Hell: a spell card is declared over the caster's head,
## then rings of glyph bullets spiral out over the field at chest height, each over its shadow.
## Variant keys: kind (chains, sword, wings, card).

const LOOK := &"arcane_seal"
const AFTER_TICKS := 120
## The field's radius with no zone.
const FIELD := 80.0
## Chains: the book's height over the seal and size, chains, eruption flames and their height.
const BOOK_HEIGHT := 110.0
const BOOK_PAGE := 34.0
const CHAINS := 3
const LINK := 9.0
const FLAMES := 9
const FLAME_HEIGHT := 50.0
## Sword: its length, how high it starts, how deep it sinks, the sigil's strokes.
const SWORD := 150.0
const SWORD_FROM := 260.0
const SWORD_SINK := 24.0
const SIGIL_STROKES := 8
## Wings: span and height, rows of glyphs on a wing, the beat's ticks.
const WING_SPAN := 170.0
const WING_HEIGHT := 120.0
const WING_ROWS := 5
const BEAT_TICKS := 20
## Card: its size and lift over the head; bullet rings, bullets a ring, their size and height.
const CARD := 44.0
const CARD_LIFT := 26.0
const BULLET_RINGS := 4
const BULLETS := 12
const BULLET := 8.0
const BULLET_HEIGHT := 30.0


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"chains"))


func _r(run: Dictionary) -> float:
	return zone_radius(run, FIELD)


## Ticks since the active frames began (negative before).
func _since(run: Dictionary) -> int:
	return at_now(run) - (run.action as ActionData).startup


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	if _kind(run) == &"card":
		_card(feet - Vector2(0, head_top(f) + CARD_LIFT), run, al)


func draw_air(run: Dictionary, al: float) -> void:
	match _kind(run):
		&"chains":
			_chained_book(run, al)
		&"sword":
			_sword(run, al)
		&"wings":
			_wings(run, al)
		&"card":
			_bullets(run, al)


func _floor(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var r := _r(run)
	var colors: Array = run.colors
	var g := 1.0 if int(run.ended) >= 0 else ease_out(startup_share(run))
	var since := _since(run)
	# Shadows and light of what hangs over the field (drawn in draw_air): on the floor, under the fighters.
	match _kind(run):
		&"chains":
			shadow(c, BOOK_PAGE * 1.2 * g, al * (1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 40.0, 0.0, 1.0)))
		&"sword":
			shadow(c, 14.0 + 30.0 * (ease_in(startup_share(run)) if since < 0 else 1.0), al)
		&"wings":
			light_pool(c, _r(run) * 0.9, colors[0], al * (1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 50.0, 0.0, 1.0)))
	match _kind(run):
		&"chains":
			var burnt := _since(run) >= 0
			if burnt:
				v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				v.draw_circle(Vector2.ZERO, r, Color(style().void_color, 0.5 * al))
				v.draw_set_transform(Vector2.ZERO)
			v._draw_rune(c, r * g, colors, al, tick())
			for k in 8:
				floor_glyph(ground(c, Vector2.from_angle(TAU * k / 8.0) * r * 0.88 * g), 12.0, k + 40, colors[1], al)
		&"sword":
			floor_arc(c, r * 1.3, 0.0, TAU, Color(colors[0], al * g), 3.0)
			var shown := int(ceil(g * SIGIL_STROKES))
			for k in shown:
				var a0 := TAU * k / SIGIL_STROKES
				var a1 := a0 + TAU * 3.0 / SIGIL_STROKES
				band_line(ground(c, Vector2.from_angle(a0) * r * 1.2), ground(c, Vector2.from_angle(a1) * r * 1.2), Color(colors[0], al), 3.0)
		&"wings":
			wash(c, r, Color(colors[0], 0.2 * al))
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al * g), 3.0)
			for k in 10:
				floor_glyph(ground(c, Vector2.from_angle(TAU * noise(int(run.seed), k + 171)) * r * noise(k, 173)), 14.0, k + 60, colors[1], al * g)
		&"card":
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al * g), 3.0)
			floor_arc(c, r * 0.5, -tick() * 0.05, -tick() * 0.05 + PI * 1.5, Color(colors[1], al * g), 2.0)


# --- Forbidden Chapter ---

func _chained_book(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var colors: Array = run.colors
	var since := _since(run)
	var g := ease_out(startup_share(run)) if since < 0 else 1.0
	var sky := c - Vector2(0, BOOK_HEIGHT * g + sin(tick() * 0.1) * 4.0)
	var open := 0.0 if since < 0 else clampf(float(since) / 6.0, 0.0, 1.0)
	var fade := 1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 40.0, 0.0, 1.0)
	book(sky, BOOK_PAGE * g, open, colors, al * fade, 4)
	if since < 0:
		# Chains wrap the shut book, glowing as the startup ends.
		for k in CHAINS:
			var off := (k - 1) * BOOK_PAGE * 0.5
			var a0 := sky + Vector2(-BOOK_PAGE * 0.9, off - 18.0)
			var a1 := sky + Vector2(BOOK_PAGE * 0.9, off + 18.0)
			_chain(a0, a1, Color(style().stone_light.lerp(colors[0], g), al))
		return
	# The chains snap: links fly; flames erupt from the seal round the field.
	var u := clampf(float(since) / 18.0, 0.0, 1.0)
	if u < 1.0:
		for k in CHAINS * 4:
			var d := Vector2.from_angle(TAU * k / (CHAINS * 4) + 0.3)
			var p := sky + d * 90.0 * ease_out(u) + Vector2(0, 60.0 * u * u)
			v.draw_set_transform(p, k + u * 5.0, Vector2(1.0, 0.6))
			v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, Color(style().ink, al * (1.0 - u)), 5.0)
			v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, Color(colors[0], al * (1.0 - u)), 2.5)
			v.draw_set_transform(Vector2.ZERO)
	if int(run.ended) < 0 or since_end(run) < 30:
		var r := _r(run)
		for k in count(FLAMES):
			var foot := ground(c, Vector2.from_angle(TAU * k / FLAMES) * r * (0.35 + 0.55 * (k % 2)))
			var h := FLAME_HEIGHT * (1.0 - u * 0.5) * (0.7 + 0.5 * noise(k, 175))
			v._draw_flame(foot, h, colors, al * fade, k + tick() / 3)
	if since == 0:
		light(c, _r(run) * 2.5, colors[0])


func _chain(a: Vector2, b: Vector2, color: Color) -> void:
	var n := maxi(2, int(a.distance_to(b) / (LINK * 1.4)))
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		var ang := (b - a).angle()
		v.draw_set_transform(p, ang, Vector2(1.0, 0.55 if k % 2 == 0 else 0.25))
		v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, Color(style().ink, color.a), 5.0)
		v._arc(Vector2.ZERO, LINK, 0.0, TAU, 10, color, 2.5)
		v.draw_set_transform(Vector2.ZERO)


# --- Sigil of Judgment ---

func _sword(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var colors: Array = run.colors
	var since := _since(run)
	var fall := ease_in(startup_share(run)) if since < 0 else 1.0
	var tip := c - Vector2(0, SWORD_FROM * (1.0 - fall)) + Vector2(0, SWORD_SINK * (1.0 if since >= 0 else 0.0))
	var up := Vector2(0, -1)
	var hilt := tip + up * SWORD
	var w := 15.0
	var blade := PackedVector2Array([tip, tip + up * SWORD * 0.15 + Vector2(w, 0), hilt + Vector2(w * 0.8, 0),
		hilt + Vector2(-w * 0.8, 0), tip + up * SWORD * 0.15 + Vector2(-w, 0)])
	# The part sunk into the floor is hidden under the floor line: clip the blade at the floor.
	if since >= 0:
		for k in blade.size():
			blade[k] = Vector2(blade[k].x, minf(blade[k].y, c.y))
	inked(blade, Color(style().bone, al), 3.5)
	v.draw_line(tip.lerp(hilt, 0.1) if since < 0 else Vector2(tip.x, c.y), hilt, Color(colors[0], al), 3.0)
	band_line(hilt + Vector2(-w * 2.4, 0), hilt + Vector2(w * 2.4, 0), Color(colors[0], al), 9.0)
	band_line(hilt, hilt + up * 36.0, Color(style().ink.lerp(colors[0], 0.4), al), 8.0)
	facet(hilt + up * 40.0, 8.0, Color(colors[1], al))
	if since >= 0 and since < 16:
		var u := float(since) / 16.0
		ring(c, _r(run) * (1.0 + 1.5 * ease_out(u)), colors, al * (1.0 - u), 5.0)
		if since == 0:
			light(c, _r(run) * 3.0, colors[0])


# --- Apocrypha ---

func _wings(run: Dictionary, al: float) -> void:
	var c := zone_screen(run)
	var colors: Array = run.colors
	var since := _since(run)
	var g := ease_out(startup_share(run)) if since < 0 else 1.0
	var beat := 0.0
	if since >= 0 and since < BEAT_TICKS:
		beat = sin(PI * float(since) / BEAT_TICKS)
	var fade := 1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 50.0, 0.0, 1.0)
	var root := c - Vector2(0, 50.0)
	for side: float in [-1.0, 1.0]:
		for row in WING_ROWS:
			var u := float(row) / (WING_ROWS - 1)
			var ang := lerpf(-PI * 0.45, PI * 0.02, u) - beat * 0.35
			var span := WING_SPAN * g * (1.0 - 0.3 * u)
			var tip := root + Vector2(cos(ang) * side, sin(ang)) * span
			band_line(root, tip, Color(colors[0], 0.8 * al * fade), 4.0, 3.0, 0.6)
			var n := 5 - row / 2
			for k in n:
				var p := root.lerp(tip, (k + 1.0) / (n + 0.5))
				glyph(p, 13.0 * g, row * 7 + k + int(side), colors[1], al * fade)
	facet(root, 16.0 * g, Color(colors[1], al * fade))


# --- Bullet Hell ---

## The spell card over the head: an upright card with a star, rising and turning to face the camera.
func _card(c: Vector2, run: Dictionary, al: float) -> void:
	var g := ease_out(startup_share(run))
	var colors: Array = run.colors
	var w := CARD * 0.7 * g * absf(cos((1.0 - g) * PI * 0.5))
	var h := CARD * g
	if w < 1.0:
		return
	inked(PackedVector2Array([c + Vector2(-w * 0.5, -h), c + Vector2(w * 0.5, -h), c + Vector2(w * 0.5, 0), c + Vector2(-w * 0.5, 0)]),
		Color(style().bone, al), 3.0)
	v.draw_rect(Rect2(c + Vector2(-w * 0.4, -h * 0.92), Vector2(w * 0.8, h * 0.84)), Color(colors[0], al), false, 2.0)
	star(c - Vector2(0, h * 0.5), minf(w, h) * 0.3, 5, Color(colors[0], al), Color(colors[1], al), tick() * 0.04, 2.0)


func _bullets(run: Dictionary, al: float) -> void:
	var since := _since(run)
	if since < 0:
		return
	var c := zone_screen(run)
	var r := _r(run)
	var colors: Array = run.colors
	var fade := 1.0 if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 60.0, 0.0, 1.0)
	for ring_i in BULLET_RINGS:
		var u := fmod(float(since) / 40.0 + float(ring_i) / BULLET_RINGS, 1.0)
		var rr := r * 1.2 * u
		var turn := u * 2.0 * (1.0 if ring_i % 2 == 0 else -1.0) + ring_i
		for k in count(BULLETS):
			var d := Vector2.from_angle(turn + TAU * k / BULLETS)
			var foot := ground(c, d * rr)
			var p := foot - Vector2(0, BULLET_HEIGHT)
			var a := al * fade * (1.0 - u * u)
			shadow(foot, BULLET * 0.6, a)
			var dir := ground(Vector2.ZERO, d).normalized()
			inked(PackedVector2Array([p + dir * BULLET * 1.4, p + dir.orthogonal() * BULLET * 0.6, p - dir * BULLET * 0.8,
				p - dir.orthogonal() * BULLET * 0.6]), Color(colors[0] if k % 2 == 0 else colors[1], a), 2.0)
