class_name AudioSettings
extends VBoxContainer
## The Audio tab of the Settings screen: the Master, Music, Sound effects and Ambience
## volume sliders (saved by the GameSound autoload) and the button to the
## sound test.

signal sound_test_requested

var master_slider: HSlider
var music_slider: HSlider
var sfx_slider: HSlider
var ambience_slider: HSlider
var test_button: Button


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var player := SoundPlayer.instance()
	master_slider = _row("Master", player.master_volume if player else SoundPlayer.DEFAULT_MASTER,
		func(v): _apply(&"master", v))
	music_slider = _row("Music", player.music_volume if player else SoundPlayer.DEFAULT_MUSIC,
		func(v): _apply(&"music", v))
	sfx_slider = _row("Sound effects", player.sfx_volume if player else SoundPlayer.DEFAULT_SFX,
		func(v): _apply(&"sfx", v))
	ambience_slider = _row("Ambience", player.ambience_volume if player else SoundPlayer.DEFAULT_AMBIENCE,
		func(v): _apply(&"ambience", v))
	test_button = Button.new()
	test_button.text = "Sound gallery"
	test_button.pressed.connect(sound_test_requested.emit)
	add_child(test_button)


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


func _apply(which: StringName, v: float) -> void:
	var player := SoundPlayer.instance()
	if player == null:
		return
	match which:
		&"master":
			player.set_master_volume(v)
		&"music":
			player.set_music_volume(v)
		&"ambience":
			player.set_ambience_volume(v)
		_:
			player.set_sfx_volume(v)
