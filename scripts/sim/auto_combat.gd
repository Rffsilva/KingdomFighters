class_name AutoCombat
extends RefCounted
## Auto combat (Survivor mode, docs/design/survivors.md): a fighter that
## plays from input only moves, dashes, parries or blocks and fires its Super
## and Ultimate; its Combo, Unique and Specials go off by themselves at the
## nearest opponent their range reaches. Read from the sim's state only, so
## every machine works out the same attacks. The sim calls `fill` for each
## such fighter when SimConfig.auto_combat is on. Integer math only.


## Whether `f` fights on its own: a fighter played from input (not the AI,
## not a training dummy, not a copy of someone on another screen).
static func applies(f: FighterState) -> bool:
	return f.stats.ai == null and f.stats.ai_attack_interval == 0 and not f.stats.replica


## The input `f` (fighter `index`) plays this tick: the stick and the manual
## buttons of `raw`, plus the attack auto combat picks.
static func fill(sim: CombatSim, index: int, raw: SimInput) -> SimInput:
	var f := sim.fighters[index]
	var input := SimInput.new()
	input.move_dir = raw.move_dir
	input.defense = raw.defense
	input.defense_held = raw.defense_held
	input.dodge = raw.dodge
	input.super_move = raw.super_move
	input.ultimate = raw.ultimate
	if f.auto_unique_ticks > 0:
		f.auto_unique_ticks -= 1
	if (f.status == FighterState.Status.KO or raw.dodge or raw.defense or raw.defense_held
			or raw.super_move or raw.ultimate):
		return input
	var target := nearest_target(sim, f)
	if target == null:
		return input
	var gap := sim.gap_px(f, target)
	var d := target.pos - f.pos
	input.aim_dir = Facing.from_offset(d.x, d.y)
	var specials := f.specials()
	for k in specials.size():
		var a := specials[k]
		if a == null or not _wants(sim, f, a, gap):
			continue
		if k == 0:
			input.special_1 = true
		elif k == 1:
			input.special_2 = true
		else:
			input.special_extra = k
		return input
	var w := sim.weapon_of(f)
	if w.unique and f.auto_unique_ticks == 0 and gap <= reach_px(sim, f, w.unique) and _can_afford(sim, f, w.unique):
		input.unique = true
		return input
	if w.light_attack and gap <= reach_px(sim, f, w.light_attack):
		input.normal = true
	return input


## Whether the Unique `a` leaves the dash and the parry their Stamina (always
## true when attacks are free).
static func _can_afford(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	if sim.config.free_attack_stamina:
		return true
	var reserve := f.max_stamina() * 1000 * sim.config.auto_unique_reserve_percent / 100
	return f.stamina_milli >= sim.stamina_cost_milli(f, a) + reserve


## Whether Special `a` should go off now, against an opponent `gap` px away.
static func _wants(sim: CombatSim, f: FighterState, a: ActionData, gap: int) -> bool:
	if f.mana_milli < sim.mana_cost_milli(f, a) or not sim.has_class_for(f, a):
		return false
	if a.heal > 0 and f.health_milli * 100 >= f.max_health() * 1000 * sim.config.auto_heal_below_percent:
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
