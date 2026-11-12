class_name SoundTest
extends Control
## The sound test: every music track and sound effect in a list, to listen
## to. A sound plays when it's picked (arrows, click or tap), a track on
## Enter, A or a double click. Esc, B or Back leaves.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var _list: ItemList
var _entries: Array[Dictionary] = []
var _back: Button
var _hint: Label
## Off when the screen that holds the gallery already shows its hints footer.
var own_hints := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Seen on its own (a tool, a test) the gallery still wears the game's theme.
	if theme == null:
		theme = UiTheme.build(STYLE)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(980, 640)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.text = "Sound gallery"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.text = "Pick a sound to hear it. Music plays on Enter / A or a double click; pick Stop music to end it."
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_hint)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 16)
	_style_list(_list)
	_list.item_selected.connect(_on_selected)
	_list.item_activated.connect(_on_activated)
	column.add_child(_list)
	_back = Button.new()
	_back.custom_minimum_size = Vector2(0, 44)
	_back.text = UiTheme.back_text()
	_back.pressed.connect(_close)
	column.add_child(_back)
	_fill()
	if own_hints:
		MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])


## The list in the game's own colors: dark panel, gold selection, no engine grey.
func _style_list(list: ItemList) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = STYLE.void_color.lightened(0.04)
	panel.border_color = STYLE.grace.darkened(0.45)
	panel.set_border_width_all(2)
	panel.set_content_margin_all(6)
	var picked := StyleBoxFlat.new()
	picked.bg_color = STYLE.grace.darkened(0.6)
	picked.border_color = STYLE.grace
	picked.set_border_width_all(2)
	list.add_theme_stylebox_override("panel", panel)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = STYLE.grace
	ring.set_border_width_all(2)
	list.add_theme_stylebox_override("focus", ring)
	list.add_theme_stylebox_override("selected", picked)
	list.add_theme_stylebox_override("selected_focus", picked)
	list.add_theme_color_override("font_color", STYLE.bone.darkened(0.2))
	list.add_theme_color_override("font_selected_color", STYLE.grace_pale)
	list.add_theme_color_override("font_hovered_color", STYLE.grace_pale)
	list.add_theme_color_override("guide_color", STYLE.void_color.lightened(0.15))


func open() -> void:
	visible = true
	_list.grab_focus()
	if _list.item_count > 0 and not _list.is_anything_selected():
		_list.select(0)


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _close() -> void:
	visible = false
	closed.emit()


func _fill() -> void:
	var player := SoundPlayer.instance()
	var bank: SoundBank = player.bank if player else SoundBank.load_file()
	_add_entry("Stop music", {"music": &""})
	for track in SoundPlayer.TRACKS:
		_add_entry("Music: %s" % SoundPlayer.TRACKS[track], {"music": track})
	for sound in bank.names():
		_add_entry("%-26s %.2f s" % [sound, bank.length_seconds(sound)], {"sound": sound})


func _add_entry(text: String, entry: Dictionary) -> void:
	_list.add_item(text)
	_entries.append(entry)


func _on_selected(index: int) -> void:
	var entry := _entries[index]
	if entry.has("sound"):
		SoundPlayer.sfx(entry.sound)


func _on_activated(index: int) -> void:
	var entry := _entries[index]
	var player := SoundPlayer.instance()
	if player == null or not entry.has("music"):
		return
	if entry.music == &"":
		player.stop_music()
	else:
		player.play_music(entry.music)
