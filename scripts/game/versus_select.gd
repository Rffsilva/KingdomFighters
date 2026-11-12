extends CanvasLayer
## The Versus mode's two select screens, over a VersusSetup:
## - Sides: each controller (keyboard and touch, every gamepad) moves left to
##   P1 or right to P2. Sides left empty are played by the AI. The main
##   controller sets the round wins that take the match (up / down).
## - Characters: each side picks one of the presets or saved characters, as a
##   grid of tiles (polish round 7, pictures over text): the saved characters
##   on top with their archetype's badge, then a column per archetype with its
##   presets' main hand icons, and a card of the tile under the cursor (name,
##   weapons and Skills as icons, Health, Mana, Stamina). A controller picks for
##   its own side; the main controller then picks for the AI sides. The arrows
##   walk the grid, and a gamepad player switches their gamepad controls with
##   LB / RB. Each side's controller (or the AI) is shown as an emblem chip.
## Every controller steers its own choices with its own inputs (arrows or the
## move keys, D-pad or stick; confirm Enter / A; back Esc / B), so the menu
## doesn't use Godot's focus. Mouse and touch can click everything.

signal finished
signal cancelled

enum Screen { SIDES, CHARACTERS }

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TrainingRoom := preload("res://scripts/game/training_room.gd")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
## The tile grid: a tile's side, the gap, and the archetype badge on a saved
## character's tile, as a share of the tile.
const TILE := 50
const TILE_GAP := 5
const BADGE_SHARE := 0.6
## The width of a side's panel, and the card's loadout icons.
const SIDE_WIDTH := 590
const CARD_ICON := 34
## On a phone the tiles grow to a fingertip (30 px on the real screen) and the
## two panels take the whole width.
const PHONE_TILE := 56
const PHONE_TILE_GAP := 3
const PHONE_SIDE_WIDTH := 620
const PHONE_SIDE_GAP := 14
## Menu commands by Godot UI action.
const UI_ACTIONS := ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_cancel"]
## Keyboard move actions that also steer the menu.
const MOVE_ACTIONS := {"move_left": "ui_left", "move_right": "ui_right", "move_up": "ui_up",
	"move_down": "ui_down"}
## How far a stick must go to count as a menu step.
const STICK_STEP := 0.5

var setup: VersusSetup
## The archetype presets, then the saved characters (the last
## character_archetypes.size() entries, each with its archetype's id).
var presets: Array[FighterStats] = []
var character_archetypes: Array[StringName] = []
var screen := Screen.SIDES

var _content: VBoxContainer
## The keyboard's move keys, for steering.
var _bindings := InputBindings.new()
## Per controller and stick axis: the direction it was pushed (-1, 0 or 1).
var _stick := {}


func _ready() -> void:
	layer = 5
	_bindings.load_saved()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build(STYLE)
	add_child(root)
	var background := ColorRect.new()
	background.color = STYLE.void_color
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 14)
	center.add_child(_content)
	MenuHints.attach(root, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	Input.joy_connection_changed.connect(func(_pad, _connected): _update_controllers())
	_update_controllers()


func _update_controllers() -> void:
	var list: Array[int] = [InputBindings.KEYBOARD_CONTROLLER]
	list.append_array(Input.get_connected_joypads())
	setup.set_controllers(list)
	_rebuild()


static func controller_name(c: int) -> String:
	if c == InputBindings.KEYBOARD_CONTROLLER:
		return "Keyboard / touch"
	return "Gamepad %d" % (c + 1)


func show_sides() -> void:
	screen = Screen.SIDES
	visible = true
	_rebuild()


func show_characters() -> void:
	screen = Screen.CHARACTERS
	visible = true
	_rebuild()


# --- Input ---

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var action := _menu_action(event)
	if action != "":
		# Before the command: backing out leaves the scene tree.
		get_viewport().set_input_as_handled()
		_command(InputBindings.controller_of(event), action)


## The menu command an event presses: a UI action, or "".
func _menu_action(event: InputEvent) -> String:
	if event is InputEventJoypadMotion:
		var axis: int = event.axis
		if axis != JOY_AXIS_LEFT_X and axis != JOY_AXIS_LEFT_Y:
			return ""
		var dir := 0
		if absf(event.axis_value) >= STICK_STEP:
			dir = 1 if event.axis_value > 0.0 else -1
		var key := "%d:%d" % [event.device, axis]
		var was: int = _stick.get(key, 0)
		_stick[key] = dir
		if dir == 0 or dir == was:
			return ""
		if axis == JOY_AXIS_LEFT_X:
			return "ui_left" if dir < 0 else "ui_right"
		return "ui_up" if dir < 0 else "ui_down"
	if not event.is_pressed() or event.is_echo():
		return ""
	if event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			return "prev_controls"
		if event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			return "next_controls"
	if event is InputEventKey:
		var code := "k:%d" % event.physical_keycode
		for move in MOVE_ACTIONS:
			if _bindings.binding(InputBindings.Device.KEYBOARD, move) == [code]:
				return MOVE_ACTIONS[move]
	for action in UI_ACTIONS:
		if event.is_action_pressed(action):
			return action
	return ""


func _command(c: int, action: String) -> void:
	if screen == Screen.SIDES:
		match action:
			"ui_left":
				setup.move(c, -1)
			"ui_right":
				setup.move(c, 1)
			"ui_up":
				setup.cycle_rounds(c, 1)
			"ui_down":
				setup.cycle_rounds(c, -1)
			"ui_accept":
				show_characters()
				return
			"ui_cancel":
				if c == setup.main_controller:
					cancelled.emit()
					return
				setup.place(c, VersusSetup.NO_SIDE)
	else:
		match action:
			"prev_controls":
				setup.cycle_controls(c, -1)
			"next_controls":
				setup.cycle_controls(c, 1)
			"ui_up":
				_step(c, 0, -1)
			"ui_down":
				_step(c, 0, 1)
			"ui_left":
				_step(c, -1, 0)
			"ui_right":
				_step(c, 1, 0)
			"ui_accept":
				setup.confirm(c)
				if setup.all_locked():
					finished.emit()
					return
			"ui_cancel":
				if setup.back(c):
					show_sides()
					return
	_rebuild()


# --- Screens ---

func _rebuild() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = "Versus"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 30 if UiTheme.small_screen() else 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(title)
	if screen == Screen.SIDES:
		_build_sides()
	else:
		_build_characters()


func _build_sides() -> void:
	_content.add_child(_centered("Choose a side. Sides left empty are played by the AI.", 18))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	_content.add_child(grid)
	for column in ["P1", "", "P2"]:
		var header := _centered(column, 30)
		header.theme_type_variation = &"TitleLabel"
		grid.add_child(header)
	for column in [0, VersusSetup.NO_SIDE, 1]:
		if column == VersusSetup.NO_SIDE:
			grid.add_child(Control.new())
			continue
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(controller_chip(setup.controller_on(column)))
		var who := _centered("AI" if setup.is_ai(column) else "Player", 16)
		row.add_child(who)
		grid.add_child(row)
	for c in setup.controllers:
		for column in [0, VersusSetup.NO_SIDE, 1]:
			var here: bool = setup.side_of[c] == column
			var cell := _button(controller_name(c) if here else "", func():
				setup.place(c, column)
				_rebuild())
			cell.custom_minimum_size = Vector2(300, 48)
			cell.toggle_mode = true
			cell.button_pressed = here
			cell.flat = not here
			if here:
				MenuEmblem.add(cell, controller_emblem(c))
			grid.add_child(cell)
	var rounds := _button("Match:  < first to %d round win%s >" % [setup.rounds_to_win,
		"" if setup.rounds_to_win == 1 else "s"], func():
		setup.cycle_rounds(setup.main_controller, 1)
		_rebuild())
	rounds.custom_minimum_size = Vector2(360, 44)
	var rounds_row := HBoxContainer.new()
	rounds_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rounds_row.add_child(rounds)
	_content.add_child(rounds_row)
	_content.add_child(_centered("Left / right: move   Up / down (%s): rounds   Enter / %s: continue   Esc / %s: back" %
		[controller_name(setup.main_controller), Gamepads.button_name(JOY_BUTTON_A),
		Gamepads.button_name(JOY_BUTTON_B)], 15))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	buttons.add_child(_button(UiTheme.back_text(), func(): cancelled.emit()))
	buttons.add_child(_button("Continue", show_characters))
	_content.add_child(buttons)


## The emblem of a controller (art/icons/menu/): the keyboard, a gamepad, or
## the AI for VersusSetup.NOBODY.
static func controller_emblem(c: int) -> StringName:
	if c == VersusSetup.NOBODY:
		return &"ai"
	return &"ctl_keyboard" if c == InputBindings.KEYBOARD_CONTROLLER else &"ctl_gamepad"


## A controller's emblem chip, in the frame of the game's other icons.
static func controller_chip(c: int, side := 40) -> ItemIcon:
	var chip := ItemIcon.new()
	chip.custom_minimum_size = Vector2(side, side)
	chip.set_emblem(ItemIcons.menu_texture(controller_emblem(c)))
	chip.set_meta(&"emblem", controller_emblem(c))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return chip


func _build_characters() -> void:
	# A phone's boosted text needs the height: the tiles and chips say it there.
	if not UiTheme.small_screen():
		_content.add_child(_centered("Choose your fighter. %s also picks for the AI." %
			controller_name(setup.main_controller), 18))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", PHONE_SIDE_GAP if UiTheme.small_screen() else 24)
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(columns)
	for side in VersusSetup.SIDES:
		columns.add_child(_side_column(side))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(_button(UiTheme.back_text(), func():
		if setup.back(setup.main_controller):
			show_sides()
		else:
			_rebuild()))
	_content.add_child(buttons)


# --- The tile grid ---

func _tile_side() -> int:
	return PHONE_TILE if UiTheme.small_screen() else TILE


## How many presets come before the saved characters.
func _preset_count() -> int:
	return presets.size() - character_archetypes.size()


## Where every tile sits: {index, row, col}. The saved characters fill row 0
## (when there are any), then each archetype (the first word of a preset's
## name, in the order they first appear) has a column of its presets.
func cells() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var first := 0
	var n := _preset_count()
	if not character_archetypes.is_empty():
		for k in character_archetypes.size():
			out.append({"index": n + k, "row": 0, "col": k})
		first = 1
	var keys: Array[String] = []
	var depth := {}
	for i in n:
		var key := presets[i].display_name.get_slice(" ", 0)
		if key not in keys:
			keys.append(key)
		var r: int = depth.get(key, 0)
		depth[key] = r + 1
		out.append({"index": i, "row": first + r, "col": keys.find(key)})
	return out


## The grid's columns: one per archetype, or more if the saved characters need them.
func _columns(all: Array[Dictionary]) -> int:
	var most := 1
	for cell in all:
		most = maxi(most, cell.col + 1)
	return most


## Moves a controller's cursor one tile (dx across, dy down), wrapping; up and
## down keep the column, or take the nearest one in a shorter row.
func _step(c: int, dx: int, dy: int) -> void:
	var side := setup.active_side(c)
	if side == VersusSetup.NO_SIDE:
		return
	var all := cells()
	var here: Dictionary = {}
	for cell in all:
		if cell.index == setup.pick[side]:
			here = cell
	if here.is_empty():
		setup.set_cursor(c, all[0].index)
		return
	var target: Dictionary = here
	if dx != 0:
		var row: Array[Dictionary] = []
		for cell in all:
			if cell.row == here.row:
				row.append(cell)
		row.sort_custom(func(a, b): return a.col < b.col)
		target = row[wrapi(row.find(here) + dx, 0, row.size())]
	elif dy != 0:
		var rows: Array[int] = []
		for cell in all:
			if cell.row not in rows:
				rows.append(cell.row)
		rows.sort()
		var to: int = rows[wrapi(rows.find(here.row) + dy, 0, rows.size())]
		var best := 1 << 20
		for cell in all:
			if cell.row == to and absi(cell.col - here.col) < best:
				best = absi(cell.col - here.col)
				target = cell
	setup.set_cursor(c, target.index)


func _side_column(side: int) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(PHONE_SIDE_WIDTH if UiTheme.small_screen() else SIDE_WIDTH, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	box.add_child(column)
	var c := setup.controller_on(side)

	# Header: the controller's chip, the side and who plays it, and its state.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)
	header.add_child(controller_chip(c))
	var title := Label.new()
	title.text = "P%d" % (side + 1)
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	header.add_child(title)
	var who := Label.new()
	who.text = "AI" if c == VersusSetup.NOBODY else controller_name(c)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.clip_text = true
	header.add_child(who)
	var choosing := VersusSetup.NOBODY
	for controller in setup.controllers:
		if setup.active_side(controller) == side:
			choosing = controller
	var state := Label.new()
	if setup.locked[side]:
		state.text = "Ready"
		state.add_theme_color_override("font_color", STYLE.grace)
	elif choosing != VersusSetup.NOBODY:
		state.text = "Choosing"
	else:
		state.text = "Waiting"
		state.add_theme_color_override("font_color", Color(STYLE.bone, 0.6))
	header.add_child(state)
	# A gamepad player picks their gamepad preset here (LB / RB).
	if c >= 0:
		var label := "< %s >" % InputBindings.preset_label(setup.controls[side])
		var controls := _button(label if UiTheme.small_screen() else "Controls:  " + label, func():
			setup.cycle_controls(c, 1)
			_rebuild())
		controls.custom_minimum_size = Vector2(0 if UiTheme.small_screen() else 200, 40)
		controls.tooltip_text = "Gamepad controls (LB / RB)"
		controls.disabled = setup.locked[side]
		header.add_child(controls)

	var all := cells()
	var columns := _columns(all)
	var rows := {}
	for cell in all:
		if not rows.has(cell.row):
			rows[cell.row] = {}
		rows[cell.row][cell.col] = cell.index
	var keys: Array = rows.keys()
	keys.sort()
	var grids: Array[GridContainer] = []
	for r in keys:
		var is_characters: bool = not character_archetypes.is_empty() and r == 0
		if r == keys[0] or (r == 1 and not character_archetypes.is_empty()):
			if not UiTheme.small_screen():
				var caption := Label.new()
				caption.text = "Your characters" if is_characters else "Presets"
				caption.add_theme_font_size_override("font_size", 14)
				caption.add_theme_color_override("font_color", Color(STYLE.bone, 0.7))
				column.add_child(caption)
			var grid := GridContainer.new()
			grid.columns = columns
			var gap_px := PHONE_TILE_GAP if UiTheme.small_screen() else TILE_GAP
			grid.add_theme_constant_override("h_separation", gap_px)
			grid.add_theme_constant_override("v_separation", gap_px)
			column.add_child(grid)
			grids.append(grid)
		for col in columns:
			if rows[r].has(col):
				grids[-1].add_child(_tile(side, rows[r][col]))
			else:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(_tile_side(), _tile_side())
				grids[-1].add_child(gap)
	column.add_child(_card(presets[setup.pick[side]], setup.pick[side] >= _preset_count()))
	return box


## A preset's tile on a side: its main hand's icon (a saved character's carries
## its archetype's badge), the cursor's gold ring, a check on the side's pick.
func _tile(side: int, i: int) -> ItemTile:
	var p := presets[i]
	var tile := ItemTile.of(p.main_hand(), 0, p.display_name, _tile_side())
	# Controllers steer this screen themselves: the tiles never take focus.
	tile.focus_mode = Control.FOCUS_NONE
	for link in tile.mouse_entered.get_connections():
		tile.mouse_entered.disconnect(link.callable)
	tile.set_meta(&"preset", i)
	var n := _preset_count()
	if i >= n:
		var archetype := ARCHETYPES.find(character_archetypes[i - n])
		if archetype:
			# A disc ringed in the archetype's stat colours, its weapon inside (reads at a glance, 2026-11-12).
			var badge := ArchetypeBadge.new()
			badge.name = "Badge"
			var b := roundf(_tile_side() * BADGE_SHARE)
			badge.custom_minimum_size = Vector2(b, b)
			tile.add_child(badge)
			badge.position = Vector2(_tile_side() - b + 4, _tile_side() - b + 4)
			badge.size = Vector2(b, b)
			badge.archetype = archetype
	var picked: bool = setup.pick[side] == i
	if setup.locked[side]:
		tile.icon_view.equipped = picked
		if not picked:
			tile.modulate = Color(1, 1, 1, 0.4)
	elif picked:
		var ring := Control.new()
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.draw.connect(func(): FocusRing.draw_on(ring, Rect2(Vector2.ZERO, ring.size)))
		tile.add_child(ring)
	tile.pressed.connect(func():
		setup.choose(side, i)
		if setup.all_locked():
			finished.emit()
		else:
			_rebuild())
	return tile


## The card of the tile under a side's cursor: its name and level, its weapons
## and Skills as icons, and what its stats give.
func _card(p: FighterStats, is_character: bool) -> Control:
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	var name_row := HBoxContainer.new()
	card.add_child(name_row)
	var title := Label.new()
	title.text = p.display_name
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	name_row.add_child(title)
	var level := Label.new()
	level.text = "Level %d" % p.level + ("  ·  your character" if is_character and not UiTheme.small_screen() else "")
	level.add_theme_color_override("font_color", STYLE.grace_pale)
	name_row.add_child(level)
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 4)
	card.add_child(icons)
	for w in [p.main_hand(), p.off_hand]:
		if w:
			icons.add_child(_card_icon(w.display_name, func(v: ItemIcon): v.set_item(w)))
	var skills: Array[ActionData] = []
	skills.append_array(p.specials_of())
	skills.append_array(p.supers_of())
	if not skills.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(10, 0)
		icons.add_child(gap)
	for a in skills:
		if a:
			icons.add_child(_card_icon(a.display_name, func(v: ItemIcon): v.set_skill(a)))
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	var totals := Label.new()
	totals.text = "Health %d   Mana %d   Stamina %d" % [rules.max_health(p), rules.max_mana(p), rules.max_stamina(p)]
	totals.add_theme_font_size_override("font_size", 15)
	card.add_child(totals)
	return card


func _card_icon(tip: String, show: Callable) -> ItemIcon:
	var v := ItemIcon.new()
	v.custom_minimum_size = Vector2(CARD_ICON, CARD_ICON)
	v.tooltip_text = tip
	show.call(v)
	return v


## "Wand + Catalyst".
static func loadout_name(p: FighterStats) -> String:
	var hands := PackedStringArray()
	for w in [p.main_hand(), p.off_hand]:
		if w:
			hands.append(w.display_name)
	return " + ".join(hands) if not hands.is_empty() else "Fists"


func _centered(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	return l


## A button for mouse and touch: controllers steer the screen themselves, so
## it never takes focus.
func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(180, 44)
	b.pressed.connect(on_press)
	return b
