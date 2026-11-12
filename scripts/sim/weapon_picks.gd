class_name WeaponPicks
extends RefCounted
## A weapon with a picked Combo ender and Unique baked in (weapon customization,
## docs/design/weapon-customization.md). The sim reads the copy like any weapon.
## WeaponMastery.bake does it for a player's picks; Race Fighters and the level 30
## presets name theirs in data (`ender_pick`, `unique_pick`), so the same fighter
## always plays the same moves, nothing is rolled at run time.

const INDEX: WeaponMoveIndex = preload("res://data/weapon_moves/index.tres")


## The move set of weapon `w`'s family, or null (Fists, off hands, soldier gear).
static func set_for(w: WeaponData) -> WeaponMoveSet:
	if w == null:
		return null
	for s in INDEX.sets:
		if s is WeaponMoveSet and s.fits(w):
			return s
	return null


static func set_by_family(family: StringName) -> WeaponMoveSet:
	for s in INDEX.sets:
		if s is WeaponMoveSet and s.family == family:
			return s
	return null


## A copy of `w` with ender `ender` and Unique `unique` of its family (0 keeps the
## weapon's own); `w` itself when nothing is picked or it has no move set.
static func baked(w: WeaponData, ender: int, unique: int) -> WeaponData:
	if w == null or (ender == 0 and unique == 0):
		return w
	var ms := set_for(w)
	if ms == null:
		return w
	var out: WeaponData = w.duplicate()
	if ender > 0 and ms.ender(ender) != null:
		out.heavy_attack = ms.ender(ender)
	if unique > 0 and ms.unique(unique) != null:
		out.unique = ms.unique(unique)
	return out
