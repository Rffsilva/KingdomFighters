extends SceneTree
## Headless tests for the item icons (docs/design/art-style.md, Item icons):
## every weapon and armor piece the game has an icon, found by its id, and the
## empty-slot silhouettes. Run with:
##   godot --headless --path . --script res://tests/test_item_icons.gd

## Weapons that are no item: bare fists and the training dummy's.
const NO_ICON := [&"fists", &"training_dummy"]

var _failures: Array[String] = []


func _init() -> void:
	_test_every_item_has_an_icon()
	_test_slot_silhouettes()
	_test_icon_follows_the_art_folder()
	if _failures.is_empty():
		print("test_item_icons: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## Every .tres under `dir` that is a `kind` (WeaponData or ArmorData).
func _items(dir: String, kind: Script) -> Array:
	var out: Array = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_items(dir + "/" + d, kind))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			var r := load(dir + "/" + f)
			if r and r.get_script() == kind:
				out.append(r)
	return out


func _test_every_item_has_an_icon() -> void:
	var weapons := _items("res://data/weapons", WeaponData)
	var armor := _items("res://data/armor", ArmorData)
	_check(weapons.size() > 100, "found the weapons (%d)" % weapons.size())
	_check(armor.size() > 300, "found the armor pieces (%d)" % armor.size())
	var missing := PackedStringArray()
	for item in weapons + armor:
		if item.id in NO_ICON:
			continue
		if not ItemIcons.has_icon(item):
			missing.append(item.id)
	_check(missing.is_empty(), "items without an icon (add them to tools/gen_item_icons.py): %s" % ", ".join(missing))


func _test_slot_silhouettes() -> void:
	for k in 8:
		_check(ItemIcons.slot_texture(k) != null, "slot %d has a silhouette" % k)


## Armor pieces sharing a look (the generic tiers) share the icon.
func _test_icon_follows_the_art_folder() -> void:
	var light: ArmorData = load("res://data/armor/tiers/plate/light_chest.tres")
	var mantle: ArmorData = load("res://data/armor/warlord/fur_mantle.tres")
	_check(light.art_folder() == mantle.art_folder(), "the Light Plate chest wears the Fur Mantle's look")
	_check(ItemIcons.texture(light) == ItemIcons.texture(mantle), "so it has its icon")
