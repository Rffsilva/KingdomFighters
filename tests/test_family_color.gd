extends SceneTree
## Headless test for the family color (FamilyColor, docs/design/art-style.md, Family color): saved with the chest and
## kept by the server's vault, a stable default from the palette, none draws nothing, it travels with a character's
## code as view data (old codes still load, the sim's state is untouched) and the sash art exists for every facing.
##   godot --headless --path . --script res://tests/test_family_color.gd

var _failures: Array[String] = []


func _initialize() -> void:
	var path := "user://test_family_color_account.json"
	var rules := StatRules.new()
	# Saved and loaded.
	var chest := AccountChest.new()
	_check(chest.family_color == "", "a new chest has no family color")
	_check(not AccountStore.to_dict(chest).has("family_color"), "and writes none: an old save is unchanged")
	chest.family_color = "#3f78d0"
	AccountStore.save(chest, path)
	_check(AccountStore.load_saved(path).family_color == "#3f78d0", "the color is saved and loaded")
	chest.family_color = FamilyColor.NONE
	AccountStore.save(chest, path)
	_check(AccountStore.load_saved(path).family_color == "none", "a picked None is kept")
	_check(AccountVault.clean_chest({"family_color": "#c23a3f"}).family_color == "#c23a3f", "the server's vault keeps it")
	_check(AccountVault.clean_chest({"family_color": "red; drop"}).get("family_color", "") == "", "and drops a bad value")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Default: stable, from the palette, only set once.
	_check(FamilyColor.palette().size() == 8, "the palette has 8 heraldic colors")
	var a := FamilyColor.default_for("Aldric")
	_check(a == FamilyColor.default_for("Aldric"), "the default is stable for the same seed")
	_check(a in FamilyColor.palette().map(FamilyColor.to_hex), "and is one of the palette")
	var fresh := AccountChest.new()
	_check(FamilyColor.ensure_default(fresh, "Aldric") and fresh.family_color == a, "a new account gets its default")
	fresh.family_color = FamilyColor.NONE
	_check(not FamilyColor.ensure_default(fresh, "Aldric") and fresh.family_color == "none", "a picked None keeps no default")
	# None draws nothing.
	_check(FamilyColor.parse("").a == 0.0 and FamilyColor.parse("none").a == 0.0, "no color and None draw no sash")
	_check(FamilyColor.parse("#3f78d0").a == 1.0, "a color draws one")
	_check(FamilyColor.clean("#GGGGGG") == "", "a bad hex is cleaned")
	# The code round trip, with and without.
	var c := CharacterSheet.new()
	c.name = "Maren"
	c.family_color = "#8a55c8"
	var back := CharacterSheet.from_code(c.to_code(), rules)
	_check(back != null and back.family_color == "#8a55c8", "the code carries the family color")
	_check(back.appearance.family.is_equal_approx(Color("8a55c8")), "and the received look wears it")
	_check(back.fighter_stats().appearance.family.a == 1.0, "the fighter's look has it")
	var plain := CharacterSheet.new()
	plain.name = "Olin"
	_check(not JSON.parse_string(plain.to_code()).has("family"), "a character without one sends none")
	var old := CharacterSheet.from_code(plain.to_code(), rules)
	_check(old != null and old.family_color == "" and old.appearance.family.a == 0.0, "an old code loads with no sash")
	_check(not c.to_dict().has("family"), "the character's own save never holds it (it is the account's)")
	# The roster stamps every character from the chest in use only.
	var roster := CharacterRoster.new("user://test_family_roster.json")
	roster.slots[0] = c
	roster.stamp_family()
	_check(c.family_color == "#8a55c8", "a roster on its own path leaves the color alone")
	# The sash art exists for every facing.
	for d in ["S", "SE", "E", "NE", "N"]:
		_check(ResourceLoader.exists("res://art/human/sash/sash_%s.png" % d), "sash art for facing " + d)
	print("%s: %d failures" % ["FAIL" if not _failures.is_empty() else "passed", _failures.size()])
	for f in _failures:
		print("FAIL " + f)
	quit(1 if not _failures.is_empty() else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
