extends Control
## The Warden's menu in the Survive yard, Online mode: see who stands in the
## yard and take the field together, or join a party that is on it already or
## continue the Survivors run the Kingdom kept. Shown over the courtyard like the
## Gatekeeper's menu (dungeon_gate.gd). Gamepad: D-pad or stick, A to pick, Start closes.

signal closed
## The party in the yard takes the field.
signal start
## The player picked a party already on the field (a run number of the room).
signal join(run: int)
## The player picked the kept run to continue (a save id of the server).
signal resume(save: int)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const PANEL_SIZE := Vector2(760, 0)

var sheet: CharacterSheet
var _header: MenuHeader
var party: Array[Dictionary] = []
var can_start := true
var why_not := ""
## Parties on the field with a seat free, and the kept run: {run, text} or {resume, text}.
var joinable: Array = []
var _party_box: VBoxContainer
var _note: Label
var _join_box: VBoxContainer
var _start: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = self
	_header.title.text = "The Warden"
	column.add_child(_header)
	column.add_child(_heading("In the yard"))
	_party_box = VBoxContainer.new()
	column.add_child(_party_box)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.modulate = Color(STYLE.health.lightened(0.3))
	column.add_child(_note)
	_join_box = VBoxContainer.new()
	_join_box.add_theme_constant_override("separation", 6)
	column.add_child(_join_box)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	_start = Button.new()
	_start.text = "Take the yard onto the field"
	_start.custom_minimum_size = Vector2(340, 48)
	_start.pressed.connect(_on_start)
	MenuEmblem.add(_start, &"take_field")
	buttons.add_child(_start)
	var back := Button.new()
	back.text = UiTheme.close_text()
	back.custom_minimum_size = Vector2(260, 48)
	back.pressed.connect(close)
	buttons.add_child(back)


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", 18)
	l.modulate = STYLE.grace
	return l


## Opens the menu for `members` (everyone standing in the yard; the first is
## this player). `can_go` and `reason`: whether the pit can open now, and what to
## tell the player if not.
func open(members: Array[Dictionary], can_go := true, reason := "", joinable_runs: Array = []) -> void:
	party = members
	_header.show_character(sheet)
	joinable = joinable_runs
	can_start = can_go
	why_not = reason
	visible = true
	SoundPlayer.window_opened()
	_refresh()
	_start.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
	closed.emit()


func pick_join(run: int) -> void:
	visible = false
	join.emit(run)


func pick_resume(save: int) -> void:
	visible = false
	resume.emit(save)


func party_fits() -> bool:
	return party.size() <= DungeonRun.MAX_PARTY


func _on_start() -> void:
	if not can_start or not party_fits():
		return
	visible = false
	start.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		get_viewport().set_input_as_handled()
		close()


func _refresh(focus := true) -> void:
	for child in _party_box.get_children():
		_party_box.remove_child(child)
		child.queue_free()
	for k in party.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_party_box.add_child(row)
		var archetype := ARCHETYPES.find(party[k].get("archetype", &""))
		if archetype:
			var badge := ItemIcon.new()
			badge.custom_minimum_size = Vector2(40, 40)
			badge.set_archetype(archetype)
			row.add_child(badge)
		var l := Label.new()
		l.text = "%d.  %s   (level %d)" % [k + 1, party[k].name, party[k].level]
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	var note := ""
	if not can_start:
		note = why_not
	elif not party_fits():
		note = "The field takes %d fighters at most: %d are standing here." % [DungeonRun.MAX_PARTY, party.size()]
	elif party.size() > 1:
		note = "Everyone in the yard goes in together."
	_note.text = note
	for child in _join_box.get_children():
		_join_box.remove_child(child)
		child.queue_free()
	for entry in joinable:
		var b := Button.new()
		b.text = entry.text
		b.custom_minimum_size = Vector2(0, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		MenuEmblem.add(b, &"continue" if entry.has("resume") else &"join_party")
		if entry.has("resume"):
			b.pressed.connect(func(): pick_resume(entry.resume))
		else:
			b.pressed.connect(func(): pick_join(entry.run))
		_join_box.add_child(b)
	_start.disabled = not can_start or not party_fits()
	if focus:
		_start.grab_focus()
