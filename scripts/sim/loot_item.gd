class_name LootItem
extends RefCounted
## A piece of gear the chest dropped: the item (WeaponData or ArmorData), the
## rarity it rolled (0 Normal, 1 Uncommon, 2 Rare: the number of attributes) and
## whose archetype's gear it is. Items drop at +0 with the attributes their
## rarity rolled (`attributes`, kept under its old name); the upgrade level comes
## later (the Celestial Blacksmith).

var item: Resource
var rarity := 0
var archetype: StringName = &""
## The attribute codes (AttributeTable) it rolled, and the upgrade level (+0 to +12).
var attributes: Array[int] = []
var gear_level := 0
## The cut an armor piece rolled (a CutData id; empty = the data piece's own).
var cut: StringName = &""


func _init(item_: Resource = null, rarity_ := 0, archetype_: StringName = &"") -> void:
	item = item_
	rarity = rarity_
	archetype = archetype_


## The cut the piece has: what it rolled, else its data piece's.
func effective_cut() -> StringName:
	if cut != &"":
		return cut
	return item.cut if item is ArmorData else &""


func tier() -> int:
	return item.tier if item else 0


func display_name() -> String:
	return item.display_name if item else ""


## The piece as a character owns it (see GearInstance).
func to_instance() -> Resource:
	return GearInstance.make(GearInstance.base_of(item), rarity, attributes, gear_level, cut)


## A chest piece for `owned`, a character's piece.
static func from_instance(owned: Resource, archetype_: StringName = &"") -> LootItem:
	var piece := LootItem.new(GearInstance.base_of(owned), int(owned.rarity), archetype_)
	piece.attributes = owned.attributes.duplicate()
	piece.gear_level = owned.gear_level
	if owned is ArmorData:
		piece.cut = owned.cut
	return piece
