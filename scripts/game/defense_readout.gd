class_name DefenseReadout
extends RefCounted
## The defenses besides the Barrier (decided 2026-10-25), now read on the Start
## menu's Character page (CharacterInfo, 2026-10-25) and no longer a chip row on the
## HUD: Armor (and how much of a hit it cuts),
## Glancing Blows (the share of Health damage put off as Staggered damage) and
## Health regeneration (per second), plus the two cues on the Health bar itself:
## an iron rim for Armor and a gold pulse while Health regenerates. Only the
## defenses the fighter has show. Pure numbers, read through the sim's rules.

enum Kind { ARMOR, GLANCING, REGEN }


## One chip per defense the fighter has, as {kind, text}, in Kind order.
static func chips(sim: CombatSim, f: FighterState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var armor := f.stats.total_defense(sim.rules)
	if armor > 0:
		out.append({"kind": Kind.ARMOR, "text": "Armor %d  -%d%%" % [armor, armor_cut_percent(sim.config, armor)]})
	var glancing := f.stats.glancing_percent(sim.rules)
	if glancing > 0:
		out.append({"kind": Kind.GLANCING, "text": "Glancing %d%%" % glancing})
	if has_armor_regen(f.stats, sim.rules):
		var regen := regen_per_second(f.stats, sim.rules)
		out.append({"kind": Kind.REGEN, "text": "Regen +%s/s" % String.num(regen, 1)})
	return out


## The share of a hit that `armor` takes off (CombatSim multiplies damage by
## defense_scale / (defense_scale + armor)), rounded down.
static func armor_cut_percent(config: SimConfig, armor: int) -> int:
	return 100 - 100 * config.defense_scale / (config.defense_scale + armor)


## Whether the armor worn adds Health regeneration (Vestments and its hybrids).
## The base 1 a second everyone has isn't a defense and isn't shown.
static func has_armor_regen(stats: FighterStats, rules: StatRules) -> bool:
	return stats.health_regen_milli(rules) > stats.health_regen_per_second * 1000


## Health regained per second, from every source (stats, Vestments).
static func regen_per_second(stats: FighterStats, rules: StatRules) -> float:
	return stats.health_regen_milli(rules) / 1000.0


## True while `f` is regaining Health through its armor (the Health bar pulses gold).
static func is_regenerating(sim: CombatSim, f: FighterState) -> bool:
	return f.status != FighterState.Status.KO and f.health() < f.max_health() \
		and has_armor_regen(f.stats, sim.rules)
