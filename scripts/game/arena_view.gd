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
const FIREBALL_COLOR := Color("ff8c3a")
const FIREBALL_CORE := Color("ffe08a")
## Projectile colors by action id (glow, core); others use the fireball's.
const PROJECTILE_COLORS := {
	&"super_fireball": [Color("4fc3ff"), Color("e8fbff")],
	&"thunder_god": [Color("7fb8ff"), Color("f4f9ff")],
}
const SPECIAL_COLOR := Color("ffd166")
const ENRAGED_COLOR := Color(1.0, 0.25, 0.15)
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
	_combos.clear()
	_walking.clear()


## Called after every sim step with that step's events.
func on_step(events: Array[Dictionary]) -> void:
	for p in _popups:
		p.age += 1
	_popups = _popups.filter(func(p): return p.age < POPUP_LIFE)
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
	if show_hitboxes and f.status == FighterState.Status.ACTION and f.action.has_melee_hitbox():
		var pts := PackedVector2Array()
		for c in sim.hitbox_corners(f):
			pts.append(to_screen(c))
		if p == FighterState.Phase.ACTIVE:
			draw_colored_polygon(pts, HITBOX_ACTIVE_COLOR)
		elif p == FighterState.Phase.STARTUP:
			pts.append(pts[0])
			draw_polyline(pts, HITBOX_STARTUP_COLOR, 2.0)

	_draw_dash_streak(f, feet)
	if f.buff:
		# A pulsing aura while a buff (Enraged) is active.
		var pulse := 0.25 + 0.1 * sin(sim.tick * 0.2)
		var aura := feet - Vector2(0, _painter.head_top() * 0.5)
		draw_circle(aura, _painter.head_top() * 0.7, Color(ENRAGED_COLOR, pulse))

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
		tint = ENRAGED_TINT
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
		var colors: Array = PROJECTILE_COLORS.get(p.action.id, [FIREBALL_COLOR, FIREBALL_CORE])
		# A multi-hit beam leaves a trail back toward its shooter.
		if p.action.projectile.max_hits > 1:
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
## can't be afforded.
func _draw_skill_list(f: FighterState) -> void:
	var buttons := ["skill_x", "skill_b", "skill_y"].map(func(a): return _button_names(a))
	var x := 20.0
	for k in mini(buttons.size(), f.stats.skills.size()):
		var skill := f.stats.skills[k]
		if skill == null:
			continue
		var affordable := f.mana() >= skill.mana_cost and f.stamina() >= skill.stamina_cost
		var color := MANA_COLOR.lightened(0.4) if affordable else Color(1, 1, 1, 0.35)
		var text := "%s  %s (%d)" % [buttons[k], skill.display_name, skill.mana_cost]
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
		var ready := f.special_milli >= sim.special_cost_milli(a)
		var color := SPECIAL_COLOR if ready else Color(1, 1, 1, 0.35)
		var bars := "bar" if a.special_cost == 1 else "bars"
		_text(Vector2(x, 646), "%s  %s (%d %s)" % [_button_names(entry[0]), a.display_name, a.special_cost, bars], 15, color)
		x += 330.0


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
			16, ENRAGED_COLOR.lightened(0.3))
	_text(Vector2(20, 118), _status_text(player), 18)
	_text(Vector2(20, 190), "Weapon set %d: %s   (switch: %s)" % [player.weapon_set + 1,
		sim.weapon_of(player).display_name, _button_names("weapon_swap")], 15, Color(1, 1, 1, 0.7))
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
