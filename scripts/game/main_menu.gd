extends Control
## The title screen the game opens on: Tutorial, Training Room, Versus,
## Online Versus, Settings and What is Kingdom Fighters? (a short pitch, then the longer
## description, from ABOUT_PITCH and ABOUT_TEXT).
## Settings rebinds the controls (ControlsPage). The controller that starts
## Versus becomes its main controller.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ControlsPage := preload("res://scripts/game/controls_page.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Versus := preload("res://scripts/game/versus.gd")
const OnlineVersus := preload("res://scripts/game/online_versus.gd")
const TUTORIAL := "res://scenes/tutorial.tscn"
const TRAINING_ROOM := "res://scenes/training_room.tscn"
const VERSUS := "res://scenes/versus.tscn"
const ONLINE_VERSUS := "res://scenes/online_versus.tscn"

const ABOUT_PITCH := "Raise a family of fighters, send them out from your castle and watch each one grow from a blank shell into a legend. Punishing, deliberate combat with the frame data of a fighting game, roguelike Skill drafts, solo or with friends."
const ABOUT_TEXT := """[b]A family, not a single hero[/b]
You name a family of fighters, a dynasty of warriors passing their craft down the generations. Every member starts at level 1 as a blank shell and grows to their peak at level 30. Their stats, their weapons and the Skills they draft make each one different, and older members can mentor the young.

[b]Combat[/b]
Every attack, parry, dodge and spell is an action with startup, active and recovery frames, like in a fighting game. Read your opponent, punish their mistakes and chain light, medium and heavy attacks into Specials. Fights are seen from above at a steep isometric angle, like a classic dungeon-crawling action RPG.

[b]Skills[/b]
Specials cost Mana and Stamina. Supers spend one bar of the Super gauge, Ultimates spend all three. On a run, Skills are offered at random, weighted by your stats, so no two builds are alike.

[b]A soft class system[/b]
Seven stats and dozens of weapon families shape ten archetypes, from the Barbarian and the Wizard to the Fencer, the Cleric and the Monk. Nothing locks you in: mix weapons, armor and Skills as your stats allow.

[b]Castle and missions[/b]
From your castle you equip and prepare, then head out into dungeons and battles across a medieval kingdom touched by magic. There is no loot on the floor: the rewards wait in a chest at the end, one per player.

[b]Death and difficulty[/b]
On Easy a death only costs time. On Medium you leave your gear behind and must win the next run to get it back. On Hardcore the fighter is gone for good.

[b]Play together[/b]
Go on missions alone or with friends, on one screen or online. Today you can learn the combat step by step in the Tutorial, try it in the Training Room, fight the AI or a friend in Versus, and challenge someone over the internet in Online Versus."""

## An invite link (?room=CODE) opens Online Versus once, on the first menu.
static var _invite_checked := false

var bindings := InputBindings.new()

var _main: Control
var _settings: Control
var _about: Control
var _about_back: Button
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
	_about = _build_about()
	add_child(_about)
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
	if _about.visible and event.is_action_pressed("ui_cancel"):
		_show_main()
		get_viewport().set_input_as_handled()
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

	_first_button = _menu_button(column, "Tutorial",
		func(): get_tree().change_scene_to_file(TUTORIAL))
	_menu_button(column, "Training Room",
		func(): get_tree().change_scene_to_file(TRAINING_ROOM))
	_menu_button(column, "Versus", func():
		Versus.main_controller = _last_controller
		get_tree().change_scene_to_file(VERSUS))
	_menu_button(column, "Online Versus", _open_online)
	_menu_button(column, "Settings", _show_settings)
	_menu_button(column, "What is Kingdom Fighters?", _show_about)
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


## What is Kingdom Fighters?: the pitch on top, the description below it
## (scrolls on small screens).
func _build_about() -> Control:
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
	title.text = "What is Kingdom Fighters?"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	var pitch := Label.new()
	pitch.text = ABOUT_PITCH
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch.custom_minimum_size = Vector2(784, 0)
	pitch.add_theme_font_size_override("font_size", 20)
	pitch.add_theme_color_override("font_color", STYLE.grace)
	column.add_child(pitch)
	# A scroll container, so touch screens can drag the text.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	column.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.text = ABOUT_TEXT
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 17)
	text.add_theme_color_override("default_color", STYLE.bone)
	scroll.add_child(text)
	_about_back = Button.new()
	_about_back.custom_minimum_size = Vector2(0, 44)
	_about_back.pressed.connect(_show_main)
	column.add_child(_about_back)
	return center


func _show_about() -> void:
	_main.visible = false
	_about.visible = true
	_about_back.text = "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B)
	_about_back.grab_focus()


func _show_main() -> void:
	_controls.cancel_capture()
	_settings.visible = false
	_about.visible = false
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
