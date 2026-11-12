class_name TimelineManager
extends CanvasLayer
## The Timeline Manager (2026-11-07, Ricardo): the courtyard NPC by the Open World gate who rewinds the Open World's
## areas for a character (rules in WorldTimeline). Every outing is a new map, but a beaten field boss stays beaten:
## its yard is quiet, its chest opened and its brazier lit. Here a character turns one yard back (the hourglass: that
## boss stands again with a full chest) or a whole region (the great clock: every boss of it stands again and the
## gate of the braziers shuts). Free, and nothing here is needed to play.
## Gamepad: D-pad or left stick, A to pick, Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## A rewind changed the character: the courtyard saves the roster.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The widths of a region's name, a yard tile and the great clock's button.
const REGION_WIDTH := 150
const YARD_WIDTH := 150
const CLOCK_WIDTH := 120

var sheet: CharacterSheet
## The region whose whole rewind waits for a second press (empty for none).
var pending: StringName = &""
var message := ""
var _panel: Control
var _header: MenuHeader
var _body: VBoxContainer
var _first: Control


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _panel == null:
		_build()
		_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func open(character: CharacterSheet) -> void:
	if _panel == null:
		_build()
	sheet = character
	pending = &""
	message = ""
	_panel.visible = true
	_header.show_character(sheet)
	_fill()
	if _first:
		_first.grab_focus()


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	closed.emit()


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
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(1000, 620)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "Timeline Manager"
	column.add_child(_header)
	# The rows scroll (finger, wheel, stick) instead of the whole panel shrinking
	# until its words are unreadable on a phone (round 7, 2026-11-12).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


func _line(text: String, size := 18, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	_body.add_child(l)
	return l


func _fill() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_first = null
	_line("Out there every road is new each time you walk it. Only a fallen boss stays fallen. Turn my hourglass and one yard forgets; strike my great clock and the whole land does. The bosses stand again, their chests full, their braziers cold.")
	for region in WorldRun.REGIONS:
		_region(region)
	if message != "":
		_line(message, 18, STYLE.grace)


## One region on one row: its name and lit braziers, a tile per boss yard (the hourglass), and the great clock.
func _region(region: WorldRegion) -> void:
	var yards := WorldTimeline.yards(sheet, region)
	var lit := 0
	for y in yards:
		lit += 1 if y.beaten else 0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	var head := VBoxContainer.new()
	head.custom_minimum_size = Vector2(REGION_WIDTH, 0)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(head)
	var title := Label.new()
	title.text = region.name
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	head.add_child(title)
	var marks := Label.new()
	marks.text = "●".repeat(lit) + "○".repeat(yards.size() - lit)
	marks.add_theme_font_size_override("font_size", 18)
	marks.add_theme_color_override("font_color", STYLE.grace if lit > 0 else STYLE.bone.darkened(0.4))
	marks.tooltip_text = "Braziers lit at the outpost: %d of %d" % [lit, yards.size()]
	marks.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(marks)
	for y in yards:
		var id: StringName = y.id
		var b := Button.new()
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(YARD_WIDTH, 100)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		var name := WorldRun.boss_name(region, id)
		if y.beaten:
			b.text = "%s\n● Fallen: rewind" % name
			b.add_theme_color_override("font_color", STYLE.grace)
			b.tooltip_text = "Turn the hourglass: %s stands again with a full chest, and the brazier goes cold." % name
			b.pressed.connect(func():
				if WorldTimeline.rewind(sheet, region, id):
					message = "The sand runs back. %s stands again in %s." % [name, region.name]
					SoundPlayer.sfx(&"area_clock")
				_changed())
		else:
			b.text = "%s\n○ Standing" % name
			b.disabled = true
		row.add_child(b)
		if y.beaten and _first == null:
			_first = b
	var clock := Button.new()
	clock.custom_minimum_size = Vector2(CLOCK_WIDTH, 100)
	clock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clock.add_theme_font_size_override("font_size", 18)
	if pending == region.id:
		clock.text = "Strike again: all stand again"
		clock.add_theme_color_override("font_color", STYLE.health)
	else:
		clock.text = "Rewind all"
	clock.disabled = not WorldTimeline.can_rewind_region(sheet, region)
	clock.tooltip_text = "Strike the great clock: every field boss of %s stands again and the %s shuts." % [region.name, region.gate_name]
	clock.pressed.connect(func():
		if pending != region.id:
			pending = region.id
			message = ""
			_fill()
			_focus_clock(region)
			return
		pending = &""
		var n := WorldTimeline.rewind_region(sheet, region)
		message = "The great clock strikes %d. %s is as it was." % [n, region.name]
		SoundPlayer.sfx(&"area_clock")
		_changed())
	row.add_child(clock)
	clock.set_meta(&"region", region.id)
	if _first == null and not clock.disabled:
		_first = clock


func _focus_clock(region: WorldRegion) -> void:
	for child in _body.find_children("*", "Button", true, false):
		if child.get_meta(&"region", &"") == region.id:
			child.grab_focus()


func _changed() -> void:
	changed.emit()
	_fill()
	if _first:
		_first.grab_focus()
	else:
		_body.get_parent().get_parent().get_child(_body.get_parent().get_index() + 1).grab_focus()
