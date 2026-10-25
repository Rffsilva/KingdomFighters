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
	_start_phases(sim, index, f, unit)
	_order_queue(f)
	_feed_ward(sim, f, unit)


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
