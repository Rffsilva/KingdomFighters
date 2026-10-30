extends CanvasLayer
## The Training Room menu. Esc or the gamepad's Menu button opens and closes
## it; the game is paused while it's open. Five tabs:
## - Training: dummy type, race, unit and rank, Stamina, Mana and Super gauge,
##   hitboxes, frame-by-frame, reset.
## - Presets: ready-made characters (the training catalog's presets). Loading
##   one puts its whole loadout on the player and resets.
## - Character: the player's stats, weapons (main and off hand), armor, Specials, Supers and
##   Ultimate of each weapon set, from the training catalog (data/training_catalog.tres).
##   Weapons and Skills show their class. A change resets.
## - Info: the weapon sets and defenses of the player (CharacterInfo).
## - Settings: volume and rebinding every action (SettingsPage).
## "Main menu" leaves the Training Room.
## On a gamepad: D-pad or left stick to move, A to pick, B to close, LB / RB
## to switch tabs.

const ON_OFF := ["Normal", "Infinite"]
const RANKS := ["Normal", "Champion", "Elite", "Boss"]
## The values the Character tab offers for each stat.
const STAT_VALUES := [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]
const LEVEL_VALUES := [1, 5, 10, 15, 20, 25, 30]
## The side of the icons in the Character tab's choices, in px.
const ICON_SIDE := 32
## The width of the Character tab's gems label, in pixels.
const GEMS_WIDTH := 520
## The Presets tab's tile grid.
const PRESET_COLUMNS := 4
const PRESET_TILE := 54
const TrainingRoom := preload("res://scripts/game/training_room.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const MAIN_MENU := "res://scenes/main_menu.tscn"

var room: TrainingRoom

var _panel: Control
var _tabs: TabContainer
var _hint: Label
var _controls: SettingsPage
var _info: CharacterPage
var _resume: Button
## The Character tab's Power line, refreshed after every change.
var _power: Label
var _gems: Label
## The Character tab's weapon and Skill drop-downs, each with its options, whose
## names carry the damage the loadout deals and are rewritten when it changes.
var _damage_choices: Array = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputBindings.add_gamepad_ui_buttons()
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_panel.visible = true
	get_tree().paused = true
	room.touch.release_all()
	room.touch.visible = false
	_controls.refresh()
	_info.show_fighters(room.sim, [room.sim.fighters[0]] as Array[FighterState])
	_resume.text = "Resume  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_START)
	_hint.text = "Gamepad: %s / %s switch tabs, %s closes." % [Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER),
		Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER), Gamepads.button_name(JOY_BUTTON_B)]
	_focus_tab()


func close() -> void:
	_controls.cancel_capture()
	_panel.visible = false
	get_tree().paused = false
	# Inputs still held from the menu (e.g. A on "Resume") don't count as new
	# presses in the game.
	room.bindings.poll()
	room.touch.visible = room.touch.wants_visible()


func _input(event: InputEvent) -> void:
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	toggle = toggle or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if toggle:
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	if not is_open():
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B:
				close()
			JOY_BUTTON_LEFT_SHOULDER:
				_switch_tab(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_switch_tab(1)
			_:
				return
		get_viewport().set_input_as_handled()


func _switch_tab(step: int) -> void:
	_tabs.current_tab = posmod(_tabs.current_tab + step, _tabs.get_tab_count())


## Focuses the first control of the open tab, so a gamepad can steer it.
func _focus_tab() -> void:
	var first := _first_focusable(_tabs.get_current_tab_control())
	if first:
		first.grab_focus()


static func _first_focusable(node: Node) -> Control:
	if node is Control and node.focus_mode == Control.FOCUS_ALL and node.is_visible_in_tree():
		return node
	for child in node.get_children():
		var found := _first_focusable(child)
		if found:
			return found
	return null


# --- Building the UI ---

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)

	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.tabs(), MenuHints.BACK])
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(820, 640)
	center.add_child(box)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var title := Label.new()
	title.text = "Training Room"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 14)
	column.add_child(_hint)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Gamepads switch tabs with LB / RB, so focus stays in the pages.
	_tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	_tabs.tab_changed.connect(func(_tab): _focus_tab.call_deferred())
	column.add_child(_tabs)
	_tabs.add_child(_build_training_tab())
	_tabs.add_child(_build_presets_tab())
	_tabs.add_child(_build_character_tab())
	_tabs.add_child(_build_info_tab())
	_controls = SettingsPage.new(room.bindings)
	_tabs.add_child(_controls)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	_resume = Button.new()
	_resume.custom_minimum_size = Vector2(0, 44)
	_resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume.pressed.connect(close)
	buttons.add_child(_resume)
	var leave := Button.new()
	leave.text = "Main menu"
	leave.custom_minimum_size = Vector2(200, 44)
	leave.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file(MAIN_MENU))
	buttons.add_child(leave)
	BuildInfo.add_label(column)


func _build_info_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "Info"
	_info = CharacterPage.new()
	# LB / RB already switch this menu's tabs.
	_info.shoulder_tabs = false
	page.add_child(_info)
	return page


func _build_training_tab() -> Control:
	# A scrolling page, so the menu stays inside the screen however many options it holds.
	var scroll := ScrollContainer.new()
	scroll.name = "Training"
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)

	_add_choice(grid, "Dummy", TrainingRoom.DUMMY_TYPE_NAMES, room.dummy_type,
		func(i):
			room.dummy_type = i
			room.reset())
	var races: Array[String] = []
	for race in TrainingRoom.RACES:
		races.append(race.display_name)
	_add_choice(grid, "Dummy race", races, room.dummy_race,
		func(i):
			room.dummy_race = i
			room.reset())
	_add_choice(grid, "Dummy unit", TrainingRoom.UNIT_NAMES, room.dummy_unit,
		func(i):
			room.dummy_unit = i
			room.reset())
	_add_choice(grid, "Dummy Fighter", TrainingRoom.FIGHTER_NAMES, room.dummy_fighter,
		func(i):
			room.dummy_fighter = i
			room.reset())
	_add_choice(grid, "Dummy drops", TrainingRoom.DROP_NAMES, room.dummy_drops,
		func(i):
			room.dummy_drops = i
			room.reset())
	var dummy_levels: Array = LEVEL_VALUES.map(func(v): return str(v))
	_add_choice(grid, "Dummy level", dummy_levels, maxi(LEVEL_VALUES.find(room.dummy_level), 0),
		func(i):
			room.dummy_level = LEVEL_VALUES[i]
			room.reset())
	var weapons: Array[String] = ["Unit's own"]
	for w in TrainingRoom.SOLDIER_WEAPONS:
		weapons.append(w.display_name)
	_add_choice(grid, "Dummy weapon", weapons, room.dummy_weapon,
		func(i):
			room.dummy_weapon = i
			room.reset())
	_add_choice(grid, "Dummy rank (no unit)", RANKS, room.dummy_rank,
		func(i):
			room.dummy_rank = i
			room.apply_options())
	_add_choice(grid, "Stamina", ON_OFF, int(room.infinite_stamina),
		func(i):
			room.infinite_stamina = i == 1
			room.apply_options())
	_add_choice(grid, "Mana", ON_OFF, int(room.infinite_mana),
		func(i):
			room.infinite_mana = i == 1
			room.apply_options())
	_add_choice(grid, "Super gauge", TrainingRoom.SUPER_MODE_NAMES, room.super_mode,
		func(i):
			room.super_mode = i
			room.apply_options()
			room.fill_super_gauges())
	_add_toggle(grid, "Show hitboxes", room.view.show_hitboxes,
		func(on): room.view.show_hitboxes = on)
	_add_toggle(grid, "Frame by frame (step with \"Step one frame\")", room.frame_by_frame,
		func(on):
			room.frame_by_frame = on
			room.apply_options())

	grid.add_child(Control.new())
	var reset := Button.new()
	reset.text = "Reset positions"
	reset.custom_minimum_size = Vector2(0, 44)
	reset.pressed.connect(func(): room.reset())
	grid.add_child(reset)
	return scroll


func _build_presets_tab() -> Control:
	var page := HBoxContainer.new()
	page.name = "Presets"
	page.add_theme_constant_override("separation", 14)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(PRESET_COLUMNS * (PRESET_TILE + 6) + 12, 0)
	page.add_child(scroll)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	scroll.add_child(left)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	page.add_child(detail)
	var title := _label("")
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 22)
	detail.add_child(title)
	var body := _label("")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	detail.add_child(body)
	var load_hint := _label("")
	load_hint.add_theme_color_override("font_color", STYLE.grace_pale)
	detail.add_child(load_hint)
	var characters := CharacterRoster.playable(TrainingRoom.CATALOG.presets, TrainingRoom.PLAYER)
	var presets := _by_archetype(TrainingRoom.CATALOG.presets)
	for group in [["Your characters", characters], ["Presets", presets]]:
		if group[1].is_empty():
			continue
		if not characters.is_empty():
			left.add_child(_label(group[0]))
		var grid := GridContainer.new()
		grid.columns = PRESET_COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		left.add_child(grid)
		for p in group[1]:
			var tile := ItemTile.of(p.main_hand(), 0, "", PRESET_TILE)
			tile.pressed.connect(_load_preset.bind(p))
			tile.focus_entered.connect(func():
				title.text = p.display_name
				body.text = preset_card(p, p in characters)
				load_hint.text = "%s loads it." % Gamepads.button_name(JOY_BUTTON_A))
			grid.add_child(tile)
	return page


## The name the worn pieces share ("Jotun King" for "Jotun King Helm" and the
## rest), or the first piece's when they share none.
static func _armor_set_name(worn: PackedStringArray) -> String:
	var words := worn[0].split(" ")
	var shared := 0
	while shared < words.size() - 1 and worn.size() > 1:
		var ok := true
		for w in worn:
			var other := w.split(" ")
			if shared >= other.size() or other[shared] != words[shared]:
				ok = false
		if not ok:
			break
		shared += 1
	return " ".join(words.slice(0, shared)) if shared > 0 else worn[0]


## The presets with the same archetype side by side (the first word of the
## name), in the order the archetypes first appear.
static func _by_archetype(presets: Array[FighterStats]) -> Array[FighterStats]:
	var order: Array[String] = []
	for p in presets:
		var key := p.display_name.get_slice(" ", 0)
		if key not in order:
			order.append(key)
	var out: Array[FighterStats] = []
	for key in order:
		for p in presets:
			if p.display_name.get_slice(" ", 0) == key:
				out.append(p)
	return out


## The short card shown for the focused preset: weapons, armor, stats, the
## totals they give and the equipped Skills.
static func preset_card(p: FighterStats, is_character := false) -> String:
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	var stats := PackedStringArray()
	for k in TrainingRoom.STAT_KEYS.size():
		var v := int(p.get(TrainingRoom.STAT_KEYS[k]))
		if v > 0:
			stats.append("%s %d" % [TrainingRoom.STAT_NAMES[k], v])
	var hands := PackedStringArray()
	for w in [p.main_hand(), p.off_hand]:
		if w:
			hands.append(w.display_name)
	var worn := PackedStringArray()
	for piece in p.armor():
		worn.append(piece.display_name)
	var totals := "Health %d  Mana %d  Stamina %d" % [rules.max_health(p), rules.max_mana(p), rules.max_stamina(p)]
	if p.max_barrier(rules) > 0:
		totals += "  Barrier %d" % p.max_barrier(rules)
	if p.total_defense(rules) > 0:
		totals += "  Defense %d" % p.total_defense(rules)
	var lines := PackedStringArray(["Level %d  ·  %s" % [p.level, ", ".join(stats) if not stats.is_empty() else "no stats"]])
	lines.append("Weapons: %s" % (" + ".join(hands) if not hands.is_empty() else "Fists"))
	lines.append("Armor: %s" % (_armor_set_name(worn) if not worn.is_empty() else "none"))
	lines.append(totals)
	lines.append("Specials: %s" % _names(p.specials_of()))
	lines.append("Super: %s" % _names(p.supers_of()))
	lines.append("Ultimate: %s" % (p.ultimate_of().display_name if p.ultimate_of() else "None"))
	if is_character:
		lines.append("Gear from the closest archetype until picked.")
	return "\n".join(lines)


## What a preset carries: its level and stats, what they give, its armor,
## each weapon set with its Skills, and the other Skills it learned.
static func preset_summary(p: FighterStats, with_learned := true) -> String:
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	var stats := PackedStringArray()
	for k in TrainingRoom.STAT_KEYS.size():
		var v := int(p.get(TrainingRoom.STAT_KEYS[k]))
		if v > 0:
			stats.append("%s %d" % [TrainingRoom.STAT_NAMES[k], v])
	var lines := PackedStringArray(["Level %d: %s" % [p.level, ", ".join(stats) if not stats.is_empty() else "no stats"]])
	var totals := "Health %d, Mana %d, Stamina %d" % [rules.max_health(p), rules.max_mana(p), rules.max_stamina(p)]
	if p.max_barrier(rules) > 0:
		totals += ", Barrier %d" % p.max_barrier(rules)
	if p.total_defense(rules) > 0:
		totals += ", Defense %d" % p.total_defense(rules)
	if p.glancing_percent(rules) > 0:
		totals += ", Delayed damage %d%%" % p.glancing_percent(rules)
	lines.append("%s.  Weight %d / %d" % [totals, p.equip_weight(), rules.carry_capacity(p)])
	var worn := PackedStringArray()
	for piece in p.armor():
		worn.append(piece.display_name)
	lines.append("Armor: %s" % (", ".join(worn) if not worn.is_empty() else "none"))
	var hands := PackedStringArray()
	for w in [p.main_hand(), p.off_hand]:
		if w:
			hands.append(w.display_name)
	lines.append("%s.  Power %s" % [" + ".join(hands) if not hands.is_empty() else "Fists",
		_percent(_set_power(p, rules))])
	lines.append("    Specials: %s" % _names(p.specials_of()))
	lines.append("    Super: %s.  Ultimate: %s" % [_names(p.supers_of()),
		p.ultimate_of().display_name if p.ultimate_of() else "None"])
	var gems := GearGems.worn_summary(p)
	if not gems.is_empty():
		lines.append("Gems: %s" % "   ".join(gems))
	var spare := PackedStringArray()
	var equipped: Array = []
	equipped.append_array(p.specials_of() + p.supers_of())
	equipped.append(p.ultimate_of())
	for a in p.learned_specials + p.learned_supers + p.learned_ultimates:
		if a and not equipped.has(a):
			spare.append(a.display_name)
	if with_learned and not spare.is_empty():
		lines.append("Also learned: %s" % ", ".join(spare))
	return "\n".join(lines)


## Power (hundredths of a percent): the scaling bonus of the attacking
## weapons (StatRules.power).
static func _set_power(p: FighterStats, rules: StatRules) -> int:
	return rules.power(p.attack_weapons(TrainingRoom.CONFIG.default_weapon), p)


## Hundredths of a percent as "+73.37%".
static func _percent(hundredths: int) -> String:
	return "+%d.%02d%%" % [hundredths / 100, hundredths % 100]


## The Character tab's Power line for `p`.
static func power_text(p: FighterStats) -> String:
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	return _percent(_set_power(p, rules))


## The gems on the worn gear, by where they work ("None" without any).
static func gems_text(p: FighterStats) -> String:
	var lines := GearGems.worn_summary(p)
	return "\n".join(lines) if not lines.is_empty() else "None"


func _refresh_power() -> void:
	if _power:
		var p: FighterStats = TrainingRoom.PLAYER.duplicate()
		room.apply_loadout(p)
		_power.text = power_text(p)
		_gems.text = gems_text(p)
		for entry in _damage_choices:
			for k in entry.options.size():
				if entry.options[k] != null:
					entry.choice.set_item_text(k, _item_name(entry.options[k], p))


static func _names(actions: Array[ActionData]) -> String:
	var out := PackedStringArray()
	for a in actions:
		out.append(a.display_name if a else "None")
	return ", ".join(out)


## Puts the preset on the player, resets, and rebuilds the Character tab so
## it shows the new loadout.
func _load_preset(p: FighterStats) -> void:
	room.load_preset(p)
	room.reset()
	var old := _tabs.get_node("Character")
	var index := old.get_index()
	_tabs.remove_child(old)
	old.queue_free()
	var page := _build_character_tab()
	_tabs.add_child(page)
	_tabs.move_child(page, index)
	_tabs.current_tab = _tabs.get_node("Presets").get_index()


## `values` (ascending) with `current` slotted in when it is not there.
static func _values_with(values: Array, current: int) -> Array:
	var out := values.duplicate()
	if not out.has(current):
		out.append(current)
		out.sort()
	return out


func _build_character_tab() -> Control:
	_damage_choices.clear()
	var scroll := ScrollContainer.new()
	scroll.name = "Character"
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var catalog := TrainingRoom.CATALOG

	# Power: the scaling bonus of typed Skills, from both hands.
	grid.add_child(_label("Power"))
	_power = _label("")
	grid.add_child(_power)
	grid.add_child(_label("Gems"))
	_gems = _label("")
	_gems.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gems.custom_minimum_size = Vector2(GEMS_WIDTH, 0)
	grid.add_child(_gems)
	_refresh_power()

	# Level and stats (see StatRules for what each one does).
	# A preset's stats are rarely round numbers: the list holds the current value too.
	var level_values := _values_with(LEVEL_VALUES, room.loadout_level)
	_add_choice(grid, "Level", level_values.map(func(v): return str(v)), level_values.find(room.loadout_level),
		func(i):
			room.loadout_level = level_values[i]
			room.reset())
	for k in TrainingRoom.STAT_NAMES.size():
		var stat_values := _values_with(STAT_VALUES, room.loadout_stats[k])
		_add_choice(grid, TrainingRoom.STAT_NAMES[k], stat_values.map(func(v): return str(v)),
			stat_values.find(room.loadout_stats[k]),
			func(i):
				room.loadout_stats[k] = stat_values[i]
				room.reset())

	# Main hand: any weapon but an off hand. Off hand: a Shield, Seal,
	# Catalyst or Buckler (ignored next to a two-handed weapon).
	var main_hand: Array = [null]
	var off_hand: Array = [null]
	for w in catalog.weapons:
		if w.is_off_hand():
			off_hand.append(w)
		else:
			main_hand.append(w)
	_add_resource_choice(grid, "Main hand", main_hand, "Empty", room.loadout_weapon,
		func(w): room.loadout_weapon = w)
	_add_resource_choice(grid, "Off hand", off_hand, "Empty", room.loadout_off_hand,
		func(w): room.loadout_off_hand = w)

	var slot_names := ["Helm", "Gloves", "Chest", "Pants"]
	for slot in slot_names.size():
		var pieces: Array = [null]
		for piece in catalog.armor:
			if piece.slot == slot:
				pieces.append(piece)
		_add_resource_choice(grid, slot_names[slot], pieces, "None", room.loadout_armor[slot],
			func(piece): room.loadout_armor[slot] = piece)

	var specials: Array = [null]
	specials.append_array(catalog.specials)
	var special_names := ["Special 1", "Special 2"]
	for k in special_names.size():
		_add_resource_choice(grid, special_names[k], specials, "None", room.loadout_specials[k],
			func(a): room.loadout_specials[k] = a)

	var supers: Array = [null]
	supers.append_array(catalog.supers)
	_add_resource_choice(grid, "Super", supers, "None", room.loadout_supers[0],
		func(a): room.loadout_supers[0] = a)

	var ultimates: Array = [null]
	ultimates.append_array(catalog.ultimates)
	_add_resource_choice(grid, "Ultimate", ultimates, "None", room.loadout_ultimate,
		func(a): room.loadout_ultimate = a)

	_refresh_power()
	return scroll


## A choice between resources (null shown as `none_label`). Picking one calls
## `assign` with it and resets the round.
func _add_resource_choice(grid: GridContainer, label: String, options: Array, none_label: String,
		current: Resource, assign: Callable) -> void:
	var names: Array = []
	var icons: Array = []
	for o in options:
		names.append(none_label if o == null else _item_name(o))
		icons.append(SkillIcons.colored(STYLE, o, ICON_SIDE) if o is ActionData else ItemIcons.texture(o))
	var choice := _add_choice(grid, label, names, maxi(options.find(current), 0),
		func(i):
			assign.call(options[i])
			room.reset(), icons)
	if options.any(func(o): return o is WeaponData or o is ActionData):
		_damage_choices.append({"choice": choice, "options": options})


## An item's name with its types and needs: "Staff (Magic, 9 dmg)", "Arcane Orb
## (Magic, Int 10)", "Arcane Robe (Arcane, Int 40)".
## With `p`, the fighter holding the loadout, a weapon adds the damage of its
## light, medium and heavy attacks on its own and a Skill the damage of a hit.
static func _item_name(o: Resource, p: FighterStats = null) -> String:
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	if o is WeaponData:
		var dealt := ": %s" % WeaponReadout.attack_damages(o, p, rules) if p else ""
		return "%s (%s, %d dmg%s)" % [o.display_name, o.types_text(), o.damage, dealt]
	if o is ActionData:
		var req: String = o.requirements_text()
		var hit := SkillReadout.damage(o, p, TrainingRoom.CONFIG) if p else 0
		return "%s (%s%s%s)" % [o.display_name, ActionData.skill_class_name(o.required_class),
			", " + req if req != "" else "", ", %d a hit" % hit if hit > 0 else ""]
	if o is ArmorData and o.armor_type != ArmorData.ArmorType.NONE:
		return "%s (%s, %s)" % [o.display_name, ArmorData.type_name(o.armor_type), o.requirement_text()]
	return o.display_name


## `icons` (optional) holds a texture or null for each option.
func _add_choice(grid: GridContainer, label: String, options: Array, selected: int,
		on_change: Callable, icons: Array = []) -> OptionButton:
	grid.add_child(_label(label))
	var choice := OptionButton.new()
	choice.add_theme_constant_override("icon_max_width", ICON_SIDE)
	for k in options.size():
		if k < icons.size() and icons[k]:
			choice.add_icon_item(icons[k], options[k])
		else:
			choice.add_item(options[k])
	choice.selected = selected
	choice.custom_minimum_size = Vector2(260, 44)
	# Long item names are cut, not widening the page past its labels.
	choice.fit_to_longest_item = false
	choice.clip_text = true
	# Opens when the finger lifts, so a drag that starts on it scrolls the tab.
	choice.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	choice.item_selected.connect(on_change)
	choice.item_selected.connect(func(_i): _refresh_power())
	grid.add_child(choice)
	return choice


func _add_toggle(grid: GridContainer, label: String, on: bool, on_change: Callable) -> void:
	grid.add_child(_label(label))
	var toggle := CheckButton.new()
	toggle.button_pressed = on
	toggle.custom_minimum_size = Vector2(0, 44)
	toggle.toggled.connect(on_change)
	grid.add_child(toggle)


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
