class_name SettingsPage
extends VBoxContainer
## Settings inside a Start menu (decided 2026-10-25): the Music and Sound effects
## sliders above the rebinding of every control, the same as the main menu's
## Settings. The sound test stays in the main menu.

const ControlsPage := preload("res://scripts/game/controls_page.gd")

var controls: ControlsPage
var audio: AudioSettings


func _init(with_bindings: InputBindings) -> void:
	name = "Settings"
	add_theme_constant_override("separation", 12)
	audio = AudioSettings.new()
	add_child(audio)
	controls = ControlsPage.new(with_bindings)
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(controls)


func _ready() -> void:
	audio.test_button.visible = false


func refresh() -> void:
	controls.refresh()


func cancel_capture() -> void:
	controls.cancel_capture()


func is_capturing() -> bool:
	return controls.is_capturing()
