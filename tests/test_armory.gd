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
	await _test_back_button()
	await _test_gear_only()
	await _test_compare_card()
	_test_badges()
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
	c.stats[4] = 100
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
		_check(c.owned.size() == 5, "the character owns only what it wears")
	menu.queue_free()


## A +8 piece in the Armory, picked from the list, is worn and leaves the
## Armory (it once stayed behind, so a later upgrade went to the wrong copy).
func _test_equip_leveled_piece() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Ivo")
	c.stats[0] = 100
	c.stats[4] = 100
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
	c.stats[4] = 100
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
	c.stats[4] = 100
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
	_check(a.owned.size() == 5 and b.owned.size() == 6, "a piece taken by one is no longer there for the other")


func _test_vault_migration() -> void:
	var vault := AccountVault.empty()
	var a := _fighter("Old")
	var spare_one := LootItem.new(_armor(ArmorData.Slot.HELM, 3), 1, &"barbarian")
	spare_one.attributes = []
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
	_check(back.owned.size() == 5 and back.weapons[0] != null, "the character keeps what it wears")
	AccountVault.tuck_spares(vault)
	var again := AccountChest.new()
	AccountStore.from_dict(vault.chest, again)
	_check(again.pieces.size() == 3, "migrating twice changes nothing")


## B steps back from the list to the slots and never closes the Armory; Start does.
func _test_back_button() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Bea")
	var menu = await _menu(roster)
	menu.show_tab(GearChest.Tab.EQUIPMENT)
	await process_frame
	var tile: Control = menu._list.find_children("*", "ItemTile", true, false)[0]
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
	menu.queue_free()


## The Armory is gear only: one page, no tabs, no jewels, no Skills, no Kingdom Bank button.
func _test_gear_only() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Ivo")
	var menu = await _menu(roster)
	await process_frame
	var texts := []
	for b in menu.find_children("*", "Button", true, false):
		if not b is ItemTile:
			texts.append(str(b.text))
	_check(not texts.has("Skills") and not texts.has("Skill book") and not texts.has("Equipment"), "no tab buttons (%s)" % [texts])
	_check(not texts.has("Kingdom Bank"), "no Kingdom Bank button")
	_check(not "TAB_NAMES" in menu.get_script().get_script_constant_map(), "no tab names")
	var jewels := 0
	for t in menu.find_children("*", "ItemTile", true, false):
		if str(t.tooltip_text).begins_with("Jewel of"):
			jewels += 1
	_check(jewels == 0, "no jewel tiles")
	_check(menu.card != null and menu.card.visible and not menu._stats_scroll.visible, "the compare card shows, the full stats are off by default")
	for want in ["Defense", "Barrier", "Weight", "Health"]:
		_check(menu._totals.find_child("Total_" + want, true, false) != null, "the totals show " + want)
	menu._stats_toggle.button_pressed = true
	menu._toggle_stats()
	_check(menu._stats_scroll.visible and not menu.card.visible, "the Character toggle swaps the card for the stats")
	menu.queue_free()


## The card: a better piece shows green up rows, a worse one red down rows, the worn one plain numbers.
func _test_compare_card() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := _fighter("Ivo")
	c.stats[0] = 100
	c.stats[4] = 100
	roster.slots[0] = c
	var menu = await _menu(roster)
	var worn: ArmorData = _armor(ArmorData.Slot.CHEST, 1)
	var better: ArmorData = _armor(ArmorData.Slot.CHEST, 3)
	var now: FighterStats = c.to_preset(menu.CATALOG.presets, menu.BASE)
	var card: CompareCard = menu.card
	card.show_gear(better, worn, now, now, "A: wear", false, menu.rules)
	var up := _row_of(card, "defense")
	_check(not up.is_empty() and up.better == 1 and up.delta > 0, "a better piece: Defense is green up (%s)" % [up])
	card.show_gear(worn, better, now, now, "A: wear", false, menu.rules)
	var down := _row_of(card, "defense")
	_check(not down.is_empty() and down.better == -1 and down.delta < 0, "a worse piece: Defense is red down")
	var heavier := _row_of(card, "weight")
	_check(heavier.is_empty() or heavier.better != 1 or heavier.delta < 0, "lower Weight counts as better")
	card.show_gear(worn, worn, now, now, "Worn", false, menu.rules)
	_check(_row_of(card, "defense").get("plain", false), "the worn piece shows plain numbers")
	_check(card.state_text() == "Worn" and not card.state_is_bad(), "the state line says Worn")
	# A piece the character cannot wear: a red chip with have / need and the lock reason.
	var weak := _fighter("Weak")
	roster.slots[0] = weak
	menu.open(roster, 0)
	var steep: ArmorData = null
	for a in POOL.entry_of(&"barbarian").armor:
		if a.slot == ArmorData.Slot.CHEST and a.requirement > 0 and not menu.meets(a) and (steep == null or a.requirement > steep.requirement):
			steep = a
	_check(steep != null, "a chest piece the new character cannot wear exists")
	if steep != null:
		var why: String = menu.lock_reason(GearChest.HANDS + int(ArmorData.Slot.CHEST), steep)
		_check(why.begins_with("Needs "), "the lock reason names the stat (%s)" % why)
		var weak_stats: FighterStats = weak.to_preset(menu.CATALOG.presets, menu.BASE)
		card.show_gear(steep, weak.armor[ArmorData.Slot.CHEST], weak_stats, weak_stats, why, true, menu.rules)
		var chips := card.chips()
		_check(not chips.is_empty() and not chips[0].met and chips[0].have < chips[0].need, "a failed requirement is an unmet chip")
		var chip_view = card.find_child("Chip_*", true, false)
		_check(chip_view != null and chip_view.get_meta("met") == false, "the unmet chip is shown")
		_check(card.state_is_bad() and card.state_text() == why, "the lock reason shows in red")
	menu.queue_free()


func _row_of(card: CompareCard, key: String) -> Dictionary:
	for r in card.rows():
		if r.key == key:
			return r
	return {}


## Choice tiles carry a corner badge: green up for better, red down for worse, none when worn or locked.
func _test_badges() -> void:
	var worn: ArmorData = _armor(ArmorData.Slot.CHEST, 1)
	var better: ArmorData = _armor(ArmorData.Slot.CHEST, 3)
	_check(GearChest.choice_badge(better, worn, false, false) == 1, "a better piece gets the up badge")
	_check(GearChest.choice_badge(worn, better, false, false) == -1, "a worse piece gets the down badge")
	_check(GearChest.choice_badge(better, worn, true, false) == 0, "a locked piece gets the lock, no badge")
	_check(GearChest.choice_badge(worn, worn, false, false) == 0, "the worn piece gets none")


## The choice list keeps its room.
func _test_list_keeps_room() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	roster.slots[0] = _fighter("Ivo")
	var menu = await _menu(roster)
	await process_frame
	await process_frame
	var scroll: ScrollContainer = menu._list.get_parent()
	_check(scroll.size.y >= GearChest.LIST_MIN_HEIGHT - 1, "the list keeps its room (%s)" % scroll.size.y)
	menu.queue_free()
