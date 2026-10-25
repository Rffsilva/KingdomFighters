class_name LootItem
extends RefCounted
## A piece of gear the chest dropped: the item (WeaponData or ArmorData), the
## rarity it rolled (0 Normal, 1 Uncommon, 2 Rare: gem slots only) and whose
## archetype's gear it is. Items drop at +0 with no stats.

var item: Resource
var rarity := 0
var archetype: StringName = &""


func _init(item_: Resource = null, rarity_ := 0, archetype_: StringName = &"") -> void:
	item = item_
	rarity = rarity_
	archetype = archetype_


func tier() -> int:
	return item.tier if item else 0
