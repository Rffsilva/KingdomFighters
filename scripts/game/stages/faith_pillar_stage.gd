extends "res://scripts/game/stages/faith_parts.gd"
## Columns of light called down on a spot (Heaven's Verdict, Last Rites, Sunfall, Seraph's Wrath, Judgment
## Day, Triune Pillars). Before: a sigil burns on the floor where each column will fall and its emblem gathers
## in the sky above it (scales, a sun) or stands on the floor (a grave cross). Peak: the column drives down
## from the sky onto its foot, pulsing with each hit. After: a scorched sigil stays where it stood.
## Perspective: sigils and scorches on the floor, columns and the cross stand on their foot and sort with the
## caster, the scales and the sun hang in the air over their sigil.

const LOOK := &"faith_pillar"
const AFTER_TICKS := 150
## Column height by rung, and its width as a share of the projectile's radius.
const HEIGHT_BY_RUNG := {3: 160.0, 4: 210.0, 5: 250.0}
## How high the scales hang over the sigil (share of the column height).
const SCALES_SHARE := 0.66
const WIDTH_SHARE := 1.1
## A column sorts this many px in front of its foot (over the foe it falls on), a grave cross as far behind.
const COLUMN_SORT := 1.0
## Ticks a column takes to drive down, and to fade once its projectile is gone; its pulse on each hit.
const DROP_TICKS := 5
const FADE_TICKS := 24
const PULSE := 0.18
## The floor sigil (share of the projectile's radius) and the scorch left after.
## The sigil's walls, the grave cross's spin per tick.
const SIGIL_WALL := 10.0
const CROSS_TURN := 0.03
const SIGIL_SHARE := 1.15
const SCORCH_ALPHA := 0.5
## Scales: the beam's half length, the pans' size and how far they swing on a hit.
const SCALES_HALF := 68.0
const SCALES_PAN := 32.0
## The beam's half thickness, how far the pans hang below its ends and how deep a bowl is.
const SCALES_BEAM_W := 5.0
const SCALES_DROP := 30.0
const SCALES_BOWL_H := 11.0
const SCALES_SWING := 0.35
## A grave cross: height and its rise.
const CROSS_HEIGHT := 92.0
## Sunfall's sun: radius and rays.
const SUN_RADIUS := 34.0
const SUN_RAYS := 12
## Seraph's Wrath: columns round the foe (one per hit) and their distance (share of the radius).
const RING_COLUMNS := 6
const RING_SHARE := 0.9
## Seraph's Wrath: seraphs standing at once (the newest; the oldest fades first), a seraph's column height and
## width, its wings and flames (about a fighter).
const SERAPH_MAX := 3
const SERAPH_TALL := 76.0
const SERAPH_WIDTH := 16.0
const SERAPH_WING := 58.0
const SERAPH_FLAME := 34.0
## Triune: spots ahead of the caster (from each part's spawn distance).
const TRIUNE_WIDTH := 46.0
## The crowns: the floating cross and book (rites), candles round the foot, the wings and flames (wrath), the scales
## (judgment), the cap of a triune pillar; the floor plate's share of the sigil.
const CROSS_CROWN := 84.0
const BOOK_CROWN := 62.0
const CANDLES := 6
const CANDLE_FLAME := 30.0
const WRATH_WING := 130.0
const WRATH_FLAME := 74.0
const CAP_R := 26.0
const JUDGE_SWORD := 0.8
const JUDGE_MIN_WIDTH := 100.0
## Judgment Day owns the screen: its column stands this much taller and its ring (the sigil) this much wider.
const JUDGE_TALL := 1.35
## How long the sword and its column stay after the strike (ticks).
const JUDGE_LINGER := 40
const JUDGE_RING := 1.0
## Ticks a triune pillar stands on past its projectile, so all three show together.
const TRIUNE_LINGER := 60
const TRIUNE_STAGGER := 5
## The triangle round the foe: its radius (px) and how far the stage looks for the foe.
const TRIUNE_RING := 34.0
const TRIUNE_SEEK := 420.0
const PLATE_SHARE := 0.9
const WAVE_BAND := 10.0
const WAVE_RISE := 5.0

## Per Super: form (verdict, rites, sun, ring6, judgment, triune).
const VARIANTS := {
	&"heavens_verdict": {"form": &"verdict"},
	&"last_rites": {"form": &"rites"},
	&"sunfall": {"form": &"sun"},
	&"seraphs_wrath": {"form": &"ring6"},
	&"judgment_day": {"form": &"judgment"},
	&"triune_pillars": {"form": &"triune"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"verdict")


func _height(run: Dictionary) -> float:
	return HEIGHT_BY_RUNG.get(int(run.rung), 230.0)


## The strikes: each {foot (screen), r (floor radius), age (ticks since it fell, <0 before), life, k (index)}.
func _strikes(run: Dictionary) -> Array:
	var form := _form(run)
	var out := []
	var marks := note_marks(run)
	var keys := marks.keys()
	keys.sort_custom(func(x, y): return int(marks[x].born) < int(marks[y].born))
	var k := 0
	for key in keys:
		var m: Dictionary = marks[key]
		var a := part_action(run, m.id)
		var r := float(a.projectile.radius)
		var foot := to_screen(m.pos)
		if form == &"ring6":
			# The projectile is the foe's spot: its columns stand round it, one more every hit.
			var every := maxi(a.projectile.hit_interval, 1)
			for n in RING_COLUMNS:
				var ang := TAU * n / RING_COLUMNS + noise(int(run.seed), 3) * TAU
				out.append({"foot": ground(foot, Vector2.from_angle(ang) * r * RING_SHARE), "r": r * 0.55,
					"age": tick() - int(m.born) - n * every, "life": a.projectile.lifetime - n * every, "k": n,
					"center": foot, "every": every})
		else:
			var late := 0
			if form == &"triune":
				# All three stand together: each lasts until the last one has had its time, plus a linger.
				var last_born := 0
				for key2 in keys:
					last_born = maxi(last_born, int(marks[key2].born))
				late = last_born - int(m.born) + TRIUNE_LINGER
			elif form == &"judgment":
				late = JUDGE_LINGER
			out.append({"foot": foot, "r": r, "age": tick() - int(m.born), "life": a.projectile.lifetime + late, "k": k,
				"center": foot, "every": maxi(a.projectile.hit_interval, 1)})
		k += 1
	if form == &"triune" and not keys.is_empty():
		# The other two pillars of the chain stand beside the first even when only the first part was cast.
		var first: Dictionary = marks[keys[0]]
		var centre := to_screen(first.pos)
		var me := int(run.me)
		if me >= 0 and me < v.sim.fighters.size():
			var j := prey(v.sim, me, v.sim.fighters[me], TRIUNE_SEEK)
			if j >= 0:
				centre = hit_spot(run, v.sim.fighters[j].pos)
		var feet := []
		for n in 3:
			feet.append(ground(centre, Vector2.from_angle(PI * 0.5 + TAU * n / 3.0) * TRIUNE_RING))
		out[0]["foot"] = feet[0]
		var part: ActionData = run.head
		var n := 0
		while part != null and n < 2:
			if part.projectile != null and part.id != first.id:
				n += 1
				out.append({"foot": feet[n], "r": float(part.projectile.radius), "age": tick() - int(first.born) - n * TRIUNE_STAGGER,
					"life": part.projectile.lifetime + TRIUNE_LINGER * 2, "k": k, "center": centre, "every": maxi(part.projectile.hit_interval, 1)})
				k += 1
			part = part.next_action
	return out


## Where the columns still to come will fall (screen), with their radius: for the warning sigils.
func _coming(run: Dictionary) -> Array:
	var out := []
	if ended(run):
		return out
	var form := _form(run)
	var a: ActionData = run.action
	var done: Dictionary = run.marks
	var me := int(run.me)
	var f: FighterState = v.sim.fighters[me] if me >= 0 and me < v.sim.fighters.size() else null
	if form == &"triune":
		var part: ActionData = a
		while part != null:
			var seen := false
			for key in done:
				if done[key].id == part.id:
					seen = true
			if not seen and part.projectile != null:
				var dir := Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE
				var at := Vector2i(run.pos) + Vector2i(dir * part.projectile.spawn_distance * CombatSim.UNITS_PER_PX)
				out.append({"foot": to_screen(at), "r": TRIUNE_WIDTH * 0.5, "p": startup_share(run) if part == a else 0.3})
			part = part.next_action
		return out
	if a.projectile == null or int(run.at) >= a.startup:
		return out
	var spot := track_spot(run, f)
	out.append({"foot": spot, "r": float(a.projectile.radius), "p": startup_share(run)})
	return out


func _strike_alpha(s: Dictionary) -> float:
	var age := int(s.age)
	if age < 0:
		return 0.0
	var left := int(s.life) - age
	return clampf(float(left + FADE_TICKS) / FADE_TICKS, 0.0, 1.0)


# --- Floor: warning sigils, light pools, numerals, scorches ---

func floor_layer(run: Dictionary, al: float) -> void:
	var form := _form(run)
	var colors: Array = run.colors
	for c in _coming(run):
		var foot: Vector2 = c.foot
		var r: float = float(c.r) * SIGIL_SHARE
		var p := float(c.p)
		wash(foot, r, Color(colors[0], 0.2 * al * p))
		_sigil(foot, r * (1.5 - 0.5 * p), form, colors, al * (0.4 + 0.6 * p), 0)
		if form == &"ring6":
			for n in RING_COLUMNS:
				var ang := TAU * n / RING_COLUMNS + noise(int(run.seed), 3) * TAU
				floor_oval(ground(foot, Vector2.from_angle(ang) * float(c.r) * RING_SHARE), 10.0 * p, colors, al * p)
	for s in _strikes(run):
		var foot: Vector2 = s.foot
		var age := int(s.age)
		if age < 0:
			if form == &"ring6":
				floor_oval(foot, 8.0, colors, al * 0.6)
			continue
		var live := _strike_alpha(s)
		var r: float = float(s.r) * SIGIL_SHARE * (JUDGE_RING if form == &"judgment" else 1.0)
		if live > 0.0:
			wash(foot, r * 1.3, Color(colors[0], 0.22 * al * live))
		_sigil(foot, r, form, colors, al * maxf(live, SCORCH_ALPHA), int(s.k))
		if form == &"judgment":
			_numeral(ground(foot, Vector2(0, r * 1.25)), int(s.k) + 1, colors, al * maxf(live, SCORCH_ALPHA))
	if form == &"triune":
		_triune_links(run, colors, al)


## The floor sigil of a form: a ring with glowing walls rising from its near arc and its own glyph, pressed
## into the floor as raised cracks.
func _sigil(foot: Vector2, r: float, form: StringName, colors: Array, al: float, k: int) -> void:
	floor_oval(foot, r * PLATE_SHARE, colors, al * 0.8)
	floor_wave(foot, r, WAVE_BAND, WAVE_RISE, Color(colors[0], 1.0), al)
	floor_ring(foot, r, colors, al, 5.0)
	seal_walls(foot, r, SIGIL_WALL, colors, al)
	var lit := Color(colors[1], 1.0)
	match form:
		&"verdict":
			# A balance's beam and two pans on the floor.
			floor_crack(PackedVector2Array([ground(foot, Vector2(-r * 0.7, 0)), ground(foot, Vector2(r * 0.7, 0))]), 6.0, FLOOR_POLY_RISE,
				Color(colors[0], 1.0), al, 0.6)
			for side in [-1.0, 1.0]:
				floor_ring(ground(foot, Vector2(side * r * 0.55, r * 0.25)), r * 0.22 / ArenaView.Y_SCALE * ArenaView.Y_SCALE, colors, al, 3.0)
		&"rites":
			floor_ring(foot, r * 0.7, colors, al * 0.7, 2.5)
		&"sun":
			for n in SUN_RAYS:
				var d := Vector2.from_angle(TAU * n / SUN_RAYS + tick() * 0.01)
				floor_crack(PackedVector2Array([ground(foot, d * r * 0.55), ground(foot, d * r * 0.9)]), 4.0, FLOOR_POLY_RISE, lit, al, 0.6)
		&"ring6":
			var hexa := PackedVector2Array()
			for n in 6:
				hexa.append(Vector2.from_angle(TAU * n / 6.0) * r * 0.85)
			for n in 6:
				floor_crack(PackedVector2Array([ground(foot, hexa[n]), ground(foot, hexa[(n + 2) % 6])]), 3.0, FLOOR_POLY_RISE, lit, 0.8 * al, 0.6)
		&"judgment":
			floor_ring(foot, r * 0.72, colors, al * 0.8, 2.5)
			floor_ring(foot, r * 0.45, colors, al * 0.8, 2.0)
		&"triune":
			var out := PackedVector2Array()
			for n in 4:
				out.append(ground(foot, Vector2.from_angle(TAU * (n % 3) / 3.0 - PI * 0.5 + k) * r * 0.85))
			floor_crack(out, 4.0, FLOOR_POLY_RISE, lit, al, 0.6)


## A Roman numeral (I, II, III) laid in the floor in front of a column: raised bars and two rails.
func _numeral(at: Vector2, n: int, colors: Array, al: float) -> void:
	var gap := 12.0
	for k in n:
		var x := (k - (n - 1) * 0.5) * gap
		floor_crack(PackedVector2Array([ground(at, Vector2(x, -12)), ground(at, Vector2(x, 12))]), 5.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), al, 0.6)
	for y in [-14.0, 14.0]:
		floor_crack(PackedVector2Array([ground(at, Vector2(-n * gap * 0.5 - 4, y)), ground(at, Vector2(n * gap * 0.5 + 4, y))]), 4.0,
			FLOOR_POLY_RISE, Color(colors[0], 1.0), al, 0.6)


## Triune: lines on the floor from the caster through the three spots, chevrons pointing on.
func _triune_links(run: Dictionary, colors: Array, al: float) -> void:
	var dir := Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE
	var o := to_screen(run.pos)
	var last := 0.0
	var part: ActionData = run.head
	while part != null:
		if part.projectile != null:
			last = maxf(last, float(part.projectile.spawn_distance))
		part = part.next_action
	var fade := al * (SCORCH_ALPHA if ended(run) else 0.9)
	floor_crack(PackedVector2Array([ground(o, dir * 30.0), ground(o, dir * last)]), 4.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.6 * fade, 0.8)
	for n in 5:
		var at := 40.0 + (last - 40.0) * n / 4.0
		var side := dir.orthogonal() * 10.0
		var tip := ground(o, dir * (at + 8.0))
		floor_crack(PackedVector2Array([ground(o, dir * at + side), tip, ground(o, dir * at - side)]), 3.5, FLOOR_POLY_RISE, Color(colors[1], 1.0), fade, 0.6)


# --- Standing: columns and the grave cross ---

func stands_itself() -> bool:
	return true


## Each column and grave cross stands on its foot and sorts with every fighter (SkillStage.stand).
func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	var form := _form(run)
	var colors: Array = run.colors
	var h := _height(run)
	for s in _strikes(run):
		var foot: Vector2 = s.foot
		var age := int(s.age)
		var live := _strike_alpha(s)
		if form == &"rites" and age >= 0:
			# The grave cross rises out of the floor at the first touch of light and stays through the after.
			var rise := ease_out(float(age + 1) / DROP_TICKS * 0.5)
			stand(foot - Vector2(0, COLUMN_SORT), func():
				shadow(foot, 22.0, al)
				cross(foot - Vector2(0, CROSS_HEIGHT * 0.5 * rise), CROSS_HEIGHT * rise, colors, al * maxf(live, 0.6), tick() * CROSS_TURN))
		if age < 0 or live <= 0.0:
			continue
		var r: float = float(s.r)
		var width := r * WIDTH_SHARE
		if form == &"rites":
			width *= 0.6
		elif form == &"judgment":
			width = maxf(width * (1.0 + 0.2 * int(s.k)), JUDGE_MIN_WIDTH)
		elif form == &"triune":
			width = TRIUNE_WIDTH
		var every := maxi(int(s.every), 6)
		var pulse := 1.0 + PULSE * maxf(0.0, 1.0 - float(age % every) / 4.0)
		var drop := clampf(float(age + 1) / DROP_TICKS, 0.0, 1.0)
		var tall := h * (0.8 if form == &"ring6" else (JUDGE_TALL if form == &"judgment" else 1.0))
		var shown := al
		if form == &"ring6":
			# Only the newest few seraphs stand; the oldest of them is already thinning out.
			var rank := 0
			for o in _strikes(run):
				if int(o.age) >= 0 and int(o.age) < age:
					rank += 1
			if rank >= SERAPH_MAX:
				continue
			shown = al * (0.5 if rank == SERAPH_MAX - 1 else 1.0)
			tall = SERAPH_TALL
			width = SERAPH_WIDTH
		if age == 0:
			light(foot, width * 3.0, colors[0])
		# A column of light at a foe's spot stands just in front of it (it is lit from within).
		var k := int(s.k)
		stand(foot + Vector2(0, COLUMN_SORT), func():
			column(foot, tall, width * pulse, colors, shown * live, drop)
			_crown(form, foot, tall * drop, width, r, colors, shown * live, k, run))


## What tops (and stands round) a column, so each Super reads as its own: a cross and a book over a grave with
## candles at its foot (rites), wings and fire (wrath), the scales (judgment), a lit cap (triune).
func _crown(form: StringName, foot: Vector2, tall: float, width: float, r: float, colors: Array, a: float, k: int, run: Dictionary) -> void:
	var top := foot - Vector2(0, tall)
	match form:
		&"rites":
			for n in CANDLES:
				var ang := TAU * n / CANDLES + 0.3
				var p := ground(foot, Vector2.from_angle(ang) * r * 0.85)
				solid_post(p, 14.0, 7.0, Color(style().bone, 1.0), a)
				tongue(p - Vector2(0, 14.0), CANDLE_FLAME, CANDLE_FLAME * 0.6, colors, a, n)
			book(foot - Vector2(0, tall * 0.3), BOOK_CROWN, colors, a, 1.0)
			cross(foot - Vector2(0, tall * 0.62), CROSS_CROWN, colors, a, tick() * CROSS_TURN, 1.0, 0.62, foot)
		&"ring6":
			var dir := screen_dir(int(run.facing))
			var root := foot - Vector2(0, tall * 0.55)
			for side in [-1.0, 1.0]:
				wing(root, side, SERAPH_WING, 1.0, 0.15 * sin(tick() * 0.2), colors, a, 6, dir)
			for n in 3:
				tongue(foot + Vector2((n - 1) * 10.0, 0), SERAPH_FLAME - 8.0 * absf(n - 1), 18.0, colors, a, n + k)
			tongue(top + Vector2(0, 6.0), SERAPH_FLAME * 0.8, 22.0, colors, a, k + 5)
		&"judgment":
			# The sword of judgment plunged tip down into the foe's spot: a long bright blade, a gold crossguard, a pommel.
			var blade_top := foot - Vector2(0, tall * JUDGE_SWORD)
			solid_blade(blade_top, foot, width * 0.9, Color(style().bone, 1.0), a)
			solid_blade(blade_top, foot, width * 0.3, Color(colors[1], 1.0), a)
			solid_box(blade_top + Vector2(0, 8.0), width * 1.5, 18.0, 14.0, Color(colors[0], 1.0), a)
			solid_post(blade_top - Vector2(0, 6.0), 32.0, 12.0, Color(colors[0], 1.0), a)
			solid_ball(blade_top - Vector2(0, 40.0), 12.0, Color(colors[1], 1.0), a)
			_scales(foot - Vector2(0, tall * 0.66), 0.12 * sin(tick() * 0.1), colors, a)
		&"triune":
			solid_ball(top, CAP_R, Color(colors[1], 1.0), a)
			solid_ball(top + light_dir() * CAP_R * 0.12, CAP_R * 0.55, Color(colors[0].lightened(0.3), 1.0), a, false)


# --- Air: the scales and the sun over their sigil ---

func sky_layer(run: Dictionary, al: float) -> void:
	var form := _form(run)
	if form != &"verdict" and form != &"sun":
		return
	var colors: Array = run.colors
	var spot: Vector2 = to_screen(run.spot)
	var strikes := _strikes(run)
	var age := -1
	var live := 1.0
	if not strikes.is_empty():
		spot = strikes[0].foot
		age = int(strikes[0].age)
		live = _strike_alpha(strikes[0])
	var g := gather(run)
	if live <= 0.0:
		return
	var h := _height(run)
	if form == &"verdict":
		# The scales gather high over the sigil, then tip with every hit while the column burns under them.
		var at := spot - Vector2(0, h * SCALES_SHARE)
		var every := 6
		var tip := 0.0 if age < 0 else SCALES_SWING * sin(float(age) / every * PI)
		drop_shadow(spot, spot.y - at.y, SCALES_HALF, al * live * ease_out(g * 1.5))
		_scales(at, tip, colors, al * live * ease_out(g * 1.5))
	else:
		# The sun drops from the sky down its column; once it lands it sinks into the floor.
		var fall := ease_in(g)
		var top := spot - Vector2(0, h * 1.25)
		var at := top.lerp(spot - Vector2(0, h * 0.35), fall)
		if age >= 0:
			at = (spot - Vector2(0, h * 0.35)).lerp(spot - Vector2(0, SUN_RADIUS * 0.6), clampf(float(age) / 10.0, 0.0, 1.0))
		drop_shadow(spot, spot.y - at.y, SUN_RADIUS * 0.9, al * live)
		sun(at, SUN_RADIUS * (0.6 + 0.4 * fall), SUN_RAYS, 1.7, colors, al * live, tick() * 0.04)


## A pair of scales: a post, a beam tipped by `tip` radians and two hanging pans.
func _scales(c: Vector2, tip: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var beam := Vector2(cos(tip), sin(tip)) * SCALES_HALF
	var col := Color(colors[0], 1.0)
	solid_post(c + Vector2(0, 18), 44.0, 7.0, col, al)
	solid_ball(c - Vector2(0, 30), 7.0, Color(colors[1], 1.0), al)
	# The beam: a thick bar; the pans: shallow gold bowls (open to the sky, a dark inside) on three chains each.
	var bar_n := beam.orthogonal().normalized() * SCALES_BEAM_W
	thick(PackedVector2Array([c - beam + bar_n, c + beam + bar_n, c + beam - bar_n, c - beam - bar_n]), side_vec(SCALES_BEAM_W),
		col.lightened(0.1), al, 2.5)
	var gold := col.lightened(0.15)
	for side in [-1.0, 1.0]:
		var end: Vector2 = c + beam * side
		var rim := end + Vector2(0, SCALES_DROP)
		for q in [-0.8, 0.0, 0.8]:
			var hook := rim + Vector2(SCALES_PAN * q, SCALES_PAN * 0.2 * (1.0 - absf(q)) - 3.0)
			v.draw_line(end, hook, Color(colors[1], al), 2.0)
		solid_lathe(rim + Vector2(0, SCALES_BOWL_H), [Vector2(SCALES_PAN * 0.35, 0.0), Vector2(SCALES_PAN * 0.8, SCALES_BOWL_H * 0.5),
			Vector2(SCALES_PAN, SCALES_BOWL_H)], gold, al, Vector2.ZERO, 0.0, true, false)
