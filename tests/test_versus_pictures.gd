extends SceneTree
## Pictures over text (polish round 7, 2026-11-12): the Versus pickers are tile
## grids (a main hand icon per preset, a saved character's archetype badge, the
## side's controller or the AI as an emblem chip) walked by each controller on
## its own side, and the Herald's, the Warden's and the Combat ask card's
## choices each carry an emblem. Fails when a tile or a choice has no picture.

const KB := InputBindings.KEYBOARD_CONTROLLER
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _versus()
	await _online()
	await _emblems()
	print("test_versus_pictures: %s (%d failures)" % ["passed" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)


func _tiles(node: Node) -> Array:
	return node.find_children("*", "ItemTile", true, false)


func _versus() -> void:
	var presets: Array[FighterStats] = []
	presets.assign(CATALOG.presets)
	var archetypes: Array[StringName] = []
	for id in [&"ranger", &"cleric"]:
		var c := CharacterSheet.new()
		c.name = "Saved %s" % id
		c.start_as(load("res://data/archetypes/%s.tres" % id))
		presets.append(c.to_preset(CATALOG.presets))
		archetypes.append(c.archetype)
	var setup := VersusSetup.new(KB, presets.size())
	var select: CanvasLayer = load("res://scripts/game/versus_select.gd").new()
	select.setup = setup
	select.presets = presets
	select.character_archetypes = archetypes
	root.add_child(select)
	await process_frame
	var both: Array[int] = [KB, 0]
	setup.set_controllers(both)
	setup.place(0, 1)
	select.show_characters()
	await process_frame

	# Every preset and character has a tile on each side, with its icon.
	var tiles := _tiles(select._content)
	check(tiles.size() == presets.size() * 2, "a tile per preset and character on each side (%d)" % tiles.size())
	var badges := 0
	for t in tiles:
		check(t.icon_view.art().texture != null, "tile %s has an icon" % t.tooltip_text)
		check(t.focus_mode == Control.FOCUS_NONE, "a tile never takes Godot's focus (each controller steers its side)")
		var badge: ArchetypeBadge = t.get_node_or_null("Badge")
		if badge:
			badges += 1
			check(ItemIcons.archetype_texture(badge.archetype) != null, "%s's archetype badge has a picture" % t.tooltip_text)
			check(not ArchetypeBadge.stats_of(badge.archetype).is_empty(), "%s's badge is ringed in its stat colour" % t.tooltip_text)
			check(badge.size.x >= t.size.x * 0.55, "%s's badge is big enough to read" % t.tooltip_text)
	check(badges == archetypes.size() * 2, "each saved character carries its archetype's badge")
	# Each side's header shows its controller as an emblem chip.
	var chips: Array[StringName] = []
	for icon in select._content.find_children("*", "ItemIcon", true, false):
		if icon.has_meta(&"emblem"):
			check(icon.art().texture != null, "the %s chip has a picture" % icon.get_meta(&"emblem"))
			chips.append(icon.get_meta(&"emblem"))
	check(&"ctl_keyboard" in chips and &"ctl_gamepad" in chips, "the keyboard and the gamepad sides show their chips")

	# The grid: the characters on top, a column per archetype, walked in two directions.
	var cells: Array[Dictionary] = select.cells()
	check(cells.size() == presets.size(), "every pick has a cell")
	check(cells[0].row == 0 and cells[0].index == CATALOG.presets.size(), "the saved characters come first")
	setup.pick[0] = 0
	select._command(KB, "ui_right")
	check(setup.pick[0] != 0 and presets[setup.pick[0]].display_name.get_slice(" ", 0) != presets[0].display_name.get_slice(" ", 0),
		"right steps to the next archetype's column")
	setup.pick[0] = 0
	select._command(KB, "ui_down")
	check(presets[setup.pick[0]].display_name.get_slice(" ", 0) == presets[0].display_name.get_slice(" ", 0),
		"down keeps the archetype's column")
	select._command(KB, "ui_up")
	select._command(KB, "ui_up")
	check(setup.pick[0] >= CATALOG.presets.size(), "up from the presets reaches the saved characters")
	# Two pads: each steers its own side only.
	var p1: int = setup.pick[0]
	var p2: int = setup.pick[1]
	select._command(0, "ui_right")
	check(setup.pick[0] == p1 and setup.pick[1] != p2, "the gamepad moves only its own side")
	select._command(0, "ui_accept")
	check(setup.locked[1] and not setup.locked[0], "the gamepad picks its own side")
	select._command(KB, "ui_accept")
	check(setup.all_locked(), "the keyboard picks its own side and both are ready")

	# An empty side is the AI's, with the AI's chip; the main controller picks for it.
	setup.unlock_all()
	setup.place(0, VersusSetup.NO_SIDE)
	check(setup.is_ai(1), "an empty side is the AI's")
	select.show_characters()
	await process_frame
	chips.clear()
	for icon in select._content.find_children("*", "ItemIcon", true, false):
		if icon.has_meta(&"emblem"):
			chips.append(icon.get_meta(&"emblem"))
	check(&"ai" in chips, "the AI side shows the AI's chip")
	select._command(KB, "ui_accept")
	check(setup.locked[0] and setup.active_side(KB) == 1, "after its own pick the main controller picks for the AI")
	select.show_sides()
	await process_frame
	var cells_with_emblem := 0
	for b in select._content.find_children("*", "Button", true, false):
		if MenuEmblem.of(b) != &"":
			cells_with_emblem += 1
	check(cells_with_emblem >= 1, "the side select shows each controller's emblem on its cell")
	select.queue_free()
	await process_frame


## Online Versus's pick page (to-do sweep, 2026-11-12): the same tiles, a main hand
## icon per pick, a saved character's archetype badge, the chosen one checked; what
## is sent is unchanged.
func _online() -> void:
	var online: Node = load("res://scenes/online_versus.tscn").instantiate()
	root.add_child(online)
	await process_frame
	online.is_host = true
	online.screen = online.Screen.HOSTING
	online._on_connected()
	await process_frame
	check(online._pick_buttons.size() == online._pick_count(), "a tile per Online pick")
	for t in online._pick_buttons:
		check(t is ItemTile, "Online pick %s is a tile" % t.tooltip_text)
		if t is ItemTile:
			check(t.icon_view.art().texture != null, "Online pick %s has an icon" % t.tooltip_text)
	online._pick(2)
	check(online.picks[online._me()] == 2 and online._wire_pick(online._me()) == 2, "a tile picks its preset as before")
	check(online._pick_buttons[2].icon_view.equipped and not online._pick_buttons[0].icon_view.equipped,
		"only the chosen tile carries the check")
	check(online._pick_name.text.contains(CATALOG.presets[2].display_name), "the chosen fighter is named above the grid")
	# A saved character's tile carries its archetype's badge.
	var c := CharacterSheet.new()
	c.name = "Saved monk"
	c.start_as(load("res://data/archetypes/monk.tres"))
	online._my_characters.append(c)
	online._my_fighters.append(c.to_preset(CATALOG.presets))
	var tile: ItemTile = online._pick_tile(online._pick_count() - 1)
	var badge: ArchetypeBadge = tile.get_node_or_null("Badge")
	check(badge != null and ItemIcons.archetype_texture(badge.archetype) != null, "an Online character tile has its archetype badge")
	tile.free()
	online.queue_free()
	await process_frame


func _emblems() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var herald: Control = load("res://scripts/game/herald_menu.gd").new()
	layer.add_child(herald)
	herald.open(false)
	await process_frame
	check(MenuEmblem.of(herald._online) == &"online", "the Herald's Online choice shows the Online emblem")
	check(MenuEmblem.of(herald._offline) == &"kingdom", "the Herald's Offline choice shows the castle")
	herald.queue_free()

	var warden: Control = load("res://scripts/game/warden_desk.gd").new()
	layer.add_child(warden)
	var members: Array[Dictionary] = [{"name": "Ann", "level": 3, "archetype": &"barbarian"}]
	warden.open(members, true, "", [{"run": 2, "text": "Join a party"}, {"resume": 5, "text": "Continue"}])
	await process_frame
	check(MenuEmblem.of(warden._start) == &"take_field", "the Warden's start shows its emblem")
	var keys: Array[StringName] = []
	for b in warden._join_box.get_children():
		keys.append(MenuEmblem.of(b))
	check(keys.size() == 2 and keys[0] == &"join_party" and keys[1] == &"continue", "joining and continuing show their emblems (%s)" % [keys])
	warden.queue_free()

	var card: CanvasLayer = load("res://scripts/game/combat_ask_card.gd").new()
	root.add_child(card)
	card.open()
	await process_frame
	var seen := {}
	for mask in card.buttons:
		var key := MenuEmblem.of(card.buttons[mask])
		check(key != &"", "every Combat options preset on the card has an emblem")
		seen[key] = true
	check(seen.size() == AutoFlags.PRESETS.size(), "each preset has an emblem of its own")
	card.queue_free()
	await process_frame
