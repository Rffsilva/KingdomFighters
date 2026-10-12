extends Node2D
## Draws the combat sim with placeholder shapes and a debug HUD.
## Read-only: it never changes the sim, so art can be replaced freely.

## Squashes the vertical axis to fake the angled isometric camera.
## Closer to 1.0 = steeper camera.
const Y_SCALE := 0.8
const ARENA_CENTER := Vector2(640, 390)
const GRID_STEP := 80
const POPUP_LIFE := 45
## Frames the combo counter stays on screen after the combo ends.
const COMBO_LINGER := 60
const COMBO_COLOR := Color("ffd166")

const FIGHTER_COLORS: Array[Color] = [Color("2ec4b6"), Color("b5835a")]
const STARTUP_COLOR := Color("ffb347")
const HITBOX_ACTIVE_COLOR := Color(1.0, 0.2, 0.2, 0.45)
const HITBOX_STARTUP_COLOR := Color(1.0, 0.85, 0.2, 0.9)
const PARRY_COLOR := Color("6ec6ff")
const HITSTUN_COLOR := Color("ff5a5a")
const BLOCKSTUN_COLOR := Color("8fc9ff")
const KO_COLOR := Color("55525e")
const MANA_COLOR := Color("5b8def")
const HEAL_COLOR := Color("7bd88f")
const FIREBALL_COLOR := Color("ff8c3a")
const FIREBALL_CORE := Color("ffe08a")
## Projectile colors by action id (glow, core); others use the fireball's.
const PROJECTILE_COLORS := {
	&"super_fireball": [Color("4fc3ff"), Color("e8fbff")],
	&"thunder_god": [Color("7fb8ff"), Color("f4f9ff")],
	&"staff_heavy": [Color("a66cff"), Color("f0e2ff")],
	&"arcane_orb": [Color("a66cff"), Color("f0e2ff")],
	&"holy_pillar": [Color("ffd166"), Color("fffbe8")],
}
## Projectiles drawn as arrows (a shaft and a head) instead of a glowing ball.
const ARROWS := [&"hunting_bow_light", &"hunting_bow_medium", &"hunting_bow_heavy", &"retreating_shot",
	&"pinning_shot"]
const ARROW_COLOR := Color("e8d9b8")
## Multi-hit projectiles at least this fast (px/s) are drawn as beams, with a trail.
const BEAM_MIN_SPEED := 300
## Area attack colors by action id (ring, fill); others use lightning blue.
const AREA_COLORS := {
	&"cyclone_slash": [Color("f2f2f2"), Color("c8ccd4")],
	&"arcane_nova": [Color("e0c8ff"), Color("a66cff")],
	&"sacred_mace_heavy": [Color("fff1c2"), Color("ffd166")],
}
const SPECIAL_COLOR := Color("ffd166")
const ENRAGED_COLOR := Color(1.0, 0.25, 0.15)
## Buff aura colors by buff id; others use ENRAGED_COLOR.
const BUFF_COLORS := {&"thunder_god": Color("7fb8ff")}
## Area attacks that come down from the sky onto the user, by action id.
const SKY_STRIKES := [&"thunder_god"]
## Frames a lightning bolt on a hit stays on screen.
const BOLT_LIFE := 12
## Frames a strike from the sky (Holy Pillar) stays on screen.
const SKY_STRIKE_LIFE := 16
const LIGHTNING_COLOR := Color("e8f4ff")
const LIGHTNING_GLOW := Color(0.45, 0.7, 1.0, 0.45)
const RIG: SpriteRig = preload("res://art/human/rig.tres")
# Sprite tints by state.
const INVULNERABLE_TINT := Color(1.0, 1.0, 1.0, 0.45)
const HITSTUN_TINT := Color(1.0, 0.55, 0.55)
const BLOCKSTUN_TINT := Color(0.7, 0.85, 1.0)
const STARTUP_TINT := Color(1.0, 0.88, 0.65)
const RECOVERY_TINT := Color(0.7, 0.7, 0.78)
const ENRAGED_TINT := Color(1.0, 0.7, 0.65)

var sim: CombatSim
var show_hitboxes := true
## Shown in the header: the game only advances on "Step one frame".
var frame_by_frame := false
## For button names in the HUD.
var bindings: InputBindings
var _popups: Array[Dictionary] = []
## Small lightning bolts on hits (a buff's bonus damage): {pos, age}.
var _bolts: Array[Dictionary] = []
## Strikes from the sky on a spot (projectiles that don't move, e.g. Holy
## Pillar): {pos, colors, age}. Drawn for a while even when they hit at once.
var _sky_strikes: Array[Dictionary] = []
## Per fighter: the serial of the last action whose sky strike was added.
var _sky_strike_serials := {}
## Combo counter per defender index: {"hits": int, "age": int}. age counts
## frames since the combo ended (0 while it's still going).
var _combos := {}
var _font: Font
var _painter := CharacterPainter.new(RIG)
## Per fighter: {"pos": last position, "ticks": ticks spent walking}.
var _walking := {}


func _ready() -> void:
	_font = ThemeDB.fallback_font


func _process(_delta: float) -> void:
	queue_redraw()


func clear_popups() -> void:
	_popups.clear()
	_bolts.clear()
	_sky_strikes.clear()
	_sky_strike_serials.clear()
	_combos.clear()
	_walking.clear()


## Called after every sim step with that step's events.
func on_step(events: Array[Dictionary]) -> void:
	for p in _popups:
		p.age += 1
	_popups = _popups.filter(func(p): return p.age < POPUP_LIFE)
	for b in _bolts:
		b.age += 1
	_bolts = _bolts.filter(func(b): return b.age < BOLT_LIFE)
	for st in _sky_strikes:
		st.age += 1
	_sky_strikes = _sky_strikes.filter(func(st): return st.age < SKY_STRIKE_LIFE)
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var proj := f.action.projectile if f.status == FighterState.Status.ACTION else null
		if (proj and proj.speed == 0 and f.action_tick > f.action.startup
				and _sky_strike_serials.get(i, -1) != f.action_serial):
			_sky_strike_serials[i] = f.action_serial
			var spot := f.pos + Facing.VECTORS[f.facing] * proj.spawn_distance * CombatSim.UNITS_PER_PX / Facing.SCALE
			_sky_strikes.append({"pos": spot, "radius": float(proj.radius), "age": 0,
				"colors": PROJECTILE_COLORS.get(f.action.id, [FIREBALL_COLOR, FIREBALL_CORE])})
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var w: Dictionary = _walking.get(i, {"pos": f.pos, "ticks": 0})
		var walking: bool = f.status == FighterState.Status.FREE and f.pos != w.pos
		w.ticks = w.ticks + 1 if walking else 0
		w.pos = f.pos
		_walking[i] = w
	for i in sim.fighters.size():
		var hits := sim.fighters[i].combo_hits
		if hits >= 2:
			_combos[i] = {"hits": hits, "age": 0}
		elif _combos.has(i):
			_combos[i].age += 1
			if _combos[i].age >= COMBO_LINGER:
				_combos.erase(i)
	for e in events:
		var target: FighterState = sim.fighters[e.target]
		match e.type:
			"hit":
				_popups.append(_popup("-%d" % e.damage, target.pos, HITSTUN_COLOR))
				if e.get("lightning", false):
					_bolts.append({"pos": target.pos, "age": 0})
			"parry":
				_popups.append(_popup("PARRY", target.pos, PARRY_COLOR))
			"block":
				_popups.append(_popup("BLOCK", target.pos, BLOCKSTUN_TINT.lightened(0.3)))
			"evade":
				var text := "DODGED"
				if target.parry_immunity_ticks > 0:
					text = "IMMUNE"
				elif target.in_invulnerable_frames():
					text = "INVULNERABLE"
				_popups.append(_popup(text, target.pos, Color.WHITE))
			"ko":
				_popups.append(_popup("KO", target.pos, Color.GOLD))
			"heal":
				_popups.append(_popup("+%d" % e.amount, target.pos, HEAL_COLOR))


func _popup(text: String, pos: Vector2i, color: Color) -> Dictionary:
	return {"text": text, "pos": pos, "color": color, "age": 0}


func to_screen(p: Vector2i) -> Vector2:
	return ARENA_CENTER + Vector2(p.x, p.y * Y_SCALE) / CombatSim.UNITS_PER_PX


func _draw() -> void:
	if sim == null:
		return
	_draw_floor()
	var order := range(sim.fighters.size())
	order.sort_custom(func(a, b): return sim.fighters[a].pos.y < sim.fighters[b].pos.y)
	for i in order:
		_draw_fighter(i, sim.fighters[i])
	_draw_projectiles()
	_draw_sky_strikes()
	_draw_bolts()
	_draw_popups()
	_draw_hud()
	_draw_combos()


func _draw_floor() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("1b1a24"))
	var hw := sim.config.arena_half_width
	var hh := sim.config.arena_half_height
	var u := CombatSim.UNITS_PER_PX
	var corners := PackedVector2Array([
		to_screen(Vector2i(-hw, -hh) * u), to_screen(Vector2i(hw, -hh) * u),
		to_screen(Vector2i(hw, hh) * u), to_screen(Vector2i(-hw, hh) * u),
	])
	draw_colored_polygon(corners, Color("2b2838"))
	var line := Color(1, 1, 1, 0.05)
	for x in range(-hw, hw + 1, GRID_STEP):
		draw_line(to_screen(Vector2i(x, -hh) * u), to_screen(Vector2i(x, hh) * u), line)
	for y in range(-hh, hh + 1, GRID_STEP):
		draw_line(to_screen(Vector2i(-hw, y) * u), to_screen(Vector2i(hw, y) * u), line)


func _draw_fighter(i: int, f: FighterState) -> void:
	var feet := to_screen(f.pos)
	var r := float(f.stats.body_radius)
	# The fighter that got hit shakes during the hit freeze.
	if f.hitstop_ticks > 0 and f.status != FighterState.Status.ACTION:
		feet.x += 3.0 if f.hitstop_ticks % 2 == 0 else -3.0

	# Shadow, with a ring in the fighter's team color.
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	draw_circle(Vector2.ZERO, r * 1.1, Color(0, 0, 0, 0.35))
	draw_arc(Vector2.ZERO, r * 1.1, 0.0, TAU, 32, FIGHTER_COLORS[i % FIGHTER_COLORS.size()], 2.0)
	draw_set_transform(Vector2.ZERO)

	var p := f.phase()
	if show_hitboxes and f.status == FighterState.Status.ACTION and f.action.area_radius > 0:
		var radius := float(f.action.area_radius)
		draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
		if p == FighterState.Phase.ACTIVE:
			draw_circle(Vector2.ZERO, radius, HITBOX_ACTIVE_COLOR)
		elif p == FighterState.Phase.STARTUP:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, HITBOX_STARTUP_COLOR, 2.0)
		draw_set_transform(Vector2.ZERO)
	elif show_hitboxes and f.status == FighterState.Status.ACTION and f.action.has_melee_hitbox():
		var pts := PackedVector2Array()
		for c in sim.hitbox_corners(f):
			pts.append(to_screen(c))
		if p == FighterState.Phase.ACTIVE:
			draw_colored_polygon(pts, HITBOX_ACTIVE_COLOR)
		elif p == FighterState.Phase.STARTUP:
			pts.append(pts[0])
			draw_polyline(pts, HITBOX_STARTUP_COLOR, 2.0)

	_draw_dash_streak(f, feet)
	_draw_area_strike(f, feet)
	if f.status == FighterState.Status.ACTION and f.action.heal > 0 and p != FighterState.Phase.RECOVERY:
		# A heal: a soft green glow gathering in SF, bright in AF.
		var glow := 0.15 if p == FighterState.Phase.STARTUP else 0.4
		draw_circle(feet - Vector2(0, _painter.head_top() * 0.5), _painter.head_top() * 0.65, Color(HEAL_COLOR, glow))
	if f.buff:
		# A pulsing aura while a buff (Enraged, Thunder God) is active.
		var pulse := 0.25 + 0.1 * sin(sim.tick * 0.2)
		var aura := feet - Vector2(0, _painter.head_top() * 0.5)
		draw_circle(aura, _painter.head_top() * 0.7, Color(_buff_color(f.buff), pulse))
		if f.buff.hit_bonus_damage > 0 and sim.tick % 20 < 3:
			# Sparks crackling around a lightning buff.
			var spark := aura + Vector2(cos(sim.tick * 1.7), sin(sim.tick * 2.3)) * _painter.head_top() * 0.6
			_draw_bolt(spark - Vector2(0, 14), spark + Vector2(0, 6), LIGHTNING_COLOR, 2.0, sim.tick)

	var tint := Color.WHITE
	if f.status == FighterState.Status.KO:
		tint = KO_COLOR
	elif f.is_invulnerable():
		tint = INVULNERABLE_TINT
	elif f.status == FighterState.Status.HITSTUN:
		tint = HITSTUN_TINT
	elif f.status == FighterState.Status.BLOCKSTUN:
		tint = BLOCKSTUN_TINT
	elif p == FighterState.Phase.STARTUP:
		tint = STARTUP_TINT
	elif p == FighterState.Phase.RECOVERY:
		tint = RECOVERY_TINT
	elif f.buff:
		tint = _buff_color(f.buff).lerp(Color.WHITE, 0.6)
	_painter.draw(self, f, feet, Y_SCALE, _walk_frame(i), tint)

	var top := feet - Vector2(0, _painter.head_top())
	if f.is_parrying():
		var mid := feet - Vector2(0, _painter.head_top() * 0.55)
		draw_arc(mid, _painter.head_top() * 0.6, 0.0, TAU, 32, PARRY_COLOR, 4.0)
	_draw_block_arc(f, feet)

	var bar := Rect2(top + Vector2(-22, -10), Vector2(44, 5))
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * f.health() / f.stats.max_health, bar.size.y)), HITSTUN_COLOR)


## While blocking: an arc on the ground over the directions the block covers.
func _draw_block_arc(f: FighterState, feet: Vector2) -> void:
	var block := f.current_block()
	if block == null:
		return
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var half := (block.block_arc + 0.5) * TAU / Facing.COUNT
	var points := PackedVector2Array()
	for k in 13:
		var dir := facing.rotated(lerpf(-half, half, k / 12.0)) * 30.0
		points.append(feet + Vector2(dir.x, dir.y * Y_SCALE))
	draw_polyline(points, PARRY_COLOR, 4.0)


## An area attack: a ring spreading to its radius on the ground, and for a
## strike from the sky, a bolt coming down onto the user (charging during SF).
func _draw_area_strike(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or f.action.area_radius <= 0:
		return
	var a := f.action
	var from_sky := a.id in SKY_STRIKES
	var sky := feet - Vector2(0, 420)
	var head := feet - Vector2(0, _painter.head_top())
	var p := f.phase()
	if p == FighterState.Phase.STARTUP:
		if from_sky and f.action_tick % 4 < 2:
			_draw_bolt(sky, head, Color(LIGHTNING_COLOR, 0.45), 2.0, f.action_tick)
		return
	# AF and the first frames after it: the strike and the shockwave.
	var since := f.action_tick - a.startup
	var fade := 10
	if since >= a.active + fade:
		return
	var t := clampf(float(since + 1) / a.active, 0.0, 1.0)
	var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / fade
	var colors: Array = AREA_COLORS.get(a.id, [LIGHTNING_COLOR, Color("7fb8ff")])
	if from_sky:
		_draw_bolt(sky, feet, Color(LIGHTNING_COLOR, alpha), 7.0, f.action_tick)
		_draw_bolt(sky + Vector2(18, 0), feet, Color(Color("7fb8ff"), alpha * 0.7), 3.0, f.action_tick + 7)
		draw_circle(feet - Vector2(0, 10), 26.0 * (1.0 - t * 0.4), Color(1, 1, 1, alpha * 0.6))
	draw_set_transform(feet, 0.0, Vector2(1.0, Y_SCALE))
	var radius := float(a.area_radius) * (0.3 + 0.7 * t)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(colors[0], alpha), 5.0)
	draw_circle(Vector2.ZERO, radius, Color(colors[1], alpha * 0.18))
	draw_set_transform(Vector2.ZERO)


## A jagged bolt of lightning from `from` to `to`. `seed` varies the zigzag.
func _draw_bolt(from: Vector2, to: Vector2, color: Color, width: float, seed: int) -> void:
	var points := PackedVector2Array([from])
	var steps := 7
	var side := (to - from).orthogonal().normalized()
	for k in range(1, steps):
		var jitter := sin(float(seed * 13 + k * 7)) * 12.0
		points.append(from.lerp(to, float(k) / steps) + side * jitter)
	points.append(to)
	draw_polyline(points, color, width)


func _buff_color(b: BuffData) -> Color:
	return BUFF_COLORS.get(b.id, ENRAGED_COLOR)


## A jagged lightning streak trailing a fighter dashing through others.
func _draw_dash_streak(f: FighterState, feet: Vector2) -> void:
	if f.status != FighterState.Status.ACTION or not f.action.pass_through:
		return
	var k := f.action_tick - f.action.move_start
	if k < 0 or k >= f.action.move_frames:
		return
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	var back := Vector2(-dir.x, -dir.y * Y_SCALE) * 60.0
	var side := Vector2(-back.y, back.x).normalized() * 6.0
	var mid := feet - Vector2(0, RIG.hip_height + 6)
	var pts := PackedVector2Array()
	for n in 6:
		var zig := side if n % 2 == 0 else -side
		pts.append(mid + back * n / 5.0 + (zig if n > 0 else Vector2.ZERO))
	draw_polyline(pts, LIGHTNING_GLOW, 7.0)
	draw_polyline(pts, LIGHTNING_COLOR, 2.5)


## The legs' frame: cycles while the fighter walks, 0 when standing.
func _walk_frame(i: int) -> int:
	var w: Dictionary = _walking.get(i, {})
	var ticks: int = w.get("ticks", 0)
	if ticks == 0:
		return 0
	return (ticks / RIG.walk_frame_ticks) % RIG.walk_frames


## Shown on the attacker's side: combos on the opponent appear on the left,
## under the player's bars, and combos on the player on the right.
func _draw_combos() -> void:
	for i in _combos:
		var c: Dictionary = _combos[i]
		var pos := Vector2(20, 230) if i != 0 else Vector2(940, 230)
		var color := COMBO_COLOR
		color.a = 1.0 - float(c.age) / COMBO_LINGER
		_text(pos, "%d HITS" % c.hits, 40, color)


## Projectiles fly at about chest height, with a shadow on the ground.
func _draw_projectiles() -> void:
	for p in sim.projectiles:
		var ground := to_screen(p.pos)
		var r := float(p.action.projectile.radius)
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		var center := ground - Vector2(0, RIG.shoulder_height)
		if p.action.id in ARROWS:
			var dir := Vector2(Facing.VECTORS[p.facing]) / Facing.SCALE
			var along := Vector2(dir.x, dir.y * Y_SCALE).normalized()
			var tail := center - along * 26.0
			draw_line(tail, center, ARROW_COLOR, 2.5)
			draw_line(tail, tail + along * 6.0, Color("c0563a"), 4.0)
			var side := along.orthogonal() * 4.0
			draw_colored_polygon(PackedVector2Array([center + along * 7.0, center + side, center - side]),
				Color("b6bcc6"))
			continue
		var colors: Array = PROJECTILE_COLORS.get(p.action.id, [FIREBALL_COLOR, FIREBALL_CORE])
		# A fast multi-hit beam leaves a trail back toward its shooter.
		if p.action.projectile.max_hits > 1 and p.action.projectile.speed >= BEAM_MIN_SPEED:
			var dir := Vector2(Facing.VECTORS[p.facing]) / Facing.SCALE
			var tail := center - Vector2(dir.x, dir.y * Y_SCALE) * 70.0
			draw_line(tail, center, Color(colors[0], 0.35), r * 1.6)
			draw_line(tail, center, Color(colors[1], 0.6), r * 0.6)
		# A strike that doesn't move (speed 0) comes down from above.
		if p.action.projectile.speed == 0:
			var sky := center - Vector2(0, 260.0)
			draw_line(sky, center, Color(colors[0], 0.4), r * 0.8)
			draw_line(sky, center, colors[1], r * 0.25)
		draw_circle(center, r * 1.6, Color(colors[0], 0.25))
		draw_circle(center, r, colors[0])
		draw_circle(center, r * 0.5, colors[1])


## The player's Skills with their button and Mana cost, dimmed when they
## can't be afforded, and marked when the weapons in hand can't use them.
func _draw_skill_list(f: FighterState) -> void:
	var buttons := ["skill_x", "skill_b", "skill_y"].map(func(a): return _button_names(a))
	var x := 20.0
	for k in mini(buttons.size(), f.stats.skills.size()):
		var skill := f.stats.skills[k]
		if skill == null:
			continue
		var affordable := f.mana() >= skill.mana_cost and f.stamina() >= skill.stamina_cost
		var usable := sim.has_class_for(f, skill)
		var color := MANA_COLOR.lightened(0.4) if affordable and usable else Color(1, 1, 1, 0.35)
		var text := "%s  %s (%d)" % [buttons[k], skill.display_name, skill.mana_cost]
		if not usable:
			text = "%s  %s %s" % [buttons[k], skill.display_name, _needs(skill)]
		_text(Vector2(x, 670), text, 15, color)
		x += 250.0
	# Supers and the Ultimate, with their bar cost.
	x = 20.0
	var specials: Array = []
	for k in f.stats.supers.size():
		specials.append(["super_%d" % (k + 1), f.stats.supers[k]])
	if f.stats.ultimate:
		specials.append(["ultimate", f.stats.ultimate])
	for entry in specials:
		var a: ActionData = entry[1]
		if a == null:
			continue
		var usable := sim.has_class_for(f, a)
		var ready := f.special_milli >= sim.special_cost_milli(a) and usable
		var color := SPECIAL_COLOR if ready else Color(1, 1, 1, 0.35)
		var bars := "bar" if a.special_cost == 1 else "bars"
		var cost := "(%d %s)" % [a.special_cost, bars] if usable else _needs(a)
		_text(Vector2(x, 646), "%s  %s %s" % [_button_names(entry[0]), a.display_name, cost], 15, color)
		x += 370.0


## What a locked ability needs: a weapon of its class, e.g. "[needs Magic]".
static func _needs(a: ActionData) -> String:
	return "[needs %s]" % ActionData.weapon_class_name(a.required_class)


## A column of light coming down onto a spot, fading out.
func _draw_sky_strikes() -> void:
	for st in _sky_strikes:
		var ground := to_screen(st.pos)
		var alpha := 1.0 - float(st.age) / SKY_STRIKE_LIFE
		var colors: Array = st.colors
		var r: float = st.radius
		draw_set_transform(ground, 0.0, Vector2(1.0, Y_SCALE))
		draw_circle(Vector2.ZERO, r * 1.3, Color(colors[0], 0.35 * alpha))
		draw_set_transform(Vector2.ZERO)
		var sky := ground - Vector2(0, 420)
		draw_line(sky, ground, Color(colors[0], 0.45 * alpha), r * 1.4)
		draw_line(sky, ground, Color(colors[1], alpha), r * 0.5)


## Small bolts striking targets hit with a lightning buff's bonus damage.
func _draw_bolts() -> void:
	for b in _bolts:
		var target := to_screen(b.pos) - Vector2(0, _painter.head_top() * 0.6)
		var alpha := 1.0 - float(b.age) / BOLT_LIFE
		_draw_bolt(target - Vector2(-10, 90), target, Color(LIGHTNING_COLOR, alpha), 3.0, b.age)
		draw_circle(target, 8.0 * alpha, Color(1, 1, 1, alpha * 0.7))


func _draw_popups() -> void:
	for p in _popups:
		var pos := to_screen(p.pos) - Vector2(16, 60 + p.age)
		var c: Color = p.color
		c.a = 1.0 - float(p.age) / POPUP_LIFE
		draw_string(_font, pos, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c)


func _draw_hud() -> void:
	var player := sim.fighters[0]
	_draw_bar(Vector2(20, 20), "Health", player.health(), player.stats.max_health, HITSTUN_COLOR)
	_draw_bar(Vector2(20, 46), "Stamina", player.stamina(), player.stats.max_stamina, Color("7bd88f"))
	_draw_bar(Vector2(20, 72), "Mana", player.mana(), player.stats.max_mana, MANA_COLOR)
	_draw_special_gauge(Vector2(270, 72), player)
	if player.buff:
		_text(Vector2(270, 58), "%s  %.1f s" % [player.buff.display_name.to_upper(), player.buff_ticks / 60.0],
			16, _buff_color(player.buff).lightened(0.3))
	_text(Vector2(20, 118), _status_text(player), 18)
	var classes := PackedStringArray()
	for w in sim.held_weapons(player):
		var name := ActionData.weapon_class_name(w.weapon_class)
		if not classes.has(name):
			classes.append(name)
	_text(Vector2(20, 190), "Weapon set %d: %s (%s)   (switch: %s)" % [player.weapon_set + 1,
		sim.weapon_of(player).display_name, " + ".join(classes), _button_names("weapon_swap")], 15,
		Color(1, 1, 1, 0.7))
	_draw_skill_list(player)
	if player.buffered:
		_text(Vector2(20, 166), "Buffered: %s  (%d)" % [player.buffered.display_name, player.buffer_ticks],
			16, Color(1, 1, 1, 0.7))
	if player.status == FighterState.Status.ACTION and player.chain_length > 1:
		var poise_name: String = ActionData.Poise.keys()[sim.attack_poise(player)]
		_text(Vector2(20, 142), "Gatling x%d   (%s poise)" % [player.chain_length, poise_name.capitalize()],
			18, STARTUP_COLOR)

	if sim.fighters.size() > 1:
		var dummy := sim.fighters[1]
		_draw_bar(Vector2(940, 20), dummy.stats.display_name, dummy.health(), dummy.stats.max_health, HITSTUN_COLOR)
		# Opponents with Supers show their gauge (and Enraged) too.
		var y := 66
		if dummy.stats.supers.size() > 0 or dummy.stats.ultimate:
			_draw_special_gauge(Vector2(940, 44), dummy)
			if dummy.buff:
				_text(Vector2(1130, 58), "%s %.1f s" % [dummy.buff.display_name.to_upper(), dummy.buff_ticks / 60.0],
					14, ENRAGED_COLOR.lightened(0.3))
			y = 88
		_text(Vector2(940, y), _status_text(dummy), 16)
		var interval := dummy.stats.ai_attack_interval
		if dummy.stats.ai:
			var mode: String = EnemyAi.Mode.keys()[dummy.ai_mode]
			var text := "AI: %s" % mode.capitalize()
			if dummy.ai_intent:
				text += "  (going for %s)" % dummy.ai_intent.display_name
			_text(Vector2(940, y + 22), text, 16)
		elif interval > 0:
			_text(Vector2(940, y + 22), "Next attack in %d frames" % (interval - 1 - sim.tick % interval), 16)
		var rank_name: String = FighterStats.Rank.keys()[dummy.stats.rank]
		_text(Vector2(940, y + 44), "Rank: %s" % rank_name.capitalize(), 16)

	var header := "Tick %d" % sim.tick
	if frame_by_frame:
		header += "   FRAME BY FRAME  (step: %s)" % _button_names("step_frame")
	_text(Vector2(500, 30), header, 16)
	_text(Vector2(20, 700), _controls_text(), 14, Color(1, 1, 1, 0.6))


## Keyboard / gamepad names of an action's binding, e.g. "J / RB".
func _button_names(action: String) -> String:
	if bindings == null:
		return action
	return "%s / %s" % [bindings.describe(InputBindings.Device.KEYBOARD, action),
		bindings.describe(InputBindings.Device.GAMEPAD, action)]


func _controls_text() -> String:
	var parts: Array[String] = []
	for pair in [["Light", "light_attack"], ["Medium", "medium_attack"], ["Heavy", "heavy_attack"],
			["Parry / block", "defense"], ["Dodge", "dodge"]]:
		parts.append("%s: %s" % [pair[0], _button_names(pair[1])])
	parts.append("Menu: Esc / Menu button")
	return "   ".join(parts)


func _status_text(f: FighterState) -> String:
	var text := _state_text(f)
	if f.hitstop_ticks > 0:
		text += "   HITSTOP %d" % f.hitstop_ticks
	if f.parry_immunity_ticks > 0 and f.status != FighterState.Status.BLOCKSTUN:
		text += "   IMMUNE %d" % f.parry_immunity_ticks
	return text


func _state_text(f: FighterState) -> String:
	match f.status:
		FighterState.Status.KO:
			return "DEFEATED  (reset: %s)" % _button_names("reset")
		FighterState.Status.HITSTUN:
			return "HITSTUN  %d" % f.stun_ticks
		FighterState.Status.BLOCKSTUN:
			if f.guard_cancel_ticks > 0:
				return "BLOCKSTUN  %d   COUNTER / DASH %d" % [f.stun_ticks, f.guard_cancel_ticks]
			return "BLOCKSTUN  %d" % f.stun_ticks
		FighterState.Status.ACTION:
			var a := f.action
			var t := f.action_tick
			var phase_text: String
			match f.phase():
				FighterState.Phase.STARTUP:
					phase_text = "SF %d/%d" % [t + 1, a.startup]
				FighterState.Phase.ACTIVE:
					if f.holding_block:
						phase_text = "AF (held)"
					else:
						phase_text = "AF %d/%d" % [t - a.startup + 1, a.active]
				_:
					phase_text = "RF %d/%d" % [t - a.startup - a.active + 1, a.recovery]
			return "%s   %s   (%s)" % [a.display_name, phase_text, a.frame_data_text()]
	return "Free"


## The Special gauge: one segment per bar, filling left to right.
func _draw_special_gauge(pos: Vector2, f: FighterState) -> void:
	var bars := sim.config.special_bars
	var per_bar := sim.config.special_bar_size * 1000
	var w := 40.0
	for k in bars:
		var rect := Rect2(pos + Vector2(k * (w + 4), 0), Vector2(w, 18))
		draw_rect(rect, Color(0, 0, 0, 0.6))
		var fill := clampf(float(f.special_milli - k * per_bar) / per_bar, 0.0, 1.0)
		var color := SPECIAL_COLOR if fill >= 1.0 else SPECIAL_COLOR.darkened(0.45)
		draw_rect(Rect2(rect.position, Vector2(w * fill, 18)), color)
	_text(pos + Vector2(bars * (w + 4) + 4, 14), "Special  %d" % (f.special_milli / per_bar), 14)


func _draw_bar(pos: Vector2, label: String, value: int, max_value: int, color: Color) -> void:
	var size := Vector2(240, 18)
	draw_rect(Rect2(pos, size), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(pos, Vector2(size.x * value / max_value, size.y)), color)
	_text(pos + Vector2(6, 14), "%s  %d / %d" % [label, value, max_value], 14)


func _text(pos: Vector2, text: String, size: int, color := Color.WHITE) -> void:
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
