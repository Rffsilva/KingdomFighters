class_name ScholarRules
extends RefCounted
## The rules the Scholar's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Scholar"), kept out of CombatSim
## so parallel class work merges cleanly. Integer math only; every number is a field of the action or of SimConfig,
## every state a FighterState variable (StateUtil copies them). Symmetric: any fighter's Skill can carry these fields.


## Whether action `a` has a second part that heals instead of hurting.
static func mends(a: ActionData) -> bool:
	return a.part2 != null and a.part2.sch_mends


## Called after a hit of `a` by fighter `i` (`f`) landed on `t`: a two-part Skill whose second part heals mends its
## ally(ies). The amount is the part's own number (its kind, its stat), through the ordinary heal path.
static func after_hit(sim: CombatSim, i: int, f: FighterState, t: FighterState, a: ActionData) -> void:
	if not mends(a) or not CombatSim.hostile(f, t) or f.stats.replica:
		return
	var part := a.part2
	var amount := sim._part_damage_milli(f, a, part, false)
	if amount <= 0:
		return
	var who: Array[int] = []
	match part.sch_mend_who:
		0:
			var best := -1
			var best_d2 := 0
			for k in sim.fighters.size():
				var c := sim.fighters[k]
				if sim._unhealable(f, c):
					continue
				var d := c.pos - t.pos
				var d2 := d.x * d.x + d.y * d.y
				if best == -1 or d2 < best_d2:
					best = k
					best_d2 = d2
			if best != -1:
				who.append(best)
		1:
			who.append(i)
		2:
			var worst := -1
			var worst_rate := 0
			var reach := sim.config.sch_mend_range_px * CombatSim.UNITS_PER_PX
			for k in sim.fighters.size():
				var c := sim.fighters[k]
				if sim._unhealable(f, c) or c.max_health() <= 0:
					continue
				var d := c.pos - f.pos
				if d.x * d.x + d.y * d.y > reach * reach:
					continue
				var rate := c.health_milli / c.max_health()
				if worst == -1 or rate < worst_rate:
					worst = k
					worst_rate = rate
			if worst != -1:
				who.append(worst)
		3, 4:
			var centre := f.pos if part.sch_mend_who == 3 else t.pos
			var radius := sim.config.sch_mend_range_px if part.sch_mend_who == 3 else sim.config.sch_mend_radius_px
			var reach2 := radius * CombatSim.UNITS_PER_PX
			for k in sim.fighters.size():
				var c := sim.fighters[k]
				if sim._unhealable(f, c):
					continue
				var d := c.pos - centre
				if d.x * d.x + d.y * d.y <= reach2 * reach2:
					who.append(k)
	for k in who:
		var healed := sim.heal(sim.fighters[k], amount)
		if k != i:
			sim.add_heal_threat(i, healed)
		sim.events.append({"type": "heal", "target": k, "amount": (healed + 500) / 1000, "healer": i, "action": a.id})
