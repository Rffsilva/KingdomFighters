extends Control
## The title screen the game opens on: Training Room, Versus, Online Versus
## and Settings.
## Settings rebinds the controls (ControlsPage). The controller that starts
## Versus becomes its main controller.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ControlsPage := preload("res://scripts/game/controls_page.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Versus := preload("res://scripts/game/versus.gd")
const OnlineVersus := preload("res://scripts/game/online_versus.gd")
const TRAINING_ROOM := "res://scenes/training_room.tscn"
const VERSUS := "res://scenes/versus.tscn"
const ONLINE_VERSUS := "res://scenes/online_versus.tscn"

## An invite link (?room=CODE) opens Online Versus once, on the first menu.
static var _invite_checked := false

var bindings := InputBindings.new()

var _main: Control
var _settings: Control
var _controls: ControlsPage
var _first_button: Button
var _back: Button
## The controller of the last press: whoever picks Versus becomes its main
## controller.
var _last_controller := InputBindings.KEYBOARD_CONTROLLER


func _ready() -> void:
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	var background := ColorRect.new()
	background.color = STYLE.void_color
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_main = _build_main()
	add_child(_main)
	_settings = _build_settings()
	add_child(_settings)
	_show_main()
	if not _invite_checked:
		_invite_checked = true
		var code := PeerJsTransport.room_in_url()
		if code != "":
			OnlineVersus.pending_code = code
			Versus.main_controller = _last_controller
			_open_online.call_deferred()


func _open_online() -> void:
	Versus.main_controller = _last_controller
	get_tree().change_scene_to_file(ONLINE_VERSUS)


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_last_controller = InputBindings.controller_of(event)
	if _settings.visible and event.is_action_pressed("ui_cancel") and not _controls.is_capturing():
		_show_main()
		get_viewport().set_input_as_handled()


func _build_main() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)

	var title := Label.new()
	title.text = "Kingdom Fighters"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(Control.new())

	_first_button = _menu_button(column, "Training Room",
		func(): get_tree().change_scene_to_file(TRAINING_ROOM))
	_menu_button(column, "Versus", func():
		Versus.main_controller = _last_controller
		get_tree().change_scene_to_file(VERSUS))
	_menu_button(column, "Online Versus", _open_online)
	_menu_button(column, "Settings", _show_settings)
	return center


func _menu_button(column: VBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 56)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(on_press)
	column.add_child(b)
	return b


func _build_settings() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(820, 640)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var title := Label.new()
	title.text = "Settings: Controls"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	_controls = ControlsPage.new(bindings)
	_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_controls)
	Input.joy_connection_changed.connect(func(_pad, _connected): _update_back())
	_back = Button.new()
	_back.custom_minimum_size = Vector2(0, 44)
	_back.pressed.connect(_show_main)
	column.add_child(_back)
	return center


func _show_main() -> void:
	_controls.cancel_capture()
	_settings.visible = false
	_main.visible = true
	_first_button.grab_focus()


func _show_settings() -> void:
	_main.visible = false
	_settings.visible = true
	_controls.refresh()
	_update_back()
	_controls.first_button().grab_focus()


func _update_back() -> void:
	_back.text = "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B)
