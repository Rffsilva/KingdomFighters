class_name GearGems
extends RefCounted
## The gems on a piece of gear and what they add up to. A piece is a
## WeaponData or ArmorData carrying `rarity` (the slot count), `gems` (codes,
## see GemTable) and `gear_level`. Shared data pieces have no gems; a piece
## that does is its own copy (GearInstance).

const TABLE: GemTable = preload("res://data/gems/gem_table.tres")


## The total of `effect` over the gems in `item`, a two-handed weapon's gems
## worth the table's two-handed percent (rounded to the nearest).
static func sum(item, effect: int) -> int:
	if item == null or item.gems.is_empty():
		return 0
	var total := 0
	for code in item.gems:
		if TABLE.effect_of(code) == effect:
			total += TABLE.value_of(code)
	if total > 0 and item is WeaponData and item.two_handed:
		total = (total * TABLE.two_handed_percent + 50) / 100
	return total


static func slots_of(item) -> int:
	return TABLE.slots(item.rarity)


static func open_slots(item) -> int:
	return maxi(slots_of(item) - item.gems.size(), 0)


## The gem face a piece takes.
static func face_of(item) -> int:
	return GemData.Face.WEAPON if item is WeaponData else GemData.Face.ARMOR


## Whether the item's gems are locked (from +10).
static func locked(item) -> bool:
	return item.gear_level >= TABLE.lock_level
