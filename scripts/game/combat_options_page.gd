class_name CombatOptionsPage
extends VBoxContainer
## The Combat options (docs/design/combat-options.md): which kinds of attack
## the game fires for you, in every game mode. A button per preset (Manual,
## Survivor, Fully; Custom lights up by itself when the boxes match none) and
## a checkbox per kind (Combo, Unique, Specials, Supers, Ultimates). Defend
## (parry and block) and the dash can never be automated, so they have no box.
## Saved at once as the account's setting (`AutoSettings`). Used by the
## Settings tabs and the Combat Master's menu.

signal changed

const HELP := "An automated kind goes off by itself at the nearest enemy in range, only while an enemy is near (a heal Skill goes off when it would heal). Pressing its button does nothing. The stick, the dash, the parry and the block always stay in your hands. Changes apply at once, in every game mode."

var preset_buttons := {}
var custom_label: Label
var kind_checks := {}
var _syncing := false


func _init() -> void:
	name = "Combat options"
	add_theme_constant_override("separation", 8)
	var presets_label := Label.new()
	presets_label.text = "Preset"
	add_child(presets_label)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 10)
	add_child(presets)
	for p in AutoFlags.PRESETS:
		var b := Button.new()
		b.text = p.name
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(130, 40)
		var mask: int = p.mask
		b.pressed.connect(func(): apply_preset(mask))
		presets.add_child(b)
		preset_buttons[mask] = b
	custom_label = Label.new()
	custom_label.text = "Custom"
	custom_label.custom_minimum_size = Vector2(130, 40)
	custom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	presets.add_child(custom_label)
	var kinds_label := Label.new()
	kinds_label.text = "Automate"
	add_child(kinds_label)
	for kind in AutoFlags.KINDS:
		var box := CheckBox.new()
		box.text = AutoFlags.NAMES[kind]
		box.toggled.connect(func(on): _kind_toggled(kind, on))
		add_child(box)
		kind_checks[kind] = box
	var help := Label.new()
	help.text = HELP
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.modulate = Color(1, 1, 1, 0.7)
	add_child(help)
	refresh()


## Shows the saved setting.
func refresh() -> void:
	_syncing = true
	var mask := AutoSettings.flags()
	for kind in kind_checks:
		kind_checks[kind].button_pressed = mask & kind != 0
	var preset := AutoFlags.preset_name(mask)
	for m in preset_buttons:
		preset_buttons[m].button_pressed = AutoFlags.preset_name(m) == preset
	custom_label.modulate = Color(1, 1, 1, 1.0 if preset == "Custom" else 0.3)
	_syncing = false


func apply_preset(mask: int) -> void:
	AutoSettings.set_flags(mask)
	refresh()
	changed.emit()


func _kind_toggled(kind: int, on: bool) -> void:
	if _syncing:
		return
	AutoSettings.set_kind(kind, on)
	refresh()
	changed.emit()
