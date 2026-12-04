class_name GearCraft
extends RefCounted
## What the Celestial Blacksmith does with the two attribute jewels
## (2026-11-05, Ricardo): a **Jewel of Upgrade** adds one random attribute to a
## piece and raises its rarity by one (Normal to Uncommon to Rare; a Rare piece
## can't take it), a **Jewel of Shuffle** rerolls one chosen attribute into a new
## random one. A piece is a LootItem (in the Armory) or an owned WeaponData /
## ArmorData copy (GearInstance): both carry `rarity` and `attributes`. The jewel is
## spent when it works. The dice come from `seed_value`, so a test can fix them.

## The top rarity a Jewel of Upgrade can reach (Rare); Unique pieces are never crafted.
const RARE := 2

enum Result { OK, NO_JEWEL, MAXED, NO_ROOM, BAD_INDEX }

const CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const TABLE: AttributeTable = preload("res://data/attributes/attribute_table.tres")

var chest: AccountChest
## Who rolls the attributes: a new attribute leans toward the cut lines of the piece (armor) or of the cut this
## fighter wears most (weapons, of class `archetype`), as a drop's does. Null: no lean on a weapon.
var stats: FighterStats = null


func _init(account: AccountChest) -> void:
	chest = account


## The data piece (WeaponData / ArmorData) behind `piece`.
static func base_of(piece):
	return piece.item if piece is LootItem else piece


## The kinds of the piece's face it doesn't carry yet.
static func free_kinds(piece) -> Array[int]:
	var held := {}
	for code in piece.attributes:
		held[TABLE.kind_of(TABLE.canonical(code))] = true
	var out: Array[int] = []
	for k in TABLE.kinds_of_face(GearAttributes.face_of(base_of(piece))):
		if not held.has(k):
			out.append(k)
	return out


func can_upgrade(piece) -> Result:
	if int(piece.rarity) >= RARE:
		return Result.MAXED
	if chest.jewels[ChestLoot.Jewel.UPGRADE] <= 0:
		return Result.NO_JEWEL
	return Result.OK if not free_kinds(piece).is_empty() else Result.NO_ROOM


## Adds a random attribute to `piece`, raises its rarity and spends a Jewel of Upgrade.
func upgrade(piece, seed_value: int) -> Result:
	var r := can_upgrade(piece)
	if r != Result.OK:
		return r
	piece.attributes.append(_roll(DungeonRng.new(seed_value), piece))
	piece.rarity = int(piece.rarity) + 1
	chest.jewels[ChestLoot.Jewel.UPGRADE] -= 1
	return Result.OK


func can_shuffle(piece, index: int) -> Result:
	if index < 0 or index >= piece.attributes.size():
		return Result.BAD_INDEX
	if chest.jewels[ChestLoot.Jewel.SHUFFLE] <= 0:
		return Result.NO_JEWEL
	return Result.OK if not free_kinds(piece).is_empty() else Result.NO_ROOM


## Rerolls the attribute at `index` into one of a kind the piece doesn't carry,
## with a new size, and spends a Jewel of Shuffle.
func shuffle(piece, index: int, seed_value: int) -> Result:
	var r := can_shuffle(piece, index)
	if r != Result.OK:
		return r
	piece.attributes[index] = _roll(DungeonRng.new(seed_value), piece)
	chest.jewels[ChestLoot.Jewel.SHUFFLE] -= 1
	return Result.OK


## One new attribute code for `piece`: a free kind of its face, leaning toward its cut's lines (the drop's rule), a
## size by the chest's attribute weights.
func _roll(rng: DungeonRng, piece) -> int:
	var kinds := free_kinds(piece)
	var base = base_of(piece)
	var lines := ChestRoller.lean_lines(base, piece.cut if "cut" in piece else &"", piece.archetype if "archetype" in piece else &"", stats)
	var weights := {}
	for k in kinds.size():
		weights[k] = ChestRoller._attribute_weight(CONFIG, TABLE.attributes[kinds[k]], lines)
	var kind: int = kinds[rng.pick_weighted(weights)]
	var size: int = rng.pick_weighted(ChestConfig.as_weights(CONFIG.attribute_weights))
	return TABLE.code(kind, size)
