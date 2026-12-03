class_name WeaponMoveSet
extends Resource
## A weapon family's choice of moves (weapon customization, decided
## 2026-11-03, docs/design/weapon-customization.md): 3 Combo enders (the
## chain's third hit; the first is the family's heavy move) and 3 Uniques (the
## first is the family's Unique). They are equally strong with different
## purposes. A character equips one of each at the Weapon Master; the extras
## unlock through weapon mastery (WeaponMastery). Written by
## tools/gen_weapon_moves.py into data/weapon_moves/.
##
## The sim never reads this: the picked moves are baked into a copy of the
## weapon when the fighter is built (WeaponMastery.bake), so a fighter's
## weapon still has one heavy and one Unique.

@export var family: StringName
@export var display_name: String
## The family's enders, the default first.
@export var enders: Array[Resource] = []
## The family's Uniques, the default first.
@export var uniques: Array[Resource] = []
## One line per ender: what it is for.
@export var ender_purposes: PackedStringArray = PackedStringArray()
## One line per Unique: what it is for.
@export var unique_purposes: PackedStringArray = PackedStringArray()


func ender(i: int) -> ActionData:
	return enders[i] as ActionData if i >= 0 and i < enders.size() else null


func unique(i: int) -> ActionData:
	return uniques[i] as ActionData if i >= 0 and i < uniques.size() else null


## Whether weapon `w` belongs to this family: it carries the family's own
## Unique (every tier, the prototype and a attribute copy share it).
func fits(w: WeaponData) -> bool:
	return w != null and not uniques.is_empty() and w.unique == uniques[0]
