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
const WHEEL_HIT_PAD := -20.0
const RIM_SHARE := 1.15
const SEEK_WHEEL := 0.8
const SPOKE_WIDTH := 3.0
## A motif's half size by rung and how high it rides over the floor.
const MOTIF_SIZE := {3: 18.0, 4: 25.0, 5: 32.0}
const MOTIF_LIFT := 46.0
## A vine's thorns, the stave's lines, how far apart they are.
const THORNS := 4
const STAVE_LINES := 5
const STAVE_GAP := 7.0
## The storm crown over the head: its radius, its spikes, its height over the head.
const CROWN_RADIUS := 50.0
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
## The library's bookcases ringing the wheel: how many, their width, depth and height.
const SHELVES := 6
const SHELF_W := 44.0
const SHELF_D := 30.0
const SHELF_ANG := 0.45
const SHELF_SIDE := 14.0
const SHELF_H := 66.0
## The bookcases in front of the caster (below it on screen): their height share and alpha, so the caster reads.
const SHELF_FRONT := 0.1
const SHELF_FRONT_H := 0.6
const SHELF_FRONT_ALPHA := 0.5
const BOOK_DEPTH := 4.0
## The crown's spikes' height, the eye's ring.
const CROWN_SPIKE_H := 28.0
## Stars and storm balls ride smaller than the other motifs, so the wheel reads as a ring with trails.
const RING_ORB_SCALE := 0.5
const TRAIL_LEN := 2.6
const TRAIL_W := 0.35
const EYE_RING := 1.25
const EYE_RING_FLAT := 0.28


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP


func _orbit_radius(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a != null and a.projectile != null and a.projectile.orbit_radius > 0 and a.projectile.motion in [ProjectileData.Motion.ORBIT, ProjectileData.Motion.SEEK]:
		# A seeking familiar's ring is the wait before it goes: a little tighter than the hit's own ring.
		var r := float(a.projectile.orbit_radius) * (SEEK_WHEEL if a.projectile.motion == ProjectileData.Motion.SEEK else 1.0)
		# The wheel and the shelves round it stay inside the hit's width.
		return minf(r, (hit_half(run, 1000.0) + WHEEL_HIT_PAD) / (RIM_SHARE * 1.05))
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
## Living Library: bookcases ring the wheel, their rows of books lit, the near ones kept to the sides.
func standing(run: Dictionary, al: float) -> void:
	if StringName(vk(run, "motif", &"star")) != &"page":
		return
	var feet := to_screen(run.pos)
	var grow := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var r := _orbit_radius(run) * RIM_SHARE * 1.05
	for k in SHELVES:
		var ang := TAU * (k + 0.5) / SHELVES
		var foot := ground(feet, Vector2.from_angle(ang) * r)
		if sin(ang) > 0.55:
			continue
		var front := sin(ang) > SHELF_FRONT
		var h := SHELF_H * grow * (SHELF_FRONT_H if front else 1.0)
		var sa := al * (SHELF_FRONT_ALPHA if front else 1.0)
		stand(foot, func(): _shelf(run, foot, h, sa))


func _shelf(run: Dictionary, foot: Vector2, h: float, al: float) -> void:
	var colors: Array = run.colors
	var wood: Color = style().stone_dark.lerp(Color(0.35, 0.2, 0.1), 0.6)
	cast(foot, SHELF_W * 0.9, h, al)
	# A box turned so its front, its shaded side and a lit top all show; a wider cornice caps it.
	solid_box(foot, SHELF_W, SHELF_D, h, wood, al, SHELF_ANG)
	solid_box(foot - Vector2(0, h), SHELF_W * 1.1, SHELF_D * 1.1, 5.0, wood.lightened(0.15), al, SHELF_ANG)
	var face := foot + Vector2(0, SHELF_D * ArenaView.Y_SCALE * 0.5)
	for n in 4:
		var y := -h * (0.16 + 0.21 * n)
		for b in 6:
			var x := -SHELF_W * 0.4 + SHELF_W * 0.15 * b
			var bh := h * (0.13 + 0.04 * noise(int(run.seed) + n * 7 + b, 5))
			v.draw_line(face + Vector2(x, y), face + Vector2(x, y - bh), Color(colors[b % 2].lerp(style().bone, 0.15 * (b % 3)), al), 7.0)
		v.draw_line(face + Vector2(-SHELF_W * 0.46, y + 2.0), face + Vector2(SHELF_W * 0.46, y + 2.0), Color(style().ink, al), 3.0)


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
	solid_ring(feet, r * grow, 10.0, Color(colors[0], 1.0), al)
	solid_ring(feet, r * grow * 0.8, 6.0, Color(colors[1], 1.0), al * 0.8)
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
				var pg := floor_poly(feet + Vector2(0, 2), PackedVector2Array([Vector2(0, -BOOK_WIDTH * 0.7),
					Vector2(side * BOOK_WIDTH * 1.2, -BOOK_WIDTH * 0.8), Vector2(side * BOOK_WIDTH * 1.2, BOOK_WIDTH * 0.7),
					Vector2(0, BOOK_WIDTH * 0.8)]))
				thick(pg, Vector2(0, BOOK_DEPTH), style().bone if side < 0.0 else style().bone.lerp(shade_tone(style().bone), 0.4), al, 2.0)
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
	if motif == &"star" or motif == &"storm":
		size *= RING_ORB_SCALE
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
		if motif == &"star" or motif == &"storm":
			var rel := foot - feet
			var tang := Vector2(-rel.y, rel.x).normalized() if rel.length() > 1.0 else Vector2.RIGHT
			light_tube(at - tang * size * TRAIL_LEN, at, size * TRAIL_W, Color(colors[0], 1.0), Color(colors[1], 1.0), 0.6 * al)
		if motif != &"thorn":
			drop_shadow(foot, lift, size * 1.1, al)
		match motif:
			&"star":
				star_solid(at, size * 1.2, 5, spin * 0.5, colors, al)
			&"storm":
				facet(at, size * 1.4, Color(colors[0], 0.2 * al))
				solid_ball(at, size * 0.8, Color(colors[0], 1.0), al)
				solid_ball(at + light_dir() * size * 0.1, size * 0.35, Color(colors[1], 1.0), al, false)
				if spots.size() > 1:
					var nxt: Vector2 = spots[(k + 1) % spots.size()] - Vector2(0, lift)
					if (tick() + k) % 4 < 2:
						bolt(at, nxt, Color(colors[1], 0.85 * al), 2.0, tick() + k)
			&"note":
				_note(at, size, colors, al, k)
			&"thorn":
				_vine(foot, at - Vector2(0, size), size, colors, al, k)
			&"page":
				page(at, size * 1.9, sin(spin) * 0.5, colors, al)
				facet(at, size * 1.8, Color(colors[0], 0.25 * al))
			&"eye":
				facet(at, size * 1.2, Color(colors[0], 0.3 * al))
				eye(at, size * 0.8, colors, al, sin(spin) * size * 0.15)


## A note: an inked oval head, a stem and a flag.
func _note(at: Vector2, size: float, colors: Array, al: float, k: int) -> void:
	var bob := sin(tick() * 0.15 + k) * 4.0
	var head := at + Vector2(0, bob)
	var stem_foot := head + Vector2(size * 0.4, 0)
	solid_post(stem_foot, size * 2.0, 4.0, Color(colors[1], 1.0), al)
	solid_blade(stem_foot - Vector2(0, size * 2.0), stem_foot + Vector2(size * 0.8, -size * 1.4), 5.0, Color(colors[1], 1.0), al)
	solid_ball(head, size * 0.62, Color(colors[0], 1.0), al)


## A thorned vine from the floor at `foot` up to `tip`, curling, with thorns.
func _vine(foot: Vector2, tip: Vector2, size: float, colors: Array, al: float, k: int) -> void:
	var pts := PackedVector2Array()
	var sway := sin(tick() * 0.12 + k) * size
	facet(foot, size * 1.8, Color(colors[0], 0.22 * al))
	for n in 7:
		var u := float(n) / 6.0
		pts.append(foot.lerp(tip, u) + Vector2(sway * sin(PI * u) * (1.0 if k % 2 == 0 else -1.0), 0))
	for n in 7:
		var u := float(n) / 6.0
		solid_ball(pts[n], lerpf(11.0, 6.0, u), Color(style().ink.lerp(colors[0], 0.85), 1.0), al)
	for t in THORNS:
		var p := pts[1 + t]
		var side := 1.0 if t % 2 == 0 else -1.0
		solid_blade(p, p + Vector2(side * size * 1.0, -size * 0.5), 11.0, Color(colors[1], 1.0), al)
	solid_spike(tip + Vector2(0, 2), size * 0.9, 13.0, Color(colors[0], 1.0), al)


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
	var r := CROWN_RADIUS * grow
	solid_loop(top, r, r * EYE_RING_FLAT, 0.0, 4.0, Color(run.colors[0], 1.0), al, RING_PART_FAR)
	var order := range(CROWN_SPIKES)
	order.sort_custom(func(x, y): return sin(TAU * x / CROWN_SPIKES) < sin(TAU * y / CROWN_SPIKES))
	for k: int in order:
		var ang := TAU * k / CROWN_SPIKES
		var base := top + Vector2(cos(ang) * r, sin(ang) * r * EYE_RING_FLAT)
		solid_spike(base, CROWN_SPIKE_H * grow, 6.0, Color(run.colors[1], 1.0), al)
	solid_loop(top, r, r * EYE_RING_FLAT, 0.0, 4.0, Color(run.colors[0], 1.0), al, RING_PART_NEAR)


## Omniscience: a great eye opens over the caster, a light pool under it.
func _eye(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.origin)
	var open := ease_out(startup_share(run)) if int(run.ended) < 0 else clampf(1.0 - float(since_end(run)) / 60.0, 0.0, 1.0)
	if open <= 0.02:
		return
	var c := feet - Vector2(0, EYE_HEIGHT)
	var colors: Array = run.colors
	drop_shadow(feet, EYE_HEIGHT, EYE_WIDTH * 0.8, al * open)
	facet(c, EYE_WIDTH * 1.2, Color(colors[0], 0.18 * al))
	solid_loop(c, EYE_WIDTH * EYE_RING, EYE_WIDTH * EYE_RING * EYE_RING_FLAT, 0.0, 4.0, Color(colors[1], 1.0), al * open, RING_PART_FAR)
	eye(c, EYE_WIDTH * 0.62 * (0.4 + 0.6 * open), colors, al, sin(tick() * 0.03) * EYE_WIDTH * 0.12)
	solid_loop(c, EYE_WIDTH * EYE_RING, EYE_WIDTH * EYE_RING * EYE_RING_FLAT, 0.0, 4.0, Color(colors[1], 1.0), al * open, RING_PART_NEAR)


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
			var up := WORD_HEIGHT * (1.0 - u * u)
			drop_shadow(foot, up, WORD_SIZE * 1.1 * u, al)
			solid_box(foot - Vector2(0, up), WORD_SIZE, WORD_SIZE * 0.5, WORD_SIZE * 1.4, style().stone_dark.lerp(run.colors[0], 0.35), al, k + u * 3.0)
			glyph(foot - Vector2(0, up + WORD_SIZE * 0.7), WORD_SIZE * 0.9, k, run.colors[0], al)
		else:
			floor_glyph(foot, WORD_SIZE * 1.5, k, run.colors[0], al * clampf(1.0 - float(since - WORD_FALL) / 50.0, 0.0, 1.0))
