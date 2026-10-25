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
	_test_loot_to_character()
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
	_check(CONFIG.kingdom_capacity == 200 and CONFIG.kingdom_capacity > CONFIG.account_capacity * 3,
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
	for k in CONFIG.account_capacity:
		chest.pieces.append(_piece(k))
	_check(not chest.move_to_account(back, CONFIG) and back in chest.kingdom, "a full account chest refuses and the piece stays")
	# The dungeon's loot still goes to the account chest, whatever the kingdom chest holds.
	var loot := ChestRoller.roll(CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	chest.pieces.clear()
	chest.receive(loot, CONFIG)
	_check(chest.pieces.size() == loot.gear.size() and chest.kingdom.size() == CONFIG.kingdom_capacity,
		"loot lands in the account chest and leaves the kingdom chest alone")


## The end chest's gear goes to the character's own chest first, spills to the
## account chest when that is full, and is sold when both are.
func _test_loot_to_character() -> void:
	var c := CharacterSheet.new()
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	var chest := AccountChest.new()
	var loot := ChestRoller.roll(CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	var owned := c.owned.size()
	var result := chest.receive(loot, CONFIG, c)
	_check(c.owned.size() == owned + loot.gear.size() and chest.pieces.is_empty() and result["spilled"].is_empty(),
		"the gear goes to the character's own chest, not the account chest")
	_check(result["stored"].size() == loot.gear.size() and result["sold"].is_empty(), "all of it is stored")
	while c.owned.size() < CONFIG.character_capacity:
		c.owned.append(_piece().to_instance())
	result = chest.receive(loot, CONFIG, c)
	_check(chest.pieces.size() == loot.gear.size() and result["spilled"].size() == loot.gear.size(),
		"a full character chest spills to the account chest")
	while chest.pieces.size() < CONFIG.account_capacity:
		chest.pieces.append(_piece())
	result = chest.receive(loot, CONFIG, c)
	_check(result["sold"].size() == loot.gear.size() and result["gold"] > loot.gold, "when both are full the pieces are sold")
	_check(chest.is_nearly_full(CONFIG, c) and not AccountChest.new().is_nearly_full(CONFIG, CharacterSheet.new()),
		"the warning counts both chests")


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
	_check(menu.tab_names().size() == 2, "two tabs: the account chest and the character")
	# Account chest tab.
	var a := _piece(0)
	menu.account.pieces.append(a)
	menu.show_tab(0)
	_check(menu.list_tiles().is_empty(), "nothing in the kingdom chest yet")
	_check(menu.from_account(a) and a in menu.account.kingdom, "an account piece goes in")
	_check(menu.list_tiles().size() == 1, "and shows on the left")
	_check(AccountStore.load_saved(TEST_ACCOUNT).kingdom.size() == 1, "at once saved")
	_check(menu.to_account(a) and a in menu.account.pieces and menu.account.kingdom.is_empty(), "and comes back")
	# Character tab: a worn piece is taken off on its way in.
	var gear := GearChest.new()
	root.add_child(gear)
	await process_frame
	gear.open(roster, 0)
	var asked := [false]
	gear.kingdom_requested.connect(func(): asked[0] = true)
	var button: Button
	for b in MenuNav.focusables(gear):
		if b is Button and b.text == "Kingdom chest":
			button = b
	_check(button != null, "the gear chest has a Kingdom chest button, reachable by the menu grid")
	if button:
		button.pressed.emit()
	_check(asked[0], "pressing it asks to open the kingdom chest")
	gear.queue_free()
	menu.show_tab(1)
	var worn = c.weapons[0]
	_check(worn != null and worn in c.owned, "the character wears a weapon")
	_check(menu.from_character(worn) and c.weapons[0] == null and worn not in c.owned and menu.account.kingdom.size() == 1,
		"the character's piece goes in and is taken off")
	var in_chest: LootItem = menu.account.kingdom[0]
	_check(menu.to_character(in_chest) and worn in c.owned and menu.account.kingdom.is_empty(), "and can be taken by a character")
	_check(not menu.to_character(in_chest), "a piece that left the chest can't be taken twice")
	# A character already holding the plain piece keeps the one in the chest.
	menu.from_character(worn)
	var dup := LootItem.new(GearInstance.base_of(worn), 0, &"barbarian")
	var spare: LootItem = menu.account.kingdom[0]
	c.owned.append(spare.to_instance())
	_check(not menu.to_character(spare) and spare in menu.account.kingdom, "a piece the character already owns stays in the chest")
	# Full chest.
	for k in 199:
		menu.account.kingdom.append(_piece(k))
	var extra = c.owned[0]
	_check(menu.account.kingdom_free_slots(CONFIG) == 0, "the chest is full")
	_check(not menu.from_character(extra) and extra in c.owned, "a full chest refuses a character's piece")
	menu.close()
	_check(not menu.visible, "it closes")
	menu.queue_free()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)
