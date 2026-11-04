class_name TextPrompt
extends CanvasLayer
## A dialog to type a text field's value in. The menu keys (W, A, S, D) step
## the menu cursor, so a text field on a menu page doesn't take typing itself:
## Enter, A or a click on it opens this box, whose own field grabs focus and
## keeps every key. Enter or OK keeps the text, Esc or Cancel drops it.
## On a phone in the browser the browser's own prompt is used instead.

signal done(text: String, accepted: bool)

var _edit: LineEdit
var _dim: ColorRect


## Makes `edit` open a TextPrompt titled `title` instead of taking typing.
## `text_submitted` fires on the field after OK, as if Enter was pressed in it.
static func attach(edit: LineEdit, title: String) -> void:
	edit.editable = false
	edit.context_menu_enabled = false
	edit.gui_input.connect(func(event: InputEvent):
		var opened: bool = (event is InputEventKey and event.pressed and not event.echo
				and event.is_action_pressed("ui_accept")) \
				or (event is InputEventJoypadButton and event.pressed and event.is_action_pressed("ui_accept")) \
				or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
				or (event is InputEventScreenTouch and event.pressed)
		if opened:
			edit.accept_event()
			edit.grab_focus()
			ask(edit, title))


## Asks for new text for `edit` and puts it in when accepted.
static func ask(edit: LineEdit, title: String) -> void:
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		var typed: Variant = JavaScriptBridge.eval("window.prompt(%s, %s)" % [
				JSON.stringify(title), JSON.stringify(edit.text)], true)
		if typed is String:
			_accept(edit, typed)
		return
	var prompt := TextPrompt.new()
	edit.add_child(prompt)
	prompt.open(title, edit.text, edit.secret, edit.max_length)
	prompt.done.connect(func(text: String, accepted: bool):
		if accepted:
			_accept(edit, text)
		if edit.is_inside_tree():
			edit.grab_focus.call_deferred())


static func _accept(edit: LineEdit, text: String) -> void:
	edit.text = text.left(edit.max_length) if edit.max_length > 0 else text
	edit.text_changed.emit(edit.text)
	edit.text_submitted.emit(edit.text)


func open(title: String, text: String, secret: bool, max_length: int) -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.theme = UiTheme.build(preload("res://art/style/kingdom.tres"))
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var panel := PanelContainer.new()
	ViewFit.attach(panel)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size = Vector2(380, 0)
	margin.add_child(column)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_edit = LineEdit.new()
	_edit.text = text
	_edit.secret = secret
	_edit.max_length = max_length
	_edit.custom_minimum_size = Vector2(0, 48)
	_edit.select_all_on_focus = true
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The menu grid leaves this field's keys alone.
	_edit.set_meta("own_arrows", true)
	column.add_child(_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	for entry in [["OK", true], ["Cancel", false]]:
		var b := Button.new()
		b.text = entry[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(close.bind(entry[1]))
		row.add_child(b)
	_edit.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if _edit == null:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close(false)
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_ENTER, KEY_KP_ENTER] \
			or event is InputEventJoypadButton and event.pressed and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		close(true)


func close(accepted: bool) -> void:
	if _edit == null:
		return
	var text := _edit.text
	_edit = null
	done.emit(text, accepted)
	queue_free()
