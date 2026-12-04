class_name AccountStore
extends RefCounted
## The account's chest, attribute pouch and gold wallet, saved next to the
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
		# Retired pieces were turned into gold (RetiredGear): keep the account that way at once.
		if chest.retired_count > 0:
			RetiredGear.note(chest.retired_count, chest.retired_gold)
			chest.retired_count = 0
			chest.retired_gold = 0
			save(chest, save_path)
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
		"jewels": chest.jewels.duplicate(), "gold": chest.gold}
	if not chest.unique_misses.is_empty():
		out["unique_misses"] = chest.unique_misses.duplicate()
	if not chest.realm.tree.is_empty() or chest.realm.renown > 0 or chest.realm.treasury > 0 or not chest.realm.ledger.is_empty() \
			or not chest.realm.army.is_empty() or chest.realm.siege_open > 1 \
			 or not chest.realm.map.held.is_empty() or chest.realm.map.attacking >= 0 or not chest.realm.map.news.is_empty() \
			 or not chest.realm.work.is_empty():
		out["realm"] = chest.realm.to_dict()
	if not chest.trades.is_empty():
		out["trades"] = chest.trades.duplicate()
	if chest.family_color != "":
		out["family_color"] = chest.family_color
	if chest.saved_at > 0:
		out["saved_at"] = chest.saved_at
	return out


static func _pieces_to_array(list: Array[LootItem]) -> Array:
	var out := []
	for p in list:
		var entry := {"path": GearInstance.source_of(p.item), "rarity": p.rarity, "archetype": String(p.archetype),
			"attributes": p.attributes.duplicate(), "level": p.gear_level}
		if p.effective_cut() != &"":
			entry["cut"] = String(p.effective_cut())
		out.append(entry)
	return out


static func from_dict(d: Dictionary, chest: AccountChest) -> void:
	chest.retired_gold = 0
	chest.retired_count = 0
	_pieces_from_array(d.get("pieces", []), chest.pieces, chest)
	# Saves from before the Kingdom Bank have no "kingdom" key: it starts empty.
	_pieces_from_array(d.get("kingdom", []), chest.kingdom, chest)
	var jewels: Array = d.get("jewels", [])
	for i in mini(jewels.size(), chest.jewels.size()):
		chest.jewels[i] = maxi(int(jewels[i]), 0)
	# (Saves from before 2026-11-05 hold a pouch of attributes: it is dropped, attributes are gone.)
	chest.gold = maxi(int(d.get("gold", 0)), 0) + chest.retired_gold
	chest.unique_misses.clear()
	var misses: Variant = d.get("unique_misses", {})
	if misses is Dictionary:
		for boss in misses:
			chest.unique_misses[StringName(str(boss))] = maxi(int(misses[boss]), 0)
	chest.realm = KingdomState.from_dict(d.get("realm", {}))
	chest.trades = clean_trades(d.get("trades", {}))
	chest.family_color = FamilyColor.clean(d.get("family_color", ""))
	chest.saved_at = maxi(int(d.get("saved_at", 0)), 0)


## The trade XP of a saved dictionary: known trades only, never below 0 (a save from before trades has none).
static func clean_trades(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for trade in TradeConfig.TRADES:
			if int(raw.get(str(trade), 0)) > 0:
				out[str(trade)] = int(raw[str(trade)])
	return out


static func _pieces_from_array(list: Array, into: Array[LootItem], chest: AccountChest = null) -> void:
	for e in list:
		if not e is Dictionary:
			continue
		var gold := RetiredGear.gold_of_entry(e)
		if gold > 0:
			# A retired piece (RetiredGear) is not kept; the account it came from takes its gold.
			if chest != null:
				chest.retired_gold += gold
				chest.retired_count += 1
			continue
		var item := CharacterSheet._load(str(e.get("path", "")))
		if not (item is WeaponData or item is ArmorData):
			continue
		var rarity := clampi(int(e.get("rarity", 0)), 0, 3)
		var loot := LootItem.new(GearInstance.base_of(item), rarity, StringName(str(e.get("archetype", ""))))
		loot.attributes = GearInstance.valid_attributes(item, rarity, e.get("attributes", e.get("gems", [])))
		loot.gear_level = clampi(int(e.get("level", 0)), 0, GearLevels.TABLE.max_level)
		# A cut that is not one of the piece's class (or none saved) loads as the data piece's own.
		if item is ArmorData:
			loot.cut = GearCuts.valid_cut(item, StringName(str(e.get("cut", ""))))
		into.append(loot)
