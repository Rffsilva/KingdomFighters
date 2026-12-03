class_name GearBest
extends RefCounted
## "Better" for gear (2026-11-02, Proposed), the one rule behind the Armory's
## Equip best, the green arrow on a better piece and the loot summary's arrow:
## a higher tier wins, then a higher upgrade level, then more attributes. A piece
## that ties is not better. Only pieces the character can wear count (its
## requirements are met and armor is not too heavy).


## The sort key of a piece (a WeaponData, ArmorData or LootItem); an empty slot
## scores -1.
static func score(item) -> int:
	if item == null:
		return -1
	var tier: int = item.tier() if item is LootItem else item.tier
	return tier * 1000000 + int(item.gear_level) * 1000 + item.attributes.size()


## Whether `item` beats `current` (null: the slot is bare).
static func is_better(item, current) -> bool:
	return item != null and score(item) > score(current)


## The equipment slot (0 weapon, 1 to 4 armor: helm, gloves, chest, pants) a piece goes in.
static func slot_of(item) -> int:
	var piece = item.item if item is LootItem else GearInstance.base_of(item)
	if piece is ArmorData:
		return 1 + piece.slot
	return 0


## Whether `c` meets the requirements of `item`.
static func meets(c: CharacterSheet, item) -> bool:
	if item == null or not c.owns_gear():
		return true
	var p := c.fighter_stats()
	if item is WeaponData:
		return item.requirements_met(p)
	return p.meets_requirement(item)


## What `c`'s armor would weigh with `piece` in armor slot `armor_slot`.
static func weight_with(c: CharacterSheet, piece: ArmorData, armor_slot: int) -> int:
	var current: ArmorData = c.armor[armor_slot]
	return CharacterSheet.armor_weight(c.armor) - (current.weight if current else 0) + (piece.weight if piece else 0)


## Whether `c` can put on armor `piece`: the armor can't weigh more than the
## carry capacity (taking a piece off, or a lighter one, always works).
static func fits(c: CharacterSheet, rules: StatRules, piece: ArmorData, armor_slot: int) -> bool:
	var weight := weight_with(c, piece, armor_slot)
	return weight <= rules.carry_capacity(c.fighter_stats()) or weight <= CharacterSheet.armor_weight(c.armor)


## Whether `c` can wear `item` in equipment slot `k`.
static func wearable(c: CharacterSheet, rules: StatRules, k: int, item) -> bool:
	if item == null:
		return true
	if k < 1:
		return meets(c, item)
	return meets(c, item) and fits(c, rules, item, k - 1)


## Whether `item` (a LootItem or a piece) beats what `c` wears in its slot and
## `c` can wear it.
static func upgrades(c: CharacterSheet, rules: StatRules, item) -> bool:
	var k := slot_of(item)
	var worn = c.weapons[k] if k < 1 else c.armor[k - 1]
	var piece = item.to_instance() if item is LootItem else item
	return is_better(item, worn) and wearable(c, rules, k, piece)
