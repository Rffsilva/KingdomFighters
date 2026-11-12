extends SceneTree
## Every boss unique has art of its own (to-do "Own art for the uniques", 2026-11-12): its piece is drawn from its own
## folder (art/armor/<id>/ or art/weapons/<id>/, from tools/lowpoly/unique_armor.py and unique_weapons.py) in every
## drawn facing, and its icon is its own file, not a copy of any other item's. Run with:
##   godot --headless --path . --script res://tests/test_unique_art.gd

const TABLE: UniqueTable = preload("res://data/loot/uniques.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const FACINGS := ["S", "SE", "E", "NE", "N"]

var _failures: Array[String] = []


func _init() -> void:
	_test_each_unique_has_its_own_sprite()
	_test_each_unique_has_its_own_icon()
	_test_helms_that_hide_hair()
	if _failures.is_empty():
		print("test_unique_art: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_each_unique_has_its_own_sprite() -> void:
	_check(TABLE.uniques.size() >= 43, "the table holds every unique")
	for u in TABLE.uniques:
		var piece = u.piece
		if piece is WeaponData:
			var dir := "%s/%s/" % [RIG.weapon_folder, piece.id]
			_check(ResourceLoader.exists(dir + "weapon.png"), "%s has its own weapon sprite" % u.id)
			continue
		_check(piece.art_folder() == piece.id, "%s is drawn from its own folder, not %s" % [u.id, piece.art_folder()])
		var dir := "%s/%s/" % [RIG.armor_folder, piece.art_folder()]
		match piece.slot:
			ArmorData.Slot.HELM:
				for d in FACINGS:
					_check(ResourceLoader.exists(dir + "head_%s.png" % d), "%s has head_%s" % [u.id, d])
			ArmorData.Slot.CHEST:
				for d in FACINGS:
					_check(ResourceLoader.exists(dir + "body_%s.png" % d), "%s has body_%s" % [u.id, d])
			ArmorData.Slot.PANTS:
				for d in FACINGS:
					_check(ResourceLoader.exists(dir + "legs_%s_0.png" % d), "%s has legs_%s_0" % [u.id, d])
			ArmorData.Slot.GLOVES:
				_check(ResourceLoader.exists(dir + "arm.png"), "%s has its arm" % u.id)


## A unique's icon exists and its pixels match no other item's icon (a copied file would).
func _test_each_unique_has_its_own_icon() -> void:
	var own := {}
	for u in TABLE.uniques:
		var path := _icon_path(u.piece)
		_check(ItemIcons.has_icon(u.piece), "%s has an icon" % u.id)
		own[path] = true
	var hashes := {}
	for dir in ["res://art/icons/weapons/", "res://art/icons/armor/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".png") and not own.has(dir + f):
				hashes[_hash(dir + f)] = dir + f
	for u in TABLE.uniques:
		var h := _hash(_icon_path(u.piece))
		_check(not hashes.has(h), "%s's icon is its own, not a copy of %s" % [u.id, hashes.get(h, "")])


func _test_helms_that_hide_hair() -> void:
	for id in [&"crown_of_nails", &"helm_of_bombardment", &"marrows_plume", &"magistrates_gavel_helm"]:
		_check(id in RIG.hair_hidden_by, "%s covers the hair like the helm it was built on" % id)


func _icon_path(piece) -> String:
	if piece is WeaponData:
		return ItemIcons.WEAPON_DIR + "%s.png" % piece.id
	return ItemIcons.ARMOR_DIR + "%s.png" % piece.art_folder()


func _hash(path: String) -> String:
	var tex: Texture2D = load(path)
	if tex == null:
		return path
	return tex.get_image().get_data().hex_encode().md5_text()
