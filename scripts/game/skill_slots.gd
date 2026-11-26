class_name SkillSlots
extends RefCounted
## The Skills bar's content: a fighter's 2 Specials and Super (in
## the weapon set in hand), each with its input action, cost and whether it can
## be used now. Read-only: it never changes the sim.

## READY: usable now. SHORT: the weapons allow it but a resource is short.
## LOCKED: the weapons in hand are of the wrong type. EMPTY: nothing in the slot.
enum State { READY, SHORT, LOCKED, EMPTY }


## One entry per slot, in input order: {action, skill, state, fill, cost, short, cooldown_left, cooldown_total}.
## `fill` (0 to 1) is how much of the cost is held (a cooling Special: how much of its cooldown has passed), `cost`
## the text to show (a Special: its cooldown, or the time left while it cools) and `short` which resources are
## missing (any of "stamina", "cooldown", "gauge"). `cooldown_left` and `cooldown_total` are in ticks (0: no cooldown).
static func slots(sim: CombatSim, f: FighterState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var specials := f.specials()
	# Automated Specials (Combat options) fire every carried Special, so all show.
	var shown := maxi(FighterStats.SPECIAL_SLOTS, specials.size()) if AutoCombat.automates(f, AutoFlags.SPECIALS) else FighterStats.SPECIAL_SLOTS
	for k in shown:
		out.append(_slot(sim, f, "special_%d" % (k + 1), specials[k] if k < specials.size() else null))
	var supers := f.supers()
	out.append(_slot(sim, f, "super", supers[0] if not supers.is_empty() else null))
	return out


static func _slot(sim: CombatSim, f: FighterState, action: String, skill: ActionData) -> Dictionary:
	var slot := {"action": action, "skill": skill, "state": State.EMPTY, "fill": 0.0, "cost": "", "short": [],
		"cooldown_left": 0, "cooldown_total": 0}
	if skill == null:
		return slot
	var cooldown_total := sim.cooldown_ticks_of(f, skill)
	var cooldown_left := sim.special_cooldown_left(f, skill) if skill.is_special else 0
	var stamina_cost := sim.stamina_cost_milli(f, skill)
	var gauge_cost := sim.super_cost_milli(skill, f)
	var short: Array[String] = []
	if cooldown_left > 0:
		short.append("cooldown")
	if f.stamina_milli < stamina_cost:
		short.append("stamina")
	if f.super_milli < gauge_cost:
		short.append("gauge")
	var fill := 1.0
	if cooldown_left > 0 and cooldown_total > 0:
		fill = minf(fill, 1.0 - float(cooldown_left) / maxi(cooldown_total, cooldown_left))
	if stamina_cost > 0:
		fill = minf(fill, float(f.stamina_milli) / stamina_cost)
	if gauge_cost > 0:
		fill = minf(fill, float(f.super_milli) / gauge_cost)
	slot.fill = fill
	slot.short = short
	slot.cooldown_left = cooldown_left
	slot.cooldown_total = maxi(cooldown_total, cooldown_left)
	if gauge_cost > 0:
		slot.cost = "%d %s" % [skill.super_cost, "bar" if skill.super_cost == 1 else "bars"]
	elif cooldown_left > 0:
		slot.cost = seconds_text(cooldown_left)
	elif cooldown_total > 0:
		slot.cost = seconds_text(cooldown_total)
	else:
		slot.cost = ""
	if not sim.has_class_for(f, skill):
		slot.state = State.LOCKED
		slot.cost = "needs %s" % ActionData.weapon_class_name(skill.required_class)
	elif short.is_empty():
		slot.state = State.READY
	else:
		slot.state = State.SHORT
	return slot


## Ticks as seconds with one decimal under 10 s ("3.5 s"), whole seconds above ("16 s"), rounded up.
static func seconds_text(ticks: int) -> String:
	var tenths := (ticks * 10 + CombatSim.TICKS_PER_SECOND - 1) / CombatSim.TICKS_PER_SECOND
	if tenths < 100:
		return "%d.%d s" % [tenths / 10, tenths % 10]
	return "%d s" % ((tenths + 9) / 10)
