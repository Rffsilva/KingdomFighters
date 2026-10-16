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

## Base damage. The weapon's own attacks and Melee and Ranged Skills deal a
## percent of it (ActionData.damage_percent); spells ignore it.
@export var damage := 10

## Counts toward equip weight, limited by carry capacity.
@export var weight := 0

@export_group("Types")
## A weapon has a type for each scaling set here: Melee, Ranged, Magic and/or
## Holy, each with its own stat weights. A Skill of a type needs a weapon of
## that type in hand. Melee and Ranged scalings power attacks (the weapon's
## own, and Melee and Ranged Skills); Magic and Holy scalings power spells
## (Magic and Holy Skills), like Elden Ring staves and seals.
@export var melee_scaling: StatScaling
@export var ranged_scaling: StatScaling
@export var magic_scaling: StatScaling
@export var holy_scaling: StatScaling

@export_group("Moves")
## RB
@export var light_attack: ActionData
## LB
@export var medium_attack: ActionData
## RT
@export var heavy_attack: ActionData
## LT: a parry. A shield's parry can be held into a block.
@export var defense: ActionData


## The scaling of type `c` (an ActionData.WeaponClass), or null if the
## weapon isn't of that type.
func scaling_of(c: int) -> StatScaling:
	match c:
		ActionData.WeaponClass.MELEE:
			return melee_scaling
		ActionData.WeaponClass.RANGED:
			return ranged_scaling
		ActionData.WeaponClass.MAGIC:
			return magic_scaling
		ActionData.WeaponClass.HOLY:
			return holy_scaling
	return null


func has_type(c: int) -> bool:
	return scaling_of(c) != null


## The weapon's types, in the order Melee, Ranged, Magic, Holy.
func types() -> Array[int]:
	var out: Array[int] = []
	for c in [ActionData.WeaponClass.MELEE, ActionData.WeaponClass.RANGED,
			ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.HOLY]:
		if has_type(c):
			out.append(c)
	return out


## The type its attacks use when they don't name one: its first type.
func primary_type() -> int:
	var t := types()
	return t[0] if not t.is_empty() else ActionData.WeaponClass.NONE


## The damage bonus (hundredths of a percent) of its type `c` for `s`.
## Two-handed weapons get StatRules.two_handed_scaling_percent of it.
func scaling_bonus(c: int, s: FighterStats, rules: StatRules) -> int:
	var sc := scaling_of(c)
	if sc == null:
		return 0
	var b := sc.bonus(s, rules)
	return b * rules.two_handed_scaling_percent / 100 if two_handed else b


## The type whose scaling gives `s` the biggest bonus (the first on a tie):
## what this hand brings to the wielder's Power (see StatRules.power).
func best_type(s: FighterStats, rules: StatRules) -> int:
	var best := ActionData.WeaponClass.NONE
	var best_bonus := -1
	for c in types():
		var b := scaling_bonus(c, s, rules)
		if b > best_bonus:
			best = c
			best_bonus = b
	return best


## The wielder's points in the stats its type `c` scales with.
func scaling_points(c: int, s: FighterStats) -> int:
	var sc := scaling_of(c)
	return sc.points(s) if sc else 0


## The base damage (whole points) of attack `a` with this weapon, before
## stats: its percent of the weapon's damage, rounded.
func attack_damage(a: ActionData) -> int:
	return (damage * a.damage_percent + 50) / 100


func types_text() -> String:
	var names := PackedStringArray()
	for c in types():
		names.append(ActionData.weapon_class_name(c))
	return " / ".join(names)


## Whether the weapon gives action `a` (one of its moves, or its guard counter).
func has_move(a: ActionData) -> bool:
	var counter: ActionData = defense.guard_counter if defense else null
	return a != null and a in [light_attack, medium_attack, heavy_attack, defense, counter]
