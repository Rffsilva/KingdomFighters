class_name GearMerge
extends RefCounted
## Merge at the Celestial Blacksmith: MergeTable.pieces_needed pieces of the
## Armory with the same base and rarity become 1 piece of that base one rarity
## up, at +0 with empty gem slots. The pieces given up are the ones that lose
## the least (lowest upgrade level, fewest gems, the Armory's before a worn
## one); their gems go back to the account's pouch, their upgrade levels are
## lost. With a character (`sheet`) its worn pieces count too and a worn piece
## given up is taken off; the new piece always goes to the Armory.

enum Result { OK, MAXED, NOT_ENOUGH }

var table: MergeTable
var chest: AccountChest
var sheet: CharacterSheet


func _init(merge_table: MergeTable, account: AccountChest, character: CharacterSheet = null) -> void:
	table = merge_table
	chest = account
	sheet = character


## Which pieces are the same base: their data file. A piece is an Armory
## LootItem or one a character wears.
static func base_key(piece) -> String:
	return GearInstance.source_of(piece.item if piece is LootItem else piece)


## The character's worn pieces, each once per worn copy.
func worn() -> Array:
	var out: Array = []
	if sheet == null:
		return out
	var left := {}
	for item in sheet.owned:
		if not left.has(item):
			left[item] = AccountChest.worn_count(sheet, item)
		if left[item] > 0:
			left[item] -= 1
			out.append(item)
	return out


## The Armory's pieces and then the worn ones grouped by base and rarity, each
## group an array in that order, groups in the order their first piece
## appears. Pieces already at the top rarity are left out.
func groups() -> Array:
	var by_key := {}
	var out: Array = []
	for piece in chest.pieces + worn():
		if piece.rarity >= table.max_result_rarity:
			continue
		var key := "%s#%d" % [base_key(piece), piece.rarity]
		if not by_key.has(key):
			by_key[key] = []
			out.append(by_key[key])
		by_key[key].append(piece)
	return out


## The pieces a Merge of `group` gives up: the cheapest to lose first.
func chosen(group: Array) -> Array:
	var keyed: Array = []
	for k in group.size():
		keyed.append([group[k].gear_level, group[k].gems.size(), 0 if group[k] is LootItem else 1, k])
	keyed.sort()
	var out: Array = []
	for entry in keyed.slice(0, table.pieces_needed):
		out.append(group[entry[3]])
	return out


## What a Merge of `group` would make (not in the Armory yet).
func preview(group: Array) -> LootItem:
	var first = group[0]
	if first is LootItem:
		return LootItem.new(first.item, first.rarity + 1, first.archetype)
	return LootItem.new(GearInstance.base_of(first), int(first.rarity) + 1, sheet.archetype)


func can_merge(group: Array) -> Result:
	if group.is_empty() or group[0].rarity >= table.max_result_rarity:
		return Result.MAXED
	if group.size() < table.pieces_needed:
		return Result.NOT_ENOUGH
	return Result.OK


## Merges `group`; returns {result: Result, piece: the new LootItem or null,
## used: the pieces given up}.
func merge(group: Array) -> Dictionary:
	var r := can_merge(group)
	if r != Result.OK:
		return {"result": r, "piece": null, "used": []}
	var used := chosen(group)
	var piece := preview(group)
	for old in used:
		if old is LootItem:
			chest.pieces.erase(old)
		else:
			_take_off(old)
		for code in old.gems:
			chest.add_gem(code)
	chest.pieces.append(piece)
	return {"result": Result.OK, "piece": piece, "used": used}


## Removes one worn copy of `item` from the character; its slot is emptied
## when no copy is left in `owned`.
func _take_off(item: Resource) -> void:
	sheet.owned.erase(item)
	if AccountChest.worn_count(sheet, item) <= sheet.owned.count(item):
		return
	var slots: Array = sheet.weapons if item is WeaponData else sheet.armor
	var at := slots.find(item)
	if at >= 0:
		slots[at] = null
