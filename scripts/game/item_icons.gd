class_name ItemIcons
extends RefCounted
## Where the icons of items are (decided 2026-10-25: menus show icons, with the
## name on hover or focus). Weapons and armor pieces have one each, rendered
## from their low-poly model by tools/gen_item_icons.py: art/icons/weapons/
## <weapon id>.png and art/icons/armor/<art folder>.png. A new item gets its
## icon by being listed in that tool, and the game finds it by its id: nothing
## here names an item. The frame, rarity, tier and +level are drawn around it
## by ItemIcon.

const WEAPON_DIR := "res://art/icons/weapons/"
const ARMOR_DIR := "res://art/icons/armor/"
const SLOT_DIR := "res://art/icons/slots/"
## The silhouettes of art/icons/slots/ (the equipment slots, hands first).
const HAND_SLOTS: Array[StringName] = [&"main_hand", &"off_hand"]
const ARMOR_SLOTS: Array[StringName] = [&"helm", &"gloves", &"chest", &"pants"]

static var _cache := {}


## The icon of `item` (a WeaponData or ArmorData), or null if it has none.
static func texture(item) -> Texture2D:
	if item is WeaponData:
		return _load(WEAPON_DIR + "%s.png" % item.id)
	if item is ArmorData:
		return _load(ARMOR_DIR + "%s.png" % item.art_folder())
	return null


## Whether `item` has an icon of its own.
static func has_icon(item) -> bool:
	return texture(item) != null


## The silhouette for an empty equipment slot: `k` is a CharacterSheet hand
## (0 to 3, main hand then off hand of each set) or, from 4, an ArmorData.Slot
## plus 4.
static func slot_texture(k: int) -> Texture2D:
	var name: StringName = HAND_SLOTS[k % 2] if k < 4 else ARMOR_SLOTS[k - 4]
	return _load(SLOT_DIR + "%s.png" % name)


static func _load(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]
