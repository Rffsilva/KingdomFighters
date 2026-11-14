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
	hero.name = "Wolfgangmark"
	header.show_character(hero, 77)
	var width := header.get_combined_minimum_size().x
	hero.name = "W".repeat(24)
	header.show_character(hero, 77)
	_check(header.get_combined_minimum_size().x == width, "a 24 character name does not widen the strip")
	_check(header._level.text.begins_with("Lv"), "the level shows beside the name")
	# Round 7: a 12 letter name and a long title are never cut by the strip, in a window as
	# narrow as the Trainer's (the strip gives up its vitals and gold first).
	hero.name = "Wolfgangmark"
	header.title.text = "The Trainer: Wolfgangmark"
	header.custom_minimum_size.x = 0
	header.size = Vector2(840, 50)
	header.show_character(hero, 77)
	header.size = Vector2(840, 50)
	await process_frame
	await process_frame
	var font := header.title.get_theme_font("font")
	var need := font.get_string_size(header.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.TITLE_SIZE).x
	_check(header.title.size.x >= need, "the title is not cut by the plate (%d of %d)" % [header.title.size.x, need])
	var name_need := header._name.get_theme_font("font").get_string_size(hero.name, HORIZONTAL_ALIGNMENT_LEFT, -1,
		header._name.get_theme_font_size("font_size")).x
	_check(header._name.size.x >= name_need, "a 12 letter name is not cut (%d of %d)" % [header._name.size.x, name_need])
	hero.name = "Brann"
	header.show_character(hero)
	_check(not header._gold.visible, "no gold hides the gold")
	header.toggle_stats()
	_check(header.is_stats_open(), "Stats opens")
	_check(header._stats.get_child_count() > 0, "Stats lists the numbers")
	# 2026-11-13: the Stats panel sat half off the screen's corner in a menu whose root had no size
	# (the Kingdom bank): it is placed in the middle of the view whatever its parent's box is.
	await process_frame
	var view := header.get_viewport().get_visible_rect()
	var panel: Rect2 = header._panel.get_global_rect()
	_check(view.encloses(panel), "the Stats panel is inside the view (%s in %s)" % [panel, view])
	_check(panel.get_center().distance_to(view.get_center()) < 2.0, "the Stats panel is in the middle of the view")
	var corner := Control.new()
	root.add_child(corner)
	var lost := MenuHeader.new()
	lost.overlay_parent = corner
	corner.add_child(lost)
	lost.show_character(hero)
	lost.toggle_stats()
	await process_frame
	_check(view.encloses(lost._panel.get_global_rect()), "a menu with no size still shows its Stats on screen (%s)" % lost._panel.get_global_rect())
	lost.close_stats()
	corner.queue_free()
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
