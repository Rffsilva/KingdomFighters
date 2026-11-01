class_name CombatMaster
extends CanvasLayer
## The Combat Master (2026-11-01), the NPC in the castle courtyard who sets the
## Combat options: which kinds of attack the game fires for you in every game
## mode (`CombatOptionsPage`, the same page as the Settings' Combat options
## tab). Presets Manual, Survivor and Fully, and a checkbox per kind. Saved at
## once as the account's setting. Gamepad: D-pad or left stick, A to pick,
## B or Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const GREETING := "Fight how you like. Tell me what the game should swing for you, and what stays in your hands. Block and parry are always yours."

var page: CombatOptionsPage
## The character the header shows (the courtyard sets it before `open`).
var sheet: CharacterSheet
var _header: MenuHeader
var _panel: Control
var _close: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func open() -> void:
	_panel.visible = true
	_header.show_character(sheet)
	page.refresh()
	var first: Button = page.preset_buttons[AutoFlags.MANUAL]
	first.grab_focus()


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(660, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "The Combat Master"
	column.add_child(_header)
	var words := Label.new()
	words.text = GREETING
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_color_override("font_color", STYLE.grace)
	column.add_child(words)
	page = CombatOptionsPage.new()
	column.add_child(page)
	_close = Button.new()
	_close.text = "Done"
	_close.custom_minimum_size = Vector2(0, 44)
	_close.pressed.connect(close)
	column.add_child(_close)
