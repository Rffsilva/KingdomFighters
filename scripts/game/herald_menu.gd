class_name HeraldMenu
extends Control
## The Herald's menu in the Online yard, in both modes: always lets the player
## pick Online (join or host a server) or Offline (their own castle), whichever
## they are in now. Shown over the courtyard like the Warden's menu
## (warden_desk.gd). Gamepad: D-pad or stick, A to pick, Start closes.

signal closed
## The player picked Online or Offline.
signal online_picked
signal offline_picked

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const PANEL_SIZE := Vector2(620, 340)

var sheet: CharacterSheet
var _header: MenuHeader
var _note: Label
var _online: Button
var _offline: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = self
	_header.title.text = "The Herald"
	column.add_child(_header)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_note)
	_online = _button(column, "Online: join or host a server", func(): _pick(true))
	MenuEmblem.add(_online, &"online", false)
	_offline = _button(column, "Offline: your own castle", func(): _pick(false))
	MenuEmblem.add(_offline, &"kingdom", false)
	_button(column, UiTheme.close_text(), close)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## Opens the menu; `online` is the mode the player is in now.
func open(online: bool) -> void:
	_header.show_character(sheet)
	_note.text = ("You are in a server's castle. Stay, or go back to your own castle with the same character." if online
		else "You are in your own castle. Stay, or go online with the same character.")
	visible = true
	SoundPlayer.window_opened()
	(_offline if online else _online).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
	closed.emit()


func _pick(online: bool) -> void:
	visible = false
	if online:
		online_picked.emit()
	else:
		offline_picked.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		get_viewport().set_input_as_handled()
		close()
