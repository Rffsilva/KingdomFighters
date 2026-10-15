extends CanvasLayer
## The tutorial's menu. Esc or the gamepad's Menu button opens and closes it;
## the game is paused while it's open. Resume, Show me (the step's demo),
## Restart the step, the previous and next lesson, every lesson by chapter
## (finished ones ticked) and back to the main menu.
## On a gamepad: D-pad or left stick to move, A to pick, B to close.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const Tutorial := preload("res://scripts/game/tutorial.gd")
const MAIN_MENU := "res://scenes/main_menu.tscn"

var tutorial: Tutorial

var _panel: Control
var _resume: Button
var _show_me: Button
var _lessons: VBoxContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputBindings.add_gamepad_ui_buttons()
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_panel.visible = true
	get_tree().paused = true
	tutorial.touch.release_all()
	tutorial.touch.visible = false
	_resume.text = "Resume  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_START)
	_show_me.disabled = not tutorial.has_demo()
	_fill_lessons()
	_resume.grab_focus()


func close() -> void:
	_panel.visible = false
	get_tree().paused = false
	# Inputs still held from the menu (e.g. A on "Resume") don't count as new
	# presses in the game.
	tutorial.bindings.poll()
	tutorial.touch.visible = tutorial.touch.wants_visible()


func _input(event: InputEvent) -> void:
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
	var box := PanelContainer.new()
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
	row.add_child(actions)
	var title := Label.new()
	title.text = "Tutorial"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 34)
	actions.add_child(title)
	_resume = _button(actions, "Resume", close)
	_show_me = _button(actions, "Show me", func():
		close()
		tutorial.play_demo())
	_button(actions, "Restart this step", func():
		close()
		tutorial.start_step(tutorial.step_index))
	_button(actions, "Previous lesson", func():
		close()
		tutorial.start_lesson(tutorial.lesson_index - 1))
	_button(actions, "Next lesson", func():
		close()
		tutorial.start_lesson(tutorial.lesson_index + 1))
	_button(actions, "Main menu", func():
		get_tree().paused = false
		get_tree().change_scene_to_file(MAIN_MENU))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var heading := Label.new()
	heading.text = "Lessons"
	heading.theme_type_variation = &"TitleLabel"
	heading.add_theme_font_size_override("font_size", 24)
	right.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_lessons = VBoxContainer.new()
	_lessons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lessons.add_theme_constant_override("separation", 4)
	scroll.add_child(_lessons)


func _button(parent: Container, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## Every lesson by chapter: a tick on finished ones, the current one marked.
func _fill_lessons() -> void:
	for child in _lessons.get_children():
		child.queue_free()
	var chapter := ""
	var lessons := Tutorial.COURSE.lessons
	for k in lessons.size():
		var l: LessonData = lessons[k]
		if l.chapter != chapter:
			chapter = l.chapter
			var label := Label.new()
			label.text = chapter
			label.add_theme_color_override("font_color", STYLE.grace)
			label.add_theme_font_size_override("font_size", 16)
			_lessons.add_child(label)
		var b := Button.new()
		b.text = "%s %d. %s" % ["✓" if tutorial.is_completed(k) else "   ", k + 1, l.title]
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
