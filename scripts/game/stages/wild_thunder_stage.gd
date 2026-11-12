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
## The mantra: glyphs on the ring, its radius (px), the cloud's height and puffs, the bolt's width.
const GLYPHS := 10
const MANTRA_R := 80.0
const CLOUD_HEIGHT := 210.0
const CLOUD_PUFFS := 8
const BOLT_W := 9.0


func after_ticks() -> int:
	return AFTER_TICKS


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
	var r := MANTRA_R * g * (1.5 - 0.5 * close)
	wash(spot, r, Color(colors[0], 0.2 * al))
	floor_ring(spot, r, Color(colors[0], al), 4.0)
	floor_ring(spot, r * 0.62, Color(colors[1], 0.8 * al), 2.0)
	for k in GLYPHS:
		var ang := TAU * k / GLYPHS + tick() * 0.04
		rune(ground(spot, Vector2.from_angle(ang) * r * 0.81), 16.0 * g, int(run.seed) + k, colors[0], al, true)
	shadow(spot, 60.0 * g * close, al * 0.7)
	if since >= 0:
		var u := clampf(float(since) / 18.0, 0.0, 1.0)
		floor_ring(spot, r * 1.8 * ease_out(u), Color(colors[0], al * (1.0 - u)), 5.0)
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
	v._arc(c, RING_R * g * rise, 0.0, TAU, 24, Color(style().ink, 0.7 * al), 9.0)
	v._arc(c, RING_R * g * rise, 0.0, TAU, 24, Color(colors[0], 0.9 * al), 4.0)
	for k in DRUMS:
		var ang := TAU * k / DRUMS - PI * 0.5 + tick() * 0.01
		var d := c + Vector2.from_angle(ang) * RING_R * g * rise
		var s := DRUM * g * rise
		# A drum seen from the front: a skin, a rim, a pale three-comma mark.
		v._facet(d, s + 3.0, Color(style().ink, al))
		v._facet(d, s, Color(style().wood.lerp(colors[0], 0.3), al))
		v._facet(d, s * 0.68, Color(colors[1], al))
		for n in 3:
			var at := d + Vector2.from_angle(TAU * n / 3.0 + tick() * 0.1) * s * 0.3
			v._facet(at, s * 0.14, Color(colors[0], al))
		if since >= 0 and since < BOLT_TICKS:
			var spot := ground(feet, Vector2.from_angle(TAU * k / DRUMS + 0.2) * float(run.reach) * 0.9)
			bolt(d, spot, Color(colors[1], al), 4.0, tick() + k)
			bolt(d, spot, Color(colors[0], 0.6 * al), 8.0, tick() + k + 11)
	if since >= BOLT_TICKS:
		# Sparks crawling round the halo.
		for n in count(4):
			var ang := tick() * 0.2 + TAU * n / 4.0
			var p := c + Vector2.from_angle(ang) * RING_R * g
			bolt(p, p + Vector2.from_angle(ang + 1.2) * 26.0 * g, Color(colors[1], al), 2.0, tick() + n)


func _storm(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var spot: Vector2 = run.get("spot", _spot(run))
	var gather := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since := since_active(run) if int(run.ended) < 0 else 99
	var fade := al * (1.0 - clampf(float(since_end(run)) / 40.0, 0.0, 1.0))
	var top := spot - Vector2(0, CLOUD_HEIGHT * g)
	for n in count(CLOUD_PUFFS):
		var ang := TAU * n / CLOUD_PUFFS
		var pc := top + Vector2(cos(ang) * 70.0 * g * gather, sin(ang) * 22.0 * g * gather)
		v._facet(pc, 26.0 * g * gather + 3.0, Color(style().ink, 0.75 * fade))
		v._facet(pc, 26.0 * g * gather, Color(style().stone_light.lerp(colors[0], 0.25), fade))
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
			v.draw_colored_polygon(ellipse_pts(spot, 14.0 * g, 10), Color(style().ink, 0.4 * al))
		return
	var spot: Vector2 = run.get("spot", to_screen(run.origin))
	v.draw_colored_polygon(ellipse_pts(spot, MANTRA_R * 0.6 * g), Color(style().ink, 0.3 * al))
	floor_ring(spot, MANTRA_R * g, Color(colors[0].darkened(0.4), 0.6 * al), 3.0)
