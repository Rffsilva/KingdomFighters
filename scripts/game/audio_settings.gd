class_name AudioSettings
extends VBoxContainer
## The Music and Sound effects volume sliders of the Settings screen (saved
## by the GameSound autoload), and the button to the sound test.

signal sound_test_requested

var music_slider: HSlider
var sfx_slider: HSlider
var shake_check: CheckButton
var timing_option: OptionButton
var test_button: Button


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var player := SoundPlayer.instance()
	music_slider = _row("Music", player.music_volume if player else SoundPlayer.DEFAULT_MUSIC,
		func(v): _apply(true, v))
	sfx_slider = _row("Sound effects", player.sfx_volume if player else SoundPlayer.DEFAULT_SFX,
		func(v): _apply(false, v))
	# Screen shake and the sound test share a row, to leave room for the controls.
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 12)
	add_child(toggles)
	shake_check = CheckButton.new()
	shake_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_check.text = "Screen shake"
	shake_check.button_pressed = ViewSettings.shake_enabled()
	shake_check.toggled.connect(ViewSettings.set_screen_shake)
	toggles.add_child(shake_check)
	var timing_row := HBoxContainer.new()
	timing_row.add_theme_constant_override("separation", 12)
	add_child(timing_row)
	var timing_label := Label.new()
	timing_label.text = "Attack timing"
	timing_label.custom_minimum_size = Vector2(170, 0)
	timing_row.add_child(timing_label)
	timing_option = OptionButton.new()
	timing_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in ViewSettings.TIMING_NAMES:
		timing_option.add_item(name)
	timing_option.select(ViewSettings.timing_mode())
	timing_option.item_selected.connect(func(index): ViewSettings.set_timing_overlay(index))
	timing_row.add_child(timing_option)
	var timing_help := Label.new()
	timing_help.text = "Shows when a melee attack hurts: its hitbox fills in orange while it starts up, is solid while it hits, and the fighter turns orange while it recovers. Mine only draws your own; Everyone also draws allies and enemies."
	timing_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing_help.modulate = Color(1, 1, 1, 0.7)
	add_child(timing_help)
	test_button = Button.new()
	test_button.text = "Sound gallery"
	test_button.pressed.connect(sound_test_requested.emit)
	toggles.add_child(test_button)


func _row(label_text: String, value: float, on_change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	# The wheel scrolls the page, it never moves the slider under the mouse.
	slider.scrollable = false
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 28)
	# Set before it is connected, so opening Settings makes no sound.
	slider.set_value_no_signal(roundf(value * 100.0))
	var percent := Label.new()
	percent.custom_minimum_size = Vector2(56, 0)
	percent.text = "%d%%" % slider.value
	slider.value_changed.connect(func(v):
		percent.text = "%d%%" % v
		on_change.call(v / 100.0))
	row.add_child(slider)
	row.add_child(percent)
	add_child(row)
	return slider


func _apply(music: bool, v: float) -> void:
	var player := SoundPlayer.instance()
	if player == null:
		return
	if music:
		player.set_music_volume(v)
	else:
		player.set_sfx_volume(v)
