class_name OrcYards
extends RefCounted
## The view of the Bloodfields' yards and of Gor'Thak's arena (docs/design/orc-lands.md), drawn for WorldPainter: every
## mechanic gets a visible cause, never only a floor mark (skill boss-animation). Reads the controllers (`OrcBoss`,
## `GorthakFight`), never writes them. View only; colors come from the region's palette.

const SHELTER := OrcBoss.SHELTER_PX
## Helpers whose body is drawn here, so the orc figure behind them stays hidden (ArenaView.SCENE_DRAWN).
const SCENE_DRAWN: Array[StringName] = [&"war_drum", &"orc_catapult"]

var p  # the WorldPainter (untyped: its methods are called by name)
var tick_now: int:
	get:
		return p.tick_now


func _init(painter) -> void:
	p = painter


func _s(world: Vector2i) -> Vector2:
	return p.at(Vector2(world))


func _ring_of(canvas: CanvasItem, world: Vector2i, r: float, fill: Color, line: Color, width := 3.0) -> void:
	p._ground_ellipse(canvas, world, r, fill, line, width)


# --- The field bosses ---

## On the ground, under the fighters.
func yard_floor(canvas: CanvasItem, f: OrcBoss, camp: Dictionary) -> void:
	var c: Callable = p.c
	_ring_of(canvas, camp.center, float(camp.radius), Color(0, 0, 0, 0), Color(c.call(&"ink"), 0.35), 4.0)
	match f.id:
		&"brakka":
			_banner_floor(canvas, f)
		&"urzha":
			_drum_floor(canvas, f, camp)
		&"gorrek":
			_twin_floor(canvas, f)
		&"hakka":
			_rage_floor(canvas, f)


## In the air, over the fighters.
func yard_air(canvas: CanvasItem, f: OrcBoss) -> void:
	match f.id:
		&"brakka":
			_banner_air(canvas, f)
		&"urzha":
			_drum_air(canvas, f)
		&"gorrek":
			_twin_air(canvas, f)
		&"hakka":
			_rage_air(canvas, f)


func _banner_floor(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	for k in 4:
		var post := _s(f._ring(f.center, k * 2 + 1, 8, OrcBoss.POST_RING))
		p._ellipse(canvas, post, 14.0, 6.0, Color(c.call(&"ink"), 0.6), false)
	var at := f.banner_at()
	if f.banner == &"up":
		var pulse := 0.5 + 0.5 * sin(tick_now * 0.08)
		_ring_of(canvas, at, float(OrcBoss.RALLY_RADIUS), Color(c.call(&"pennant_a"), 0.08 + 0.05 * pulse), Color(c.call(&"pennant_a"), 0.55), 3.0)
		if f.cut > 0:
			# The post being held: a ring that closes as the banner is cut.
			var share := float(f.cut) / float(OrcBoss.CUT_TICKS)
			_ring_of(canvas, at, float(OrcBoss.CUT_RADIUS), Color(c.call(&"bone"), 0.12 * share), Color(c.call(&"bone"), 0.9), 5.0 * share + 2.0)
		else:
			_ring_of(canvas, at, float(OrcBoss.CUT_RADIUS), Color(0, 0, 0, 0), Color(c.call(&"bone"), 0.35), 2.0)
	else:
		_ring_of(canvas, at, float(OrcBoss.CUT_RADIUS), Color(0, 0, 0, 0), Color(c.call(&"ink"), 0.5), 2.0)


func _banner_air(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	var s: Vector2 = _s(f.banner_at())
	if not p._vis(s, 200.0):
		return
	p._shadow(canvas, s, 24.0)
	if f.banner == &"up":
		# A tall pole with a skull on top and a red cloth that streams.
		var top := s + Vector2(0, -150)
		canvas.draw_line(s, top, c.call(&"wood_dark"), 7.0)
		canvas.draw_line(s, top, c.call(&"wood"), 3.0)
		var wave := sin(tick_now * 0.1) * 8.0
		p._poly(canvas, [top + Vector2(3, 4), top + Vector2(70, 10 + wave), top + Vector2(58, 34), top + Vector2(76, 58 - wave), top + Vector2(3, 62)], c.call(&"pennant_a"))
		p._poly(canvas, [top + Vector2(10, 26), top + Vector2(46, 28 + wave * 0.5), top + Vector2(10, 42)], c.call(&"bone"), false)
		canvas.draw_circle(top + Vector2(0, -8), 9.0, c.call(&"bone"))
		canvas.draw_circle(top + Vector2(-3, -9), 2.2, c.call(&"ink"))
		canvas.draw_circle(top + Vector2(3, -9), 2.2, c.call(&"ink"))
	else:
		# The banner lies felled, its cloth on the ground.
		canvas.draw_line(s + Vector2(-60, 10), s + Vector2(40, -4), c.call(&"wood_dark"), 6.0)
		p._poly(canvas, [s + Vector2(-60, 6), s + Vector2(-10, 12), s + Vector2(-20, 26), s + Vector2(-70, 24)], c.call(&"pennant_a").darkened(0.3))


func _drum_floor(canvas: CanvasItem, f: OrcBoss, camp: Dictionary) -> void:
	var c: Callable = p.c
	for d in f.drums:
		if d.up:
			var warn := f.slam == &"slam"
			_ring_of(canvas, d.pos, float(SHELTER), Color(c.call(&"gold"), 0.18 if warn else 0.07),
				Color(c.call(&"gold"), 0.95 if warn else 0.4), 3.0)
	if f.slam == &"slam":
		# The yard turns red as the slam gathers; the shelters stay clear.
		var share := 1.0 - float(f.slam_ticks) / float(OrcBoss.SLAM_TELEGRAPH)
		_ring_of(canvas, camp.center, float(camp.radius), Color(c.call(&"flame_red"), 0.08 + 0.3 * share), Color(c.call(&"flame_red"), 0.9), 4.0)


func _drum_air(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	for d in f.drums:
		var s: Vector2 = _s(d.pos)
		if not p._vis(s, 140.0):
			continue
		p._shadow(canvas, s, 34.0)
		if d.up:
			var beat := maxf(0.0, 1.0 - float((f.tick - 0) % 60) / 60.0) * (0.0 if f.stacks == 0 else 1.0)
			p._ellipse(canvas, s + Vector2(0, -22), 34.0 + 3.0 * beat, 16.0 + 3.0 * beat, c.call(&"hide_dark"))
			p._box(canvas, s + Vector2(0, -2), 64.0, 26.0, 22.0, c.call(&"hide"), c.call(&"bone"))
			for j in 5:
				var x := -26.0 + j * 13.0
				canvas.draw_line(s + Vector2(x, -22), s + Vector2(x + 4, -4), c.call(&"rust"), 2.0)
			for h in int(d.hits):
				canvas.draw_circle(s + Vector2(-12 + h * 12.0, -44), 4.0, c.call(&"flame_red"))
		else:
			p._ellipse(canvas, s, 34.0, 12.0, Color(c.call(&"ink"), 0.6), false)
			canvas.draw_line(s + Vector2(-26, -4), s + Vector2(24, 6), c.call(&"hide_dark"), 5.0)
	# The chant: a pip for each beat above her.
	var u := _s(f._px(f.boss))
	if f.stacks > 0 and p._vis(u, 200.0):
		for k in OrcBoss.CHANT_MAX:
			var col: Color = c.call(&"flame_orange") if k < f.stacks else Color(c.call(&"ink"), 0.5)
			canvas.draw_circle(u + Vector2(-50 + k * 20.0, -170), 6.0, col)


func _twin_floor(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	if f.twin < 0:
		return
	var a := _s(f._px(f.boss))
	var b := _s(f._px(f.twin))
	var live := f.bond != &"bonded"
	# The blood bond: a red cord between the brothers, taut and bright when one has fallen.
	var width := 3.0 if live else 6.0
	canvas.draw_line(a, b, Color(c.call(&"flame_red"), 0.45 if live else 0.95), width)


func _twin_air(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	if f.bond != &"bonded":
		return
	var other: int = f.twin if f.fallen == f.boss else f.boss
	var s := _s(f._px(other))
	var share := float(f.bond_ticks) / float(OrcBoss.BOND_TICKS)
	canvas.draw_arc(s + Vector2(0, -60), 60.0, -PI / 2, -PI / 2 + TAU * share, 32, Color(c.call(&"flame_red"), 0.95), 6.0)
	var lie := _s(f._px(f.fallen))
	canvas.draw_arc(lie, 40.0 + 4.0 * sin(tick_now * 0.3), 0.0, TAU, 20, Color(c.call(&"flame_red"), 0.8), 3.0)


func _rage_floor(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	var boss := _s(f._px(f.boss))
	for s in f.escorts:
		if p.runner._alive(s):
			# The ward cord: each living escort feeds his Barrier.
			var e := _s(f._px(s))
			canvas.draw_line(e, boss, Color(c.call(&"gold"), 0.35), 2.0)
	if f.rage > 0:
		var heat := float(f.rage) / float(OrcBoss.RAGE_MAX)
		_ring_of(canvas, f._px(f.boss), 90.0 + 60.0 * heat, Color(c.call(&"flame_red"), 0.1 + 0.2 * heat), Color(c.call(&"flame_red"), 0.9), 3.0)


func _rage_air(canvas: CanvasItem, f: OrcBoss) -> void:
	var c: Callable = p.c
	var u := _s(f._px(f.boss))
	if not p._vis(u, 200.0):
		return
	for k in OrcBoss.RAGE_MAX:
		var col: Color = c.call(&"flame_red") if k < f.rage else Color(c.call(&"ink"), 0.5)
		canvas.draw_circle(u + Vector2(-40 + k * 20.0, -170), 6.0, col)


# --- Gor'Thak, the Red Maw ---

## The floor of the arena: the arena's rim, the lane of the charge, the blows warned on the ground.
func god_floor(canvas: CanvasItem, fight: GorthakFight, sim: CombatSim) -> void:
	var c: Callable = p.c
	_ring_of(canvas, fight.center, float(sim.config.arena_half_width), Color(0, 0, 0, 0), Color(c.call(&"ink"), 0.6), 6.0)
	_maw_floor(canvas, fight)
	for fm in fight.formations:
		if fm.kind == &"charge" and (fm.state == &"aim" or fm.state == &"rest"):
			var share := 1.0 - float(fm.timer) / float(GorthakFight.LANE_AIM) if fm.state == &"aim" else 0.0
			var dir := Vector2(fm.dir) / 1000.0
			var perp := Vector2(-dir.y, dir.x)
			var half := float(GorthakFight.RIDERS * GorthakFight.RIDER_SPACING) * 0.5
			var a := Vector2(fm.pos)
			var b := a + dir * float(sim.config.arena_half_width) * 2.0
			p._poly(canvas, [p.at(a - perp * half), p.at(b - perp * half), p.at(b + perp * half), p.at(a + perp * half)],
				Color(c.call(&"flame_red"), 0.08 + 0.3 * share), false)
	for st in fight.strikes:
		var warn := 1.0 - float(st.ticks) / 90.0
		var col: Color = c.call(&"flame_red")
		_ring_of(canvas, st.pos, float(st.radius), Color(col, 0.15 + 0.35 * clampf(warn, 0.0, 1.0)), Color(col, 0.9), 3.0)
		if st.kind == &"boulder":
			canvas.draw_line(p.at(Vector2(st.pos)), p.at(Vector2(st.pos)) + Vector2(0, -6), Color(col, 0.0), 1.0)
	for fm in fight.formations:
		if fm.kind == &"tide" or fm.kind == &"wall":
			var dir := Vector2(fm.dir) / 1000.0
			var perp := Vector2(-dir.y, dir.x)
			var half := float(fm.size) * 55.0
			var a := Vector2(fm.pos)
			p._poly(canvas, [p.at(a - perp * half), p.at(a + perp * half), p.at(a + perp * half - dir * 40.0), p.at(a - perp * half - dir * 40.0)],
				Color(c.call(&"iron"), 0.35), false)


## The Maw behind him: a great iron gate with a mouth that glows while the window is open, and a shield of
## banners and iron while it is shut. View only.
func _maw_floor(canvas: CanvasItem, fight: GorthakFight) -> void:
	var c: Callable = p.c
	var s := _s(fight.center)
	if not p._vis(s, 600.0):
		return
	var open := float(fight.window) / float(GorthakFight.WINDOW_TICKS)
	var glow := 0.15 + 0.5 * clampf(open * 3.0, 0.0, 1.0)
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, p.ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 330.0, Color(c.call(&"ink"), 0.4))
	canvas.draw_circle(Vector2.ZERO, 290.0, c.call(&"rust").darkened(0.45))
	canvas.draw_circle(Vector2.ZERO, 230.0, Color(c.call(&"flame_red"), glow))
	canvas.draw_arc(Vector2.ZERO, 290.0, 0.0, TAU, 48, Color(c.call(&"flame_red"), 0.4 + 0.5 * open), 6.0)
	canvas.draw_set_transform(Vector2.ZERO)
	for k in 14:
		var a := TAU * k / 14.0
		var r := 270.0
		var base := s + Vector2(cos(a) * r, sin(a) * r * p.ArenaView.Y_SCALE)
		p._poly(canvas, [base + Vector2(-9, 0), base + Vector2(9, 0), base + Vector2(0, -46 - 8.0 * open)], c.call(&"bone"), false)


## Over the fighters: the catapults, the guard around the god while a formation stands, and the window's flare.
func god_air(canvas: CanvasItem, fight: GorthakFight) -> void:
	var c: Callable = p.c
	var boss_at := _s(fight.center)
	if fight.rest == 0 and fight.window == 0 and p._vis(boss_at, 400.0):
		# Guarded: a faint dome of shields about him.
		var pulse := 0.5 + 0.5 * sin(tick_now * 0.1)
		for k in 10:
			var a := TAU * k / 10.0 + tick_now * 0.01
			var sp := boss_at + Vector2(cos(a) * 120.0, sin(a) * 120.0 * p.ArenaView.Y_SCALE - 130.0)
			p._ellipse(canvas, sp, 16.0, 22.0, Color(c.call(&"iron"), 0.35 + 0.2 * pulse), false)
	elif fight.window > 0 and p._vis(boss_at, 400.0):
		var open := float(fight.window) / float(GorthakFight.WINDOW_TICKS)
		canvas.draw_arc(boss_at + Vector2(0, -150), 130.0 + 10.0 * sin(tick_now * 0.2), 0.0, TAU, 32,
			Color(c.call(&"flame_red"), 0.5 + 0.4 * open), 5.0)
	for fm in fight.formations:
		if fm.kind != &"battery":
			continue
		for slot in fm.members:
			if fight.runner._alive(slot):
				_catapult(canvas, _s(fight._px(slot)), fight, fm)


func _catapult(canvas: CanvasItem, s: Vector2, fight: GorthakFight, fm: Dictionary) -> void:
	var c: Callable = p.c
	if not p._vis(s, 160.0):
		return
	p._shadow(canvas, s, 44.0)
	var wind := clampf(1.0 - float(fm.timer) / float(GorthakFight.CATAPULT_TELEGRAPH), 0.0, 1.0)
	p._box(canvas, s, 80.0, 30.0, 22.0, c.call(&"wood"), c.call(&"wood_dark"))
	for sx in [-30.0, 30.0]:
		p._ellipse(canvas, s + Vector2(sx, 2.0), 13.0, 13.0, c.call(&"wood_dark"))
	var arm := Vector2(-6.0 + 52.0 * wind, -70.0 + 40.0 * wind)
	canvas.draw_line(s + Vector2(0, -22), s + arm, c.call(&"wood"), 7.0)
	canvas.draw_circle(s + arm, 10.0, c.call(&"rust"))
	canvas.draw_circle(s + arm + Vector2(0, -8), 7.0, c.call(&"stone"))
