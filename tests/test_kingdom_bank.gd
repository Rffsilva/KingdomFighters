extends SceneTree
## Headless tests for the Kingdom Bank, the big shared dump box in the
## courtyard (docs/design/loot-drops.md, Storage): its size, moving pieces
## between it, the account chest and a character, saving (and saves from
## before it), and the menu. Run with:
##   godot --headless --path . --script res://tests/test_kingdom_bank.gd

# The checked-in config has no Armory limit; these tests check the limit mechanism.
var CONFIG: ChestConfig = _limited()
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const TEST_ROSTER := "user://test_kingdom_bank_roster.json"
const TEST_ACCOUNT := "user://test_kingdom_bank_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_size()
	_test_moves_between_chests()
	_test_saving()
	_test_old_save()
	_test_loot_to_armory()
	await _test_menu()
	await _test_remote()
	if _failures.is_empty():
		print("test_kingdom_bank: all passed")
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
		"the Kingdom Bank is a big one: 200 pieces")
	var chest := AccountChest.new()
	_check(chest.kingdom_free_slots(CONFIG) == 200, "it starts empty")


func _test_moves_between_chests() -> void:
	var chest := AccountChest.new()
	var a := _piece(0)
	var b := _piece(1)
	chest.pieces.append(a)
	_check(chest.move_to_kingdom(a, CONFIG) and a in chest.kingdom and chest.pieces.is_empty(), "a piece goes to the Kingdom Bank")
	_check(not chest.move_to_kingdom(a, CONFIG), "a piece that isn't in the account chest doesn't move")
	_check(chest.move_to_account(a, CONFIG) and a in chest.pieces and chest.kingdom.is_empty(), "and back")
	# A full Kingdom Bank keeps the piece where it was; nothing is sold.
	for k in CONFIG.kingdom_capacity:
		chest.kingdom.append(_piece(k))
	chest.pieces.append(b)
	var gold := chest.gold
	_check(not chest.move_to_kingdom(b, CONFIG) and b in chest.pieces and chest.gold == gold, "a full Kingdom Bank refuses and sells nothing")
	_check(chest.kingdom_free_slots(CONFIG) == 0, "it is full at its size")
	# A full account chest refuses a piece coming back.
	var back: LootItem = chest.kingdom[0]
	chest.pieces.clear()
	for k in CONFIG.armory_capacity:
		chest.pieces.append(_piece(k))
	_check(not chest.move_to_account(back, CONFIG) and back in chest.kingdom, "a full account chest refuses and the piece stays")
	# The dungeon's loot still goes to the account chest, whatever the Kingdom Bank holds.
	var loot := ChestRoller.roll(CONFIG, POOL, 1, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
	chest.pieces.clear()
	chest.receive(loot, CONFIG)
	_check(chest.pieces.size() == loot.gear.size() and chest.kingdom.size() == CONFIG.kingdom_capacity,
		"loot lands in the account chest and leaves the Kingdom Bank alone")


## The end chest's gear goes straight to the Armory and is sold when it is full;
## a save from before the Armory has its characters' spare pieces tucked in.
func _test_loot_to_armory() -> void:
	var c := CharacterSheet.new()
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	var chest := AccountChest.new()
	var loot := ChestRoller.roll(CONFIG, POOL, 1, 1, ChestConfig.Difficulty.EASY, &"barbarian", 3, 0)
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
	p.attributes.append(0)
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
	file.store_string(JSON.stringify({"pieces": [], "jewels": [1, 2, 3], "attributes": [], "gold": 50}))
	file.close()
	var chest := AccountStore.load_saved(TEST_ACCOUNT)
	_check(chest.kingdom.is_empty() and chest.gold == 50 and chest.jewels == [1, 2, 3, 0, 0], "a save from before the Kingdom Bank loads, empty")


func _test_menu() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var menu: KingdomBank = KingdomBank.new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	_check(menu.visible and menu._title.text.begins_with("Kingdom Bank"), "the Kingdom Bank opens, 200 pieces")
	var a := _piece(0)
	menu.account.pieces.append(a)
	menu.show_tab(0)
	_check(menu.list_tiles().is_empty(), "nothing in the Kingdom Bank yet")
	_check(menu.from_account(a) and a in menu.account.kingdom, "an Armory piece goes in")
	_check(menu.list_tiles().size() == 1, "and shows on the left")
	_check(AccountStore.load_saved(TEST_ACCOUNT).kingdom.size() == 1, "at once saved")
	_check(menu.to_account(a) and a in menu.account.pieces and menu.account.kingdom.is_empty(), "and comes back")
	var reqs: Array = StatMarks.requirements_of(a.item)
	var tile_focus: Button = menu.list_tiles()[0] if not menu.list_tiles().is_empty() else null
	_check(menu._focus_reqs != null, "the menu has a chip row for what the focused piece needs")
	if tile_focus != null and not reqs.is_empty():
		tile_focus.focus_entered.emit()
		_check(menu._focus_reqs.get_child_count() > 0, "a piece's focus shows its requirements as chips")
	# The Armory's Kingdom Bank button asks for this menu.
	var gear := GearChest.new()
	gear.account_path = TEST_ACCOUNT
	root.add_child(gear)
	await process_frame
	gear.open(roster, 0)
	var asked := [false]
	gear.kingdom_requested.connect(func(): asked[0] = true)
	var button: Button
	for b in MenuNav.focusables(gear):
		if b is Button and b.text == "Kingdom Bank":
			button = b
	_check(button != null, "the Armory has a Kingdom Bank button, reachable by the menu grid")
	if button:
		button.pressed.emit()
	_check(asked[0], "pressing it asks to open the Kingdom Bank")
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


## A Kingdom on the game server: the bank is the server's (here a fake one),
## a move asks it first and the menu follows its answer.
func _test_remote() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var held: Array = []
	var asked: Array = []
	var menu: KingdomBank = KingdomBank.new()
	menu.account_path = TEST_ACCOUNT
	menu.remote_kingdom = "ABCDE"
	menu.bank_request = func(op: Dictionary, done: Callable):
		asked.append(op)
		var piece: Dictionary = op.get("piece", {})
		match op.op:
			"bank_put":
				held.append(piece)
			"bank_take":
				held.erase(piece)
		done.call({"ok": true, "pieces": held})
	root.add_child(menu)
	await process_frame
	var a := _piece(0)
	held.append(AccountStore._pieces_to_array([_piece(1)])[0])
	menu.account_path = TEST_ACCOUNT
	menu.open(roster, 0)
	_check(asked[0].op == "bank_get" and asked[0].kingdom == "ABCDE", "the menu asks the server for the Kingdom's bank")
	_check(menu.bank_pieces().size() == 1 and menu.bank_pieces() != menu.account.kingdom, "and shows the server's pieces, not the local ones")
	menu.account.pieces.append(a)
	_check(menu.from_account(a) and held.size() == 2 and a not in menu.account.pieces and menu.bank_pieces().size() == 2,
		"a piece put in is asked of the server and leaves the Armory")
	_check(menu.account.kingdom.is_empty(), "the local bank is not used")
	var taken: LootItem = menu.bank_pieces()[0]
	_check(menu.to_account(taken) and held.size() == 1 and taken in menu.account.pieces, "a piece taken comes to the Armory")
	_check(asked.back().op == "bank_take", "by asking the server")
	menu.shared.clear()
	_check(not menu.to_account(_piece(2)), "a piece that isn't in the server's bank isn't asked for")
	menu.bank_request = func(_op: Dictionary, done: Callable): done.call({"ok": false, "error": "bank_full"})
	var extra := _piece(3)
	menu.account.pieces.append(extra)
	_check(menu.from_account(extra) and extra in menu.account.pieces and menu.message == "The Kingdom Bank is full.",
		"the server's refusal keeps the piece where it was, and says why")
	menu.close()
	menu.queue_free()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)


static func _limited() -> ChestConfig:
	var c: ChestConfig = (load("res://data/loot/chest_config.tres") as ChestConfig).duplicate()
	c.armory_capacity = 150
	return c
