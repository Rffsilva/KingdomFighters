extends CanvasLayer
## The tutorial's menu. Esc or the gamepad's Menu button opens and closes it;
## the game is paused while it's open. Resume, Show me (the step's demo),
## Restart the step, the previous and next lesson, Continue (the first lesson
## not finished), the three levels with their progress, each level's lessons
## by chapter (finished ones ticked), Reset progress and the main menu.
## On a gamepad: D-pad or left stick to move, A to pick, B to close.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const Tutorial := preload("res://scripts/game/tutorial.gd")
## Where notes typed with Send feedback are kept, one line each.
const FEEDBACK_FILE := "user://tutorial_feedback.txt"

var tutorial: Tutorial

var _panel: Control
var _resume: Button
var _show_me: Button
var _lessons: VBoxContainer
var _levels: HBoxContainer
var _reset: Button
var _feedback: Button
var _feedback_edit: LineEdit
var _back: Button
## The level whose lessons are listed.
var _level := 0
var _reset_armed := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputBindings.add_gamepad_ui_buttons()
	_settings = SettingsOverlay.new()
	add_child(_settings)
	_character = CharacterOverlay.new()
	add_child(_character)
	_build()
	_panel.visible = false


var _settings: SettingsOverlay
var _character: CharacterOverlay


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_panel.visible = true
	get_tree().paused = true
	tutorial.touch.release_all()
	tutorial.touch.visible = false
	_resume.text = UiTheme.keyed("Resume", "Esc / %s" % Gamepads.button_name(JOY_BUTTON_START))
	_show_me.disabled = not tutorial.has_demo()
	_level = tutorial.lesson().level
	_back.text = "Back to the courtyard" if tutorial.level_only >= 0 else "Main menu"
	_reset_armed = false
	_reset.text = "Reset progress"
	_feedback.text = "Send feedback"
	_fill_levels()
	_fill_lessons()
	_resume.grab_focus()


func close() -> void:
	_panel.visible = false
	get_tree().paused = false
	# Inputs still held from the menu (e.g. A on "Resume") don't count as new
	# presses in the game.
	tutorial.bindings.poll()
	tutorial.touch.visible = tutorial.touch.wants_visible()
	tutorial.refocus()


func _input(event: InputEvent) -> void:
	if _settings.is_open() or _character.is_open():
		return
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	toggle = toggle or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if toggle:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	if is_open() and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(820, 600)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	margin.add_child(row)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.custom_minimum_size = Vector2(300, 0)
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Thirteen buttons are taller than the screen: the column scrolls.
	var actions_scroll := ScrollContainer.new()
	actions_scroll.follow_focus = true
	actions_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions_scroll.custom_minimum_size = Vector2(320, 0)
	actions_scroll.add_child(actions)
	row.add_child(actions_scroll)
	var title := Label.new()
	title.text = "Tutorial"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	actions.add_child(title)
	_resume = _button(actions, "Resume", close)
	BuildInfo.add_label(actions)
	_show_me = _button(actions, "Show me", func():
		close()
		tutorial.play_demo())
	_button(actions, "Restart this step", func():
		close()
		tutorial.start_step(tutorial.step_index))
	_button(actions, "Continue", func():
		close()
		tutorial.start_lesson(tutorial.first_unfinished()))
	_button(actions, "Previous lesson", func():
		close()
		tutorial.start_lesson(tutorial.lesson_index - 1))
	_button(actions, "Next lesson", func():
		close()
		tutorial.start_lesson(tutorial.lesson_index + 1))
	_reset = _button(actions, "Reset progress", func():
		# Asks twice: the first press arms it.
		if not _reset_armed:
			_reset_armed = true
			_reset.text = "Press again to forget all"
			return
		_reset_armed = false
		_reset.text = "Reset progress"
		tutorial.reset_progress()
		_fill_levels()
		_fill_lessons())
	_feedback_edit = LineEdit.new()
	_feedback_edit.max_length = 400
	_feedback_edit.visible = false
	_feedback_edit.text_submitted.connect(_on_feedback)
	actions.add_child(_feedback_edit)
	_feedback = _button(actions, "Send feedback", func():
		TextPrompt.ask(_feedback_edit, "What was unclear or wrong in this step?"))
	_button(actions, "Character", func():
		var sim: CombatSim = tutorial.runner.sim
		_character.open(sim, [sim.fighters[0]] as Array[FighterState]))
	_button(actions, "Settings", _settings.open)
	_back = _button(actions, "Main menu", func():
		tutorial.leave())

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var heading := Label.new()
	heading.text = "Levels"
	heading.theme_type_variation = &"TitleLabel"
	heading.add_theme_font_size_override("font_size", 24)
	right.add_child(heading)
	_levels = HBoxContainer.new()
	_levels.add_theme_constant_override("separation", 6)
	right.add_child(_levels)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_lessons = VBoxContainer.new()
	_lessons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lessons.add_theme_constant_override("separation", 4)
	scroll.add_child(_lessons)


## Keeps the typed note with the lesson and step it was written on, and copies
## it so it can be pasted to the people making the game.
func _on_feedback(text: String) -> void:
	_feedback_edit.text = ""
	if text.strip_edges() == "":
		return
	var l := tutorial.lesson()
	var where := "%s, lesson %d \"%s\", step %d" % [TutorialCourse.LEVEL_NAMES[l.level],
			Tutorial.COURSE.indices_of(l.level).find(tutorial.lesson_index) + 1, l.title, tutorial.step_index + 1]
	var line := "[%s] %s: %s" % [Time.get_datetime_string_from_system(), where, text.strip_edges()]
	var file := FileAccess.open(FEEDBACK_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(FEEDBACK_FILE) else FileAccess.WRITE)
	if file:
		file.seek_end()
		file.store_line(line)
	DisplayServer.clipboard_set(line)
	_feedback.text = "Saved and copied. Thank you!"
	# Signed in, the note also reaches the makers' inbox on the server.
	var vault := VaultSync.service()
	if vault != null and vault.signed_in:
		vault.request({"op": "send_feedback", "text": text.strip_edges(),
				"where": where}, func(a: Dictionary):
			if a.get("ok", false) and is_instance_valid(_feedback):
				_feedback.text = "Sent to the makers. Thank you!")


func _button(parent: Container, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## The three levels as buttons with their progress; the picked one is marked.
func _fill_levels() -> void:
	for child in _levels.get_children():
		_levels.remove_child(child)
		child.queue_free()
	for level in TutorialCourse.LEVEL_NAMES.size():
		if tutorial.level_only >= 0 and level != tutorial.level_only:
			continue
		var p := tutorial.level_progress(level)
		var b := Button.new()
		b.text = "%s  %d/%d" % [TutorialCourse.LEVEL_NAMES[level], p.x, p.y]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		if level == _level:
			b.add_theme_color_override("font_color", STYLE.grace_pale)
		var picked := level
		b.pressed.connect(func():
			_level = picked
			_fill_levels()
			_fill_lessons())
		_levels.add_child(b)


## The picked level's lessons by chapter: a tick on finished ones, the
## current one marked.
func _fill_lessons() -> void:
	for child in _lessons.get_children():
		child.queue_free()
	var chapter := ""
	var lessons := Tutorial.COURSE.lessons
	for k in Tutorial.COURSE.indices_of(_level):
		var l: LessonData = lessons[k]
		if l.chapter != chapter:
			chapter = l.chapter
			var label := Label.new()
			label.text = chapter
			label.add_theme_color_override("font_color", STYLE.grace)
			label.add_theme_font_size_override("font_size", 16)
			_lessons.add_child(label)
		var b := Button.new()
		b.text = "%s %d. %s" % ["✓" if tutorial.is_completed(k) else "   ", Tutorial.COURSE.indices_of(_level).find(k) + 1, l.title]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		if k == tutorial.lesson_index:
			b.add_theme_color_override("font_color", STYLE.grace_pale)
			b.text += "   (now)"
		var index := k
		b.pressed.connect(func():
			close()
			tutorial.start_lesson(index))
		_lessons.add_child(b)
