class_name CombatAskCard
extends CanvasLayer
## The Combat options, asked once (first-hour streamlining): after the first
## run a card offers the three presets with a line each, and says the Combat
## Master changes it any time. A pick sets the account's setting and marks the
## card as asked (AutoSettings.asked); closing it keeps Manual and also marks
## it, so it never comes back. Gamepad: A picks, Start or B closes. Keyboard:
## Enter, Esc.

signal answered(mask: int)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const GUARD_MSEC := 350
## How much the game does for you, as a picture: the hand in a ring of three arcs,
## none, two or all of them gold (art/icons/menu/auto_*.png).
const EMBLEMS := {"Manual": &"auto_manual", "Survivor": &"auto_survivor", "Fully": &"auto_fully"}
const LINES := {
	"Manual": "You press every attack yourself.",
	"Survivor": "The game swings your Combo, Unique and Specials at the nearest enemy; the Super stays yours.",
	"Fully": "The game fires every attack; you move, defend and dash.",
}

var buttons := {}
var _panel: Control
var _opened := 0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func open() -> void:
	_opened = Time.get_ticks_msec()
	_panel.visible = true
	(buttons[AutoFlags.MANUAL] as Button).grab_focus()


## Picks a preset (or, with -1, closes the card keeping the setting).
func pick(mask: int) -> void:
	if mask >= 0:
		AutoSettings.set_flags(mask)
	AutoSettings.mark_asked()
	_panel.visible = false
	answered.emit(AutoSettings.flags())


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		pick(-1)


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(660, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.text = "How do you want to fight?"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(title)
	for p in AutoFlags.PRESETS:
		var b := Button.new()
		b.text = "%s:  %s" % [p.name, LINES[p.name]]
		b.custom_minimum_size = Vector2(0, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MenuEmblem.add(b, EMBLEMS[p.name])
		var mask: int = p.mask
		b.pressed.connect(func(): _on_pick(mask))
		column.add_child(b)
		buttons[mask] = b
	var note := Label.new()
	note.text = "Change it any time: the Trainer in the courtyard, or Settings."
	note.modulate = Color(STYLE.bone, 0.75)
	column.add_child(note)


func _on_pick(mask: int) -> void:
	if Time.get_ticks_msec() - _opened < GUARD_MSEC:
		return
	pick(mask)
