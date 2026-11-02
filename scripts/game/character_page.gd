class_name CharacterPage
extends VBoxContainer
## The Character page (2026-10-30), shared by every Start menu: two tabs, Overview
## (the gear worn with its type and values, then the numbers in cards: Damage,
## Vitals, Defense, Other) and Skills (the Specials, Super and Ultimate with their
## type, purpose, upgrades and description). LB / RB (or Q / E) switch tabs; the
## right stick, a finger drag or the wheel scroll the page. With more than one
## fighter (Versus) a row of buttons picks whose page it is.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CARD_WIDTH := 300
const ICON_SIZE := 52
const TAB_NAMES := ["Overview", "Skills"]
const SLOT_NAMES := ["Helm", "Gloves", "Chest", "Pants"]
const HAND_NAMES := ["Main hand", "Off hand"]
## What a row of `CharacterStats` the cards lead with, in the order shown.
const GROUP_HINTS := {"Damage": "What your hits deal", "Vitals": "Health, Stamina and Mana",
	"Defense": "What you take off a hit", "Other": "Speed, costs and carrying"}

## LB / RB (Q / E) switch the page's tabs; off inside a menu with tabs of its own.
var shoulder_tabs := true
var _sim: CombatSim
var _fighters: Array[FighterState] = []
var _names := PackedStringArray()
var _who := 0
var _tab := 0
var _who_row: HBoxContainer
var _tab_buttons: Array[Button] = []
var _scroll: ScrollContainer
var _content: VBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_who_row = HBoxContainer.new()
	_who_row.add_theme_constant_override("separation", 8)
	add_child(_who_row)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	for i in TAB_NAMES.size():
		var b := Button.new()
		b.text = TAB_NAMES[i]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(show_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0, 300)
	add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	_scroll.add_child(_content)


## Fills the page for `fighters` of `sim`; `names` label them when there are several.
func show_fighters(sim: CombatSim, fighters: Array[FighterState], names := PackedStringArray()) -> void:
	_sim = sim
	_fighters = fighters
	_names = names
	_who = clampi(_who, 0, maxi(fighters.size() - 1, 0))
	for child in _who_row.get_children():
		_who_row.remove_child(child)
		child.queue_free()
	_who_row.visible = fighters.size() > 1
	for i in fighters.size():
		var b := Button.new()
		b.text = names[i] if i < names.size() else "Fighter %d" % (i + 1)
		b.toggle_mode = true
		b.button_pressed = i == _who
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_who = i
			show_fighters(_sim, _fighters, _names))
		_who_row.add_child(b)
	show_tab(_tab)


func show_tab(tab: int) -> void:
	_tab = posmod(tab, TAB_NAMES.size())
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = i == _tab
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	if _sim == null or _fighters.is_empty():
		return
	var f := _fighters[_who]
	if _tab == 0:
		_build_overview(f)
	else:
		_build_skills(f)


## The button to focus when the page opens.
func first_focus() -> Control:
	return _tab_buttons[_tab]


func _input(event: InputEvent) -> void:
	if not shoulder_tabs or not is_visible_in_tree():
		return
	var left: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_LEFT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_Q)
	var right: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_E)
	if left or right:
		get_viewport().set_input_as_handled()
		show_tab(_tab + (1 if right else -1))


# --- Overview ---

func _build_overview(f: FighterState) -> void:
	var gear := _card("Gear")
	var hands := f.stats.held_weapons(_sim.config.default_weapon)
	for i in hands.size():
		var w: WeaponData = hands[i]
		if w == null:
			continue
		var types := PackedStringArray()
		for c in w.types():
			types.append(ActionData.weapon_class_name(c))
		_gear_row(gear, HAND_NAMES[mini(i, 1)], w.display_name, " + ".join(types))
	var slots := [f.stats.helm, f.stats.gloves, f.stats.chest, f.stats.pants]
	for i in slots.size():
		var piece: ArmorData = slots[i]
		if piece == null:
			_gear_row(gear, SLOT_NAMES[i], "Empty", "")
		else:
			_gear_row(gear, SLOT_NAMES[i], piece.display_name, "%s · %s" % [ArmorData.type_name(piece.armor_type),
				_armor_values(piece, f.stats)])
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(flow)
	var rows := CharacterStats.rows(f.stats, _sim.rules, _sim.config)
	for group in CharacterStats.GROUPS:
		var card := _card(group, GROUP_HINTS.get(group, ""), flow)
		card.custom_minimum_size.x = CARD_WIDTH
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 4)
		card.add_child(grid)
		for row in rows:
			if row.group != group:
				continue
			var name_label := _label(row.label, STYLE.bone, 15)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			grid.add_child(name_label)
			var value := _label(CharacterStats.format(row.value, row.fmt), STYLE.grace_pale, 15)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(value)


## What an armor piece gives on `s`, e.g. "Defense 12 · Barrier 8".
func _armor_values(piece: ArmorData, s: FighterStats) -> String:
	var parts := PackedStringArray()
	for pair in [["Defense", piece.defense], ["Barrier", piece.barrier], ["Delayed", piece.glancing_percent],
			["Health", piece.health_percent]]:
		if pair[1] > 0:
			var shown: int = piece.scaled(pair[1], s, _sim.rules) if pair[0] != "Delayed" else pair[1]
			parts.append("%s %d%s" % [pair[0], shown, "%" if pair[0] in ["Delayed", "Health"] else ""])
	return ", ".join(parts) if not parts.is_empty() else "no values"


func _gear_row(card: VBoxContainer, slot: String, item: String, detail: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var slot_label := _label(slot, STYLE.staggered, 14)
	slot_label.custom_minimum_size.x = 84
	row.add_child(slot_label)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(_label(item, STYLE.grace_pale if item != "Empty" else STYLE.staggered, 16))
	if detail != "":
		var d := _label(detail, STYLE.bone, 13)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(d)


# --- Skills ---

func _build_skills(f: FighterState) -> void:
	var groups := [["Specials", f.stats.specials_of()], ["Super", f.stats.supers_of()],
		["Ultimate", [f.stats.ultimate_of()] if f.stats.ultimate_of() != null else []]]
	var any := false
	for g in groups:
		if g[1].is_empty():
			continue
		any = true
		var card := _card(g[0])
		for a in g[1]:
			_skill_entry(card, a, f.stats)
	var w := f.stats.main_hand()
	if w != null and w.unique_action() != null:
		any = true
		_skill_entry(_card("Unique (%s)" % w.display_name), w.unique_action(), f.stats)
	if not any:
		_content.add_child(_label("This fighter has no Skills.", STYLE.bone, 16))


func _skill_entry(card: VBoxContainer, a: ActionData, s: FighterStats) -> void:
	var entry := HBoxContainer.new()
	entry.add_theme_constant_override("separation", 10)
	card.add_child(entry)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.set_skill(a)
	entry.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	entry.add_child(words)
	words.add_child(_label(a.display_name, STYLE.grace_pale, 17))
	var facts := PackedStringArray()
	if a.is_special or a.is_gauge_move:
		facts.append(ActionData.skill_class_name(a.required_class))
	var purpose := SkillPurposes.name_for(a)
	if purpose != "":
		facts.append(purpose)
	var taken := s.upgrades_of(a).size()
	if taken > 0:
		facts.append("%d upgrade%s" % [taken, "" if taken == 1 else "s"])
	if not facts.is_empty():
		words.add_child(_label(" · ".join(facts), STYLE.grace, 13))
	if a.description != "":
		var d := _label(PlainText.skill(a) + " " + a.description, STYLE.bone, 14)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(d)


# --- Pieces ---

## A framed section with a gold title, in `parent` (the page by default).
func _card(title: String, hint := "", parent: Control = null) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent else _content).add_child(panel)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	pad.add_child(column)
	column.add_child(_label(title, STYLE.grace, 18))
	if hint != "":
		column.add_child(_label(hint, STYLE.staggered, 12))
	return column


func _label(text: String, color: Color, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
