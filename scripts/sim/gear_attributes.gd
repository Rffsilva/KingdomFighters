class_name GearAttributes
extends RefCounted
## The attributes on a piece of gear and what they add up to (stored under the key `gems` until
## the rename to attributes; old saves still read it). A piece is a WeaponData or ArmorData carrying
## `rarity` (the attribute count: 0, 1 or 2), `attributes` (the attribute codes, see
## AttributeTable) and `gear_level`. Shared data pieces have none; a piece that does
## is its own copy (GearInstance).

const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")


## The total of `effect` over the attributes in `item`, a two-handed weapon's attributes
## worth the table's two-handed percent (rounded to the nearest).
static func sum(item, effect: int) -> int:
	if item == null or item.attributes.is_empty():
		return 0
	var total := 0
	for code in item.attributes:
		if TABLE.effect_of(code) == effect:
			total += TABLE.value_of(code)
	if total > 0 and item is WeaponData and item.two_handed:
		total = (total * TABLE.two_handed_percent + 50) / 100
	return total


static func slots_of(item) -> int:
	return TABLE.slots(item.rarity)


## The attribute face a piece takes.
static func face_of(item) -> int:
	return AttributeData.Face.WEAPON if item is WeaponData else AttributeData.Face.ARMOR


## A piece's tier, whether it is a data piece or a chest's LootItem.
static func tier_of(piece) -> int:
	return piece.tier() if piece is LootItem else piece.tier


## What the attributes of `items` (weapons or armor, null skipped) add up to, one
## line per effect: "Lifesteal +6%".
static func summary(items: Array) -> PackedStringArray:
	var totals := {}
	var kinds := {}
	for item in items:
		if item == null or item.attributes.is_empty():
			continue
		var seen := {}
		for code in item.attributes:
			var effect := TABLE.effect_of(code)
			if not seen.has(effect):
				seen[effect] = true
				totals[effect] = totals.get(effect, 0) + sum(item, effect)
				kinds[effect] = TABLE.attribute_of(code)
	var effects: Array = totals.keys()
	effects.sort()
	var out := PackedStringArray()
	for effect in effects:
		var attribute: AttributeData = kinds[effect]
		out.append(attribute.short_total(totals[effect]))
	return out


## The attributes a fighter wears, by where they work: armor and the weapons.
## Lines of "Armor: ...", "Weapons: ..."; empty when no piece holds a attribute.
static func worn_summary(p: FighterStats) -> PackedStringArray:
	var out := PackedStringArray()
	var groups := [["Armor", p.armor()], ["Weapons", [p.main_hand()]]]
	for group in groups:
		var lines := summary(group[1])
		if not lines.is_empty():
			out.append("%s: %s" % [group[0], "; ".join(lines)])
	return out
