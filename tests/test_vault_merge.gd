extends SceneTree
## Headless test for bringing a device's characters and chest together with an
## account's (VaultMerge) and for the times the saves keep (`saved_at`). Run with:
##   godot --headless --path . --script res://tests/test_vault_merge.gd

const DIR := "user://test_vault_merge"

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _roster(names: Array, stamps := []) -> Dictionary:
	var slots := []
	for i in CharacterRoster.SLOTS:
		if i < names.size() and names[i] != "":
			var c := CharacterSheet.new()
			c.name = names[i]
			c.saved_at = stamps[i] if i < stamps.size() else 0
			slots.append(c.to_dict())
		else:
			slots.append(null)
	return {"slots": slots}


func _chest(gold: int, stamp := 0) -> Dictionary:
	var chest := AccountChest.new()
	chest.gold = gold
	chest.saved_at = stamp
	return AccountStore.to_dict(chest)


func _initialize() -> void:
	# The same, one side only, and a conflict, slot by slot.
	var plan := VaultMerge.plan(_roster(["Ann", "Bo", "", ], [10, 10]), _roster(["Ann", "", "Cy"], [20, 0, 5]), _chest(0), _chest(0))
	var kinds: Array = plan.slots.map(func(r): return r.kind)
	_check(kinds == ["same", "device_only", "account_only", "empty", "empty"], "same, device only and account only: %s" % [kinds])
	_check(plan.conflicts.is_empty() and plan.chest.kind == "empty", "no conflict, nothing in either chest")
	var merged := VaultMerge.apply(plan)
	_check(merged.roster.slots[1].name == "Bo" and merged.roster.slots[2].name == "Cy" and merged.roster.slots[0].name == "Ann", "the merge keeps every character")
	_check(merged.roster_from_device, "and notes that the device brought one")

	# A different character in a slot is a conflict; the newer is the default.
	plan = VaultMerge.plan(_roster(["Device"], [100]), _roster(["Account"], [50]), _chest(5, 100), _chest(9, 50))
	_check(plan.conflicts == ["slot 0", "chest"], "slot and chest conflict: %s" % [plan.conflicts])
	_check(plan.slots[0].newer == "device" and plan.chest.newer == "device", "the newer is the device's")
	merged = VaultMerge.apply(plan)
	_check(merged.roster.slots[0].name == "Device" and merged.chest.gold == 5, "the newer copy is the default")
	merged = VaultMerge.apply(plan, {0: "account", "chest": "account"})
	_check(merged.roster.slots[0].name == "Account" and merged.chest.gold == 9, "the player's pick wins")
	_check(not merged.roster_from_device and not merged.chest_from_device, "picking the account takes nothing from the device")
	plan = VaultMerge.plan(_roster(["Device"], [100]), _roster(["Account"], [300]), _chest(0), _chest(0))
	_check(plan.slots[0].newer == "account", "the account can be the newer")
	plan = VaultMerge.plan(_roster(["Device"]), _roster(["Account"]), _chest(0), _chest(0))
	_check(plan.slots[0].newer == "account", "with no times the account's copy is the default")

	# Combine: every distinct piece of both, once, and the larger gold and jewels.
	var sword := {"path": "res://data/weapons/hammer/war_hammer.tres", "rarity": 0, "archetype": "barbarian", "attributes": [], "level": 0}
	var axe := {"path": "res://data/weapons/thornroot_cudgel/crooked_branch.tres", "rarity": 1, "archetype": "druid", "attributes": [3], "level": 2}
	var dev_chest := _chest(10, 100)
	dev_chest.pieces = [sword, axe, sword.duplicate()]
	dev_chest.jewels = [4, 0, 1, 0, 0]
	var acc_chest := _chest(30, 50)
	acc_chest.pieces = [sword.duplicate()]
	acc_chest.jewels = [1, 2, 0, 0, 0]
	var both := VaultMerge.combine_chests(dev_chest, acc_chest)
	_check(both.chest.pieces.size() == 3 and both.left_out == 0, "the account's piece is kept once, the device's others join: %d" % both.chest.pieces.size())
	_check(both.chest.gold == 30 and both.chest.jewels == [4, 2, 1, 0, 0], "gold and jewels take the larger")
	var again_both := VaultMerge.combine_chests(both.chest, both.chest)
	_check(again_both.chest.pieces.size() == 3, "combining a chest with itself doubles nothing")
	var full := _chest(0)
	full.kingdom = []
	for i in VaultMerge.CHEST_CONFIG.kingdom_capacity:
		full.kingdom.append({"path": "res://data/weapons/hammer/war_hammer.tres", "rarity": 0, "archetype": "barbarian", "attributes": [], "level": i})
	var extra := _chest(0)
	extra.kingdom = [axe]
	var crowded := VaultMerge.combine_chests(extra, full)
	_check(crowded.chest.kingdom.size() == VaultMerge.CHEST_CONFIG.kingdom_capacity and crowded.left_out == 1, "what does not fit stays on the device")
	plan = VaultMerge.plan(_roster([]), _roster([]), dev_chest, acc_chest)
	merged = VaultMerge.apply(plan, {"chest": "combine"})
	_check(merged.chest.pieces.size() == 3 and merged.chest_from_device, "the Both pick builds the merged chest")

	# A chest only one side has comes along.
	plan = VaultMerge.plan(_roster([]), _roster([]), _chest(40), _chest(0))
	_check(plan.chest.kind == "device_only" and VaultMerge.apply(plan).chest.gold == 40, "a chest only the device has comes along")

	# Saving stamps a character when it changed, and only then.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := DIR + "/characters.json"
	var roster := CharacterRoster.new(path)
	roster.slots[0] = CharacterSheet.new()
	roster.slots[0].name = "Dana"
	roster.save()
	var first := CharacterRoster.new(path)
	first.load_saved()
	var stamp: int = first.slots[0].saved_at
	_check(stamp > 0, "a saved character has a time")
	first.slots[0].saved_at = 0
	first.save()
	var again := CharacterRoster.new(path)
	again.load_saved()
	_check(again.slots[0].saved_at == stamp, "saving it unchanged keeps its time")
	again.slots[0].level = 2
	again.save()
	var third := CharacterRoster.new(path)
	third.load_saved()
	_check(third.slots[0].saved_at >= stamp and third.slots[0].level == 2, "a change gets a time")
	# The chest as well.
	var chest_path := DIR + "/account.json"
	var chest := AccountChest.new()
	chest.gold = 3
	AccountStore.save(chest, chest_path)
	var loaded := AccountStore.load_saved(chest_path)
	_check(loaded.saved_at > 0 and loaded.gold == 3, "a saved chest has a time")
	# The server's cleaning keeps the times.
	var cleaned := AccountVault.clean_roster(_roster(["Eve"], [1234]))
	_check(cleaned.slots[0].saved_at == 1234, "the server keeps a character's time")
	_check(AccountVault.clean_chest(_chest(1, 99)).saved_at == 99, "and the chest's")
	_check(not CharacterSheet.new().to_code().contains("saved_at"), "a character sent as text has no time")

	for f in ["characters.json", "account.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + f))
	if _failures.is_empty():
		print("test_vault_merge: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
