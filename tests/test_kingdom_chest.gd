extends SceneTree
## Headless tests for the kingdom chest, the big shared dump box in the
## courtyard (docs/design/loot-drops.md, Storage): its size, moving pieces
## between it, the account chest and a character, saving (and saves from
## before it), and the menu. Run with:
##   godot --headless --path . --script res://tests/test_kingdom_chest.gd

const CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const KingdomChest := preload("res://scripts/game/kingdom_chest.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_ROSTER := "user://test_kingdom_chest_roster.json"
const TEST_ACCOUNT := "user://test_kingdom_chest_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_size()
	_test_moves_between_chests()
	_test_saving()
	_test_old_save()
	_test_loot_to_armory()
	await _test_menu()
	if _failures.is_empty():
		print("test_kingdom_chest: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _piece(k := 0) -> LootItem:
	var entry := POOL.entry_of(&"barbarian")
	return LootItem.new(entry.weapons[k % entry.weapons.size()], k % 3, &"barbarian")


func _test_size() -> void:
	_check(CONFIG.kingdom_capacity == 200 and CONFIG.kingdom_capacity > CONFIG.armory_capacity,
		"the kingdom chest is a big one: 200 pieces")
	var chest := AccountChest.new()
	_check(chest.kingdom_free_slots(CONFIG) == 200, "it starts empty")


func _test_moves_between_chests() -> void:
	var chest := AccountChest.new()
	var a := _piece(0)
	var b := _piece(1)
	chest.pieces.append(a)
	_check(chest.move_to_kingdom(a, CONFIG) and a in chest.kingdom and chest.pieces.is_empty(), "a piece goes to the kingdom chest")
	_check(not chest.move_to_kingdom(a, CONFIG), "a piece that isn't in the account chest doesn't move")
	_check(chest.move_to_account(a, CONFIG) and a in chest.pieces and chest.kingdom.is_empty(), "and back")
	# A full kingdom chest keeps the piece where it was; nothing is sold.
	for k in CONFIG.kingdom_capacity:
		chest.kingdom.append(_piece(k))
	chest.pieces.append(b)
	var gold := chest.gold
	_check(not chest.move_to_kingdom(b, CONFIG) and b in chest.pieces and chest.gold == gold, "a full kingdom chest refuses and sells nothing")
	_check(chest.kingdom_free_slots(CONFIG) == 0, "it is full at its size")
	# A full account chest refuses a piece coming back.
	var back: LootItem = chest.kingdom[0]
	chest.pieces.clear()
	for k in CONFIG.armory_capacity:
		chest.pieces.append(_piece(k))
	_check(not chest.move_to_account(back, CONFIG) and back in chest.kingdom, "a full account chest refuses and the piece stays")
	# The dungeon's loot still goes to the account chest, whatever the kingdom chest holds.
	var loot := ChestRoller.roll(CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	chest.pieces.clear()
	chest.receive(loot, CONFIG)
	_check(chest.pieces.size() == loot.gear.size() and chest.kingdom.size() == CONFIG.kingdom_capacity,
		"loot lands in the account chest and leaves the kingdom chest alone")


## The end chest's gear goes straight to the Armory and is sold when it is full;
## a save from before the Armory has its characters' spare pieces tucked in.
func _test_loot_to_armory() -> void:
	var c := CharacterSheet.new()
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	var chest := AccountChest.new()
	var loot := ChestRoller.roll(CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	var owned := c.owned.size()
	var result := chest.receive(loot, CONFIG)
	_check(c.owned.size() == owned and chest.pieces.size() == loot.gear.size(), "the gear goes to the Armory, not to the character")
	_check(result["stored"].size() == loot.gear.size() and result["sold"].is_empty(), "all of it is stored")
	while chest.pieces.size() < CONFIG.armory_capacity:
		chest.pieces.append(_piece())
	result = chest.receive(loot, CONFIG)
	_check(result["sold"].size() == loot.gear.size() and result["gold"] > loot.gold, "when the Armory is full the pieces are sold")
	_check(chest.is_nearly_full(CONFIG) and not AccountChest.new().is_nearly_full(CONFIG), "the warning counts the Armory")
	# An old save: the spare pieces on a character go to the Armory, the worn ones stay.
	var old := CharacterSheet.new()
	old.start_as(preload("res://data/archetypes/barbarian.tres"))
	var worn := old.owned.size()
	var spare := _piece(3).to_instance()
	old.owned.append(spare)
	var armory := AccountChest.new()
	_check(armory.tuck_spares(old) == 1 and old.owned.size() == worn and armory.pieces.size() == 1,
		"a spare piece moves to the Armory")
	_check(armory.pieces[0].item == GearInstance.base_of(spare), "and is the same piece")
	_check(armory.tuck_spares(old) == 0, "worn pieces stay with the character")
	# Even past the capacity nothing is lost.
	var full := AccountChest.new()
	for k in CONFIG.armory_capacity:
		full.pieces.append(_piece(k))
	old.owned.append(_piece(5).to_instance())
	_check(full.tuck_spares(old) == 1 and full.pieces.size() == CONFIG.armory_capacity + 1 and full.free_slots(CONFIG) == 0,
		"a migration keeps every piece, even past the capacity")


func _test_saving() -> void:
	var chest := AccountChest.new()
	var p := _piece(2)
	p.gems.append(0)
	p.gear_level = 3
	chest.kingdom.append(p)
	chest.pieces.append(_piece(4))
	AccountStore.save(chest, TEST_ACCOUNT)
	var again := AccountStore.load_saved(TEST_ACCOUNT)
	_check(again.kingdom.size() == 1 and again.pieces.size() == 1, "both chests are saved")
	_check(again.kingdom[0].item == p.item and again.kingdom[0].rarity == p.rarity and again.kingdom[0].gear_level == 3
		and again.kingdom[0].archetype == &"barbarian", "a kingdom piece keeps its rarity, level and owner")


func _test_old_save() -> void:
	var file := FileAccess.open(TEST_ACCOUNT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"pieces": [], "jewels": [1, 2, 3], "gems": [], "gold": 50}))
	file.close()
	var chest := AccountStore.load_saved(TEST_ACCOUNT)
	_check(chest.kingdom.is_empty() and chest.gold == 50 and chest.jewels == [1, 2, 3], "a save from before the kingdom chest loads, empty")


func _test_menu() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var menu: KingdomChest = KingdomChest.new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	_check(menu.visible and menu._title.text.begins_with("Kingdom chest"), "the kingdom chest opens, 200 pieces")
	var a := _piece(0)
	menu.account.pieces.append(a)
	menu.show_tab(0)
	_check(menu.list_tiles().is_empty(), "nothing in the kingdom chest yet")
	_check(menu.from_account(a) and a in menu.account.kingdom, "an Armory piece goes in")
	_check(menu.list_tiles().size() == 1, "and shows on the left")
	_check(AccountStore.load_saved(TEST_ACCOUNT).kingdom.size() == 1, "at once saved")
	_check(menu.to_account(a) and a in menu.account.pieces and menu.account.kingdom.is_empty(), "and comes back")
	# The Armory's Kingdom chest button asks for this menu.
	var gear := GearChest.new()
	gear.account_path = TEST_ACCOUNT
	root.add_child(gear)
	await process_frame
	gear.open(roster, 0)
	var asked := [false]
	gear.kingdom_requested.connect(func(): asked[0] = true)
	var button: Button
	for b in MenuNav.focusables(gear):
		if b is Button and b.text == "Kingdom chest":
			button = b
	_check(button != null, "the Armory has a Kingdom chest button, reachable by the menu grid")
	if button:
		button.pressed.emit()
	_check(asked[0], "pressing it asks to open the kingdom chest")
	gear.queue_free()
	# Full chest.
	for k in CONFIG.kingdom_capacity:
		menu.account.kingdom.append(_piece(k))
	var extra := _piece(7)
	menu.account.pieces.append(extra)
	_check(menu.account.kingdom_free_slots(CONFIG) == 0, "the chest is full")
	_check(not menu.from_account(extra) and extra in menu.account.pieces, "a full chest refuses a piece")
	menu.close()
	_check(not menu.visible, "it closes")
	menu.queue_free()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
