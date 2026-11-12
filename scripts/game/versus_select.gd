extends CanvasLayer
## The Versus mode's two select screens, over a VersusSetup:
## - Sides: each controller (keyboard and touch, every gamepad) moves left to
##   P1 or right to P2. Sides left empty are played by the AI. The main
##   controller sets the round wins that take the match (up / down).
## - Characters: each side picks one of the presets. A controller picks for
##   its own side; the main controller then picks for the AI sides. Left /
##   right picks the weapon set the side starts each round with, and a
##   gamepad player switches their gamepad controls with LB / RB.
## Every controller steers its own choices with its own inputs (arrows or the
## move keys, D-pad or stick; confirm Enter / A; back Esc / B), so the menu
## doesn't use Godot's focus. Mouse and touch can click everything.

signal finished
signal cancelled

enum Screen { SIDES, CHARACTERS }

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TrainingMenu := preload("res://scripts/game/training_menu.gd")
## Menu commands by Godot UI action.
const UI_ACTIONS := ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_cancel"]
## Keyboard move actions that also steer the menu.
const MOVE_ACTIONS := {"move_left": "ui_left", "move_right": "ui_right", "move_up": "ui_up",
	"move_down": "ui_down"}
## How far a stick must go to count as a menu step.
const STICK_STEP := 0.5

var setup: VersusSetup
var presets: Array[FighterStats] = []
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
				setup.move_cursor(c, -1)
			"ui_down":
				setup.move_cursor(c, 1)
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
	title.add_theme_font_size_override("font_size", 44)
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
		var who := ""
		if column != VersusSetup.NO_SIDE:
			who = "AI" if setup.is_ai(column) else "Player"
		grid.add_child(_centered(who, 16))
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


func _build_characters() -> void:
	_content.add_child(_centered("Choose your fighter. %s also picks for the AI." %
		controller_name(setup.main_controller), 18))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	_content.add_child(columns)
	for side in VersusSetup.SIDES:
		columns.add_child(_side_column(side))
	_content.add_child(_centered("Up / down: choose   Left / right: starting weapon set   LB / RB: gamepad controls   Enter / %s: pick   Esc / %s: back" %
		[Gamepads.button_name(JOY_BUTTON_A), Gamepads.button_name(JOY_BUTTON_B)], 15))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(_button(UiTheme.back_text(), func():
		if setup.back(setup.main_controller):
			show_sides()
		else:
			_rebuild()))
	_content.add_child(buttons)


func _side_column(side: int) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(500, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	box.add_child(column)
	var c := setup.controller_on(side)
	var header := Label.new()
	header.text = "P%d  %s" % [side + 1, "AI" if c == VersusSetup.NOBODY else controller_name(c)]
	header.theme_type_variation = &"TitleLabel"
	header.add_theme_font_size_override("font_size", 24)
	column.add_child(header)

	var state := "Ready: %s  (Back / Esc takes it back)" % presets[setup.pick[side]].display_name
	if not setup.locked[side]:
		state = "Waiting for %s" % controller_name(setup.main_controller)
		for controller in setup.controllers:
			if setup.active_side(controller) == side:
				state = "%s is choosing" % controller_name(controller)
	var status := Label.new()
	status.text = state
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(200, 0)
	status.add_theme_color_override("font_color", STYLE.grace_pale if setup.locked[side] else STYLE.bone)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var status_row := HBoxContainer.new()
	status_row.add_child(status)
	# A gamepad player picks their gamepad preset here (left / right).
	if c >= 0:
		var controls := _button("Controls:  < %s >" % InputBindings.preset_label(setup.controls[side]), func():
			setup.cycle_controls(c, 1)
			_rebuild())
		controls.custom_minimum_size = Vector2(200, 44)
		controls.disabled = setup.locked[side]
		status_row.add_child(controls)
	column.add_child(status_row)

	# Five columns, so every archetype's preset fits on screen.
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	for i in presets.size():
		var b := _button("", func():
			setup.choose(side, i)
			if setup.all_locked():
				finished.emit()
			else:
				_rebuild())
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Long names are cut so two columns of five always fit the screen.
		b.clip_text = true
		b.icon = ItemIcons.texture(presets[i].main_hand())
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 36)
		b.tooltip_text = presets[i].display_name
		b.toggle_mode = true
		b.button_pressed = setup.pick[side] == i
		b.disabled = setup.locked[side]
		grid.add_child(b)
	var summary := Label.new()
	summary.text = "%s\n%s" % [presets[setup.pick[side]].display_name,
		TrainingMenu.preset_summary(presets[setup.pick[side]], false)]
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD
	summary.custom_minimum_size = Vector2(470, 0)
	summary.add_theme_font_size_override("font_size", 14)
	column.add_child(summary)
	return box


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
