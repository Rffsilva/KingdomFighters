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
const SIGIL_SHARE := 1.15
const SCORCH_ALPHA := 0.5
## Scales: the beam's half length, the pans' size and how far they swing on a hit.
const SCALES_HALF := 68.0
const SCALES_PAN := 28.0
const SCALES_SWING := 0.35
## A grave cross: height and its rise.
const CROSS_HEIGHT := 92.0
## Sunfall's sun: radius and rays.
const SUN_RADIUS := 34.0
const SUN_RAYS := 12
## Seraph's Wrath: columns round the foe (one per hit) and their distance (share of the radius).
const RING_COLUMNS := 6
const RING_SHARE := 1.25
## Triune: spots ahead of the caster (from each part's spawn distance).
const TRIUNE_WIDTH := 46.0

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
			out.append({"foot": foot, "r": r, "age": tick() - int(m.born), "life": a.projectile.lifetime, "k": k,
				"center": foot, "every": maxi(a.projectile.hit_interval, 1)})
		k += 1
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
		var r: float = float(s.r) * SIGIL_SHARE
		if live > 0.0:
			wash(foot, r * 1.3, Color(colors[0], 0.22 * al * live))
		_sigil(foot, r, form, colors, al * maxf(live, SCORCH_ALPHA), int(s.k))
		if form == &"judgment":
			_numeral(ground(foot, Vector2(0, r * 1.25)), int(s.k) + 1, colors, al * maxf(live, SCORCH_ALPHA))
	if form == &"triune":
		_triune_links(run, colors, al)


## The floor sigil of a form: a ring and its own glyph, all squashed onto the floor.
func _sigil(foot: Vector2, r: float, form: StringName, colors: Array, al: float, k: int) -> void:
	floor_ring(foot, r, colors, al, 4.0)
	match form:
		&"verdict":
			# A balance's beam and two pans drawn on the floor.
			floor_poly(foot, PackedVector2Array([Vector2(-r * 0.7, -3), Vector2(r * 0.7, -3), Vector2(r * 0.7, 3), Vector2(-r * 0.7, 3)]),
				Color(colors[0], al), 2.0)
			for side in [-1.0, 1.0]:
				floor_arc(ground(foot, Vector2(side * r * 0.55, r * 0.25)), r * 0.22, 0.0, PI, Color(colors[1], al), 3.0)
		&"rites":
			floor_arc(foot, r * 0.7, 0.0, TAU, Color(colors[1], 0.7 * al), 2.0)
		&"sun":
			for n in SUN_RAYS:
				var d := Vector2.from_angle(TAU * n / SUN_RAYS + tick() * 0.01)
				band_line(ground(foot, d * r * 0.55), ground(foot, d * r * 0.9), Color(colors[1], al), 3.0)
		&"ring6":
			var hexa := PackedVector2Array()
			for n in 6:
				hexa.append(Vector2.from_angle(TAU * n / 6.0) * r * 0.85)
			for n in 6:
				band_line(ground(foot, hexa[n]), ground(foot, hexa[(n + 2) % 6]), Color(colors[1], 0.8 * al), 2.0)
		&"judgment":
			floor_arc(foot, r * 0.72, 0.0, TAU, Color(colors[1], 0.8 * al), 2.5)
			floor_arc(foot, r * 0.45, 0.0, TAU, Color(colors[0], 0.8 * al), 2.0)
		&"triune":
			var tri := PackedVector2Array()
			for n in 3:
				tri.append(Vector2.from_angle(TAU * n / 3.0 - PI * 0.5 + k) * r * 0.85)
			tri.append(tri[0])
			var out := PackedVector2Array()
			for p in tri:
				out.append(ground(foot, p))
			band_polyline(out, Color(colors[1], al), 3.0)


## A Roman numeral (I, II, III) laid on the floor in front of a column.
func _numeral(at: Vector2, n: int, colors: Array, al: float) -> void:
	var gap := 12.0
	for k in n:
		var x := (k - (n - 1) * 0.5) * gap
		band_line(ground(at, Vector2(x, -12)), ground(at, Vector2(x, 12)), Color(colors[1], al), 4.0)
	band_line(ground(at, Vector2(-n * gap * 0.5 - 4, -14)), ground(at, Vector2(n * gap * 0.5 + 4, -14)), Color(colors[0], al), 3.0)
	band_line(ground(at, Vector2(-n * gap * 0.5 - 4, 14)), ground(at, Vector2(n * gap * 0.5 + 4, 14)), Color(colors[0], al), 3.0)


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
	band_line(ground(o, dir * 30.0), ground(o, dir * last), Color(colors[0], 0.6 * fade), 3.0)
	for n in 5:
		var at := 40.0 + (last - 40.0) * n / 4.0
		var side := dir.orthogonal() * 10.0
		var tip := ground(o, dir * (at + 8.0))
		band_polyline(PackedVector2Array([ground(o, dir * at + side), tip, ground(o, dir * at - side)]), Color(colors[1], fade), 2.5)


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
				cross(foot - Vector2(0, CROSS_HEIGHT * 0.5 * rise), CROSS_HEIGHT * rise, colors, al * maxf(live, 0.6)))
		if age < 0 or live <= 0.0:
			continue
		var r: float = float(s.r)
		var width := r * WIDTH_SHARE
		if form == &"rites":
			width *= 0.6
		elif form == &"judgment":
			width *= 1.0 + 0.2 * int(s.k)
		elif form == &"triune":
			width = TRIUNE_WIDTH
		var every := maxi(int(s.every), 6)
		var pulse := 1.0 + PULSE * maxf(0.0, 1.0 - float(age % every) / 4.0)
		var drop := clampf(float(age + 1) / DROP_TICKS, 0.0, 1.0)
		var tall := h * (0.8 if form == &"ring6" else 1.0)
		if age == 0:
			light(foot, width * 3.0, colors[0])
		# A column of light at a foe's spot stands just in front of it (it is lit from within).
		stand(foot + Vector2(0, COLUMN_SORT), func(): column(foot, tall, width * pulse, colors, al * live, drop))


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
		_scales(at, tip, colors, al * live * ease_out(g * 1.5))
	else:
		# The sun drops from the sky down its column; once it lands it sinks into the floor.
		var fall := ease_in(g)
		var top := spot - Vector2(0, h * 1.25)
		var at := top.lerp(spot - Vector2(0, h * 0.35), fall)
		if age >= 0:
			at = (spot - Vector2(0, h * 0.35)).lerp(spot - Vector2(0, SUN_RADIUS * 0.6), clampf(float(age) / 10.0, 0.0, 1.0))
		sun(at, SUN_RADIUS * (0.6 + 0.4 * fall), SUN_RAYS, 1.7, colors, al * live, tick() * 0.04)


## A pair of scales: a post, a beam tipped by `tip` radians and two hanging pans.
func _scales(c: Vector2, tip: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	var beam := Vector2(cos(tip), sin(tip)) * SCALES_HALF
	band_line(c - Vector2(0, 26), c + Vector2(0, 18), Color(colors[0], al), 5.0)
	v._facet(c - Vector2(0, 30), 7.0, Color(colors[1], al))
	band_line(c - beam, c + beam, Color(colors[0], al), 5.0)
	for side in [-1.0, 1.0]:
		var end: Vector2 = c + beam * side
		var pan := end + Vector2(0, 30)
		v.draw_line(end, pan + Vector2(-SCALES_PAN * 0.7, 0), Color(colors[1], al), 1.5)
		v.draw_line(end, pan + Vector2(SCALES_PAN * 0.7, 0), Color(colors[1], al), 1.5)
		inked(PackedVector2Array([pan + Vector2(-SCALES_PAN, 0), pan + Vector2(SCALES_PAN, 0),
			pan + Vector2(SCALES_PAN * 0.6, 9), pan + Vector2(-SCALES_PAN * 0.6, 9)]), Color(colors[0], al), 2.5)
