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
const EMBLEM := 84.0
const HANG := 215.0
## Glyph pieces: rays, arrows, runes, chains.
const RAYS := 8
const ARROWS := 8
const RUNES := 6
const CHAINS := 8
const WING_SPAN := 96.0
const FLAMES := 8
## Falling star: the height it falls from and its size.
const STAR_HEIGHT := 190.0
const STAR_SIZE := 80.0
## Planted sword.
const SWORD_LENGTH := 150.0
const SWORD_AHEAD := 26.0
## Where emblems hang: the bell's lip over the feet, the drop shadow's width (share of the emblem), the cross's spin
## per tick, the temple log's height, its rope length (share of the emblem) and how dark it is.
const BELL_LIP := 120.0
## Glow plate under the burst (share of the reach), floor wave band and rise, the dawn disc.
const GLOW_SHARE := 0.75
const WAVE_BAND := 12.0
const WAVE_RISE := 6.0
const DAWN_R := 46.0
const DAWN_HEIGHT := 120.0
const WALL_HEIGHT := 70.0
const SWORD_FLAMES := 6
const SHADOW_SIZE := 0.9
const CROSS_TURN := 0.03
## How much lighter the rays' cross is than the faith gold.
const CROSS_BRIGHT := 0.3
## The floor chains: reach, fan (radians), links, link size.
const CHAIN_REACH := 130.0
const CHAIN_FAN := 0.5
const CHAIN_LINKS := 8
const CHAIN_RISE := 110.0
const CHAIN_LINK := 21.0
const BELL_PERCH_HOVER := 40.0
## An emblem on its perch stands this share of the hit's radius to the side and is at most this share of it wide.
const PERCH_SHARE := 0.55
const PERCH_SIZE_SHARE := 1.1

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
	&"vow_of_the_martyr_answer": {"form": &"sword"},
	&"falling_star": {"form": &"star"},
	&"judgment_bell": {"form": &"bell", "big": 1.3},
	&"temple_bell": {"form": &"temple", "big": 0.9},
	&"chains_of_light": {"form": &"chains"},
}


func after_ticks() -> int:
	return AFTER_TICKS


## The perch's emblem size and its distance to the side, kept inside the hit.
func _perch_size(run: Dictionary, size: float) -> float:
	return minf(size, _reach(run) * PERCH_SIZE_SHARE)


func _perch_side(run: Dictionary) -> float:
	return minf(PERCH_SIDE, _reach(run) * PERCH_SHARE)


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
		floor_ring(c, r * GATHER_RING * g, colors, al * g * 0.8, 3.0)
		wash(c, r * GATHER_RING * g, Color(colors[0], 0.2 * al * g))
		return
	var a := al * fade
	wash(c, r * u, Color(colors[0], 0.28 * a))
	floor_oval(c, r * GLOW_SHARE * u, colors, a * 0.8)
	floor_wave(c, r * u, WAVE_BAND, WAVE_RISE, Color(colors[0], 1.0), a)
	floor_ring(c, r * u, colors, a, 6.0)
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
			floor_ring(c, r * 0.6 * u, colors, a, 3.0)
			var d := Vector2(1, -1).normalized()
			floor_crack(PackedVector2Array([ground(c, -d * r * 0.8 * u), ground(c, d * r * 0.8 * u)]), 7.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
			floor_ring(c, r * 0.3 * (1.0 - 0.5 * u) + r * 0.2, colors, a * 0.6, 2.0)
			floor_wave(c, r * 0.6 * u, WAVE_BAND, WAVE_RISE, Color(colors[1], 1.0), a)
		&"runes":
			for k in RUNES:
				var ang := TAU * k / RUNES + tick() * 0.01
				var at := ground(c, Vector2.from_angle(ang) * r * 0.78 * u)
				var s := 12.0 * (1.0 + 0.3 * sin(tick() * 0.3 + k))
				floor_crack(PackedVector2Array([at + Vector2(-s, s * 0.3), at + Vector2(0, -s * 0.4), at + Vector2(s, s * 0.3), at + Vector2(0, s * 0.5), at + Vector2(-s, s * 0.3)]),
					4.0, FLOOR_POLY_RISE, Color(colors[1], 1.0), a, 0.6)
		&"wings", &"flamewings":
			floor_ring(c, r * 0.55 * u, colors, a * 0.7, 2.0)
		&"sword":
			floor_ring(c, r * 0.8 * u, colors, a, 3.0)
			floor_ring(c, r * 0.62 * u, colors, a * 0.7, 3.0)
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
	var pulse := sin(tick() * 0.45)
	# Emblems hang over the caster: a drop shadow on the floor under each (the wings, sword, star, chains and
	# the temple bell cast their own).
	if form in [&"sun", &"heart", &"bell"]:
		drop_shadow(c, HANG, s * SHADOW_SIZE, a)
	else:
		shadow(c + Vector2(0, -2), 14.0 * life, a * 0.8)
	match form:
		&"rays":
			var cp := perch(c, -1.0, _perch_size(run, s * 1.5), colors, a, PERCH_HOVER, _perch_side(run))
			cross(cp, _perch_size(run, s * 1.5), [Color(colors[0]).lightened(CROSS_BRIGHT), Color(colors[1]).lightened(CROSS_BRIGHT)], a, tick() * CROSS_TURN)
		&"sun":
			sun(at, s * 0.5, 12, 1.8, colors, a, tick() * 0.04)
		&"heart":
			heart(at + Vector2(0, 14.0), s * (0.7 + 0.12 * pulse), colors, a)
		&"arrows":
			var pp := perch(c, -1.0, _perch_size(run, s * 1.3), colors, a, PERCH_HOVER, _perch_side(run))
			palm(pp, _perch_size(run, s * 1.4), -PI * 0.5, colors, a)
		&"hush":
			var lp := perch(c, -1.0, _perch_size(run, s * 1.2), colors, a, PERCH_HOVER, _perch_side(run))
			lock(lp, _perch_size(run, s * 1.05), colors, a)
		&"runes":
			seal_walls(c, r * 0.7 * maxf(u, 0.4), WALL_HEIGHT, colors, a, PI, TAU)
			var hp := perch(c, -1.0, _perch_size(run, s * 1.3), colors, a, PERCH_HOVER, _perch_side(run))
			_hourglass(hp, _perch_size(run, s * 1.3), colors, a)
		&"wings":
			_wings(run, c, s, false, colors, a, g, u)
		&"flamewings":
			_dawn(c, s, colors, a, g, u)
		&"sword":
			_sword(run, c, colors, a)
		&"star":
			_star(run, c, colors, al, u, g)
		&"bell":
			var swing := 0.35 * sin(tick() * 0.5) * (1.0 if u >= 0.0 else g)
			var bh := s * 0.9
			bell(c - Vector2(0, BELL_LIP + bh), bh, colors, a, swing)
		&"temple":
			_temple(run, c, s, colors, a, g, u)
		&"chains":
			# Three chains of light lying along the floor, fanned toward the foe, each ending in a shackle ring.
			var fwd := screen_dir(int(run.facing))
			var len := CHAIN_REACH * ease_out(maxf(g, 0.2))
			for k in 3:
				var d := fwd.rotated((k - 1) * CHAIN_FAN)
				var end := c + d * len
				light_pool(end, 40.0, colors[0], a * 0.7)
				chain(c + d * 14.0, end, colors, a, CHAIN_LINKS, CHAIN_LINK)
				# The chain's end rises out of the floor: standing links in a shaft of light, a bold shackle ring at its foot.
				column(end, CHAIN_RISE * ease_out(maxf(g, 0.2)), CHAIN_LINK * 1.6, colors, a * 0.5)
				for q in 3:
					solid_loop(end - Vector2(0, CHAIN_LINK * (0.8 + 1.3 * q)), CHAIN_LINK * 0.8, CHAIN_LINK * 0.5, PI * 0.5 * (q % 2), 7.0, Color(colors[1 if q % 2 == 0 else 0], 1.0), a)
				solid_loop(end, CHAIN_LINK * 1.7, CHAIN_LINK * 1.7 * ArenaView.Y_SCALE, 0.0, 8.0, Color(colors[1], 1.0), a)


## A standing hourglass `h` tall: two glass cones nose to nose between a lit cap and a base, sand in the lower bulb.
func _hourglass(c: Vector2, h: float, colors: Array, a: float) -> void:
	var hw := h * 0.3
	var top := c - Vector2(0, h * 0.5)
	var bot := c + Vector2(0, h * 0.5)
	var base := Color(colors[0], 1.0)
	var glass := PackedVector2Array([top + Vector2(-hw, 0), top + Vector2(hw, 0), c + Vector2(h * 0.04, 0), bot + Vector2(hw, 0), bot + Vector2(-hw, 0), c + Vector2(-h * 0.04, 0)])
	thick(glass, side_vec(h * 0.12), base.lerp(Color(1, 1, 1), 0.25), a * 0.95, 2.5, true)
	var sand := PackedVector2Array([bot + Vector2(-hw * 0.8, -2), bot + Vector2(hw * 0.8, -2), bot + Vector2(0, -h * 0.28)])
	v.draw_colored_polygon(sand, Color(colors[1], 0.95 * a))
	v.draw_line(c, c + Vector2(0, h * 0.2), Color(colors[1], a), 2.0)
	for end in [top, bot]:
		solid_box(end + Vector2(0, 5.0), hw * 2.5, h * 0.16, 9.0, Color(colors[1], 1.0), a)


## The temple bell, hung high, and its striker log swung against it on two ropes.
func _temple(run: Dictionary, c: Vector2, s: float, colors: Array, a: float, g: float, u: float) -> void:
	# The bell hangs on its perch beside the caster and rings: it swings, and sound waves (loops) ring out from it.
	var bh := _perch_size(run, s * 1.05)
	var at := perch(c, -1.0, bh, colors, a, BELL_PERCH_HOVER, _perch_side(run))
	var ring := since_peak_u(g, u)
	var swing := 0.3 * sin(tick() * 0.6) * ring
	bell(at - Vector2(0, bh * 0.5), bh, colors, a, swing)
	for k in 3:
		var t := fmod(tick() * 0.04 + float(k) / 3.0, 1.0) * ring
		halo(at + Vector2(0, bh * 0.2), bh * (0.6 + 0.9 * t), colors, a * (1.0 - t) * 0.8, 0.5, 5.0)


## 0..1 how hard the temple bell rings: building in the gather, full once it strikes.
func since_peak_u(g: float, u: float) -> float:
	return ease_out(g) if u < 0.0 else 1.0


## The dawn: a sun disc behind and over the caster with a fan of rays rising from the shoulders.
func _dawn(c: Vector2, s: float, colors: Array, a: float, g: float, u: float) -> void:
	var open := ease_out(g) if u < 0.0 else 1.0
	var at := c - Vector2(0, DAWN_HEIGHT)
	drop_shadow(c, DAWN_HEIGHT, s * 0.8, a)
	for k in 7:
		var ang := PI * (1.08 + 0.84 * float(k) / 6.0)
		var d := Vector2.from_angle(ang)
		solid_blade(at + d * DAWN_R * 0.7, at + d * DAWN_R * (1.8 + 0.5 * (k % 2)) * open, DAWN_R * 0.36, Color(colors[0], 1.0), a)
	solid_ball(at, DAWN_R * open, Color(colors[1], 1.0), a)
	solid_ball(at + light_dir() * DAWN_R * 0.12, DAWN_R * 0.6 * open, Color(colors[0].lightened(0.3), 1.0), a, false)


func _wings(run: Dictionary, c: Vector2, _s: float, fire: bool, colors: Array, a: float, g: float, u: float) -> void:
	var open := ease_out(g) if u < 0.0 else 1.0
	var root := c - Vector2(0, 54.0)
	var dir := screen_dir(int(run.facing))
	drop_shadow(c, 54.0, WING_SPAN * 0.6, a)
	for side in [-1.0, 1.0]:
		wing(root, side, WING_SPAN * (0.6 + 0.4 * open), open, 0.1 * sin(tick() * 0.3), colors, a, 6, dir)
	if fire:
		for k in count(FLAMES):
			var d := (float(k) / FLAMES - 0.5) * 2.0
			flame(root + Vector2(d * WING_SPAN * 0.8, 24.0 - absf(d) * 24.0), 28.0, colors, a, k)


func _sword(run: Dictionary, c: Vector2, colors: Array, a: float) -> void:
	var foot := c + screen_dir(int(run.facing)) * SWORD_AHEAD
	var drop := ease_in(clampf(gather(run) * 1.5, 0.0, 1.0))
	var top := foot - Vector2(0, SWORD_LENGTH * drop)
	var guard := top + Vector2(0, 14.0 * drop)
	contact_shadow(foot, 16.0, a)
	cast(foot, 12.0, SWORD_LENGTH * drop, a)
	for k in SWORD_FLAMES:
		var ang := TAU * k / SWORD_FLAMES + tick() * 0.03
		tongue(foot + Vector2(cos(ang) * 30.0, sin(ang) * 30.0 * ArenaView.Y_SCALE), 38.0 * drop, 22.0, colors, a * 0.9, k)
	solid_blade(guard, foot, 24.0, Color(style().bone, 1.0), a)
	solid_box(guard + Vector2(0, 3.0), 56.0, 14.0, 12.0, Color(colors[0], 1.0), a)
	solid_post(guard - Vector2(0, 4.0), 18.0, 6.0, Color(colors[1], 1.0), a)
	solid_ball(top - Vector2(0, 16.0), 6.0, Color(colors[0], 1.0), a)
	if (run.action as ActionData).id != (run.head as ActionData).id:
		# The answer: a crash of light across the front, a turned plane in the facing.
		var d := screen_dir(int(run.facing))
		inked_thick(lune(c + d * 30.0 - Vector2(0, 30.0), 56.0, d, 0.3), Color(colors[1], 0.8 * a), 3.0)


func _star(run: Dictionary, c: Vector2, colors: Array, al: float, u: float, g: float) -> void:
	var fall := g if u < 0.0 else 1.0
	var height := lerpf(STAR_HEIGHT, 20.0, ease_in(fall))
	var at := c - Vector2(0, height)
	var a := al * (1.0 if u < 0.0 else _fade(run))
	drop_shadow(c, height, STAR_SIZE * (1.4 - 0.6 * ease_in(fall)), a)
	var tail := Vector2(46.0, -90.0) * (1.0 - 0.5 * fall)
	solid_blade(at + tail, at, STAR_SIZE * 0.9, Color(colors[0].darkened(0.3), 0.9), a)
	solid_blade(at + tail * 0.8, at, STAR_SIZE * 0.55, Color(colors[0], 1.0), a)
	solid_blade(at + tail * 0.5, at, STAR_SIZE * 0.3, Color(colors[1], 1.0), a)
	solid_rock(at, STAR_SIZE * 0.45, 3, Color(colors[0], 1.0), a)
	sun(at, STAR_SIZE * 0.3, 5, 2.4, colors, a, tick() * 0.1)
