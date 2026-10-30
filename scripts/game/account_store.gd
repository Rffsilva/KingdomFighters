class_name AccountStore
extends RefCounted
## The account's chest, gem pouch and gold wallet, saved next to the
## characters (every character shares it, see docs/design/loot-drops.md). On
## the web build user:// lives in the browser's storage.

const SAVE_PATH := "user://account.json"


## The saved account chest (an empty one without a save).
static func load_saved(save_path := "") -> AccountChest:
	var path := SavePaths.account_or(save_path)
	var chest := AccountChest.new()
	if not FileAccess.file_exists(path):
		return chest
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		from_dict(data, chest)
	return chest


static func save(chest: AccountChest, save_path := "") -> void:
	var path := SavePaths.account_or(save_path)
	chest.saved_at = VaultMerge.stamp_for(_saved_dict(path), VaultMerge.chest_fingerprint(to_dict(chest)), VaultMerge.chest_fingerprint)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_dict(chest), "\t"))


static func _saved_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func to_dict(chest: AccountChest) -> Dictionary:
	var out := {"pieces": _pieces_to_array(chest.pieces), "kingdom": _pieces_to_array(chest.kingdom),
		"jewels": chest.jewels.duplicate(), "gems": chest.gems.duplicate(), "gold": chest.gold}
	if chest.saved_at > 0:
		out["saved_at"] = chest.saved_at
	return out


static func _pieces_to_array(list: Array[LootItem]) -> Array:
	var out := []
	for p in list:
		out.append({"path": GearInstance.source_of(p.item), "rarity": p.rarity, "archetype": String(p.archetype),
			"gems": p.gems.duplicate(), "level": p.gear_level})
	return out


static func from_dict(d: Dictionary, chest: AccountChest) -> void:
	_pieces_from_array(d.get("pieces", []), chest.pieces)
	# Saves from before the Kingdom Bank have no "kingdom" key: it starts empty.
	_pieces_from_array(d.get("kingdom", []), chest.kingdom)
	var jewels: Array = d.get("jewels", [])
	for i in mini(jewels.size(), chest.jewels.size()):
		chest.jewels[i] = maxi(int(jewels[i]), 0)
	var gems: Array = d.get("gems", [])
	chest.gems.clear()
	for v in gems:
		chest.gems.append(maxi(int(v), 0))
	# Retired gems (Ward, Quickmend) count as the gem they became.
	var table := GearGems.TABLE
	for code in chest.gems.size():
		var now := table.canonical(code)
		if now != code:
			chest.gems[now] += chest.gems[code]
			chest.gems[code] = 0
	chest.gold = maxi(int(d.get("gold", 0)), 0)
	chest.saved_at = maxi(int(d.get("saved_at", 0)), 0)


static func _pieces_from_array(list: Array, into: Array[LootItem]) -> void:
	for e in list:
		if not e is Dictionary:
			continue
		var item := CharacterSheet._load(str(e.get("path", "")))
		if not (item is WeaponData or item is ArmorData):
			continue
		var rarity := clampi(int(e.get("rarity", 0)), 0, 2)
		var loot := LootItem.new(GearInstance.base_of(item), rarity, StringName(str(e.get("archetype", ""))))
		loot.gems = GearInstance.valid_gems(item, rarity, e.get("gems", []))
		loot.gear_level = clampi(int(e.get("level", 0)), 0, GearLevels.TABLE.max_level)
		into.append(loot)
