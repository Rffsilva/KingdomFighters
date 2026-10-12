class_name WeaponData
extends Resource
## A weapon's moveset: 3 attacks and 1 defense. Every weapon (and shield)
## has all four. Fists are used when no weapon is equipped.

@export var id: StringName
@export var display_name: String
## Two-handed weapons fill both hands: nothing goes in the off hand. One-handed
## ones can go in either hand; when dual wielding, the main hand gives the
## light and heavy, the off hand the medium and the defense.
@export var two_handed := false
## Shields go in the off hand. Their defense can be held into a block.
@export var is_shield := false

@export_group("Class")
## Melee (Strength, Martial abilities), Magic (staves and wands: Intelligence,
## Magic abilities), Holy (Incantations) or Ranged (bows: Precision). Its
## abilities need a weapon of the class in hand.
@export var weapon_class: ActionData.WeaponClass = ActionData.WeaponClass.MELEE
## How damage grows with the wielder's stats: its own attacks, and the
## abilities that scale with it. With several entries, the one that gives the
## most is used (a Holy weapon: Strength + Endurance or Endurance +
## Intelligence).
@export var scaling: Array[StatScaling] = []

@export_group("Moves")
## RB
@export var light_attack: ActionData
## LB
@export var medium_attack: ActionData
## RT
@export var heavy_attack: ActionData
## LT: a parry. A shield's parry can be held into a block.
@export var defense: ActionData


## The damage bonus of this weapon for `s`'s stats, in hundredths of a
## percent: the best of its scaling entries.
func scaling_bonus(s: FighterStats) -> int:
	var best := 0
	for entry in scaling:
		if entry:
			best = maxi(best, entry.bonus(s))
	return best


## Whether the weapon gives action `a` (one of its moves, or its guard counter).
func has_move(a: ActionData) -> bool:
	var counter: ActionData = defense.guard_counter if defense else null
	return a != null and a in [light_attack, medium_attack, heavy_attack, defense, counter]
