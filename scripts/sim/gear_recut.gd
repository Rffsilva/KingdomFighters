class_name GearRecut
extends RefCounted
## What the Celestial Blacksmith's Recut tab does (docs/content/gear-cuts-spec.md): a piece of class armor takes
## another of its class's cuts for `CutTable.recut_gold_per_tier` x its tier in gold. Its attributes, rarity and
## upgrade level stay. A boss unique keeps its cut. A piece is a LootItem (in the Armory) or an owned ArmorData copy
## (GearInstance); the caller turns a character's shared plain piece into its own copy first, as upgrades do.

enum Result { OK, NO_CUT, SAME, NOT_YOUR_CLASS, UNIQUE, NO_GOLD }

const TABLE: CutTable = preload("res://data/loot/cut_table.tres")
const UNIQUE := 3

var chest: AccountChest


func _init(account: AccountChest) -> void:
	chest = account


## The cut id `piece` has now (&"" for a weapon or a piece with none).
static func cut_of(piece) -> StringName:
	if piece is LootItem:
		return piece.effective_cut()
	return piece.cut if piece is ArmorData else &""


## The armor data behind `piece` (null for a weapon).
static func armor_of(piece) -> ArmorData:
	var base = piece.item if piece is LootItem else piece
	return base if base is ArmorData else null


## The archetype whose cuts `piece` can take (&"" for a piece with no cut).
static func archetype_of(piece) -> StringName:
	var c := TABLE.of(cut_of(piece))
	return c.archetype if c != null else &""


## The cuts `piece` can be recut into: its class's, the one it has first.
static func options(piece) -> Array[CutData]:
	var arch := archetype_of(piece)
	var out: Array[CutData] = []
	if arch == &"":
		return out
	var own := cut_of(piece)
	for c in TABLE.of_archetype(arch):
		if c.id == own:
			out.insert(0, c)
		else:
			out.append(c)
	return out


## What a recut of `piece` costs in gold.
static func cost(piece) -> int:
	var a := armor_of(piece)
	return TABLE.recut_gold_per_tier * maxi(1, a.tier if a != null else 1)


static func is_unique(piece) -> bool:
	return int(piece.rarity) >= UNIQUE


## `free` is a recut paid with a tempered steel (Trades step 4): it asks no gold.
func can_recut(piece, cut_id: StringName, free := false) -> Result:
	var arch := archetype_of(piece)
	if arch == &"":
		return Result.NO_CUT
	if is_unique(piece):
		return Result.UNIQUE
	var target := TABLE.of(cut_id)
	if target == null or target.archetype != arch:
		return Result.NOT_YOUR_CLASS
	if target.id == cut_of(piece):
		return Result.SAME
	if not free and chest.gold < cost(piece):
		return Result.NO_GOLD
	return Result.OK


## Gives `piece` the cut and takes the gold (a `free` recut takes none: the caller has spent the steel).
func recut(piece, cut_id: StringName, free := false) -> Result:
	var r := can_recut(piece, cut_id, free)
	if r != Result.OK:
		return r
	if not free:
		chest.gold -= cost(piece)
	piece.cut = cut_id
	return Result.OK
