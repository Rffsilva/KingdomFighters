class_name ItemIcons
extends RefCounted
## Where the icons of items are (decided 2026-10-25: menus show icons, with the
## name on hover or focus). Weapons and armor pieces have one each, rendered
## from their low-poly model by tools/gen_item_icons.py: art/icons/weapons/
## <weapon id>.png and art/icons/armor/<art folder>.png. A new item gets its
## icon by being listed in that tool, and the game finds it by its id: nothing
## here names an item. The frame, rarity, tier and +level are drawn around it
## by ItemIcon. Gems have one icon per kind and size (art/icons/gems/<gem id>_
## <size>.png), the jewels, potions and the gold coin one each (art/icons/
## loot/), found by the names of their enums.

const WEAPON_DIR := "res://art/icons/weapons/"
const ARMOR_DIR := "res://art/icons/armor/"
const SLOT_DIR := "res://art/icons/slots/"
const GEM_DIR := "res://art/icons/gems/"
const LOOT_DIR := "res://art/icons/loot/"
const ARCHETYPE_DIR := "res://art/icons/archetypes/"
const MENU_DIR := "res://art/icons/menu/"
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


## The icon of gem `code` (a GemTable code): its kind's stone at its size.
static func gem_texture(table: GemTable, code: int) -> Texture2D:
	return _load(GEM_DIR + "%s_%d.png" % [table.gem_of(code).id, table.size_of(code)])


## The icon of jewel `kind` (a ChestLoot.Jewel).
static func jewel_texture(kind: int) -> Texture2D:
	return _load(LOOT_DIR + "jewel_%s.png" % ChestLoot.Jewel.keys()[kind].to_lower())


## The icon of the potion `kind` (PickupState.Kind.HEALTH_POTION or MANA_POTION).
static func potion_texture(kind: int) -> Texture2D:
	return _load(LOOT_DIR + "potion_%s.png" % ("health" if kind == PickupState.Kind.HEALTH_POTION else "mana"))


## The icon of archetype `a`: art/icons/archetypes/<id>.png if it has one (the
## Assassin's crystal knife), else `icon_weapon`'s, else its starting main-hand
## weapon (the first starting weapon), so a new archetype has one as soon as it
## has gear. Null if it has none.
static func archetype_texture(a: ArchetypeData) -> Texture2D:
	var own := _load(ARCHETYPE_DIR + "%s.png" % a.id)
	if own:
		return own
	if a.icon_weapon:
		return texture(a.icon_weapon)
	for w in a.weapons:
		if w:
			return texture(w)
	return null


## The emblem of main menu entry `key` (art/icons/menu/<key>.png).
static func menu_texture(key: StringName) -> Texture2D:
	return _load(MENU_DIR + "%s.png" % key)


## The emblem of a dungeon theme (its id) and of a monster rank (grunt,
## champion, elite, fighter, boss), in art/icons/menu/.
static func dungeon_texture(theme: StringName) -> Texture2D:
	return _load(MENU_DIR + "dungeon_%s.png" % theme)


static func rank_texture(rank: StringName) -> Texture2D:
	return _load(MENU_DIR + "rank_%s.png" % rank)


static func gold_texture() -> Texture2D:
	return _load(LOOT_DIR + "gold_coin.png")


static func _load(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]
