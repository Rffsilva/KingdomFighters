class_name Helper
extends CanvasLayer
## The Helper, the NPC in the castle courtyard who teaches the tutorial one
## level at a time: Beginner, Intermediate and Advanced, each a button with
## what it covers and how many of its lessons are done. Picking one opens the
## Tutorial on that level alone; its last card comes back to the courtyard.
## A second tab, Quests, is where side quests are taken (the main chain takes
## itself, 2026-11-11), and the quests in hand can be picked to track. Each
## quest is a row of pictures (QuestRow, polish round 7): the stop it sends you
## to, its progress, its reward as chips and its state; the focused one's
## description shows under the list.
## Gamepad: D-pad or left stick, A to pick, Start closes (B does nothing on the top level). Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## The Kingdom button: the courtyard walks the player through the castle.
signal tour_requested
## A quest was taken or picked: the courtyard saves and updates its top bar.
signal quests_changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const Tutorial := preload("res://scripts/game/tutorial.gd")
const TUTORIAL := "res://scenes/tutorial.tscn"
## Height of the scrolling list of levels or quests, in pixels.
const LIST_HEIGHT := 330
## The window's width on the Quests tab (rows carry their reward chips).
const QUESTS_WIDTH := 780

var _panel: Control
var _levels: VBoxContainer
var _first: Button
var _lessons_tab: Button
var _quests_tab: Button
var _quests_page := false
## The character whose quests the Quests tab handles (null: no Quests tab).
var sheet: CharacterSheet
## What the quests read besides the sheet (the account's chest; null: an empty one).
var ctx: QuestBook.Context
var _header: MenuHeader
var _box: PanelContainer
var _intro: Label
## The focused quest's description, under the list on the Quests tab.
var _focus_line: Label
## The Kingdom tour, offered as the last button.
var tour: KingdomTour


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_panel.visible = true
	SoundPlayer.window_opened()
	_header.show_character(sheet)
	_quests_page = false
	_fill()
	_first.grab_focus()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


## Where picking a level goes instead of straight into the Tutorial, when set
## (the Online courtyard leaves its room first).
var lesson_picked: Callable


## Starts the tutorial on one level.
func teach(level: int) -> void:
	if lesson_picked.is_valid():
		lesson_picked.call(level)
	else:
		teach_now(level)


func teach_now(level: int) -> void:
	Tutorial.only_level = level
	get_tree().paused = false
	get_tree().change_scene_to_file(TUTORIAL)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		close()
		get_viewport().set_input_as_handled()
		return
	# LB / RB (or Q / E) switch between the Lessons and Quests tabs.
	var step := _tab_step(event)
	if step != 0 and _quests_tab.visible:
		var to_quests := step > 0
		if to_quests != _quests_page:
			_show_page(to_quests)
		get_viewport().set_input_as_handled()


## -1 for the previous tab's button (LB, Q), 1 for the next (RB, E), else 0.
static func _tab_step(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			return -1
		if event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			return 1
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			return -1
		if event.physical_keycode == KEY_E:
			return 1
	return 0


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	_box = box
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "The Helper"
	column.add_child(_header)
	var line := Label.new()
	line.text = "Fighting is learned a step at a time. Pick a level: I will show you each technique, one lesson after another."
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 17)
	column.add_child(line)
	_intro = line
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	column.add_child(tabs)
	_lessons_tab = Button.new()
	_lessons_tab.text = "Lessons  (%s)" % Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER)
	_lessons_tab.custom_minimum_size = Vector2(0, 40)
	_lessons_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lessons_tab.pressed.connect(_show_page.bind(false))
	tabs.add_child(_lessons_tab)
	_quests_tab = Button.new()
	_quests_tab.text = "Quests  (%s)" % Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER)
	_quests_tab.custom_minimum_size = Vector2(0, 40)
	_quests_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_tab.pressed.connect(_show_page.bind(true))
	tabs.add_child(_quests_tab)
	# The list scrolls with the focus (the quest list is long).
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	column.add_child(scroll)
	_levels = VBoxContainer.new()
	_levels.add_theme_constant_override("separation", 8)
	_levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_levels)
	_focus_line = Label.new()
	_focus_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_focus_line.custom_minimum_size = Vector2(0, 48)
	_focus_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_focus_line.add_theme_font_size_override("font_size", 16)
	_focus_line.add_theme_color_override("font_color", STYLE.grace_pale)
	_focus_line.visible = false
	column.add_child(_focus_line)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


## One button per level: its name and progress, and what it covers.
func _fill() -> void:
	for child in _levels.get_children():
		_levels.remove_child(child)
		child.queue_free()
	_first = null
	_quests_tab.visible = sheet != null
	_lessons_tab.disabled = not _quests_page
	_quests_tab.disabled = _quests_page
	_intro.visible = not _quests_page
	_focus_line.visible = _quests_page
	_box.custom_minimum_size.x = QUESTS_WIDTH if _quests_page else 620
	if _quests_page:
		_fill_quests()
		return
	for level in TutorialCourse.LEVEL_NAMES.size():
		var p := Tutorial.saved_level_progress(level)
		var b := Button.new()
		b.text = "%s   %d/%d%s\n%s" % [TutorialCourse.LEVEL_NAMES[level], p.x, p.y,
				"   ✓" if p.x == p.y else "", TutorialCourse.LEVEL_BLURBS[level]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(560, 74)
		b.add_theme_font_size_override("font_size", 16)
		var picked := level
		b.pressed.connect(func(): teach(picked))
		_levels.add_child(b)
		if _first == null:
			_first = b
	if tour != null:
		var p := tour.progress(KingdomTour.read_done())
		var k := Button.new()
		k.text = "%s   %d/%d%s\n%s" % [KingdomTour.NAME, p.x, p.y, "   ✓" if p.x == p.y else "", KingdomTour.BLURB]
		k.alignment = HORIZONTAL_ALIGNMENT_LEFT
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		k.custom_minimum_size = Vector2(560, 74)
		k.add_theme_font_size_override("font_size", 16)
		k.pressed.connect(func(): tour_requested.emit())
		_levels.add_child(k)


func _show_page(quests: bool) -> void:
	_quests_page = quests
	_fill()
	_first.grab_focus()


## The Quests tab: the side quests the Helper offers (press to take one), then
## the quests in hand, the main one first (press to track one), each under its
## chapter's name.
func _fill_quests() -> void:
	var offered := QuestBook.offered(sheet)
	var taken := QuestBook.taken(sheet)
	var with_ctx := ctx if ctx != null else QuestBook.Context.live(null)
	_focus_line.text = ""
	if not offered.is_empty():
		_section("To take")
	var chapter := ""
	for q in offered:
		chapter = _chapter(q, chapter)
		_quest_row(q, with_ctx, func():
			if QuestBook.accept(sheet, q):
				quests_changed.emit()
				_fill()
				_first.grab_focus())
	if not taken.is_empty():
		_section("In hand")
	chapter = ""
	for q in taken:
		chapter = _chapter(q, chapter)
		_quest_row(q, with_ctx, func():
			if q == QuestBook.active(sheet):
				QuestBook.untrack(sheet)
				quests_changed.emit()
				_fill()
				_first.grab_focus()
			elif QuestBook.track(sheet, q):
				quests_changed.emit()
				_fill()
				_first.grab_focus())
	if _first == null:
		var none := Label.new()
		none.text = "No quests to give right now. Every quest is done."
		_levels.add_child(none)
		_first = _lessons_tab


## A section's name ("To take", "In hand") over its rows.
func _section(text: String) -> void:
	var head := Label.new()
	head.text = text
	head.theme_type_variation = &"TitleLabel"
	head.add_theme_font_size_override("font_size", 20)
	_levels.add_child(head)


## A chapter's name over the first of its rows; returns the chapter now shown.
func _chapter(q: QuestBook.Quest, shown: String) -> String:
	if q.chapter == shown:
		return shown
	var head := Label.new()
	head.text = QuestBook.chapter_name(q.chapter)
	head.add_theme_font_size_override("font_size", 15)
	head.add_theme_color_override("font_color", STYLE.grace)
	_levels.add_child(head)
	return q.chapter


func _quest_row(q: QuestBook.Quest, with_ctx: QuestBook.Context, on_press: Callable) -> void:
	var b := QuestRow.of(q, sheet, with_ctx)
	b.pressed.connect(on_press)
	b.focus_entered.connect(_describe.bind(q))
	b.mouse_entered.connect(b.grab_focus)
	_levels.add_child(b)
	if _first == null:
		_first = b
		_describe(q)


## The focused quest's words: what to do, and what pressing does.
func _describe(q: QuestBook.Quest) -> void:
	var act := ""
	match QuestRow.state_of(sheet, q):
		QuestRow.State.AVAILABLE:
			act = "Take it"
		QuestRow.State.TRACKED:
			act = "Tracked: press to stop"
		_:
			act = "Press to track it"
	_focus_line.text = "%s   (%s)" % [q.text, act]
