class_name RetiredGear
extends RefCounted
## The gear families retired by trinity step 4b (2026-11-27, docs/design/roles-and-stats.md): the Shield, Seal,
## Catalyst and Buckler. A fighter holds one weapon now, and the Hammer, Axe, Flail and Club families come with a
## shield attached. A save that still holds one of these pieces (the Armory, the Kingdom Bank, a character's gear) turns
## it into gold once, at its sell price (ChestConfig.sale_value), and says so in one line.
##
## The pieces' data files are gone: their paths and gear tiers are the table below, read from the saved path alone.

const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")

## Retired piece file -> its gear tier.
const TIERS := {
	"res://data/weapons/round_shield/hide_shield.tres": 1,
	"res://data/weapons/round_shield/round_shield.tres": 2,
	"res://data/weapons/round_shield/bloodbear_shield.tres": 3,
	"res://data/weapons/round_shield/jotun_bulwark.tres": 4,
	"res://data/weapons/sunward_seal/wooden_ankh.tres": 1,
	"res://data/weapons/sunward_seal/sunward_seal.tres": 2,
	"res://data/weapons/sunward_seal/hierophant_seal.tres": 3,
	"res://data/weapons/sunward_seal/blazing_ankh.tres": 4,
	"res://data/weapons/catalyst/cracked_crystal.tres": 1,
	"res://data/weapons/catalyst/catalyst.tres": 2,
	"res://data/weapons/catalyst/caged_crystal.tres": 3,
	"res://data/weapons/catalyst/starheart_catalyst.tres": 4,
	"res://data/weapons/wasp_buckler/poacher_buckler.tres": 1,
	"res://data/weapons/wasp_buckler/wasp_buckler.tres": 2,
	"res://data/weapons/wasp_buckler/falconer_buckler.tres": 3,
	"res://data/weapons/wasp_buckler/stormfeather_buckler.tres": 4,
}

## The line the courtyard shows after a save was converted (empty when nothing was), set by `note`.
static var notice := ""


## Whether `path` is a retired piece.
static func is_retired(path: String) -> bool:
	return TIERS.has(path)


## The path a saved gear entry points to (a path, or a dictionary with one); "" for a worn "@index" or nothing.
static func path_of(entry) -> String:
	if entry is Dictionary:
		return str(entry.get("path", ""))
	if entry is String and not entry.begins_with("@"):
		return entry
	return ""


## What a retired piece of `path` and `rarity` sells for; 0 for any other piece.
static func gold_for(path: String, rarity := 0) -> int:
	if not TIERS.has(path):
		return 0
	return CHEST_CONFIG.sale_value(int(TIERS[path]), clampi(rarity, 0, 3))


## What a saved gear entry (see GearInstance.to_entry) is worth when it is a retired piece, else 0.
static func gold_of_entry(entry) -> int:
	var rarity := int(entry.get("rarity", 0)) if entry is Dictionary else 0
	return gold_for(path_of(entry), rarity)


## Remembers a conversion for the courtyard's line: `count` pieces for `gold`.
static func note(count: int, gold: int) -> void:
	if count <= 0:
		return
	var text := "%d retired piece%s (shields, seals, catalysts, bucklers) sold for %d gold" % [count,
		"" if count == 1 else "s", gold]
	notice = text if notice == "" else notice + "; " + text


## The notice, once: "" afterwards.
static func take_notice() -> String:
	var out := notice
	notice = ""
	return out
