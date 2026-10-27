class_name SkillReadout
extends RefCounted
## What menus say about a Skill's damage (2026-10-27): the damage one of its
## hits deals a character with the weapons of a set, before the target's armor.
## It asks a throwaway CombatSim (CombatSim.hit_damage_milli), so the number is
## the one combat uses: the Skill's percent of the weapons' damage for a Melee
## or Ranged Skill, a spell's own base, Power, gear levels and dual wielding.


## One hit of `a` by a character with `stats`, holding weapon set `set`, in whole
## points. 0 for a Skill that deals no damage and for a typed Skill with no
## weapon of its type in that set.
static func damage(a: ActionData, stats: FighterStats, set: int, config: SimConfig) -> int:
	if a == null or (a.damage <= 0 and a.damage_percent <= 0):
		return 0
	if not CharacterSheet.usable(a, CharacterSheet.hands(stats, set)):
		return 0
	var sim := CombatSim.new(config, 1)
	sim.add_fighter(stats.duplicate(), Vector2i.ZERO, 0)
	var f := sim.fighters[0]
	f.weapon_set = set
	return (sim.hit_damage_milli(f, a, a.projectile == null) + 500) / 1000


## "Damage 34 a hit" for the detail panel, "" when the Skill deals none here.
static func text(a: ActionData, stats: FighterStats, set: int, config: SimConfig) -> String:
	var d := damage(a, stats, set, config)
	return "Damage %d a hit" % d if d > 0 else ""
