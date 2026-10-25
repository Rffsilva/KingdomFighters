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


## What the gems of `items` (weapons or armor, null skipped) add up to, one
## line per effect: "Lifesteal +6%".
static func summary(items: Array) -> PackedStringArray:
	var totals := {}
	var kinds := {}
	for item in items:
		if item == null or item.gems.is_empty():
			continue
		var seen := {}
		for code in item.gems:
			var effect := TABLE.effect_of(code)
			if not seen.has(effect):
				seen[effect] = true
				totals[effect] = totals.get(effect, 0) + sum(item, effect)
				kinds[effect] = TABLE.gem_of(code)
	var effects: Array = totals.keys()
	effects.sort()
	var out := PackedStringArray()
	for effect in effects:
		var gem: GemData = kinds[effect]
		out.append(gem.short_total(totals[effect]))
	return out


## The gems a fighter wears, by where they work: armor (always) and each
## weapon set's weapons (only while that set is in hand). Lines of
## "Armor: ...", "Set 1: ..."; empty when no piece holds a gem.
static func worn_summary(p: FighterStats) -> PackedStringArray:
	var out := PackedStringArray()
	var groups := [["Armor", p.armor()], ["Set 1", [p.main_hand(0), p.off_hand_of(0)]], ["Set 2", [p.main_hand(1), p.off_hand_of(1)]]]
	for group in groups:
		var lines := summary(group[1])
		if not lines.is_empty():
			out.append("%s: %s" % [group[0], "; ".join(lines)])
	return out
