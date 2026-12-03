class_name GearUpgrade
extends RefCounted
## Raising a piece's upgrade level with jewels from the account chest's pouch
## (JewelTable; docs/design/equipment-and-loot.md, Gear tiers, rarity and
## upgrade level). A piece is a LootItem (in the account chest) or an owned
## WeaponData / ArmorData copy (GearInstance): both carry `gear_level` and
## `attributes`. Every try takes its jewel and any extras, whatever comes of it.
## Nothing here removes a destroyed piece from where it is kept: the result
## says it must go.

enum Result { OK, MAXED, NO_JEWEL, NO_EXTRA, UPGRADED, FAILED, DESTROYED, NO_GOLD, SAVED }

const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")

var table: JewelTable
var chest: AccountChest
## The player's passive tree ranks (PassiveEffects): Steady hand, Fair premium and Salvage change the odds of the steps
## that can fail, the insurance's price and the gold a failed try gives back. Empty changes nothing.
var ranks: Dictionary = {}
## The Forge's percent off the insurance's gold (CastleEffects.forge_percent); added to the tree's Fair premium, 50 at most.
var forge_percent := 0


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
	var base := table.chance(piece.gear_level, extras)
	return mini(base + PassiveEffects.percent(ranks, &"artisan_success"), 100) if base < 100 else base


## The tier of `piece` (a LootItem or an owned weapon or armor piece).
static func tier_of(piece) -> int:
	return int(piece.tier()) if piece is LootItem else int(piece.tier)


## The gold that insures `piece`'s next step (JewelTable.insurance_gold; 0: nothing to insure).
func insurance_cost(piece) -> int:
	return CastleEffects.less_total(table.insurance_gold(piece.gear_level, tier_of(piece)), forge_percent,
		PassiveEffects.percent(ranks, &"artisan_insure"), CASTLE)


## Why `piece` can't be tried with `extras` now (`insured`: with the insurance paid), or Result.OK.
func can_upgrade(piece, extras: Array[int] = [], insured := false) -> Result:
	var kind := next_jewel(piece)
	if kind < 0:
		return Result.MAXED
	if chest.jewels[kind] == 0:
		return Result.NO_JEWEL
	var need := cost(piece, extras)
	for k in need.size():
		if chest.jewels[k] < need[k]:
			return Result.NO_EXTRA
	if insured and insurance_cost(piece) > 0 and chest.gold < insurance_cost(piece):
		return Result.NO_GOLD
	return Result.OK


## Tries the next level of `piece`: `roll` (0 to 99) under the chance
## succeeds. UPGRADED, FAILED (the piece is back to its failed level) or
## DESTROYED (its attributes are lost; the caller removes it); or why not. `insured`
## pays the insurance with the jewels, and a failure that would destroy the
## piece is SAVED: it stays as it was.
func upgrade(piece, extras: Array[int], roll: int, insured := false) -> Result:
	var r := can_upgrade(piece, extras, insured)
	if r != Result.OK:
		return r
	var odds := chance(piece, extras)
	var need := cost(piece, extras)
	for k in need.size():
		chest.jewels[k] -= need[k]
	var premium := insurance_cost(piece) if insured else 0
	chest.gold -= premium
	if roll < odds:
		piece.gear_level += 1
		return Result.UPGRADED
	# Salvage: a failed try gives back a share of the gold it cost (the insurance).
	chest.gold += premium * PassiveEffects.percent(ranks, &"artisan_salvage") / 100
	var to := table.failed_level(piece.gear_level)
	if to < 0 and premium > 0:
		return Result.SAVED
	if to < 0:
		piece.attributes.clear()
		return Result.DESTROYED
	piece.gear_level = to
	return Result.FAILED
