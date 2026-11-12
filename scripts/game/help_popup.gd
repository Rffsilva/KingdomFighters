class_name HelpPopup
extends CanvasLayer
## The Glossary at the word a "?" sits next to (2026-11-02, docs/design/guidance.md):
## a box over the menu with one part of the Glossary (`GlossaryView.page`, its entries with their icons), closed
## with Esc, B, Enter, A or its Close button. Built like `TextPrompt`: its own
## layer, so the menu grid under it is out of reach while it is open.

const Glossary := preload("res://scripts/game/glossary.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const SIZE := Vector2(820, 520)

signal closed

var topic := &""
## The part's page (GlossaryView.page: entries with their icons).
var body: Control
var _close: Button


## Opens the Glossary part `id` over `opener`'s menu; focus returns to `opener` after.
static func show_topic(opener: Control, id: StringName) -> HelpPopup:
	var popup := HelpPopup.new()
	opener.add_child(popup)
	popup.open(id)
	popup.closed.connect(func():
		if opener.is_inside_tree():
			opener.grab_focus.call_deferred())
	return popup


func open(id: StringName) -> void:
	topic = id
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = UiTheme.build(STYLE)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	ViewFit.attach(panel)
	panel.custom_minimum_size = SIZE
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	column.add_child(head)
	if Glossary.TOPICS.has(id):
		var pic := TextureRect.new()
		pic.texture = GlossaryView.part_icon(id)
		pic.modulate = GlossaryView.tint_of(GlossaryView.PART_ICONS[id][1])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(36, 36)
		head.add_child(pic)
	var heading := Label.new()
	heading.theme_type_variation = &"TitleLabel"
	heading.text = "Help: %s" % Glossary.TOPICS.get(id, String(id))
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	body = GlossaryView.page(id, GlossaryView.text_size())
	scroll.add_child(body)
	_close = Button.new()
	_close.text = UiTheme.close_text("Esc / B")
	_close.custom_minimum_size = Vector2(0, 44)
	_close.pressed.connect(close)
	column.add_child(_close)
	_close.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if _close == null:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if _close == null:
		return
	_close = null
	closed.emit()
	queue_free()
