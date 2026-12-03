class_name AccountChest
extends RefCounted
## The account's storage (docs/design/loot-drops.md, Storage): the Armory, the
## one normal chest the 5 characters share (`pieces`: the end chests' gear
## lands here and anything in it can be worn from the courtyard's Armory), the
## Kingdom Bank beside it, a pouch of jewels with no limit, and the
## wallet. A character's own `owned` list holds only what it wears; the
## Armory holds the rest (tuck_spares moves a save's old spares in). The
## Armory holds a fixed number of pieces; an end chest's gear that doesn't fit
## is sold for gold on the spot (the chest can't wait).

## The Armory's pieces.
var pieces: Array[LootItem] = []
## The Kingdom Bank: a big dump box beside the Armory, where the
## characters put the pieces they don't want (ChestConfig.kingdom_capacity).
var kingdom: Array[LootItem] = []
var jewels: Array[int] = [0, 0, 0, 0, 0]
var gold := 0
## The account's family color as "#rrggbb" (FamilyColor): "" until one is picked (nothing is drawn: a save from
## before keeps its look), "none" when the player chose no sash.
var family_color := ""
## The Kingdom's own things when it is kept on this device (a player alone has a Kingdom of one): its treasury
## and Renown. An Online Kingdom's are on the game server (ServerState.realm).
var realm := KingdomState.new()
## The family's trade XP (docs/design/trades.md): trade id -> XP; TradeConfig.level_of gives the level. A trade level is
## the account's, not one fighter's. An Online Kingdom keeps it in the account's vault on the server.
var trades: Dictionary = {}
## Boss kills without their unique, per boss (unit id): the chance grows with each
## (UniqueTable.miss_percent) until it drops.
var unique_misses: Dictionary = {}
## Retired pieces (RetiredGear) the save held, turned into gold when it was read: how many, and the gold they
## added to `gold`. Never saved; the loader says so once and clears them.
var retired_gold := 0
var retired_count := 0
## When the chest was last changed (seconds since 1970), written by
## AccountStore.save; 0 for a save from before.
var saved_at := 0


## Places left in the Armory (a very big number when it has no limit).
func free_slots(config: ChestConfig) -> int:
	if config.armory_capacity <= 0:
		return 1 << 30
	return maxi(config.armory_capacity - pieces.size(), 0)


## `extra` is the Vault's added slots (PassiveEffects.bank_slots).
func kingdom_free_slots(config: ChestConfig, extra := 0) -> int:
	return maxi(config.kingdom_capacity + extra - kingdom.size(), 0)


## Moves `piece` from the Armory to the Kingdom Bank. False when it isn't in
## the Armory or the Kingdom Bank is full.
func move_to_kingdom(piece: LootItem, config: ChestConfig, extra := 0) -> bool:
	if piece not in pieces or kingdom_free_slots(config, extra) == 0:
		return false
	pieces.erase(piece)
	kingdom.append(piece)
	return true


## Moves `piece` from the Kingdom Bank to the Armory. False when it isn't in
## the Kingdom Bank or the Armory is full.
func move_to_account(piece: LootItem, config: ChestConfig) -> bool:
	if piece not in kingdom or free_slots(config) == 0:
		return false
	kingdom.erase(piece)
	pieces.append(piece)
	return true


## Whether `item` is worn by `sheet` (a hand or an armor slot).
static func is_worn_by(sheet: CharacterSheet, item) -> bool:
	return (item is WeaponData and item in sheet.weapons) or (item is ArmorData and item in sheet.armor)


## How many slots of `sheet` wear `item`.
static func worn_count(sheet: CharacterSheet, item) -> int:
	if item is WeaponData:
		return sheet.weapons.count(item)
	return sheet.armor.count(item) if item is ArmorData else 0


## What `sheet` owns beyond what it wears: each worn slot accounts for one
## copy, so two equal plain pieces are two (one worn, one spare).
static func spares(sheet: CharacterSheet) -> Array:
	var out := []
	var left := {}
	for item in sheet.owned:
		if not left.has(item):
			left[item] = worn_count(sheet, item)
		if left[item] > 0:
			left[item] -= 1
		else:
			out.append(item)
	return out


## Moves what `sheet` owns but doesn't wear into the Armory. Saves from before
## the Armory (2026-10-25) kept a chest per character, which the Armory
## replaced: every piece is kept, even past the capacity (the Armory then
## takes nothing new until it is under it). Returns how many moved.
func tuck_spares(sheet: CharacterSheet) -> int:
	var moved := 0
	for item in spares(sheet):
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
	var rolls: Dictionary = loot.unique_rolls
	if rolls.is_empty() and loot.unique_boss != &"":
		rolls = {loot.unique_boss: loot.unique_dropped}
	for boss in rolls:
		unique_misses[boss] = 0 if rolls[boss] else int(unique_misses.get(boss, 0)) + 1
	for piece in loot.gear:
		if config.armory_has_room(pieces.size()):
			pieces.append(piece)
			stored.append(piece)
		else:
			sold.append(piece)
			gained += config.sale_value(piece.tier(), piece.rarity)
	for i in jewels.size():
		jewels[i] += loot.jewels[i]
	gold += gained
	return {"stored": stored, "sold": sold, "gold": gained}
