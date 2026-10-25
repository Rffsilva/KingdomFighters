class_name GemWorkshop
extends RefCounted
## What the Gemsmith does (docs/design/equipment-and-loot.md, Gems and
## Crafting), paid from the account chest's gold and gem pouch. A piece is a
## LootItem (in the account chest) or an owned WeaponData / ArmorData copy
## (GearInstance); both carry `rarity`, `gems` and `gear_level`. Nothing here
## removes a piece from where it is kept: Salvage reports that it must go.

enum Result { OK, LOCKED, NO_SLOT, NO_GEM, NO_GOLD, WRONG_FACE, NOTHING_TO_DO }

var table: GemTable
var chest: AccountChest


func _init(gem_table: GemTable, account: AccountChest) -> void:
	table = gem_table
	chest = account


static func tier_of(piece) -> int:
	return piece.tier() if piece is LootItem else piece.tier


static func face_of(piece) -> int:
	return GearGems.face_of(piece.item if piece is LootItem else piece)


static func locked(piece) -> bool:
	return piece.gear_level >= GearGems.TABLE.lock_level


func slots_of(piece) -> int:
	return table.slots(piece.rarity)


func open_slots(piece) -> int:
	return maxi(slots_of(piece) - piece.gems.size(), 0)


## Gold to Enchant `piece` with a gem of `code`.
func enchant_price(piece, code: int) -> int:
	return table.enchant_price(tier_of(piece), table.size_of(code))


func prime_price(piece) -> int:
	return table.prime_price(tier_of(piece), piece.gems.size())


func salvage_price(piece) -> int:
	return table.salvage_price(tier_of(piece))


## Why `code` can't go in `piece` now, or Result.OK.
func can_enchant(piece, code: int) -> Result:
	if locked(piece):
		return Result.LOCKED
	if open_slots(piece) == 0:
		return Result.NO_SLOT
	if table.gem_of(code).face != face_of(piece):
		return Result.WRONG_FACE
	if chest.gem_count(code) == 0:
		return Result.NO_GEM
	if chest.gold < enchant_price(piece, code):
		return Result.NO_GOLD
	return Result.OK


## Puts a gem of `code` from the pouch into an open slot, for gold.
func enchant(piece, code: int) -> Result:
	var r := can_enchant(piece, code)
	if r != Result.OK:
		return r
	chest.gold -= enchant_price(piece, code)
	chest.gems[code] -= 1
	piece.gems.append(code)
	return Result.OK


func can_prime(piece) -> Result:
	if locked(piece):
		return Result.LOCKED
	if piece.gems.is_empty():
		return Result.NOTHING_TO_DO
	if chest.gold < prime_price(piece):
		return Result.NO_GOLD
	return Result.OK


## Destroys all the gems in `piece` and opens its slots, for gold.
func prime(piece) -> Result:
	var r := can_prime(piece)
	if r != Result.OK:
		return r
	chest.gold -= prime_price(piece)
	piece.gems.clear()
	return Result.OK


func can_salvage(piece) -> Result:
	if slots_of(piece) == 0:
		return Result.NOTHING_TO_DO
	return Result.NO_GOLD if chest.gold < salvage_price(piece) else Result.OK


## Breaks `piece` and puts all its gems in the pouch, for gold. Allowed at
## +10 and up too (the caller warns); the caller removes the piece.
func salvage(piece) -> Result:
	var r := can_salvage(piece)
	if r != Result.OK:
		return r
	chest.gold -= salvage_price(piece)
	for code in piece.gems:
		chest.add_gem(code)
	piece.gems.clear()
	return Result.OK


## Whether 3 gems of `code` can become one of the next size.
func can_combine(code: int) -> Result:
	var size := table.size_of(code)
	if size >= GemTable.SIZES - 1 or chest.gem_count(code) < 3:
		return Result.NOTHING_TO_DO
	return Result.NO_GOLD if chest.gold < table.combine_price(size + 1) else Result.OK


## 3 gems of `code` become 1 of the next size.
func combine(code: int) -> Result:
	var r := can_combine(code)
	if r != Result.OK:
		return r
	chest.gold -= table.combine_price(table.size_of(code) + 1)
	chest.gems[code] -= 3
	chest.add_gem(code + 1)
	return Result.OK
