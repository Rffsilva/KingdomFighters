extends Control
## The courtyard's Skill book stand (2026-12-03, "one NPC per job"): everything about Skills in
## one screen, taken out of the Armory. Two tabs:
## Equipped: left the 4 slots (Special 1, 2, 3 and the Super), middle the learned Skills of
## the picked slot's kind (locked ones with a padlock), right the Skill card of the focused
## one: icon, name, purpose, one sentence, number rows with `worn -> new` and a green or red
## delta against the Skill now in the slot, requirement chips (have / need), one state line,
## and a Tree button on an equipped Skill that opens SkillTreeScreen.
## Quests: the Skill book (a ladder of Skill quests per theme, with progress); a learned Skill
## can be equipped from there.
## Gamepad: D-pad or left stick, A to pick, LB / RB switch tabs, Start closes (B steps back).
## Keyboard: arrows or WASD, Enter, Q / E, Esc. Touch and mouse: tap or click.

signal closed
## The character's Skills changed and were saved (Online mode tells the room at once).
signal gear_changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")

enum Tab { EQUIPPED, QUESTS }
const TAB_NAMES := ["Equipped", "Quests"]
const PANEL_SIZE := Vector2(1200, 670)
const SLOTS_WIDTH := 330
const CARD_WIDTH := 340
const SLOT_TILE := 68
const CHOICE_TILE := 72
const CHOICE_COLUMNS := 5
const ICON_SIDE := 64
const ROW_LABEL_WIDTH := 96

var roster: CharacterRoster
var slot := 0
var sheet: CharacterSheet
## Only the gold in the header comes from the account; tests use their own file.
var account := AccountChest.new()
var account_path := ""
var tab := Tab.EQUIPPED
## The tab the next `open` shows; "" of it (-1) lets the stand choose (the Quests tab while a Skill quest
## has just taught something, else Equipped).
var next_tab := -1
## The slot picked on the Equipped tab (0 to SET_SIZE - 1), or the theme on the Quests tab.
var picked := 0
var _header: MenuHeader
var _title: Label
var _tabs: Array[Button] = []
var _slots: VBoxContainer
var _list: VBoxContainer
var _list_title: Label
var _card: VBoxContainer
var _info: Label
var _slot_buttons: Array[Button] = []
var _shown_page := []
var _book_seen := -1
var _book_last := -1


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
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK, MenuHints.tabs(), MenuHints.MENU])
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = PANEL_SIZE
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	_header = MenuHeader.new()
	_header.overlay_parent = self
	_header.compact = true
	header.add_child(_header)
	_title = _header.title
	for t in TAB_NAMES.size():
		var b := _button(header, TAB_NAMES[t], func(): show_tab(t))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(104 if UiTheme.small_screen() else 150, 44)
		_tabs.append(b)
	_button(header, UiTheme.close_text(), close).custom_minimum_size = \
		Vector2(100 if UiTheme.small_screen() else 190, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_slots = _scrolled(row, SLOTS_WIDTH)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	_list_title = Label.new()
	_list_title.add_theme_color_override("font_color", STYLE.grace)
	_list_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	middle.add_child(_list_title)
	_list = _scrolled(middle, 0)
	_card = _scrolled(row, CARD_WIDTH)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 26)
	column.add_child(_info)


func _scrolled(parent: Control, width: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	if width > 0:
		scroll.custom_minimum_size = Vector2(width, 0)
	else:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	return body


## Opens the stand on the character in `roster`'s slot `at`.
func open(character_roster: CharacterRoster, at: int) -> void:
	roster = character_roster
	slot = at
	sheet = roster.slots[at]
	# A character that never picked its Skills carries its archetype's.
	if not sheet.skills_chosen:
		sheet.pick_skills_from(sheet.to_preset(CATALOG.presets, BASE))
		sheet.skills_chosen = true
	account = AccountStore.load_saved(account_path)
	visible = true
	SoundPlayer.window_opened()
	SoundPlayer.window_opened()
	_title.text = "Skill book"
	_header.show_character(sheet, account.gold)
	# Counts reached since the last run teach their Skills now.
	var fresh := not SkillQuests.learn_earned(sheet).is_empty()
	if fresh:
		roster.save()
	var start := next_tab
	next_tab = -1
	if start < 0:
		start = Tab.QUESTS if fresh or int(sheet.quest_flags.get(SkillQuests.BOOK_NEW, 0)) > 0 else Tab.EQUIPPED
	show_tab(start)


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
	SoundPlayer.window_closed()
	closed.emit()


func show_tab(t: int, focus_slot := 0) -> void:
	tab = t as Tab
	_header.help_topic = &"skills"
	for k in _tabs.size():
		_tabs[k].button_pressed = k == t
	picked = focus_slot
	_refresh(true)


## Rebuilds the three columns; `focus_slots` puts the focus on the picked slot (or theme),
## else on the list. A rebuild of the page already shown keeps the scroll and the focus.
func _refresh(focus_slots: bool) -> void:
	var same_page := _shown_page == [tab, picked]
	var keep := {
		"slots": _slots.get_parent().scroll_vertical if _shown_page.size() > 0 and _shown_page[0] == tab else 0,
		"list": _list.get_parent().scroll_vertical if same_page else 0,
		"focus": _focus_index(_list) if same_page else -1,
	}
	_shown_page = [tab, picked]
	for body in [_slots, _list, _card]:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
	var p := sheet.to_preset(CATALOG.presets, BASE)
	var first_choice: Button = null
	if tab == Tab.EQUIPPED:
		_slot_buttons = _skill_slots(p)
		first_choice = _skill_list(p)
		_info.text = "A: equip a Skill. Open the Tree from an equipped Skill's card."
	else:
		if int(sheet.quest_flags.get(SkillQuests.BOOK_NEW, 0)) > 0 or int(sheet.quest_flags.get(SkillQuests.BOOK_SEEN, 0)) == 0:
			sheet.quest_flags.erase(SkillQuests.BOOK_NEW)
			sheet.quest_flags[SkillQuests.BOOK_SEEN] = 1
			roster.save()
		_slot_buttons = _book_themes()
		first_choice = _book_page(p)
		_info.text = "Each page is a ladder of Skill quests, counted in dungeons and Survivor runs."
	var again := _focusables(_list)
	if not focus_slots and keep.focus >= 0 and keep.focus < again.size():
		again[keep.focus].grab_focus()
	elif focus_slots or first_choice == null:
		_slot_buttons[mini(picked, _slot_buttons.size() - 1)].grab_focus()
	else:
		first_choice.grab_focus()
	_restore_scroll(keep)


func _restore_scroll(keep: Dictionary) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_slots.get_parent().scroll_vertical = keep.slots
	_list.get_parent().scroll_vertical = keep.list


func _focusables(body: Node) -> Array[Control]:
	var out: Array[Control] = []
	for child in body.get_children():
		if child is Control and child.focus_mode != Control.FOCUS_NONE and child.visible:
			out.append(child)
		out.append_array(_focusables(child))
	return out


func _focus_index(body: Node) -> int:
	var owner_focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return _focusables(body).find(owner_focus) if owner_focus else -1


func _caption(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", STYLE.grace)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


# --- The Equipped tab ---

## The slots as tiles: the 3 Specials and the Super, in slot order.
func _skill_slots(p: FighterStats) -> Array[Button]:
	var tiles: Array[Button] = []
	_caption(_slots, FighterLoadout.loadout_name(p))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_slots.add_child(row)
	for k in CharacterSheet.SET_SIZE:
		var a: ActionData = sheet.set_skills[k]
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		row.add_child(column)
		var tile := ItemTile.of_skill(a, a.display_name if a else "Empty", SLOT_TILE)
		tile.icon_view.selected = k == picked
		column.add_child(tile)
		var caption := Label.new()
		caption.text = Screen.SKILL_SLOT_NAMES[k]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 12)
		column.add_child(caption)
		tile.pressed.connect(func(): _pick_slot(k))
		# Moving the focus onto a slot shows its choices (the pointer picks by a click).
		tile.focus_entered.connect(func():
			if picked != k and not MenuNav.by_mouse:
				picked = k
				_refresh(true)
			else:
				_show_card(a, p, null))
		tiles.append(tile)
	return tiles


func _pick_slot(k: int) -> void:
	picked = k
	_refresh(false)


## The learned Skills of the picked slot's kind; those the weapons can't use are shown, locked.
func _skill_list(p: FighterStats) -> Button:
	var kind: CharacterSheet.Kind = CharacterSheet.SET_KINDS[picked]
	_list_title.text = "%s: your %ss" % [Screen.SKILL_SLOT_NAMES[picked], CharacterSheet.KIND_NAMES[kind]]
	var current: ActionData = sheet.set_skills[picked]
	var learned: Array[ActionData] = sheet.learned(kind)
	if learned.is_empty():
		_small("No %ss learned yet: see the Quests tab." % CharacterSheet.KIND_NAMES[kind])
	var target := picked
	var first := _skill_tile(_choice_grid(), null, "", current == null, func(): put_skill(target, null), p)
	var groups := {}
	for a in learned:
		if not groups.has(a.required_class):
			groups[a.required_class] = []
		groups[a.required_class].append(a)
	var classes := groups.keys()
	classes.sort()
	for c in classes:
		_caption(_list, "%s (%d)" % [ActionData.skill_class_name(c), groups[c].size()])
		var grid := _choice_grid()
		for a in groups[c]:
			var tile := _skill_tile(grid, a, locked_reason(a, p), a == current, func(): put_skill(target, a), p)
			if a == current:
				first = tile
	_show_card(current, p, null)
	return first


func _choice_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = CHOICE_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	return grid


## A tile in `grid` for Skill `a` (null: empty), locked when `why` isn't "". Focus shows its card.
func _skill_tile(grid: GridContainer, a: ActionData, why: String, worn: bool, on_press: Callable,
		p: FighterStats) -> ItemTile:
	var tile := ItemTile.of_skill(a, a.display_name if a else "Empty", CHOICE_TILE)
	tile.icon_view.set_flags(why != "", false, worn and a != null)
	tile.pressed.connect(on_press)
	var against: ActionData = sheet.set_skills[picked] if tab == Tab.EQUIPPED else null
	tile.focus_entered.connect(func(): _show_card(a, p, against if a != against else null))
	grid.add_child(tile)
	return tile


# --- The Skill card ---

## The card of Skill `a`: with `worn` (the Skill now in the slot) the number rows compare, else they
## are plain numbers. `state` overrides the state line (the Quests tab's "to learn it").
func _show_card(a: ActionData, p: FighterStats, worn: ActionData, state := "") -> void:
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	if a == null:
		var empty := Label.new()
		empty.text = "Empty\nNothing in this slot."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card.add_child(empty)
		return
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_card.add_child(top)
	var icon := ItemTile.of_skill(a, "", ICON_SIDE)
	icon.focus_mode = Control.FOCUS_NONE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.text = a.display_name
	names.add_child(title)
	var type_line := Label.new()
	var purpose := SkillPurposes.name_for(a) if SkillPurposes.id_for(a) != "" else ""
	var kind_name := "Super" if not a.is_special else "Special"
	var level := sheet.skill_level(a)
	type_line.text = "%s%s  Lv %d" % [kind_name, (": " + purpose) if purpose != "" else "", level]
	type_line.add_theme_font_size_override("font_size", 14)
	type_line.add_theme_color_override("font_color", STYLE.grace)
	type_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(type_line)
	var plain := PlainText.skill(a)
	if plain == "":
		plain = a.description
	var sentence := Label.new()
	sentence.text = plain
	sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sentence.add_theme_font_size_override("font_size", 14)
	_card.add_child(sentence)
	# The number rows.
	_number_row("Damage", float(SkillReadout.damage(a, p, CONFIG)), null if worn == null else float(SkillReadout.damage(worn, p, CONFIG)), false, "%d")
	_number_row("Cooldown s", float(a.cooldown_ticks) / 60.0, null if worn == null else float(worn.cooldown_ticks) / 60.0, true, "%.1f")
	_number_row("Cast time s", float(a.startup) / 60.0, null if worn == null else float(worn.startup) / 60.0, true, "%.1f")
	_number_row("Range", float(range_of(a)), null if worn == null else float(range_of(worn)), false, "%d")
	if not a.is_special:
		_text_row("Super bars", str(maxi(1, a.super_cost)))
	# The requirement chips.
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 12)
	chips.set_meta(&"chips", true)
	_card.add_child(chips)
	var stats := sheet.fighter_stats()
	var free := a in stats.free_skills
	for pair in StatMarks.requirements_of(a):
		chips.add_child(_req_chip(StatMarks.icon(pair[0]), StatMarks.SHORT[pair[0]], int(p.get(pair[0])), pair[1], free))
	if a.required_class != ActionData.WeaponClass.NONE:
		var has := CharacterSheet.usable(a, CharacterSheet.hands(p))
		chips.add_child(_req_chip(null, "%s weapon" % ActionData.skill_class_name(a.required_class), 1 if has else 0, 1, false))
	# The state line.
	var line := Label.new()
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.set_meta(&"state", true)
	var why := locked_reason(a, p) if sheet.knows(a) else ""
	if state != "":
		line.text = state
		line.add_theme_color_override("font_color", STYLE.grace)
	elif why != "":
		line.text = why
		line.add_theme_color_override("font_color", StatMarks.MISSING)
	elif a in sheet.set_skills:
		line.text = "Equipped"
		line.add_theme_color_override("font_color", STYLE.stamina)
	else:
		line.text = in_slot_note(a) if in_slot_note(a) != "" else "A: equip"
	_card.add_child(line)
	# The door to the tree.
	if a in sheet.set_skills and SkillUpgrades.has_tree(a):
		var tree := Button.new()
		tree.text = "Tree  Lv %d" % level
		tree.custom_minimum_size = Vector2(0, 44)
		tree.set_meta(&"tree", true)
		tree.pressed.connect(func(): open_tree(a, p))
		_card.add_child(tree)


## A Skill's reach in pixels: its strike, its area or how far its shot flies.
static func range_of(a: ActionData) -> int:
	var shot := int(float(a.projectile.speed) * float(a.projectile.lifetime) / 60.0) if a.projectile else 0
	return maxi(maxi(a.reach, a.area_radius), shot)


## One number row: label, `worn -> new` and a green or red delta; plain when `worn` is null.
## `lower_better`: a lower number is the better one (cooldown, cast time).
func _number_row(label: String, value: float, worn, lower_better: bool, fmt: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.set_meta(&"row", label)
	row.set_meta(&"value", value)
	var name_label := Label.new()
	name_label.text = label
	name_label.custom_minimum_size = Vector2(ROW_LABEL_WIDTH, 0)
	name_label.add_theme_font_size_override("font_size", 14)
	row.add_child(name_label)
	var number := Label.new()
	number.add_theme_font_size_override("font_size", 14)
	row.add_child(number)
	var shown: String = (fmt % value) if value > 0.0 else "-"
	if worn == null:
		number.text = shown
	else:
		var before: String = (fmt % float(worn)) if float(worn) > 0.0 else "-"
		number.text = "%s > %s" % [before, shown]
		# Compared as shown: 12 and 13 ticks are both 0.2 s, so no delta.
		var diff := float(fmt % value) - float(fmt % float(worn))
		var delta := Label.new()
		delta.add_theme_font_size_override("font_size", 14)
		var good := diff < 0.0 if lower_better else diff > 0.0
		if absf(diff) < 0.001:
			delta.text = "="
			delta.add_theme_color_override("font_color", STYLE.staggered)
		else:
			delta.text = ("+" if diff > 0.0 else "-") + fmt % absf(diff)
			delta.add_theme_color_override("font_color", STYLE.stamina if good else STYLE.buff_down)
		row.set_meta(&"delta", diff)
		row.set_meta(&"good", good)
		row.add_child(delta)
	_card.add_child(row)
	return row


func _text_row(label: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var name_label := Label.new()
	name_label.text = label
	name_label.custom_minimum_size = Vector2(ROW_LABEL_WIDTH, 0)
	name_label.add_theme_font_size_override("font_size", 14)
	row.add_child(name_label)
	var v := Label.new()
	v.text = value
	v.add_theme_font_size_override("font_size", 14)
	row.add_child(v)
	_card.add_child(row)


## One requirement chip: the stat's icon (none for the weapon), `have / need` and a tick, green
## when met, red when not.
func _req_chip(icon: Texture2D, name: String, have: int, need: int, forced: bool) -> HBoxContainer:
	var ok := forced or have >= need
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_meta(&"met", ok)
	if icon != null:
		var rect := TextureRect.new()
		rect.texture = icon
		rect.custom_minimum_size = Vector2(StatMarks.ICON_SIZE, StatMarks.ICON_SIZE)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(rect)
	var label := Label.new()
	label.text = ("%s %d / %d" % [name, have, need]) if icon != null else name
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", STYLE.grace_pale if ok else StatMarks.MISSING)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	var tick := Label.new()
	tick.text = "ok" if ok else "no"
	tick.add_theme_font_size_override("font_size", 14)
	tick.add_theme_color_override("font_color", STYLE.stamina if ok else StatMarks.MISSING)
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tick)
	return box


## Opens the tree screen of `skill`; the page is redrawn when it closes.
func open_tree(skill: ActionData, p: FighterStats) -> SkillTreeScreen:
	var screen := SkillTreeScreen.new()
	add_child(screen)
	screen.open(sheet, roster, skill, p)
	screen.closed.connect(func():
		if visible:
			_refresh(false))
	return screen


## Why Skill `a` can't be worn at all, or "": a stat short (named, with the points) or no weapon
## of its type in hand. Only these show the padlock and refuse a press.
func locked_reason(a: ActionData, p: FighterStats) -> String:
	if not CharacterSheet.meets(a, p):
		return "Locked: needs %s" % missing_stats_text(a, p)
	if not CharacterSheet.usable(a, CharacterSheet.hands(p)):
		return "Locked: needs a %s weapon in hand" % ActionData.skill_class_name(a.required_class)
	return ""


## "Strength 40 (you have 31), Spirit 20 (you have 12)": the stats `a` asks that `p` lacks.
static func missing_stats_text(a: ActionData, p: FighterStats) -> String:
	var parts := PackedStringArray()
	for pair in StatMarks.requirements_of(a):
		var have := int(p.get(pair[0]))
		if have < pair[1]:
			parts.append("%s %d (you have %d)" % [str(pair[0]).capitalize(), pair[1], have])
	return ", ".join(parts)


## Not a lock: the Skill already sits in another slot; pressing it moves it here.
func in_slot_note(a: ActionData) -> String:
	for k in CharacterSheet.SET_SIZE:
		if k != picked and sheet.set_skills[k] == a:
			return "Worn in %s: A moves it here." % Screen.SKILL_SLOT_NAMES[k]
	return ""


## Why learned Skill `a` can't be worn at all (stats or weapons), or "".
func locked_reason_any(a: ActionData, p: FighterStats) -> String:
	if not CharacterSheet.meets(a, p):
		return "Learned. Your stats are too low to use it yet."
	if not CharacterSheet.usable(a, CharacterSheet.hands(p)):
		return "Learned. Needs a %s weapon in hand." % ActionData.skill_class_name(a.required_class)
	return ""


## Puts Skill `a` (or nothing) in Skill slot `k` and saves. A locked or unlearned Skill is refused
## with the reason; a Skill worn in another slot moves, leaving that slot empty.
func put_skill(k: int, a: ActionData) -> bool:
	if a != null:
		var why := "Not learned yet: see the Quests tab." if not sheet.knows(a) else locked_reason(a, sheet.fighter_stats())
		if why != "":
			_say(why)
			return false
		for j in CharacterSheet.SET_SIZE:
			if j != k and sheet.set_skills[j] == a:
				sheet.set_skills[j] = null
	sheet.set_skills[k] = a
	roster.save()
	gear_changed.emit()
	if visible:
		_refresh(false)
	return true


# --- The Quests tab (the Skill book) ---

## The book's pages, one per theme of the character's archetype (SkillQuests), as buttons.
func _book_themes() -> Array[Button]:
	var out: Array[Button] = []
	_caption(_slots, "Skill quests")
	var themes := SkillQuests.visible_themes(sheet)
	if themes.is_empty():
		_caption(_slots, "No Skill quests for this character.")
	for i in themes.size():
		var t: Dictionary = themes[i]
		var known := 0
		for step in t.steps:
			var a := SkillQuests.skill_of(step)
			if a != null and sheet.knows(a):
				known += 1
		var b := _button(_slots, "%s  %d/%d" % [t.name, known, t.steps.size()], func(): _pick_slot(i))
		b.toggle_mode = true
		b.button_pressed = i == picked
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var k := i
		b.focus_entered.connect(func():
			if picked != k and not MenuNav.by_mouse:
				picked = k
				_refresh(true))
		out.append(b)
	if out.is_empty():
		out.append(_button(_slots, "Back to Equipped", func(): show_tab(Tab.EQUIPPED)))
	return out


## The picked theme's page: the learned Skills, the next one with its quest and progress, and the
## ones after it as silhouettes with their quest. Returns the first tile.
func _book_page(p: FighterStats) -> Button:
	if _book_seen != picked:
		if _book_seen != -1:
			SoundPlayer.sfx(&"book_page")
		_book_seen = picked
	var themes := SkillQuests.visible_themes(sheet)
	if themes.is_empty():
		_list_title.text = "Skill book"
		return null
	var t: Dictionary = themes[clampi(picked, 0, themes.size() - 1)]
	var next := SkillQuests.next_step(sheet, t)
	var g := SkillQuests.goal(sheet, t, next, p) if not next.is_empty() else Vector2i.ZERO
	_list_title.text = "%s (%s theme)" % [t.name, str(t.family).to_lower()]
	if next.is_empty():
		_small("Every %s Skill is learned." % t.name)
	else:
		var bar := ProgressBar.new()
		bar.max_value = maxi(1, g.y)
		bar.value = g.x
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		for part in [["background", STYLE.stone_light], ["fill", STYLE.grace]]:
			var box := StyleBoxFlat.new()
			box.bg_color = part[1]
			box.set_corner_radius_all(4)
			bar.add_theme_stylebox_override(part[0], box)
		var progress := SkillQuests.progress_text(sheet, t, next)
		_small("Next: %s.%s" % [SkillQuests.quest_text_for(sheet, t, next), ("  " + progress) if progress != "" else ""])
		if g.y > 0 and not SkillQuests.deed_hidden(sheet, t, next):
			_list.add_child(bar)
		else:
			bar.free()
	var first: Button = null
	var grid := _choice_grid()
	var shown_next := false
	var shown_card := false
	for step in t.steps:
		var a := SkillQuests.skill_of(step)
		if a == null:
			continue
		var tile: ItemTile
		var skill: ActionData = a
		var state := ""
		if sheet.knows(a):
			tile = ItemTile.of_skill(a, a.display_name, CHOICE_TILE)
			tile.icon_view.set_flags(locked_reason_any(a, p) != "", false, a in sheet.set_skills)
			tile.pressed.connect(func(): _book_equip(a, p))
		elif not shown_next:
			shown_next = true
			tile = ItemTile.of_skill(a, a.display_name, CHOICE_TILE)
			tile.icon_view.set_flags(true, false, false)
			var progress := SkillQuests.progress_text(sheet, t, step)
			state = "To learn it: %s%s." % [SkillQuests.quest_text_for(sheet, t, step),
				(" (" + progress + ")") if progress != "" else ""]
		else:
			tile = ItemTile.of_skill(null, "A %s Skill to come" % t.name, CHOICE_TILE)
			skill = null
			state = "A %s Skill to come: %s to learn it." % [t.name, SkillQuests.quest_text_for(sheet, t, step)]
		tile.focus_entered.connect(func(): _show_card_or_text(skill, p, state))
		# The page opens on the Skill being learned (or the last one learned).
		if not shown_card and (not sheet.knows(a) or step == t.steps[-1]):
			shown_card = true
			_show_card_or_text(skill, p, state)
		grid.add_child(tile)
		if first == null:
			first = tile
	return first


## A card for `a`, or just the words when the Skill is still unknown ("to come").
func _show_card_or_text(a: ActionData, p: FighterStats, state: String) -> void:
	if a != null:
		_show_card(a, p, null, state)
		return
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = state
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(label)


## The press on a learned Skill: it goes in a slot of its kind (the Special slot filled longest ago
## when all are full) and saves.
func _book_equip(a: ActionData, p: FighterStats) -> void:
	var k := SkillQuests.equip(sheet, a, p, _book_last)
	if k < 0:
		SoundPlayer.sfx(&"ui_error")
		return
	if a.is_special:
		_book_last = k
	roster.save()
	gear_changed.emit()
	SoundPlayer.sfx(&"ui_select")
	_refresh(false)


# --- Shared bits ---

## Tells the player why a pick was refused.
func _say(text: String) -> void:
	if _info == null:
		return
	_info.text = text
	SoundPlayer.sfx(&"ui_error", 0.6)


func _small(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(label)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## B goes from the list of choices back to the slots; on the slots it does nothing.
func _step_back() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus and (_list.is_ancestor_of(focus) or _card.is_ancestor_of(focus)) and not _slot_buttons.is_empty():
		_slot_buttons[mini(picked, _slot_buttons.size() - 1)].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
		and event.physical_keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_START)
	var step_back: bool = not back and event.is_action_pressed("ui_cancel")
	var left: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_LEFT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_Q)
	var right: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_E)
	if back:
		get_viewport().set_input_as_handled()
		close()
	elif step_back:
		get_viewport().set_input_as_handled()
		_step_back()
	elif left or right:
		get_viewport().set_input_as_handled()
		show_tab((int(tab) + (1 if right else TAB_NAMES.size() - 1)) % TAB_NAMES.size())
