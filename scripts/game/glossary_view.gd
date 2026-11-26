class_name GlossaryView
extends VBoxContainer
## The Glossary in pictures (polish round 7, 2026-11-12, Ricardo: "pictures over text"): a list of parts
## on the left, each with its icon, and the chosen part on the right, broken into short entries that each
## carry their term's icon (stats, statuses, jewels, races, ranks, uniques, the lands and their field
## bosses). The words and numbers are the Glossary's own (`Glossary.blocks`, cut from `Glossary.topic`).
## On a phone (`UiTheme.small_screen`) the list is a page of tiles; a tile opens its part and B or
## "All parts" comes back. `page()` alone is what a "?" (`HelpPopup`) shows.
##
## Pad and keys: up / down walk the list and show each part as it is focused; A or right reads it
## (up / down then scroll it), B or left goes back to the list. The right stick, the wheel and a finger
## scroll the part wherever the focus is (`ScrollSupport`).

const Glossary := preload("res://scripts/game/glossary.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BuffIcons := preload("res://scripts/game/buff_icons.gd")

## The parts in three groups, the list's order.
const GROUPS := [
	["Fighting", [&"basics", &"resources", &"skills", &"buffs", &"frame_data", &"defending", &"poise"]],
	["Your build", [&"stats", &"power", &"damage", &"defenses", &"attributes", &"gear_levels"]],
	["The world", [&"kingdom", &"dungeons", &"open_world", &"battles", &"castle", &"realm", &"races"]],
]

## Each part's icon: an icon the game already draws (no new art), and the tint it takes on the ink.
const PART_ICONS := {
	&"basics": ["res://art/icons/menu/tutorial.png", &""],
	&"resources": ["res://art/icons/loot/potion_health.png", &""],
	&"skills": ["res://art/icons/skills/fireball.png", &"grace"],
	&"buffs": ["res://art/ui/buffs/action_speed.svg", &"buff_up"],
	&"stats": ["stat:strength", &""],
	&"power": ["res://art/icons/skills/smash.png", &"grace"],
	&"damage": ["res://art/icons/cards/axis_damage.png", &""],
	&"defenses": ["res://art/icons/armor/warlord_plate.png", &""],
	&"frame_data": ["res://art/icons/cards/axis_cast.png", &""],
	&"defending": ["res://art/icons/skills/palm.png", &"parry"],
	&"poise": ["res://art/icons/cards/axis_poise.png", &""],
	&"attributes": ["res://art/icons/loot/jewel_shuffle.png", &""],
	&"gear_levels": ["res://art/icons/loot/jewel_power.png", &""],
	&"kingdom": ["res://art/icons/menu/kingdom.png", &""],
	&"dungeons": ["res://art/icons/menu/dungeon_crypt.png", &""],
	&"open_world": ["res://art/icons/menu/brazier_lit.png", &""],
	&"battles": ["res://art/icons/menu/siege_gate.png", &""],
	&"castle": ["res://art/icons/castle/keep.png", &""],
	&"realm": ["res://art/castle/map_table.png", &""],
	&"races": ["res://art/icons/menu/rank_champion.png", &""],
}

## The icons of the Glossary's terms, by the term as the Glossary writes it in bold. A path, "stat:<key>",
## "status:<id>" or "rank:<rank>", and a tint (an ArtStyle color, "" for none). Terms read from the data
## (races, units, Fighters, bosses, uniques) are found in `_data_icons`.
const TERM_ICONS := {
	"Level": ["res://art/icons/cards/mark_up.png", &""],
	"Archetype": ["archetype:barbarian", &""],
	"Your kit": ["res://art/icons/menu/training.png", &""],
	"Combo and Unique attacks": ["res://art/icons/skills/slash.png", &"grace"],
	"Contact": ["res://art/icons/skills/smash.png", &"grace"],
	"Whiff": ["res://art/icons/skills/sweep.png", &"staggered"],
	"Add, Reduce, Increase and Decrease": ["res://art/icons/cards/mark_up.png", &""],
	"Health": ["res://art/icons/cards/stat_health.png", &""],
	"Stamina": ["res://art/ui/buffs/stamina.svg", &"stamina"],
	"Cooldowns": ["res://art/icons/skills/clock.png", &"grace"],
	"SG": ["res://art/icons/skills/ki.png", &"grace"],
	"Specials": ["res://art/icons/skills/fireball.png", &"grace"],
	"Supers": ["res://art/icons/skills/nova.png", &"grace"],
	"Skill types": ["res://art/icons/skills/magic.png", &"grace"],
	"Skill icons": ["res://art/icons/skills/glyph.png", &"grace"],
	"Stat requirements": ["stat:intelligence", &""],
	"Super modifiers": ["res://art/icons/cards/mark_evolve.png", &""],
	"Purposes": ["res://art/icons/skills/rune.png", &"grace"],
	"Your Skills": ["res://art/icons/skills/verse.png", &"grace"],
	"Diminishing returns": ["res://art/icons/cards/axis_cost.png", &""],
	"Strength": ["stat:strength", &""],
	"Intelligence": ["stat:intelligence", &""],
	"Precision": ["stat:dexterity", &""],
	"Spirit": ["stat:spirit", &""],
	"Schools": ["res://art/icons/cards/axis_damage.png", &""],
	"Regeneration": ["res://art/icons/skills/heal.png", &"stamina"],
	"Carry Weight": ["res://art/icons/armor/jotun_bone_plate.png", &""],
	"Weapon types": ["res://art/icons/weapons/bloodsand_axe.png", &""],
	"Base damage": ["res://art/icons/cards/axis_damage.png", &""],
	"School": ["res://art/icons/cards/mark_up.png", &""],
	"Spell power": ["res://art/icons/skills/magic.png", &"mana"],
	"Off hands": ["res://art/icons/weapons/war_hammer.png", &""],
	"Weapon readout": ["res://art/icons/cards/axis_range.png", &""],
	"Attacks": ["res://art/icons/skills/slash.png", &"grace"],
	"Spells": ["res://art/icons/skills/magic.png", &"mana"],
	"Then defenses": ["res://art/icons/armor/plate_cap.png", &""],
	"Example": ["res://art/icons/weapons/war_hammer.png", &""],
	"Gear tiers": ["res://art/icons/armor/warlord_crown.png", &""],
	"Armor": ["res://art/icons/armor/warlord_plate.png", &""],
	"Barrier": ["res://art/icons/skills/rune_ring.png", &"barrier"],
	"Delayed damage": ["res://art/icons/skills/clock.png", &"health"],
	"Percent Health": ["res://art/icons/cards/stat_health.png", &""],
	"Hybrid armor": ["res://art/icons/armor/templar_tabard.png", &""],
	"Health regeneration": ["res://art/icons/skills/heal.png", &"health"],
	"Startup (SF)": ["res://art/icons/cards/axis_cast.png", &""],
	"Active (AF)": ["res://art/icons/skills/spark.png", &"grace"],
	"Recovery (RF)": ["res://art/icons/skills/clock.png", &"staggered"],
	"Frame advantage": ["res://art/icons/cards/axis_hitstun.png", &""],
	"Punish": ["res://art/icons/skills/crash.png", &"health"],
	"Safe": ["res://art/icons/weapons/round_shield.png", &""],
	"Hitstop": ["res://art/icons/skills/shockwave.png", &"grace"],
	"Input buffer": ["res://art/icons/skills/glyph.png", &"bone"],
	"Link": ["res://art/icons/skills/chain.png", &"grace"],
	"Cancel": ["res://art/icons/skills/dash.png", &"grace"],
	"Combo chain": ["res://art/icons/skills/twin_knife.png", &"grace"],
	"Combo": ["res://art/icons/skills/slash.png", &"grace"],
	"Invulnerable frames (i-frames)": ["res://art/icons/skills/holy_light.png", &"bone"],
	"Parry": ["res://art/icons/skills/palm.png", &"parry"],
	"Block": ["res://art/icons/weapons/round_shield.png", &""],
	"Dodge": ["res://art/icons/skills/dash.png", &"parry"],
	"Dash attack": ["res://art/icons/skills/charge.png", &"grace"],
	"Poise": ["res://art/icons/cards/axis_poise.png", &""],
	"Push": ["res://art/icons/cards/axis_knock.png", &""],
	"Hyperarmor": ["res://art/icons/skills/roar.png", &"hyperarmor_rim"],
	"Mark": ["res://art/icons/skills/sigil.png", &"mark"],
	"Familiars": ["res://art/icons/skills/familiar_owl.png", &"familiar_glow"],
	"Heals": ["res://art/icons/skills/heal.png", &"stamina"],
	"Proximity lock": ["res://art/icons/skills/thrust.png", &"grace"],
	"Status effects": ["status:burning", &""],
	"Jewel of Power": ["res://art/icons/loot/jewel_power.png", &""],
	"Jewel of Chance": ["res://art/icons/loot/jewel_chance.png", &""],
	"Jewel of Chaos": ["res://art/icons/loot/jewel_chaos.png", &""],
	"Insurance": ["res://art/icons/loot/gold_coin.png", &""],
	"Uniques": ["rank:boss", &""],
	"The loop": ["res://art/icons/menu/continue.png", &""],
	"Where things are": ["res://art/icons/menu/kingdom.png", &""],
	"Weapon Master": ["res://art/icons/weapons/greatmaul.png", &""],
	"Quests": ["res://art/icons/menu/tutorial.png", &""],
	"Kingdom level, Renown and the Treasury": ["res://art/icons/loot/gold_coin.png", &""],
	"Party colors": ["res://art/icons/menu/online.png", &""],
	"The tour": ["res://art/icons/menu/info.png", &""],
	"Experience": ["res://art/icons/cards/mark_up.png", &""],
	"Level up": ["res://art/icons/cards/mark_up.png", &""],
	"Reset points": ["res://art/icons/menu/back.png", &""],
	"The exit gate": ["res://art/icons/menu/continue.png", &""],
	"Combat options": ["res://art/icons/menu/settings.png", &""],
	"Survivor mode": ["res://art/icons/menu/battle.png", &""],
	"Pay": ["res://art/icons/loot/jewel_chaos.png", &""],
	"Human": ["res://art/icons/menu/kingdom.png", &""],
	"Bones": ["res://art/icons/menu/dungeon_graveyard.png", &""],
	"Fighters": ["rank:fighter", &""],
	"Bosses": ["rank:boss", &""],
	"Telegraph": ["res://art/icons/skills/rune_ring.png", &"health"],
	"Phases": ["res://art/icons/skills/clock.png", &"grace"],
	"Ward": ["res://art/icons/skills/rune_ring.png", &"barrier"],
	"Bombs": ["res://art/icons/skills/meteor.png", &"health"],
	"Guard": ["res://art/icons/weapons/aegis_of_the_grave_knight.png", &""],
	"Rising bones": ["res://art/icons/menu/dungeon_graveyard.png", &""],
}

const LIST_WIDTH := 290.0
const ROW_HEIGHT := 40.0
const PART_ICON := 30.0
const ENTRY_ICON := 40.0
const ENTRY_GAP := 12.0
## The picture rows' icon as a share of an entry's.
const ROW_ICON_SHARE := 0.8
## Body text on a desktop; a phone takes `UiTheme.touch_min_text` when that is bigger.
const TEXT_SIZE := 17
const TITLE_SIZE := 18
## How much bigger than the phone's readable minimum the words are on a phone.
const PHONE_TEXT_LIFT := 4
## How much taller than the words an inline icon is drawn on a phone.
const INLINE_ICON_LIFT := 3
const HEADING_SIZE := 21
const LAND_EMBLEM := 52.0
const GOD_FACE_SHARE := 1.25
const LAND_FACE := 52.0
const TILE := Vector2(210, 104)
const TILE_ICON := 56.0
## Pixels one up / down press scrolls a part.
const SCROLL_STEP := 72

signal part_shown(id: StringName)

## The part on show.
var current := &""
## One button per part (the list or the tiles), by id.
var buttons := {}
## The part's page: a scroll window, focused while reading.
var reader: ScrollContainer
var _phone := false
var _list_scroll: ScrollContainer
var _tiles: Control
var _part_box: Control
var _title_icon: TextureRect
var _title: Label
var _content: VBoxContainer
var _to_list: Button
## Each group's heading in the list, by the id of the group's first part (scrolled to with it).
var _heads := {}

static var _data_cache := {}


func _init() -> void:
	_phone = UiTheme.small_screen()
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build()


func _ready() -> void:
	if current == &"" and not _phone:
		show_part(GROUPS[0][1][0])


## Whether the focus is somewhere in this view.
func has_focus_inside() -> bool:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return f != null and is_ancestor_of(f)


## Puts the focus on the first stop: the part on show in the list (a tile on a phone).
func focus_first() -> void:
	if _phone:
		if _part_box.visible:
			reader.grab_focus()
		else:
			(buttons[GROUPS[0][1][0]] as Control).grab_focus()
		return
	var id: StringName = current if current != &"" else GROUPS[0][1][0]
	(buttons[id] as Control).grab_focus()


func _build() -> void:
	add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	if _phone:
		_tiles = _build_tiles()
		_tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_tiles)
	else:
		row.add_child(_build_list())
	_part_box = _build_part()
	row.add_child(_part_box)
	if _phone:
		_part_box.visible = false


## The list of parts, grouped (desktop).
func _build_list() -> Control:
	_list_scroll = ScrollContainer.new()
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	_list_scroll.add_child(col)
	for g in GROUPS:
		var head := Label.new()
		head.text = g[0]
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", STYLE.grace_dark.lightened(0.25))
		col.add_child(head)
		_heads[g[1][0]] = head
		for id in g[1]:
			var b := Button.new()
			b.toggle_mode = true
			b.text = Glossary.TOPICS[id]
			b.icon = part_icon(id)
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", int(PART_ICON))
			b.add_theme_color_override("icon_normal_color", tint_of(PART_ICONS[id][1]))
			b.add_theme_color_override("icon_focus_color", tint_of(PART_ICONS[id][1]))
			b.add_theme_color_override("icon_hover_color", tint_of(PART_ICONS[id][1]))
			b.add_theme_color_override("icon_pressed_color", tint_of(PART_ICONS[id][1]))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, ROW_HEIGHT)
			b.add_theme_font_size_override("font_size", 17)
			b.focus_entered.connect(show_part.bind(id))
			b.pressed.connect(_read)
			b.tooltip_text = Glossary.TOPICS[id]
			col.add_child(b)
			buttons[id] = b
	return _list_scroll


## The parts as tiles (phone): a big icon over its name; a press opens it.
func _build_tiles() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	for g in GROUPS:
		var head := Label.new()
		head.text = g[0]
		head.add_theme_font_size_override("font_size", maxi(16, UiTheme.touch_min_text()))
		head.add_theme_color_override("font_color", STYLE.grace_dark.lightened(0.25))
		col.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		col.add_child(grid)
		for id in g[1]:
			var b := Button.new()
			b.custom_minimum_size = TILE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = Glossary.TOPICS[id]
			var inner := VBoxContainer.new()
			inner.set_anchors_preset(Control.PRESET_FULL_RECT)
			inner.alignment = BoxContainer.ALIGNMENT_CENTER
			inner.add_theme_constant_override("separation", 2)
			inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(inner)
			var pic := TextureRect.new()
			pic.texture = part_icon(id)
			pic.modulate = tint_of(PART_ICONS[id][1])
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(0, TILE_ICON)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(pic)
			var name := Label.new()
			name.text = Glossary.TOPICS[id]
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.clip_text = true
			name.add_theme_font_size_override("font_size", maxi(16, UiTheme.touch_min_text()))
			name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(name)
			b.pressed.connect(_open_tile.bind(id))
			grid.add_child(b)
			buttons[id] = b
	return scroll


## The part on show: its icon and heading, then the page.
func _build_part() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	if _phone:
		_to_list = Button.new()
		_to_list.text = "All parts"
		_to_list.custom_minimum_size = Vector2(150, 0)
		_to_list.pressed.connect(_close_tile)
		head.add_child(_to_list)
	_title_icon = TextureRect.new()
	_title_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_icon.custom_minimum_size = Vector2(44, 44)
	head.add_child(_title_icon)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color(STYLE.grace_dark, 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	# The page sits in a frame that lights gold while it is being read (the focus is on it).
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var idle := _frame_box(Color(STYLE.grace, 0.0))
	var lit := _frame_box(STYLE.grace)
	frame.add_theme_stylebox_override("panel", idle)
	box.add_child(frame)
	reader = ScrollContainer.new()
	reader.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reader.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reader.focus_mode = Control.FOCUS_ALL
	reader.set_meta("own_arrows", true)
	reader.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	reader.focus_entered.connect(func(): frame.add_theme_stylebox_override("panel", lit))
	reader.focus_exited.connect(func(): frame.add_theme_stylebox_override("panel", idle))
	frame.add_child(reader)
	return box


## The frame round the page: a thin rim of `rim` (clear while not read), room inside it.
static func _frame_box(rim: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(6)
	return sb


## Shows part `id` on the right (the list keeps its focus).
func show_part(id: StringName) -> void:
	if not Glossary.TOPICS.has(id):
		return
	if current == id and _content != null:
		return
	current = id
	for k in buttons:
		if buttons[k] is Button and (buttons[k] as Button).toggle_mode:
			(buttons[k] as Button).set_pressed_no_signal(k == id)
	var blocks := Glossary.blocks(id, CONFIG, STYLE.grace)
	_title_icon.texture = part_icon(id)
	_title_icon.modulate = tint_of(PART_ICONS[id][1])
	_title.text = blocks[0].title if not blocks.is_empty() and blocks[0].kind == &"heading" else Glossary.TOPICS[id]
	if _content != null:
		_content.queue_free()
	_content = page(id, text_size(), true)
	reader.add_child(_content)
	reader.scroll_vertical = 0
	if _list_scroll != null and buttons.has(id):
		_list_scroll.ensure_control_visible.call_deferred(_heads.get(id, buttons[id]))
		_list_scroll.ensure_control_visible.call_deferred(buttons[id])
	part_shown.emit(id)


func _read() -> void:
	reader.grab_focus()


func _open_tile(id: StringName) -> void:
	show_part(id)
	_tiles.visible = false
	_part_box.visible = true
	reader.grab_focus.call_deferred()


func _close_tile() -> void:
	_part_box.visible = false
	_tiles.visible = true
	if buttons.has(current):
		(buttons[current] as Control).grab_focus.call_deferred()


## Whether the view is a phone's page of tiles with a part open.
func part_open() -> bool:
	return _phone and _part_box.visible


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null:
		return
	if f == reader:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_left"):
			if _phone:
				_close_tile()
			elif buttons.has(current):
				(buttons[current] as Control).grab_focus()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
			reader.scroll_vertical += SCROLL_STEP * (1 if event.is_action_pressed("ui_down", true) else -1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_right"):
			get_viewport().set_input_as_handled()
		return
	if _phone and part_open() and f == _to_list and event.is_action_pressed("ui_cancel"):
		_close_tile()
		get_viewport().set_input_as_handled()
		return
	if not _phone and f is Button and buttons.values().has(f):
		if event.is_action_pressed("ui_right"):
			_read()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_left"):
			# Left has nothing to reach from the list; it never leaves the Glossary by accident.
			get_viewport().set_input_as_handled()


## The body text size: 17 on a desktop; on a phone its readable minimum and a step more (a part
## there has the whole width, and it scrolls rather than shrinks).
static func text_size() -> int:
	var phone := UiTheme.touch_min_text()
	return TEXT_SIZE if phone <= 0 else maxi(TEXT_SIZE, phone + PHONE_TEXT_LIFT)


## Part `id`'s icon (a texture the game already has).
static func part_icon(id: StringName) -> Texture2D:
	if not PART_ICONS.has(id):
		return null
	return _texture(PART_ICONS[id][0])


## An ArtStyle color by name, white for "".
static func tint_of(key: StringName) -> Color:
	if key == &"" or not (key in STYLE):
		return Color.WHITE
	var c = STYLE.get(key)
	return c if c is Color else Color.WHITE


static func _texture(spec: String) -> Texture2D:
	if spec.begins_with("stat:"):
		return StatMarks.icon(StringName(spec.substr(5)))
	if spec.begins_with("status:"):
		return SkillIcons.status_colored(STYLE, StringName(spec.substr(7)))
	if spec.begins_with("archetype:"):
		var path := "res://data/archetypes/%s.tres" % spec.substr(10)
		return ItemIcons.archetype_texture(load(path)) if ResourceLoader.exists(path) else null
	if spec.begins_with("rank:"):
		return ItemIcons.rank_texture(StringName(spec.substr(5)))
	return load(spec) if ResourceLoader.exists(spec) else null


## The icon of a term the Glossary writes in bold: {tex, tint}, or {} when it has none.
static func entry_icon(title: String) -> Dictionary:
	if TERM_ICONS.has(title):
		var spec: Array = TERM_ICONS[title]
		var tex := _texture(spec[0])
		return {"tex": tex, "tint": tint_of(spec[1])} if tex != null else {}
	var data := _data_icons()
	if data.has(title):
		return {"tex": data[title], "tint": Color.WHITE}
	return {}


## Icons of the terms read from the data: each race (its land's emblem), unit type (its rank), Fighter
## (its archetype's weapon), dungeon boss (its portrait, the boss rank when it has none) and unique (its piece).
static func _data_icons() -> Dictionary:
	if not _data_cache.is_empty():
		return _data_cache
	var out := {}
	for race in Glossary._races_in_order():
		for r in WorldRun.ALL:
			if r.unit_prefix == "%s_" % race.id:
				var tex := _texture(TimelineManager.emblem_path(r))
				if tex:
					out[race.display_name] = tex
				break
	for unit in Glossary._units_in_order():
		var tex := ItemIcons.rank_texture(unit.id)
		if tex:
			out[unit.display_name] = tex
	for race in Glossary._races_in_order():
		for f in RaceFighters.of_race(race.id):
			var path := "res://data/archetypes/%s.tres" % f.archetype
			if ResourceLoader.exists(path):
				var tex := ItemIcons.archetype_texture(load(path))
				if tex:
					out["%s, %s" % [f.display_name, f.epithet]] = tex
	for id in Glossary.BOSS_ORDER:
		var unit: UnitData = load(Glossary.UNITS_DIR + "%s.tres" % id)
		var face := ItemIcons.boss_texture(id)
		out[unit.display_name] = face if face != null else ItemIcons.rank_texture(&"boss")
	for u in Uniques.TABLE.uniques:
		if u.piece != null and ItemIcons.texture(u.piece) != null:
			out[u.display_name] = ItemIcons.texture(u.piece)
	_data_cache = out
	return out


## Part `id` as a column of headings, entries (icon, term, words), paragraphs and tables, its text at
## `size`. `skip_heading` leaves out the part's first heading (the view shows it as its title).
static func page(id: StringName, size := TEXT_SIZE, skip_heading := false) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	var blocks := Glossary.blocks(id, CONFIG, STYLE.grace)
	var first := true
	for b in blocks:
		if first and skip_heading and b.kind == &"heading":
			first = false
			continue
		first = false
		match b.kind:
			&"heading":
				var l := Label.new()
				l.text = b.title
				l.theme_type_variation = &"TitleLabel"
				l.add_theme_font_size_override("font_size", HEADING_SIZE + (size - TEXT_SIZE))
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				col.add_child(l)
			&"summary":
				var s := _rich("[i]%s[/i]" % b.text, size)
				s.add_theme_color_override("default_color", STYLE.grace_pale)
				col.add_child(s)
			&"entry":
				col.add_child(_entry(b.title, b.text, size))
			&"para", &"table":
				col.add_child(_indented(_rich(b.text, size)))
			&"lands":
				col.add_child(_lands(size))
			&"buff_rows":
				col.add_child(_buff_rows(size))
			&"attribute_rows":
				col.add_child(_attribute_rows(size))
	return col


## The Buffs table as rows (to-do sweep, 2026-11-12): each effect's icon in its colour and name,
## then a chip per tier with its arrows and value (BuffTiers, read from the data).
static func _buff_rows(size: int) -> Control:
	var col := VBoxContainer.new()
	col.name = "BuffRows"
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for effect in BuffTiers.Effect.values():
		var row := _picture_row(BuffIcons.ICONS[effect], BuffIcons.color(STYLE, effect), BuffIcons.NAMES[effect], "", size)
		row.set_meta(&"buff", effect)
		var tier := 1
		for v in BuffIcons.TIERS.steps(effect):
			var chip := _chip(Glossary.BUFF_FORMATS[effect] % v, tier, size, BuffIcons.ARROW, STYLE.buff_up)
			chip.add_to_group(&"glossary_chip")
			row.get_meta(&"words").add_child(chip)
			tier += 1
		col.add_child(row)
	return col


## The icon of each attribute by its effect (AttributeData.Effect's name): a picture the game already
## draws for the same idea (a buff, a status, a Skill shape, a card axis), and a tint ("" keeps its colours).
const ATTRIBUTE_ICONS := {
	"LIFESTEAL": ["res://art/icons/skills/heal.png", &"health"], "ADD_POISE": ["res://art/ui/buffs/poise.svg", &""],
	"INCREASE_ATTACK_SPEED": ["res://art/ui/buffs/action_speed.svg", &""], "ADD_HITSTUN": ["res://art/icons/cards/axis_hitstun.png", &""],
	"DECREASE_STAMINA_COST": ["res://art/ui/buffs/stamina.svg", &""], "ADD_SUPER_GAIN": ["res://art/icons/cards/mark_up.png", &""],
	"INCREASE_PROJECTILE_SPEED": ["res://art/icons/skills/missile.png", &"grace"], "DECREASE_SPECIAL_COOLDOWN": ["res://art/icons/skills/clock.png", &"grace"],
	"DECREASE_SUPER_COST": ["res://art/ui/buffs/cost.svg", &""], "INCREASE_STATUS_DURATION": ["res://art/icons/cards/axis_duration.png", &""],
	"INCREASE_DEFENSES": ["res://art/icons/armor/warlord_plate.png", &""], "ADD_HEALTH": ["res://art/icons/cards/stat_health.png", &""],
	"ADD_MANA_REGEN": ["res://art/ui/buffs/mana.svg", &""], "ADD_STAMINA_REGEN": ["res://art/ui/buffs/stamina.svg", &""],
	"ADD_SUPER_CAPACITY": ["res://art/icons/cards/mark_evolve.png", &""], "ADD_BUFF_SECONDS": ["res://art/icons/skills/clock.png", &"grace"],
	"ADD_MOVE_SPEED": ["res://art/ui/buffs/move_speed.svg", &""], "BARBS": ["res://art/icons/skills/thorns.png", &"grace"],
	"CHANCE_BLEEDING": ["status:bleeding", &""], "CHANCE_POISONED": ["status:poisoned", &""],
	"CHANCE_BURNING": ["status:burning", &""], "CHANCE_SLOWED": ["status:slowed", &""],
	"INCREASE_FINISHER_DAMAGE": ["res://art/icons/skills/crash.png", &"grace"], "INCREASE_MOMENTUM_SPEED": ["res://art/icons/skills/charge.png", &"grace"],
	"INCREASE_POISE_DAMAGE": ["res://art/icons/cards/axis_poise.png", &""], "ADD_REACH": ["res://art/icons/cards/axis_range.png", &""],
	"INCREASE_RIPOSTE_DAMAGE": ["res://art/icons/skills/palm.png", &"parry"], "DECREASE_BLOCK_STAMINA": ["res://art/icons/slots/off_hand.png", &""],
	"CHANCE_FREE_CAST": ["res://art/icons/skills/spark.png", &"grace"], "DECREASE_SPECIAL_STARTUP": ["res://art/icons/cards/axis_cast.png", &""],
	"SKILL_LIFESTEAL": ["res://art/icons/skills/heal_wave.png", &"health"], "ADD_MANA_ON_SKILL_HIT": ["res://art/icons/skills/orb.png", &"mana"],
	"ADD_SUPER_ON_SKILL_HIT": ["res://art/icons/skills/ki.png", &"grace"], "INCREASE_SKILL_AREA": ["res://art/icons/cards/axis_area.png", &""],
	"INCREASE_SKILL_HEALING": ["res://art/icons/cards/axis_heal.png", &""], "ADD_BARRIER_ON_CAST": ["res://art/icons/skills/rune_ring.png", &"grace"],
	"ADD_THORNS": ["res://art/icons/skills/thorns.png", &"grace"], "REDUCE_DASH_STAMINA": ["res://art/icons/skills/dash.png", &"grace"],
	"ADD_MAX_STAMINA": ["res://art/ui/buffs/stamina.svg", &""], "DECREASE_COOLDOWN_BODY": ["res://art/icons/skills/clock.png", &"grace"],
	"ADD_HEALTH_REGEN": ["res://art/icons/skills/bloom.png", &"health"], "ADD_BARRIER": ["res://art/icons/skills/glyph.png", &"grace"],
	"ADD_BARRIER_REFILL": ["res://art/icons/skills/sigil.png", &"grace"], "ADD_SUPER_WHEN_HIT": ["res://art/icons/skills/shockwave.png", &"grace"],
	"REDUCE_STATUS_TIME": ["res://art/icons/cards/boon_recovery.png", &""], "ADD_MAX_POISE": ["res://art/icons/cards/axis_poise.png", &""],
	"ADD_POTION_HEALING": ["res://art/icons/loot/potion_health.png", &""],
}
## The attributes' groups: what they work on, its picture and its name.
const ATTRIBUTE_SCOPES := [
	[AttributeData.Scope.ATTACKS, "res://art/icons/slots/main_hand.png", "On a weapon, for its attacks"],
	[AttributeData.Scope.SKILLS, "res://art/icons/skills/fireball.png", "On a weapon, for your Skills"],
	[AttributeData.Scope.BODY, "res://art/icons/slots/chest.png", "On armor"],
]


## The picture of attribute `a` and its tint.
static func attribute_icon(a: AttributeData) -> Dictionary:
	var spec: Array = ATTRIBUTE_ICONS.get(AttributeData.Effect.keys()[a.effect], [])
	if spec.is_empty():
		return {}
	var tex := _texture(spec[0])
	var tint := tint_of(spec[1])
	var buff := BuffIcons.KEYS.find(StringName(String(spec[0]).get_file().get_basename()))
	if String(spec[0]).begins_with("res://art/ui/buffs/") and buff >= 0:
		tint = BuffIcons.color(STYLE, buff)
	return {"tex": tex, "tint": tint} if tex != null else {}


## The Attributes table as rows (to-do sweep, 2026-11-12): grouped by what they work on, each with its
## picture, name, what it does, and a chip per size (one, two, three pips) with its value.
static func _attribute_rows(size: int) -> Control:
	var col := VBoxContainer.new()
	col.name = "AttributeRows"
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t: AttributeTable = GearAttributes.TABLE
	for group in ATTRIBUTE_SCOPES:
		var head := _picture_row(_texture(group[1]), STYLE.grace if String(group[1]).contains("/skills/") else Color.WHITE, group[2], "", size + 1)
		head.get_meta(&"name").add_theme_color_override("font_color", STYLE.grace)
		col.add_child(head)
		for g in t.gems:
			if g.retired_into != &"" or g.scope != group[0]:
				continue
			var look := attribute_icon(g)
			var row := _picture_row(look.get("tex"), look.get("tint", Color.WHITE), g.display_name,
				g.description.replace("{v}", "X"), size)
			row.set_meta(&"attribute", g.id)
			var unit := "%" if g.description.contains("{v}%") else ""
			for k in AttributeTable.SIZES:
				var chip := _chip(g.value_text(k) + unit, k + 1, size, null, STYLE.grace)
				chip.add_to_group(&"glossary_chip")
				row.get_meta(&"words").add_child(chip)
			col.add_child(row)
	return col


## A row of the picture tables: the icon, the name in gold, the words under it; the name's line is
## the meta "words" (the caller adds its chips there), its name label "name", its picture "pic".
static func _picture_row(tex: Texture2D, tint: Color, title: String, text: String, size: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(ENTRY_GAP))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := TextureRect.new()
	pic.texture = tex
	pic.modulate = tint
	pic.custom_minimum_size = Vector2(ENTRY_ICON, ENTRY_ICON) * ROW_ICON_SHARE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	# The name, then (added by the caller) its value chips on the same line, wrapping on a narrow page.
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 10)
	line.add_theme_constant_override("v_separation", 2)
	words.add_child(line)
	var name := Label.new()
	name.text = title
	name.add_theme_font_size_override("font_size", size)
	name.add_theme_color_override("font_color", STYLE.grace_pale)
	line.add_child(name)
	if text != "":
		var what := Label.new()
		what.text = text
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.add_theme_font_size_override("font_size", size - 2)
		what.add_theme_color_override("font_color", STYLE.bone)
		words.add_child(what)
	row.set_meta(&"words", line)
	row.set_meta(&"name", name)
	row.set_meta(&"pic", pic)
	return row


## A value chip: `marks` small marks before it (a buff's arrows, or diamonds for an attribute's size).
static func _chip(text: String, marks: int, size: int, mark: Texture2D, tint: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(STYLE.ink, 0.6)
	sb.border_color = Color(tint, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	chip.add_child(row)
	var pips := Control.new()
	var pip := float(size) * 0.55
	pips.custom_minimum_size = Vector2(marks * (pip + 1), size)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(func():
		for k in marks:
			var c := Vector2(k * (pip + 1) + pip * 0.5, pips.size.y * 0.5)
			if mark != null:
				pips.draw_texture_rect(mark, Rect2(c - Vector2(pip, pip) * 0.5, Vector2(pip, pip)), false, tint)
			else:
				var r := pip * 0.42
				pips.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), tint))
	row.add_child(pips)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size - 1)
	label.add_theme_color_override("font_color", STYLE.bone)
	row.add_child(label)
	return chip


static func _rich(bbcode: String, size: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.fit_content = true
	t.scroll_active = false
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("normal_font_size", size)
	t.add_theme_font_size_override("bold_font_size", size)
	t.add_theme_font_size_override("italics_font_size", size)
	t.add_theme_font_size_override("bold_italics_font_size", size)
	t.add_theme_font_size_override("mono_font_size", size)
	t.add_theme_color_override("default_color", STYLE.bone)
	# The inline status and stat icons grow with the words (they are written for 17 px text).
	t.text = bbcode.replace("[img=18 ", "[img=%d " % (size + INLINE_ICON_LIFT)) if size != TEXT_SIZE else bbcode
	return t


## A paragraph lined up with the entries' words (past the icon column).
static func _indented(c: Control) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(ENTRY_ICON + ENTRY_GAP))
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(c)
	return m


## One term: its icon (or an empty column), the term in gold and what it means under it.
static func _entry(title: String, text: String, size: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(ENTRY_GAP))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var look := entry_icon(title)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(ENTRY_ICON, ENTRY_ICON)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not look.is_empty():
		pic.texture = look.tex
		pic.modulate = look.tint
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name := Label.new()
	name.text = title
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_font_size_override("font_size", TITLE_SIZE + (size - TEXT_SIZE))
	name.add_theme_color_override("font_color", STYLE.grace_pale)
	col.add_child(name)
	if text != "":
		col.add_child(_rich(text, size))
	return row


## The lands strip: each land's emblem, name, levels and god, and the faces of its four field bosses
## (all from `WorldRun.REGIONS` and art/icons/bosses/).
static func _lands(size: int) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	var head := Label.new()
	head.text = "The lands"
	head.theme_type_variation = &"TitleLabel"
	head.add_theme_font_size_override("font_size", HEADING_SIZE + (size - TEXT_SIZE))
	col.add_child(head)
	var lands: Array[WorldRegion] = WorldRun.REGIONS.duplicate()
	lands.sort_custom(func(a: WorldRegion, b: WorldRegion): return a.levels.x < b.levels.x)
	for region in lands:
		var tint := TimelineManager.land_color(region)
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
		col.add_child(band)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		band.add_child(row)
		var emblem := TextureRect.new()
		emblem.texture = _texture(TimelineManager.emblem_path(region))
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.custom_minimum_size = Vector2(LAND_EMBLEM, LAND_EMBLEM)
		emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(emblem)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", 0)
		row.add_child(words)
		var name := Label.new()
		name.text = region.name
		name.add_theme_font_size_override("font_size", TITLE_SIZE + (size - TEXT_SIZE))
		name.add_theme_color_override("font_color", STYLE.bone)
		words.add_child(name)
		var levels := Label.new()
		levels.text = "Levels %d to %d" % [region.levels.x, region.levels.y]
		levels.add_theme_font_size_override("font_size", size - 2)
		levels.add_theme_color_override("font_color", STYLE.bone)
		words.add_child(levels)
		if region.arena != null and region.arena.god != null:
			var god := Label.new()
			god.text = region.arena.god.display_name
			god.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			god.add_theme_font_size_override("font_size", size - 2)
			god.add_theme_color_override("font_color", STYLE.grace)
			words.add_child(god)
		for id in region.boss_camps:
			var face := TextureRect.new()
			face.texture = _texture(TimelineManager.portrait_path(region, id))
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.custom_minimum_size = Vector2(LAND_FACE, LAND_FACE)
			face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			face.tooltip_text = WorldRun.boss_name(region, id)
			face.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(face)
		# The god last, a little larger, on a gold disc (to-do sweep, 2026-11-12).
		if region.arena != null and region.arena.god != null:
			var god_face := TextureRect.new()
			god_face.name = "God"
			god_face.texture = ItemIcons.boss_texture(region.arena.god.unit)
			god_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			god_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			god_face.custom_minimum_size = Vector2(LAND_FACE, LAND_FACE) * GOD_FACE_SHARE
			god_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			god_face.tooltip_text = region.arena.god.display_name
			god_face.mouse_filter = Control.MOUSE_FILTER_PASS
			god_face.draw.connect(func():
				var r := minf(god_face.size.x, god_face.size.y) * 0.5
				god_face.draw_arc(god_face.size * 0.5, r - 1.0, 0, TAU, 32, STYLE.grace, 2.0))
			row.add_child(god_face)
	return col
