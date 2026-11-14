class_name MenuHeader
extends HBoxContainer
## The title row every Kingdom menu shares (2026-11-01, docs/design/menu-ui.md):
## the screen's title on the left, then the character's strip (name and level, an
## XP bar, Health, Stamina and Mana, gold) and a Stats button that opens every
## number of the character over the menu (Tab, or the pad's View button).
## A menu puts `MenuHeader.new()` where its title label was, keeps writing
## `header.title.text`, calls `show_character` when it opens and when the gold
## or the gear changes, and adds its own tabs and Close button after it.

const Glossary := preload("res://scripts/game/glossary.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const XP: XpConfig = preload("res://data/xp_config.tres")
## A character name of this many letters is shown whole.
const NAME_LETTERS := 12
const STATS_SIZE := Vector2(520, 560)
## The room left between the Stats panel and the view's edge on a small view.
const STATS_GAP := 8.0

var title: Label
## Compact: the name, level and gold only, for a menu that lists the numbers itself.
var compact := false:
	set(value):
		compact = value
		title.custom_minimum_size.x = 110 if value else 240
		_vitals.visible = not value and not UiTheme.small_screen()
		_xp.visible = not value
		_stats_button.visible = not value and _sheet != null
## The node the Stats panel is added to (the menu's root, so it covers the menu).
var overlay_parent: Control
var _strip: HBoxContainer
var _badge: YardBadge
var _name: Label
var _level: Label
var _xp: ProgressBar
var _vitals: Label
var _gold: Label
var _stats_button: Button
var _help_button: Button
## The "?" button's picture of its part, in px.
const HELP_ICON := 26


## A "?" whose hover tip is a picture row: the part's icon and its name (not a plain text tip).
class HelpButton extends Button:
	func _make_custom_tooltip(for_text: String) -> Object:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var pic := TextureRect.new()
		pic.texture = icon
		pic.modulate = get_theme_color("icon_normal_color")
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(28, 28)
		row.add_child(pic)
		var words := Label.new()
		words.text = for_text
		row.add_child(words)
		return row
## The Glossary part its "?" button opens (`Glossary.TOPICS`); "" hides the button.
var help_topic := &"":
	set(value):
		help_topic = value
		if _help_button != null:
			_help_button.visible = value != &""
			_help_button.tooltip_text = "What this means: %s" % Glossary.TOPICS.get(value, "")
			# The part's own picture beside the "?" (to-do sweep, 2026-11-12): the same icon its Glossary part wears.
			_help_button.icon = GlossaryView.part_icon(value) if value != &"" else null
			var tint := GlossaryView.tint_of(GlossaryView.PART_ICONS[value][1]) if GlossaryView.PART_ICONS.has(value) else Color.WHITE
			for state in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"]:
				_help_button.add_theme_color_override(state, tint)
var _panel: PanelContainer
var _stats: CharacterStatsPanel
var _sheet: CharacterSheet
var _rules: StatRules


func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title = Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = 120 if UiTheme.small_screen() else 240
	add_child(title)
	_badge = YardBadge.new()
	_badge.visible = false
	add_child(_badge)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 12)
	add_child(_strip)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 2)
	_strip.add_child(who)
	var who_row := HBoxContainer.new()
	who_row.add_theme_constant_override("separation", 8)
	who.add_child(who_row)
	# A long name is cut short (a name can be 24 characters) so the strip keeps its width
	# and the menu's Close button stays on screen; the level always shows.
	_name = _label(who_row, STYLE.grace_pale, 16)
	# Up to NAME_LETTERS letters the name is never cut (round 7): the strip gives up its
	# Health line and its gold before the name or the title is cut (`_fit`). A longer name
	# is trimmed so the strip keeps its width.
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_level = _label(who_row, STYLE.grace_pale, 16)
	_xp = ProgressBar.new()
	_xp.show_percentage = false
	_xp.custom_minimum_size = Vector2(110 if UiTheme.small_screen() else 190, 7)
	_xp.add_theme_stylebox_override("background", _box(STYLE.stone_dark))
	_xp.add_theme_stylebox_override("fill", _box(STYLE.grace))
	who.add_child(_xp)
	_vitals = _label(_strip, STYLE.bone, 16)
	# On a phone the numbers are one tap away (Stats) and the room goes to the
	# tabs and the Close button.
	_vitals.visible = not UiTheme.small_screen()
	_gold = _label(_strip, STYLE.grace, 16)
	_stats_button = Button.new()
	_stats_button.text = "Stats"
	_stats_button.tooltip_text = "Every number of the character (Tab)"
	_stats_button.custom_minimum_size = Vector2(90, 44)
	_stats_button.pressed.connect(toggle_stats)
	add_child(_stats_button)
	_help_button = HelpButton.new()
	_help_button.text = "?"
	_help_button.expand_icon = true
	_help_button.add_theme_constant_override("icon_max_width", HELP_ICON)
	_help_button.custom_minimum_size = Vector2(44, 44)
	_help_button.visible = false
	_help_button.pressed.connect(func(): HelpPopup.show_topic(_help_button, help_topic))
	add_child(_help_button)


var _fit_key := ""
var _gold_wanted := false


## The title and the character's name are never cut: when the row is too narrow the
## strip drops what it can spare, in this order: the Health / Stamina / Mana line, the
## gold, then the XP bar shrinks. Runs when the text or the width changes.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var key := "%s|%s|%s|%s|%d|%s" % [title.text, _name.text, _vitals.text, _gold.text, int(size.x), compact]
	if key != _fit_key:
		_fit_key = key
		_fit()


func _name_cap() -> float:
	return _name.get_theme_font("font").get_string_size("W".repeat(NAME_LETTERS), HORIZONTAL_ALIGNMENT_LEFT, -1,
		_name.get_theme_font_size("font_size")).x * 0.8


func _text_w(l: Label) -> float:
	return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		l.get_theme_font_size("font_size")).x + 6.0


func _fit() -> void:
	if compact or not _strip.visible:
		return
	var sep := 12.0
	var title_w := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		UiTheme.TITLE_SIZE).x + 8.0
	var buttons := 0.0
	for b in [_stats_button, _help_button]:
		if b.visible:
			buttons += sep + b.get_combined_minimum_size().x
	var who_w := _name.custom_minimum_size.x + 8.0 + _text_w(_level)
	var vitals_w := _text_w(_vitals) + sep
	var gold_w := _text_w(_gold) + sep
	var avail := size.x - sep - buttons - title_w - who_w
	var phone := UiTheme.small_screen()
	var show_gold := _gold_wanted and gold_w <= avail
	if show_gold:
		avail -= gold_w
	var show_vitals := not phone and vitals_w <= avail
	_vitals.visible = show_vitals
	_gold.visible = show_gold
	_xp.custom_minimum_size.x = 80.0


func _label(parent: Control, color: Color, size: int) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


static func _box(color: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	return b


## Shows the courtyard building `id`'s level and perk as a small badge (the stop's menu; castle management, section 4);
## &"" hides it. `yard` is {building id: level}, KingdomDues.my_yard.
func show_yard(id: StringName, yard: Dictionary) -> void:
	if id == &"":
		_badge.visible = false
		return
	_badge.show_building(id, int(yard.get(str(id), 1)))


## Shows `sheet`'s name, level, XP, vitals and, when `gold` is 0 or more, the
## account's gold. Cheap; call it whenever the menu refreshes.
func show_character(sheet: CharacterSheet, gold := -1, rules: StatRules = null) -> void:
	_sheet = sheet
	_rules = rules if rules else (CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new())
	_strip.visible = sheet != null
	_stats_button.visible = sheet != null and not compact
	if sheet == null:
		return
	var p := sheet.to_preset(CATALOG.presets, BASE)
	_name.text = sheet.name
	_name.tooltip_text = sheet.name
	_name.custom_minimum_size.x = minf(_text_w(_name), _name_cap())
	_level.text = "Lv %d" % sheet.level
	var need := XpRules.xp_to_next(XP, sheet.level, _rules.max_level)
	_xp.max_value = maxi(need, 1)
	_xp.value = need if need <= 0 else sheet.xp
	_xp.tooltip_text = "Highest level" if need <= 0 else "%d / %d XP" % [sheet.xp, need]
	var parts := PackedStringArray(["Health %d" % _rules.max_health(p), "Stamina %d" % _rules.max_stamina(p)])
	if p.has_mana():
		parts.append("Mana %d" % _rules.max_mana(p))
	_vitals.text = "   ".join(parts)
	_fit_key = ""
	_gold_wanted = gold >= 0
	_gold.visible = _gold_wanted
	_gold.text = "%d gold" % gold
	if _panel and _panel.visible:
		_fill_stats()


func is_stats_open() -> bool:
	return _panel != null and _panel.visible


func toggle_stats() -> void:
	if _sheet == null:
		return
	if _panel == null:
		_build_panel()
	_panel.visible = not _panel.visible
	if _panel.visible:
		_fill_stats()
		_place_panel()
		if not get_viewport().size_changed.is_connected(_place_panel):
			get_viewport().size_changed.connect(_place_panel)


## The Stats panel in the middle of the view, no bigger than the view.
func _place_panel() -> void:
	if _panel == null or not _panel.is_inside_tree():
		return
	var view := _panel.get_viewport_rect().size
	var size := STATS_SIZE.min(view - Vector2(STATS_GAP, STATS_GAP) * 2.0)
	_panel.custom_minimum_size = size
	_panel.size = size
	_panel.global_position = ((view - size) / 2.0).round()


func close_stats() -> void:
	if is_stats_open():
		_panel.visible = false


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = STATS_SIZE
	# Placed in the middle of the view by its own numbers (_place_panel), never by its parent's box: a menu
	# whose root had no size yet put the panel half off the screen's corner (the Kingdom bank, 2026-11-13).
	_panel.top_level = true
	_panel.visible = false
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var heading := Label.new()
	heading.theme_type_variation = &"TitleLabel"
	heading.text = "Stats"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var close := Button.new()
	close.text = UiTheme.close_text("Tab / B")
	close.pressed.connect(close_stats)
	top.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)
	_stats = CharacterStatsPanel.new()
	_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_stats)
	(overlay_parent if overlay_parent else get_parent()).add_child(_panel)


func _fill_stats() -> void:
	var rows := CharacterStats.rows(_sheet.to_preset(CATALOG.presets, BASE), _rules, CONFIG)
	_stats.show_rows(CharacterStats.compare(rows, rows))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var toggle: bool = (key and event.physical_keycode == KEY_TAB) or (event is InputEventJoypadButton
			and event.pressed and event.button_index == JOY_BUTTON_BACK)
	if toggle and (_sheet != null):
		get_viewport().set_input_as_handled()
		toggle_stats()
	elif is_stats_open() and (event.is_action_pressed("ui_cancel") or (key and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)):
		get_viewport().set_input_as_handled()
		close_stats()
