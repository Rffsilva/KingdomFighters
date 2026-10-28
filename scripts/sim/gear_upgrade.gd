class_name GearUpgrade
extends RefCounted
## Raising a piece's upgrade level with jewels from the account chest's pouch
## (JewelTable; docs/design/equipment-and-loot.md, Gear tiers, rarity and
## upgrade level). A piece is a LootItem (in the account chest) or an owned
## WeaponData / ArmorData copy (GearInstance): both carry `gear_level` and
## `gems`. Every try takes its jewel and any extras, whatever comes of it.
## Nothing here removes a destroyed piece from where it is kept: the result
## says it must go.

enum Result { OK, MAXED, NO_JEWEL, NO_EXTRA, UPGRADED, FAILED, DESTROYED }

var table: JewelTable
var chest: AccountChest


func _init(jewel_table: JewelTable, account: AccountChest) -> void:
	table = jewel_table
	chest = account


## The jewel the next step of `piece` takes (-1 when it is at the top).
func next_jewel(piece) -> int:
	return table.jewel_for(piece.gear_level)


## The jewels a try takes, by kind: the step's own and the extras.
func cost(piece, extras: Array[int] = []) -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	var kind := next_jewel(piece)
	if kind >= 0:
		out[kind] += 1
	if kind >= 0 and table.takes_extras(piece.gear_level):
		for k in mini(extras.size(), out.size()):
			out[k] += maxi(extras[k], 0)
	return out


func chance(piece, extras: Array[int] = []) -> int:
	return table.chance(piece.gear_level, extras)


## Why `piece` can't be tried with `extras` now, or Result.OK.
func can_upgrade(piece, extras: Array[int] = []) -> Result:
	var kind := next_jewel(piece)
	if kind < 0:
		return Result.MAXED
	if chest.jewels[kind] == 0:
		return Result.NO_JEWEL
	var need := cost(piece, extras)
	for k in need.size():
		if chest.jewels[k] < need[k]:
			return Result.NO_EXTRA
	return Result.OK


## Tries the next level of `piece`: `roll` (0 to 99) under the chance
## succeeds. UPGRADED, FAILED (the piece is back to its failed level) or
## DESTROYED (its gems are lost; the caller removes it); or why not.
func upgrade(piece, extras: Array[int], roll: int) -> Result:
	var r := can_upgrade(piece, extras)
	if r != Result.OK:
		return r
	var odds := chance(piece, extras)
	var need := cost(piece, extras)
	for k in need.size():
		chest.jewels[k] -= need[k]
	if roll < odds:
		piece.gear_level += 1
		return Result.UPGRADED
	var to := table.failed_level(piece.gear_level)
	if to < 0:
		piece.gems.clear()
		return Result.DESTROYED
	piece.gear_level = to
	return Result.FAILED
