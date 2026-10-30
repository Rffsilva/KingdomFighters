class_name QuestLog
extends CanvasLayer
## The quest log (docs/design/quests.md), opened from the courtyard's menu: the
## main chain by chapter, with finished quests ticked, the current one marked
## and the side quests last. Focusing a quest shows what to do, where, how far
## along the character is and what it pays. Gamepad: D-pad or stick, B or
## Start closes. Keyboard: arrows, Esc. Touch: tap, drag to scroll.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var sheet: CharacterSheet
var ctx: QuestBook.Context

var _panel: Control
var _title: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _detail: Label
var _focus: Button
var _quests_by_button := {}


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Opens the log for `for_sheet`; `with_ctx` is what the quests read besides it.
func open(for_sheet: CharacterSheet, with_ctx: QuestBook.Context) -> void:
	sheet = for_sheet
	ctx = with_ctx
	_panel.visible = true
	_fill()


func close() -> void:
	if not _panel.visible:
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
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(900, 620)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SCROLL, MenuHints.BACK])
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(0, 330)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	_detail = Label.new()
	_detail.custom_minimum_size = Vector2(0, 140)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 16)
	column.add_child(_detail)
	var leave := Button.new()
	leave.text = "Close"
	leave.custom_minimum_size = Vector2(0, 44)
	leave.pressed.connect(close)
	column.add_child(leave)


func _fill() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_quests_by_button.clear()
	_focus = null
	var progress := QuestBook.chain_progress(sheet)
	_title.text = "Quests   %d / %d" % [progress.x, progress.y]
	var now := QuestBook.active(sheet)
	var last_chapter := ""
	for q in QuestBook.all():
		if q.chapter != last_chapter:
			last_chapter = q.chapter
			var head := Label.new()
			head.text = QuestBook.chapter_name(q.chapter)
			head.add_theme_color_override("font_color", STYLE.grace)
			head.add_theme_font_size_override("font_size", 18)
			_list.add_child(head)
		var b := Button.new()
		var mark := "✓" if QuestBook.is_done(sheet, q) else ("▶" if q == now else ("·" if QuestBook.is_accepted(sheet, q) else "○"))
		b.text = "%s  %s" % [mark, q.title]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 34)
		b.focus_entered.connect(_show.bind(q))
		b.pressed.connect(_pick.bind(q))
		_list.add_child(b)
		_quests_by_button[b] = q
		if q == now or (_focus == null and now == null and q == QuestBook.current(sheet)):
			_focus = b
	if _focus == null and _list.get_child_count() > 1:
		_focus = _list.get_child(1)
	if _focus != null:
		_focus.grab_focus.call_deferred()
		_show(_quests_by_button[_focus])


## Pressing a taken quest makes it the tracked one.
func _pick(q: QuestBook.Quest) -> void:
	if QuestBook.track(sheet, q):
		_fill()
	else:
		_show(q)


func _show(q: QuestBook.Quest) -> void:
	var lines: Array[String] = [q.title + ("   (side quest)" if q.side else "")]
	lines.append(q.text)
	if q.hint != "":
		lines.append("Where: " + q.hint)
	if QuestBook.is_done(sheet, q):
		lines.append("Done.")
	elif not QuestBook.is_accepted(sheet, q):
		lines.append("Not taken yet: ask the Helper.")
	else:
		var p := QuestBook.progress_text(sheet, q, ctx)
		lines.append("Progress: " + (p if p != "" else "not yet") + ("   (tracked)" if q == QuestBook.active(sheet) else "   (press to track)"))
	var reward := q.reward_text()
	if reward != "":
		lines.append("Reward: " + reward)
	_detail.text = "\n".join(lines)
