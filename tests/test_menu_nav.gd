extends SceneTree
## Headless tests for the menu grid navigation (MenuNav): rows, columns,
## wrapping, zones, and every menu being a grid a pad can walk. Run with:
##   godot --headless --path . --script res://tests/test_menu_nav.gd

const Screen := preload("res://scripts/game/characters_screen.gd")
const GearChest := preload("res://scripts/game/gear_chest.gd")
const Blacksmith := preload("res://scripts/game/celestial_blacksmith.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")

var _failures: Array[String] = []


func _init() -> void:
	_test_grid()
	_test_ragged_rows()
	_test_zones()
	_test_rules()
	_test_screens.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


## A grid of `cols` x `rows` tiles of 60 x 40 from (0, 0), 10 apart.
static func _tiles(cols: int, rows: int, x0 := 0.0, y0 := 0.0) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for r in rows:
		for c in cols:
			rects.append(Rect2(x0 + c * 70.0, y0 + r * 50.0, 60, 40))
	return rects


func _go(rects: Array[Rect2], at: int, dir: String, anchor := -1.0, zones: Array[int] = [], zone_rects := {}) -> int:
	return MenuNav.pick(rects, at, dir, rects[at].get_center().x if anchor < 0.0 else anchor, zones, zone_rects)


func _test_grid() -> void:
	var g := _tiles(3, 3)
	_check(_go(g, 4, "ui_right") == 5 and _go(g, 4, "ui_left") == 3, "left and right step along the row")
	_check(_go(g, 4, "ui_down") == 7 and _go(g, 4, "ui_up") == 1, "up and down step along the column")
	_check(_go(g, 5, "ui_right") == 3 and _go(g, 3, "ui_left") == 5, "left and right wrap around the row")
	_check(_go(g, 7, "ui_down") == 1 and _go(g, 1, "ui_up") == 7, "up and down wrap around the column")
	# Rows of different heights and a slight tilt are still one row.
	var uneven: Array[Rect2] = [Rect2(0, 0, 60, 40), Rect2(70, 6, 60, 30), Rect2(0, 60, 60, 40)]
	_check(_go(uneven, 0, "ui_right") == 1 and _go(uneven, 1, "ui_down") == 2, "a slightly uneven row is one row")
	var single: Array[Rect2] = [Rect2(0, 0, 60, 40)]
	_check(_go(single, 0, "ui_down") == -1 and _go(single, 0, "ui_right") == -1, "one item has nowhere to go")


func _test_ragged_rows() -> void:
	# 4 tiles, then 2: the column is kept as far as it goes.
	var rects: Array[Rect2] = _tiles(4, 1)
	rects.append_array(_tiles(2, 1, 0, 50))
	_check(_go(rects, 3, "ui_down") == 5, "down from the last column lands on the last tile of a short row")
	# Down then up returns to the column you started in, through a short row.
	var down := _go(rects, 3, "ui_down")
	_check(_go(rects, down, "ui_up", rects[3].get_center().x) == 3, "the column is remembered going back up")
	_check(_go(rects, 1, "ui_down") == 5 and _go(rects, 0, "ui_down") == 4, "short rows keep columns 0 and 1")


func _test_zones() -> void:
	# A header row, then a list of 2 x 3 tiles on the left and 3 tiles on the
	# right, then a footer.
	var rects: Array[Rect2] = [Rect2(100, 0, 60, 40), Rect2(200, 0, 60, 40)]
	rects.append_array(_tiles(2, 3, 0, 100))
	rects.append_array(_tiles(3, 1, 300, 130))
	rects.append(Rect2(100, 400, 60, 40))
	var zones: Array[int] = [0, 0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 0]
	var areas := {1: Rect2(0, 90, 130, 170), 2: Rect2(300, 90, 200, 170)}
	_check(_go(rects, 2, "ui_down", -1.0, zones, areas) == 4, "down stays in the left pane")
	_check(_go(rects, 6, "ui_down", -1.0, zones, areas) == 11, "down from the pane's last row reaches the footer")
	_check(_go(rects, 11, "ui_down", -1.0, zones, areas) == 0 or _go(rects, 11, "ui_down", -1.0, zones, areas) == 1,
		"the footer wraps to the header")
	_check(_go(rects, 3, "ui_right", -1.0, zones, areas) == 8, "right from the left pane's edge crosses to the right pane")
	_check(_go(rects, 8, "ui_left", -1.0, zones, areas) == 5,
		"left from the right pane's edge crosses back, to the row level with it")
	_check(_go(rects, 9, "ui_up", -1.0, zones, areas) == 1, "up from the right pane goes to the header above its column")
	_check(MenuNav.zone_jump(rects, 3, 1, zones, areas) == 8, "RT jumps from the left pane to the right one")
	_check(MenuNav.zone_jump(rects, 9, -1, zones, areas) == 5, "LT jumps back, level with the item")
	_check(MenuNav.zone_jump(rects, 8, 1, zones, areas) == -1, "RT with no pane to the right does nothing")


func _test_rules() -> void:
	var edit := LineEdit.new()
	var slider := HSlider.new()
	var list := ItemList.new()
	var button := Button.new()
	_check(not MenuNav.handles(edit, "ui_left") and MenuNav.handles(edit, "ui_down"), "text fields keep left and right")
	_check(not MenuNav.handles(slider, "ui_right") and MenuNav.handles(slider, "ui_up"), "sliders keep left and right")
	_check(not MenuNav.handles(list, "ui_down"), "lists keep every direction")
	_check(MenuNav.handles(button, "ui_left") and MenuNav.handles(button, "ui_up"), "buttons are stepped by the grid")
	var key := InputEventKey.new()
	key.keycode = KEY_UP
	key.physical_keycode = KEY_UP
	key.pressed = true
	_check(MenuNav.direction_of(key) == "ui_up", "the up arrow is up")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_LEFT
	pad.pressed = true
	_check(MenuNav.direction_of(pad) == "ui_left", "the D-pad's left is left")
	var other := InputEventKey.new()
	other.physical_keycode = KEY_X
	other.pressed = true
	_check(MenuNav.direction_of(other) == "", "other keys aren't a direction")
	for n in [edit, slider, list, button]:
		n.free()


## Every item a pad can reach from `start` by steps of the grid.
func _reachable(root_control: Control, start: Control) -> Array[Control]:
	var items := MenuNav.focusables(MenuNav.top_control(root_control))
	var grid := MenuNav.grid_of(items)
	var seen := {}
	var queue := [items.find(start)]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if i < 0 or seen.has(i):
			continue
		seen[i] = true
		for dir in MenuNav.DIRECTIONS:
			queue.append(MenuNav.pick(grid.rects, i, dir, grid.rects[i].get_center().x, grid.zones, grid.zone_rects))
	var found: Array[Control] = []
	for i in seen:
		found.append(items[i])
	return found


## Sends a step to the navigation and returns the focused control.
func _step(nav: MenuNav, dir: String) -> Control:
	var event := InputEventAction.new()
	event.action = dir
	event.pressed = true
	nav._input(event)
	return root.gui_get_focus_owner()


func _walks(label: String, home: Control, start: Control) -> void:
	var items := MenuNav.focusables(MenuNav.top_control(home))
	var reached := _reachable(home, start)
	_check(items.size() > 0 and reached.size() == items.size(),
		"%s: every one of the %d items can be reached (%d are)" % [label, items.size(), reached.size()])


## The mouse: the pointer moving onto a control focuses what the pad would land on.
func _test_hover() -> void:
	var box := VBoxContainer.new()
	root.add_child(box)
	var first := Button.new()
	first.text = "First"
	box.add_child(first)
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(80, 80)
	box.add_child(tile)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile.add_child(icon)
	var off := Button.new()
	off.text = "Off"
	off.disabled = true
	box.add_child(off)
	var field := LineEdit.new()
	box.add_child(field)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(200, 60)
	box.add_child(scroll)
	var row := Button.new()
	row.text = "Row"
	scroll.add_child(row)
	await process_frame
	await process_frame
	_check(MenuNav.hover_target(icon) == tile, "hovering a tile's picture targets the tile")
	_check(MenuNav.hover_target(off) == null, "a disabled button takes no hover focus")
	_check(MenuNav.hover_target(field) == null, "a text field takes focus by a click, not by hovering")
	_check(MenuNav.hover_target(box) == null, "bare ground targets nothing")
	var nav: MenuNav = root.get_node_or_null("MenuNavigation")
	_check(nav != null, "the MenuNavigation autoload is loaded")
	if nav:
		first.grab_focus()
		for target in [tile, row]:
			var move := InputEventMouseMotion.new()
			move.position = target.get_global_rect().get_center()
			move.global_position = move.position
			root.push_input(move, true)
			await process_frame
			await process_frame
			_check(root.gui_get_focus_owner() == target, "the pointer over '%s' focuses it" % target.text)
		_check(scroll.follow_focus, "a scroll window follows the focus again after a hover")
		field.grab_focus()
		var back := InputEventMouseMotion.new()
		back.position = first.get_global_rect().get_center()
		back.global_position = back.position
		root.push_input(back, true)
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() == field, "hovering never takes the focus from a field being typed in")
		var drag := InputEventMouseMotion.new()
		drag.position = tile.get_global_rect().get_center()
		drag.global_position = drag.position
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT
		first.grab_focus()
		root.push_input(drag, true)
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() == first, "a drag (a slider, a scroll bar) is not hovering")
	box.queue_free()
	await process_frame


func _test_screens() -> void:
	await _test_hover()
	var nav := MenuNav.new()
	root.add_child(nav)
	root.size = Vector2i(1280, 720)
	# The Kingdom slots: banner, Rename, Appearance, Delete, along each slot's row.
	var screen: Control = Screen.new()
	screen.roster = CharacterRoster.new("user://test_menu_nav.json")
	for k in 2:
		var c := CharacterSheet.new()
		c.name = "Hero %d" % k
		c.start_as(load("res://data/archetypes/barbarian.tres"))
		screen.roster.slots[k] = c
	screen.roster.save()
	root.add_child(screen)
	await process_frame
	await process_frame
	var first := root.gui_get_focus_owner() as Button
	_check(first != null and first.text.begins_with("Hero 0"), "the first banner has the focus")
	_check((_step(nav, "ui_right") as Button).text == "Rename", "right of a banner is Rename")
	_check((_step(nav, "ui_right") as Button).text == "Appearance", "then Appearance")
	_check((_step(nav, "ui_right") as Button).text == "Delete", "then Delete")
	_check((_step(nav, "ui_right") as Button).text.begins_with("Hero 0"), "and the row wraps to the banner")
	_check(_step(nav, "ui_down") == _first_button_of(screen, "Hero 1"), "down from a banner is the next banner")
	_step(nav, "ui_right")
	_step(nav, "ui_right")
	var column := _step(nav, "ui_up") as Button
	_check(column.text == "Appearance", "up from the second slot keeps the column (Appearance)")
	_walks("Kingdom slots", screen, first)
	screen.queue_free()
	# The Duel Pit's challenge card: pick a player, or answer a challenge.
	var card := DuelChallengeCard.new()
	root.add_child(card)
	await process_frame
	var one := CharacterSheet.new()
	one.name = "Ana"
	one.start_as(load("res://data/archetypes/barbarian.tres"))
	var two := CharacterSheet.new()
	two.name = "Bo"
	two.start_as(load("res://data/archetypes/barbarian.tres"))
	card.open_pick([{"id": 1, "sheet": one}, {"id": 2, "sheet": two}])
	await process_frame
	await process_frame
	var pick_first := root.gui_get_focus_owner() as Button
	_check(pick_first != null and card.buttons.size() == 3 and pick_first == card.buttons[0], "the challenge card focuses the first player")
	_check(_step(nav, "ui_down") == card.buttons[1] and _step(nav, "ui_down") == card.buttons[2], "down walks the players, then Close")
	_walks("Challenge card, pick", card._panel, pick_first)
	card.open_challenge(1, one)
	await process_frame
	await process_frame
	var accept := root.gui_get_focus_owner() as Button
	_check(accept != null and accept.text == "Accept" and _step(nav, "ui_down").text == "Decline", "a challenge focuses Accept, down is Decline")
	_walks("Challenge card, answer", card._panel, accept)
	var answers := []
	card.answered.connect(func(from: int, ok: bool): answers.append([from, ok]))
	card.buttons[1].pressed.emit()
	_check(answers == [[1, false]] and not card.is_open(), "Decline answers no")
	card.queue_free()
	await process_frame

	# The character creator: the steps' tiles in fixed columns.
	screen = Screen.new()
	screen.roster = CharacterRoster.new("user://test_menu_nav2.json")
	root.add_child(screen)
	screen._show_creator(0)
	await process_frame
	await process_frame
	var creator: CharacterCreator = screen._creator
	# The first character gets the quick start (two steps): walk it, then open all six.
	for step in creator.steps:
		creator.go_to(step)
		await process_frame
		await process_frame
		_walks("quick creator step %d" % step, creator, root.gui_get_focus_owner())
	creator.customize()
	for step in creator.steps:
		creator.go_to(step)
		await process_frame
		await process_frame
		var focus := root.gui_get_focus_owner()
		_walks("creator step %d" % step, creator, focus)
	var turn_buttons := MenuNav.focusables(creator).filter(func(c): return c is Button and c.text in ["<", ">"])
	_check(turn_buttons.size() == 2, "the Turn buttons can be focused")
	_check(creator._hint.text.contains("turn"), "the creator shows a controls hint")
	creator.go_to(CharacterCreator.Step.HAIR)
	await process_frame
	await process_frame
	var tiles: Array = creator._rows[0].buttons
	_check(tiles.size() == 10, "ten hair styles")
	var cols := {}
	for t in tiles:
		cols[roundi(t.get_global_rect().position.y)] = cols.get(roundi(t.get_global_rect().position.y), 0) + 1
	_check(cols.values().all(func(n): return n == CharacterCreator.HEAD_COLUMNS), "hair styles sit %d to a row" % CharacterCreator.HEAD_COLUMNS)
	screen.queue_free()
	await process_frame

	# The gear chest, the Celestial Blacksmith and the Gatekeeper.
	var roster := CharacterRoster.new("user://test_menu_nav3.json")
	var hero := CharacterSheet.new()
	hero.name = "Una"
	hero.start_as(load("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = hero
	var chest := GearChest.new()
	chest.account_path = "user://test_menu_nav_account.json"
	root.add_child(chest)
	chest.open(roster, 0)
	await process_frame
	await process_frame
	for tab in 2:
		chest.show_tab(tab)
		await process_frame
		await process_frame
		_walks("gear chest tab %d" % tab, chest._slots, root.gui_get_focus_owner())
	chest.queue_free()
	var smith := Blacksmith.new()
	smith.account_path = "user://test_menu_nav_account.json"
	root.add_child(smith)
	smith.open(roster, 0)
	for i in 6:
		var loot := ChestRoller.roll(preload("res://data/loot/chest_config.tres"), preload("res://data/loot/gear_pool.tres"),
			1, 1, ChestConfig.Difficulty.EASY, smith.sheet.archetype, i + 1, 0)
		smith.account.receive(loot, preload("res://data/loot/chest_config.tres"))
	for tab in [Blacksmith.Tab.GEAR]:
		smith.show_tab(tab)
		await process_frame
		await process_frame
		_walks("Blacksmith tab %d" % tab, smith._list, root.gui_get_focus_owner() if root.gui_get_focus_owner() else smith._list)
	smith.queue_free()
	var gate := DungeonGate.new()
	root.add_child(gate)
	var party: Array[Dictionary] = [{"name": "Ana", "level": 6}]
	gate.open(party)
	await process_frame
	await process_frame
	_walks("the Gatekeeper", gate._start, gate._start)
	var b_press := InputEventJoypadButton.new()
	b_press.button_index = JOY_BUTTON_B
	b_press.pressed = true
	gate._input(b_press)
	_check(gate.visible, "B does not close the Gatekeeper")
	var start_press := InputEventJoypadButton.new()
	start_press.button_index = JOY_BUTTON_START
	start_press.pressed = true
	gate._input(start_press)
	_check(not gate.visible, "Start closes the Gatekeeper")
	var helper := Helper.new()
	root.add_child(helper)
	helper.open()
	helper._input(b_press)
	_check(helper.is_open(), "B does not close the Helper")
	helper._input(start_press)
	_check(not helper.is_open(), "Start closes the Helper")
	# The Timeline Manager (polish round 7): a band of tiles per land, the great clock at its end.
	var tl := TimelineManager.new()
	root.add_child(tl)
	var tl_hero := CharacterSheet.new()
	tl_hero.start_as(load("res://data/archetypes/barbarian.tres"))
	tl.open(tl_hero)
	await process_frame
	await process_frame
	var tl_first: Control = tl.tiles[0].tile
	_check(root.gui_get_focus_owner() == tl_first, "the Timeline Manager focuses the first boss")
	_check(_step(nav, "ui_right") == tl.tiles[1].tile, "right of a boss is the next boss")
	_step(nav, "ui_left")
	_check(_step(nav, "ui_down") == tl.tiles[5].tile, "down from a boss is the boss below it (next land)")
	_walks("the Timeline Manager", tl._body, tl_first)
	tl.queue_free()
	await process_frame
	var log := QuestLog.new()
	root.add_child(log)
	log.open(CharacterSheet.new(), QuestBook.Context.new())
	await process_frame
	await process_frame
	_walks("the quest log", log._list, root.gui_get_focus_owner() if root.gui_get_focus_owner() else log._list)
	log._input(b_press)
	_check(not log.is_open(), "B closes the quest log")
	log.queue_free()
	await _test_main_menu()
	_finish()


func _first_button_of(node: Node, text_start: String) -> Button:
	for b in node.find_children("*", "Button", true, false):
		if b.text.begins_with(text_start):
			return b
	return null


func _test_main_menu() -> void:
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	_walks("main menu", menu._first_button, menu._first_button)
	menu._show_battle()
	await process_frame
	_walks("Battle menu", menu._first_battle_button, menu._first_battle_button)
	menu._show_main()
	menu._show_settings()
	await process_frame
	await process_frame
	_walks("Settings", menu._back, menu._back)
	menu.queue_free()
	await process_frame


func _finish() -> void:
	if _failures.is_empty():
		print("test_menu_nav: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
