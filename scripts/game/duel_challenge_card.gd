class_name DuelChallengeCard
extends CanvasLayer
## The Duel Pit's challenge card (Online, docs/design/arena.md#the-duel-pit): at the Pit Marshal a player picks
## another player standing in the yard (a small picture row each: their banner, archetype and name), and the one
## challenged sees a card with the challenger's banner and Accept or Decline. Both are views over the room's
## link; the duel itself is the dueling ground's (WorldLink marks and Duel). Gamepad: A picks, B or Start closes
## (a challenge: declines). Keyboard: Enter, Esc. Touch: the buttons.

## The player picked someone to challenge (their player id).
signal picked(id: int)
## The challenged player answered.
signal answered(from: int, accept: bool)
signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const GUARD_MSEC := 350

var buttons: Array[Button] = []
var _panel: Control
var _title: Label
var _list: VBoxContainer
var _opened := 0
## The challenger while a challenge is shown, else -1.
var challenger := -1


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


## Lists the players in the yard: `entries` are {id, sheet}.
func open_pick(entries: Array) -> void:
	challenger = -1
	_begin("Challenge a fighter to a duel" if not entries.is_empty() else "Nobody else stands in the yard")
	for e in entries:
		_add_row(e.sheet, "%s   (level %d)" % [e.sheet.name, e.sheet.level], func(): _pick(int(e.id)))
	if entries.is_empty():
		var l := Label.new()
		l.text = "Another player has to stand in the Duel Pit yard first."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(l)
	_end()


## Shows the challenge of player `from` (`sheet` is their character).
func open_challenge(from: int, sheet: CharacterSheet) -> void:
	challenger = from
	_begin("%s challenges you to a duel" % sheet.name)
	_add_row(sheet, "%s   (level %d)" % [sheet.name, sheet.level], Callable())
	var accept := _button("Accept", func(): _answer(true))
	var decline := _button("Decline", func(): _answer(false))
	_list.add_child(accept)
	_list.add_child(decline)
	_end()


func close() -> void:
	_panel.visible = false
	challenger = -1
	closed.emit()


func _pick(id: int) -> void:
	if Time.get_ticks_msec() - _opened < GUARD_MSEC:
		return
	_panel.visible = false
	picked.emit(id)


func _answer(accept: bool) -> void:
	if Time.get_ticks_msec() - _opened < GUARD_MSEC and accept:
		return
	var from := challenger
	challenger = -1
	_panel.visible = false
	answered.emit(from, accept)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		if challenger >= 0:
			_answer(false)
		else:
			close()


func _begin(title: String) -> void:
	_opened = Time.get_ticks_msec()
	_title.text = title
	buttons.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()


func _end() -> void:
	if challenger < 0:
		_list.add_child(_button(UiTheme.close_text(), close))
	_panel.visible = true
	if not buttons.is_empty():
		buttons[0].grab_focus()


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(on_press)
	buttons.append(b)
	return b


## A row with the player's banner (their family color as a band), archetype badge and words. A row with a
## callable is a button.
func _add_row(sheet: CharacterSheet, text: String, on_press: Callable) -> void:
	var holder: Control
	if on_press.is_valid():
		var b := _button("", on_press)
		b.custom_minimum_size = Vector2(0, 56)
		holder = b
		_list.add_child(b)
	else:
		holder = PanelContainer.new()
		_list.add_child(holder)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(row)
	var family := FamilyColor.parse(sheet.family_color)
	var band := ColorRect.new()
	band.custom_minimum_size = Vector2(10, 0)
	band.color = family if family.a > 0.0 else Color(STYLE.bone, 0.3)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(band)
	var archetype := ARCHETYPES.find(sheet.archetype)
	if archetype:
		var badge := ItemIcon.new()
		badge.custom_minimum_size = Vector2(44, 44)
		badge.set_archetype(archetype)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(520, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	column.add_child(_list)
