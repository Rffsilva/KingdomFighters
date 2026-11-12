class_name SettingsOverlay
extends CanvasLayer
## Settings over a game screen (decided 2026-10-25): a modal with the Settings
## page (volume and every control) and a Back button, for the Start menus that
## have no room for a page of their own (Tutorial, Online Versus). Esc or B
## closes it; the screen below stops reading its own Esc while `is_open`.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var _root: Control
var _page: SettingsPage
var _back: Button


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.build(STYLE)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	MenuHints.attach(_root, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(820, 600)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.text = "Settings"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(title)
	var bindings := InputBindings.new()
	bindings.load_saved()
	_page = SettingsPage.new(bindings)
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_page)
	_back = Button.new()
	_back.text = UiTheme.back_text()
	_back.pressed.connect(close)
	column.add_child(_back)
	_root.visible = false


func is_open() -> bool:
	return _root != null and _root.visible


func open() -> void:
	_root.visible = true
	SoundPlayer.window_opened()
	_page.refresh()
	_back.grab_focus()


func close() -> void:
	if not is_open():
		return
	_page.cancel_capture()
	_root.visible = false
	SoundPlayer.window_closed()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open() or _page.is_capturing():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		close()
