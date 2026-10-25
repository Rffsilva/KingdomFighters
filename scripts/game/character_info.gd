class_name CharacterInfo
extends RefCounted
## What the fight HUD no longer shows, read in the Start menu instead (decided
## 2026-10-25): the weapon sets with their types and the defenses (Armor,
## Barrier, Glancing Blows, Health regeneration) of a fighter.


## The lines of the Character page for `f`, one weapon set per line (the active
## one marked) and one line of defenses.
static func text(sim: CombatSim, f: FighterState) -> String:
	var lines := PackedStringArray()
	for set in 2:
		var hands := f.stats.held_weapons(set, sim.config.default_weapon)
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
		lines.append("Weapon set %d%s: %s (%s)" % [set + 1, "  (in hand)" if set == f.weapon_set else "",
			" + ".join(names), " + ".join(classes)])
	var defenses := PackedStringArray()
	for chip in DefenseReadout.chips(sim, f):
		defenses.append(chip.text)
	if f.max_barrier() > 0:
		defenses.append("Barrier %d" % f.max_barrier())
	lines.append("Defenses: %s" % (", ".join(defenses) if not defenses.is_empty() else "none"))
	lines.append("Health %d   Stamina %d   Mana %d" % [f.max_health(), f.max_stamina(), f.max_mana()])
	return "\n".join(lines)
