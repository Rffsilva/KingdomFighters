extends CanvasLayer
## The courtyard's menu, opened by Esc, the gamepad's Start or the touch Menu
## button (Kingdom mode, Online mode and the dungeon). Resume, Character (the
## weapon sets and defenses the HUD no longer shows), Settings (volume and
## every control) and a button that leaves the courtyard. Kingdom mode pauses while
## it's open; Online mode's room can't pause, so its owner keeps the
## character standing (`is_open`). Esc, Start or B closes it.

signal closed
signal leave_pressed
## Online only: leave the room and play the same character in the offline castle.
signal offline_pressed
## A Training pen setting changed (the pen starts again with it).
signal pen_changed
## The Quests button: the courtyard opens the quest log.
signal quests_pressed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var bindings: InputBindings
## Whether the game pauses while the menu is open.
var pauses := true
var _box: PanelContainer
var leave_text := "Back to Kingdom"
## When set, a button above the leave button goes offline (Online mode).
var offline_text := ""
## Returns [sim, fighters] for the Character page when the menu opens (invalid hides the button).
var info_provider := Callable()
## The Training pen page's settings; null hides the page's button.
var pen: PenOptions
## Set before the first open by a scene whose Skill bar sits at the bottom (dungeon, open world, a run):
## the hint footer would be drawn over it, so it stays hidden.
var over_skill_bar := false
var _hints: MenuHints
## Whether the Quests button shows (the courtyards; the dungeon's menu has none).
var quests_enabled := false

var _panel: Control
var _main: Control
var _controls: SettingsPage
var _controls_box: Control
var _info_box: Control
var _pen_box: Control
var _pen_scroll: ScrollContainer
var _pen_button: Button
var _quests_button: Button
var _info_page: CharacterPage
var _resume: Button
var _info_button: Button
var _title: Label
var _header: MenuHeader
## The character the header shows; the courtyards set it, null hides the strip.
var sheet: CharacterSheet


func _init(with_bindings: InputBindings, leave_label := "Back to Kingdom", pause_game := true) -> void:
	bindings = with_bindings
	leave_text = leave_label
	pauses = pause_game


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


## The window fits its buttons on the main page (round 7) and keeps the
## full height for the pages that hold more (Settings, Character, pen).
func _fit() -> void:
	if _box:
		_box.custom_minimum_size.y = 0.0 if _main.visible else 600.0


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_header.show_character(sheet)
	_info_button.visible = info_provider.is_valid()
	_pen_button.visible = pen != null
	_quests_button.visible = quests_enabled
	_panel.visible = true
	SoundPlayer.window_opened()
	if pauses:
		get_tree().paused = true
	_show_controls(false)
	_show_info(false)
	_show_pen(false)


func close() -> void:
	if not is_open():
		return
	_controls.cancel_capture()
	_panel.visible = false
	if pauses:
		get_tree().paused = false
	SoundPlayer.window_closed()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open() or _controls.is_capturing():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		if _controls_box.visible:
			_show_controls(false)
		else:
			close()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(760, 600)
	_box = box
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	_hints = MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_hints.suppressed = over_skill_bar
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "Menu"
	column.add_child(_header)
	_title = _header.title

	_main = VBoxContainer.new()
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override("separation", 12)
	column.add_child(_main)
	_resume = _button(_main, UiTheme.keyed("Resume", "Esc / %s" % Gamepads.button_name(JOY_BUTTON_START)), close)
	_info_button = _button(_main, "Character", func(): _show_info(true))
	_pen_button = _button(_main, "Training pen", func(): _show_pen(true))
	_quests_button = _button(_main, "Quests", func():
		close()
		quests_pressed.emit())
	_button(_main, "Settings", func(): _show_controls(true))
	if not offline_text.is_empty():
		_button(_main, offline_text, func():
			close()
			offline_pressed.emit())
	_button(_main, leave_text, func():
		close()
		leave_pressed.emit())

	BuildInfo.add_label(_main)

	_controls_box = VBoxContainer.new()
	_controls_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_controls_box.add_theme_constant_override("separation", 12)
	column.add_child(_controls_box)
	_controls = SettingsPage.new(bindings)
	_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_controls_box.add_child(_controls)
	_button(_controls_box, UiTheme.back_text(), func(): _show_controls(false))

	_pen_box = VBoxContainer.new()
	_pen_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pen_box.add_theme_constant_override("separation", 8)
	column.add_child(_pen_box)
	_build_pen(_pen_box)

	_info_box = VBoxContainer.new()
	_info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_box.add_theme_constant_override("separation", 12)
	column.add_child(_info_box)
	_info_page = CharacterPage.new()
	_info_box.add_child(_info_page)
	_button(_info_box, UiTheme.back_text(), func(): _show_info(false))


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## Shows the settings page (a bigger panel) or the main buttons.
func _show_controls(show: bool) -> void:
	_main.visible = not show
	_pen_box.visible = false
	_info_box.visible = false
	_controls_box.visible = show
	_title.text = "Settings" if show else "Menu"
	_fit()
	if show:
		_controls.refresh()
		var first: Control = _controls_box.get_child(_controls_box.get_child_count() - 1)
		first.grab_focus()
	else:
		_resume.grab_focus()


## Shows the Character page: the weapon sets and defenses of the fighter.
func _show_info(show: bool) -> void:
	_main.visible = not show
	_pen_box.visible = false
	_controls_box.visible = false
	_info_box.visible = show
	_title.text = "Character" if show else "Menu"
	_fit()
	if show:
		if info_provider.is_valid():
			var shown: Array = info_provider.call()
			var list: Array[FighterState] = []
			list.assign(shown[1])
			_info_page.show_fighters(shown[0], list)
		_info_page.first_focus().grab_focus()
	else:
		_resume.grab_focus()



# --- The Training pen page ---

## Rows "name  [<] value [>]" for the dummy and the character's limit tests.
func _build_pen(page: Control) -> void:
	# The rows scroll (a phone is too short for twelve), Reset and Back stay under them.
	_pen_scroll = ScrollContainer.new()
	_pen_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pen_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_pen_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	_pen_scroll.add_child(box)
	var words := Label.new()
	words.text = "Limit test the character. A change starts the pen again."
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(words)
	_pen_row(box, "Dummy", func(step): pen.behavior = PenOptions.cycle(pen.behavior, step, PenOptions.BEHAVIOR_NAMES.size()),
		func(): return PenOptions.BEHAVIOR_NAMES[pen.behavior])
	_pen_row(box, "Race", func(step): pen.race = PenOptions.cycle(pen.race, step, PenOptions.TrainingRoom.RACES.size()),
		func(): return pen.race_name())
	_pen_row(box, "Unit type", func(step): pen.unit = PenOptions.cycle(pen.unit, step, PenOptions.UNIT_COUNT),
		func(): return pen.unit_name())
	_pen_row(box, "Weapon", func(step): pen.weapon = PenOptions.cycle(pen.weapon, step, PenOptions.TrainingRoom.SOLDIER_WEAPONS.size() + 1),
		func(): return pen.weapon_name())
	_pen_row(box, "Drops", func(step): pen.drops = PenOptions.cycle(pen.drops, step, PenOptions.DROP_NAMES.size()),
		func(): return PenOptions.DROP_NAMES[pen.drops])
	_pen_row(box, "Level", func(step): pen.level = clampi(pen.level + step, 1, StatRules.new().max_level),
		func(): return "Level %d" % pen.level)
	_pen_row(box, "Stamina", func(_step): pen.infinite_stamina = not pen.infinite_stamina,
		func(): return "Infinite" if pen.infinite_stamina else "Normal")
	_pen_row(box, "Specials", func(_step): pen.infinite_specials = not pen.infinite_specials,
		func(): return "Infinite" if pen.infinite_specials else "Normal")
	_pen_row(box, "Super gauge", func(step): pen.super_mode = PenOptions.cycle(pen.super_mode, step, PenOptions.SUPER_MODE_NAMES.size()),
		func(): return PenOptions.SUPER_MODE_NAMES[pen.super_mode])
	_pen_row(box, "Frame by frame", func(_step): pen.frame_by_frame = not pen.frame_by_frame,
		func(): return "On (Step one frame)" if pen.frame_by_frame else "Off")
	_pen_row(box, "Hitboxes", func(_step): pen.show_hitboxes = not pen.show_hitboxes,
		func(): return "Shown" if pen.show_hitboxes else "Hidden")
	_button(page, "Reset the pen", func(): pen_changed.emit())
	_button(page, UiTheme.back_text(), func(): _show_pen(false))


func _pen_row(box: Control, name_: String, on_step: Callable, text: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var name_label := Label.new()
	name_label.text = name_
	name_label.custom_minimum_size = Vector2(160, 0)
	row.add_child(name_label)
	var value := Label.new()
	value.custom_minimum_size = Vector2(200, 0)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var change := func(step: int):
		on_step.call(step)
		value.text = text.call()
		pen_changed.emit()
	for side in [-1, 1]:
		var b := Button.new()
		b.text = "<" if side < 0 else ">"
		b.custom_minimum_size = Vector2(56, 44)
		b.pressed.connect(change.bind(side))
		row.add_child(b)
		if side < 0:
			row.add_child(value)
	value.text = text.call() if pen else ""
	value.set_meta("text", text)


func _show_pen(show: bool) -> void:
	_main.visible = not show
	_controls_box.visible = false
	_info_box.visible = false
	_pen_box.visible = show
	_title.text = "Training pen" if show else "Menu"
	_fit()
	if show:
		# Refresh the values (the options persist while the courtyard stays open).
		var rows := _pen_scroll.get_child(0)
		for row in rows.get_children():
			if row is HBoxContainer and pen:
				var value: Label = row.get_child(2)
				if value.has_meta("text"):
					value.text = value.get_meta("text").call()
		rows.get_child(1).get_child(1).grab_focus()
	else:
		_resume.grab_focus()
