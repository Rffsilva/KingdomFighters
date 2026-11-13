class_name WorldGate
extends CanvasLayer
## The Open World gate's land picker (2026-11-11, gameplay review): the lands a character may walk out to, one tile
## each in the order of their levels, with the land that suits the character focused, so "Interact, then A" still
## goes where Go always went. A land opens at the first level of its band (WorldRun.is_open); a character with only
## one land open never sees this window (the gate just opens). Each tile shows the land's dungeon emblem, its
## levels, its braziers lit and whether its god has fallen.
## Gamepad: D-pad or left stick, A to go, Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## The player picked a land to go to.
signal picked(zone: WorldRegion)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TILE := Vector2(152, 176)
const ICON_WIDTH := 56

var sheet: CharacterSheet
## The land's id of the last pick in this session: focused again while it is still open.
static var last_pick: StringName = &""
var _panel: Control
var _header: MenuHeader
var _row: HBoxContainer
var _note: Label
var _first: Control
var _tiles := {}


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
	_panel.visible = true
	SoundPlayer.window_opened()
	_header.show_character(sheet)
	_fill()
	if _first:
		_first.grab_focus()


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


## The tile of land `id` (tests and screenshots).
func tile(id: StringName) -> Button:
	return _tiles.get(id)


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
	box.custom_minimum_size = Vector2(1000, 0)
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
	_header.title.text = "The road out"
	column.add_child(_header)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	column.add_child(_row)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 16)
	_note.custom_minimum_size = Vector2(0, 46)
	column.add_child(_note)
	var leave := Button.new()
	leave.text = "Stay"
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


func _fill() -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_first = null
	var level := sheet.level if sheet != null else 1
	var suited := WorldRun.zone_for(level)
	var remembered: Control = null
	var saved := WorldRun.last_zone(sheet)
	var wanted: StringName = last_pick if last_pick != &"" else (saved.id if saved != null else &"")
	for zone in WorldRun.zones_by_level():
		var b := _tile(zone, level, zone == suited)
		_row.add_child(b)
		_tiles[zone.id] = b
		if zone == suited:
			_first = b
		if zone.id == wanted and not b.disabled:
			remembered = b
	if remembered != null:
		_first = remembered
	_describe(suited if remembered == null else WorldRun.zone_by_id(wanted))


## One land: its dungeon's emblem, name, levels, braziers lit and its god. Locked below its first level.
func _tile(zone: WorldRegion, level: int, suited: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = TILE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.icon = ItemIcons.dungeon_texture(zone.theme)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", ICON_WIDTH)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_size_override("font_size", 14)
	var lines: Array[String] = [zone.name, "Lv %d-%d" % [zone.levels.x, zone.levels.y]]
	if not WorldRun.is_open(zone, level):
		lines.append("Opens at level %d" % zone.levels.x)
		b.disabled = true
	else:
		var lit := WorldRun.beaten_of(sheet, zone).size()
		lines.append("●".repeat(lit) + "○".repeat(zone.boss_camps.size() - lit))
		if WorldRun.god_beaten(sheet, zone):
			lines.append("★ God fallen")
			b.add_theme_color_override("font_color", STYLE.grace)
		elif suited:
			lines.append("Your level")
	b.text = "\n".join(lines)
	b.focus_entered.connect(_describe.bind(zone))
	b.mouse_entered.connect(_describe.bind(zone))
	b.pressed.connect(func():
		last_pick = zone.id
		_panel.visible = false
		picked.emit(zone))
	return b


## The line under the tiles: what waits in the focused land.
func _describe(zone: WorldRegion) -> void:
	if zone == null:
		_note.text = ""
		return
	var level := sheet.level if sheet != null else 1
	var lit := WorldRun.beaten_of(sheet, zone).size()
	var god_name := zone.arena.god.display_name if zone.arena != null and zone.arena.god != null else ""
	var parts: Array[String] = []
	if not WorldRun.is_open(zone, level):
		parts.append("%s opens at level %d." % [zone.name, zone.levels.x])
	else:
		parts.append("%s: monsters of level %d." % [zone.name, clampi(level, zone.levels.x, zone.levels.y)])
		parts.append("Braziers lit: %d of %d." % [lit, zone.boss_camps.size()])
		if god_name != "":
			if WorldRun.god_beaten(sheet, zone):
				parts.append("%s has fallen." % god_name)
			elif lit >= zone.boss_camps.size():
				parts.append("The %s stands open: %s waits." % [zone.gate_name, god_name])
			else:
				parts.append("Four braziers open the %s." % zone.gate_name)
	_note.text = " ".join(parts)
