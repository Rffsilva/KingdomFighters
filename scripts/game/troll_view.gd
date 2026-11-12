class_name TrollView
extends RefCounted
## The view of the Deepmoss's bosses and of Ulgrim (docs/design/troll-lands.md): what the sim's state looks like, drawn by
## WorldPainter (`p`, whose helpers it uses). View only: it reads the fights' state (`patches`, `falls`, `slabs`,
## `rollers`...), never writes it. Every mechanic has a visible cause on the ground or in the air, never only a mark.
## `floor_*` draws under the fighters, `air_*` over them (the helpers' bodies, which the scene draws itself: see
## ArenaView.SCENE_DRAWN).

const Y := 0.5  # ArenaView.Y_SCALE is read from the painter; this is only the fallback


static func _y(p) -> float:
	return p.ArenaView.Y_SCALE


static func _ring(p, canvas: CanvasItem, world: Vector2i, radius: float, fill: Color, line: Color, width := 3.0) -> void:
	p._ground_ellipse(canvas, world, radius, fill, line, width)


## A telegraph: a ground circle that fills as the blow nears (`warn` 0 to 1).
static func _mark(p, canvas: CanvasItem, pos: Vector2i, radius: float, warn: float, col: Color) -> void:
	_ring(p, canvas, pos, radius, Color(col, 0.12 + 0.4 * clampf(warn, 0.0, 1.0)), Color(col, 0.9), 3.0)


static func _rock(p, canvas: CanvasItem, s: Vector2, r: float, tone: Color) -> void:
	p._shadow(canvas, s, r)
	p._poly(canvas, [s + Vector2(-r, 0), s + Vector2(-r * 0.7, -r * 0.8), s + Vector2(-r * 0.1, -r * 1.1),
		s + Vector2(r * 0.7, -r * 0.85), s + Vector2(r, 0)], tone)
	p._poly(canvas, [s + Vector2(-r * 0.7, -r * 0.8), s + Vector2(-r * 0.1, -r * 1.1), s + Vector2(r * 0.1, -r * 0.5),
		s + Vector2(-r * 0.5, -r * 0.4)], tone.lightened(0.18), false)


# --- The field bosses ---

static func floor_boss(p, canvas: CanvasItem, f: TrollBoss) -> void:
	match f.id:
		&"mossback":
			var boss = p.at(Vector2(p.sim.fighters[f.boss].pos / CombatSim.UNITS_PER_PX))
			for patch in f.patches:
				var s: Vector2 = p.at(Vector2(patch.pos))
				p._ellipse(canvas, s, 44.0, 44.0 * _y(p), Color(p.c(&"moss").lightened(0.1), 0.85))
				p._ellipse(canvas, s + Vector2(0, -3), 30.0, 30.0 * _y(p), Color(p.c(&"moss").lightened(0.28), 0.9), false)
				if f._near_boss(patch.pos, TrollBoss.HEAL_RADIUS):
					# The heal: a beam of motes from the patch to him.
					for k in 6:
						var t = fposmod(float(p.tick_now) * 0.02 + k / 6.0, 1.0)
						canvas.draw_circle(s.lerp(boss, t) + Vector2(0, -14), 4.0, Color(p.c(&"firefly"), 0.9 * (1.0 - absf(t - 0.5) * 1.2)))
		&"boulderchin":
			for t in f.throws:
				var warn = 1.0 - float(t.ticks) / float(TrollBoss.VOLLEY_WARN)
				_mark(p, canvas, t.pos, float(TrollBoss.BOULDER_RADIUS), warn, p.c(&"flame_red"))
			for b in f.boulders:
				if b.rolling:
					continue
				# Cover: a faint shield shape behind the resting boulder, away from him.
				_ring(p, canvas, b.pos, float(TrollBoss.COVER_PX), Color(p.c(&"stone"), 0.1), Color(p.c(&"stone"), 0.35), 2.0)
		&"greasetooth":
			var center: Vector2i = f.center
			var gas = float(f.gas) / float(TrollBoss.GAS_MAX)
			var col: Color = p.c(&"flame_green")
			_ring(p, canvas, center, float(f.cloud_px), Color(col, 0.10 + 0.14 * gas), Color(col, 0.35 + 0.4 * gas), 3.0)
			if p.tick_now - f.boiled_at < 40:
				_ring(p, canvas, center, float(TrollBoss.BOIL_RADIUS) * float(p.tick_now - f.boiled_at) / 40.0, Color(col, 0.0), Color(col, 0.9), 6.0)
		&"stalagmaw":
			for r in f.rubble:
				var s: Vector2 = p.at(Vector2(r.pos))
				p._ellipse(canvas, s, float(TrollBoss.RUBBLE_RADIUS), float(TrollBoss.RUBBLE_RADIUS) * _y(p),
					Color(p.c(&"rocks").darkened(0.2), minf(1.0, float(r.ticks) / 90.0) * 0.8))
			for c in f.falls:
				var warn = 1.0 - float(c.ticks) / float(TrollBoss.CAVEIN_WARN + 30)
				_mark(p, canvas, c.pos, float(TrollBoss.CAVEIN_RADIUS), warn, p.c(&"flame_red"))


static func air_boss(p, canvas: CanvasItem, f: TrollBoss) -> void:
	match f.id:
		&"mossback":
			for patch in f.patches:
				var s: Vector2 = p.at(Vector2(patch.pos))
				if not p._vis(s, 120.0):
					continue
				for k in 5:
					var sway = sin(p.tick_now * 0.06 + k * 1.7 + patch.pos.x) * 3.0
					p._poly(canvas, [s + Vector2(k * 10.0 - 24, 0), s + Vector2(k * 10.0 - 16, 0), s + Vector2(k * 10.0 - 20 + sway, -26.0 - (k % 3) * 8.0)],
						p.c(&"moss").lightened(0.12 + 0.06 * (k % 2)), false)
				for h in int(patch.hits):
					canvas.draw_line(s + Vector2(-16 + h * 14.0, -10), s + Vector2(-8 + h * 14.0, -22), p.c(&"bone"), 3.0)
		&"boulderchin":
			for b in f.boulders:
				var s: Vector2 = p.at(Vector2(b.pos))
				if not p._vis(s, 120.0):
					continue
				var shake = 0.0
				if b.rolling:
					shake = sin(p.tick_now * 0.7) * 2.0
				_rock(p, canvas, s + Vector2(shake, 0), 46.0, p.c(&"rocks").lightened(0.1))
				for h in int(b.hits):
					canvas.draw_line(s + Vector2(-14 + h * 9.0, -40), s + Vector2(-8 + h * 9.0, -16), p.c(&"ink"), 2.0)
			# His stock: a pip for each boulder in his hands over his head.
			var boss: Vector2 = p.at(Vector2(p.sim.fighters[f.boss].pos / CombatSim.UNITS_PER_PX))
			for k in TrollBoss.STOCK:
				var filled = k < f.stock
				canvas.draw_circle(boss + Vector2(-40 + k * 20.0, -230), 7.0, p.c(&"rocks").lightened(0.2) if filled else Color(p.c(&"ink"), 0.5))
			if f.stock <= 0:
				canvas.draw_arc(boss + Vector2(0, -120), 70.0, 0.0, TAU, 20, Color(p.c(&"flame_red"), 0.8), 3.0)
		&"greasetooth":
			var s: Vector2 = p.at(Vector2(f.center))
			var gas = float(f.gas) / float(TrollBoss.GAS_MAX)
			p._shadow(canvas, s, 62.0)
			p._ellipse(canvas, s + Vector2(0, -34), 58.0, 24.0, p.c(&"iron").darkened(0.25))
			p._poly(canvas, [s + Vector2(-58, -34), s + Vector2(-46, 8), s + Vector2(46, 8), s + Vector2(58, -34)], p.c(&"iron"))
			p._ellipse(canvas, s + Vector2(0, -36), 50.0, 19.0, p.c(&"flame_green").darkened(0.35 - 0.3 * gas), false)
			for k in 5:
				var t = fposmod(float(p.tick_now) * (0.015 + 0.02 * gas) + k * 0.2, 1.0)
				canvas.draw_circle(s + Vector2(sin(k * 2.3) * 30.0, -36.0 - t * (40.0 + 80.0 * gas)), 5.0 + 4.0 * t, Color(p.c(&"flame_green"), 0.8 * (1.0 - t)))
			# The gas gauge over it.
			var w = 120.0
			canvas.draw_rect(Rect2(s + Vector2(-w / 2, -150), Vector2(w, 10)), Color(p.c(&"ink"), 0.8))
			canvas.draw_rect(Rect2(s + Vector2(-w / 2 + 1, -149), Vector2((w - 2) * gas, 8)), p.c(&"flame_green").lerp(p.c(&"flame_red"), gas))
		&"stalagmaw":
			for c in f.falls:
				if c.ticks > 22:
					continue
				var s: Vector2 = p.at(Vector2(c.pos))
				var drop = float(c.ticks) * 16.0
				p._poly(canvas, [s + Vector2(-14, -drop - 110), s + Vector2(14, -drop - 110), s + Vector2(0, -drop)], p.c(&"bone").darkened(0.12))


# --- Ulgrim ---

## The corners of the arena (a square, `half` pixels from the middle of the map) on the screen.
static func _square(p, half: float) -> Array:
	return [p.at(Vector2(-half, -half)), p.at(Vector2(half, -half)), p.at(Vector2(half, half)), p.at(Vector2(-half, half))]


static func floor_god(p, canvas: CanvasItem, f: UlgrimFight) -> void:
	var u: UlgrimGod = f._u()
	var half = float(p.sim.config.arena_half_width)
	# The walls and what they do: the arena's rim, red while the walls crush.
	var moving = f.phase_no == 2 and f.wall_half < u.arena_start_px or (f.phase_no == 5 and f.open)
	var rim = _square(p, half)
	canvas.draw_polyline(PackedVector2Array(rim + [rim[0]]), Color(p.c(&"flame_red") if moving else p.c(&"ink"), 0.9 if moving else 0.6), 8.0 if moving else 6.0)
	if moving:
		var inner = _square(p, half - float(u.crush_px))
		canvas.draw_polyline(PackedVector2Array(inner + [inner[0]]), Color(p.c(&"flame_red"), 0.45), 3.0)
	if f.rest > 0:
		return
	match f.phase_no:
		1, 5:
			_slabs(p, canvas, f, u)
		3:
			_slope_floor(p, canvas, f, u)
		4:
			_quarters_floor(p, canvas, f, u)
	for r in f.rocks:
		_mark(p, canvas, r.pos, float(u.spray_radius), 1.0 - float(r.ticks) / float(u.spray_warn), p.c(&"flame_red"))
	for st in f.strikes:
		var total = float(u.quake_warn + 30 if st.kind == &"quake" else u.fall_warn)
		_mark(p, canvas, st.pos, float(st.radius), 1.0 - float(st.ticks) / total, p.c(&"flame_red"))


static func _slabs(p, canvas: CanvasItem, f: UlgrimFight, u: UlgrimGod) -> void:
	for i in f.slabs.size():
		if i == 4:
			continue
		var s: Dictionary = f.slabs[i]
		var a: Vector2 = p.at(Vector2(s.pos) + Vector2(-u.slab_half, -u.slab_half))
		var b: Vector2 = p.at(Vector2(s.pos) + Vector2(u.slab_half, u.slab_half))
		var rect = Rect2(a, b - a)
		match s.state:
			0:
				canvas.draw_rect(rect, Color(p.c(&"stone"), 0.10))
				canvas.draw_rect(rect, Color(p.c(&"ink"), 0.35), false, 2.0)
			1:
				var warn = 1.0 - float(s.ticks) / float(u.heave_warn)
				canvas.draw_rect(rect, Color(p.c(&"flame_orange"), 0.15 + 0.4 * warn))
				canvas.draw_rect(rect, Color(p.c(&"flame_orange"), 0.95), false, 4.0)


static func _slope_floor(p, canvas: CanvasItem, f: UlgrimFight, u: UlgrimGod) -> void:
	var half = float(p.sim.config.arena_half_width)
	# The gutter at the foot of the slope.
	var d: Vector2i = f.slope_dir
	var inner = half - float(u.gutter_px)
	var pts: Array = []
	if d.x != 0:
		pts = [Vector2(d.x * inner, -half), Vector2(d.x * half, -half), Vector2(d.x * half, half), Vector2(d.x * inner, half)]
	else:
		pts = [Vector2(-half, d.y * inner), Vector2(half, d.y * inner), Vector2(half, d.y * half), Vector2(-half, d.y * half)]
	var screen: Array = []
	for q in pts:
		screen.append(p.at(q))
	canvas.draw_colored_polygon(PackedVector2Array(screen), Color(p.c(&"flame_red"), 0.22))
	# Drift arrows that run along the slope (the next way, blinking, while it is about to turn).
	var warn: bool = f.slope_timer <= u.slope_warn and f.slope_next != f.slope_dir
	for ix in 5:
		for iy in 5:
			var base = Vector2((ix - 2) * 560.0, (iy - 2) * 560.0)
			var t = fposmod(float(p.tick_now) * 0.01, 1.0)
			_arrow(p, canvas, base + Vector2(d) * (t - 0.5) * 300.0, d, Color(p.c(&"bone"), 0.35))
			if warn and (p.tick_now / 8) % 2 == 0:
				_arrow(p, canvas, base + Vector2(f.slope_next) * (t - 0.5) * 300.0 + Vector2(120, 120), f.slope_next, Color(p.c(&"flame_orange"), 0.7))
	for r in f.rollers:
		var lane = float(u.roll_radius)
		var along = Vector2(r.dir)
		var across = Vector2(-along.y, along.x)
		var a0 = Vector2(r.pos) - along * 4000.0 * 0.0
		var from: Vector2 = Vector2(r.pos) if r.ticks == 0 else Vector2(r.pos)
		var lane_pts = [from - across * lane, from + across * lane, from + along * 3200.0 + across * lane, from + along * 3200.0 - across * lane]
		var sc: Array = []
		for q in lane_pts:
			sc.append(p.at(q))
		canvas.draw_colored_polygon(PackedVector2Array(sc), Color(p.c(&"flame_red"), 0.10 + (0.15 if r.ticks > 0 else 0.0)))
		if r.ticks == 0:
			_rock(p, canvas, p.at(Vector2(r.pos)), 44.0, p.c(&"rocks").lightened(0.1))
		if a0 == Vector2.ZERO:
			pass


static func _arrow(p, canvas: CanvasItem, world: Vector2, dir: Vector2i, col: Color) -> void:
	var tip: Vector2 = p.at(world + Vector2(dir) * 60.0)
	var tail: Vector2 = p.at(world - Vector2(dir) * 60.0)
	var side = Vector2(-dir.y, dir.x) * 40.0
	var l: Vector2 = p.at(world + Vector2(dir) * 10.0 + side)
	var r: Vector2 = p.at(world + Vector2(dir) * 10.0 - side)
	canvas.draw_line(tail, tip, col, 5.0)
	canvas.draw_line(tip, l, col, 5.0)
	canvas.draw_line(tip, r, col, 5.0)


static func _quarters_floor(p, canvas: CanvasItem, f: UlgrimFight, u: UlgrimGod) -> void:
	var half = float(p.sim.config.arena_half_width)
	var c: Vector2 = Vector2(f.center)
	for q in 4:
		var x0 = c.x if q & 1 else -half
		var x1 = half if q & 1 else c.x
		var y0 = c.y if q & 2 else -half
		var y1 = half if q & 2 else c.y
		var corners: Array = [p.at(Vector2(x0, y0)), p.at(Vector2(x1, y0)), p.at(Vector2(x1, y1)), p.at(Vector2(x0, y1))]
		var sunk: bool = f.sunk_mask & (1 << q) != 0
		var next_sunk: bool = f.next_mask & (1 << q) != 0
		if sunk:
			canvas.draw_colored_polygon(PackedVector2Array(corners), Color(p.c(&"mud").darkened(0.5), 0.5))
			canvas.draw_polyline(PackedVector2Array(corners + [corners[0]]), Color(p.c(&"flame_red"), 0.6), 3.0)
		if f.quarter_warn and next_sunk and (p.tick_now / 6) % 2 == 0:
			canvas.draw_colored_polygon(PackedVector2Array(corners), Color(p.c(&"flame_orange"), 0.3))
	_ring(p, canvas, f.center, float(u.safe_px), Color(p.c(&"bone"), 0.08), Color(p.c(&"bone"), 0.6), 3.0)


## Ulgrim's fight, if it is on: the god's yard is the camp that holds one.
static func _god_fight(p) -> UlgrimFight:
	for run in p.runner.camps:
		if run.field is UlgrimFight and run.state == WorldRunner.Camp.SPAWNED:
			return run.field
	return null


## What stands in his arena, sorted by depth with the fighters (WorldPainter.props): the cavern's pieces, and each
## slab at its near edge, so a risen slab hides who stands behind it and never the god or a player in front.
static func god_props(p, u: UlgrimGod) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var yard := Vector2i.ZERO
	for camp in p.map.camps:
		if camp.has("boss"):
			yard = camp.center
	for k in CAVERN.size():
		out.append({"y": (yard.y + int(CAVERN[k][2])) * CombatSim.UNITS_PER_PX, "draw": func(canvas):
			var f := _god_fight(p)
			if f != null:
				_cavern_piece(p, canvas, f, k)})
	for i in 9:
		if i == 4:
			continue
		var near: int = yard.y + (i / 3 - 1) * u.slab_gap + u.slab_half
		out.append({"y": near * CombatSim.UNITS_PER_PX, "draw": func(canvas):
			var f := _god_fight(p)
			if f != null and i < f.slabs.size():
				_risen_slab(p, canvas, f.slabs[i], u)})
	return out


## A risen slab stands over the floor.
static func _risen_slab(p, canvas: CanvasItem, s: Dictionary, u: UlgrimGod) -> void:
	if s.state != 2:
		return
	var base: Vector2 = p.at(Vector2(s.pos) + Vector2(0, u.slab_half))
	var rise = minf(1.0, float(u.rise_ticks - s.ticks) / 20.0) * minf(1.0, float(s.ticks) / 20.0)
	var w = float(u.slab_half) * 2.0
	p._shadow(canvas, base, w * 0.5)
	p._box(canvas, base, w, 110.0 * rise, w * _y(p), p.c(&"rocks").darkened(0.1), p.c(&"rocks").lightened(0.15))


static func air_god(p, canvas: CanvasItem, f: UlgrimFight) -> void:
	# Rock fists come down on the marked blows.
	for st in f.strikes:
		if st.ticks <= 26:
			_fist(p, canvas, p.at(Vector2(st.pos)), float(st.ticks) * 9.0)
	for r in f.rocks:
		if r.ticks <= 26:
			_fist(p, canvas, p.at(Vector2(r.pos)), float(r.ticks) * 9.0, 0.7)
	# His Heart, open in phase 5: a glow on his chest.
	if f.phase_no == 5 and f.open:
		var heart: Vector2 = p.at(Vector2(p.sim.fighters[f.boss].pos / CombatSim.UNITS_PER_PX)) + Vector2(0, -190)
		for i in 4:
			canvas.draw_circle(heart, 110.0 - i * 24.0, Color(1, 0.95, 0.7, 0.10 + 0.1 * i))


static func _fist(p, canvas: CanvasItem, s: Vector2, lift: float, scale := 1.0) -> void:
	var top = s + Vector2(0, -lift)
	p._shadow(canvas, s, 40.0 * scale)
	p._poly(canvas, [top + Vector2(-34, -10) * scale, top + Vector2(34, -10) * scale, top + Vector2(38, -60) * scale, top + Vector2(-38, -60) * scale], p.c(&"rocks").darkened(0.05))
	for k in 4:
		p._poly(canvas, [top + Vector2(-34 + k * 18, -4) * scale, top + Vector2(-18 + k * 18, -4) * scale, top + Vector2(-20 + k * 18, 12) * scale, top + Vector2(-34 + k * 18, 12) * scale],
			p.c(&"rocks").lightened(0.12), false)
	p._poly(canvas, [top + Vector2(-26, -60) * scale, top + Vector2(26, -60) * scale, top + Vector2(18, -150) * scale, top + Vector2(-18, -150) * scale], p.c(&"rocks").darkened(0.18))


## The cavern around him (2026-11-12: Ulgrim is the capped Cave Toad, no longer a mountain with a face): great mushroom
## caps on thick stalks, indigo with pale spots like his own, and tall cyan crystal columns whose faint glow takes the
## colour of the phase (white when his Heart is open). They stand on his two flanks, a little behind him, where the
## fight's camera shows them (a row far behind him was off the screen and behind his own body); each sorts by depth
## with the fighters. Plain bold shapes, darker and quieter than he is so he stays the one to look at.
## Each: kind, x and y from the middle of his yard (px), height, width.
const CAVERN := [
	[&"cap", -600, 40, 200.0, 200.0], [&"column", -760, 120, 260.0, 42.0], [&"cap", -780, -130, 170.0, 150.0],
	[&"column", -450, -130, 230.0, 36.0], [&"column", 560, -20, 280.0, 46.0], [&"cap", 700, 100, 190.0, 180.0],
	[&"column", 790, -110, 230.0, 38.0], [&"cap", 460, -160, 160.0, 140.0]]


static func _cavern_piece(p, canvas: CanvasItem, f: UlgrimFight, k: int) -> void:
	var e: Array = CAVERN[k]
	var base: Vector2 = p.at(Vector2(f.center) + Vector2(e[1], e[2]))
	var h: float = e[3]
	var w: float = e[4]
	if not p._vis(base, h + w):
		return
	p._shadow(canvas, base, w * 0.3)
	if e[0] == &"cap":
		var stalk := Color(0.2, 0.2, 0.26)
		var cap := Color(0.2, 0.15, 0.34)
		var top: Vector2 = base + Vector2(0, -h * (1.0 + 0.015 * sin(p.tick_now * 0.03 + k)))
		p._poly(canvas, [base + Vector2(-w * 0.1, 0), top + Vector2(-w * 0.07, 0), top + Vector2(w * 0.07, 0), base + Vector2(w * 0.1, 0)], stalk)
		p._ellipse(canvas, top + Vector2(0, 5), w * 0.32, w * 0.1, cap.darkened(0.3), false)
		p._ellipse(canvas, top, w * 0.5, w * 0.21, cap)
		for q in 4:
			p._ellipse(canvas, top + Vector2((p._unit(k, q) - 0.5) * w * 0.55, -w * 0.06 - p._unit(q, k + 5) * w * 0.07),
				w * 0.045, w * 0.025, Color(0.62, 0.6, 0.78), false)
		return
	# A crystal column, its glow the phase's colour.
	var col: Color = [p.c(&"flame_orange"), p.c(&"flame_red"), p.c(&"flame_green"), p.c(&"flame_blue"), p.c(&"bone")][clampi(f.phase_no - 1, 0, 4)]
	var power = 1.0 if f.rest == 0 else 0.35
	if f.phase_no == 5 and f.open:
		col = Color(1, 1, 0.9)
	var cyan := Color(0.2, 0.55, 0.62)
	for i in 3:
		canvas.draw_circle(base + Vector2(0, -h * 0.55), h * (0.5 - i * 0.12), Color(col, (0.035 + 0.03 * i) * power))
	p._poly(canvas, [base + Vector2(-w, 0), base + Vector2(-w * 0.8, -h * 0.82), base + Vector2(0, -h), base + Vector2(w * 0.8, -h * 0.82), base + Vector2(w, 0)], cyan.darkened(0.35))
	p._poly(canvas, [base + Vector2(0, 0), base + Vector2(0, -h), base + Vector2(w * 0.8, -h * 0.82), base + Vector2(w, 0)], cyan.darkened(0.15), false)
	p._poly(canvas, [base + Vector2(-w * 0.55, -h * 0.2), base + Vector2(-w * 0.45, -h * 0.7), base + Vector2(-w * 0.2, -h * 0.75), base + Vector2(-w * 0.25, -h * 0.2)], cyan.lightened(0.15), false)
