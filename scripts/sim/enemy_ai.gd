class_name EnemyAi
extends RefCounted
## Decides an AI fighter's input for one tick, from what it can see in the
## sim. It only presses buttons, like a player: the sim applies the same rules
## to it (dodge charges, buffer, cancels, poise). Random choices use the sim's seeded
## RNG, so the AI stays deterministic.

## Gap an archer keeps from its target while the bow reloads, in px.
const ARCHER_SPACING := 260

enum Mode { IDLE, APPROACH, SPACING, RETREAT, ATTACK, COMBO, DEFEND, PUNISH, SUPER, FOLLOW_UP, DASH_IN }


static func think(sim: CombatSim, i: int) -> SimInput:
	var input := SimInput.new()
	var f := sim.fighters[i]
	var p := f.stats.ai
	if f.status == FighterState.Status.KO:
		return input
	if f.ai_cooldown > 0 and f.hitstop_ticks == 0:
		f.ai_cooldown -= 1
	# A raised guard stays up for the time the AI chose (the hold of Tap Y strikes, hold Y blocks).
	if f.ai_guard_ticks > 0:
		if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.BLOCK:
			f.ai_guard_ticks -= 1
			input.defense_held = true
			return input
		f.ai_guard_ticks = 0

	# Battles: a goal to walk to (a lane, a hold line, the leader), or a tombstone to break.
	if f.ai_goal_on and f.status == FighterState.Status.FREE:
		var pulled := _goal_input(sim, f)
		if pulled != null:
			return pulled

	var target_index := sim.nearest_opponent(i)
	# Hit from outside its aggro range (a bow, a spell): go after the attacker.
	var by := f.provoked_by
	if by >= 0 and by < sim.fighters.size() and sim.fighters[by].status != FighterState.Status.KO and sim.fighters[by].unseen_ticks <= 0 \
			and (target_index == -1 or sim.gap_px(f, sim.fighters[target_index]) > p.aggro_range):
		target_index = by
	# In a fight a monster goes for whoever has the most threat (CombatSim.threat_target, set each tick).
	var hated := f.threat_target
	if hated >= 0 and hated < sim.fighters.size() and sim.fighters[hated].status != FighterState.Status.KO and not f.dormant:
		target_index = hated
	if target_index == -1:
		f.ai_mode = Mode.IDLE
		_walk_to_goal(f, input)
		return input
	var t := sim.fighters[target_index]
	if t.decoy_ticks > 0:
		# A Mirror's image (ActionData.mirror_ticks): the monster aims at where the image stands.
		var image := FighterState.new(t.stats)
		image.pos = t.decoy_pos
		image.facing = t.facing
		t = image
	var d := t.pos - f.pos
	var toward := Facing.from_offset(d.x, d.y)
	var away := Facing.from_offset(-d.x, -d.y)
	var gap := sim.gap_px(f, t)
	if gap > p.aggro_range and f.provoked_by < 0:
		f.ai_mode = Mode.IDLE
		_walk_to_goal(f, input)
		return input
	var w := sim.weapon_of(f)
	# An attack string is the time spent in attacks; past the profile's limit the AI backs off for a while.
	if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK:
		f.ai_string_ticks += 1

	# Mid-attack, once it made contact: a heavy may end in a melee Super;
	# anything else may gatling, by pressing the chain's first attack again.
	if f.status == FighterState.Status.ACTION:
		# Mid-dodge: a dash attack (the medium) at its end, if it planned one
		# when it dodged (see _defend and the dash-in).
		if f.action.kind == ActionData.Kind.DODGE:
			var m := w.medium_attack
			if (f.ai_dash_attack and m and sim.in_dash_attack_window(f)
					and gap <= reach_of(m, f.stats.radius(), f.stats.size_percent(), _tip(f)) and _affordable(sim, f, m)):
				f.ai_dash_attack = false
				f.ai_mode = Mode.ATTACK
				sim.note_slot_holder(f)
				_press(sim, input, m, f, toward)
			return input
		if f.action.is_gauge_move:
			f.ai_followup_armed = true
		# A Skill chosen on the heavy's contact is queued (no on-hit cancel): it is
		# pressed when the heavy is about to end, inside the queue window.
		if f.ai_queued != null:
			if f.action.gatling_slot != ActionData.GatlingSlot.HEAVY:
				f.ai_queued = null
			elif f.action.total_frames() - f.action_tick <= sim.config.skill_queue_frames - 2:
				f.ai_mode = Mode.SUPER if f.ai_queued.super_cost > 0 else Mode.COMBO
				_press(sim, input, f.ai_queued, f, toward)
				f.ai_queued = null
		if (f.action.kind == ActionData.Kind.ATTACK and f.contact
				and f.ai_combo_serial != f.action_serial):
			f.ai_combo_serial = f.action_serial
			if f.action.gatling_slot == ActionData.GatlingSlot.HEAVY:
				var sup := _super(sim, f, false)
				var special := _combo_special(sim, f, t, gap)
				if sup and sim.roll_percent() < p.super_combo_percent:
					f.ai_queued = sup
				elif special and sim.roll_percent() < p.special_combo_percent:
					f.ai_queued = special
				elif t.status == FighterState.Status.HITSTUN:
					# No cancel: link an attack once the heavy ends.
					f.ai_followup_armed = true
			else:
				var next := sim.gatling_follow_up(f, f.chain_start)
				if next and _affordable(sim, f, next) and sim.roll_percent() < p.combo_percent:
					f.ai_mode = Mode.COMBO
					_press(sim, input, f.chain_start, f, toward)
		return input
	if f.status != FighterState.Status.FREE:
		return input

	# Just out of its own Super, with the target still in hitstun:
	# follow up (e.g. a heavy after the grab).
	var armed := f.ai_followup_armed
	f.ai_followup_armed = false
	if armed and t.status == FighterState.Status.HITSTUN:
		var follow := _hardest_link(sim, f, t, w, gap)
		if follow and sim.roll_percent() < p.followup_percent:
			f.ai_mode = Mode.FOLLOW_UP
			_start_attack(sim, f, input, follow, toward)
			return input

	# Smarter fighters read the painted zones: step out of one it stands in (online combat, step 4).
	if p.avoid_telegraph_percent > 0:
		var zone := _painted_zone_on(sim, f)
		if zone >= 0 and sim.fighters[zone].action_serial != f.ai_avoid_serial:
			f.ai_avoid_serial = sim.fighters[zone].action_serial
			if sim.roll_percent() < p.avoid_telegraph_percent:
				f.ai_mode = Mode.RETREAT
				input.move_dir = _out_of_zone(f, sim.fighters[zone])
				f.ai_avoid_ticks = AVOID_TICKS
				return input
		if f.ai_avoid_ticks > 0:
			f.ai_avoid_ticks -= 1
			if zone >= 0 and sim.fighters[zone].action_serial == f.ai_avoid_serial:
				input.move_dir = _out_of_zone(f, sim.fighters[zone])
				return input
			f.ai_avoid_ticks = 0

	# An opponent in reach is casting: maybe answer with an Interrupt Skill (rolled once per cast).
	if p.interrupt_chance_percent > 0:
		var cast := _interruptible_cast(sim, f)
		if cast.x >= 0 and sim.fighters[cast.x].action_serial != f.ai_interrupt_serial:
			f.ai_interrupt_serial = sim.fighters[cast.x].action_serial
			if sim.roll_percent() < p.interrupt_chance_percent:
				f.ai_mode = Mode.COMBO
				_press(sim, input, f.specials()[cast.y], f, Facing.from_offset(
					sim.fighters[cast.x].pos.x - f.pos.x, sim.fighters[cast.x].pos.y - f.pos.y))
				return input

	# The target's attack is coming: maybe Block or dodge it.
	if (_is_attacking(t) and t.phase() == FighterState.Phase.STARTUP
			and t.action_serial != f.ai_defend_serial and t.action_tick >= p.reaction_frames):
		if sim.hitbox_contains(t, f):
			f.ai_defend_serial = t.action_serial
			# A Super is invulnerable during SF: a reversal through the attack.
			var close := _super(sim, f, false)
			var reversal := close if close and gap <= reach_of(close, f.stats.radius(), f.stats.size_percent(), _tip(f)) else _super(sim, f, true)
			if reversal and sim.roll_percent() < p.super_reversal_percent:
				f.ai_mode = Mode.SUPER
				_press(sim, input, reversal, f, toward)
				return input
			if _defend(sim, f, input, w, toward):
				return input

	# A projectile is about to hit it: maybe Block or dodge that too.
	var shot := _incoming_projectile(sim, i)
	if shot and shot.action_serial != f.ai_defend_serial:
		f.ai_defend_serial = shot.action_serial
		if _defend(sim, f, input, w, toward):
			return input

	# The target whiffed: maybe punish its recovery with the fastest attack in range.
	if (_is_attacking(t) and t.phase() == FighterState.Phase.RECOVERY and not t.contact
			and t.action_serial != f.ai_punish_serial
			and t.action_tick - t.action.startup - t.action.active >= p.reaction_frames):
		f.ai_punish_serial = t.action_serial
		var punish := _fastest_in_range(sim, f, w, gap)
		if punish and sim.roll_percent() < p.punish_percent:
			f.ai_mode = Mode.PUNISH
			_start_attack(sim, f, input, punish, toward)
			return input

	# After an attack string (a timer, not a bar): back off for a while.
	if p.retreat_after_string_ticks > 0 and f.ai_string_ticks >= p.retreat_after_string_ticks:
		f.ai_string_ticks = 0
		f.ai_retreat_ticks = p.retreat_ticks
	if f.ai_retreat_ticks > 0:
		f.ai_retreat_ticks -= 1
		f.ai_mode = Mode.RETREAT
		if gap < p.spacing * 2:
			input.move_dir = away
		return input

	# Between attacks: keep spacing.
	if f.ai_cooldown > 0:
		f.ai_mode = Mode.SPACING
		# An archer keeps its distance while the bow reloads.
		var keep := maxi(p.spacing, ARCHER_SPACING) if f.stats.weapon != null and f.stats.weapon.archer else p.spacing
		if gap < keep - p.spacing_tolerance:
			input.move_dir = away
		elif gap > keep + p.spacing_tolerance:
			input.move_dir = toward
		return input

	# Every attack slot taken by teammates: wait outside the fight, circling.
	if _slots_full(sim, f, t, p):
		f.ai_mode = Mode.SPACING
		_wait_for_slot(i, f, input, gap, toward, away, p)
		return input

	# Ready for the next attack: maybe a big Super up close (an old Ultimate,
	# one that cancels anything), or a projectile Super from range.
	if f.ai_intent == null:
		var big := _big_super(sim, f)
		if (big and gap <= p.big_super_max_gap
				and sim.roll_percent() < p.big_super_percent):
			f.ai_mode = Mode.SUPER
			_start_attack(sim, f, input, big, toward)
			return input
		var ranged := _super(sim, f, true)
		if (ranged and gap >= p.super_ranged_min_gap
				and sim.roll_percent() < p.super_ranged_percent):
			f.ai_mode = Mode.SUPER
			_start_attack(sim, f, input, ranged, toward)
			return input

	# Pick an attack, close in until it reaches, then press it. Or dash in:
	# close in until a dodge toward the target ends with it in the medium's
	# reach, dodge, then dash attack.
	if f.ai_intent == null:
		f.ai_intent = _pick_attack(sim, f, w, p)
		if (f.ai_intent and f.stats.usable_dodge() and w.medium_attack and gap > dash_in_reach(f, w) / 2
				and sim.roll_percent() < p.dash_in_percent):
			f.ai_intent = f.stats.usable_dodge()
	var a := f.ai_intent
	if a == null:
		f.ai_mode = Mode.IDLE
		return input
	if a.kind == ActionData.Kind.DODGE:
		if gap > dash_in_reach(f, w) - p.reach_margin:
			f.ai_mode = Mode.APPROACH
			input.move_dir = toward
		elif _affordable(sim, f, a):
			_start_attack(sim, f, input, a, toward)
			f.ai_mode = Mode.DASH_IN
			f.ai_dash_attack = true
		return input
	if gap > reach_of(a, f.stats.radius(), f.stats.size_percent(), _tip(f)) - p.reach_margin:
		f.ai_mode = Mode.APPROACH
		input.move_dir = toward
		return input
	# Projectiles fly in 8 directions only: line up with the target first.
	var line_up := _line_up(f, t, a)
	if line_up != Facing.NONE:
		f.ai_mode = Mode.APPROACH
		input.move_dir = line_up
		return input
	if _affordable(sim, f, a):
		f.ai_mode = Mode.ATTACK
		sim.note_slot_holder(f)
		_start_attack(sim, f, input, a, toward)
	return input


## Battles: how far (px) fighter `f` is from its goal.
static func goal_gap_px(f: FighterState) -> int:
	var d := f.ai_goal - f.pos
	return CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX


## Battles: with nobody to fight, walk toward the goal until close to it (`FighterState.ai_goal_radius`).
static func _walk_to_goal(f: FighterState, input: SimInput) -> void:
	if f.ai_goal_on and goal_gap_px(f) > f.ai_goal_radius:
		var d := f.ai_goal - f.pos
		input.move_dir = Facing.from_offset(d.x, d.y)
		f.ai_mode = Mode.APPROACH


## Battles: an input that overrides the usual thinking while a free fighter has a goal: break a tombstone it was
## sent to (walk to it, then press the light attack), or come back to the goal when further from it than its leash.
## Null when the usual thinking goes on.
static func _goal_input(sim: CombatSim, f: FighterState) -> SimInput:
	var input := SimInput.new()
	if f.ai_rescue >= 0 and f.ai_rescue < sim.fighters.size() and sim.fighters[f.ai_rescue].is_tombstone():
		var t := sim.fighters[f.ai_rescue]
		var d := t.pos - f.pos
		var toward := Facing.from_offset(d.x, d.y)
		var w := sim.weapon_of(f)
		f.ai_mode = Mode.APPROACH
		if w.light_attack != null and sim.gap_px(f, t) <= reach_of(w.light_attack, f.stats.radius(), f.stats.size_percent(), _tip(f)) - f.stats.ai.reach_margin:
			if f.ai_cooldown == 0 and _affordable(sim, f, w.light_attack):
				f.ai_mode = Mode.ATTACK
				_start_attack(sim, f, input, w.light_attack, toward)
			else:
				input.move_dir = Facing.NONE
				input.aim_dir = toward
		else:
			input.move_dir = toward
		return input
	if f.ai_goal_leash >= 0 and goal_gap_px(f) > f.ai_goal_leash:
		var d := f.ai_goal - f.pos
		f.ai_mode = Mode.APPROACH
		input.move_dir = Facing.from_offset(d.x, d.y)
		return input
	return null


## Whether `p.max_attackers` teammates of `f` are already attacking `t`: in an
## attack, within `p.slot_radius` of it. Read from the sim's state, so no extra
## state to roll back. A teammate that pressed an attack earlier this tick is
## still free (its mode says ATTACK), and counts too.
static func _slots_full(sim: CombatSim, f: FighterState, t: FighterState, p: AiProfile) -> bool:
	if p.max_attackers <= 0 or f.stats.team == 0:
		return false
	var busy := 0
	for o in sim.slot_holders(f.stats.team):
		if (o == f or o == t or o.stats.team != f.stats.team
				or not (_is_attacking(o) or (o.status == FighterState.Status.FREE and o.ai_mode == Mode.ATTACK))
				or sim.gap_px(o, t) > p.slot_radius):
			continue
		busy += 1
	return busy >= p.max_attackers


## Without a slot: hold `wait_spacing` from the target, circling it; the side
## follows the fighter index, so a pack spreads around it.
static func _wait_for_slot(i: int, f: FighterState, input: SimInput, gap: int, toward: int,
		away: int, p: AiProfile) -> void:
	if gap < p.wait_spacing - p.spacing_tolerance:
		input.move_dir = away
	elif gap > p.wait_spacing + p.spacing_tolerance:
		input.move_dir = toward
	else:
		input.move_dir = (toward + (2 if i % 2 == 0 else Facing.COUNT - 2)) % Facing.COUNT


## How far an attack reaches, in px from the user's body: its hitbox; for an
## area attack (e.g. the Catalyst's Arcane Burst), its circle past the body;
## for one that fires a projectile (e.g. a Wand's heavy), how far the
## projectile flies, even when it also has a melee hitbox. A step-in attack
## (stop_in_range) adds its step.
static func reach_of(a: ActionData, body_radius := 0, size_percent := 100, tip_px := 0) -> int:
	if a.projectile:
		var shot := a.projectile
		if shot.ai_cast_range > 0:
			return shot.ai_cast_range
		# A ring of orbiters only strikes what comes into the ring; a seeker circles its owner until an
		# opponent is within its seek range, then hunts it. Neither flies straight for speed x lifetime.
		if shot.motion == ProjectileData.Motion.ORBIT:
			return shot.orbit_radius + shot.radius
		if shot.motion == ProjectileData.Motion.SEEK:
			return shot.orbit_radius + shot.seek_range + shot.radius
		var tip := tip_px if shot.spawn_distance <= CombatSim.GROUND_CAST_MIN_DISTANCE else 0
		return shot.spawn_distance + tip + shot.radius + shot.speed * shot.lifetime / CombatSim.TICKS_PER_SECOND
	if a.reach > 0:
		return a.reach * size_percent / 100 + (maxi(a.move_distance, 0) if a.stop_in_range else 0)
	if a.area_radius > 0:
		return a.area_radius * size_percent / 100 - body_radius
	return 0


## Where the user's projectiles leave its drawn hand or weapon tip past their own spawn distance, in px.
static func _tip(f: FighterState) -> int:
	return f.stats.weapon.projectile_offset if f.stats.weapon else 0


static func _start_attack(sim: CombatSim, f: FighterState, input: SimInput,
		a: ActionData, dir: int) -> void:
	_press(sim, input, a, f, dir)
	f.ai_intent = null
	f.ai_cooldown = sim.roll_range(f.stats.ai.attack_cooldown_min, f.stats.ai.attack_cooldown_max)
	# An archer waits its bow's shot cooldown (at least 5 s) between two shots.
	if a.projectile != null and f.stats.weapon != null and f.stats.weapon.archer:
		f.ai_cooldown = maxi(f.ai_cooldown, f.stats.weapon.shot_cooldown_ticks)


## A Special that can cancel the current heavy into a combo on `t`: it deals
## damage, reaches the gap and can start now. A random one if several can.
static func _combo_special(sim: CombatSim, f: FighterState, t: FighterState, gap: int) -> ActionData:
	if t.status != FighterState.Status.HITSTUN:
		return null
	var picks: Array[ActionData] = []
	for a in f.specials():
		if (a and (a.damage > 0 or a.damage_percent > 0) and gap <= reach_of(a, f.stats.radius(), f.stats.size_percent(), _tip(f))
				and not sim.special_unready(f, a) and sim.has_class_for(f, a)):
			picks.append(a)
	if picks.is_empty():
		return null
	return picks[sim.roll_range(0, picks.size() - 1)]


## The weapon attack that hits hardest and still combos on `t`, still in
## hitstun: it reaches and starts before the hitstun ends. Null if none does.
static func _hardest_link(sim: CombatSim, f: FighterState, t: FighterState, w: WeaponData, gap: int) -> ActionData:
	var best: ActionData = null
	for a in [w.light_attack, w.medium_attack, w.unique_action()]:
		if (a and a.startup < t.stun_ticks and gap <= reach_of(a, f.stats.radius(), f.stats.size_percent(), _tip(f))
				and _affordable(sim, f, a) and (best == null or a.damage_percent > best.damage_percent)):
			best = a
	return best


## How far a dash-in reaches: the dodge's distance plus the medium's reach.
static func dash_in_reach(f: FighterState, w: WeaponData) -> int:
	return f.stats.usable_dodge().move_distance + reach_of(w.medium_attack, f.stats.radius(), f.stats.size_percent(), _tip(f))


## Sets the button that starts `a`, and the direction to do it in.
static func _press(sim: CombatSim, input: SimInput, a: ActionData, f: FighterState, dir: int) -> void:
	input.move_dir = dir
	var w := sim.weapon_of(f)
	var supers := f.supers()
	if supers.size() > 0 and a == supers[0]:
		input.super_move = true
	elif f.specials().has(a):
		match f.specials().find(a):
			0: input.special_1 = true
			1: input.special_2 = true
			2: input.special_3 = true
			var k:
				input.special_extra = k
	elif a.kind == ActionData.Kind.DODGE:
		input.dodge = true
	elif a == w.defense:
		# A guard is held: Y goes down and stays down for SimConfig.ai_guard_ticks (the time it used to block).
		input.unique = true
		input.defense_held = true
		f.ai_guard_ticks = sim.config.ai_guard_ticks
	elif a == w.unique_action():
		input.unique = true  # a tap: Y is not held, so a shield weapon strikes
	elif a == w.medium_attack:
		input.medium_attack = true
	elif a == w.light_attack:
		input.normal = true


## A Super the fighter can afford right now: one that fires a projectile
## (`ranged`), or a melee one.
static func _super(sim: CombatSim, f: FighterState, ranged: bool) -> ActionData:
	for a in f.supers():
		if a and (a.projectile != null) == ranged and _can_use_gauge_move(sim, f, a):
			return a
	return null


## A big Super the fighter can afford now: one that cancels anything (the
## Ultimates were retired into such Supers, docs/design/skill-rework.md).
static func _big_super(sim: CombatSim, f: FighterState) -> ActionData:
	for a in f.supers():
		if a and a.cancels_anything and _can_use_gauge_move(sim, f, a):
			return a
	return null


## Enough bars for Super `a`, and a weapon of its class in hand.
static func _can_use_gauge_move(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	return f.super_milli >= sim.super_cost_milli(a, f) and sim.has_class_for(f, a)


## Rolls the profile's Block and dodge chances against an attack coming at
## `f`, and presses the one that comes up. True when it pressed one.
static func _defend(sim: CombatSim, f: FighterState, input: SimInput, w: WeaponData, toward: int) -> bool:
	var p := f.stats.ai
	var roll := sim.roll_percent()
	# A shield blocks where the profile blocks; everyone else dodges instead.
	var block_percent := p.block_percent if w.defense else 0
	var dodge_percent := p.dodge_percent + (0 if w.defense else p.block_percent)
	if roll < block_percent and _affordable(sim, f, w.defense):
		f.ai_mode = Mode.DEFEND
		_press(sim, input, w.defense, f, Facing.NONE)
		return true
	if roll < block_percent + dodge_percent and f.stats.usable_dodge() and _affordable(sim, f, f.stats.usable_dodge()):
		f.ai_mode = Mode.DEFEND
		# Sidestep: perpendicular to the target, to a random side. Planning a
		# dash attack out of it: diagonally forward, to stay in its reach.
		f.ai_dash_attack = sim.roll_percent() < p.dash_attack_percent
		var step := 1 if f.ai_dash_attack else 2
		var side := step if sim.roll_percent() < 50 else Facing.COUNT - step
		_press(sim, input, f.stats.usable_dodge(), f, (toward + side) % Facing.COUNT)
		return true
	return false


## Where `f` steps to put `t` on one of the 8 lines a projectile of `a` can
## fly along, or Facing.NONE when `t` is already on one (or `a` fires none).
static func _line_up(f: FighterState, t: FighterState, a: ActionData) -> int:
	if a.projectile == null:
		return Facing.NONE
	var d := t.pos - f.pos
	var v: Vector2i = Facing.VECTORS[Facing.from_offset(d.x, d.y)]
	var aside := absi(d.x * v.y - d.y * v.x) / Facing.SCALE
	# Half the touch distance: a fast shot moves in steps and can skip an edge.
	if aside <= (a.projectile.radius + t.stats.radius()) * CombatSim.UNITS_PER_PX / 2:
		return Facing.NONE
	# Close the smaller gap: across to the nearest line (straight or diagonal).
	var ax := absi(d.x)
	var ay := absi(d.y)
	if ax >= ay * 2 or (ax > ay and ay * 2 > ax):
		return Facing.from_offset(0, d.y) if ax >= ay * 2 else Facing.from_offset(d.x, 0)
	return Facing.from_offset(d.x, 0) if ay >= ax * 2 else Facing.from_offset(0, d.y)


## An opponent's projectile flying at fighter `i` that reaches it within the
## profile's `projectile_warning_ticks`, or null.
static func _incoming_projectile(sim: CombatSim, i: int) -> ProjectileState:
	var f := sim.fighters[i]
	var warning := f.stats.ai.projectile_warning_ticks
	if warning <= 0:
		return null
	for shot in sim.projectiles:
		if shot.owner == i or shot.ignored.has(i) or shot.ticks_left <= 0:
			continue
		var v: Vector2i = CombatSim.projectile_heading(shot)
		var d := f.pos - shot.pos
		var ahead := (d.x * v.x + d.y * v.y) / Facing.SCALE
		var aside := absi(d.x * v.y - d.y * v.x) / Facing.SCALE
		var reach := (shot.action.projectile.radius + f.stats.radius()) * CombatSim.UNITS_PER_PX
		var per_tick := maxi(1, shot.action.projectile.speed * CombatSim.UNITS_PER_PX / CombatSim.TICKS_PER_SECOND)
		if ahead > -reach and aside <= reach and (ahead - reach) / per_tick <= warning:
			return shot
	return null


static func _is_attacking(f: FighterState) -> bool:
	return f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.ATTACK


static func _affordable(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	return f.stamina_milli >= sim.stamina_cost_milli(f, a)


static func _attacks(w: WeaponData) -> Array[ActionData]:
	var list: Array[ActionData] = []
	for a in [w.light_attack, w.medium_attack, w.unique_action()]:
		if a:
			list.append(a)
	return list



## The next attack: one of the weapon's, or, when the profile gives its Specials a
## weight (a Boss's moves), one of those that can start now and hit something.
static func _pick_attack(sim: CombatSim, f: FighterState, w: WeaponData, p: AiProfile) -> ActionData:
	var options: Array[ActionData] = []
	var weights: Array[int] = []
	for pair in [[w.light_attack, p.light_weight], [w.medium_attack, p.medium_weight],
			[w.unique_action(), p.heavy_weight]]:
		if pair[0] and pair[1] > 0 and _affordable(sim, f, pair[0]):
			options.append(pair[0])
			weights.append(pair[1])
	if p.special_weight > 0:
		for a in f.specials():
			if a and not a.no_hitbox and sim.can_start(f, a):
				options.append(a)
				weights.append(p.special_weight)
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
		if reach_of(a, f.stats.radius(), f.stats.size_percent(), _tip(f)) >= gap and _affordable(sim, f, a) and (best == null or a.startup < best.startup):
			best = a
	return best


## How many ticks a fighter keeps walking out of a painted zone once it chose to.
const AVOID_TICKS := 30


## An opponent winding up a painted attack whose zone `f` stands in: its index, else -1.
static func _painted_zone_on(sim: CombatSim, f: FighterState) -> int:
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o == f or o.status == FighterState.Status.KO or not CombatSim.hostile(o, f) or not sim.is_telegraphing(o):
			continue
		if sim.hitbox_contains(o, f) or _in_painted_lane(sim, o, f, f.stats.ai.avoid_lane_max_px):
			return j
	return -1


## Whether `f` stands in the lane (or the burst ring) `o`'s painted projectile move will fly down (the lane is
## cut at `max_px`, the way the view paints it).
static func _in_painted_lane(sim: CombatSim, o: FighterState, f: FighterState, max_px: int) -> bool:
	var data := o.action.projectile
	if data == null:
		return false
	var rel := f.pos - o.pos
	var target_r := f.stats.radius() * CombatSim.UNITS_PER_PX
	var dir := Facing.VECTORS[o.facing]
	var length := mini(CombatSim.spawn_distance_of(o.stats, data) + data.speed * data.lifetime / CombatSim.TICKS_PER_SECOND, max_px) * CombatSim.UNITS_PER_PX
	if data.burst_radius > 0:
		var at := dir * length / Facing.SCALE
		var d := rel - at
		var reach := data.burst_radius * CombatSim.UNITS_PER_PX + target_r
		return d.x * d.x + d.y * d.y <= reach * reach
	var forward := (rel.x * dir.x + rel.y * dir.y) / Facing.SCALE
	var lateral := absi(rel.x * dir.y - rel.y * dir.x) / Facing.SCALE
	return forward >= 0 and forward <= length + target_r and lateral <= data.radius * CombatSim.UNITS_PER_PX + target_r


## The direction out of `o`'s zone: straight away from it.
static func _out_of_zone(f: FighterState, o: FighterState) -> int:
	var d := f.pos - o.pos
	# A projectile's lane is left sideways, to the side the fighter already stands on.
	if o.action.projectile != null and o.action.area_radius == 0:
		var dir := Facing.VECTORS[o.facing]
		var side := d.x * -dir.y + d.y * dir.x
		var across := Vector2i(-dir.y, dir.x) if side >= 0 else Vector2i(dir.y, -dir.x)
		return Facing.from_offset(across.x, across.y)
	return Facing.from_offset(d.x, d.y) if d != Vector2i.ZERO else Facing.from_offset(-Facing.VECTORS[o.facing].x, -Facing.VECTORS[o.facing].y)


## An opponent in a CAST within reach of one of `f`'s ready Interrupt Skills: (its index, the Skill's slot), else (-1, 0).
static func _interruptible_cast(sim: CombatSim, f: FighterState) -> Vector2i:
	var specials := f.specials()
	for k in specials.size():
		var a := specials[k]
		if a == null or not a.interrupts or sim.special_unready(f, a) or not sim.has_class_for(f, a):
			continue
		for j in sim.fighters.size():
			var o := sim.fighters[j]
			if o == f or o.status == FighterState.Status.KO or not CombatSim.hostile(f, o) or not sim.is_casting(o) \
					or not o.action.interruptible:
				continue
			if sim.gap_px(f, o) <= reach_of(a, f.stats.radius(), f.stats.size_percent(), _tip(f)):
				return Vector2i(j, k)
	return Vector2i(-1, 0)
