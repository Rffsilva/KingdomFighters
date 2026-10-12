class_name StatScaling
extends Resource
## How much a weapon's damage grows with the wielder's stats. Each weight is
## in hundredths of a percent per stat point: 100 = +1% damage per point.
## Damage = base × (10000 + Σ stat × weight) / 10000, before armor.

@export var strength := 0
@export var dexterity := 0
@export var endurance := 0
@export var intelligence := 0
@export var precision := 0


## The bonus for these stats, in hundredths of a percent.
func bonus(s: FighterStats) -> int:
	return (s.strength * strength + s.dexterity * dexterity + s.endurance * endurance
		+ s.intelligence * intelligence + s.precision * precision)
