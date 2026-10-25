class_name AccountChest
extends RefCounted
## The account-wide chest (docs/design/loot-drops.md, Storage): the 3
## characters share it. It holds a fixed number of pieces; jewels and gems
## stack in a pouch with no limit; gold is the account's wallet. A piece that
## doesn't fit is sold for gold on the spot.

var pieces: Array[LootItem] = []
var jewels: Array[int] = [0, 0, 0]
## Gems by code (GemTable: kind * 3 + size), sized when the first arrive.
var gems: Array[int] = []
var gold := 0


## How many gems of `code` the pouch holds.
func gem_count(code: int) -> int:
	return gems[code] if code >= 0 and code < gems.size() else 0


func add_gem(code: int, count := 1) -> void:
	if gems.size() <= code:
		gems.resize(code + 1)
	gems[code] += count


func free_slots(config: ChestConfig) -> int:
	return maxi(config.account_capacity - pieces.size(), 0)


## True when the reveal should warn before the chest is broken.
func is_nearly_full(config: ChestConfig) -> bool:
	return free_slots(config) < config.warn_free_slots


## Takes everything `loot` holds. Returns {stored: pieces kept, sold: pieces
## that didn't fit, gold: the gold gained (the lump and the sales)}.
func receive(loot: ChestLoot, config: ChestConfig) -> Dictionary:
	var stored: Array[LootItem] = []
	var sold: Array[LootItem] = []
	var gained := loot.gold
	for piece in loot.gear:
		if pieces.size() < config.account_capacity:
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
