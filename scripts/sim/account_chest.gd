class_name AccountChest
extends RefCounted
## The account-wide chest (docs/design/loot-drops.md, Storage): the 3
## characters share it. It holds a fixed number of pieces; jewels and gems
## stack in a pouch with no limit; gold is the account's wallet. An end
## chest's gear goes to the character's own chest first (receive); a piece that
## fits nowhere is sold for gold on the spot.

var pieces: Array[LootItem] = []
## The kingdom chest: a big dump box beside the account chest, where the
## characters put the pieces they don't want (ChestConfig.kingdom_capacity).
var kingdom: Array[LootItem] = []
var jewels: Array[int] = [0, 0, 0]
## Gems by code (GemTable: kind * 3 + size), sized when the first arrive.
var gems: Array[int] = []
var gold := 0
## When the chest was last changed (seconds since 1970), written by
## AccountStore.save; 0 for a save from before.
var saved_at := 0


## How many gems of `code` the pouch holds.
func gem_count(code: int) -> int:
	return gems[code] if code >= 0 and code < gems.size() else 0


func add_gem(code: int, count := 1) -> void:
	if gems.size() <= code:
		gems.resize(code + 1)
	gems[code] += count


func free_slots(config: ChestConfig) -> int:
	return maxi(config.account_capacity - pieces.size(), 0)


func kingdom_free_slots(config: ChestConfig) -> int:
	return maxi(config.kingdom_capacity - kingdom.size(), 0)


## Moves `piece` from the account chest to the kingdom chest. False when it
## isn't in the account chest or the kingdom chest is full.
func move_to_kingdom(piece: LootItem, config: ChestConfig) -> bool:
	if piece not in pieces or kingdom_free_slots(config) == 0:
		return false
	pieces.erase(piece)
	kingdom.append(piece)
	return true


## Moves `piece` from the kingdom chest to the account chest. False when it
## isn't in the kingdom chest or the account chest is full.
func move_to_account(piece: LootItem, config: ChestConfig) -> bool:
	if piece not in kingdom or free_slots(config) == 0:
		return false
	kingdom.erase(piece)
	pieces.append(piece)
	return true


## Room left in `sheet`'s own chest (its gear chest).
func character_free_slots(sheet: CharacterSheet, config: ChestConfig) -> int:
	return maxi(config.character_capacity - sheet.owned.size(), 0)


## True when the reveal should warn before the chest is broken: with a
## `sheet`, when the character's chest and the account chest together have
## few places left.
func is_nearly_full(config: ChestConfig, sheet: CharacterSheet = null) -> bool:
	var free := free_slots(config)
	if sheet != null:
		free += character_free_slots(sheet, config)
	return free < config.warn_free_slots


## Takes everything `loot` holds. Returns {stored: pieces kept, sold: pieces
## that didn't fit, gold: the gold gained (the lump and the sales), spilled:
## the stored pieces that went to the account chest}. With a `sheet` the gear
## goes to that character's own chest (its owned gear) first, then to the
## account chest when that one is full, and is sold when both are.
func receive(loot: ChestLoot, config: ChestConfig, sheet: CharacterSheet = null) -> Dictionary:
	var stored: Array[LootItem] = []
	var sold: Array[LootItem] = []
	var spilled: Array[LootItem] = []
	var gained := loot.gold
	for piece in loot.gear:
		if sheet != null and sheet.owned.size() < config.character_capacity:
			sheet.owned.append(piece.to_instance())
			stored.append(piece)
		elif pieces.size() < config.account_capacity:
			pieces.append(piece)
			stored.append(piece)
			if sheet != null:
				spilled.append(piece)
		else:
			sold.append(piece)
			gained += config.sale_value(piece.tier(), piece.rarity)
	for i in jewels.size():
		jewels[i] += loot.jewels[i]
	if gems.size() < loot.gems.size():
		gems.resize(loot.gems.size())
	for i in loot.gems.size():
		gems[i] += loot.gems[i]
	gold += gained
	return {"stored": stored, "sold": sold, "gold": gained, "spilled": spilled}
