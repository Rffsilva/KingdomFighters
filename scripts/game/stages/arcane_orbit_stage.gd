extends ArcaneStage
## The arcane wheels (Seven Stars, Storm Halo, Wisp Choir, Tempest of Thorns, Living Library, Omniscience):
## a wheel is drawn on the floor round the caster through the startup (its rim and spokes squashed onto the
## floor, one spoke per orbiter); its motifs stand up out of the rim and, once loosed, ride the live orbiters
## a little over the floor with a shadow under each (the ones behind the caster drawn under it): stars joined
## into a constellation, storm balls with bolts between them under a crown of lightning, notes on a stave
## ring, thorned vines rising from the floor, pages over an open book, or wisps under a great eye that rains
## words. The wheel fades in the after; the motifs follow the orbiters while the after lasts.
## Variant keys: motif (star, storm, note, thorn, page, eye), count (spokes before the orbiters exist), rings.

const LOOK := &"arcane_orbit"
const AFTER_TICKS := 150
## The wheel: its radius when the data has none, how far past the orbit the rim lies, spokes' width.
const WHEEL_RADIUS := 100.0
const RIM_SHARE := 1.15
const SPOKE_WIDTH := 3.0
## A motif's half size by rung and how high it rides over the floor.
const MOTIF_SIZE := {3: 16.0, 4: 24.0, 5: 32.0}
const MOTIF_LIFT := 34.0
## A vine's thorns, the stave's lines, how far apart they are.
const THORNS := 4
const STAVE_LINES := 5
const STAVE_GAP := 7.0
## The storm crown over the head: its radius, its spikes, its height over the head.
const CROWN_RADIUS := 34.0
const CROWN_SPIKES := 8
const CROWN_LIFT := 26.0
## The great eye: its height over the caster, its width; the words it rains: how many, their fall.
const EYE_HEIGHT := 190.0
const EYE_WIDTH := 70.0
const WORDS := 10
const WORD_FALL := 14
const WORD_HEIGHT := 200.0
const WORD_SIZE := 18.0
## The library's book under the caster: a page's width.
const BOOK_WIDTH := 34.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP


func _orbit_radius(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a != null and a.projectile != null and a.projectile.orbit_radius > 0 and a.projectile.motion == ProjectileData.Motion.ORBIT:
		return float(a.projectile.orbit_radius)
	return WHEEL_RADIUS


func _count(run: Dictionary) -> int:
	var a: ActionData = run.action
	if a != null and a.projectile != null and a.projectile.orbit_count > 1:
		return a.projectile.orbit_count
	return int(vk(run, "count", 6))


func _size(run: Dictionary) -> float:
	return float(MOTIF_SIZE.get(int(run.rung), 18.0))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_wheel(run, feet, al)
	_motifs(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_motifs(run, feet, al, false)


## The great eye's light pool on the floor under it, through the after (the eye is in draw_air).
func draw_after_floor(run: Dictionary, al: float) -> void:
	if StringName(vk(run, "motif", &"star")) == &"eye":
		light_pool(to_screen(run.origin), EYE_WIDTH * 1.6, run.colors[0], al * clampf(1.0 - float(since_end(run)) / 60.0, 0.0, 1.0))


func draw_air(run: Dictionary, al: float) -> void:
	var motif: StringName = vk(run, "motif", &"star")
	var feet := to_screen(run.pos)
	if _loosed(run):
		# Once loosed the motifs ride the live orbiters, over everything (the orbs are in the air too).
		_motifs(run, feet, al, true, true)
		_motifs(run, feet, al, false, true)
	match motif:
		&"star":
			_constellation(run, al)
		&"storm":
			_crown(run, al)
		&"eye":
			_eye(run, al)
	_words(run, al)


# --- The wheel on the floor ---

func _wheel(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var motif: StringName = vk(run, "motif", &"star")
	var r := _orbit_radius(run) * RIM_SHARE
	var grow := ease_out(startup_share(run))
	var n := _count(run)
	var turn := tick() * 0.02
	wash(feet, r, Color(colors[0], 0.14 * al))
	if motif == &"eye":
		light_pool(to_screen(run.origin), EYE_WIDTH * 1.6, colors[0], al * grow)
	floor_arc(feet, r * grow, 0.0, TAU, Color(colors[0], al), 4.0)
	match motif:
		&"note":
			for l in STAVE_LINES:
				floor_arc(feet, r * grow - STAVE_GAP * (l + 1), 0.0, TAU, Color(colors[1], 0.7 * al), 1.5, 2.0)
		&"storm":
			if int(vk(run, "rings", 1)) > 1:
				floor_arc(feet, r * grow * 0.6, 0.0, TAU, Color(colors[0], al), 3.0)
		&"page":
			# The library's book lies open under the caster.
			for side: float in [-1.0, 1.0]:
				var pg := floor_poly(feet + Vector2(0, 6), PackedVector2Array([Vector2(0, -BOOK_WIDTH * 0.7),
					Vector2(side * BOOK_WIDTH * 1.2, -BOOK_WIDTH * 0.8), Vector2(side * BOOK_WIDTH * 1.2, BOOK_WIDTH * 0.7),
					Vector2(0, BOOK_WIDTH * 0.8)]))
				inked(pg, Color(style().bone, al), 2.5)
	for k in n:
		var d := Vector2.from_angle(turn + TAU * k / n)
		var tip := ground(feet, d * r * grow)
		if motif == &"thorn":
			continue
		band_line(ground(feet, d * r * 0.25), tip, Color(colors[1], 0.8 * al), SPOKE_WIDTH, 2.0, 0.5)
		floor_glyph(ground(feet, d * r * 0.62 * grow), 12.0, int(run.seed) + k, Color(colors[0], al), al)


# --- The motifs ---

## The points the motifs stand on (floor, screen): the live orbiters, else the spokes' ends growing out.
func _spots(run: Dictionary, feet: Vector2) -> Array:
	var out := []
	for p in live(run):
		if p.action.projectile != null and p.action.projectile.motion == ProjectileData.Motion.ORBIT:
			out.append(to_screen(p.pos))
	if out.size() > 0 or int(run.ended) >= 0:
		return out
	var r := _orbit_radius(run) * ease_out(startup_share(run))
	var n := _count(run)
	for k in n:
		out.append(ground(feet, Vector2.from_angle(tick() * 0.02 + TAU * k / n) * r))
	return out


## Whether the orbiters are out (the motifs then ride them in draw_air).
func _loosed(run: Dictionary) -> bool:
	return int(run.ended) >= 0 or int(run.at) >= (run.action as ActionData).startup or String((run.action as ActionData).id).ends_with("_word") or String((run.action as ActionData).id).ends_with("_owl")


func _motifs(run: Dictionary, feet: Vector2, al: float, back: bool, after := false) -> void:
	if not after and _loosed(run):
		return
	var colors: Array = run.colors
	var motif: StringName = vk(run, "motif", &"star")
	var size := _size(run)
	var spots := _spots(run, feet)
	var rise := 1.0 if after else ease_out(startup_share(run))
	var lift := MOTIF_LIFT * rise
	for k in spots.size():
		var foot: Vector2 = spots[k]
		if not after and behind(foot, feet) != back:
			continue
		if after and behind(foot, feet) != back:
			continue
		var at := foot - Vector2(0, lift)
		var spin := tick() * 0.08 + k
		if motif != &"thorn":
			shadow(foot, size * 0.8, al)
		match motif:
			&"star":
				star(at, size * 1.2, 5, Color(colors[0], al), Color(colors[1], al), spin * 0.5)
			&"storm":
				facet(at, size * 1.4, Color(colors[0], 0.3 * al))
				v.draw_circle(at, size * 0.7 + 2.5, Color(style().ink, 0.8 * al))
				v.draw_circle(at, size * 0.7, Color(colors[0], al))
				facet(at, size * 0.35, Color(colors[1], al))
				if spots.size() > 1:
					var nxt: Vector2 = spots[(k + 1) % spots.size()] - Vector2(0, lift)
					if (tick() + k) % 4 < 2:
						bolt(at, nxt, Color(colors[1], 0.85 * al), 2.0, tick() + k)
			&"note":
				_note(at, size, colors, al, k)
			&"thorn":
				_vine(foot, at - Vector2(0, size), size, colors, al, k)
			&"page":
				page(at, size * 1.3, sin(spin) * 0.5, colors, al)
			&"eye":
				facet(at, size * 1.2, Color(colors[0], 0.3 * al))
				facet(at, size * 0.55, Color(colors[1], al))


## A note: an inked oval head, a stem and a flag.
func _note(at: Vector2, size: float, colors: Array, al: float, k: int) -> void:
	var bob := sin(tick() * 0.15 + k) * 4.0
	var head := at + Vector2(0, bob)
	v.draw_set_transform(head, -0.4, Vector2(1.0, 0.7))
	v.draw_circle(Vector2.ZERO, size * 0.6 + 2.5, Color(style().ink, 0.85 * al))
	v.draw_circle(Vector2.ZERO, size * 0.6, Color(colors[0], al))
	v.draw_set_transform(Vector2.ZERO)
	var stem_foot := head + Vector2(size * 0.5, 0)
	var stem_top := stem_foot - Vector2(0, size * 2.0)
	band_line(stem_foot, stem_top, Color(colors[1], al), 3.0)
	band_polyline(PackedVector2Array([stem_top, stem_top + Vector2(size * 0.7, size * 0.5), stem_top + Vector2(size * 0.5, size * 1.0)]),
		Color(colors[1], al), 3.0)


## A thorned vine from the floor at `foot` up to `tip`, curling, with thorns.
func _vine(foot: Vector2, tip: Vector2, size: float, colors: Array, al: float, k: int) -> void:
	shadow(foot, size * 0.6, al)
	var pts := PackedVector2Array()
	var sway := sin(tick() * 0.12 + k) * size
	for n in 7:
		var u := float(n) / 6.0
		pts.append(foot.lerp(tip, u) + Vector2(sway * sin(PI * u) * (1.0 if k % 2 == 0 else -1.0), 0))
	band_polyline(pts, Color(style().ink.lerp(colors[0], 0.6), al), 6.0)
	band_polyline(pts, Color(colors[0], al), 3.0, 0.0, 0.0)
	for t in THORNS:
		var i := 1 + t
		var p := pts[i]
		var side := 1.0 if t % 2 == 0 else -1.0
		inked(PackedVector2Array([p + Vector2(0, -4), p + Vector2(side * size * 0.6, -size * 0.3), p + Vector2(0, 4)]),
			Color(colors[1], al), 1.5)
	inked(PackedVector2Array([tip + Vector2(-5, 2), tip + Vector2(0, -size * 0.8), tip + Vector2(5, 2)]), Color(colors[0], al), 2.0)


# --- Air pieces ---

## Seven Stars: lines between neighbouring stars, a constellation turning with them.
func _constellation(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var spots := _spots(run, feet)
	var lift := MOTIF_LIFT * (1.0 if int(run.ended) >= 0 else ease_out(startup_share(run)))
	for k in spots.size():
		var a: Vector2 = spots[k] - Vector2(0, lift)
		var b: Vector2 = spots[(k + 2) % spots.size()] - Vector2(0, lift)
		v.draw_line(a, b, Color(style().ink, 0.45 * al), 4.0)
		v.draw_line(a, b, Color(run.colors[1], 0.6 * al), 1.5)


## Storm Halo: a crown of lightning over the caster's head while it runs.
func _crown(run: Dictionary, al: float) -> void:
	if int(run.ended) >= 0:
		return
	var f := v.sim.fighters[int(run.caster)]
	var top := to_screen(run.pos) - Vector2(0, head_top(f) + CROWN_LIFT)
	var grow := ease_out(startup_share(run))
	var pts := PackedVector2Array()
	for k in CROWN_SPIKES * 2 + 1:
		var ang := PI * float(k) / (CROWN_SPIKES * 2)
		var r := CROWN_RADIUS * grow
		var x := -cos(ang) * r
		var y := sin(ang) * r * 0.35 - (14.0 * grow if k % 2 == 0 else 0.0)
		pts.append(top + Vector2(x, y))
	band_polyline(pts, Color(run.colors[0], al), 4.0)
	band_polyline(pts, Color(run.colors[1], al), 1.5, 0.0, 0.0)


## Omniscience: a great eye opens over the caster, a light pool under it.
func _eye(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.origin)
	var open := ease_out(startup_share(run)) if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 60.0, 0.0, 1.0)
	if open <= 0.02:
		return
	var c := feet - Vector2(0, EYE_HEIGHT)
	var colors: Array = run.colors
	var lid := PackedVector2Array()
	for k in 25:
		var u := float(k) / 24.0
		var x := lerpf(-EYE_WIDTH, EYE_WIDTH, u)
		lid.append(c + Vector2(x, -sin(PI * u) * EYE_WIDTH * 0.45 * open))
	for k in range(23, 0, -1):
		var u := float(k) / 24.0
		var x := lerpf(-EYE_WIDTH, EYE_WIDTH, u)
		lid.append(c + Vector2(x, sin(PI * u) * EYE_WIDTH * 0.45 * open))
	facet(c, EYE_WIDTH * 1.2, Color(colors[0], 0.18 * al))
	inked(lid, Color(style().bone, al), 4.0)
	v.draw_circle(c, EYE_WIDTH * 0.3 * open + 3.0, Color(style().ink, al))
	v.draw_circle(c, EYE_WIDTH * 0.3 * open, Color(colors[0], al))
	v.draw_circle(c, EYE_WIDTH * 0.12 * open, Color(style().ink, al))
	for k in 8:
		var d := Vector2.from_angle(-PI * 0.5 + (k - 3.5) * 0.28)
		band_line(c + d * EYE_WIDTH * 0.75, c + d * EYE_WIDTH * (0.95 + 0.1 * open), Color(colors[1], al * open), 2.0)


## Omniscience's word: glyphs fall from the sky onto the field, each onto its own shadow.
func _words(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	if a == null or not String(a.id).ends_with("_word"):
		return
	var c := zone_screen(run)
	var r := zone_radius(run, 160.0)
	var at := at_now(run)
	for k in count(WORDS):
		var land := a.startup + k * 2
		var since := at - (land - WORD_FALL)
		var d := Vector2.from_angle(TAU * noise(int(run.seed), k)) * r * (0.2 + 0.75 * noise(k, 61))
		var foot := ground(c, d)
		if since < 0:
			continue
		var u := clampf(float(since) / WORD_FALL, 0.0, 1.0)
		if u < 1.0:
			shadow(foot, WORD_SIZE * 0.8 * u, al)
			glyph(foot - Vector2(0, WORD_HEIGHT * (1.0 - u * u)), WORD_SIZE * 1.3, k, run.colors[0], al)
		else:
			floor_glyph(foot, WORD_SIZE * 1.5, k, run.colors[0], al * clampf(1.0 - float(since - WORD_FALL) / 50.0, 0.0, 1.0))
