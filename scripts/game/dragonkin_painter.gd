class_name DragonkinPainter
extends RefCounted
## The Cinder Spine's mechanics made visible (docs/design/dragonkin-lands.md): Skaldrake's shadows and the great wings
## that pass over the yard, Emberquill's cones and fire, Ossuun's eggs, Vael's ice, and Aurelion's roost, rods,
## pinions, sunbeam and sky. View only: it reads the fight's state, never writes it. WorldPainter hands it its canvas
## and its helpers (`p.at`, `p.c`, `p._poly`, `p._ellipse`, `p._shadow`, `p.tick_now`).

## Units whose body the scene draws itself (their shadow, bar and hits stay the fighter's).
const ArenaView := preload("res://scripts/game/arena_view.gd")
const SCENE_DRAWN: Array[StringName] = [&"dragon_egg", &"storm_rod", &"wing_pinion"]


## Whether the fighter `f` is drawn by the scene instead of its figure: the helpers above, and a boss out of reach in the sky.
static func hides(p, f: FighterState) -> bool:
	if f.stats.unit != null and f.stats.unit.id in SCENE_DRAWN:
		return true
	for run in p.runner.camps:
		var field: FieldBoss = run.field
		if field == null:
			continue
		if (field is DragonkinBoss and field.airborne()) or (field is AurelionFight and field.airborne()):
			if p.sim.fighters[field.boss] == f:
				return true
	return false


static func _ground(p, canvas: CanvasItem, world: Vector2i, rx: float, fill: Color, line := Color(0, 0, 0, 0), width := 3.0) -> void:
	p._ground_ellipse(canvas, world, rx, fill, line, width)


static func _pulse(p, rate := 0.2) -> float:
	return 0.5 + 0.5 * sin(p.tick_now * rate)


# --- The yards ---

## Under the fighters: marks on the floor.
static func yard_floor(p, canvas: CanvasItem, field: DragonkinBoss, camp: Dictionary) -> void:
	_ground(p, canvas, Vector2i(camp.center), float(camp.radius), Color(0, 0, 0, 0), Color(p.c(&"ink"), 0.4), 4.0)
	match field.id:
		&"skaldrake":
			for s in field.shadows:
				var grow := 1.0 - float(s.ticks) / float(DragonkinBoss.SHADOW_TICKS)
				var locked: bool = s.ticks <= DragonkinBoss.SHADOW_LOCK
				var r := float(DragonkinBoss.SHADOW_RADIUS) * (0.4 + 0.6 * clampf(grow, 0.0, 1.0))
				_ground(p, canvas, s.pos, r, Color(p.c(&"ink"), 0.35 + 0.3 * grow), Color(p.c(&"flame_red") if locked else p.c(&"bone"), 0.9), 3.0)
				_ground(p, canvas, s.pos, float(DragonkinBoss.SHADOW_RADIUS), Color(0, 0, 0, 0), Color(p.c(&"ink"), 0.35), 2.0)
			for l in field.landing:
				var k := 1.0 - float(l.ticks) / float(DragonkinBoss.LAND_TICKS)
				_ground(p, canvas, l.pos, float(DragonkinBoss.CRASH_RADIUS) * (0.5 + 0.5 * k), Color(p.c(&"ink"), 0.3 + 0.3 * k),
					Color(p.c(&"flame_red"), 0.6 + 0.4 * _pulse(p, 0.5)), 5.0)
		&"emberquill":
			for cone in field.cones:
				var warn := 1.0 - float(cone.ticks) / float(DragonkinBoss.BREATH_AIM)
				_cone(p, canvas, Vector2i(field.sim.fighters[field.boss].pos / CombatSim.UNITS_PER_PX), cone.dir,
					Color(p.c(&"flame_red"), 0.12 + 0.3 * warn))
			for fire in field.fires_on:
				var fade := minf(1.0, float(fire.ticks) / 120.0)
				_ground(p, canvas, fire.pos, float(DragonkinBoss.FIRE_RADIUS), Color(p.c(&"fire_red"), 0.22 * fade),
					Color(p.c(&"fire"), 0.5 * fade), 2.0)
		&"vael":
			# The ice: a pale sheet over the whole yard, with cracks.
			_ground(p, canvas, Vector2i(camp.center), float(camp.radius) - 6.0, Color(p.c(&"water"), 0.16), Color(p.c(&"bone"), 0.5), 3.0)
			var c0: Vector2 = p.at(Vector2(camp.center))
			for k in 9:
				var a := TAU * k / 9.0 + 0.3
				var r0 := 60.0 + 40.0 * ((k * 7) % 3)
				var r1 := float(camp.radius) * (0.55 + 0.3 * ((k * 5) % 4) / 3.0)
				canvas.draw_line(c0 + Vector2(cos(a) * r0, sin(a) * r0 * ArenaView.Y_SCALE), c0 + Vector2(cos(a + 0.1) * r1, sin(a + 0.1) * r1 * ArenaView.Y_SCALE),
					Color(p.c(&"bone"), 0.35), 2.0)
			for h in field.holes:
				var fade := minf(1.0, float(h.ticks) / 90.0)
				_ground(p, canvas, h.pos, float(DragonkinBoss.HOLE_RADIUS), Color(p.c(&"ink"), 0.7 * fade), Color(p.c(&"water"), 0.9 * fade), 4.0)


## Over the fighters: what stands in the yard.
static func yard_air(p, canvas: CanvasItem, field: DragonkinBoss, camp: Dictionary) -> void:
	match field.id:
		&"skaldrake":
			if field.airborne():
				_sky_silhouette(p, canvas, Vector2(field.center), 1.0, field.phase == &"land", p.c(&"flame_blue"), p.c(&"ink").lerp(Color("4a3a8a"), 0.7))
		&"emberquill":
			for fire in field.fires_on:
				var s: Vector2 = p.at(Vector2(fire.pos))
				if p._vis(s, 80.0):
					var fade := minf(1.0, float(fire.ticks) / 120.0)
					for j in 3:
						var h := (30.0 + 10.0 * sin(p.tick_now * 0.25 + j * 2.0 + fire.pos.x)) * fade
						p._poly(canvas, [s + Vector2((j - 1) * 18.0 - 8, 0), s + Vector2((j - 1) * 18.0 + 8, 0),
							s + Vector2((j - 1) * 18.0 + sin(p.tick_now * 0.2 + j) * 4.0, -h)], p.c(&"fire").lerp(p.c(&"fire_red"), 0.4 * j), false)
		&"ossuun":
			for egg in field.eggs:
				_egg(p, canvas, egg, DragonkinBoss.HATCH_TICKS)
		&"vael":
			for pl in field.runner.players:
				_meters(p, canvas, field, pl)


static func _cone(p, canvas: CanvasItem, from: Vector2i, dir: Vector2i, col: Color) -> void:
	var f := Vector2(from)
	var d := Vector2(dir) / 1000.0
	var side := Vector2(-d.y, d.x)
	var n := float(DragonkinBoss.BREATH_LEN)
	var half := float(DragonkinBoss.BREATH_BASE)
	var flare := float(DragonkinBoss.BREATH_FLARE) / 1000.0
	var pts: Array = [p.at(f + side * half), p.at(f + d * n + side * (half + n * flare)), p.at(f + d * n - side * (half + n * flare)), p.at(f - side * half)]
	p._poly(canvas, pts, col, false)
	canvas.draw_line(pts[0], pts[1], Color(col, 0.9), 2.0)
	canvas.draw_line(pts[3], pts[2], Color(col, 0.9), 2.0)


## A great winged silhouette passing high over `at` (world px): Skaldrake in the sky, Aurelion bigger. `diving`
## brings it down toward the ground. Its shadow crosses the floor.
static func _sky_silhouette(p, canvas: CanvasItem, at: Vector2, scale: float, diving: bool, glow: Color, body_col := Color(0, 0, 0, 0), crowned := false) -> void:
	var s: Vector2 = p.at(at)
	var sweep := sin(p.tick_now * 0.015)
	var x := s.x + sweep * 220.0 * scale
	var height := (190.0 if not diving else 120.0 + 40.0 * _pulse(p, 0.4)) * scale
	var flap := sin(p.tick_now * 0.12)
	var body := Vector2(x, s.y - height)
	# The shadow on the ground first.
	p._ellipse(canvas, Vector2(x, s.y + 20.0), 300.0 * scale, 90.0 * scale, Color(p.c(&"ink"), 0.25), false)
	var wing := 260.0 * scale
	var dark: Color = body_col if body_col.a > 0.0 else p.c(&"ink").lightened(0.08)
	for side in [-1.0, 1.0]:
		var tip := body + Vector2(side * wing, -50.0 * flap * scale - 10.0 * scale)
		p._poly(canvas, [body + Vector2(0, -14.0 * scale), tip, body + Vector2(side * wing * 0.55, 46.0 * scale), body + Vector2(0, 26.0 * scale)], dark, false)
		if crowned:
			# A god's wing: tiers of long feathers fanning from the shoulder, white over gold, tipped with light.
			for tier in 3:
				var root := body + Vector2(side * (10.0 + tier * 18.0) * scale, (-8.0 + tier * 14.0) * scale)
				for j in 5:
					var t := (j + 1) / 6.0
					var fe := root.lerp(tip + Vector2(0, (tier * 16.0) * scale), t) + Vector2(side * 4.0 * j * scale, 26.0 * scale * (1.0 + 0.2 * tier))
					canvas.draw_line(root.lerp(tip, t), fe, Color(p.c(&"bone").lerp(p.c(&"gold"), tier / 3.0), 0.85), 4.0 * scale)
					canvas.draw_circle(fe, 2.4 * scale, Color(glow, 0.9))
		else:
			for j in 3:
				var t := (j + 1) / 4.0
				canvas.draw_line(body.lerp(tip, t), body.lerp(tip, t) + Vector2(side * 10.0 * scale, 52.0 * scale), Color(glow, 0.5), 3.0)
	p._ellipse(canvas, body, 40.0 * scale, 26.0 * scale, dark, false)
	p._poly(canvas, [body + Vector2(20.0 * scale, -8.0 * scale), body + Vector2(70.0 * scale, 0), body + Vector2(24.0 * scale, 12.0 * scale)], dark, false)
	canvas.draw_circle(body + Vector2(46.0 * scale, -2.0 * scale), 4.0 * scale, glow)
	if crowned:
		# The halo of rays and the sun at his heart.
		for k in 11:
			var a: float = TAU * k / 11.0 + p.tick_now * 0.004
			canvas.draw_line(body + Vector2(cos(a), sin(a) * 0.7) * 34.0 * scale, body + Vector2(cos(a), sin(a) * 0.7) * (50.0 + 10.0 * (k % 2)) * scale, Color(p.c(&"gold"), 0.9), 3.0)
		canvas.draw_circle(body, 12.0 * scale + 2.0 * _pulse(p, 0.3), Color(p.c(&"bone"), 0.95))
		canvas.draw_circle(body, 20.0 * scale, Color(glow, 0.25))


static func _egg(p, canvas: CanvasItem, egg: Dictionary, span: int) -> void:
	var s: Vector2 = p.at(Vector2(egg.pos))
	if not p._vis(s, 80.0) or p.sim.fighters[egg.slot].status == FighterState.Status.KO:
		return
	var warm := 1.0 - float(egg.ticks) / float(span)
	p._shadow(canvas, s, 34.0)
	var shake := 0.0 if warm < 0.7 else sin(p.tick_now * 0.7) * 3.0 * (warm - 0.7) / 0.3
	var c0 := s + Vector2(shake, -30.0)
	p._ellipse(canvas, c0, 26.0, 34.0, p.c(&"bone").darkened(0.05))
	p._ellipse(canvas, c0 + Vector2(-8, -10), 9.0, 12.0, Color(p.c(&"bone").lightened(0.3), 0.8), false)
	for j in 4:
		var cx := c0.x - 18.0 + j * 12.0
		canvas.draw_circle(Vector2(cx, c0.y + 6.0 + 6.0 * ((j * 3) % 2)), 3.0 + 3.0 * warm, p.c(&"fire_red").lerp(p.c(&"bone"), 0.5))
	if warm > 0.5:
		var n := int((warm - 0.5) * 12.0)
		for j in n:
			var a := -1.2 + j * 0.45
			canvas.draw_line(c0 + Vector2(cos(a) * 6.0, sin(a) * 8.0), c0 + Vector2(cos(a + 0.3) * 24.0, sin(a + 0.3) * 30.0), p.c(&"ink"), 2.0)
	if warm > 0.85 and (p.tick_now / 6) % 2 == 0:
		p._ellipse(canvas, c0, 30.0, 38.0, Color(p.c(&"fire"), 0.3), false)


## Vael's Frost (a blue ring round the player's feet that fills) and Crack (a thin line that fills).
static func _meters(p, canvas: CanvasItem, field: DragonkinBoss, pl: int) -> void:
	if p.sim.fighters[pl].status == FighterState.Status.KO:
		return
	var s: Vector2 = p.at(Vector2(p.sim.fighters[pl].pos / CombatSim.UNITS_PER_PX))
	var cold := float(field.frost.get(pl, 0)) / float(DragonkinBoss.FROST_MAX)
	var cracked := float(field.crack.get(pl, 0)) / float(DragonkinBoss.CRACK_MAX)
	if cold > 0.04:
		canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 46.0, -PI / 2.0, -PI / 2.0 + TAU * cold, 32, Color(p.c(&"water").lightened(0.3), 0.95), 5.0)
		canvas.draw_set_transform(Vector2.ZERO)
		if cold > 0.8 and (p.tick_now / 5) % 2 == 0:
			p._ellipse(canvas, s + Vector2(0, -34), 22.0, 30.0, Color(p.c(&"bone"), 0.35), false)
	if cracked > 0.04:
		canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, 58.0, -PI / 2.0, -PI / 2.0 + TAU * cracked, 32, Color(p.c(&"flame_red"), 0.95), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)


# --- Aurelion's roost ---

static func god_floor(p, canvas: CanvasItem, fight: AurelionFight) -> void:
	var ag := fight.ag
	var half := float(p.sim.config.arena_half_width)
	var centre := fight.center
	# The roost: a ring of gold on dark stone, runes round the rim.
	_ground(p, canvas, centre, half, Color(0, 0, 0, 0), Color(p.c(&"ink"), 0.7), 7.0)
	_ground(p, canvas, centre, half - 24.0, Color(0, 0, 0, 0), Color(p.c(&"gold"), 0.35), 3.0)
	_ground(p, canvas, centre, 320.0, Color(p.c(&"gold"), 0.05), Color(p.c(&"gold"), 0.25), 3.0)
	_ground(p, canvas, centre, 180.0, Color(0, 0, 0, 0), Color(p.c(&"gold"), 0.2), 2.0)
	if fight.rest > 0:
		return
	for s in fight.shadows:
		var grow := 1.0 - float(s.ticks) / float(ag.shadow_ticks)
		var locked: bool = s.ticks <= ag.shadow_lock
		_ground(p, canvas, s.pos, float(ag.shadow_radius) * (0.4 + 0.6 * grow), Color(p.c(&"ink"), 0.35 + 0.3 * grow),
			Color(p.c(&"flame_red") if locked else p.c(&"bone"), 0.9), 3.0)
	for l in fight.landing:
		var k := 1.0 - float(l.ticks) / float(ag.land_ticks)
		_ground(p, canvas, l.pos, float(ag.crash_radius) * (0.5 + 0.5 * k), Color(p.c(&"ink"), 0.3 + 0.3 * k), Color(p.c(&"gold"), 0.6 + 0.4 * _pulse(p, 0.5)), 6.0)
	for st in fight.strikes:
		var col: Color = p.c(&"flame_blue") if st.kind == &"bolt" else (p.c(&"fire") if st.kind == &"meteor" else p.c(&"flame_red"))
		var warn := clampf(1.0 - float(st.ticks) / 70.0, 0.0, 1.0)
		_ground(p, canvas, st.pos, float(st.radius), Color(col, 0.12 + 0.3 * warn), Color(col, 0.9), 3.0)
	match fight.phase_no:
		2:
			for a in fight.arcs:
				var warn := 1.0 - float(a.ticks) / float(ag.arc_telegraph)
				canvas.draw_line(p.at(Vector2(a.a)), p.at(Vector2(a.b)), Color(p.c(&"flame_blue"), 0.2 + 0.5 * warn), 3.0 + 16.0 * warn)
				canvas.draw_line(p.at(Vector2(a.a)), p.at(Vector2(a.b)), Color(p.c(&"bone"), 0.6 * warn), 2.0)
		3:
			# The rim where the wing ends, and the wind's arrows (stronger in a gust).
			_ground(p, canvas, centre, half - float(ag.rim_px), Color(0, 0, 0, 0), Color(p.c(&"flame_red"), 0.35), 3.0)
			var gale := fight.gust > 0 or fight.gust_warn > 0
			var w := Vector2(fight.wind) / 1000.0
			for k in 9:
				var base := Vector2(fight.center) + Vector2(-1200 + (k % 3) * 1200, -900 + (k / 3) * 900)
				var drift := fposmod(float(p.tick_now) * (14.0 if fight.gust > 0 else 5.0) + k * 97.0, 260.0)
				var a: Vector2 = p.at(base + w * (drift - 130.0))
				var b: Vector2 = p.at(base + w * (drift + 60.0))
				canvas.draw_line(a, b, Color(p.c(&"bone"), 0.5 if gale else 0.22), 3.0 if gale else 2.0)
		4:
			_beam(p, canvas, fight)
		5:
			_ground(p, canvas, fight.ring, float(ag.sun_ring_px), Color(p.c(&"gold"), 0.2), Color(p.c(&"gold"), 0.95), 5.0)


static func _beam(p, canvas: CanvasItem, fight: AurelionFight) -> void:
	var ag := fight.ag
	var warm := fight.beam_flip_in > ag.beam_flip_every - ag.beam_flip_warn
	var d := Vector2(fight.beam_vector()) / 1000.0
	var a: Vector2 = p.at(Vector2(fight.center))
	var b: Vector2 = p.at(Vector2(fight.center) + d * 2400.0 * 0.6)
	var wide := float(ag.beam_half_px) * 2.0
	if warm:
		canvas.draw_line(a, b, Color(p.c(&"bone"), 0.3 + 0.4 * _pulse(p, 0.6)), 3.0)
		return
	canvas.draw_line(a, b, Color(p.c(&"fire"), 0.28), wide * 1.1)
	canvas.draw_line(a, b, Color(p.c(&"gold"), 0.85), wide * 0.5)
	canvas.draw_line(a, b, Color(p.c(&"bone"), 0.95), wide * 0.18)


static func god_air(p, canvas: CanvasItem, fight: AurelionFight) -> void:
	if fight.airborne():
		_sky_silhouette(p, canvas, Vector2(fight.center), 2.1, not fight.landing.is_empty(), p.c(&"gold"), p.c(&"bone").lerp(p.c(&"gold"), 0.35), true)
	for r in fight.rod_list:
		if p.sim.fighters[r.slot].status == FighterState.Status.KO:
			continue
		var s: Vector2 = p.at(Vector2(r.pos))
		if not p._vis(s, 120.0):
			continue
		p._shadow(canvas, s, 36.0)
		p._poly(canvas, [s + Vector2(-14, 0), s + Vector2(14, 0), s + Vector2(7, -96), s + Vector2(-7, -96)], p.c(&"iron"))
		p._poly(canvas, [s + Vector2(-7, -96), s + Vector2(7, -96), s + Vector2(0, -122)], p.c(&"flame_blue").lightened(0.2))
		canvas.draw_circle(s + Vector2(0, -126), 9.0 + 3.0 * _pulse(p, 0.35), Color(p.c(&"flame_blue"), 0.6))
		canvas.draw_arc(s + Vector2(0, -126), 16.0 + 6.0 * _pulse(p, 0.2), 0.0, TAU, 14, Color(p.c(&"bone"), 0.7), 2.0)
	for pin in fight.pinion_list:
		if p.sim.fighters[pin.slot].status == FighterState.Status.KO:
			continue
		var s: Vector2 = p.at(Vector2(pin.pos))
		if not p._vis(s, 140.0):
			continue
		var lift := 6.0 * sin(p.tick_now * 0.06 + pin.pos.x)
		p._shadow(canvas, s, 40.0)
		p._poly(canvas, [s + Vector2(-16, 0), s + Vector2(16, 0), s + Vector2(30, -70 + lift), s + Vector2(0, -150 + lift), s + Vector2(-26, -76 + lift)], p.c(&"gold").lightened(0.1))
		canvas.draw_line(s + Vector2(0, 0), s + Vector2(2, -140 + lift), Color(p.c(&"bone"), 0.8), 3.0)
		for j in 4:
			canvas.draw_line(s + Vector2(0, -28 - j * 26.0 + lift * 0.3), s + Vector2((-18 if j % 2 == 0 else 18) + (j - 2) * 2.0, -44 - j * 26.0 + lift * 0.3), Color(p.c(&"gold").darkened(0.3), 0.9), 2.0)


# --- Camps and the sky ---

## The decor of the dragonkin camps: a clutch of eggs, a pile of shed scales and coins, a rune stone, an ice spire.
static func decor(p, canvas: CanvasItem, kind: StringName, s: Vector2, seed_v: int) -> void:
	match kind:
		&"egg_clutch":
			p._shadow(canvas, s, 70.0)
			p._ellipse(canvas, s + Vector2(0, -6), 80.0, 30.0, p.c(&"rust").darkened(0.35))
			for k in 5:
				var e := s + Vector2(-48 + k * 24.0, -14 + ((k * 7) % 3) * 8.0)
				p._ellipse(canvas, e + Vector2(0, -16), 15.0, 20.0, p.c(&"bone").darkened(0.1 * (k % 2)))
				canvas.draw_circle(e + Vector2(-4, -22), 3.0, Color(p.c(&"bone").lightened(0.3), 0.8))
			if (p.tick_now / 40 + seed_v) % 3 == 0:
				p._ellipse(canvas, s + Vector2(0, -22), 70.0, 24.0, Color(p.c(&"fire"), 0.12), false)
		&"scale_pile":
			p._shadow(canvas, s, 52.0)
			for k in 18:
				var a := TAU * k / 18.0
				var r := 14.0 + 30.0 * ((k * 5) % 7) / 7.0
				var at := s + Vector2(cos(a) * r, sin(a) * r * 0.45 - 6.0 - 12.0 * (1.0 - r / 44.0))
				var col: Color = p.c(&"gold") if k % 3 == 0 else (p.c(&"goblin") if k % 3 == 1 else p.c(&"rust"))
				p._poly(canvas, [at + Vector2(-8, 0), at + Vector2(0, -9), at + Vector2(8, 0), at + Vector2(0, 5)], col, false)
		&"rune_stone":
			p._shadow(canvas, s, 36.0)
			p._poly(canvas, [s + Vector2(-26, 0), s + Vector2(26, 0), s + Vector2(18, -120), s + Vector2(-4, -140), s + Vector2(-20, -110)], p.c(&"stone"))
			var glow := 0.4 + 0.6 * (0.5 + 0.5 * sin(p.tick_now * 0.05 + seed_v))
			for k in 4:
				canvas.draw_line(s + Vector2(-8, -30 - k * 24.0), s + Vector2(8, -40 - k * 24.0), Color(p.c(&"gold"), glow), 3.0)
			canvas.draw_circle(s + Vector2(0, -72), 22.0, Color(p.c(&"gold"), 0.12 * glow))
		&"ice_spire":
			p._shadow(canvas, s, 34.0)
			var h := 90.0 + 30.0 * ((seed_v % 4) / 3.0)
			p._poly(canvas, [s + Vector2(-24, 0), s + Vector2(24, 0), s + Vector2(8, -h), s + Vector2(-6, -h - 20)], p.c(&"water").lightened(0.15))
			p._poly(canvas, [s + Vector2(0, 0), s + Vector2(24, 0), s + Vector2(8, -h), s + Vector2(2, -h * 0.6)], p.c(&"water").darkened(0.2), false)
			canvas.draw_line(s + Vector2(-12, -10), s + Vector2(-2, -h + 10), Color(p.c(&"bone"), 0.7), 2.0)


## Life over the whole screen: drifting embers, and now and then the shadow of a wing passing (view only).
static func sky_life(canvas: CanvasItem, p: RefCounted, frame: int, seed_v: int, reduced: bool) -> void:
	var n := 10 if reduced else 26
	for i in n:
		var x := fposmod(i * 211.0 + frame * (0.4 + 0.2 * (i % 3)) + sin(frame * 0.01 + i) * 30.0, 1320.0) - 20.0
		var y := fposmod(i * 137.0 - frame * (0.6 + 0.3 * (i % 4)), 780.0)
		var blink := 0.5 + 0.5 * sin(frame * 0.07 + i * 1.3)
		canvas.draw_circle(Vector2(x, y), 2.0, Color(p.c(&"fire"), 0.7 * blink))
	if reduced:
		return
	# A wing's shadow crosses every ~30 seconds.
	var span := 1800
	var t := float((frame + seed_v * 37) % span) / float(span)
	if t < 0.35:
		var u := t / 0.35
		var c0 := Vector2(-300.0 + 1900.0 * u, 120.0 + 420.0 * u)
		var wing := 260.0
		for side in [-1.0, 1.0]:
			var pts := PackedVector2Array([c0, c0 + Vector2(side * wing, -40.0), c0 + Vector2(side * wing * 0.5, 50.0)])
			canvas.draw_colored_polygon(pts, Color(p.c(&"ink"), 0.16))
