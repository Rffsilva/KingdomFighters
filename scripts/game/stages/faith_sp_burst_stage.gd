extends "res://scripts/game/stages/faith_parts.gd"
## The Cleric's and Crusader's bursts round the caster (Special motif, 2026-11-13), the small cousins of the
## faith Supers: a ring runs out to the true reach with a floor glyph in it and an emblem stands over the
## caster. One class, one shape per Skill: cross rays, a sun, a heart, outward arrows, a slashed ring (hush),
## runes, great wings, wings of fire, a planted sword and its answer, a falling star, a struck bell, a bell
## and its striker log, and chains that drag in.
## Perspective: the ring, glyphs and chains on the floor; wings, bell, heart, sun and star in the air over the
## caster's shadow; the planted sword stands on its foot.

const LOOK := &"faith_sp_burst"
const AFTER_TICKS := 40
## The ring runs out in this many ticks and fades over the next ones; the gather's ring (share of the reach).
const BURST_TICKS := 8
const FADE_TICKS := 26
const GATHER_RING := 0.4
const FALLBACK_REACH := 60.0
## Emblems: size, height over the feet.
const EMBLEM := 66.0
const HANG := 112.0
## Glyph pieces: rays, arrows, runes, chains.
const RAYS := 8
const ARROWS := 8
const RUNES := 6
const CHAINS := 8
const WING_SPAN := 96.0
const FLAMES := 8
## Falling star: the height it falls from and its size.
const STAR_HEIGHT := 190.0
const STAR_SIZE := 51.0
## Planted sword.
const SWORD_LENGTH := 105.0
const SWORD_AHEAD := 26.0

## Per Special: form, and how big its emblem is next to the usual.
const VARIANTS := {
	&"mending_benediction": {"form": &"rays"},
	&"miracle": {"form": &"sun", "big": 1.4},
	&"sacred_heart": {"form": &"heart"},
	&"sacred_rebuke": {"form": &"arrows"},
	&"vow_of_silence": {"form": &"hush"},
	&"warding_word": {"form": &"runes"},
	&"wings_of_mercy": {"form": &"wings"},
	&"avatar_of_dawn": {"form": &"flamewings", "big": 1.2},
	&"vow_of_the_martyr": {"form": &"sword"},
	&"falling_star": {"form": &"star"},
	&"judgment_bell": {"form": &"bell", "big": 1.3},
	&"temple_bell": {"form": &"temple", "big": 0.9},
	&"chains_of_light": {"form": &"chains"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"rays")


func _big(run: Dictionary) -> float:
	return float(variant(run, VARIANTS).get("big", 1.0))


func _reach(run: Dictionary) -> float:
	var r := float(run.reach)
	if r <= 0.0:
		r = float((run.head as ActionData).area_radius)
	return r if r > 0.0 else FALLBACK_REACH


## 0..1 the ring's run out; negative before the peak.
func _u(run: Dictionary) -> float:
	var age := since_peak(run)
	return ease_out(float(age) / BURST_TICKS) if age >= 0 else -1.0


func _fade(run: Dictionary) -> float:
	var age := since_peak(run)
	if age < 0:
		return 1.0
	return clampf(1.0 - float(age - BURST_TICKS) / FADE_TICKS, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := feet_of(run)
	var r := _reach(run)
	var form := _form(run)
	var u := _u(run)
	var fade := _fade(run)
	if u < 0.0:
		var g := gather(run)
		floor_arc(c, r * GATHER_RING * g, 0.0, TAU, Color(colors[1], 0.6 * al * g), 2.0, 2.0)
		wash(c, r * GATHER_RING * g, Color(colors[0], 0.2 * al * g))
		return
	var a := al * fade
	wash(c, r * u, Color(colors[0], 0.28 * a))
	floor_ring(c, r * u, colors, a, 5.0)
	match form:
		&"rays":
			for k in RAYS:
				var d := Vector2.from_angle(TAU * k / RAYS + PI / RAYS)
				floor_poly(c, PackedVector2Array([d * r * 0.2 * u, d.rotated(0.18) * r * 0.62 * u, d * r * 0.95 * u, d.rotated(-0.18) * r * 0.62 * u]),
					Color(colors[0], 0.5 * a), 2.0)
		&"sun":
			for k in RAYS * 2:
				var d := Vector2.from_angle(TAU * k / (RAYS * 2) + tick() * 0.01)
				floor_poly(c, PackedVector2Array([d.rotated(-0.1) * r * 0.3, d * r * (0.95 if k % 2 == 0 else 0.7) * u, d.rotated(0.1) * r * 0.3]),
					Color(colors[0], 0.45 * a), 2.0)
		&"heart":
			floor_ring(c, r * 0.5 * u, colors, a * 0.8, 3.0)
			floor_ring(c, r * 0.25 * (1.0 + 0.2 * sin(tick() * 0.4)), colors, a * 0.8, 3.0)
		&"arrows":
			for k in ARROWS:
				var d := Vector2.from_angle(TAU * k / ARROWS)
				var tip := d * r * 0.9 * u
				var base := d * r * 0.55 * u
				floor_poly(c, PackedVector2Array([tip, base + d.orthogonal() * 12.0, base * 0.9, base - d.orthogonal() * 12.0]),
					Color(colors[0], 0.6 * a), 2.5)
		&"hush":
			floor_arc(c, r * 0.6 * u, 0.0, TAU, Color(colors[1], 0.9 * a), 3.0)
			var d := Vector2(1, -1).normalized()
			band_line(ground(c, -d * r * 0.8 * u), ground(c, d * r * 0.8 * u), Color(colors[1], a), 6.0)
			floor_arc(c, r * 0.3 * (1.0 - 0.5 * u) + r * 0.2, 0.0, TAU, Color(colors[0], 0.5 * a), 2.0)
		&"runes":
			for k in RUNES:
				var ang := TAU * k / RUNES + tick() * 0.01
				var at := ground(c, Vector2.from_angle(ang) * r * 0.78 * u)
				var s := 12.0 * (1.0 + 0.3 * sin(tick() * 0.3 + k))
				band_polyline(PackedVector2Array([at + Vector2(-s, s * 0.3), at + Vector2(0, -s * 0.4), at + Vector2(s, s * 0.3), at + Vector2(0, s * 0.5), at + Vector2(-s, s * 0.3)]),
					Color(colors[1], a), 3.0)
		&"wings", &"flamewings":
			floor_arc(c, r * 0.55 * u, 0.0, TAU, Color(colors[1], 0.7 * a), 2.0, 2.0)
		&"sword":
			floor_arc(c, r * 0.8 * u, 0.0, TAU, Color(colors[1], 0.8 * a), 3.0)
			floor_arc(c, r * 0.62 * u, 0.0, TAU, Color(colors[0], 0.6 * a), 3.0)
		&"star":
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(Vector2.from_angle(TAU * k / 10.0 - PI * 0.5) * r * (0.9 if k % 2 == 0 else 0.4) * u)
			floor_poly(c, pts, Color(colors[0], 0.45 * a), 3.0)
		&"bell", &"temple":
			floor_ring(c, r * 0.6 * u, colors, a * 0.8, 3.0)
			if form == &"bell":
				floor_ring(c, r * 0.3 * u, colors, a * 0.8, 3.0)
		&"chains":
			var pull := 1.0 - u * 0.75
			for k in CHAINS:
				var d := Vector2.from_angle(TAU * k / CHAINS)
				chain(ground(c, d * r * pull), ground(c, d * r * 0.2), colors, a, 5, 7.0)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := feet_of(run)
	var u := _u(run)
	var form := _form(run)
	var g := gather(run)
	var life := ease_out(g) if u < 0.0 else _fade(run)
	if life <= 0.01:
		return
	var a := al * life
	var s := EMBLEM * _big(run) * (0.5 + 0.5 * ease_out(g))
	var at := c - Vector2(0, HANG)
	var r := _reach(run)
	shadow(c + Vector2(0, -2), 14.0 * life, a * 0.8)
	match form:
		&"rays":
			cross(at, s * 1.3, colors, a)
		&"sun":
			sun(at, s * 0.5, 12, 1.8, colors, a, tick() * 0.04)
		&"heart":
			heart(at + Vector2(0, 34.0), s * (0.6 + 0.12 * sin(tick() * 0.45)), colors, a)
		&"arrows":
			palm(at + Vector2(0, 44.0), s * 1.1, -PI * 0.5 + 0.0, colors, a)
		&"hush":
			halo(at + Vector2(0, 30.0), s * 0.5, colors, a, 0.35, 3.0)
			band_line(at + Vector2(-s * 0.3, 30.0), at + Vector2(s * 0.3, 30.0), Color(colors[1], a), 5.0)
		&"runes":
			cross(at, s, colors, a, tick() * 0.0, 1.0, 0.4)
		&"wings", &"flamewings":
			_wings(c, s, form == &"flamewings", colors, a, g, u)
		&"sword":
			_sword(run, c, colors, a)
		&"star":
			_star(run, c, colors, al, u, g)
		&"bell":
			var swing := 0.35 * sin(tick() * 0.5) * (1.0 if u >= 0.0 else g)
			bell(at - Vector2(0, 16.0), s * 0.9, colors, a, swing)
		&"temple":
			var strike := ease_out(g) if u < 0.0 else 1.0
			bell(at - Vector2(0, 12.0), s * 0.75, colors, a, 0.0)
			var log_x := lerpf(-s * 1.6, -s * 0.5, strike)
			band_line(at + Vector2(log_x - s * 0.6, s * 0.5), at + Vector2(log_x + s * 0.5, s * 0.5), Color(colors[0], a), 9.0)
			band_line(at + Vector2(log_x - s * 0.1, s * 0.5), at + Vector2(log_x - s * 0.1, -s * 0.45), Color(colors[1], a), 2.0, 1.0, 0.5)
		&"chains":
			for k in 3:
				chain(at + Vector2(-s * 0.5, 40.0 - 22.0 * k), at + Vector2(s * 0.5, 40.0 - 22.0 * k), colors, a, 4, 8.0)


func _wings(c: Vector2, s: float, fire: bool, colors: Array, a: float, g: float, u: float) -> void:
	var open := ease_out(g) if u < 0.0 else 1.0
	var root := c - Vector2(0, 54.0)
	for side in [-1.0, 1.0]:
		wing(root, side, WING_SPAN * (0.6 + 0.4 * open), open, 0.1 * sin(tick() * 0.3), colors, a, 6)
	if fire:
		for k in count(FLAMES):
			var d := (float(k) / FLAMES - 0.5) * 2.0
			flame(root + Vector2(d * WING_SPAN * 0.8, 24.0 - absf(d) * 24.0), 28.0, colors, a, k)


func _sword(run: Dictionary, c: Vector2, colors: Array, a: float) -> void:
	var foot := c + screen_dir(int(run.facing)) * SWORD_AHEAD
	var drop := ease_in(clampf(gather(run) * 1.5, 0.0, 1.0))
	var top := foot - Vector2(0, SWORD_LENGTH * drop)
	contact_shadow(foot, 12.0, a)
	band_line(foot, top, Color(ArenaView.STYLE.bone, a), 7.0, 3.0)
	band_line(top + Vector2(-16, 14.0 * drop), top + Vector2(16, 14.0 * drop), Color(colors[0], a), 6.0)
	if (run.action as ActionData).id != (run.head as ActionData).id:
		# The answer: a crash of light across the front.
		var d := screen_dir(int(run.facing))
		inked(lune(c + d * 30.0 - Vector2(0, 30.0), 56.0, d, 0.3), Color(colors[1], 0.8 * a), 3.0)


func _star(run: Dictionary, c: Vector2, colors: Array, al: float, u: float, g: float) -> void:
	var fall := g if u < 0.0 else 1.0
	var at := c - Vector2(0, lerpf(STAR_HEIGHT, 20.0, ease_in(fall)))
	var a := al * (1.0 if u < 0.0 else _fade(run) )
	band_line(at, at + Vector2(46.0, -90.0) * (1.0 - 0.5 * fall), Color(colors[1], 0.6 * a), 6.0)
	star(at, STAR_SIZE, 5, Color(colors[0], a), Color(colors[1], a), tick() * 0.1)
