extends "res://scripts/game/stages/wild_parts.gd"
## The thunder Supers (Thunder God, Mantra of the Thunder King). God: a ring of thunder drums rises behind the
## caster's head; struck, each drum sends a bolt down onto the floor at the reach, then the ring hangs on as the
## god's halo, sparks crawling round it. Mantra: a ring of mantra glyphs turns on the floor at the spot ahead,
## closing in, a storm cloud gathers over it (its shadow on the glyphs) and a great bolt falls; a burnt circle
## stays.

const LOOK := &"wild_thunder"
const AFTER_TICKS := 110
## The drum ring: drums, its radius (px), the height of its centre over the feet, a drum's size.
const DRUMS := 8
const RING_R := 70.0
const RING_HEIGHT := 92.0
const DRUM := 17.0
## Bolts a drum throws down on the strike, ticks one lives.
const BOLT_TICKS := 10
## The links between the drums: ticks a jag holds, widths (px), glow and crossing-link opacity.
const LINK_HOLD := 3
const LINK_W := 2.5
const LINK_GLOW_W := 8.0
const LINK_GLOW_ALPHA := 0.4
const LINK_CROSS_ALPHA := 0.7
## Drum look: lightening toward white, halo size (x drum) and alpha; bolt glow / mid / core widths, flash pool and flash ball (px).
const DRUM_BRIGHT := 0.35
const DRUM_HALO := 1.9
const DRUM_HALO_ALPHA := 0.28
const BOLT_GLOW_ALPHA := 0.5
const BOLT_GLOW_W := 16.0
const BOLT_MID_W := 8.0
const BOLT_CORE_W := 3.5
const BOLT_POOL := 34.0
const BOLT_FLASH := 9.0
## The mantra: glyphs on the ring, its radius (px), the cloud's height and puffs, the bolt's width.
const GLYPHS := 10
const MANTRA_R := 80.0
const CLOUD_HEIGHT := 210.0
const CLOUD_PUFFS := 10
const BOLT_W := 9.0
## The cloud holds this many ticks after the strike and clears over the next; its grey leans this far toward the colour.
const CLOUD_HOLD := 10
const CLOUD_CLEAR := 20.0
const CLOUD_TINT := 0.35


func after_ticks() -> int:
	return AFTER_TICKS


## The mantra's ring: the true radius of what it hits (never more than MANTRA_R); the storm cloud over it shrinks the
## same way, to where its width (CLOUD_WIDE px, a puff and its spread) stays within the hit plus CLOUD_PAD.
const CLOUD_WIDE := 96.0
const CLOUD_PAD := 30.0
func _mr(run: Dictionary, g: float) -> float:
	return minf(MANTRA_R * g, hit_radius(run, MANTRA_R * g))


func _cs(run: Dictionary) -> float:
	return minf(1.0, (hit_radius(run, CLOUD_WIDE) + CLOUD_PAD) / CLOUD_WIDE)


## The spot ahead the mantra's bolt falls on (the projectile's, or its spawn distance ahead).
func _spot(run: Dictionary) -> Vector2:
	for p in run_projectiles(run):
		return to_screen(p.pos)
	if run.has("spot"):
		return run.spot
	var a: ActionData = run.action
	var ahead := float(a.projectile.spawn_distance) if a.projectile != null else 140.0
	return to_screen(run.origin) + screen_dir(int(run.facing)) * ahead


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var since := since_active(run)
	if mode(run) == &"god":
		var reach := float(run.reach)
		wash(feet, reach, Color(colors[0], 0.16 * al))
		reach_ring(feet, run, al)
		shadow(feet, RING_R * 0.6 * g, al * 0.6)
		if since >= 0 and since < BOLT_TICKS + 8:
			for k in DRUMS:
				var spot := ground(feet, Vector2.from_angle(TAU * k / DRUMS + 0.2) * reach * 0.9)
				var u := clampf(float(since) / (BOLT_TICKS + 8), 0.0, 1.0)
				floor_ring(spot, 30.0 * g * ease_out(u), Color(colors[0], al * (1.0 - u)), 4.0)
			if since == 0:
				light(feet, reach * 2.2, colors[0])
		# The drum ring stands behind the caster: under its body while it runs.
		_drums(run, feet, al)
		return
	# The mantra's ring at the spot, closing in through the startup.
	var spot := _spot(run)
	run.spot = spot
	var close := ease_out(startup_share(run))
	var r := _mr(run, g) * (1.2 - 0.2 * close)
	wash(spot, r, Color(colors[0], 0.2 * al))
	floor_plate(spot, r, r * ArenaView.Y_SCALE, 3.0, Color(colors[0].darkened(0.3), 0.6), al)
	floor_wave(spot, r, 6.0, 3.0, colors[0], al)
	floor_ring(spot, r * 0.62, Color(colors[1], 0.8 * al), 2.0)
	for k in GLYPHS:
		var ang := TAU * k / GLYPHS + tick() * 0.04
		rune(ground(spot, Vector2.from_angle(ang) * r * 0.81), 16.0 * g, int(run.seed) + k, colors[0], al, true)
	shadow(spot, minf(60.0 * g, r) * close, al * 0.7)
	if since >= 0:
		var u := clampf(float(since) / 18.0, 0.0, 1.0)
		floor_ring(spot, r * 1.2 * ease_out(u), Color(colors[0], al * (1.0 - u)), 5.0)
		cracks(spot, r, 6, int(run.seed), colors[1], al, ease_out(u * 2.0))
		if since == 0:
			light(spot, r * 3.0, colors[0])


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	if mode(run) == &"god":
		pass
	else:
		_storm(run, al)


func _drums(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var c := feet - Vector2(0, RING_HEIGHT * g * (0.4 + 0.6 * rise))
	var since := since_active(run) if int(run.ended) < 0 else 99
	# The ring the drums hang on, standing behind the head (its lower half hidden behind the body by its height).
	solid_loop(c, RING_R * g * rise, RING_R * g * rise * 0.6, 0.0, 8.0, colors[0], al)
	for k in DRUMS:
		var ang := TAU * k / DRUMS - PI * 0.5 + tick() * 0.01
		var d := c + Vector2.from_angle(ang) * RING_R * g * rise
		var s := DRUM * g * rise
		# A drum: a glowing blue barrel (halo behind it, lit skin, a bright head), three sparks on it.
		var skin: Color = colors[0].lerp(Color.WHITE, DRUM_BRIGHT)
		var charge := 1.0 if since >= 0 else 0.5 + 0.5 * rise
		v.draw_circle(d, s * DRUM_HALO, Color(colors[0], DRUM_HALO_ALPHA * al * charge))
		v.draw_circle(d, s * DRUM_HALO * 0.6, Color(colors[1], DRUM_HALO_ALPHA * al * charge))
		drop_shadow(Vector2(d.x, feet.y), RING_HEIGHT * g, s * 1.1, al * 0.6)
		var dprof := [Vector2(s * 0.85, 0.0), Vector2(s, s * 0.18), Vector2(s, s * 0.6), Vector2(s * 0.85, s * 0.8)]
		solid_lathe(d + Vector2(0, s * 0.4), dprof, skin, al, Vector2.ZERO, 0.25, false, true)
		v.draw_arc(d + Vector2(0, -s * 0.4), s * 0.85, 0.0, TAU, 14, Color(colors[1], 0.9 * al), 2.0)
		for n in 3:
			var at := d + Vector2(0, -s * 0.4) + Vector2.from_angle(TAU * n / 3.0 + tick() * 0.1) * Vector2(s * 0.4, s * 0.2)
			solid_ball(at, maxf(s * 0.2, 2.5), Color.WHITE, al, false)
		if since >= 0 and since < BOLT_TICKS:
			var spot := ground(feet, Vector2.from_angle(TAU * k / DRUMS + 0.2) * float(run.reach) * 0.9)
			var seed := tick() + k
			bolt(d, spot, Color(colors[0], BOLT_GLOW_ALPHA * al), BOLT_GLOW_W, seed + 11)
			bolt(d, spot, Color(colors[0].lerp(Color.WHITE, 0.4), al), BOLT_MID_W, seed)
			bolt(d, spot, Color(Color.WHITE, al), BOLT_CORE_W, seed)
			light_pool(spot, BOLT_POOL * g, colors[1], al)
			v.draw_circle(spot - Vector2(0, 4.0), BOLT_FLASH * g, Color(Color.WHITE, 0.7 * al))
	# Arcing lightning links between the drums: each to its neighbour and every other one across the ring.
	if rise > 0.5 and since >= 0:
		var flick := tick() / LINK_HOLD
		for k in DRUMS:
			var a0 := TAU * k / DRUMS - PI * 0.5 + tick() * 0.01
			var a1 := TAU * (k + 1) / DRUMS - PI * 0.5 + tick() * 0.01
			var p0 := c + Vector2.from_angle(a0) * RING_R * g * rise
			var p1 := c + Vector2.from_angle(a1) * RING_R * g * rise
			bolt(p0, p1, Color(colors[0], LINK_GLOW_ALPHA * al), LINK_GLOW_W, flick * 7 + k)
			bolt(p0, p1, Color(Color.WHITE, al), LINK_W, flick * 7 + k)
			if k % 2 == 0:
				var p2 := c + Vector2.from_angle(a0 + PI) * RING_R * g * rise
				bolt(p0, p2, Color(colors[1], LINK_CROSS_ALPHA * al), LINK_W, flick * 5 + k)
	if since >= BOLT_TICKS:
		# Sparks crawling round the halo.
		for n in count(4):
			var ang := tick() * 0.2 + TAU * n / 4.0
			var p := c + Vector2.from_angle(ang) * RING_R * g
			bolt(p, p + Vector2.from_angle(ang + 1.2) * 26.0 * g, Color(colors[1], al), 2.0, tick() + n)


func _storm(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var cs := _cs(run)
	var spot: Vector2 = run.get("spot", _spot(run))
	var gather := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else 99
	var clear := clampf(float(since - CLOUD_HOLD) / CLOUD_CLEAR, 0.0, 1.0)
	var fade := al * (1.0 - clampf(float(since_end(run)) / 20.0, 0.0, 1.0)) * (1.0 - clear)
	var top := spot - Vector2(0, CLOUD_HEIGHT * g)
	# A storm cloud: a dark flat base, a ring of big grey puffs and a second, lighter row stacked on them, lit on top.
	if fade > 0.02:
		v.draw_colored_polygon(ellipse_pts(top + Vector2(0, 6.0), 84.0 * g * cs * gather, 16), Color(style().ink, 0.45 * fade))
		var low: Color = style().stone_light.lerp(colors[0], CLOUD_TINT).lightened(0.15)
		for n in count(CLOUD_PUFFS):
			var ang := TAU * n / CLOUD_PUFFS
			var pc := top + Vector2(cos(ang) * 64.0 * g * cs * gather, sin(ang) * 20.0 * g * cs * gather)
			drop_shadow(Vector2(pc.x, spot.y), CLOUD_HEIGHT * g, 22.0 * g * cs * gather, fade * 0.5)
			solid_ball(pc, 32.0 * g * cs * gather, low, 0.95 * fade)
		for n in count(CLOUD_PUFFS - 2):
			var ang2 := TAU * (n + 0.5) / (CLOUD_PUFFS - 2)
			var pc2 := top + Vector2(cos(ang2) * 40.0 * g * cs * gather, sin(ang2) * 12.0 * g * cs * gather - 18.0 * g * gather)
			solid_ball(pc2, 30.0 * g * cs * gather, low.lightened(0.3), 0.95 * fade)
		if since >= 0 and since < 8:
			wash(top, 90.0 * g, Color(colors[1], 0.35 * al))
	if int(run.ended) < 0 and since >= -3 and since < 10:
		var u := clampf(float(since + 3) / 13.0, 0.0, 1.0)
		var w := BOLT_W * g * (1.0 - u * 0.6)
		bolt(top, spot, Color(style().ink, 0.8 * al), w + 6.0, tick() / 2)
		bolt(top, spot, Color(colors[0], al), w, tick() / 2)
		bolt(top, spot, Color(colors[1], al), w * 0.4, tick() / 2)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	if mode(run) == &"god":
		var feet := to_screen(run.pos)
		# The drum ring hangs on behind the caster as the god's halo (under every fighter).
		_drums(run, feet, al)
		for k in DRUMS:
			var spot := ground(feet, Vector2.from_angle(TAU * k / DRUMS + 0.2) * float(run.reach) * 0.9)
			floor_pit(spot, 14.0 * g, 14.0 * g * ArenaView.Y_SCALE, 4.0, style().ink, 0.8 * al)
		return
	var spot: Vector2 = run.get("spot", to_screen(run.origin))
	floor_pit(spot, _mr(run, g) * 0.6, _mr(run, g) * 0.6 * ArenaView.Y_SCALE, 5.0, style().ink, 0.8 * al)
	floor_wave(spot, _mr(run, g), 6.0, 3.0, colors[0].darkened(0.4), 0.8 * al)
