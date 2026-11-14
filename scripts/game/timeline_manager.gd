class_name TimelineManager
extends CanvasLayer
## The Timeline Manager (2026-11-07, Ricardo): the courtyard NPC by the Open World gate who rewinds the Open World's
## areas for a character (rules in WorldTimeline). Every outing is a new map, but a beaten field boss stays beaten:
## its yard is quiet, its chest opened and its brazier lit. Here a character turns one yard back (the hourglass: that
## boss stands again with a full chest) or a whole region (the great clock: every boss of it stands again and the
## gate of the braziers shuts). Free, and nothing here is needed to play.
## Drawn with pictures (polish round 7, 2026-11-12, Ricardo's rule: visual language over text): a band per land
## with its emblem, a tile per field boss with its face (art/icons/bosses/, tools/gen_boss_portraits.gd) whose
## state is drawn (TimelineTile: standing, fallen with its brazier lit, rewound under an hourglass), the land's
## great clock at the end, and a detail column naming the focused tile and what pressing it does.
## Gamepad: D-pad or left stick, A to pick, Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## A rewind changed the character: the courtyard saves the roster.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const HOURGLASS: Texture2D = preload("res://art/icons/menu/hourglass.png")
const CLOCK: Texture2D = preload("res://art/icons/menu/great_clock.png")
const BRAZIER_LIT: Texture2D = preload("res://art/icons/menu/brazier_lit.png")
const BRAZIER_COLD: Texture2D = preload("res://art/icons/menu/brazier_cold.png")
## The window, a tile's side, the land column, the detail column and its picture.
const PANEL_SIZE := Vector2(1120, 640)
const TILE := 92
const LAND_WIDTH := 132
const EMBLEM := 52
const DETAIL_WIDTH := 300
const PREVIEW := 128

var sheet: CharacterSheet
## The region whose whole rewind waits for a second press (empty for none).
var pending: StringName = &""
var message := ""
## Every tile of the window: {kind: &"boss" or &"clock", region, id (a boss's), tile}.
var tiles: Array[Dictionary] = []
## Bosses rewound while the window is open (shown under an hourglass until it closes).
var _rewound := {}
var _panel: Control
var _header: MenuHeader
var _body: VBoxContainer
var _scroll: ScrollContainer
var _first: Control
var _keep: Dictionary = {}
var _detail_pic: TextureRect
var _detail_badge: TextureRect
var _detail_name: Label
var _detail_land: Label
var _detail_state: HBoxContainer
var _detail_action: HBoxContainer
var _detail_text: Label
var _message: Label


## The portrait of field boss `id` of `region`.
static func portrait_path(region: WorldRegion, id: StringName) -> String:
	return "res://art/icons/bosses/%s%s.png" % [region.unit_prefix, id]


## The emblem of `region`: the land's own (a landscape with its sign, art/icons/menu/land_<id>.png,
## to-do sweep 2026-11-12), or, for a land drawn before it had one, its dungeon's emblem.
static func emblem_path(region: WorldRegion) -> String:
	var own := "res://art/icons/menu/land_%s.png" % region.id
	return own if ResourceLoader.exists(own) else "res://art/icons/menu/dungeon_%s.png" % region.theme


## The land's colour: its ground, lifted so it reads on the ink.
static func land_color(region: WorldRegion) -> Color:
	return region.color(&"moss", STYLE.stone_light).lightened(0.25)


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
	_rewound.clear()
	_keep = {}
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
	_header.overlay_parent = _panel
	_header.title.text = "Timeline Manager"
	column.add_child(_header)
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 14)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(middle)
	# The lands scroll (finger, wheel, stick) instead of the panel shrinking on a phone.
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	middle.add_child(_detail_column())
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


## The focused tile, bigger, with its name, its land, its state and what A does.
func _detail_column() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	col.add_theme_constant_override("separation", 6)
	var pic_box := Control.new()
	pic_box.custom_minimum_size = Vector2(PREVIEW, PREVIEW)
	pic_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic_box)
	_detail_pic = TextureRect.new()
	_detail_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_pic.size = Vector2(PREVIEW, PREVIEW)
	pic_box.add_child(_detail_pic)
	_detail_badge = TextureRect.new()
	_detail_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_badge.size = Vector2(44, 44)
	_detail_badge.position = Vector2(PREVIEW - 40, PREVIEW - 44)
	pic_box.add_child(_detail_badge)
	_detail_land = _label(col, 16, STYLE.lock_color)
	_detail_name = _label(col, 24, STYLE.grace)
	_detail_name.theme_type_variation = &"TitleLabel"
	_detail_state = HBoxContainer.new()
	_detail_state.add_theme_constant_override("separation", 6)
	col.add_child(_detail_state)
	_detail_text = _label(col, 18, STYLE.bone)
	_detail_action = HBoxContainer.new()
	_detail_action.add_theme_constant_override("separation", 6)
	col.add_child(_detail_action)
	_message = _label(col, 18, STYLE.grace)
	return col


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = DETAIL_WIDTH
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


## A small chip: an icon (optional) and a few words, on a sunk stone back.
func _chip(parent: Control, icon: Texture2D, text: String, color: Color) -> Control:
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = STYLE.stone_dark
	sb.border_color = Color(color, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	chip.add_child(row)
	if icon:
		var t := TextureRect.new()
		t.texture = icon
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(22, 22)
		row.add_child(t)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	row.add_child(l)
	parent.add_child(chip)
	return chip


func _fill() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	tiles.clear()
	_first = null
	for region in WorldRun.zones_by_level():
		_region(region)
	if _first == null and not tiles.is_empty():
		_first = tiles[0].tile
	_message.text = message
	_message.visible = message != ""


## One land on one band: its emblem, name and levels, a tile per field boss, and the great clock.
func _region(region: WorldRegion) -> void:
	var yards := WorldTimeline.yards(sheet, region)
	var tint := land_color(region)
	var band := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(region.color(&"moss", STYLE.stone).darkened(0.55), 0.85)
	sb.border_color = tint
	sb.border_width_left = 4
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	band.add_theme_stylebox_override("panel", sb)
	_body.add_child(band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	band.add_child(row)
	var head := VBoxContainer.new()
	head.custom_minimum_size = Vector2(LAND_WIDTH, 0)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 2)
	row.add_child(head)
	var emblem := TextureRect.new()
	var path := emblem_path(region)
	emblem.texture = load(path) if ResourceLoader.exists(path) else null
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(EMBLEM, EMBLEM)
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	emblem.tooltip_text = region.name
	emblem.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(emblem)
	var name := Label.new()
	name.text = region.name.trim_prefix("The ")
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = LAND_WIDTH
	name.add_theme_font_size_override("font_size", 15)
	name.add_theme_color_override("font_color", tint.lightened(0.35))
	head.add_child(name)
	var levels := HBoxContainer.new()
	levels.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(levels)
	_chip(levels, null, "Lv %d-%d" % [region.levels.x, region.levels.y], STYLE.lock_color)
	var lit := 0
	for y in yards:
		lit += 1 if y.beaten else 0
	for y in yards:
		var id: StringName = y.id
		var state := TimelineTile.State.FALLEN if y.beaten else (
			TimelineTile.State.REWOUND if _rewound.has(id) else TimelineTile.State.STANDING)
		var t := TimelineTile.boss(portrait_path(region, id), state, tint, TILE)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.tooltip_text = WorldRun.boss_name(region, id)
		t.set_meta(&"region", region.id)
		t.set_meta(&"boss", id)
		t.pressed.connect(_on_boss.bind(region, id))
		t.focus_entered.connect(_show_boss.bind(region, id))
		t.focus_entered.connect(_reveal.bind(t))
		row.add_child(t)
		tiles.append({"kind": &"boss", "region": region.id, "id": id, "tile": t})
		if _first == null and y.beaten:
			_first = t
		if _keep.get("region", &"") == region.id and _keep.get("id", &"") == id:
			_first = t
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var clock := TimelineTile.clock(lit, pending == region.id, tint, TILE)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock.tooltip_text = "Great clock: %s" % region.name
	clock.set_meta(&"region", region.id)
	clock.pressed.connect(_on_clock.bind(region))
	clock.focus_entered.connect(_show_clock.bind(region))
	clock.focus_entered.connect(_reveal.bind(clock))
	row.add_child(clock)
	tiles.append({"kind": &"clock", "region": region.id, "id": &"", "tile": clock})
	if _keep.get("region", &"") == region.id and _keep.get("id", &"") == &"" and _keep.has("clock"):
		_first = clock


func _on_boss(region: WorldRegion, id: StringName) -> void:
	var name := WorldRun.boss_name(region, id)
	if not WorldTimeline.rewind(sheet, region, id):
		SoundPlayer.sfx(&"ui_error")
		message = "%s already stands." % name
		_message.text = message
		_message.visible = true
		return
	_rewound[id] = true
	pending = &""
	message = "The sand runs back. %s stands again." % name
	SoundPlayer.sfx(&"area_clock")
	_keep = {"region": region.id, "id": id}
	_changed()


func _on_clock(region: WorldRegion) -> void:
	if not WorldTimeline.can_rewind_region(sheet, region):
		SoundPlayer.sfx(&"ui_error")
		message = "No boss of %s has fallen." % region.name
		_message.text = message
		_message.visible = true
		return
	_keep = {"region": region.id, "id": &"", "clock": true}
	if pending != region.id:
		pending = region.id
		message = ""
		SoundPlayer.sfx(&"ui_select")
		_fill()
		_focus_kept()
		return
	pending = &""
	for id in WorldRun.beaten_of(sheet, region):
		_rewound[id] = true
	var n := WorldTimeline.rewind_region(sheet, region)
	message = "The great clock strikes %d. %s is as it was." % [n, region.name]
	SoundPlayer.sfx(&"area_clock")
	_changed()


## The focused boss: its face, its land, fallen or standing, and the hourglass when it can turn.
func _show_boss(region: WorldRegion, id: StringName) -> void:
	var name := WorldRun.boss_name(region, id)
	var fallen := WorldRun.beaten_of(sheet, region).has(id)
	var path := portrait_path(region, id)
	var face: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_detail_pic.texture = TimelineTile.greyed(path, face) if fallen and face else face
	_detail_pic.modulate = Color.WHITE
	_detail_badge.texture = BRAZIER_LIT if fallen else (HOURGLASS if _rewound.has(id) else BRAZIER_COLD)
	_detail_land.text = region.name
	_detail_name.text = name
	_clear(_detail_state)
	_clear(_detail_action)
	if fallen:
		_chip(_detail_state, BRAZIER_LIT, "Fallen", STYLE.grace)
		_detail_text.text = "Its brazier burns at the outpost and its chest is open."
		_chip(_detail_action, HOURGLASS, "Turn back", STYLE.grace_pale)
		_chip(_detail_action, null, "Free", STYLE.stamina)
	else:
		_chip(_detail_state, HOURGLASS if _rewound.has(id) else BRAZIER_COLD,
			"Stands again" if _rewound.has(id) else "Standing", STYLE.bone)
		_detail_text.text = "Its chest is full. Beat it out in %s to light its brazier." % region.name


## The focused great clock: how many bosses of the land it would raise, and the second strike.
func _show_clock(region: WorldRegion) -> void:
	var fallen := WorldRun.beaten_of(sheet, region).size()
	_detail_pic.texture = CLOCK
	_detail_pic.modulate = Color.WHITE if fallen > 0 else Color(1, 1, 1, 0.4)
	_detail_badge.texture = null
	_detail_land.text = region.name
	_detail_name.text = "The great clock"
	_clear(_detail_state)
	_clear(_detail_action)
	_chip(_detail_state, BRAZIER_LIT, "%d / %d" % [fallen, region.boss_camps.size()], STYLE.grace)
	if fallen == 0:
		_detail_text.text = "No boss of this land has fallen."
	elif pending == region.id:
		_detail_text.text = "Strike again: every boss of %s stands again and the %s shuts." % [region.name, region.gate_name]
		_chip(_detail_action, CLOCK, "Strike again", STYLE.health)
	else:
		_detail_text.text = "Every fallen boss of the land stands again, its chest full."
		_chip(_detail_action, CLOCK, "Strike", STYLE.grace_pale)
		_chip(_detail_action, null, "Free", STYLE.stamina)


## Scrolls the focused tile's land into view (follow_focus alone can miss a jump to the last land).
func _reveal(tile: Control) -> void:
	if _scroll and is_instance_valid(tile) and not MenuNav.by_mouse:
		_scroll.ensure_control_visible.call_deferred(tile.get_parent().get_parent())


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _focus_kept() -> void:
	if _first:
		_first.grab_focus()


func _changed() -> void:
	changed.emit()
	_fill()
	_focus_kept()
