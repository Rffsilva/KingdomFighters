class_name StatScaling
extends Resource
## How much damage grows with the wielder's stats, for one weapon type of a
## weapon (or a Neutral Skill's own scaling). Each weight is in hundredths of
## a percent per effective stat point (after diminishing returns, see
## StatRules): 100 = +1% damage per point.
## Damage = base × (10000 + Σ effective stat × weight) / 10000, before armor
## (see CombatSim.hit_damage_milli).

@export var strength := 0
@export var dexterity := 0
@export var endurance := 0
@export var intelligence := 0
@export var precision := 0
@export var spirit := 0


## The largest weight, in hundredths of a percent: the tier's strength of an
## off hand's effect (docs/design/combat-rework.md).
func top_weight() -> int:
	return maxi(maxi(maxi(strength, dexterity), maxi(endurance, intelligence)), maxi(precision, spirit))


## The wielder's points (before diminishing returns) in the stats this
## scaling uses: how much a hand counts when two are combined (see
## StatRules.combine_hands).
func points(s: FighterStats) -> int:
	var total := 0
	for pair in [[s.strength, strength], [s.dexterity, dexterity], [s.endurance, endurance],
			[s.intelligence, intelligence], [s.precision, precision], [s.spirit, spirit]]:
		if pair[1] != 0:
			total += pair[0]
	return total


## The bonus for these stats, in hundredths of a percent.
func bonus(s: FighterStats, rules: StatRules) -> int:
	var total := 0
	for pair in [[s.strength, strength], [s.dexterity, dexterity], [s.endurance, endurance],
			[s.intelligence, intelligence], [s.precision, precision], [s.spirit, spirit]]:
		if pair[1] != 0:
			total += rules.effective_milli(pair[0]) * pair[1] / 1000
	return total
