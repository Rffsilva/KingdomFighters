class_name SkillSlots
extends RefCounted
## The Skills bar's content: a fighter's 2 Specials, Super and Ultimate (in
## the weapon set in hand), each with its input action, cost and whether it can
## be used now. Read-only: it never changes the sim.

## READY: usable now. SHORT: the weapons allow it but a resource is short.
## LOCKED: the weapons in hand are of the wrong type. EMPTY: nothing in the slot.
enum State { READY, SHORT, LOCKED, EMPTY }


## One entry per slot, in input order: {action, skill, state, fill, cost, short}.
## `fill` (0 to 1) is how much of the cost is held, `cost` the text to show and
## `short` which resources are missing (any of "stamina", "mana", "gauge").
static func slots(sim: CombatSim, f: FighterState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var specials := f.specials()
	# Automated Specials (Combat options) fire every carried Special, so all show.
	var shown := maxi(FighterStats.SPECIAL_SLOTS, specials.size()) if AutoCombat.automates(f, AutoFlags.SPECIALS) else FighterStats.SPECIAL_SLOTS
	for k in shown:
		out.append(_slot(sim, f, "special_%d" % (k + 1), specials[k] if k < specials.size() else null))
	var supers := f.supers()
	out.append(_slot(sim, f, "super", supers[0] if not supers.is_empty() else null))
	out.append(_slot(sim, f, "ultimate", f.ultimate()))
	return out


static func _slot(sim: CombatSim, f: FighterState, action: String, skill: ActionData) -> Dictionary:
	var slot := {"action": action, "skill": skill, "state": State.EMPTY, "fill": 0.0, "cost": "", "short": []}
	if skill == null:
		return slot
	var mana_cost := sim.mana_cost_milli(f, skill)
	var stamina_cost := sim.stamina_cost_milli(f, skill)
	var gauge_cost := sim.super_cost_milli(skill, f)
	var short: Array[String] = []
	if f.mana_milli < mana_cost:
		short.append("mana")
	if f.stamina_milli < stamina_cost:
		short.append("stamina")
	if f.super_milli < gauge_cost:
		short.append("gauge")
	var fill := 1.0
	if mana_cost > 0:
		fill = minf(fill, float(f.mana_milli) / mana_cost)
	if stamina_cost > 0:
		fill = minf(fill, float(f.stamina_milli) / stamina_cost)
	if gauge_cost > 0:
		fill = minf(fill, float(f.super_milli) / gauge_cost)
	slot.fill = fill
	slot.short = short
	if gauge_cost > 0:
		slot.cost = "%d %s" % [skill.super_cost, "bar" if skill.super_cost == 1 else "bars"]
	else:
		slot.cost = "%d MP" % (mana_cost / 1000)
	if not sim.has_class_for(f, skill):
		slot.state = State.LOCKED
		slot.cost = "needs %s" % ActionData.weapon_class_name(skill.required_class)
	elif short.is_empty():
		slot.state = State.READY
	else:
		slot.state = State.SHORT
	return slot
