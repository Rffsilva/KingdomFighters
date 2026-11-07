class_name EmberPainter
extends RefCounted
## The Ember Marches' yards and the Throne of Cinders, drawn (docs/design/ember-marches.md): the contract on its
## player, the lava tide and its islands, the court's verdict, the anvil's glow; Zul'Vahar's throne, gavel lines,
## clock of fire, pylons and the rule on the floor. View only: it reads the fight's state (DemonBoss, ZulVaharFight),
## never writes it. WorldPainter calls `floor` under the fighters and `air` over them.


const ArenaView := preload("res://scripts/game/arena_view.gd")


static func is_ember(field: FieldBoss) -> bool:
	return field is DemonBoss or field is ZulVaharFight


static func draw_floor(p, canvas: CanvasItem, field: FieldBoss, radius: float) -> void:
	var s = p.at(Vector2(field.center))
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(p.c(&"ink"), 0.5), 5.0)
	canvas.draw_set_transform(Vector2.ZERO)
	if field is ZulVaharFight:
		_zul_floor(p, canvas, field)
		return
	var boss: FighterState = p.sim.fighters[field.boss]
	var bs = p.at(Vector2(boss.pos / CombatSim.UNITS_PER_PX))
	match field.id:
		&"brimstone":
			_tide(p, canvas, field)
		&"magistrate":
			if field.verdict != &"idle":
				var col = p.c(&"flame_orange") if field.verdict == &"warn" else p.c(&"flame_red")
				var pulse := 0.5 + 0.5 * sin(p.tick_now * 0.3)
				p._ground_ellipse(canvas, field.center, radius * 0.92, Color(col, 0.05 + 0.1 * pulse), Color(col, 0.7), 4.0)
		&"axel":
			var col = p.c(&"iron")
			match field.armor:
				&"glow":
					col = p.c(&"fire")
				&"open":
					col = p.c(&"gold")
			var r := float(DemonBoss.RING_PX) * (1.0 + (0.06 * sin(p.tick_now * 0.4) if field.armor == &"glow" else 0.0))
			p._ground_ellipse(canvas, field.center, r, Color(col, 0.1 if field.armor != &"cold" else 0.04), Color(col, 0.85), 4.0)
			if field.armor == &"glow":
				canvas.draw_arc(bs + Vector2(0, -60), 80.0, -PI / 2, -PI / 2 + TAU * minf(1.0, float(field.reforged) / DemonBoss.REFORGE_HITS), 24, p.c(&"gold"), 5.0)
		&"cinderwick":
			pass


static func _tide(p, canvas: CanvasItem, field: DemonBoss) -> void:
	var lava = p.c(&"water")
	var level := 0.0
	if field.tide == &"warn":
		level = 0.2 + 0.2 * (1.0 - float(field.timer) / DemonBoss.WARN_TICKS)
	elif field.tide == &"flood":
		level = 0.6
	if level > 0.0:
		var r := float(field.radius) * 0.97
		p._ground_ellipse(canvas, field.center, r, Color(lava, level), Color(p.c(&"fire"), 0.8), 4.0)
		for k in 9:
			var a: float = TAU * k / 9.0 + p.tick_now * 0.01
			var q := Vector2(field.center) + Vector2(cos(a), sin(a)) * r * (0.35 + 0.1 * float(k % 3))
			p._ground_ellipse(canvas, Vector2i(q), 40.0 + 12.0 * sin(p.tick_now * 0.1 + k), Color(p.c(&"fire"), level * 0.5))
	for k in field.islands.size():
		var dry := field.dry.has(k)
		var lit := dry and field.tide != &"ebb"
		var col = p.c(&"stone") if not lit else p.c(&"bone")
		p._ground_ellipse(canvas, field.islands[k], float(DemonBoss.ISLAND_RADIUS), Color(col, 0.55 if lit else 0.3),
			Color(p.c(&"gold") if lit else p.c(&"ink"), 0.95 if lit else 0.5), 4.0 if lit else 2.0)


static func draw_air(p, canvas: CanvasItem, field: FieldBoss) -> void:
	if field is ZulVaharFight:
		_zul_air(p, canvas, field)
		return
	if field.id == &"cinderwick" and field.marked >= 0:
		var who: FighterState = p.sim.fighters[field.marked]
		var ws = p.at(Vector2(who.pos / CombatSim.UNITS_PER_PX))
		var boss: FighterState = p.sim.fighters[field.boss]
		var bs = p.at(Vector2(boss.pos / CombatSim.UNITS_PER_PX))
		canvas.draw_line(ws + Vector2(0, -40), bs + Vector2(0, -60), Color(p.c(&"flame_red"), 0.5), 3.0)
		canvas.draw_arc(ws + Vector2(0, -50), 30.0, 0.0, TAU, 20, Color(p.c(&"flame_red"), 0.9), 3.0)
		var share := float(field.paid) / DemonBoss.CONTRACT_HITS
		canvas.draw_arc(ws + Vector2(0, -50), 38.0, -PI / 2, -PI / 2 + TAU * share, 20, p.c(&"gold"), 4.0)
		var due := float(field.contract_left) / DemonBoss.CONTRACT_TICKS
		canvas.draw_arc(ws + Vector2(0, -50), 46.0, -PI / 2, -PI / 2 + TAU * due, 20, Color(p.c(&"bone"), 0.8), 2.0)
	elif field.id == &"magistrate" and field.verdict != &"idle":
		var boss2: FighterState = p.sim.fighters[field.boss]
		var s = p.at(Vector2(boss2.pos / CombatSim.UNITS_PER_PX)) + Vector2(0, -150)
		var lift := 1.0 - float(field.timer) / DemonBoss.VERDICT_WARN if field.verdict == &"warn" else 1.0
		# The gavel hangs over his head while a verdict holds; its head says the rule's mark.
		canvas.draw_line(s, s + Vector2(30, 24 - 20 * lift), p.c(&"wood_dark"), 6.0)
		canvas.draw_rect(Rect2(s + Vector2(18, 10 - 20 * lift), Vector2(36, 22)), p.c(&"iron"))
		_rule_mark(p, canvas, field.rule, s + Vector2(-30, -20))


## A little mark for a rule above whoever reads it: legs (still), a fist (no striking), a shield (no defending),
## a dash (no dodging), a cross (no healing).
static func _rule_mark(p, canvas: CanvasItem, rule: StringName, at: Vector2) -> void:
	var col = p.c(&"flame_red")
	canvas.draw_circle(at, 22.0, Color(0, 0, 0, 0.5))
	canvas.draw_arc(at, 22.0, 0.0, TAU, 20, col, 3.0)
	match rule:
		ClauseRules.STILL:
			canvas.draw_line(at + Vector2(-8, -12), at + Vector2(-8, 12), p.c(&"bone"), 4.0)
			canvas.draw_line(at + Vector2(8, -12), at + Vector2(8, 12), p.c(&"bone"), 4.0)
		ClauseRules.ATTACK:
			canvas.draw_line(at + Vector2(-10, 10), at + Vector2(10, -10), p.c(&"bone"), 5.0)
			canvas.draw_line(at + Vector2(-12, -2), at + Vector2(-2, -12), p.c(&"bone"), 3.0)
		ClauseRules.DEFEND:
			canvas.draw_arc(at, 11.0, PI * 0.1, PI * 0.9, 8, p.c(&"bone"), 4.0)
			canvas.draw_line(at + Vector2(-11, 3), at + Vector2(11, 3), p.c(&"bone"), 3.0)
		ClauseRules.DODGE:
			for j in 3:
				canvas.draw_line(at + Vector2(-12 + j * 6.0, 8), at + Vector2(-4 + j * 6.0, -8), p.c(&"bone"), 3.0)
		_:
			canvas.draw_line(at + Vector2(-8, 0), at + Vector2(8, 0), p.c(&"bone"), 4.0)
			canvas.draw_line(at + Vector2(0, -8), at + Vector2(0, 8), p.c(&"bone"), 4.0)
	canvas.draw_line(at + Vector2(-16, -16), at + Vector2(16, 16), col, 3.0)


# --- Zul'Vahar ---

static func _zul_floor(p, canvas: CanvasItem, f: ZulVaharFight) -> void:
	var s = p.at(Vector2(f.center))
	if not p._vis(s, 800.0):
		return
	var breath := 1.0 + 0.02 * sin(p.tick_now * 0.04)
	# The throne: a dais of black glass with ember seams, and the crown's light under him.
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 360.0 * breath, Color(p.c(&"ink"), 0.4))
	canvas.draw_circle(Vector2.ZERO, 310.0 * breath, p.c(&"stone").darkened(0.6))
	canvas.draw_circle(Vector2(0, -8), 220.0 * breath, p.c(&"stone").darkened(0.75))
	for k in 8:
		var a := TAU * k / 8.0
		canvas.draw_line(Vector2(cos(a), sin(a)) * 60.0, Vector2(cos(a), sin(a)) * 300.0,
			Color(p.c(&"fire"), 0.25 + 0.15 * sin(p.tick_now * 0.05 + k)), 3.0)
	canvas.draw_set_transform(Vector2.ZERO)
	p._ground_ellipse(canvas, f.center, float(p.sim.config.arena_half_width), Color(0, 0, 0, 0), Color(p.c(&"ink"), 0.6), 6.0)
	for lane in f.lanes:
		var warn := 1.0 - float(lane.ticks) / float(f.zul.lane_telegraph)
		var half := float(lane.half)
		var span := float(p.sim.config.arena_half_width)
		var a := Vector2(lane.pos) + (Vector2(-span, 0) if lane.horizontal else Vector2(0, -span))
		var b := Vector2(lane.pos) + (Vector2(span, 0) if lane.horizontal else Vector2(0, span))
		var off := Vector2(0, half) if lane.horizontal else Vector2(half, 0)
		p._poly(canvas, [p.at(a - off), p.at(b - off), p.at(b + off), p.at(a + off)],
			Color(p.c(&"flame_red"), 0.12 + 0.4 * clampf(warn, 0.0, 1.0)), false)
	if f.phase_no == 2 or f.phase_no == 5:
		var count: int = f.zul.clock_hands if f.phase_no == 2 else f.zul.final_hands
		var armed := f.phase_ticks >= f.zul.hand_grace
		for h in count:
			var tip := Vector2(f.hand_tip(h, count))
			var w := float(f.zul.hand_half_px)
			var dir := (tip - Vector2(f.center)).normalized()
			var nrm := Vector2(-dir.y, dir.x) * w
			var col = p.c(&"flame_orange") if armed else p.c(&"smoke")
			p._poly(canvas, [p.at(Vector2(f.center) - nrm), p.at(tip - nrm), p.at(tip + nrm), p.at(Vector2(f.center) + nrm)],
				Color(col, 0.55 if armed else 0.12), false)
			p._poly(canvas, [p.at(Vector2(f.center) - nrm * 0.3), p.at(tip - nrm * 0.3), p.at(tip + nrm * 0.3), p.at(Vector2(f.center) + nrm * 0.3)],
				Color(p.c(&"fire"), 0.8 if armed else 0.1), false)
	for py in f.pylon_list:
		var feeding: bool = py.cut <= 0
		p._ground_ellipse(canvas, py.pos, float(f.zul.pylon_cut_px), Color(p.c(&"gold"), 0.1 if feeding else 0.02),
			Color(p.c(&"flame_red") if feeding else p.c(&"smoke"), 0.7), 3.0)


static func _zul_air(p, canvas: CanvasItem, f: ZulVaharFight) -> void:
	for py in f.pylon_list:
		var ps = p.at(Vector2(py.pos))
		var feeding: bool = py.cut <= 0
		var bs = p.at(Vector2(f.center))
		p._shadow(canvas, ps, 28.0)
		p._poly(canvas, [ps + Vector2(-16, 0), ps + Vector2(16, 0), ps + Vector2(9, -90), ps + Vector2(-9, -90)], p.c(&"stone").darkened(0.5))
		canvas.draw_circle(ps + Vector2(0, -98), 12.0, p.c(&"flame_red") if feeding else p.c(&"smoke"))
		if feeding:
			canvas.draw_line(ps + Vector2(0, -98), bs + Vector2(0, -200), Color(p.c(&"flame_red"), 0.5 + 0.2 * sin(p.tick_now * 0.3)), 4.0)
		elif py.cut > 0:
			canvas.draw_arc(ps + Vector2(0, -98), 18.0, -PI / 2, -PI / 2 + TAU * float(py.cut) / f.zul.pylon_cut_ticks, 16, p.c(&"gold"), 3.0)
	# The rule being read, as a mark above every player it binds.
	if f.rule != &"" and f.rule_state != &"idle":
		for pl in f.runner.players:
			var fs: FighterState = p.sim.fighters[pl]
			if fs.status != FighterState.Status.KO:
				_rule_mark(p, canvas, f.rule, p.at(Vector2(fs.pos / CombatSim.UNITS_PER_PX)) + Vector2(0, -110))
	if f.phase_no == 1 or f.phase_no == 3:
		var rule := ClauseRules.DODGE if f.phase_no == 1 else ClauseRules.HEAL
		for pl in f.runner.players:
			var fs2: FighterState = p.sim.fighters[pl]
			if fs2.status != FighterState.Status.KO:
				_rule_mark(p, canvas, rule, p.at(Vector2(fs2.pos / CombatSim.UNITS_PER_PX)) + Vector2(0, -110))


## Camp set dressing for the demon zone (view only): a brimstone vent, a contract pillar and a cauldron of souls.
static func decor(p, canvas: CanvasItem, kind: StringName, s: Vector2, seed_v: int) -> void:
	match kind:
		&"brimstone_vent":
			p._shadow(canvas, s, 40.0)
			p._ellipse(canvas, s + Vector2(0, -4), 44.0, 16.0, p.c(&"rocks").darkened(0.3))
			p._ellipse(canvas, s + Vector2(0, -6), 28.0, 9.0, p.c(&"water"))
			var puff := float((p.tick_now / 6 + seed_v) % 10) / 10.0
			canvas.draw_circle(s + Vector2(sin(puff * 6.0) * 6.0, -14.0 - 70.0 * puff), 10.0 + 14.0 * puff, Color(p.c(&"smoke"), 0.35 * (1.0 - puff)))
		&"contract_pillar":
			p._shadow(canvas, s, 30.0)
			p._poly(canvas, [s + Vector2(-22, 0), s + Vector2(22, 0), s + Vector2(16, -130), s + Vector2(-16, -130)], p.c(&"stone").darkened(0.35))
			p._poly(canvas, [s + Vector2(0, 0), s + Vector2(22, 0), s + Vector2(16, -130), s + Vector2(0, -130)], p.c(&"stone").darkened(0.5), false)
			for k in 4:
				canvas.draw_line(s + Vector2(-10, -30 - k * 26.0), s + Vector2(10, -30 - k * 26.0), Color(p.c(&"flame_red"), 0.5 + 0.4 * sin(p.tick_now * 0.06 + k + seed_v)), 3.0)
		&"soul_cauldron":
			p._shadow(canvas, s, 42.0)
			p._ellipse(canvas, s + Vector2(0, -28), 40.0, 30.0, p.c(&"iron").darkened(0.4))
			p._ellipse(canvas, s + Vector2(0, -52), 34.0, 12.0, p.c(&"flame_green"), false)
			canvas.draw_circle(s + Vector2(sin(p.tick_now * 0.05 + seed_v) * 10.0, -64.0 - 6.0 * sin(p.tick_now * 0.09)), 6.0, Color(p.c(&"flame_green"), 0.6))
