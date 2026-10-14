extends CanvasLayer
## The Training Room menu. Esc or the gamepad's Menu button opens and closes
## it; the game is paused while it's open. Four tabs:
## - Training: dummy type and rank, Stamina, Mana and Super gauge,
##   hitboxes, frame-by-frame, reset.
## - Presets: ready-made characters (the training catalog's presets). Loading
##   one puts its whole loadout on the player and resets.
## - Character: the player's stats, weapons (main and off hand), armor, Specials, Supers and
##   Ultimate of each weapon set, from the training catalog (data/training_catalog.tres).
##   Weapons and Skills show their class. A change resets.
## - Controls: rebind every action for keyboard and gamepad. A binding can be
##   one input or two pressed together.

const ON_OFF := ["Normal", "Infinite"]
const RANKS := ["Normal", "Champion", "Elite", "Boss"]
## The values the Character tab offers for each stat.
const STAT_VALUES := [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]
const LEVEL_VALUES := [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60]
const TrainingRoom := preload("res://scripts/game/training_room.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var room: TrainingRoom

var _panel: Control
var _tabs: TabContainer
var _first_focus: Control
var _binding_buttons := {}
## While rebinding: the device and action being bound, and the inputs held
## so far (one input, or two for a chord).
var _capture_device := -1
var _capture_action := ""
var _capture_codes: Array[String] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_gamepad_ui_buttons()
	_build()
	_panel.visible = false


## Godot's menus confirm with Enter or Space only: add the gamepad's A to
## confirm and B to back out of a dropdown.
static func _add_gamepad_ui_buttons() -> void:
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_panel.visible = true
	get_tree().paused = true
	room.touch.release_all()
	room.touch.visible = false
	_refresh_bindings()
	if _first_focus:
		_first_focus.grab_focus()


func close() -> void:
	_cancel_capture()
	_panel.visible = false
	get_tree().paused = false
	# Inputs still held from the menu (e.g. A on "Resume") don't count as new
	# presses in the game.
	room.bindings.poll()
	room.touch.visible = room.touch.wants_visible()


func _input(event: InputEvent) -> void:
	if _capture_device != -1:
		_capture_input(event)
		get_viewport().set_input_as_handled()
		return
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

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tabs)
	_tabs.add_child(_build_training_tab())
	_tabs.add_child(_build_presets_tab())
	_tabs.add_child(_build_character_tab())
	_tabs.add_child(_build_controls_tab())

	var resume := Button.new()
	resume.text = "Resume  (Esc / Menu button)"
	resume.custom_minimum_size = Vector2(0, 44)
	resume.pressed.connect(close)
	column.add_child(resume)


func _build_training_tab() -> Control:
	var grid := GridContainer.new()
	grid.name = "Training"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)

	_first_focus = _add_choice(grid, "Dummy", TrainingRoom.DUMMY_TYPE_NAMES, room.dummy_type,
		func(i):
			room.dummy_type = i
			room.reset())
	_add_choice(grid, "Dummy rank", RANKS, room.dummy_rank,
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
	reset.custom_minimum_size = Vector2(0, 40)
	reset.pressed.connect(func(): room.reset())
	grid.add_child(reset)
	return grid


func _build_presets_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Presets"
	scroll.follow_focus = true
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	scroll.add_child(column)
	for p in TrainingRoom.CATALOG.presets:
		var load := Button.new()
		load.text = "Load the %s" % p.display_name
		load.custom_minimum_size = Vector2(0, 40)
		load.pressed.connect(_load_preset.bind(p))
		column.add_child(load)
		var summary := _label(_preset_summary(p))
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD
		column.add_child(summary)
	return scroll


## What a preset carries: its level and stats, what they give, its armor,
## each weapon set with its Skills, and the other Skills it learned.
static func _preset_summary(p: FighterStats) -> String:
	var rules: StatRules = TrainingRoom.CONFIG.stat_rules if TrainingRoom.CONFIG.stat_rules else StatRules.new()
	var stats := PackedStringArray()
	for k in TrainingRoom.STAT_KEYS.size():
		var v := int(p.get(TrainingRoom.STAT_KEYS[k]))
		if v > 0:
			stats.append("%s %d" % [TrainingRoom.STAT_NAMES[k], v])
	var lines := PackedStringArray(["Level %d: %s" % [p.level, ", ".join(stats) if not stats.is_empty() else "no stats"]])
	var totals := "Health %d, Mana %d, Stamina %d" % [rules.max_health(p), rules.max_mana(p), rules.max_stamina(p)]
	if p.max_barrier() > 0:
		totals += ", Barrier %d" % p.max_barrier()
	if p.total_defense() > 0:
		totals += ", Defense %d" % p.total_defense()
	lines.append("%s.  Weight %d / %d" % [totals, p.equip_weight(), rules.carry_capacity(p)])
	var worn := PackedStringArray()
	for piece in p.armor():
		worn.append(piece.display_name)
	lines.append("Armor: %s" % (", ".join(worn) if not worn.is_empty() else "none"))
	for set in 2:
		var hands := PackedStringArray()
		for w in [p.main_hand(set), p.off_hand_of(set)]:
			if w:
				hands.append(w.display_name)
		lines.append("Set %d: %s" % [set + 1, " + ".join(hands) if not hands.is_empty() else "Fists"])
		lines.append("    Specials: %s" % _names(p.specials_of(set)))
		lines.append("    Supers: %s.  Ultimate: %s" % [_names(p.supers_of(set)),
			p.ultimate_of(set).display_name if p.ultimate_of(set) else "None"])
	var spare := PackedStringArray()
	var equipped: Array = []
	for set in 2:
		equipped.append_array(p.specials_of(set) + p.supers_of(set))
		equipped.append(p.ultimate_of(set))
	for a in p.learned_specials + p.learned_supers + p.learned_ultimates:
		if a and not equipped.has(a):
			spare.append(a.display_name)
	if not spare.is_empty():
		lines.append("Also learned: %s" % ", ".join(spare))
	return "\n".join(lines)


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


func _build_character_tab() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Character"
	scroll.follow_focus = true
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var catalog := TrainingRoom.CATALOG

	# Level and stats (see StatRules for what each one does).
	var levels: Array = LEVEL_VALUES.map(func(v): return str(v))
	_add_choice(grid, "Level", levels, maxi(LEVEL_VALUES.find(room.loadout_level), 0),
		func(i):
			room.loadout_level = LEVEL_VALUES[i]
			room.reset())
	for k in TrainingRoom.STAT_NAMES.size():
		var options: Array = STAT_VALUES.map(func(v): return str(v))
		_add_choice(grid, TrainingRoom.STAT_NAMES[k], options, maxi(STAT_VALUES.find(room.loadout_stats[k]), 0),
			func(i):
				room.loadout_stats[k] = STAT_VALUES[i]
				room.reset())

	# Main hand: any weapon but a shield. Off hand: a one-handed weapon or a
	# shield (ignored next to a two-handed weapon).
	var main_hand: Array = [null]
	var off_hand: Array = [null]
	for w in catalog.weapons:
		if not w.is_shield:
			main_hand.append(w)
		if not w.two_handed:
			off_hand.append(w)
	_add_resource_choice(grid, "Main hand", main_hand, "Empty", room.loadout_weapon,
		func(w): room.loadout_weapon = w)
	_add_resource_choice(grid, "Off hand", off_hand, "Empty", room.loadout_off_hand,
		func(w): room.loadout_off_hand = w)
	_add_resource_choice(grid, "Set 2 main hand (RT + LT)", main_hand, "Empty", room.loadout_weapon_2,
		func(w): room.loadout_weapon_2 = w)
	_add_resource_choice(grid, "Set 2 off hand", off_hand, "Empty", room.loadout_off_hand_2,
		func(w): room.loadout_off_hand_2 = w)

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
	var special_names := ["Special X", "Special B", "Special Y"]
	for k in special_names.size():
		_add_resource_choice(grid, special_names[k], specials, "None", room.loadout_specials[k],
			func(a): room.loadout_specials[k] = a)

	var supers: Array = [null]
	supers.append_array(catalog.supers)
	for k in 2:
		_add_resource_choice(grid, "Super %d" % (k + 1), supers, "None", room.loadout_supers[k],
			func(a): room.loadout_supers[k] = a)

	var ultimates: Array = [null]
	ultimates.append_array(catalog.ultimates)
	_add_resource_choice(grid, "Ultimate", ultimates, "None", room.loadout_ultimate,
		func(a): room.loadout_ultimate = a)

	# Weapon set 2's Skills: an empty slot keeps set 1's Skill.
	var same := "Same as set 1"
	for k in special_names.size():
		_add_resource_choice(grid, "Set 2 %s" % special_names[k], specials, same, room.loadout_specials_2[k],
			func(a): room.loadout_specials_2[k] = a)
	for k in 2:
		_add_resource_choice(grid, "Set 2 Super %d" % (k + 1), supers, same, room.loadout_supers_2[k],
			func(a): room.loadout_supers_2[k] = a)
	_add_resource_choice(grid, "Set 2 Ultimate", ultimates, same, room.loadout_ultimate_2,
		func(a): room.loadout_ultimate_2 = a)
	return scroll


## A choice between resources (null shown as `none_label`). Picking one calls
## `assign` with it and resets the round.
func _add_resource_choice(grid: GridContainer, label: String, options: Array, none_label: String,
		current: Resource, assign: Callable) -> void:
	var names: Array = []
	for o in options:
		names.append(none_label if o == null else _item_name(o))
	_add_choice(grid, label, names, maxi(options.find(current), 0),
		func(i):
			assign.call(options[i])
			room.reset())


## An item's name with its types and needs: "Staff (Magic)", "Arcane Orb
## (Magic, Int 10)", "Arcane Robe (Arcane, Int 40)".
static func _item_name(o: Resource) -> String:
	if o is WeaponData:
		return "%s (%s)" % [o.display_name, o.types_text()]
	if o is ActionData:
		var req: String = o.requirements_text()
		return "%s (%s%s)" % [o.display_name, ActionData.skill_class_name(o.required_class),
			", " + req if req != "" else ""]
	if o is ArmorData and o.armor_type != ArmorData.ArmorType.NONE:
		return "%s (%s, %s %d)" % [o.display_name, ArmorData.type_name(o.armor_type),
			"Str" if o.armor_type == ArmorData.ArmorType.PLATE else "Int", o.requirement]
	return o.display_name


func _add_choice(grid: GridContainer, label: String, options: Array, selected: int,
		on_change: Callable) -> OptionButton:
	grid.add_child(_label(label))
	var choice := OptionButton.new()
	for o in options:
		choice.add_item(o)
	choice.selected = selected
	choice.custom_minimum_size = Vector2(260, 40)
	choice.item_selected.connect(on_change)
	grid.add_child(choice)
	return choice


func _add_toggle(grid: GridContainer, label: String, on: bool, on_change: Callable) -> void:
	grid.add_child(_label(label))
	var toggle := CheckButton.new()
	toggle.button_pressed = on
	toggle.custom_minimum_size = Vector2(0, 40)
	toggle.toggled.connect(on_change)
	grid.add_child(toggle)


func _build_controls_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "Controls"
	var hint := _label("Click a binding, then press one input, or two together for a combination. Esc cancels.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	page.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Keeps the focused binding in view when navigating with a gamepad.
	scroll.follow_focus = true
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for header in ["Action", "Keyboard", "Gamepad"]:
		var l := _label(header)
		l.add_theme_font_size_override("font_size", 16)
		grid.add_child(l)
	for entry in InputBindings.ACTIONS:
		grid.add_child(_label(entry[1]))
		for device in [InputBindings.Device.KEYBOARD, InputBindings.Device.GAMEPAD]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(220, 34)
			b.pressed.connect(_start_capture.bind(device, entry[0]))
			grid.add_child(b)
			_binding_buttons[[device, entry[0]]] = b

	var buttons := HBoxContainer.new()
	for device in [InputBindings.Device.KEYBOARD, InputBindings.Device.GAMEPAD]:
		var b := Button.new()
		b.text = "Default %s controls" % ("keyboard" if device == InputBindings.Device.KEYBOARD else "gamepad")
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func():
			room.bindings.reset_to_defaults(device)
			room.bindings.save()
			_refresh_bindings())
		buttons.add_child(b)
	page.add_child(buttons)
	return page


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _refresh_bindings() -> void:
	for key in _binding_buttons:
		_binding_buttons[key].text = room.bindings.describe(key[0], key[1])


# --- Rebinding ---

func _start_capture(device: int, action: String) -> void:
	_cancel_capture()
	_capture_device = device
	_capture_action = action
	_capture_codes.clear()
	var what := "a key or two" if device == InputBindings.Device.KEYBOARD else "a button or two"
	_binding_buttons[[device, action]].text = "Press %s…" % what


## Collects the inputs pressed; the binding is set when the first one is let
## go (one input) or when a second one is pressed (a combination).
func _capture_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		if event.pressed:
			_cancel_capture()
		return
	var code := InputBindings.code_from_event(event)
	if code != "":
		if InputBindings.device_of(code) != _capture_device or code == "b:%d" % JOY_BUTTON_START:
			return
		if not _capture_codes.has(code):
			_capture_codes.append(code)
		if _capture_codes.size() == 2:
			_finish_capture()
		return
	if _capture_codes.is_empty():
		return
	# The input already held was let go: a single-input binding.
	var released := ""
	if event is InputEventKey and not event.pressed:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		released = "k:%d" % key
	elif event is InputEventJoypadButton and not event.pressed:
		released = "b:%d" % event.button_index
	elif event is InputEventJoypadMotion and absf(event.axis_value) < 0.3:
		for c in _capture_codes:
			if c.begins_with("a:%d:" % event.axis):
				released = c
	if _capture_codes.has(released):
		_finish_capture()


func _finish_capture() -> void:
	room.bindings.set_binding(_capture_device, _capture_action, _capture_codes)
	room.bindings.save()
	_capture_device = -1
	_refresh_bindings()


func _cancel_capture() -> void:
	_capture_device = -1
	_capture_codes.clear()
	_refresh_bindings()
