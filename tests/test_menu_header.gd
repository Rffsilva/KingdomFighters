extends SceneTree
## Headless test for the shared menu header (docs/design/menu-ui.md): it shows
## the character's name, level, vitals and gold, opens the Stats panel with
## Tab, and closes it with Esc before the menu would.
##   godot --headless --path . --script res://tests/test_menu_header.gd

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
var _failures: Array[String] = []


func _init() -> void:
	var root := Control.new()
	get_root().add_child(root)
	var header := MenuHeader.new()
	header.overlay_parent = root
	root.add_child(header)
	header.title.text = "Test"
	var hero := CharacterSheet.new()
	hero.name = "Brann"
	hero.start_as(ARCHETYPES.archetypes[0])
	header.show_character(hero, 77)
	await process_frame
	_check(header._name.text.begins_with("Brann"), "shows the name")
	_check(header._vitals.text.contains("Health"), "shows Health")
	_check(header._gold.visible and header._gold.text == "77 gold", "shows the gold")
	var width := header.get_combined_minimum_size().x
	hero.name = "W".repeat(24)
	header.show_character(hero, 77)
	_check(header.get_combined_minimum_size().x == width, "a 24 character name does not widen the strip")
	_check(header._level.text.begins_with("Lv"), "the level shows beside the name")
	hero.name = "Brann"
	header.show_character(hero)
	_check(not header._gold.visible, "no gold hides the gold")
	header.toggle_stats()
	_check(header.is_stats_open(), "Stats opens")
	_check(header._stats.get_child_count() > 0, "Stats lists the numbers")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	header._input(esc)
	_check(not header.is_stats_open(), "Esc closes the Stats first")
	header.show_character(null)
	header.toggle_stats()
	_check(not header.is_stats_open(), "nothing to show without a character")
	if _failures.is_empty():
		print("test_menu_header: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
