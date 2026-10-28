extends SceneTree
## Headless tests for Merge at the Celestial Blacksmith (docs/design/
## equipment-and-loot.md, Merge): the rules of GearMerge and the menu's tab.
## Run with:
##   godot --headless --path . --script res://tests/test_merge.gd

const MERGE: MergeTable = preload("res://data/loot/merge_table.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const Blacksmith := preload("res://scripts/game/celestial_blacksmith.gd")
const TEST_ROSTER := "user://test_merge_roster.json"
const TEST_ACCOUNT := "user://test_merge_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_rules()
	_test_worn()
	_test_menu.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		print("FAIL: ", what)


func _piece(item: WeaponData, rarity := 0, level := 0, gems: Array[int] = []) -> LootItem:
	var p := LootItem.new(item, rarity, &"barbarian")
	p.gear_level = level
	p.gems = gems
	return p


func _test_rules() -> void:
	var chest := AccountChest.new()
	var a := _piece(HAMMER, 0, 4)
	var b := _piece(HAMMER, 0, 0)
	var c := _piece(HAMMER, 0, 2)
	var d := _piece(HAMMER, 0, 1)
	var other := _piece(SHIELD, 0)
	var rare := _piece(HAMMER, 2)
	chest.pieces = [a, other, b, c, d, rare]
	var merge := GearMerge.new(MERGE, chest)
	var groups := merge.groups()
	_check(groups.size() == 2, "pieces group by base and rarity, Rare is left out")
	_check(groups[0] == [a, b, c, d], "a group keeps the Armory's order")
	_check(merge.can_merge(groups[1]) == GearMerge.Result.NOT_ENOUGH, "one shield can't merge")
	_check(merge.chosen(groups[0]) == [b, d, c], "the cheapest to lose are given up")
	var r := merge.merge(groups[0])
	_check(r.result == GearMerge.Result.OK and r.piece.rarity == 1 and r.piece.gear_level == 0 and r.piece.gems.is_empty(),
		"Merge makes a +0 piece one rarity up with empty slots")
	_check(chest.pieces == [a, other, rare, r.piece], "the three are gone, the new piece is in")
	_check(merge.merge([rare]).result == GearMerge.Result.MAXED, "Rare doesn't merge")
	# Gems come back.
	var e := _piece(HAMMER, 1, 0, [5] as Array[int])
	chest = AccountChest.new()
	chest.pieces = [e, _piece(HAMMER, 1, 3), _piece(HAMMER, 1, 3)]
	merge = GearMerge.new(MERGE, chest)
	var made := merge.merge(merge.groups()[0])
	_check(chest.gem_count(5) == 1 and made.piece.rarity == 2 and chest.pieces.size() == 1, "gems return to the pouch")


func _test_worn() -> void:
	var ch := CharacterSheet.new()
	ch.start_as(preload("res://data/archetypes/barbarian.tres"))
	var worn: WeaponData = GearInstance.make(HAMMER, 0, [] as Array[int], 2)
	ch.owned = [worn]
	ch.weapons = [worn, null]
	var chest := AccountChest.new()
	var a := _piece(HAMMER, 0, 5)
	var b := _piece(HAMMER, 0, 4)
	chest.pieces = [a, b]
	var merge := GearMerge.new(MERGE, chest, ch)
	var groups := merge.groups()
	_check(groups.size() == 1 and groups[0].size() == 3, "a worn piece joins the Armory's group")
	_check(merge.chosen(groups[0]).has(worn), "the worn +2 is the cheapest to lose")
	var r := merge.merge(groups[0])
	_check(r.result == GearMerge.Result.OK and ch.owned.is_empty() and ch.weapons[0] == null, "a worn piece given up is taken off")
	_check(chest.pieces.size() == 1 and chest.pieces[0].rarity == 1 and chest.pieces[0].archetype == ch.archetype, "the new piece is in the Armory")
	# On a tie the Armory's piece goes first.
	var worn2: WeaponData = GearInstance.make(HAMMER, 0)
	ch.owned = [worn2]
	ch.weapons = [worn2, null]
	chest.pieces = [_piece(HAMMER), _piece(HAMMER), _piece(HAMMER)]
	merge = GearMerge.new(MERGE, chest, ch)
	var used := merge.chosen(merge.groups()[0])
	_check(not used.has(worn2), "an equal worn piece is kept over the Armory's")


func _test_menu() -> void:
	var roster := CharacterRoster.new(TEST_ROSTER)
	var ch := CharacterSheet.new()
	ch.name = "Ivo"
	ch.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = ch
	var seed_chest := AccountChest.new()
	seed_chest.pieces = [_piece(HAMMER), _piece(HAMMER, 0, 3), _piece(HAMMER)]
	AccountStore.save(seed_chest, TEST_ACCOUNT)
	var smith: Blacksmith = Blacksmith.new()
	smith.account_path = TEST_ACCOUNT
	root.add_child(smith)
	smith.open(roster, 0)
	smith.show_tab(Blacksmith.MERGE_TAB)
	_check(smith.list_tiles().size() >= 1, "the Merge tab lists the Armory's group first, then the worn pieces")
	smith.list_tiles()[0].pressed.emit()
	_check(smith.merge_key != "", "picking a group selects it")
	smith._press_merge()
	_check(smith.pending == "merge" and smith.account.pieces.size() == 3, "giving up a +3 piece asks for a second press")
	smith._press_merge()
	_check(smith.pending == "" and smith.account.pieces.size() == 1, "the second press merges")
	await create_timer(0.1).timeout
	_check(smith.get_child_count() > 0 and smith.find_children("*", "ItemTile", true, false).size() > 0, "the Merge animation runs")
	smith.queue_free()
	var saved := AccountStore.load_saved(TEST_ACCOUNT)
	_check(saved.pieces.size() == 1 and saved.pieces[0].rarity == 1, "the merge is saved")
	if _failures.is_empty():
		print("OK test_merge")
		quit(0)
	else:
		quit(1)
