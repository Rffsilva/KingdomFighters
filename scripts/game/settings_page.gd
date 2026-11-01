class_name SettingsPage
extends TabContainer
## Settings, in tabs (2026-11-01): Audio (Music and Sound effects, and the
## sound gallery where the main menu has room for it), Display (screen shake,
## attack timing), Controls (the rebinding of every control) and Combat
## options (what the game attacks for you, `CombatOptionsPage`). One page for
## the main menu's Settings and every Start menu. LB / RB switch tabs.

const ControlsPage := preload("res://scripts/game/controls_page.gd")

var audio: AudioSettings
var display: DisplaySettings
var controls: ControlsPage
var combat: CombatOptionsPage
var _show_sound_test: bool


func _init(with_bindings: InputBindings, sound_test := false) -> void:
	name = "Settings"
	_show_sound_test = sound_test
	# The tab bar takes no focus: LB / RB (or a click) switch tabs.
	get_tab_bar().focus_mode = Control.FOCUS_NONE
	audio = AudioSettings.new()
	audio.name = "Audio"
	add_child(audio)
	display = DisplaySettings.new()
	display.name = "Display"
	add_child(display)
	controls = ControlsPage.new(with_bindings)
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(controls)
	combat = CombatOptionsPage.new()
	add_child(combat)


func _ready() -> void:
	audio.test_button.visible = _show_sound_test


## The control that takes the focus when the page opens.
func first_focus() -> Control:
	return audio.music_slider


func refresh() -> void:
	controls.refresh()
	combat.refresh()


func cancel_capture() -> void:
	controls.cancel_capture()


func is_capturing() -> bool:
	return controls.is_capturing()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_capturing():
		return
	if event is InputEventJoypadButton and event.pressed:
		var step := 0
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
		if step != 0:
			current_tab = posmod(current_tab + step, get_tab_count())
			get_viewport().set_input_as_handled()
