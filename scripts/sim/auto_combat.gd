class_name AutoCombat
extends RefCounted
## Auto combat (Combat options, docs/design/combat-options.md): the kinds of
## attack a fighter's `auto_flags` name (Combo, Unique, Specials, Supers)
## go off by themselves at the nearest opponent their range
## reaches, and a heal Skill goes off when it would heal; the stick, the
## dash, the Block and every kind not named stay in the player's
## hands. Read from the sim's state only, so every machine works out the same
## attacks. The sim calls `fill` for each such fighter. Integer math only.


## Whether `f` fights on its own: a fighter played from input (not the AI,
## not a training dummy, not a copy of someone on another screen) whose input
## automates at least one kind of attack.
static func applies(f: FighterState) -> bool:
	return f.auto_flags != 0 and f.stats.ai == null and f.stats.ai_attack_interval == 0 and not f.stats.replica


## Whether `f` automates the kind `flag` (an AutoFlags bit).
static func automates(f: FighterState, flag: int) -> bool:
	return f.auto_flags & flag != 0 and applies(f)


## The input `f` (fighter `index`) plays this tick: the stick, the defense and
## the buttons of the kinds that stay manual from `raw`, plus the attack auto
## combat picks. A press of an automated kind does nothing.
static func fill(sim: CombatSim, index: int, raw: SimInput) -> SimInput:
	var f := sim.fighters[index]
	var flags := f.auto_flags
	var input := SimInput.new()
	input.move_dir = raw.move_dir
	input.dodge = raw.dodge
	input.auto_flags = raw.auto_flags
	# Everything auto combat does not play stays the player's, whole: Block (a press and the hold), the aim a held
	# Skill button points with, the Skills' held buttons (cast on release), a card pick, an order, a restock.
	input.defense = raw.defense
	input.defense_held = raw.defense_held
	input.medium_attack = raw.medium_attack
	input.aim_dir = raw.aim_dir
	input.special_extra = raw.special_extra
	input.pick = raw.pick
	input.restock = raw.restock
	input.flame = raw.flame
	input.order = raw.order
	input.normal = raw.normal and flags & AutoFlags.COMBO == 0
	# With a shield Y is Block, which stays in the player's hands.
	input.unique = raw.unique and (flags & AutoFlags.UNIQUE == 0 or sim.weapon_of(f).defense != null)
	if flags & AutoFlags.SPECIALS == 0:
		input.special_1 = raw.special_1
		input.special_2 = raw.special_2
		input.special_3 = raw.special_3
		input.special_1_held = raw.special_1_held
		input.special_2_held = raw.special_2_held
		input.special_3_held = raw.special_3_held
	input.super_move = raw.super_move and flags & AutoFlags.SUPERS == 0
	if flags & AutoFlags.SUPERS == 0:
		input.super_held = raw.super_held
	if f.auto_unique_ticks > 0:
		f.auto_unique_ticks -= 1
	if (f.status == FighterState.Status.KO or raw.dodge or raw.super_move):
		return input
	# A heal that would heal goes off with no opponent near.
	if flags & AutoFlags.SPECIALS != 0 and _auto_heal(sim, f, input):
		return input
	var target := nearest_target(sim, f)
	if target == null:
		return input
	var gap := sim.gap_px(f, target)
	var d := target.pos - f.pos
	if raw.aim_dir == Facing.NONE:
		input.aim_dir = Facing.from_offset(d.x, d.y)
	if flags & AutoFlags.SUPERS != 0:
		var supers := f.supers()
		if not supers.is_empty() and supers[0] and _wants(sim, f, supers[0], gap):
			input.super_move = true
			return input
	if flags & AutoFlags.SPECIALS != 0:
		var specials := f.specials()
		for k in specials.size():
			var a := specials[k]
			if a == null or not _wants(sim, f, a, gap):
				continue
			if k == 0:
				input.special_1 = true
			elif k == 1:
				input.special_2 = true
			elif k == 2:
				input.special_3 = true
			else:
				input.special_extra = k
			return input
	var w := sim.weapon_of(f)
	# A shield weapon's Unique is pressed as a tap (Y not held); the Block itself is never automated.
	if flags & AutoFlags.UNIQUE != 0 and w.unique and f.auto_unique_ticks == 0 and (w.defense == null or not raw.defense_held) \
			and gap <= reach_px(sim, f, w.unique) \
			and f.stamina_milli * 100 > f.max_stamina() * 1000 * sim.rules.auto_unique_min_stamina_percent:
		input.unique = true
		return input
	if flags & AutoFlags.COMBO != 0 and w.light_attack and gap <= reach_px(sim, f, w.light_attack):
		input.normal = true
	return input


## Whether `a` heals: itself, its allies around it, or a healing zone.
static func heals(a: ActionData) -> bool:
	return a.heal > 0 or (a.projectile != null and a.projectile.heal_pulse > 0)


## Whether a heal Skill would heal now: the user, or for a party heal an ally
## in its radius, is under SimConfig.auto_heal_below_percent of max Health.
static func heal_useful(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	var below := sim.config.auto_heal_below_percent
	if f.health_milli * 100 < f.max_health() * 1000 * below:
		return true
	var radius := a.heal_radius
	if a.projectile != null and a.projectile.heal_pulse > 0:
		radius = maxi(radius, a.projectile.radius)
	if radius <= 0:
		return false
	for t in sim.fighters:
		if t == f or t.status == FighterState.Status.KO or t.lies_dead() or t.stats.replica:
			continue
		if CombatSim.hostile(f, t) or sim.gap_px(f, t) > radius:
			continue
		if t.health_milli * 100 < t.max_health() * 1000 * below:
			return true
	return false


## Fires the first affordable heal Special that would heal, into `input`.
static func _auto_heal(sim: CombatSim, f: FighterState, input: SimInput) -> bool:
	var specials := f.specials()
	for k in specials.size():
		var a := specials[k]
		if a == null or not heals(a) or sim.special_unready(f, a) or not sim.has_class_for(f, a):
			continue
		if not heal_useful(sim, f, a):
			continue
		if k == 0:
			input.special_1 = true
		elif k == 1:
			input.special_2 = true
		elif k == 2:
			input.special_3 = true
		else:
			input.special_extra = k
		return true
	return false


## Whether Special `a` should go off now, against an opponent `gap` px away.
static func _wants(sim: CombatSim, f: FighterState, a: ActionData, gap: int) -> bool:
	if sim.special_unready(f, a) or not sim.has_class_for(f, a):
		return false
	if f.super_milli < sim.super_cost_milli(a, f):
		return false
	if heals(a) and not heal_useful(sim, f, a):
		return false
	return gap <= reach_px(sim, f, a)


## The nearest opponent within SimConfig.auto_combat_range, or null.
static func nearest_target(sim: CombatSim, f: FighterState) -> FighterState:
	var best: FighterState = null
	var best_gap := sim.config.auto_combat_range + 1
	for t in sim.fighters:
		if t == f or t.status == FighterState.Status.KO or t.lies_dead() or t.stats.replica:
			continue
		if not CombatSim.hostile(f, t):
			continue
		var gap := sim.gap_px(f, t)
		if gap < best_gap:
			best = t
			best_gap = gap
	return best


## How far `a` reaches for `f`, in pixels edge to edge: a projectile's flight
## (a ground cast's spell range, an orbit's radius, a seeker's search), else
## an area's radius, else the hit's reach, plus the move's own forward
## movement; a move with none of these (a buff, a heal) reaches
## SimConfig.auto_support_range. Never past auto_combat_range.
static func reach_px(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	var px := 0
	var p := a.projectile
	if p != null:
		if sim.is_ground_cast(a):
			px = p.spawn_distance
		elif p.motion == ProjectileData.Motion.ORBIT:
			px = p.orbit_radius + p.radius
		elif p.motion == ProjectileData.Motion.SEEK:
			px = p.seek_range
		else:
			px = CombatSim.spawn_distance_of(f.stats, p) + p.speed * p.lifetime / CombatSim.TICKS_PER_SECOND + p.radius
	elif a.area_radius > 0:
		px = a.area_radius
	else:
		px = a.reach
	if a.move_distance > 0:
		px += a.move_distance
	px = f.stats.scaled(px)
	if px <= 0:
		px = sim.config.auto_support_range
	return mini(px, sim.config.auto_combat_range)
