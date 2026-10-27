class_name Helper
extends CanvasLayer
## The Helper, the NPC in the castle courtyard who teaches the tutorial one
## level at a time: Beginner, Intermediate and Advanced, each a button with
## what it covers and how many of its lessons are done. Picking one opens the
## Tutorial on that level alone; its last card comes back to the courtyard.
## Gamepad: D-pad or left stick, A to pick, Start closes (B does nothing on the top level). Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## The Kingdom button: the courtyard walks the player through the castle.
signal tour_requested

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const Tutorial := preload("res://scripts/game/tutorial.gd")
const TUTORIAL := "res://scenes/tutorial.tscn"

var _panel: Control
var _levels: VBoxContainer
var _first: Button
## The Kingdom tour, offered as the last button (null in the Online courtyard).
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
	_fill()
	_first.grab_focus()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	closed.emit()


## Starts the tutorial on one level.
func teach(level: int) -> void:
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
	box.custom_minimum_size = Vector2(620, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.text = "The Helper"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(title)
	var line := Label.new()
	line.text = "Fighting is learned a step at a time. Pick a level: I will show you each technique, one lesson after another."
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 17)
	column.add_child(line)
	_levels = VBoxContainer.new()
	_levels.add_theme_constant_override("separation", 8)
	column.add_child(_levels)
	var leave := Button.new()
	leave.text = "Close"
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
