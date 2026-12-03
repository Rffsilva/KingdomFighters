extends SceneTree
## Screenshot of the Kingdom Bank with attributes as stat icons.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/attribute_chips_shot.gd -- out=/tmp/chips.png
const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
var _out := "/tmp/chips.png"
var _frames := 0
var _menu


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	var roster := CharacterRoster.new("user://shot_roster.json")
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	_menu = KingdomBank.new()
	_menu.account_path = "user://shot_account.json"
	root.add_child(_menu)
	await process_frame
	_menu.open(roster, 0)
	var entry := POOL.entry_of(&"barbarian")
	var t := GearAttributes.TABLE
	var piece := LootItem.new(entry.weapons[0], 2, &"barbarian")
	piece.attributes = [t.code(AttributeData.Effect.LIFESTEAL, 1), t.code(AttributeData.Effect.RETIRED_THRIFT, 2)]
	var armor := LootItem.new(entry.weapons[1 % entry.weapons.size()], 1, &"barbarian")
	armor.attributes = [t.code(AttributeData.Effect.ADD_HEALTH, 2)]
	_menu.account.kingdom.append(piece)
	_menu.account.kingdom.append(armor)
	_menu.show_tab(0)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames == 10:
		_menu.list_tiles()[0].grab_focus()
		_menu.list_tiles()[0].focus_entered.emit()
	if _frames == 25:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out)
		quit(0)
