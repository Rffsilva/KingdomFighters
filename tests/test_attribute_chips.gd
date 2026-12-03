extends SceneTree
## Gear attributes are stat icons with a value, never names (Ricardo, 2026-11-14):
## every attribute has a picture and a value text, and the Workshop, the Kingdom Bank
## and the Armory show a piece's attributes as AttributeChips. Run with:
##   godot --headless --path . --script res://tests/test_attribute_chips.gd

const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const TEST_ROSTER := "user://test_attribute_chips_roster.json"
const TEST_ACCOUNT := "user://test_attribute_chips_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_test_every_attribute()
	await _test_menus()
	if _failures.is_empty():
		print("test_attribute_chips: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_every_attribute() -> void:
	var t: AttributeTable = GearAttributes.TABLE
	for a in t.attributes:
		if a.retired_into != &"":
			continue
		_check(not GlossaryView.attribute_icon(a).is_empty(), "%s has an icon" % a.id)
		for k in AttributeTable.SIZES:
			var v := AttributeChips.value_text(a, a.values[k])
			_check(v.length() > 0 and v.length() <= 8, "%s size %d has a short value (%s)" % [a.id, k, v])
			_check(not v.contains(a.display_name), "%s's value does not carry its name" % a.id)
	var lifesteal := t.attribute_of(t.code(0, 1))
	_check(AttributeChips.value_text(lifesteal, 5) == "+5%", "a percent reads +5%")
	var cooldown := t.attributes[AttributeData.Effect.DECREASE_SPECIAL_COOLDOWN]
	_check(AttributeChips.value_text(cooldown, 10) == "-10%", "a Decrease reads -10%")


func _test_menus() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var entry := POOL.entry_of(&"barbarian")
	var piece := LootItem.new(entry.weapons[0], 2, &"barbarian")
	piece.attributes = [GearAttributes.TABLE.code(0, 1), GearAttributes.TABLE.code(AttributeData.Effect.ADD_HEALTH, 2)]
	var menu: KingdomBank = KingdomBank.new()
	menu.account_path = TEST_ACCOUNT
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	menu.account.kingdom.append(piece)
	menu.show_tab(0)
	var tiles := menu.list_tiles()
	_check(tiles.size() == 1, "the piece is a tile")
	if tiles.size() == 1:
		tiles[0].focus_entered.emit()
		_check(menu._card.find_children("AttributeChip*", "PanelContainer", true, false).size() == 2, "focusing a piece shows one chip per attribute")
		_check(not menu._focus.text.contains("Lifesteal") and not menu._focus.text.contains("Vitality"), "the focus text names no attribute")
		tiles[0].pressed.emit()
	var row := AttributeChips.row()
	AttributeChips.fill_piece(row, piece)
	_check(row.get_child_count() == 2 and row.get_child(0).find_child("Icon", true, false).texture != null, "a piece's chips each carry a picture")
	var totals := AttributeChips.row()
	AttributeChips.fill_totals(totals, [piece.item])
	_check(totals.get_child_count() == 0, "a plain data piece adds no totals")
	menu.queue_free()
	var gear := GearChest.new()
	gear.account_path = TEST_ACCOUNT
	root.add_child(gear)
	await process_frame
	gear.open(roster, 0)
	_check(not GearChest.attribute_suffix(piece.item).contains("Lifesteal"), "the Armory's piece line names no attribute")
	gear.queue_free()
