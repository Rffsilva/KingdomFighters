class_name SkillShapes
extends RefCounted
## The skill look pass (2026-11-12, spec: project files specs/skill-look-pass.md), view only: the sim,
## hitboxes, damage and frame data never change.
##   - Physical colour: a blunt, slash or pierce Skill of rung 2 and up takes its user's archetype accent
##     (ArtStyle.archetype_accents) instead of near white. The archetype is `archetype_of`: the Skill's
##     requirements, else the caster's main hand scaling, else its stats. SkillStaging and SuperStages take
##     their colours from `colors_of` too, so one source rules every Skill effect.
##   - Shape scale by rung (ImpactWeight HEAD_*, PILLAR_SCALE, OVERDRAW, AREA_MIN_RADIUS, BEAM_*): a
##     bosses' and soldiers' moves and every telegraphed move keep their exact sizes.
##   - The plainest heads redrawn: a true beam, a falling pillar on a ground ring, rune glyphs per
##     archetype, an inked orb with a hot core and a short trail, a nova's chasing ring, a quake's cracks
##     that stay a moment.
## Drawing goes through the view's own helpers (`_facet`, `_arc`, `_floor_wash`, `_draw_ring`, ...), like
## ImpactFx.

const ArenaView := preload("res://scripts/game/arena_view.gd")

const PHYSICAL := [&"blunt", &"slash", &"pierce"]
## A Skill is a hybrid's when its second stat requirement is at least this share of its first.
const HYBRID_SHARE := 0.4
const PURE := {&"strength": &"barbarian", &"intelligence": &"wizard", &"dexterity": &"ranger", &"spirit": &"cleric"}
## Two stats (sorted names joined by "+") to the archetype they belong to.
const ARCHETYPE_BY_STATS := {
	"strength": &"barbarian", "intelligence": &"wizard", "dexterity": &"ranger", "spirit": &"cleric",
	"dexterity+strength": &"gladiator", "spirit+strength": &"crusader", "intelligence+strength": &"druid",
	"dexterity+intelligence": &"assassin", "intelligence+spirit": &"scholar", "dexterity+spirit": &"monk",
}

# --- Beam ---
## Ticks the flares at the hand and the hit point pulse over.
const BEAM_PULSE := 0.55
## The beam's bright core and its inked mid band, in times the hitbox radius.
const BEAM_CORE := 0.38
const BEAM_BAND := 0.9

# --- Pillar ---
## Height in px a pillar of light falls from at rung 1 (times ImpactWeight.PILLAR_SCALE), and its cap.
const PILLAR_HEIGHT := 240.0
const PILLAR_MAX_HEIGHT := 470.0
## Ticks it takes to fall onto the spot; the ground ring rings out over RING_TICKS after it lands.
const PILLAR_FALL_TICKS := 5
const PILLAR_RING_TICKS := 14

# --- Orb ---
## Puffs in an orb's short trail, and how far back it reaches in radii.
const ORB_TRAIL := 4
const ORB_TRAIL_REACH := 3.2

# --- Nova and quake second beats ---
## The inner ring of a nova sets off this share of the active frames after the outer one.
const NOVA_ECHO_LAG := 0.3
## Ticks a quake's cracks stay on the floor after the strike has faded, and how many marks are kept.
const QUAKE_LINGER_TICKS := 50
const MAX_MARKS := 8

var v: ArenaView
## Quake cracks left on the floor: {"pos": Vector2i, "full", "seed", "colors", "born", "end"} (ticks of the sim).
var marks: Array = []


func _init(view: ArenaView) -> void:
	v = view


# --- Colour ---

## The archetype of a Skill, one rule for every effect (shapes, colours, runes, cast marks, the restaged
## Supers): the Skill's own stat requirements first (its strongest stat, a hybrid when the second is at
## least HYBRID_SHARE of the first), else its caster's main hand scaling (so soldiers and Race Fighters
## get one), else the caster's stat points. &"" when none of them says (bare fists, no stats).
static func archetype_of(action: ActionData, stats: FighterStats = null) -> StringName:
	if action != null:
		var found := _from_weights({&"strength": action.requires_strength, &"intelligence": action.requires_intelligence,
			&"dexterity": action.requires_dexterity, &"spirit": action.requires_spirit})
		if found != &"":
			return found
	if stats == null:
		return &""
	var w := stats.main_hand()
	if w != null and w.scaling != null:
		var s := w.scaling
		var found := _from_weights({&"strength": s.strength, &"intelligence": s.intelligence,
			&"dexterity": s.dexterity + s.speed, &"spirit": s.spirit}, true)
		if found != &"":
			return found
	return _from_weights({&"strength": stats.strength, &"intelligence": stats.intelligence,
		&"dexterity": stats.dexterity, &"spirit": stats.spirit})


## The archetype of a set of stat weights: the strongest alone, or the two strongest as a hybrid when the
## second reaches HYBRID_SHARE of the first (`any_second`: whenever it is above 0, as a weapon's scaling).
static func _from_weights(req: Dictionary, any_second := false) -> StringName:
	var keys: Array = req.keys()
	keys.sort_custom(func(x, y): return float(req[x]) > float(req[y]) \
		or (float(req[x]) == float(req[y]) and String(x) < String(y)))
	var top := float(req[keys[0]])
	if top <= 0.0:
		return &""
	var second := float(req[keys[1]])
	if second > 0.0 and (any_second or second >= HYBRID_SHARE * top):
		var pair := [String(keys[0]), String(keys[1])]
		pair.sort()
		return ARCHETYPE_BY_STATS.get("+".join(pair), PURE[keys[0]])
	return PURE[keys[0]]


## [glow, core] of an action used by `stats`: a physical Skill of rung 2 and up takes the user's
## archetype accent; everything else its element's colors.
static func colors_of(action: ActionData, stats: FighterStats) -> Array:
	var style := ArenaView.STYLE
	if action == null:
		return style.type_colors(&"blunt")
	var element := ArenaView.LOOKS.element(action.id)
	if element in PHYSICAL and ImpactWeight.rung(action) >= ImpactWeight.RUNG_ENDER:
		var accent: Array = style.archetype_accents.get(archetype_of(action, stats), [])
		if accent.size() == 2:
			return accent
	return style.type_colors(element)


## The rung a Skill's shapes are sized by: its own, but a boss's or a soldier's and every telegraphed move
## keep their exact sizes (rung 1), so a warning never grows.
static func size_rung(action: ActionData, stats: FighterStats) -> int:
	if action == null or action.telegraphed:
		return ImpactWeight.RUNG_COMBO
	if stats != null and (stats.unit != null or stats.is_boss()):
		return ImpactWeight.RUNG_COMBO
	return ImpactWeight.rung(action)


# --- The soft outer band ---

## A faint band past an area's true `radius` out to `outer`: no ink, so the true ring stays the edge.
func draw_overdraw(center: Vector2, radius: float, outer: float, colors: Array, alpha: float) -> void:
	if outer <= radius + 1.0 or alpha <= 0.01:
		return
	v.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	var band := outer - radius
	var steps := 3
	for k in steps:
		var u := (float(k) + 0.5) / steps
		v._arc(Vector2.ZERO, radius + band * u, 0.0, TAU, 48, Color(colors[0], 0.16 * alpha * (1.0 - u)),
			band / steps + 1.0)
	v._arc(Vector2.ZERO, outer, 0.0, TAU, 48, Color(colors[1], 0.12 * alpha), 1.0)
	v.draw_set_transform(Vector2.ZERO)


# --- Beam ---

## A true beam from the caster's hand to its head `head`: a wide soft edge, an inked band and a bright
## core, flaring at both ends, all by rung. `r` is the hitbox radius (times FLYING_SCALE).
func draw_beam(hand: Vector2, head: Vector2, r: float, colors: Array, age: int, rung: int) -> void:
	var span := head - hand
	if span.length() < 2.0:
		hand = head - Vector2(1, 0)
		span = head - hand
	var along := span.normalized()
	var side := along.orthogonal()
	var pulse := 0.85 + 0.15 * sin(age * BEAM_PULSE)
	var edge := r * ImpactWeight.beam_edge(rung) * pulse
	var band := r * BEAM_BAND
	var core := maxf(r * BEAM_CORE, 2.0)
	# Wide soft edge, tapering to a point a little behind the hand.
	var tail := hand - along * r * 0.5
	v.draw_colored_polygon(PackedVector2Array([tail, hand + side * edge * 0.6, head + side * edge,
		head + along * edge * 0.6, head - side * edge, hand - side * edge * 0.6]), Color(colors[0], 0.22))
	# The inked band: the real width of the hit.
	var band_pts := PackedVector2Array([hand + side * band * 0.7, head + side * band, head - side * band,
		hand - side * band * 0.7])
	v.draw_colored_polygon(band_pts, Color(colors[0], 0.85))
	v.draw_line(hand + side * band * 0.7, head + side * band, Color(ArenaView.STYLE.ink, 0.7), 2.0)
	v.draw_line(hand - side * band * 0.7, head - side * band, Color(ArenaView.STYLE.ink, 0.7), 2.0)
	# The core, with a seam of white that crawls along it.
	v.draw_line(hand, head, colors[1], core * 2.0)
	var crawl := fmod(age * 0.08, 1.0)
	v.draw_line(hand.lerp(head, crawl * 0.6), hand.lerp(head, crawl * 0.6 + 0.4),
		Color(ArenaView.STYLE.flash, 0.8), maxf(core, 1.5))
	# Flares at both ends.
	var flare := ImpactWeight.beam_flare(rung)
	v._facet(hand, r * 0.9 * flare * pulse, Color(colors[0], 0.45))
	v._facet(hand, r * 0.5 * flare, colors[1])
	v._facet(head, r * 1.7 * flare * pulse, Color(colors[0], 0.3))
	v._draw_star(head, r * 1.25 * flare * pulse, 6, colors, 1.0, age * 3)
	v._facet(head, r * 0.45 * flare, Color(ArenaView.STYLE.flash, 0.9))


# --- Pillar ---

## A pillar of light that falls from above onto `ground` and lands on a ground ring, `age` ticks into its
## `life`. `r` is the hit radius; the inked ring at `r` is the true reach.
func draw_pillar(ground: Vector2, r: float, colors: Array, age: int, life: int, rung: int) -> void:
	var alpha := clampf(float(life - age) / 8.0, 0.0, 1.0)
	var scale := ImpactWeight.pillar_scale(rung)
	var height := minf(PILLAR_HEIGHT * scale + r, PILLAR_MAX_HEIGHT)
	var width := maxf(r * 0.55, 6.0) * scale
	var fall := clampf(float(age + 1) / PILLAR_FALL_TICKS, 0.0, 1.0)
	var top := ground - Vector2(0, height + height * 0.3 * (1.0 - fall))
	var bottom := ground - Vector2(0, height * (1.0 - fall * fall))
	# Its shadow gathers on the floor as it falls, then a wash of its light.
	v.draw_set_transform(ground, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(r * (0.5 + 0.7 * fall), Color(colors[0] if fall >= 1.0 else ArenaView.STYLE.ink,
		(0.35 if fall >= 1.0 else 0.25) * alpha))
	v.draw_set_transform(Vector2.ZERO)
	var thin := 1.0 if age < life - 10 else maxf(float(life - age) / 10.0, 0.0)
	var w := width * (0.4 + 0.6 * thin)
	# The soft glow, the inked body and the white core, its foot narrowing to a point while it falls.
	var foot := 1.0 if fall >= 1.0 else 0.35
	v.draw_colored_polygon(PackedVector2Array([top + Vector2(-w * 1.8, 0), bottom + Vector2(-w * 1.8 * foot, 0),
		bottom + Vector2(w * 1.8 * foot, 0), top + Vector2(w * 1.8, 0)]), Color(colors[0], 0.28 * alpha))
	var body := PackedVector2Array([top + Vector2(-w, 0), bottom + Vector2(-w * foot, 0),
		bottom + Vector2(w * foot, 0), top + Vector2(w, 0)])
	v._inked(body, Color(colors[0], 0.85 * alpha), 2.0)
	v.draw_line(top, bottom, Color(colors[1], alpha), maxf(w * 0.7, 2.0))
	v.draw_line(top, bottom, Color(ArenaView.STYLE.flash, 0.8 * alpha), maxf(w * 0.25, 1.0))
	# A halo where it comes out of the sky.
	v.draw_set_transform(top, 0.0, Vector2(1.0, 0.35))
	v._arc(Vector2.ZERO, w * 2.4, 0.0, TAU, 20, Color(colors[1], 0.7 * alpha), 2.5)
	v.draw_set_transform(Vector2.ZERO)
	if fall < 1.0:
		return
	# Landed: a flash, the ground ring ringing out and motes kicked up.
	var since := age - PILLAR_FALL_TICKS + 1
	if since < 4:
		v._facet(ground - Vector2(0, 10), w * 2.6 * (1.0 - since / 4.0), Color(ArenaView.STYLE.flash, 0.85 * alpha))
	var ring := clampf(float(since) / PILLAR_RING_TICKS, 0.0, 1.0)
	v._draw_ring(ground, r, colors, alpha, 3.5)
	if ring < 1.0:
		v._draw_ring(ground, r * (0.4 + 0.9 * ring), colors, (1.0 - ring) * alpha, 2.0)
	v._draw_motes(ground, r, colors, alpha, age)


# --- Rune ---

## A magic circle on the floor whose glyph is its user's archetype's: the Wizard's star, the Cleric's sun
## cross, the Scholar's lines of script, the Druid's triple spiral, the Crusader's cross pattee, the
## Assassin's crescent and star, the Monk's trigrams; anyone else a ring of notched runes.
func draw_rune(center: Vector2, radius: float, colors: Array, alpha: float, tick: int, archetype: StringName) -> void:
	var ink := ArenaView.STYLE.ink
	v.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(radius, Color(colors[0], alpha * 0.18))
	v._arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(ink, 0.6 * alpha), 5.0)
	v._arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(colors[0], alpha), 3.0)
	v._arc(Vector2.ZERO, radius * 0.78, 0.0, TAU, 32, Color(colors[1], 0.8 * alpha), 1.5)
	var turn := tick * 0.03
	var line := Color(colors[1], 0.95 * alpha)
	var ticks := 16
	match archetype:
		&"cleric":
			# A sun: a cross of light inside a halo, eight straight rays out to the rim.
			for k in 8:
				var dir := Vector2.from_angle(turn + TAU * k / 8.0)
				v.draw_line(dir * radius * 0.3, dir * radius * (0.74 if k % 2 == 0 else 0.6), line, 2.5 if k % 2 == 0 else 1.5)
			v._arc(Vector2.ZERO, radius * 0.28, 0.0, TAU, 16, line, 2.0)
			_cross(radius * 0.22, turn, line, 0.0)
			ticks = 0
		&"scholar":
			# Lines of glowing script written round the circle and across its heart.
			for k in 24:
				var ang := -turn + TAU * k / 24.0
				var dir := Vector2.from_angle(ang)
				var tall := 0.06 + 0.05 * v._hash(k, 91)
				v.draw_line(dir * radius * 0.82, dir * radius * (0.82 + tall), line, 2.0)
				if k % 3 == 0:
					v.draw_line(dir * radius * 0.86, dir * radius * 0.86 + dir.orthogonal() * radius * 0.05, line, 1.5)
			for row in 3:
				var y := (row - 1) * radius * 0.22
				var half := radius * (0.5 - 0.12 * absf(row - 1))
				var x := -half
				var n := 0
				while x < half:
					var wlen := radius * (0.08 + 0.1 * v._hash(row * 13 + n, 93))
					v.draw_line(Vector2(x, y), Vector2(minf(x + wlen, half), y), line, 2.0)
					x += wlen + radius * 0.05
					n += 1
			ticks = 0
		&"druid":
			# A triple spiral of vines from the heart.
			for k in 3:
				var pts := PackedVector2Array()
				for n in 14:
					var u := n / 13.0
					pts.append(Vector2.from_angle(turn * 2.0 + TAU * k / 3.0 + u * 3.2) * radius * 0.7 * u)
				v.draw_polyline(pts, Color(colors[0], alpha), 4.0)
				v.draw_polyline(pts, line, 1.5)
		&"crusader":
			# A cross pattee, its arms flaring out to the ring.
			for k in 4:
				var dir := Vector2.from_angle(turn + TAU * k / 4.0)
				var o := dir.orthogonal()
				v.draw_colored_polygon(PackedVector2Array([dir * radius * 0.1 + o * radius * 0.06,
					dir * radius * 0.7 + o * radius * 0.2, dir * radius * 0.7 - o * radius * 0.2,
					dir * radius * 0.1 - o * radius * 0.06]), Color(colors[0], 0.6 * alpha))
				v.draw_polyline(PackedVector2Array([dir * radius * 0.1 + o * radius * 0.06,
					dir * radius * 0.7 + o * radius * 0.2, dir * radius * 0.7 - o * radius * 0.2,
					dir * radius * 0.1 - o * radius * 0.06]), line, 1.5)
			ticks = 8
		&"assassin":
			# A crescent moon cupping a four-pointed star.
			var m := Vector2.from_angle(turn) * radius * 0.08
			v._arc(m, radius * 0.55, turn + 0.6, turn + TAU - 0.6, 24, Color(colors[0], alpha), 6.0)
			v._arc(m, radius * 0.55, turn + 0.9, turn + TAU - 0.9, 20, line, 2.0)
			var star := PackedVector2Array()
			for k in 9:
				var rr := radius * (0.32 if k % 2 == 0 else 0.1)
				star.append(Vector2.from_angle(-turn * 2.0 + TAU * k / 8.0) * rr)
			v.draw_polyline(star, line, 2.0)
			ticks = 12
		&"monk":
			# Eight trigrams round a split circle.
			for k in 8:
				var dir := Vector2.from_angle(turn + TAU * k / 8.0)
				var o := dir.orthogonal()
				for bar in 3:
					var d := radius * (0.5 + bar * 0.08)
					var broken := ((k >> bar) & 1) == 1
					var half := radius * 0.09
					if broken:
						v.draw_line(dir * d - o * half, dir * d - o * half * 0.25, line, 2.5)
						v.draw_line(dir * d + o * half * 0.25, dir * d + o * half, line, 2.5)
					else:
						v.draw_line(dir * d - o * half, dir * d + o * half, line, 2.5)
			v._arc(Vector2.ZERO, radius * 0.3, 0.0, TAU, 16, line, 2.0)
			v._arc(Vector2.from_angle(turn) * radius * 0.15, radius * 0.15, turn, turn + PI, 10, line, 2.0)
			v._arc(-Vector2.from_angle(turn) * radius * 0.15, radius * 0.15, turn + PI, turn + TAU, 10, line, 2.0)
			ticks = 0
		&"wizard":
			# The Wizard's five-pointed star, crystal points at its tips.
			var star := PackedVector2Array()
			for k in 6:
				star.append(Vector2.from_angle(-turn * 2.0 + TAU * (k * 2 % 5) / 5.0) * radius * 0.72)
			v.draw_polyline(star, line, 2.0)
			for k in 5:
				v._facet(Vector2.from_angle(-turn * 2.0 + TAU * k / 5.0) * radius * 0.72, 3.5, Color(colors[1], alpha))
		_:
			# Notched runes: a ring of angular marks and a triangle.
			for k in 9:
				var dir := Vector2.from_angle(-turn + TAU * k / 9.0)
				var o := dir.orthogonal()
				var at := dir * radius * 0.6
				v.draw_polyline(PackedVector2Array([at - dir * radius * 0.08, at + o * radius * 0.06,
					at + dir * radius * 0.08]), line, 2.0)
			var tri := PackedVector2Array()
			for k in 4:
				tri.append(Vector2.from_angle(turn * 2.0 + TAU * k / 3.0) * radius * 0.42)
			v.draw_polyline(tri, line, 2.0)
	for k in ticks:
		var dir := Vector2.from_angle(turn + TAU * k / ticks)
		v.draw_line(dir * radius * 0.8, dir * radius * (0.92 if k % 2 == 0 else 0.86), Color(colors[1], alpha), 2.0)
	v.draw_set_transform(Vector2.ZERO)


func _cross(arm: float, turn: float, color: Color, _lift: float) -> void:
	for k in 2:
		var dir := Vector2.from_angle(turn + PI * 0.5 * k)
		v.draw_line(-dir * arm, dir * arm, color, 3.0)


# --- Orb ---

## An orb: a short trail of fading puffs behind it, a soft glow, an inked rim, its body, a hot core
## pushed toward where it flies, a white pinpoint and a glint turning round the rim.
func draw_orb(c: Vector2, along: Vector2, r: float, colors: Array, age: int) -> void:
	for k in range(ORB_TRAIL, 0, -1):
		var u := float(k) / ORB_TRAIL
		var back := c - along * r * ORB_TRAIL_REACH * u + along.orthogonal() * sin(age * 0.5 + k) * r * 0.15
		v._facet(back, r * (1.0 - 0.6 * u), Color(colors[0], 0.5 * (1.0 - u)))
	v._facet(c, r * 1.7, Color(colors[0], 0.22))
	v._facet(c, r + 3.0, ArenaView.STYLE.ink)
	v._facet(c, r, colors[0])
	v._facet(c + along * r * 0.18, r * 0.6, colors[1])
	v._facet(c + along * r * 0.25, r * 0.25, ArenaView.STYLE.flash)
	var spin := age * 0.3
	v._arc(c, r * 0.82, spin, spin + 1.3, 8, Color(colors[1], 0.9), 2.0)


# --- Second beats ---

## A nova's second beat: an inner ring that sets off after the outer one and chases it out.
func draw_nova_echo(feet: Vector2, full: float, since: int, active: int, colors: Array, alpha: float) -> void:
	var lag := float(active) * NOVA_ECHO_LAG
	var u := clampf((float(since + 1) - lag) / maxf(float(active) - lag + 6.0, 1.0), 0.0, 1.0)
	if u <= 0.0:
		return
	v._draw_ring(feet, full * (0.2 + 0.75 * u), colors, alpha * (1.0 - 0.6 * u), 2.0)
	v.draw_set_transform(feet, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._floor_wash(full * (0.2 + 0.75 * u), Color(colors[1], 0.12 * alpha * (1.0 - u)))
	v.draw_set_transform(Vector2.ZERO)


## Remembers a quake so its cracks stay on the floor a moment after the strike has faded.
func note_quake(f: FighterState, full: float, colors: Array, since: int, end: int) -> void:
	var born := v.sim.tick - since
	for m in marks:
		if m.born == born and m.pos == f.pos:
			return
	marks.append({"pos": f.pos, "full": full, "seed": f.action.area_radius, "colors": colors, "born": born,
		"end": end})
	if marks.size() > MAX_MARKS:
		marks.pop_front()


## The quake cracks left on the floor, drawn under the fighters; each takes over when its strike ends and
## fades over QUAKE_LINGER_TICKS.
func draw_marks() -> void:
	var keep: Array = []
	for m in marks:
		var age: int = v.sim.tick - int(m.born)
		var after: int = age - int(m.end)
		if age < 0 or after >= QUAKE_LINGER_TICKS:
			continue
		keep.append(m)
		if after < 0:
			continue
		var alpha := 1.0 - float(after) / QUAKE_LINGER_TICKS
		var feet := v.to_screen(m.pos)
		for k in ArenaView.QUAKE_FISSURES:
			var ang := TAU * k / ArenaView.QUAKE_FISSURES + (v._hash(int(m.seed), k) - 0.5) * 0.6
			var length: float = float(m.full) * (0.7 + 0.3 * v._hash(k, 31))
			var mid := PackedVector2Array()
			var widths := PackedFloat32Array()
			for n in 8:
				var u := n / 7.0
				var bend := ang + (v._hash(k, n + 40) - 0.5) * 0.5 * u
				var dir := Vector2(cos(bend), sin(bend))
				mid.append(v._ground(feet, dir * (length * u + 6.0) + dir.orthogonal() * (v._hash(k, n + 50) - 0.5) * ArenaView.FISSURE_JAG * u))
				widths.append(ArenaView.QUAKE_FISSURE_WIDTH * 0.8 * (1.0 - u * 0.8))
			v._draw_floor_crack(mid, widths, k * 17 + 3, m.colors, alpha)
	marks = keep
