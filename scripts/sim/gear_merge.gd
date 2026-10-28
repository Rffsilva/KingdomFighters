class_name GearMerge
extends RefCounted
## Merge at the Celestial Blacksmith: MergeTable.pieces_needed pieces of the
## Armory with the same base and rarity become 1 piece of that base one rarity
## up, at +0 with empty gem slots. The pieces given up are the ones that lose
## the least (lowest upgrade level, fewest gems); their gems go back to the
## account's pouch, their upgrade levels are lost.

enum Result { OK, MAXED, NOT_ENOUGH }

var table: MergeTable
var chest: AccountChest


func _init(merge_table: MergeTable, account: AccountChest) -> void:
	table = merge_table
	chest = account


## Which pieces are the same base: their data file.
static func base_key(piece: LootItem) -> String:
	return GearInstance.source_of(piece.item)


## The Armory's pieces grouped by base and rarity, each group an array in the
## Armory's order, groups in the order their first piece appears. Pieces
## already at the top rarity are left out.
func groups() -> Array:
	var by_key := {}
	var out: Array = []
	for piece in chest.pieces:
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
		keyed.append([group[k].gear_level, group[k].gems.size(), k])
	keyed.sort()
	var out: Array = []
	for entry in keyed.slice(0, table.pieces_needed):
		out.append(group[entry[2]])
	return out


## What a Merge of `group` would make (not in the Armory yet).
func preview(group: Array) -> LootItem:
	var first: LootItem = group[0]
	return LootItem.new(first.item, first.rarity + 1, first.archetype)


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
		chest.pieces.erase(old)
		for code in old.gems:
			chest.add_gem(code)
	chest.pieces.append(piece)
	return {"result": Result.OK, "piece": piece, "used": used}
