class_name DisplaySettings
extends VBoxContainer
## The Display tab of the Settings screen: the options that only change how the
## game looks (`ViewSettings`): the screen shake switch and the attack timing
## overlay's checkboxes.

var shake_check: CheckButton
var timing_checks := {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	shake_check = CheckButton.new()
	shake_check.text = "Screen shake"
	shake_check.button_pressed = ViewSettings.shake_enabled()
	shake_check.toggled.connect(ViewSettings.set_screen_shake)
	add_child(shake_check)
	var timing_label := Label.new()
	timing_label.text = "Attack timing: show for"
	add_child(timing_label)
	var timing_boxes := HBoxContainer.new()
	timing_boxes.add_theme_constant_override("separation", 12)
	add_child(timing_boxes)
	for kind in ViewSettings.TIMING_NAMES:
		var box := CheckBox.new()
		box.text = ViewSettings.TIMING_NAMES[kind]
		box.button_pressed = ViewSettings.timing_mode() & kind != 0
		box.toggled.connect(func(on): ViewSettings.set_timing_kind(kind, on))
		timing_boxes.add_child(box)
		timing_checks[kind] = box
	var timing_help := Label.new()
	timing_help.text = "Shows when a melee attack hurts: its hitbox fills in orange while it starts up, is solid while it hits, and the fighter turns orange while it recovers. Pick whose attacks it draws: you, your allies, and the enemy types (Bosses, Soldiers, Fighters)."
	timing_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing_help.modulate = Color(1, 1, 1, 0.7)
	add_child(timing_help)
