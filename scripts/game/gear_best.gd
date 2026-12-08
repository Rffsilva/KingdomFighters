class_name GearBest
extends RefCounted
## "Better" for gear (2026-11-02, Proposed), the one rule behind the Armory's
## Equip best, the green arrow on a better piece and the loot summary's arrow:
## a higher tier wins, then a higher upgrade level, then the cut the character
## wears most (`preferred_cut`; never worth a tier or a level), then more
## attributes. A piece that ties is not better, and neither is one with less Defense or Barrier than the worn
## piece (`keeps_defense`). Only pieces the character can wear count (its
## requirements are met and the gear is not too heavy: a weapon weighs like armor).


## The sort key of a piece (a WeaponData, ArmorData or LootItem); an empty slot
## scores -1.
static func score(item, preferred: StringName = &"") -> int:
	if item == null:
		return -1
	var tier: int = item.tier() if item is LootItem else item.tier
	var cut := CUT_BONUS if preferred != &"" and GearRecut.cut_of(item) == preferred else 0
	return tier * 1000000 + int(item.gear_level) * 1000 + cut + item.attributes.size()


## The tie-break of a preferred cut: more than any attribute count, less than one upgrade level.
const CUT_BONUS := 500


## The cut `c` wears on most of its armor pieces (the first worn one on a tie); the class's default cut when it
## wears none, &"" for a character with no class.
static func preferred_cut(c: CharacterSheet) -> StringName:
	var counts := {}
	var best: StringName = &""
	for piece in c.armor:
		var id := GearRecut.cut_of(piece)
		if id == &"":
			continue
		counts[id] = int(counts.get(id, 0)) + 1
		if best == &"" or counts[id] > counts[best]:
			best = id
	if best != &"":
		return best
	var d := GearRecut.TABLE.default_of(StringName(str(c.archetype)))
	return d.id if d != null else &""


## Whether `item` beats `current` (null: the slot is bare); `preferred` is the cut that wins a tie of tier and level.
static func is_better(item, current, preferred: StringName = &"") -> bool:
	return item != null and score(item, preferred) > score(current, preferred)


## Whether wearing `item` in place of `current` keeps the defense numbers of the piece taken off: a piece
## with less Defense or less Barrier than the worn one is no "best" (a higher tier of another class's armor
## kind would cost a Wizard its Barrier). An empty slot, a weapon or a bare swap always passes.
static func keeps_defense(current, item) -> bool:
	if current == null or item == null or not (current is ArmorData and item is ArmorData):
		return true
	return item.defense >= current.defense and item.barrier >= current.barrier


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


## What `c` carries now: the armor worn and the weapon in hand (a weapon weighs like armor, 2026-12-04).
static func carried(c: CharacterSheet) -> int:
	var w: WeaponData = c.weapons[0] if not c.weapons.is_empty() else null
	return CharacterSheet.armor_weight(c.armor) + (w.weight if w != null else 0)


## What `c` would carry with `piece` in armor slot `armor_slot`.
static func weight_with(c: CharacterSheet, piece: ArmorData, armor_slot: int) -> int:
	var current: ArmorData = c.armor[armor_slot]
	return carried(c) - (current.weight if current else 0) + (piece.weight if piece else 0)


## What `c` would carry with weapon `w` in hand (null: bare hands).
static func weight_with_weapon(c: CharacterSheet, w: WeaponData) -> int:
	var current: WeaponData = c.weapons[0] if not c.weapons.is_empty() else null
	return carried(c) - (current.weight if current else 0) + (w.weight if w else 0)


## Whether `c` can put on armor `piece`: what it carries can't weigh more than the
## carry capacity (taking a piece off, or a lighter one, always works).
static func fits(c: CharacterSheet, rules: StatRules, piece: ArmorData, armor_slot: int) -> bool:
	var weight := weight_with(c, piece, armor_slot)
	return weight <= rules.carry_capacity(c.fighter_stats()) or weight <= carried(c)


## Whether `c` can take weapon `w` in hand, with the same rule as armor.
static func fits_weapon(c: CharacterSheet, rules: StatRules, w: WeaponData) -> bool:
	var weight := weight_with_weapon(c, w)
	return weight <= rules.carry_capacity(c.fighter_stats()) or weight <= carried(c)


## What `item` (a weapon for k 0, else armor of equipment slot `k`) would make `c` carry.
static func weight_with_item(c: CharacterSheet, k: int, item) -> int:
	return weight_with_weapon(c, item) if k < 1 else weight_with(c, item, k - 1)


## Whether `c` can wear `item` in equipment slot `k`.
static func wearable(c: CharacterSheet, rules: StatRules, k: int, item) -> bool:
	if item == null:
		return true
	if k < 1:
		return meets(c, item) and fits_weapon(c, rules, item)
	return meets(c, item) and fits(c, rules, item, k - 1)


## Whether weapon `w` is one `c` could hold at all: it meets the requirements and weighs no more than the
## capacity on its own (Equip best takes armor off to make room for it, never the other way round).
static func carryable_weapon(c: CharacterSheet, rules: StatRules, w: WeaponData) -> bool:
	return meets(c, w) and w.weight <= rules.carry_capacity(c.fighter_stats())


## Whether `item` (a LootItem or a piece) beats what `c` wears in its slot and
## `c` can wear it.
static func upgrades(c: CharacterSheet, rules: StatRules, item) -> bool:
	var k := slot_of(item)
	var worn = c.weapons[k] if k < 1 else c.armor[k - 1]
	var piece = item.to_instance() if item is LootItem else item
	return is_better(item, worn, preferred_cut(c)) and keeps_defense(worn, piece) and wearable(c, rules, k, piece)
