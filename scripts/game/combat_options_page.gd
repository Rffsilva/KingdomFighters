class_name CombatOptionsPage
extends VBoxContainer
## The Combat options (docs/design/combat-options.md): which kinds of attack
## the game fires for you, in every game mode. A button per preset (Manual,
## Survivor, Fully; Custom lights up by itself when the boxes match none) and
## a switch tile per kind (Combo, Unique, Specials, Supers). Defend
## (parry and block) and the dash can never be automated, so they have no box.
## Saved at once as the account's setting (`AutoSettings`). Used by the
## Settings tabs and the Combat Master's menu.

signal changed

const HELP := "An automated attack fires by itself at the nearest enemy. Moving, the dash, the parry and the block stay yours."

## The presets' emblems (art/icons/menu, the same as the first run's card).
const EMBLEMS := {"Manual": &"auto_manual", "Survivor": &"auto_survivor", "Fully": &"auto_fully"}
## The switches' height and text size, and the headings' (2026-11-14, Ricardo: "Why are combat options so small?").
const TILE_HEIGHT := 64
const TILE_TEXT := 20
const HEADING_TEXT := 20

var preset_buttons := {}
var custom_label: Label
var kind_checks := {}
var _syncing := false


func _init() -> void:
	name = "Combat options"
	add_theme_constant_override("separation", 10)
	add_child(_heading("Preset"))
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 10)
	add_child(presets)
	for p in AutoFlags.PRESETS:
		var b := _tile(p.name)
		MenuEmblem.add(b, EMBLEMS[p.name])
		var mask: int = p.mask
		b.pressed.connect(func(): apply_preset(mask))
		presets.add_child(b)
		preset_buttons[mask] = b
	custom_label = Label.new()
	custom_label.text = "Custom"
	custom_label.add_theme_font_size_override("font_size", TILE_TEXT)
	custom_label.custom_minimum_size = Vector2(110, TILE_HEIGHT)
	custom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	presets.add_child(custom_label)
	add_child(_heading("Automate"))
	# One lit tile per kind the game fires (a switch, like the presets above).
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 10)
	add_child(kinds)
	for kind in AutoFlags.KINDS:
		var box := _tile(AutoFlags.NAMES[kind])
		box.toggled.connect(func(on): _kind_toggled(kind, on))
		kinds.add_child(box)
		kind_checks[kind] = box
	var help := Label.new()
	help.text = HELP
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.modulate = Color(1, 1, 1, 0.7)
	add_child(help)
	refresh()


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", HEADING_TEXT)
	return label


## A big switch: lit while it is on, as wide as its share of the row.
func _tile(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, TILE_HEIGHT)
	b.add_theme_font_size_override("font_size", TILE_TEXT)
	return b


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
