class_name BossRules
extends RefCounted
## The rules of a boss fight that the sim runs for any fighter whose unit
## type is a Boss (UnitData.phases, ward_*): the steps of the fight, and a
## Barrier fed by soldiers. Integer math, deterministic, called by
## CombatSim.step before anyone decides. The boss's moves are ordinary Actions
## (the AI picks them, or a phase orders them); what is a Boss here is only
## the order they come in.


static func is_boss(f: FighterState) -> bool:
	return f.stats.unit != null and f.stats.unit.category == UnitData.Category.BOSS


## One tick of fighter `index`'s boss rules.
static func step(sim: CombatSim, index: int) -> void:
	var f := sim.fighters[index]
	var unit := f.stats.unit
	if f.status == FighterState.Status.KO or f.dormant:
		return
	if sim.scripted_monsters:
		step_follower(sim, index, f, unit)
		return
	_start_phases(sim, index, f, unit)
	_order_queue(f)
	_feed_ward(sim, f, unit)
	_banner(sim, index, f, unit)
	_hunt(sim, index, f, unit)
	_heat(sim, index, f, unit)
	_ice_walls(sim, index, f, unit)
	_beam(sim, index, f)
	_ramp(sim, index, f, unit)
	_plague(sim, index, f, unit)
	_frenzy(sim, index, f, unit)
	_blink(sim, index, f, unit)
	_ring(sim, index, f, unit)
	_floor(sim, index, f, unit)
	_endless_beam(sim, index, f, unit)


## A boss on a machine that does not decide for monsters (party netcode, CombatSim.scripted_monsters): what the host
## decides (the order of its moves, the ward, the banner, the hunt, the heat, the blink, the endless beam) arrives as
## snapshots and started actions. What can hurt a player stays, so the victim's own machine decides the hit: the phase
## count (from the Health it shows), the ice walls, the beam, the plague, the frenzy pools, the ring and the floor.
static func step_follower(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	var percent := f.health_milli * 100 / maxi(1, f.max_health() * 1000)
	while f.boss_phase < unit.phases.size() and percent <= unit.phases[f.boss_phase].health_percent:
		f.boss_phase += 1
	_ice_walls(sim, index, f, unit)
	_beam(sim, index, f)
	_ramp(sim, index, f, unit)
	_plague(sim, index, f, unit)
	_frenzy(sim, index, f, unit)
	_ring(sim, index, f, unit)
	_floor(sim, index, f, unit)


## Phases start once the Health falls to their percent; every one crossed
## since the last tick is queued, in order (a big hit can cross two).
static func _start_phases(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	var percent := f.health_milli * 100 / maxi(1, f.max_health() * 1000)
	while f.boss_phase < unit.phases.size() and percent <= unit.phases[f.boss_phase].health_percent:
		var phase := unit.phases[f.boss_phase]
		f.boss_phase += 1
		if phase.action:
			f.boss_queue.append(phase.action)
		sim.events.append({"type": "boss_phase", "target": index, "phase": f.boss_phase, "action": phase.action.id if phase.action else &""})


## The next ordered action is started as soon as the boss is free: it takes the
## place of what the AI would do next.
static func _order_queue(f: FighterState) -> void:
	if f.boss_queue.is_empty() or f.status != FighterState.Status.FREE:
		return
	f.buffered = f.boss_queue.pop_front()
	f.buffer_ticks = 4
	f.ai_intent = null
	f.ai_cooldown = maxi(f.ai_cooldown, 6)


## Every living soldier of the ward's unit type on the boss's team adds
## Barrier, up to the ward's cap. Nothing takes it down but damage.
static func _feed_ward(sim: CombatSim, f: FighterState, unit: UnitData) -> void:
	if unit.ward_unit == &"" or unit.ward_gain_per_second <= 0:
		return
	var n := 0
	for other in sim.fighters:
		if (other != f and other.stats.team == f.stats.team and other.stats.unit != null
				and other.stats.unit.id == unit.ward_unit and other.status != FighterState.Status.KO):
			n += 1
	if n == 0:
		return
	var gain := n * unit.ward_gain_per_second * 1000 / CombatSim.TICKS_PER_SECOND
	f.barrier_milli = mini(unit.ward_max * 1000, f.barrier_milli + gain)


## The banner: the boss keeps its banner buff only while a bearer lives. A bearer is the first living soldier of unit
## type `grunt` on its team; when it falls the next takes the banner, and with none the buff goes.
static func _banner(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.banner_buff == null:
		return
	if f.banner_index >= 0 and (f.banner_index >= sim.fighters.size() or sim.fighters[f.banner_index].status == FighterState.Status.KO):
		f.banner_index = -1
	if f.banner_index < 0:
		for j in sim.fighters.size():
			var o := sim.fighters[j]
			if (o != f and o.status != FighterState.Status.KO and o.stats.team == f.stats.team and o.stats.unit != null
					and o.stats.unit.id == &"grunt"):
				f.banner_index = j
				sim.events.append({"type": "banner_bearer", "target": j, "boss": index})
				break
	if f.banner_index >= 0:
		if f.buff != unit.banner_buff or f.buff_ticks < 5:
			sim.apply_buff(f, unit.banner_buff)
	elif f.buff == unit.banner_buff:
		f.buff = null
		f.buff_ticks = 0


## Hunted: the boss's prey is the next living enemy after the last, picked again every `hunt_seconds` or when the
## prey falls. CombatSim.nearest_opponent then returns it for the boss.
static func _hunt(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if not unit.hunts:
		return
	f.hunt_ticks -= 1
	var prey := f.hunt_index
	if prey >= 0 and (prey >= sim.fighters.size() or sim.fighters[prey].status == FighterState.Status.KO):
		f.hunt_index = -1
	if f.hunt_index >= 0 and f.hunt_ticks > 0:
		return
	var n := sim.fighters.size()
	for k in range(1, n + 1):
		var j := ((prey if prey >= 0 else index) + k) % n
		var o := sim.fighters[j]
		if j != index and o.status != FighterState.Status.KO and CombatSim.hostile(f, o) and not o.dormant:
			f.hunt_index = j
			f.hunt_ticks = unit.hunt_seconds * CombatSim.TICKS_PER_SECOND
			sim.events.append({"type": "hunted", "target": j, "boss": index, "say": "Throk has marked you. Run, and make him chase."})
			return
	f.hunt_index = -1


## Heat gauge: at full heat the boss vents as soon as it is free, and the gauge empties.
static func _heat(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.heat_max <= 0 or unit.heat_vent == null or f.boss_heat < unit.heat_max:
		return
	if f.status != FighterState.Status.FREE or not f.boss_queue.is_empty():
		return
	f.boss_heat = 0
	var loose := unbound(f)
	f.boss_queue.append(unit.unbound_vent if loose and unit.unbound_vent != null else unit.heat_vent)
	sim.events.append({"type": "heat_vent", "target": index, "unbound": loose})


## True for the moves of a vent (the vent and what it chains into): they add no heat.
static func is_vent(unit: UnitData, a: ActionData) -> bool:
	for v in [unit.heat_vent, unit.unbound_vent]:
		if v != null and (a == v or a == v.next_action):
			return true
	return false


## True once the boss is Unbound (UnitData.unbound_phase).
static func unbound(f: FighterState) -> bool:
	var unit := f.stats.unit
	return unit != null and unit.unbound_phase > 0 and f.boss_phase >= unit.unbound_phase


## The heat one landed hit adds: more once Unbound.
static func heat_per_hit(f: FighterState) -> int:
	var unit := f.stats.unit
	return unit.heat_per_hit * (unit.unbound_heat_percent if unbound(f) else 100) / 100


## Ice walls: a slab rises between the boss and its nearest enemy now and then, up to `wall_max` at once.
static func _ice_walls(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.wall_seconds <= 0:
		return
	f.wall_ticks -= 1
	if f.wall_ticks > 0:
		return
	f.wall_ticks = unit.wall_seconds * CombatSim.TICKS_PER_SECOND
	if sim.ice_wall_count() >= unit.wall_max:
		return
	var target := sim.nearest_opponent(index)
	if target < 0:
		return
	var t := sim.fighters[target]
	var from := f.pos / CombatSim.UNITS_PER_PX
	var to := t.pos / CombatSim.UNITS_PER_PX
	var mid := from + (to - from) * 6 / 10
	var d := to - from
	var long := unit.wall_length_px
	var thick := unit.wall_thick_px
	var rect: Rect2i
	if absi(d.x) >= absi(d.y):
		rect = Rect2i(mid.x - thick / 2, mid.y - long / 2, thick, long)
	else:
		rect = Rect2i(mid.x - long / 2, mid.y - thick / 2, long, thick)
	sim.add_ice_wall(rect, unit.wall_life_seconds * CombatSim.TICKS_PER_SECOND)


## A bouncing beam (ActionData.beam_bounces): once, as the move's active frames begin, the beam runs from the boss
## along its facing to the first living helper of `beam_unit` it meets, bends to the next nearest helper and so on,
## then to the nearest enemy. Every enemy near one of its lines takes `beam_damage` once. The lines go out as a
## `beam` event (sim unit points) for the view.
static func _beam(sim: CombatSim, index: int, f: FighterState) -> void:
	var a := f.action
	if f.status != FighterState.Status.ACTION or a == null or a.beam_bounces <= 0 or f.action_tick != a.startup:
		return
	if f.beam_serial == f.action_serial:
		return
	f.beam_serial = f.action_serial
	var points: Array[Vector2i] = [f.pos]
	var dir := Facing.VECTORS[f.facing] if f.facing >= 0 else Vector2i(1000, 0)
	var reach := a.reach * CombatSim.UNITS_PER_PX
	var used: Array[int] = []
	var at := f.pos
	var width := a.beam_width_px * CombatSim.UNITS_PER_PX
	var bounce := 0
	while bounce < a.beam_bounces:
		var best := -1
		var best_along := 0
		for j in sim.fighters.size():
			var c := sim.fighters[j]
			if j == index or used.has(j) or c.status == FighterState.Status.KO or c.stats.unit == null or c.stats.unit.id != a.beam_unit:
				continue
			var d := c.pos - at
			var along := (d.x * dir.x + d.y * dir.y) / Facing.SCALE
			if along <= 0 or along > reach:
				continue
			var across := absi(d.x * dir.y - d.y * dir.x) / Facing.SCALE
			if across > width:
				continue
			if best < 0 or along < best_along:
				best = j
				best_along = along
		if best < 0:
			break
		used.append(best)
		at = sim.fighters[best].pos
		points.append(at)
		bounce += 1
		# Bend toward the next nearest crystal, else toward the nearest enemy.
		var next := -1
		var next_d := 0
		for j in sim.fighters.size():
			var c := sim.fighters[j]
			if j == index or used.has(j) or c.status == FighterState.Status.KO or c.stats.unit == null or c.stats.unit.id != a.beam_unit:
				continue
			var d2 := c.pos - at
			var dsq := d2.x * d2.x + d2.y * d2.y
			if next < 0 or dsq < next_d:
				next = j
				next_d = dsq
		if next >= 0:
			var to := sim.fighters[next].pos - at
			dir = CombatSim.unit_toward(at, sim.fighters[next].pos)
			reach = CombatSim.isqrt(to.x * to.x + to.y * to.y) + width
		else:
			var prey := sim.nearest_opponent(index)
			if prey >= 0:
				dir = CombatSim.unit_toward(at, sim.fighters[prey].pos)
				points.append(sim.fighters[prey].pos)
			break
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.status == FighterState.Status.KO or not CombatSim.hostile(f, t):
			continue
		for k in range(1, points.size()):
			if _near_segment(t.pos, points[k - 1], points[k], width):
				sim.hazard_hit(j, a.beam_damage)
				if a.hit_status != null:
					sim.apply_status(t, a.hit_status)
				break
	sim.events.append({"type": "beam", "boss": index, "points": points})


## The ramp's steps: how many times `ramp_step_percent` of its Health the boss has lost.
static func ramp_steps(f: FighterState) -> int:
	var unit := f.stats.unit
	if unit == null or unit.ramp_step_percent <= 0 or (unit.ramp_damage_percent <= 0 and unit.ramp_area_percent <= 0):
		return 0
	var lost := clampi(100 - f.health_milli * 100 / maxi(1, f.max_health() * 1000), 0, 100)
	return lost / unit.ramp_step_percent


## The percent the ramp makes of the boss's damage (`damage` true) or of its ring's radius; 100 without a ramp.
static func ramp_percent(f: FighterState, damage: bool) -> int:
	var steps := ramp_steps(f)
	if steps <= 0:
		return 100
	return 100 + steps * (f.stats.unit.ramp_damage_percent if damage else f.stats.unit.ramp_area_percent)


## Tells the view each time the ramp climbs a step (the boss turns redder).
static func _ramp(sim: CombatSim, index: int, f: FighterState, _unit: UnitData) -> void:
	var steps := ramp_steps(f)
	if steps > f.boss_ramp:
		f.boss_ramp = steps
		sim.events.append({"type": "boss_ramp", "target": index, "steps": steps})


## The beam that never stops: in its last phase the boss fires its beam again every few seconds, between its moves.
static func _endless_beam(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.beam_phase <= 0 or unit.beam_move == null or f.boss_phase < unit.beam_phase:
		return
	if f.beam_ticks > 0:
		f.beam_ticks -= 1
		return
	if f.status != FighterState.Status.FREE or not f.boss_queue.is_empty():
		return
	f.beam_ticks = unit.beam_seconds * CombatSim.TICKS_PER_SECOND
	f.boss_queue.append(unit.beam_move)
	sim.events.append({"type": "endless_beam", "target": index})


## The molt: a hit the boss takes counts toward the next crack of its scales; a crack tells the view.
static func molt_hit(sim: CombatSim, index: int, f: FighterState) -> void:
	var unit := f.stats.unit
	if unit == null or unit.molt_hits <= 0 or f.molt_cracks >= unit.molt_max:
		return
	f.molt_count += 1
	if f.molt_count < unit.molt_hits:
		return
	f.molt_count = 0
	f.molt_cracks += 1
	sim.events.append({"type": "molt", "target": index, "cracks": f.molt_cracks, "last": f.molt_cracks >= unit.molt_max})


## The percent the molt adds to the boss's speed (0 without one).
static func molt_percent(f: FighterState) -> int:
	return f.molt_cracks * f.stats.unit.molt_speed_percent if f.stats.unit != null else 0


## Plague: the boss's poison jumps between its enemies when they stand together.
static func _plague(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.plague_status == null or unit.plague_radius_px <= 0:
		return
	f.plague_ticks -= 1
	if f.plague_ticks > 0:
		return
	f.plague_ticks = unit.plague_seconds * CombatSim.TICKS_PER_SECOND
	var reach := unit.plague_radius_px * CombatSim.UNITS_PER_PX
	var carriers: Array[int] = []
	for j in sim.fighters.size():
		var c := sim.fighters[j]
		if j != index and c.status != FighterState.Status.KO and CombatSim.hostile(f, c) and c.status_effect == unit.plague_status:
			carriers.append(j)
	for j in carriers:
		var c := sim.fighters[j]
		for k in sim.fighters.size():
			var t := sim.fighters[k]
			if k == j or k == index or t.status == FighterState.Status.KO or not CombatSim.hostile(f, t) or t.status_effect == unit.plague_status:
				continue
			var d := t.pos - c.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.apply_status(t, unit.plague_status)
				sim.events.append({"type": "plague", "target": k, "from": j})


## Frenzy: in its last phase the boss leaves a pool wherever it has walked.
static func _frenzy(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.frenzy_phase <= 0 or unit.frenzy_pool == null or f.boss_phase < unit.frenzy_phase:
		return
	if not f.frenzy_on:
		f.frenzy_on = true
		f.frenzy_at = f.pos
		return
	var d := f.pos - f.frenzy_at
	var step := unit.frenzy_step_px * CombatSim.UNITS_PER_PX
	if d.x * d.x + d.y * d.y < step * step:
		return
	var a := unit.frenzy_pool
	# No pool is left on dry stone.
	if on_dry(f, f.frenzy_at, a.projectile.radius):
		f.frenzy_at = f.pos
		return
	var p := ProjectileState.new()
	p.owner = index
	p.action = a
	p.action_serial = -1
	p.facing = f.facing
	p.poise = 1
	p.damage_milli = sim.hit_damage_milli(f, a, false)
	p.ticks_left = a.projectile.lifetime
	p.hits_left = a.projectile.max_hits
	p.pos = f.frenzy_at
	sim.projectiles.append(p)
	sim.events.append({"type": "frenzy_pool", "target": index, "pos": p.pos})
	f.frenzy_at = f.pos


## Blink: with an enemy close and nothing else to do, the boss is gone: a cloud and its doubles stand where it was.
static func _blink(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.blink_range_px <= 0:
		return
	if f.blink_ticks > 0:
		f.blink_ticks -= 1
		return
	if f.status != FighterState.Status.FREE or not f.boss_queue.is_empty():
		return
	var foe := sim.nearest_opponent(index)
	if foe < 0:
		return
	var away := f.pos - sim.fighters[foe].pos
	var reach := unit.blink_range_px * CombatSim.UNITS_PER_PX
	if away.x * away.x + away.y * away.y > reach * reach:
		return
	var to := blink_spot(sim, f, Facing.from_offset(away.x, away.y) if away != Vector2i.ZERO else f.facing, unit.blink_distance_px)
	if to == f.pos:
		return
	var from := f.pos
	f.blink_ticks = unit.blink_seconds * CombatSim.TICKS_PER_SECOND
	f.pos = to
	f.facing = Facing.from_offset(from.x - to.x, from.y - to.y)
	f.ai_intent = null
	if unit.blink_cloud != null and unit.blink_cloud.projectile != null:
		var a := unit.blink_cloud
		var p := ProjectileState.new()
		p.owner = index
		p.action = a
		p.action_serial = -1
		p.facing = f.facing
		p.poise = 1
		p.damage_milli = sim.hit_damage_milli(f, a, false)
		p.ticks_left = a.projectile.lifetime
		p.hits_left = a.projectile.max_hits
		p.pos = from
		sim.projectiles.append(p)
	sim.events.append({"type": "blink", "target": index, "from": from, "to": to})
	if unit.blink_double != &"":
		var n := unit.blink_doubles + (1 if unit.blink_late_phase > 0 and f.boss_phase >= unit.blink_late_phase else 0)
		sim.events.append({"type": "summon", "fighter": index, "unit": unit.blink_double, "count": n,
			"action": &"blink", "at": from / CombatSim.UNITS_PER_PX})


## Where a blink of `distance_px` lands: straight along `facing` if the way is clear and the spot is open floor, else
## the nearest heading either side of it that is, else a shorter hop; the fighter's own spot when nothing is.
static func blink_spot(sim: CombatSim, f: FighterState, facing: int, distance_px: int) -> Vector2i:
	var r := f.stats.radius()
	var hw := (sim.config.arena_half_width - r) * CombatSim.UNITS_PER_PX
	var hh := (sim.config.arena_half_height - r) * CombatSim.UNITS_PER_PX
	for shorter in [100, 60]:
		for turn in [0, 1, -1, 2, -2, 3, -3]:
			var dir: Vector2i = Facing.VECTORS[posmod(facing + turn, Facing.VECTORS.size())]
			var reach: int = distance_px * shorter / 100 * CombatSim.UNITS_PER_PX
			var to: Vector2i = f.pos + dir * reach / Facing.SCALE
			if absi(to.x) > hw or absi(to.y) > hh or not sim.line_clear(f.pos, to):
				continue
			return to
	return f.pos


## The closing ring's radius in px now; -1 while it does not burn.
static func ring_radius_px(f: FighterState) -> int:
	var unit := f.stats.unit
	if unit == null or not f.ring_on:
		return -1
	var total := maxi(1, unit.ring_seconds * CombatSim.TICKS_PER_SECOND)
	return unit.ring_start_px - (unit.ring_start_px - unit.ring_end_px) * mini(f.ring_ticks, total) / total


## The closing ring: it starts where the boss stands when its phase comes, and burns whoever stays outside.
static func _ring(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.ring_phase <= 0 or f.boss_phase < unit.ring_phase:
		return
	if not f.ring_on:
		f.ring_on = true
		f.ring_center = f.pos
		f.ring_ticks = 0
		sim.events.append({"type": "ring_start", "target": index, "pos": f.pos})
	f.ring_ticks += 1
	if f.ring_ticks % CombatSim.TICKS_PER_SECOND != 0:
		return
	var reach := ring_radius_px(f) * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.status == FighterState.Status.KO or t.dormant or not CombatSim.hostile(f, t):
			continue
		var d := t.pos - f.ring_center
		if d.x * d.x + d.y * d.y <= reach * reach:
			continue
		sim.hazard_hit(j, unit.ring_damage)
		if unit.ring_status != null and t.health_milli > 0:
			sim.apply_status(t, unit.ring_status)
		sim.events.append({"type": "ring_burn", "target": j})


## The safe spots of the burning floor (sim units); none while it is not lit.
static func floor_spots(f: FighterState) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var unit := f.stats.unit
	if unit == null or not f.floor_on:
		return out
	var n := maxi(1, unit.floor_islands)
	var reach := unit.floor_spread_px * CombatSim.UNITS_PER_PX
	for k in n:
		var step := posmod(k * CombatSim.ORBIT_STEPS / n + CombatSim.ORBIT_STEPS / 4 * 3, CombatSim.ORBIT_STEPS)
		var cos_v: int = CombatSim.ORBIT_COS[step]
		var sin_v: int = CombatSim.ORBIT_COS[posmod(step - CombatSim.ORBIT_STEPS / 4, CombatSim.ORBIT_STEPS)]
		out.append(f.floor_center + Vector2i(reach * cos_v / 1000, reach * sin_v / 1000))
	return out


## True when `at` (sim units) lies on one of the boss's dry stones (UnitData.floor_dry), `margin_px` round them counted in.
static func on_dry(f: FighterState, at: Vector2i, margin_px := 0) -> bool:
	if not f.floor_on or f.stats.unit == null or not f.stats.unit.floor_dry:
		return false
	var safe := (f.stats.unit.floor_island_px + margin_px) * CombatSim.UNITS_PER_PX
	for spot in floor_spots(f):
		var d := at - spot
		if d.x * d.x + d.y * d.y <= safe * safe:
			return true
	return false


## True once the burning floor's warning is over and it hurts.
static func floor_burns(f: FighterState) -> bool:
	return f.floor_on and f.floor_ticks >= f.stats.unit.floor_warn_seconds * CombatSim.TICKS_PER_SECOND


## The burning floor: lit where the boss stands when its phase comes; after the warning, whoever is off the islands
## is hurt every second.
static func _floor(sim: CombatSim, index: int, f: FighterState, unit: UnitData) -> void:
	if unit.floor_phase <= 0 or f.boss_phase < unit.floor_phase:
		return
	if not f.floor_on:
		f.floor_on = true
		f.floor_center = f.pos
		f.floor_ticks = 0
		sim.events.append({"type": "floor_start", "target": index, "pos": f.pos})
	f.floor_ticks += 1
	if unit.floor_dry:
		return
	if not floor_burns(f) or f.floor_ticks % CombatSim.TICKS_PER_SECOND != 0:
		return
	var spots := floor_spots(f)
	var safe := unit.floor_island_px * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.status == FighterState.Status.KO or t.dormant or not CombatSim.hostile(f, t):
			continue
		var on_island := false
		for spot in spots:
			var d := t.pos - spot
			if d.x * d.x + d.y * d.y <= safe * safe:
				on_island = true
				break
		if on_island:
			continue
		sim.hazard_hit(j, unit.floor_damage)
		if unit.floor_status != null and t.health_milli > 0:
			sim.apply_status(t, unit.floor_status)
		sim.events.append({"type": "floor_burn", "target": j})


## Sacrifice (ActionData.sacrifice_raised_percent): the user's raised dead fall for good and feed the move.
static func sacrifice(sim: CombatSim, index: int, f: FighterState) -> void:
	var a := f.action
	var eaten := 0
	for j in sim.fighters.size():
		var c := sim.fighters[j]
		if j == index or not c.raised or c.status == FighterState.Status.KO or c.lies_dead() or c.stats.team != f.stats.team:
			continue
		if eaten >= a.sacrifice_max:
			break
		c.health_milli = 0
		sim._check_ko(c, j)
		eaten += 1
		sim.events.append({"type": "sacrifice", "target": j, "boss": index, "pos": c.pos, "to": f.pos})
	f.sacrifice_percent = 100 + eaten * a.sacrifice_raised_percent


## The damage percent of `a` for what `f` sacrificed to it (100 for any other move).
static func sacrifice_percent(f: FighterState, a: ActionData) -> int:
	return f.sacrifice_percent if a != null and a.sacrifice_raised_percent > 0 and f.action == a else 100


## Raise the Fallen (ActionData.raise_fallen): the nearest of the user's own dead get up as ghosts, once each.
static func raise_fallen(sim: CombatSim, index: int, f: FighterState) -> void:
	var a := f.action
	var left := a.raise_fallen
	while left > 0:
		var best := -1
		var best_d := 0
		for j in sim.fighters.size():
			var c := sim.fighters[j]
			if j == index or c.raised or not c.lies_dead() or c.stats.team != f.stats.team or is_boss(c) or c.stats.replica:
				continue
			if c.stats.unit != null and c.stats.unit.speed_percent <= 1:
				continue
			var d := c.pos - f.pos
			var dsq := d.x * d.x + d.y * d.y
			if best < 0 or dsq < best_d:
				best = j
				best_d = dsq
		if best < 0:
			break
		var c := sim.fighters[best]
		c.raised = true
		c.health_milli = c.max_health() * 10 * a.raise_health_percent
		c.dodge_charges = sim.rules.dodge_charges
		c.stagger_milli = 0
		c.status = FighterState.Status.FREE
		sim.events.append({"type": "raise_fallen", "target": best, "boss": index, "pos": c.pos})
		left -= 1


static func _near_segment(p: Vector2i, a: Vector2i, b: Vector2i, width: int) -> bool:
	var ab := b - a
	var len_sq := ab.x * ab.x + ab.y * ab.y
	var ap := p - a
	var t_num := ap.x * ab.x + ap.y * ab.y
	var q: Vector2i = a
	if len_sq > 0 and t_num > 0:
		q = b if t_num >= len_sq else a + Vector2i(ab.x * t_num / len_sq, ab.y * t_num / len_sq)
	var d := p - q
	return d.x * d.x + d.y * d.y <= width * width


## The doubles' whisper: in the Veil of Ash a boss's doubles (UnitData.blink_double) give its next move away. While
## it winds a telegraphed move up, each living double says the move's name over its head, through the dark.
static func whisper_of(f: FighterState) -> String:
	var unit := f.stats.unit
	if unit == null or unit.veil_phase <= 0 or unit.blink_double == &"" or f.boss_phase < unit.veil_phase:
		return ""
	if f.status != FighterState.Status.ACTION or f.action == null or not f.action.telegraphed \
			or f.action_tick >= f.action.startup:
		return ""
	return f.action.display_name


## The fighters that whisper for boss `f`: its living doubles.
static func whisperers(sim: CombatSim, f: FighterState) -> Array[FighterState]:
	var out: Array[FighterState] = []
	for d in sim.fighters:
		if d != f and d.stats.unit != null and d.stats.unit.id == f.stats.unit.blink_double \
				and d.stats.team == f.stats.team and d.status != FighterState.Status.KO and not d.lies_dead():
			out.append(d)
	return out


## True when the soldiers `f`'s move calls come tempered (ActionData.summon_temper_at): one of its side's fighters of
## that unit is alive.
static func tempered(sim: CombatSim, f: FighterState) -> bool:
	var a := f.action
	if a == null or a.summon_temper_at == &"" or a.summon_tempered_unit == &"":
		return false
	for o in sim.fighters:
		if o != f and o.stats.unit != null and o.stats.unit.id == a.summon_temper_at and o.stats.team == f.stats.team \
				and o.status != FighterState.Status.KO and not o.lies_dead():
			return true
	return false
