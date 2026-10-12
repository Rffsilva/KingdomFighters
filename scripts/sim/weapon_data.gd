class_name WeaponData
extends Resource
## A weapon's moveset: 3 attacks and 1 defense. Every weapon (and shield)
## has all four. Fists are used when no weapon is equipped.

@export var id: StringName
@export var display_name: String
## Two-handed weapons fill both hands. One-handed ones can go in either hand;
## when dual wielding, the off hand gives the medium and the defense. Not used
## by the sim yet (no dual wielding).
@export var two_handed := false

@export_group("Moves")
## RB
@export var light_attack: ActionData
## LB
@export var medium_attack: ActionData
## RT
@export var heavy_attack: ActionData
## LT: a parry for most weapons, a block for shields.
@export var defense: ActionData
