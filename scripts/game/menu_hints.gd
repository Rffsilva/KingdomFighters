class_name MenuHints
extends Label
## The hints footer of the menus (decided 2026-10-25): one line at the bottom of
## a screen with the buttons that work there, in the names of the input in use:
## the pad's buttons after a pad input, the keys after a key press or a click.
## A screen picks its hints with `set_items` (a list of Items: SELECT, BACK,
## TABS...), and the footer updates itself when the player changes input.

## One hint: its words, the gamepad button and the key.
class Item:
	var words: String
	var button: String
	var key: String

	func _init(w: String, b: String, k: String) -> void:
		words = w
		button = b
		key = k


static var SELECT := Item.new("Select", "A", "Enter")
static var BACK := Item.new("Back", "B", "Esc")
static var MENU := Item.new("Menu", "Start", "Esc")
static var MOVE := Item.new("Move", "D-pad", "Arrows")


## The tab switch of a screen with tabs (LB / RB on a pad).
static func tabs() -> Item:
	return Item.new("Switch tab", "%s / %s" % [Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER),
		Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER)], "Arrows")


## The pad button's name on the pad in use (PlayStation names included).
static func _button(item: Item) -> String:
	match item.button:
		"A": return Gamepads.button_name(JOY_BUTTON_A)
		"B": return Gamepads.button_name(JOY_BUTTON_B)
		"Start": return Gamepads.button_name(JOY_BUTTON_START)
	return item.button


## The line for `items`: "A Select   B Back" on a pad, "Enter Select   Esc Back" on keys.
static func text_for(items: Array, pad: bool) -> String:
	var parts := PackedStringArray()
	for item in items:
		parts.append("%s  %s" % [_button(item) if pad else item.key, item.words])
	return "      ".join(parts)


## Adds a footer with `list` to `parent` and returns it.
static func attach(parent: Node, list: Array) -> MenuHints:
	var hints := MenuHints.new()
	hints.set_items(list)
	parent.add_child(hints)
	return hints


var items: Array = []
var _pad := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -26
	offset_bottom = -4
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 15)
	modulate = Color(1, 1, 1, 0.65)
	_pad = not Input.get_connected_joypads().is_empty()


func set_items(list: Array) -> void:
	items = list
	_refresh()


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var keys := event is InputEventKey or event is InputEventMouseButton
	if (pad and not _pad) or (keys and _pad):
		_pad = pad
		_refresh()


func _refresh() -> void:
	text = text_for(items, _pad)
	visible = not items.is_empty()
