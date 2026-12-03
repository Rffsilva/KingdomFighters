class_name SkillSlots
extends RefCounted
## The Skills bar's content: a fighter's 3 Specials and Super, each with its input action, cost and whether it can
## be used now. Read-only: it never changes the sim.

## READY: usable now. SHORT: the weapons allow it but a resource is short.
## LOCKED: the weapons in hand are of the wrong type. EMPTY: nothing in the slot.
enum State { READY, SHORT, LOCKED, EMPTY }


## One entry per slot, in input order: {action, skill, state, fill, cost, short, mana_cost, cooldown_left, cooldown_total, level}.
## `level` is the Skill's level (1 when it has none). `fill` (0 to 1) is how much of the cost is held (Mana, the gauge,
## or how much of a control Special's cooldown has passed), `cost` the text to show (a Special: its Mana as a number,
## the time left while a control Special cools; a Super: its bars) and `short` which resources are missing (any of
## "mana", "cooldown", "gauge"). `mana_cost` is whole Mana (0: none). `cooldown_left` and `cooldown_total` are in
## ticks (0: no cooldown; only control Specials have one).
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
		"mana_cost": 0, "cooldown_left": 0, "cooldown_total": 0, "level": 1}
	if skill == null:
		return slot
	slot.level = int(f.stats.skill_levels.get(skill.data_path(), 1))
	var cooldown_total := sim.cooldown_ticks_of(f, skill)
	var cooldown_left := sim.special_cooldown_left(f, skill) if skill.is_special else 0
	var gauge_cost := sim.super_cost_milli(skill, f)
	var mana_cost := sim.mana_cost_milli(f, skill)
	var short: Array[String] = []
	if cooldown_left > 0:
		short.append("cooldown")
	if f.mana_milli < mana_cost:
		short.append("mana")
	if f.super_milli < gauge_cost:
		short.append("gauge")
	var fill := 1.0
	if cooldown_left > 0 and cooldown_total > 0:
		fill = minf(fill, 1.0 - float(cooldown_left) / maxi(cooldown_total, cooldown_left))
	if mana_cost > 0:
		fill = minf(fill, float(f.mana_milli) / mana_cost)
	if gauge_cost > 0:
		fill = minf(fill, float(f.super_milli) / gauge_cost)
	slot.fill = fill
	slot.short = short
	slot.mana_cost = mana_cost / 1000
	slot.cooldown_left = cooldown_left
	slot.cooldown_total = maxi(cooldown_total, cooldown_left)
	if gauge_cost > 0:
		slot.cost = "%d %s" % [skill.super_cost, "bar" if skill.super_cost == 1 else "bars"]
	elif cooldown_left > 0:
		slot.cost = seconds_text(cooldown_left)
	elif mana_cost > 0:
		slot.cost = "%d" % (mana_cost / 1000)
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
