class_name CharacterInfo
extends RefCounted
## What the fight HUD no longer shows, read in the Start menu instead (decided
## 2026-10-25): the weapons with their types and the defenses (Armor,
## Barrier, Delayed damage) of a fighter, then every number of the character
## (`CharacterStats`: damage per hit, Health, Stamina, Mana, regeneration ...).


## The lines of the Character page for `f`, the weapons and one line of defenses.
static func text(sim: CombatSim, f: FighterState) -> String:
	var lines := PackedStringArray()
	var hands := f.stats.held_weapons(sim.config.default_weapon)
	var names := PackedStringArray()
	var classes := PackedStringArray()
	for w in hands:
		if w == null:
			continue
		names.append(w.display_name)
		for c in w.types():
			var name := ActionData.weapon_class_name(c)
			if not classes.has(name):
				classes.append(name)
	lines.append("Weapons: %s (%s)" % [" + ".join(names), " + ".join(classes)])
	var defenses := PackedStringArray()
	for chip in DefenseReadout.chips(sim, f):
		defenses.append(chip.text)
	if f.max_barrier() > 0:
		defenses.append("Barrier %d" % f.max_barrier())
	lines.append("Defenses: %s" % (", ".join(defenses) if not defenses.is_empty() else "none"))
	# Every number of the Armory's Character panel (2026-10-28), a line a
	# group so the page stays short.
	var groups := {}
	for row in CharacterStats.rows(f.stats, sim.rules, sim.config):
		if not groups.has(row.group):
			groups[row.group] = PackedStringArray()
		groups[row.group].append("%s %s" % [row.label, CharacterStats.format(row.value, row.fmt)])
	for group in groups:
		lines.append("")
		lines.append("%s: %s" % [group, "  ·  ".join(groups[group])])
	return "\n".join(lines)
