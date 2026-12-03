extends Control
## The title screen the game opens on: Play (the one door: a saved sign-in goes Online, else a page
## with With friends and Solo; no server address goes solo), Battle, Settings and Info.
## Battle holds Tutorial and Training Room (Versus was removed 2026-12-03: the Duel Pit is the one 1 vs 1 door); coming back
## from one of them reopens Battle. Info has two tabs: What is Kingdom Fighters? (a
## short pitch, then the longer description, from ABOUT_PITCH and ABOUT_TEXT)
## and the Glossary of the game's mechanics (Glossary).
## Settings rebinds the controls (ControlsPage).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ControlsPage := preload("res://scripts/game/controls_page.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Glossary := preload("res://scripts/game/glossary.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The side of a menu entry's emblem, in px.
const ICON_SIZE := 40
const TUTORIAL := "res://scenes/tutorial.tscn"
const TRAINING_ROOM := "res://scenes/training_room.tscn"
const KINGDOM := "res://scenes/characters.tscn"
const SURVIVORS := "res://scenes/survivors.tscn"
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const ONLINE := "res://scenes/online.tscn"

const ABOUT_PITCH := "An online Kingdom you build with your friends. Everybody helps in their own way."
const ABOUT_TEXT := """[b]Fight together[/b]
Tank, heal or deal damage. Specials cost Mana that your hits refill. Strong Skills have cast times, and strong enemy attacks are painted on the ground before they land.

[b]Ten classes[/b]
Level 1 to 30. A death only costs the run's loot.

[b]Start[/b]
Press Play. Alone, the Kingdom tour starts by itself."""

## Where Play remembers the last door, only to set the default focus.
const DOOR_PATH := "user://front_door.cfg"
const DOOR_FRIENDS := "friends"
const DOOR_SOLO := "solo"
enum Door { ONLINE, CHOICE, SOLO }

## An invite link opens Online mode (?access= or ?join=)
## once, on the first menu.
static var _invite_checked := false
## Whether the menu opens on Battle: set when one of its entries is picked,
## so leaving that mode comes back to Battle.
static var _open_battle := false

var bindings := InputBindings.new()

var _main: Control
var _battle: Control
var _first_battle_button: Button
var _choice: Control
## The two doors of the Play page.
var _friends_button: Button
var _solo_button: Button
var _choice_back: Button
var _settings: Control
var _hints: MenuHints
var _info: Control
var _info_tabs: TabContainer
var _info_hint: Label
## The Info window's title row, margin and column: on a phone the title row hides and the margins
## and gaps shrink, so the Glossary keeps more of the height for its words (to-do sweep, 2026-11-12).
var _info_top: Control
var _info_margin: MarginContainer
var _info_column: VBoxContainer
const INFO_MARGIN := 18
const INFO_MARGIN_PHONE := 6
const INFO_GAP := 12
const INFO_GAP_PHONE := 4
var _info_back: Button
var _info_gallery: Button
## The Info screen's Glossary tab (GlossaryView).
var _glossary: GlossaryView
## The Info window: wide enough for the Glossary's list of parts beside the part.
const INFO_SIZE := Vector2(1200, 660)
## Where the sound gallery was opened from, to return there when it closes.
var _gallery_from_info := false
var _settings_page: SettingsPage
var _sound_test: SoundTest
var _first_button: Button
## The title's Quit entry (desktop builds only, null on the web).
var _quit_button: Button
var _back: Button
## The controller of the last press.
var _last_controller := InputBindings.KEYBOARD_CONTROLLER


func _ready() -> void:
	ContentPacks.the().prefetch_idle()
	SoundPlayer.music(&"title")
	DesktopShell.apply_saved()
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
	_battle = _build_battle()
	add_child(_battle)
	_choice = _build_choice()
	add_child(_choice)
	_settings = _build_settings()
	add_child(_settings)
	_sound_test = SoundTest.new()
	_sound_test.own_hints = false
	_sound_test.visible = false
	_sound_test.closed.connect(_on_sound_test_closed)
	add_child(_sound_test)
	_info = _build_info()
	add_child(_info)
	_hints = MenuHints.new()
	add_child(_hints)
	if _open_battle:
		_show_battle()
	else:
		_show_main()
	_resume_vault()
	if not _invite_checked:
		_invite_checked = true
		var access := AccountSession.page_param("access")
		var join := AccountSession.page_param("join")
		var confirm := AccountSession.page_param("confirm")
		if (access != "" or join != "" or confirm != "") and ServerEndpoint.url() != "":
			OnlineMode.pending_access = access
			OnlineMode.pending_join = join
			OnlineMode.pending_confirm = confirm
			AccountSession.clean_page_address()
			_open_battle = false
			get_tree().change_scene_to_file.call_deferred(ONLINE)
			return


## A player who signed in to the game server earlier is back on their
## account's characters and chest.
func _resume_vault() -> void:
	var url := ServerEndpoint.url()
	var vault := VaultSync.service()
	if url == "" or vault == null or vault.signed_in or DisplayServer.get_name() == "headless":
		return
	vault.resume(url, AccountSession.saved_token(url))


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_last_controller = InputBindings.controller_of(event)
	if _info.visible:
		if event.is_action_pressed("ui_cancel"):
			_show_main()
			get_viewport().set_input_as_handled()
		elif _is_tab_switch(event, JOY_BUTTON_LEFT_SHOULDER, _tab_keys(KEY_Q, [KEY_LEFT, KEY_A])):
			_switch_info_tab(-1)
			get_viewport().set_input_as_handled()
		elif _is_tab_switch(event, JOY_BUTTON_RIGHT_SHOULDER, _tab_keys(KEY_E, [KEY_RIGHT, KEY_D])):
			_switch_info_tab(1)
			get_viewport().set_input_as_handled()
	if (_battle.visible or _choice.visible) and event.is_action_pressed("ui_cancel"):
		_show_main()
		get_viewport().set_input_as_handled()
	if _settings.visible and not _sound_test.visible and event.is_action_pressed("ui_cancel") \
			and not _settings_page.is_capturing():
		_show_main()
		get_viewport().set_input_as_handled()


func _build_main() -> Control:
	var column := _menu_column(64)
	var title := column.get_child(0) as Label
	title.text = "Kingdom Fighters"
	if SurvivorSave.exists():
		_first_button = _menu_button(column, "Continue", func():
			_open_battle = false
			CharactersScreen.courtyard_slot = SurvivorSave.slot_of_saved()
			SurvivorSave.resume_next = true
			get_tree().change_scene_to_file(SURVIVORS), &"continue")
	var play := _menu_button(column, "Play", _play, &"kingdom")
	if _first_button == null:
		_first_button = play
	_menu_button(column, "Battle", _show_battle, &"battle")
	_menu_button(column, "Settings", _show_settings, &"settings")
	_menu_button(column, "Info", _show_info, &"info")
	# Quit is for the desktop builds: a browser tab has nothing to quit.
	if DesktopShell.has_quit():
		_quit_button = _menu_button(column, "Quit", func(): DesktopShell.quit(get_tree()), &"quit")
	# The footer: which release this is. It goes under the buttons: the page is a
	# CenterContainer, which centers anything added to it whatever its anchors.
	var release := BuildInfo.add_label(column)
	if DesktopShell.is_desktop():
		release.text = "%s  |  %s" % [DesktopShell.version_line(), release.text]
	return column.get_parent() as Control


## Which door Play opens: Online with a saved sign-in, the two-choice page when signed out, solo with
## no server address. `token` is the saved sign-in for `url`.
static func door_for(url: String, token: String) -> Door:
	if url == "":
		return Door.SOLO
	return Door.ONLINE if token != "" else Door.CHOICE


static func last_door(path := DOOR_PATH) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return ""
	return str(cfg.get_value("door", "last", ""))


static func remember_door(which: String, path := DOOR_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("door", "last", which)
	cfg.save(path)


func _play() -> void:
	var url := ServerEndpoint.url()
	match door_for(url, AccountSession.saved_token(url) if url != "" else ""):
		Door.ONLINE:
			_go_online(true)
		Door.CHOICE:
			_show_choice()
		_:
			_go_solo()


func _go_online(skip_single: bool) -> void:
	_open_battle = false
	OnlineMode.skip_single = skip_single
	SoundPlayer.sfx(&"ui_start")
	get_tree().change_scene_to_file(ONLINE)


func _go_solo() -> void:
	_open_battle = false
	SoundPlayer.sfx(&"ui_start")
	get_tree().change_scene_to_file(KINGDOM)


## The Play page for a signed-out player: two big tiles.
func _build_choice() -> Control:
	var column := _menu_column(48)
	(column.get_child(0) as Label).text = "Play"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if UiTheme.small_screen() else 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	_friends_button = _tile(row, "With friends", "Build a Kingdom together", &"online", func():
		remember_door(DOOR_FRIENDS)
		_go_online(false))
	_solo_button = _tile(row, "Solo", "Your own Kingdom", &"kingdom", func():
		remember_door(DOOR_SOLO)
		_go_solo())
	_choice_back = _menu_button(column, UiTheme.back_text(), _show_main, &"back")
	column.get_parent().visible = false
	return column.get_parent()


## A big tile: an emblem over a name and one short line.
func _tile(row: HBoxContainer, title: String, line: String, icon: StringName, on_press: Callable) -> Button:
	var small := UiTheme.small_screen()
	var b := Button.new()
	b.custom_minimum_size = Vector2(250, 150) if small else Vector2(300, 230)
	b.pressed.connect(on_press)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4 if small else 10)
	b.add_child(box)
	var size := 56 if small else 96
	var chip := ItemIcon.new()
	chip.custom_minimum_size = Vector2(size, size)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chip)
	chip.set_emblem(ItemIcons.menu_texture(icon))
	for text in [title, line]:
		var l := Label.new()
		l.text = text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 24 if text == title else 15)
		box.add_child(l)
	row.add_child(b)
	return b


## Battle: the fighting modes.
func _build_battle() -> Control:
	var column := _menu_column(48)
	(column.get_child(0) as Label).text = "Battle"
	_first_battle_button = _menu_button(column, "Tutorial", func(): _open_mode(TUTORIAL), &"tutorial")
	_menu_button(column, "Training Room", func(): _open_mode(TRAINING_ROOM), &"training")
	_menu_button(column, UiTheme.back_text(), _show_main, &"back")
	return column.get_parent()


## A centered column of menu buttons under a title label (its first child).
func _menu_column(title_size: int) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8 if UiTheme.small_screen() else 18)
	center.add_child(column)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", mini(title_size, 48) if UiTheme.small_screen() else title_size)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(Control.new())
	return column


func _open_mode(scene: String) -> void:
	_open_battle = true
	get_tree().change_scene_to_file(scene)


## `icon` is the entry's emblem (art/icons/menu/, see ItemIcons.menu_texture).
func _menu_button(column: VBoxContainer, text: String, on_press: Callable, icon := &"") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 44 if UiTheme.small_screen() else 56)
	b.add_theme_font_size_override("font_size", 22)
	if icon != &"":
		# The emblem sits in the same chip frame as the game's other icons.
		var chip := ItemIcon.new()
		chip.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		b.add_child(chip)
		chip.position = Vector2(10, (b.custom_minimum_size.y - ICON_SIZE) / 2.0)
		chip.size = Vector2(ICON_SIZE, ICON_SIZE)
		chip.set_emblem(ItemIcons.menu_texture(icon))
	b.pressed.connect(on_press)
	column.add_child(b)
	return b


func _build_settings() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	ViewFit.attach(box)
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
	title.text = "Settings"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	_settings_page = SettingsPage.new(bindings, true)
	_settings_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_page.audio.sound_test_requested.connect(_show_sound_test)
	column.add_child(_settings_page)
	Input.joy_connection_changed.connect(func(_pad, _connected): _update_back())
	_back = Button.new()
	_back.custom_minimum_size = Vector2(0, 44)
	_back.pressed.connect(_show_main)
	column.add_child(_back)
	return center


## Info: two tabs, What is Kingdom Fighters? (the pitch on top, the
## description below it) and the Glossary. Both scroll on small screens.
func _build_info() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = INFO_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	# The title and the tab hint share a row, and Sound gallery and Back share one, so the
	# Glossary has the height (round 7).
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	column.add_child(top)
	_info_top = top
	_info_margin = margin
	_info_column = column
	var title := Label.new()
	title.text = "Info"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	top.add_child(title)
	_info_hint = Label.new()
	_info_hint.add_theme_font_size_override("font_size", 14)
	_info_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_info_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_info_hint)
	_info_tabs = TabContainer.new()
	_info_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Tabs switch with LB / RB or the arrow keys, so focus stays on Back.
	_info_tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	column.add_child(_info_tabs)

	var about := VBoxContainer.new()
	about.name = "What is Kingdom Fighters?"
	about.add_theme_constant_override("separation", 12)
	_info_tabs.add_child(about)
	var pitch := Label.new()
	pitch.text = ABOUT_PITCH
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch.custom_minimum_size = Vector2(730, 0)
	pitch.add_theme_font_size_override("font_size", 20)
	pitch.add_theme_color_override("font_color", STYLE.grace)
	about.add_child(pitch)
	about.add_child(_text_page(ABOUT_TEXT))

	# The Glossary in pictures (polish round 7): parts with icons on the left, the part on the right.
	_glossary = GlossaryView.new()
	_glossary.name = "Glossary"
	_info_tabs.add_child(_glossary)
	_info_tabs.tab_changed.connect(_on_info_tab)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	column.add_child(foot)
	_info_gallery = Button.new()
	_info_gallery.custom_minimum_size = Vector2(0, 44)
	_info_gallery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_gallery.text = "Sound gallery"
	_info_gallery.pressed.connect(_show_sound_gallery)
	foot.add_child(_info_gallery)
	_info_back = Button.new()
	_info_back.custom_minimum_size = Vector2(0, 44)
	_info_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_back.pressed.connect(_show_main)
	foot.add_child(_info_back)
	return center


## A scrolling page of BBCode text (a scroll container, so touch screens can
## drag it and the right stick can scroll it).
func _text_page(bbcode: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	# A label that stops the mouse would swallow the wheel before the scroll
	# container saw it.
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	text.text = bbcode
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 17)
	text.add_theme_color_override("default_color", STYLE.bone)
	scroll.add_child(text)
	return scroll


static func _is_tab_switch(event: InputEvent, button: JoyButton, keys: Array) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == button
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode in keys
	return false


func _switch_info_tab(step: int) -> void:
	_info_tabs.current_tab = posmod(_info_tabs.current_tab + step, _info_tabs.get_tab_count())


## The keys that switch Info's tabs: Q or E always, and the arrows (and A / D) unless the
## Glossary has the focus (there they walk its list and its page).
func _tab_keys(always: Key, arrows: Array) -> Array:
	if _glossary != null and _glossary.has_focus_inside():
		return [always]
	return [always] + arrows


## A tab came up: the Glossary takes the focus on its list, the first tab gives it to Back.
func _on_info_tab(tab: int) -> void:
	if not _info.visible:
		return
	if _info_tabs.get_tab_control(tab) == _glossary:
		_glossary.focus_first()
	else:
		_info_back.grab_focus()
	_update_info_hints()


func _update_info_hints() -> void:
	var on_glossary := _info_tabs.get_current_tab_control() == _glossary
	var tabs := MenuHints.Item.new("Switch tab", "%s / %s" % [Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER),
		Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER)], "Q / E") if on_glossary else MenuHints.tabs()
	_hints.set_items([tabs, MenuHints.MOVE, MenuHints.SELECT, MenuHints.SCROLL, MenuHints.BACK] if on_glossary
		else [tabs, MenuHints.SELECT, MenuHints.BACK])


func _show_info() -> void:
	_main.visible = false
	_info.visible = true
	_info_back.text = UiTheme.back_text()
	_fit_info()
	if _info_tabs.get_current_tab_control() == _glossary:
		_glossary.focus_first()
	else:
		_info_back.grab_focus()
	_update_info_hints()


## On a phone the Info window drops its title row (the tabs say where you are, and LB / RB mean
## nothing to a finger) and tightens its margins and gaps.
func _fit_info() -> void:
	var phone := UiTheme.small_screen()
	_info_top.visible = not phone
	for side in ["left", "right", "top", "bottom"]:
		_info_margin.add_theme_constant_override("margin_" + side, INFO_MARGIN_PHONE if phone else INFO_MARGIN)
	_info_column.add_theme_constant_override("separation", INFO_GAP_PHONE if phone else INFO_GAP)


func _show_main() -> void:
	_settings_page.cancel_capture()
	_settings.visible = false
	_info.visible = false
	_battle.visible = false
	_choice.visible = false
	_main.visible = true
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT])
	_first_button.grab_focus()


func _show_choice() -> void:
	_main.visible = false
	_choice.visible = true
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	(_solo_button if last_door() == DOOR_SOLO else _friends_button).grab_focus()


func _show_battle() -> void:
	_main.visible = false
	_settings.visible = false
	_info.visible = false
	_battle.visible = true
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_first_battle_button.grab_focus()


func _show_settings() -> void:
	_main.visible = false
	_settings.visible = true
	_settings_page.refresh()
	_update_back()
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_settings_page.first_focus().grab_focus()


func _show_sound_test() -> void:
	_gallery_from_info = false
	_settings.visible = false
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_sound_test.open()


## The sound gallery (the sound test) opened from Info.
func _show_sound_gallery() -> void:
	_gallery_from_info = true
	_info.visible = false
	_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_sound_test.open()


func _on_sound_test_closed() -> void:
	if _gallery_from_info:
		_gallery_from_info = false
		_main.visible = false
		_info.visible = true
		_info_gallery.grab_focus()
	else:
		_show_settings()


func _update_back() -> void:
	_back.text = UiTheme.back_text()
