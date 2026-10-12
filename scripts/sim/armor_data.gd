class_name ArmorData
extends Resource
## One piece of armor. Each fighter has 4 armor slots: helm, gloves, chest
## and pants. Stats are a first pass and will change.

enum Slot { HELM, GLOVES, CHEST, PANTS }
## Loot rarity: Normal items have no enchant slots.
enum Rarity { NORMAL, UNCOMMON, RARE, LEGENDARY }

## Also names the item's art folder (art/armor/<id>/).
@export var id: StringName
@export var display_name: String
@export var slot: Slot = Slot.CHEST
@export var rarity: Rarity = Rarity.NORMAL

@export_group("Stats")
## Adds to the wearer's total defense, which reduces the damage they take
## (see SimConfig.defense_scale).
@export var defense := 0
## Counts toward equip weight, limited by carry capacity.
@export var weight := 0
