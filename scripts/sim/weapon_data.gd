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

@export_group("Moves")
## RB
@export var light_attack: ActionData
## LB
@export var medium_attack: ActionData
## RT
@export var heavy_attack: ActionData
## LT: a parry. A shield's parry can be held into a block.
@export var defense: ActionData
