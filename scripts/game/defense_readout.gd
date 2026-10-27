class_name DefenseReadout
extends RefCounted
## The defenses besides the Barrier (decided 2026-10-25), now read on the Start
## menu's Character page (CharacterInfo, 2026-10-25) and no longer a chip row on the
## HUD: Armor (and how much of a hit it cuts),
## Delayed damage (the share of Health damage put off as Delayed damage) and
## plus a cue on the Health bar itself: an iron rim for Armor. Health
## regeneration is the same 1% of max Health a second for everyone, so it isn't a
## defense and isn't shown here. Only the defenses the fighter has show. Pure numbers, read through the sim's rules.

enum Kind { ARMOR, GLANCING }


## One chip per defense the fighter has, as {kind, text}, in Kind order.
static func chips(sim: CombatSim, f: FighterState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var armor := f.stats.total_defense(sim.rules)
	if armor > 0:
		out.append({"kind": Kind.ARMOR, "text": "Armor %d  -%d%%" % [armor, armor_cut_percent(sim.config, armor)]})
	var glancing := f.stats.glancing_percent(sim.rules)
	if glancing > 0:
		out.append({"kind": Kind.GLANCING, "text": "Delayed %d%%" % glancing})
	return out


## The share of a hit that `armor` takes off (CombatSim multiplies damage by
## defense_scale / (defense_scale + armor)), rounded down.
static func armor_cut_percent(config: SimConfig, armor: int) -> int:
	return 100 - 100 * config.defense_scale / (config.defense_scale + armor)


