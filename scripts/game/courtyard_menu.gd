extends CanvasLayer
## The courtyard's menu, opened by Esc, the gamepad's Start or the touch Menu
## button (Kingdom mode, Online mode and the dungeon). Resume, Character (the
## weapon sets and defenses the HUD no longer shows), Settings (volume and
## every control) and a button that leaves the courtyard. Kingdom mode pauses while
## it's open; Online mode's room can't pause, so its owner keeps the
## character standing (`is_open`). Esc, Start or B closes it.

signal closed
signal leave_pressed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var bindings: InputBindings
## Whether the game pauses while the menu is open.
var pauses := true
var leave_text := "Back to Kingdom"
## Returns the Character page's text when the menu opens (empty hides the button).
var info_provider := Callable()

var _panel: Control
var _main: Control
var _controls: SettingsPage
var _controls_box: Control
var _info_box: Control
var _info_label: Label
var _resume: Button
var _info_button: Button
var _title: Label


func _init(with_bindings: InputBindings, leave_label := "Back to Kingdom", pause_game := true) -> void:
	bindings = with_bindings
	leave_text = leave_label
	pauses = pause_game


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_info_button.visible = info_provider.is_valid()
	_panel.visible = true
	if pauses:
		get_tree().paused = true
	_show_controls(false)
	_show_info(false)


func close() -> void:
	if not is_open():
		return
	_controls.cancel_capture()
	_panel.visible = false
	if pauses:
		get_tree().paused = false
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
	box.custom_minimum_size = Vector2(760, 600)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_title = Label.new()
	_title.text = "Menu"
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	column.add_child(_title)

	_main = VBoxContainer.new()
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override("separation", 12)
	column.add_child(_main)
	_resume = _button(_main, "Resume  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_START), close)
	_info_button = _button(_main, "Character", func(): _show_info(true))
	_button(_main, "Settings", func(): _show_controls(true))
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
	_button(_controls_box, "Back", func(): _show_controls(false))

	_info_box = VBoxContainer.new()
	_info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_box.add_theme_constant_override("separation", 12)
	column.add_child(_info_box)
	_info_label = Label.new()
	_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_box.add_child(_info_label)
	_button(_info_box, "Back", func(): _show_info(false))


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
	_info_box.visible = false
	_controls_box.visible = show
	_title.text = "Settings" if show else "Menu"
	if show:
		_controls.refresh()
		var first: Control = _controls_box.get_child(_controls_box.get_child_count() - 1)
		first.grab_focus()
	else:
		_resume.grab_focus()


## Shows the Character page: the weapon sets and defenses of the fighter.
func _show_info(show: bool) -> void:
	_main.visible = not show
	_controls_box.visible = false
	_info_box.visible = show
	_title.text = "Character" if show else "Menu"
	if show:
		_info_label.text = info_provider.call() if info_provider.is_valid() else ""
		_info_box.get_child(_info_box.get_child_count() - 1).grab_focus()
	else:
		_resume.grab_focus()

