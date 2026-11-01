extends Control
## The Arena Master's menu in the Arena yard, Online mode: pick the race of
## the soldiers and their level, see who stands in the yard, and go into the pit
## together, or join a party that is in the pit already or continue the Arena the
## Kingdom kept. Shown over the courtyard like the Gatekeeper's menu
## (dungeon_gate.gd). Gamepad: D-pad or stick, A to pick, Start closes.

signal closed
## The party in the yard goes in: the race (an index of ArenaConfig.races) and
## the monsters' level.
signal start(race_index: int, monster_level: int)
## The player picked a party already in the pit (a run number of the room).
signal join(run: int)
## The player picked the kept Arena to continue (a save id of the server).
signal resume(save: int)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ARENA_CONFIG: ArenaConfig = preload("res://data/arena/arena_config.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
const PANEL_SIZE := Vector2(760, 560)

var race_index := 0
var monster_level := 1
var level_changed := false
var party: Array[Dictionary] = []
var can_start := true
var why_not := ""
## Parties in the pit with a seat free, and the kept Arena: {run, text} or {resume, text}.
var joinable: Array = []
var _race_label: Label
var _monster_label: Label
var _party_box: VBoxContainer
var _note: Label
var _join_box: VBoxContainer
var _start: Button
var _title: Label
## Survivors party (2026-11-01): no soldiers to pick, the Warden just takes the yard onto the field.
var survivors := false
var _options: Array[Control] = []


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
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	title.text = "The Arena Master"
	_title = title
	column.add_child(title)
	var race_heading := _heading("Soldiers")
	column.add_child(race_heading)
	_race_label = _stepper(column, func(step): pick_race(race_index + step))
	var level_heading := _heading("Soldiers' level")
	column.add_child(level_heading)
	_monster_label = _stepper(column, func(step): pick_monster_level(monster_level + step))
	_options = [race_heading, _race_label.get_parent(), level_heading, _monster_label.get_parent()]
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
	_start.text = "Enter the pit"
	_start.custom_minimum_size = Vector2(240, 48)
	_start.pressed.connect(_on_start)
	buttons.add_child(_start)
	var back := Button.new()
	back.text = "Close  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_START)
	back.custom_minimum_size = Vector2(260, 48)
	back.pressed.connect(close)
	buttons.add_child(back)
	set_survivors(survivors)


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"TitleLabel"
	l.add_theme_font_size_override("font_size", 18)
	l.modulate = STYLE.grace
	return l


## A row with an arrow on each side and the current option between them.
func _stepper(parent: Control, on_step: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var prev := Button.new()
	prev.text = "<"
	prev.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	prev.pressed.connect(func(): on_step.call(-1))
	row.add_child(prev)
	var label := Label.new()
	label.custom_minimum_size = Vector2(300, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var next := Button.new()
	next.text = ">"
	next.custom_minimum_size = Vector2(UiTheme.touch_square(48), 44)
	next.pressed.connect(func(): on_step.call(1))
	row.add_child(next)
	return label


## Opens the menu for `members` (everyone standing in the yard; the first is
## this player). `can_go` and `reason`: whether the pit can open now, and what to
## tell the player if not.
func open(members: Array[Dictionary], can_go := true, reason := "", joinable_runs: Array = []) -> void:
	party = members
	joinable = joinable_runs
	if not level_changed:
		monster_level = DungeonRun.average_level(members)
	can_start = can_go
	why_not = reason
	visible = true
	_refresh()
	_start.grab_focus()


## The Warden's menu (a Survivors party) instead of the Arena Master's.
func set_survivors(on: bool) -> void:
	survivors = on
	if _title == null:
		return
	_title.text = "The Warden" if on else "The Arena Master"
	_start.text = "Take the yard onto the field" if on else "Enter the pit"
	for control in _options:
		control.visible = not on


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func pick_race(index: int) -> void:
	race_index = posmod(index, ARENA_CONFIG.races.size())
	_refresh(false)


func pick_monster_level(number: int) -> void:
	level_changed = true
	monster_level = clampi(number, 1, DungeonRun.max_level())
	_refresh(false)


func pick_join(run: int) -> void:
	visible = false
	join.emit(run)


func pick_resume(save: int) -> void:
	visible = false
	resume.emit(save)


func party_fits() -> bool:
	return party.size() <= DungeonRun.MAX_PARTY


func race() -> RaceData:
	return load(ArenaWaves.RACES_DIR % ARENA_CONFIG.races[race_index])


func _on_start() -> void:
	if not can_start or not party_fits():
		return
	visible = false
	start.emit(race_index, monster_level)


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
	_race_label.text = race().display_name + "s"
	_monster_label.text = "Level %d%s" % [monster_level, "" if level_changed else "  (the party's)"]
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
		note = "The pit takes %d fighters at most: %d are standing here." % [DungeonRun.MAX_PARTY, party.size()]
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
		if entry.has("resume"):
			b.pressed.connect(func(): pick_resume(entry.resume))
		else:
			b.pressed.connect(func(): pick_join(entry.run))
		_join_box.add_child(b)
	_start.disabled = not can_start or not party_fits()
	if focus:
		_start.grab_focus()
