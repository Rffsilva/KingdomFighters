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
const STATS_SIZE := Vector2(520, 560)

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
var _name: Label
var _level: Label
var _xp: ProgressBar
var _vitals: Label
var _gold: Label
var _stats_button: Button
var _help_button: Button
## The Glossary part its "?" button opens (`Glossary.TOPICS`); "" hides the button.
var help_topic := &"":
	set(value):
		help_topic = value
		if _help_button != null:
			_help_button.visible = value != &""
			_help_button.tooltip_text = "What this means: %s" % Glossary.TOPICS.get(value, "")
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
	title.custom_minimum_size.x = 120 if UiTheme.small_screen() else 240
	add_child(title)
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
	_help_button = Button.new()
	_help_button.text = "?"
	_help_button.custom_minimum_size = Vector2(44, 44)
	_help_button.visible = false
	_help_button.pressed.connect(func(): HelpPopup.show_topic(_help_button, help_topic))
	add_child(_help_button)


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
	_level.text = "Lv %d" % sheet.level
	var need := XpRules.xp_to_next(XP, sheet.level, _rules.max_level)
	_xp.max_value = maxi(need, 1)
	_xp.value = need if need <= 0 else sheet.xp
	_xp.tooltip_text = "Highest level" if need <= 0 else "%d / %d XP" % [sheet.xp, need]
	var parts := PackedStringArray(["Health %d" % _rules.max_health(p), "Stamina %d" % _rules.max_stamina(p)])
	if p.has_mana():
		parts.append("Mana %d" % _rules.max_mana(p))
	_vitals.text = "   ".join(parts)
	_gold.visible = gold >= 0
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


func close_stats() -> void:
	if is_stats_open():
		_panel.visible = false


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = STATS_SIZE
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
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
	close.text = UiTheme.keyed("Close", "Tab / B")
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
