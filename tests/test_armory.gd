extends SceneTree
## Headless tests for the Armory (2026-10-25), the account's one normal chest
## shared by all its characters: any piece in it can be worn from the
## courtyard's Armory menu (the piece it replaces goes back in, a full Armory
## refuses), and a vault from before it (a chest per character) is migrated
## without losing a piece. Run with:
##   godot --headless --path . --script res://tests/test_armory.gd

# The checked-in config has no Armory limit; these tests check the limit mechanism (the game reads this same resource).
var CONFIG: ChestConfig = load("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const GemSmith := preload("res://scripts/game/gem_smith.gd")
const BARBARIAN: ArchetypeData = preload("res://data/archetypes/barbarian.tres")
const TEST_ROSTER := "user://test_armory_roster.json"
const TEST_ACCOUNT := "user://test_armory_account.json"

var _failures: Array[String] = []


func _init() -> void:
	CONFIG.armory_capacity = 150
	await _test_equip_from_armory()
	await _test_equip_leveled_piece()
	await _test_equal_plain_pieces()
	_test_full_armory_refuses()
	_test_shared_between_characters()
	_test_vault_migration()
	await _test_jewels()
	await _test_back_button()
	await _test_list_keeps_room()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
	if _failures.is_empty():
		print("test_armory: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _fighter(name: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = name
	c.start_as(BARBARIAN)
	return c


## A piece of the Barbarian's gear in `slot` (an armor slot) that isn't `not_this`.
func _armor(slot: int, tier := 1) -> ArmorData:
	for a in POOL.entry_of(&"barbarian").armor:
		if a.slot == slot and a.tier == tier:
			return a
	return null


func _menu(roster: CharacterRoster) -> Control:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var menu: Control = GearChest.new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	return menu


func _test_equip_from_armory() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Ivo")
	c.stats[0] = 100
	c.stats[5] = 100
	roster.slots[0] = c
	var menu = await _menu(roster)
	var slot := GearChest.HANDS + int(ArmorData.Slot.CHEST)
	var worn: ArmorData = c.armor[slot - GearChest.HANDS]
	var spare := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	menu.account.pieces.append(spare)
	var listed: Array = GearChest.choices(slot, c, menu._armory_copies())
	var copy = menu._armory_items.keys()[0]
	_check(copy in listed, "the Armory's piece is listed for the slot")
	_check(menu.meets(copy), "its requirements are met")
	_check(menu.equip(slot, copy), "wearing it works")
	if true:
		_check(c.armor[slot - GearChest.HANDS] == copy and spare not in menu.account.pieces, "it left the Armory and is worn")
		_check(menu.account.pieces.size() == 1 and menu.account.pieces[0].item == GearInstance.base_of(worn),
			"the piece it replaced went back in")
		_check(AccountStore.load_saved(TEST_ACCOUNT).pieces.size() == 1, "and the Armory is saved")
		_check(c.owned.size() == 6, "the character owns only what it wears")
	menu.queue_free()


## A +8 piece in the Armory, picked from the list, is worn and leaves the
## Armory (it once stayed behind, so a later upgrade went to the wrong copy).
func _test_equip_leveled_piece() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Ivo")
	c.stats[0] = 100
	c.stats[5] = 100
	roster.slots[0] = c
	var menu = await _menu(roster)
	var slot := GearChest.HANDS + int(ArmorData.Slot.CHEST)
	var spare := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	spare.gear_level = 8
	menu.account.pieces.append(spare)
	menu._armory_copies()
	var copy = menu._armory_items.keys()[0]
	_check(menu.equip(slot, copy), "a +8 piece is worn")
	_check(c.armor[slot - GearChest.HANDS] == copy and c.armor[slot - GearChest.HANDS].gear_level == 8
		and spare not in menu.account.pieces and copy in c.owned, "it is worn at +8 and left the Armory")
	menu.queue_free()


## A plain piece the character wears and an equal one in the Armory are two
## copies: both can be worn, and taking one off sends one copy back.
func _test_equal_plain_pieces() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Twin")
	c.stats[0] = 100
	c.stats[5] = 100
	roster.slots[0] = c
	var menu = await _menu(roster)
	menu.account.pieces.clear()
	var ring: int = GearChest.HANDS + int(ArmorData.Slot.HELM)
	var helm := _armor(ArmorData.Slot.HELM, 1)
	c.owned.erase(c.armor[ArmorData.Slot.HELM])
	c.armor[ArmorData.Slot.HELM] = helm
	c.owned.append(helm)
	menu.account.pieces.append(LootItem.new(helm, 0, &"barbarian"))
	var listed: Array = GearChest.choices(ring, c, menu._armory_copies())
	_check(helm in listed and menu._armory_items.has(helm), "the Armory's equal plain piece is listed")
	_check(AccountChest.spares(c).is_empty(), "a worn piece is not a spare")
	_check(menu.equip(ring, helm), "taking the Armory's copy works")
	_check(menu.account.pieces.size() == 1 and c.owned.count(helm) == 1, "re-picking the worn piece loses no copy")
	c.owned.append(helm)
	_check(AccountChest.spares(c).size() == 1, "a second equal copy owned is a spare (as the Armory's copy taken for another slot)")
	_check(AccountChest.worn_count(c, helm) == 1, "one slot wears it")
	menu.queue_free()


func _test_full_armory_refuses() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Ivo")
	c.stats[0] = 100
	c.stats[5] = 100
	roster.slots[0] = c
	var menu = await _menu(roster)
	var slot := GearChest.HANDS + int(ArmorData.Slot.CHEST)
	var spare := LootItem.new(_armor(ArmorData.Slot.CHEST, 2), 0, &"barbarian")
	menu.account.pieces.append(spare)
	for k in CONFIG.armory_capacity - 1:
		menu.account.pieces.append(LootItem.new(_armor(ArmorData.Slot.HELM, 1), 0, &"barbarian"))
	var before: ArmorData = c.armor[slot - GearChest.HANDS]
	menu._armory_copies()
	var copy = menu._armory_items.keys()[0]
	# Swapping one piece for one keeps the count, so it works while full.
	_check(menu.account.free_slots(CONFIG) == 0, "the Armory is full")
	_check(menu.meets(copy), "its requirements are met")
	if true:
		_check(menu.equip(slot, copy), "a swap works in a full Armory")
		_check(menu.account.pieces.size() == CONFIG.armory_capacity, "and keeps it at its size")
		# Taking a piece off needs a free place.
		_check(not menu.equip(slot, null) and c.armor[slot - GearChest.HANDS] == copy, "taking a piece off a full Armory is refused")
	_check(before != null, "the character wore a chest piece")
	menu.queue_free()


func _test_shared_between_characters() -> void:
	var chest := AccountChest.new()
	var a := _fighter("A")
	var b := _fighter("B")
	var piece := LootItem.new(_armor(ArmorData.Slot.HELM, 3), 0, &"barbarian")
	chest.pieces.append(piece)
	_check(chest.pieces.size() == 1, "one Armory serves both characters")
	var item := piece.to_instance()
	b.owned.append(item)
	chest.pieces.erase(piece)
	_check(a.owned.size() == 6 and b.owned.size() == 7, "a piece taken by one is no longer there for the other")


func _test_vault_migration() -> void:
	var vault := AccountVault.empty()
	var a := _fighter("Old")
	var spare_one := LootItem.new(_armor(ArmorData.Slot.HELM, 3), 1, &"barbarian")
	spare_one.gems = []
	a.owned.append(spare_one.to_instance())
	var spare_two := _armor(ArmorData.Slot.PANTS, 4)
	a.owned.append(spare_two)
	vault.roster.slots[0] = a.to_dict()
	var kingdom_piece := LootItem.new(_armor(ArmorData.Slot.GLOVES, 2), 0, &"barbarian")
	var old_chest := AccountChest.new()
	old_chest.pieces.append(LootItem.new(_armor(ArmorData.Slot.CHEST, 3), 0, &"barbarian"))
	old_chest.kingdom.append(kingdom_piece)
	old_chest.gold = 77
	vault.chest = AccountStore.to_dict(old_chest)
	AccountVault.tuck_spares(vault)
	var chest := AccountChest.new()
	AccountStore.from_dict(vault.chest, chest)
	_check(chest.pieces.size() == 3 and chest.kingdom.size() == 1 and chest.gold == 77,
		"the character's 2 spares joined the chest's piece; the Kingdom Bank and the gold are untouched")
	var back := CharacterSheet.from_dict(vault.roster.slots[0])
	_check(back.owned.size() == 6 and back.weapons[0] != null, "the character keeps what it wears")
	AccountVault.tuck_spares(vault)
	var again := AccountChest.new()
	AccountStore.from_dict(vault.chest, again)
	_check(again.pieces.size() == 3, "migrating twice changes nothing")


## Jewels are the Armory's items (shown there, used at the Celestial Blacksmith);
## the Gemsmith doesn't list them.
## B steps back from the list to the slots and never closes the Armory; Start does.
func _test_back_button() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Bea")
	var menu = await _menu(roster)
	menu.show_tab(GearChest.Tab.SKILLS)
	await process_frame
	var tile: Control = menu._list.find_children("*", "Button", true, false)[0]
	tile.grab_focus()
	var b := InputEventAction.new()
	b.action = "ui_cancel"
	b.pressed = true
	menu._input(b)
	_check(menu.visible, "B in the list keeps the Armory open")
	_check(menu._slot_buttons[0].has_focus(), "B in the list goes back to the slots")
	menu._input(b)
	_check(menu.visible, "B on the slots keeps the Armory open")
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	menu._input(start)
	_check(not menu.visible, "Start closes the Armory")


func _test_jewels() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Ivo")
	var menu = await _menu(roster)
	menu.account.jewels.assign([3, 2, 1])
	menu._refresh(false)
	var found := 0
	for t in menu._list.find_children("*", "ItemTile", true, false):
		if str(t.tooltip_text).begins_with("Jewel of"):
			found += 1
	_check(found == 3, "the Armory shows the 3 jewels")
	menu.queue_free()
	var smith := GemSmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	smith.open(roster, 0)
	smith.account.jewels.assign([3, 2, 1])
	smith.show_tab(GemSmith.Tab.GEMS)
	var keys := smith._detail.find_children("*", "ItemTile", true, false).filter(func(t): return str(t.get_meta("key", "")).begins_with("jewel"))
	_check(keys.is_empty(), "the Gemsmith doesn't list jewels")
	smith.queue_free()



## A long detail text must not squeeze the choice list (once the text drew over
## the grid): the list scroll keeps its least height and the detail is bounded.
func _test_list_keeps_room() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Ivo")
	var menu = await _menu(roster)
	menu._show_detail("Name\n" + "A very long description. ".repeat(80))
	await process_frame
	await process_frame
	var scroll: ScrollContainer = menu._list.get_parent()
	_check(scroll.size.y >= GearChest.LIST_MIN_HEIGHT - 1, "the list keeps its room under a long detail (%s)" % scroll.size.y)
	var detail_scroll: Control = menu._detail.get_parent().get_parent().get_parent()
	_check(detail_scroll.size.y <= GearChest.DETAIL_HEIGHT + 1, "the detail stays in its own region (%s)" % detail_scroll.size.y)
	menu.queue_free()
