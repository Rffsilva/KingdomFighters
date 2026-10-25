class_name AccountChest
extends RefCounted
## The account's storage (docs/design/loot-drops.md, Storage): the Armory, the
## one normal chest the 3 characters share (`pieces`: the end chests' gear
## lands here and anything in it can be worn from the courtyard's Armory), the
## kingdom chest beside it, a pouch of jewels and gems with no limit, and the
## wallet. A character's own `owned` list holds only what it wears; the
## Armory holds the rest (tuck_spares moves a save's old spares in). The
## Armory holds a fixed number of pieces; an end chest's gear that doesn't fit
## is sold for gold on the spot (the chest can't wait).

## The Armory's pieces.
var pieces: Array[LootItem] = []
## The kingdom chest: a big dump box beside the Armory, where the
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
	return maxi(config.armory_capacity - pieces.size(), 0)


func kingdom_free_slots(config: ChestConfig) -> int:
	return maxi(config.kingdom_capacity - kingdom.size(), 0)


## Moves `piece` from the Armory to the kingdom chest. False when it isn't in
## the Armory or the kingdom chest is full.
func move_to_kingdom(piece: LootItem, config: ChestConfig) -> bool:
	if piece not in pieces or kingdom_free_slots(config) == 0:
		return false
	pieces.erase(piece)
	kingdom.append(piece)
	return true


## Moves `piece` from the kingdom chest to the Armory. False when it isn't in
## the kingdom chest or the Armory is full.
func move_to_account(piece: LootItem, config: ChestConfig) -> bool:
	if piece not in kingdom or free_slots(config) == 0:
		return false
	kingdom.erase(piece)
	pieces.append(piece)
	return true


## Whether `item` is worn by `sheet` (a hand or an armor slot).
static func is_worn_by(sheet: CharacterSheet, item) -> bool:
	return (item is WeaponData and item in sheet.weapons) or (item is ArmorData and item in sheet.armor)


## Moves what `sheet` owns but doesn't wear into the Armory. Saves from before
## the Armory (2026-10-25) kept a chest per character, which the Armory
## replaced: every piece is kept, even past the capacity (the Armory then
## takes nothing new until it is under it). Returns how many moved.
func tuck_spares(sheet: CharacterSheet) -> int:
	var moved := 0
	for item in sheet.owned.duplicate():
		if is_worn_by(sheet, item):
			continue
		pieces.append(LootItem.from_instance(item, sheet.archetype))
		sheet.owned.erase(item)
		moved += 1
	return moved


## True when the reveal should warn before the chest is broken: the Armory has
## few places left.
func is_nearly_full(config: ChestConfig) -> bool:
	return free_slots(config) < config.warn_free_slots


## Takes everything `loot` holds. Returns {stored: pieces kept, sold: pieces
## that didn't fit, gold: the gold gained (the lump and the sales)}. The gear
## goes to the Armory and is sold when it is full.
func receive(loot: ChestLoot, config: ChestConfig) -> Dictionary:
	var stored: Array[LootItem] = []
	var sold: Array[LootItem] = []
	var gained := loot.gold
	for piece in loot.gear:
		if pieces.size() < config.armory_capacity:
			pieces.append(piece)
			stored.append(piece)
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
	return {"stored": stored, "sold": sold, "gold": gained}
