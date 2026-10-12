class_name EnemyAi
extends RefCounted
## Decides an AI fighter's input for one tick, from what it can see in the
## sim. It only presses buttons, like a player: the sim applies the same rules
## to it (Stamina, buffer, cancels, poise). Random choices use the sim's seeded
## RNG, so the AI stays deterministic.

enum Mode { IDLE, APPROACH, SPACING, RETREAT, ATTACK, COMBO, DEFEND, PUNISH }


static func think(sim: CombatSim, i: int) -> SimInput:
	var input := SimInput.new()
	var f := sim.fighters[i]
	var p := f.stats.ai
	if f.status == FighterState.Status.KO:
		return input
	if f.ai_cooldown > 0 and f.hitstop_ticks == 0:
		f.ai_cooldown -= 1

	var target_index := sim.nearest_opponent(i)
	if target_index == -1:
		f.ai_mode = Mode.IDLE
		return input
	var t := sim.fighters[target_index]
	var d := t.pos - f.pos
	var toward := Facing.from_offset(d.x, d.y)
	var away := Facing.from_offset(-d.x, -d.y)
	var gap := sim.gap_px(f, t)
	if gap > p.aggro_range:
		f.ai_mode = Mode.IDLE
		return input
	var w := sim.weapon_of(f)

	# Mid-attack: gatling into the next attack when this one made contact.
	if f.status == FighterState.Status.ACTION:
		if (f.action.kind == ActionData.Kind.ATTACK and f.contact
				and f.ai_combo_serial != f.action_serial):
			f.ai_combo_serial = f.action_serial
			var next := _next_gatling(w, f.action)
			if next and _affordable(sim, f, next) and sim.roll_percent() < p.combo_percent:
				f.ai_mode = Mode.COMBO
				_press(input, next, w, toward)
		return input
	if f.status != FighterState.Status.FREE:
		return input

	# The target's attack is coming: maybe parry or dodge it.
	if (_is_attacking(t) and t.phase() == FighterState.Phase.STARTUP
			and t.action_serial != f.ai_defend_serial and t.action_tick >= p.reaction_frames):
		f.ai_defend_serial = t.action_serial
		if sim.hitbox_contains(t, f):
			var roll := sim.roll_percent()
			if roll < p.parry_percent and w.defense and _affordable(sim, f, w.defense):
				f.ai_mode = Mode.DEFEND
				_press(input, w.defense, w, Facing.NONE)
				return input
			if roll < p.parry_percent + p.dodge_percent and f.stats.dodge and _affordable(sim, f, f.stats.dodge):
				f.ai_mode = Mode.DEFEND
				# Sidestep: perpendicular to the target, to a random side.
				var side := 2 if sim.roll_percent() < 50 else Facing.COUNT - 2
				_press(input, f.stats.dodge, w, (toward + side) % Facing.COUNT)
				return input

	# The target whiffed: maybe punish its recovery with the fastest attack in range.
	if (_is_attacking(t) and t.phase() == FighterState.Phase.RECOVERY and not t.contact
			and t.action_serial != f.ai_punish_serial
			and t.action_tick - t.action.startup - t.action.active >= p.reaction_frames):
		f.ai_punish_serial = t.action_serial
		var punish := _fastest_in_range(sim, f, w, gap)
		if punish and sim.roll_percent() < p.punish_percent:
			f.ai_mode = Mode.PUNISH
			_start_attack(sim, f, input, punish, w, toward)
			return input

	# Low on Stamina: back off until it has recovered.
	if f.stamina() < p.retreat_stamina:
		f.ai_recovering = true
	elif f.stamina() >= p.engage_stamina:
		f.ai_recovering = false
	if f.ai_recovering:
		f.ai_mode = Mode.RETREAT
		if gap < p.spacing * 2:
			input.move_dir = away
		return input

	# Between attacks: keep spacing.
	if f.ai_cooldown > 0:
		f.ai_mode = Mode.SPACING
		if gap < p.spacing - p.spacing_tolerance:
			input.move_dir = away
		elif gap > p.spacing + p.spacing_tolerance:
			input.move_dir = toward
		return input

	# Pick an attack, close in until it reaches, then press it.
	if f.ai_intent == null:
		f.ai_intent = _pick_attack(sim, w, p)
	var a := f.ai_intent
	if a == null:
		f.ai_mode = Mode.IDLE
		return input
	if gap > a.reach - p.reach_margin:
		f.ai_mode = Mode.APPROACH
		input.move_dir = toward
		return input
	if _affordable(sim, f, a):
		f.ai_mode = Mode.ATTACK
		_start_attack(sim, f, input, a, w, toward)
	return input


static func _start_attack(sim: CombatSim, f: FighterState, input: SimInput,
		a: ActionData, w: WeaponData, dir: int) -> void:
	_press(input, a, w, dir)
	f.ai_intent = null
	f.ai_cooldown = sim.roll_range(f.stats.ai.attack_cooldown_min, f.stats.ai.attack_cooldown_max)


## Sets the button that starts `a`, and the direction to do it in.
static func _press(input: SimInput, a: ActionData, w: WeaponData, dir: int) -> void:
	input.move_dir = dir
	if a.kind == ActionData.Kind.DODGE:
		input.dodge = true
	elif a == w.defense:
		input.defense = true
	elif a == w.heavy_attack:
		input.heavy_attack = true
	elif a == w.medium_attack:
		input.medium_attack = true
	elif a == w.light_attack:
		input.light_attack = true


static func _is_attacking(f: FighterState) -> bool:
	return f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK


static func _affordable(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	return f.stamina_milli >= sim.stamina_cost_milli(f, a)


static func _attacks(w: WeaponData) -> Array[ActionData]:
	var list: Array[ActionData] = []
	for a in [w.light_attack, w.medium_attack, w.heavy_attack]:
		if a:
			list.append(a)
	return list


static func _next_gatling(w: WeaponData, a: ActionData) -> ActionData:
	for next in _attacks(w):
		if a.gatling_slot != ActionData.GatlingSlot.NONE and next.gatling_slot == a.gatling_slot + 1:
			return next
	return null


static func _pick_attack(sim: CombatSim, w: WeaponData, p: AiProfile) -> ActionData:
	var options: Array[ActionData] = []
	var weights: Array[int] = []
	for pair in [[w.light_attack, p.light_weight], [w.medium_attack, p.medium_weight],
			[w.heavy_attack, p.heavy_weight]]:
		if pair[0] and pair[1] > 0:
			options.append(pair[0])
			weights.append(pair[1])
	var total := 0
	for wt in weights:
		total += wt
	if total == 0:
		return null
	var roll := sim.roll_range(0, total - 1)
	for k in options.size():
		roll -= weights[k]
		if roll < 0:
			return options[k]
	return options[-1]


static func _fastest_in_range(sim: CombatSim, f: FighterState, w: WeaponData, gap: int) -> ActionData:
	var best: ActionData
	for a in _attacks(w):
		if a.reach >= gap and _affordable(sim, f, a) and (best == null or a.startup < best.startup):
			best = a
	return best
