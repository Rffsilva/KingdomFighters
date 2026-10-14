class_name ArmorData
extends Resource
## One piece of armor. Each fighter has 4 armor slots: helm, gloves, chest
## and pants. Stats are a first pass and will change.

enum Slot { HELM, GLOVES, CHEST, PANTS }
## Loot rarity: Normal items have no enchant slots.
enum Rarity { NORMAL, UNCOMMON, RARE, LEGENDARY }
## Armor types (see docs/design/soft-classes/defenses.md). Each requires its
## stat. NONE: untyped pieces from before the armor types (leather), no
## requirement. PLATE (Strength) gives defense; ARCANE (Intelligence) gives
## Barrier.
enum ArmorType { NONE, PLATE, ARCANE }

## Also names the item's art folder (art/armor/<id>/).
@export var id: StringName
@export var display_name: String
@export var slot: Slot = Slot.CHEST
@export var rarity: Rarity = Rarity.NORMAL
@export var armor_type: ArmorType = ArmorType.NONE
## Points needed in the armor type's stat (Plate: Strength, Arcane:
## Intelligence). Below it the piece gives nothing (it's a gate only: more of
## the stat doesn't make it stronger).
@export var requirement := 0

@export_group("Stats")
## Adds to the wearer's total defense, which reduces the damage they take
## (see SimConfig.defense_scale).
@export var defense := 0
## Max Barrier it adds: a shield over Health that soaks damage and refills
## after a while without taking any (see StatRules, Barrier).
@export var barrier := 0
## Counts toward equip weight, limited by carry capacity.
@export var weight := 0


## The stat the armor type requires, or "" for none.
func required_stat() -> StringName:
	match armor_type:
		ArmorType.PLATE:
			return &"strength"
		ArmorType.ARCANE:
			return &"intelligence"
	return &""


static func type_name(t: ArmorType) -> String:
	return ["Untyped", "Plate", "Arcane"][t]
