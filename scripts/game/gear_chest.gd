extends Control
## The courtyard's Armory (2026-10-25; the gear chest before it): a menu over
## the courtyard with two tabs. The Armory is the account's one normal chest,
## shared by all its characters: what the end chests drop lands in it, and
## anything in it can be worn from here, the piece it replaces going back in.
## Equipment: the main hand, the off hand and the 4 armor slots; picking
## a slot lists what the character wears and the Armory's pieces that it can
## take (a character made with an archetype starts with only its starting
## gear: the Armory is empty; one made before archetypes gets everything),
## those whose stat requirements aren't met shown but locked (decided
## 2026-10-25 with the gear tiers; a character made before archetypes has
## none). Armor is also limited by weight: what's worn can't weigh
## more than the character's carry capacity (weapons don't count). Skills:
## the 3 Skill slots (2 Specials and a Super);
## picking a slot lists every learned Skill of its kind, those the
## weapons can't use (or whose requirements aren't met yet) shown but
## locked. Every change is saved at once.
## Gamepad: D-pad or left stick, A to pick, LB / RB switch tabs, Start
## closes (B steps back). Keyboard: arrows or WASD, Enter, Q / E, Esc. Touch: tap.

signal closed
## The character's gear changed and was saved (Online mode tells the room at once).
signal gear_changed
## The Kingdom Bank button was pressed: the courtyard swaps this menu for the
## Kingdom Bank's (it moves pieces between the Armory and the Kingdom Bank)
## and brings this one back when that closes.
signal kingdom_requested

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")
const VersusSelectScript := preload("res://scripts/game/versus_select.gd")

enum Tab { EQUIPMENT, SKILLS, BOOK }
const TAB_NAMES := ["Equipment", "Skills", "Skill book"]
## The Equipment tab's slots: the weapon hands (CharacterSheet.weapons),
## then the armor slots (ArmorData.Slot).
const EQUIPMENT_SLOTS := ["Main hand", "Off hand", "Helm", "Gloves", "Chest", "Pants"]
const HANDS := 2
const JEWEL_NAMES := ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Jewel of Upgrade", "Jewel of Shuffle"]
const PANEL_SIZE := Vector2(1200, 670)
## The height of the detail under the list.
const DETAIL_HEIGHT := 170
## The least height of the choice list: the grid is never squeezed out.
const LIST_MIN_HEIGHT := 200
## Equipment tab: the side of a tile, the tiles in a row of choices.
const SLOT_TILE := 80
const CHOICE_TILE := 72
const CHOICE_COLUMNS := 8
const SKILL_TILE := 68
## The Character panel's width, and the choice tiles in a row with and without it.
const STATS_WIDTH := 340
const STATS_COLUMNS := 5
## The Super forge: its modifier switches in a row, and their least width.
const FORGE_COLUMNS := 3
const FORGE_BUTTON := 150
const SLOTS_WIDTH := 372
const StarChart := preload("res://scripts/game/star_chart.gd")
## The small names under the slot tiles.
const SLOT_CAPTIONS := ["Main hand", "Off hand", "Helm", "Gloves", "Chest", "Pants"]

var roster: CharacterRoster
var slot := 0
## The character being equipped (the roster's own, saved after each change).
var sheet: CharacterSheet
## The account's Armory (`account.pieces`), loaded when the menu opens and saved
## with the character after every change; tests use their own file.
var account := AccountChest.new()
var account_path := ""
## The Armory pieces the Equipment tab lists as wearable copies (a LootItem
## by its item), rebuilt with each list.
var _armory_items := {}
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
## The Equipment list shows only what the character can wear now (locked and
## too heavy pieces hidden); a switch above the list shows everything.
var wearable_only := true
var tab := Tab.EQUIPMENT
## The tab the next `open` shows (the courtyard's Skill book lectern opens on
## the book); back to Equipment after.
var next_tab := Tab.EQUIPMENT
## The slot picked in the current tab: 0 to 5 in Equipment, 0 to 5 in
## Skills (CharacterSheet.SET_SIZE).
var picked := 0
var _title: Label
var _header: MenuHeader
var _tabs: Array[Button] = []
var _slots: VBoxContainer
var _list: VBoxContainer
var _list_title: Label
var _slot_buttons: Array[Button] = []
var _info: Label
## The name and numbers of the focused item (the Equipment tab).
var _detail_name: Label
var _detail: Label
## The requirement chips under the detail (StatMarks): red for what is missing.
var _req_row: HBoxContainer
## The shown piece's attributes (and, under the info line, what the worn gear adds up to) as stat icons.
var _attr_row: HFlowContainer
var _worn_attr_row: HFlowContainer
## The focused Skill's star chart (hidden for gear).
var _chart: Control
## The Character panel (CharacterStats): the character's numbers, with the
## change a focused item would make beside each.
var _stats_scroll: ScrollContainer
var _stats_body: VBoxContainer
var _stats_toggle: Button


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
	_stats_toggle = _button(header, "Character", _toggle_stats)
	_stats_toggle.toggle_mode = true
	_stats_toggle.button_pressed = true
	_stats_toggle.custom_minimum_size = Vector2(100 if UiTheme.small_screen() else 130, 44)
	_button(header, "Kingdom Bank", func(): kingdom_requested.emit()).custom_minimum_size = Vector2(120 if UiTheme.small_screen() else 150, 44)
	_button(header, UiTheme.close_text(), close).custom_minimum_size = \
		Vector2(100 if UiTheme.small_screen() else 190, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_slots = _scrolled(row, SLOTS_WIDTH)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_list_title = Label.new()
	_list_title.add_theme_color_override("font_color", STYLE.grace)
	right.add_child(_list_title)
	_list = _scrolled(right, 0)
	# The grid keeps room whatever the text under it says.
	_list.get_parent().custom_minimum_size = Vector2(0, LIST_MIN_HEIGHT)
	_stats_body = _scrolled(row, STATS_WIDTH)
	_stats_scroll = _stats_body.get_parent()
	# The detail has a height of its own and scrolls: a long description must
	# not push the list of what is being picked out of view.
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.custom_minimum_size = Vector2(0, DETAIL_HEIGHT)
	# The star chart sits beside the scrolling words, never inside them: it is never cut
	# at the panel's edge (round 7).
	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 12)
	detail_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(detail_row)
	detail_row.add_child(detail_scroll)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(words)
	_detail_name = Label.new()
	_detail_name.theme_type_variation = &"TitleLabel"
	_detail_name.add_theme_font_size_override("font_size", 22)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_detail_name)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_detail)
	_req_row = HBoxContainer.new()
	_req_row.add_theme_constant_override("separation", 12)
	words.add_child(_req_row)
	_attr_row = AttributeChips.row()
	words.add_child(_attr_row)
	_chart = StarChart.new()
	_chart.custom_minimum_size = Vector2(190, 150)
	_chart.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_chart.visible = false
	detail_row.add_child(_chart)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 46)
	column.add_child(_info)
	_worn_attr_row = AttributeChips.row()
	column.add_child(_worn_attr_row)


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


## Opens the chest on the character in `roster`'s slot `at`. Gear not picked
## yet starts from what the character fights with now.
func open(character_roster: CharacterRoster, at: int) -> void:
	roster = character_roster
	slot = at
	sheet = roster.slots[at]
	start_from_current(sheet)
	account = AccountStore.load_saved(account_path)
	# A save from before the Armory kept spare pieces on the character.
	if account.tuck_spares(sheet) > 0:
		_save()
	visible = true
	SoundPlayer.window_opened()
	_title.text = "Armory"
	_header.show_character(sheet, account.gold)
	# Counts reached since the last run teach their Skills now.
	if not SkillQuests.learn_earned(sheet).is_empty():
		roster.save()
	var start := next_tab
	next_tab = Tab.EQUIPMENT
	show_tab(start)


## Takes what `c` fights with now (the closest archetype's gear and the
## automatic Skills, until they were picked) as its picks.
static func start_from_current(c: CharacterSheet) -> void:
	var p := c.to_preset(CATALOG.presets, BASE)
	if not c.weapons_chosen:
		for k in CharacterSheet.WEAPON_KEYS.size():
			c.weapons[k] = p.get(CharacterSheet.WEAPON_KEYS[k])
		c.weapons_chosen = true
	if not c.armor_chosen:
		for k in CharacterSheet.ARMOR_KEYS.size():
			c.armor[k] = p.get(CharacterSheet.ARMOR_KEYS[k])
		c.armor_chosen = true
	if not c.skills_chosen:
		c.pick_skills_from(p)
		c.skills_chosen = true


func _save() -> void:
	AccountStore.save(account, account_path)
	roster.save()
	gear_changed.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
	closed.emit()


func show_tab(t: Tab, focus_slot := 0) -> void:
	tab = t
	_header.help_topic = &"skills" if t != Tab.EQUIPMENT else &"attributes"
	for k in _tabs.size():
		_tabs[k].button_pressed = k == t
	picked = focus_slot
	_refresh(true)


## Rebuilds both columns; `focus_slots` puts the focus on the picked slot,
## else on the list. A rebuild of the page already shown (a press on one of
## its tiles) keeps both columns where they were scrolled and the focus on the
## control pressed, so a tap on a phone doesn't jump back to the top.
func _refresh(focus_slots: bool) -> void:
	var same_page := _shown_page == [tab, picked]
	var keep := {
		"slots": _slots.get_parent().scroll_vertical,
		"list": _list.get_parent().scroll_vertical if same_page else 0,
		"focus": _focus_index(_list) if same_page else -1,
	}
	if _shown_page.is_empty() or _shown_page[0] != tab:
		keep.slots = 0
	_shown_page = [tab, picked]
	# The Library's badge on the Skill book's page (castle management, section 4).
	_header.show_yard(&"library" if tab == Tab.BOOK else &"", KingdomDues.my_yard(account))
	# The forge may have folded the Character panel away on a phone; every other page follows the toggle.
	_stats_scroll.visible = _stats_toggle.button_pressed
	for body in [_slots, _list]:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
	var p := sheet.to_preset(CATALOG.presets, BASE)
	var slot_buttons: Array[Button] = []
	var first_choice: Button = null
	if tab == Tab.EQUIPMENT:
		slot_buttons = _equipment_slots()
		first_choice = _equipment_list(p)
		_info.text = _equipment_info(p)
		var worn: Array = []
		worn.append_array(sheet.armor)
		worn.append_array(sheet.weapons)
		AttributeChips.fill_totals(_worn_attr_row, worn, 18)
	elif tab == Tab.BOOK:
		AttributeChips.fill(_worn_attr_row, [])
		if int(sheet.quest_flags.get(SkillQuests.BOOK_NEW, 0)) > 0 or int(sheet.quest_flags.get(SkillQuests.BOOK_SEEN, 0)) == 0:
			sheet.quest_flags.erase(SkillQuests.BOOK_NEW)
			sheet.quest_flags[SkillQuests.BOOK_SEEN] = 1
			roster.save()
		slot_buttons = _book_themes()
		first_choice = _book_page(p)
		_info.text = "Each page is a ladder of Skill quests, counted in dungeons and Survivor runs."
		_show_stats()
	else:
		AttributeChips.fill(_worn_attr_row, [])
		slot_buttons = _skill_slots(p)
		first_choice = _skill_list(p)
		_info.text = "You equip 2 Specials and a Super."
		_show_stats()
	_slot_buttons = slot_buttons
	var again := _focusables(_list)
	if not focus_slots and keep.focus >= 0 and keep.focus < again.size():
		again[keep.focus].grab_focus()
	elif focus_slots or first_choice == null:
		slot_buttons[mini(picked, slot_buttons.size() - 1)].grab_focus()
	else:
		first_choice.grab_focus()
	_restore_scroll(keep)


## The page `_refresh` last built: [tab, picked].
var _shown_page := []


## Puts both columns back where they were scrolled once the rebuilt page is laid
## out (setting it at once would be clamped to the empty page, and the focus
## change would scroll to it).
func _restore_scroll(keep: Dictionary) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_slots.get_parent().scroll_vertical = keep.slots
	_list.get_parent().scroll_vertical = keep.list


## The controls in `body` that take focus, in tree order.
func _focusables(body: Node) -> Array[Control]:
	var out: Array[Control] = []
	for child in body.get_children():
		if child is Control and child.focus_mode != Control.FOCUS_NONE and child.visible:
			out.append(child)
		out.append_array(_focusables(child))
	return out


## Where the focused control sits among `body`'s focusable controls, or -1.
func _focus_index(body: Node) -> int:
	var owner_focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return _focusables(body).find(owner_focus) if owner_focus else -1


## The Equipment tab's slots as tiles showing what is worn: the 2 hands, then
## the 4 armor slots. Returns them in slot order.
func _equipment_slots() -> Array[Button]:
	var tiles: Array[Button] = []
	_caption(_slots, "Hands")
	var hands_row := _tile_row()
	for hand in HANDS:
		tiles.append(_slot_tile(hands_row, hand))
	_caption(_slots, "Armor")
	var armor_row := _tile_row()
	for k in range(HANDS, EQUIPMENT_SLOTS.size()):
		tiles.append(_slot_tile(armor_row, k))
	return tiles


func _tile_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_slots.add_child(row)
	return row


func _caption(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", STYLE.grace)
	# A long caption (a Super's modifiers line) wraps instead of running under the scroll bar.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


## One slot: its tile (the worn item's icon, or the slot's silhouette) and
## its name under it.
func _slot_tile(parent: Control, k: int) -> ItemTile:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	parent.add_child(column)
	var item = _equipped_item(k)
	var tile := ItemTile.of(item, _silhouette(k), _equipped_name(k), SLOT_TILE)
	column.add_child(tile)
	tile.icon_view.selected = k == picked
	var caption := Label.new()
	caption.text = SLOT_CAPTIONS[k]
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 13)
	column.add_child(caption)
	tile.pressed.connect(func(): _pick_slot(k))
	# Moving the focus onto a slot shows its choices (the pad and keys; the pointer picks
	# by a click, or its way across the slots to the list would change the list).
	tile.focus_entered.connect(func():
		if picked != k and not MenuNav.by_mouse:
			picked = k
			_refresh(true))
	return tile


## The empty slot silhouette ItemIcons.slot_texture draws for slot `k`: the
## art keeps room for four hands before the armor.
static func _silhouette(k: int) -> int:
	return k if k < HANDS else k + (4 - HANDS)


func _equipped_item(k: int):
	if k < HANDS:
		return null if k == 1 and _two_handed_main() else sheet.weapons[k]
	return sheet.armor[k - HANDS]


## The Skills tab's slots as tiles: the 2 Specials and the Super.
## Returns them in slot order.
func _skill_slots(p: FighterStats) -> Array[Button]:
	var tiles: Array[Button] = []
	_caption(_slots, VersusSelectScript.loadout_name(p))
	var row := _tile_row()
	for k in CharacterSheet.SET_SIZE:
		var a: ActionData = sheet.set_skills[k]
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		row.add_child(column)
		var tile := ItemTile.of_skill(a, a.display_name if a else "Empty", SKILL_TILE)
		tile.icon_view.selected = k == picked
		column.add_child(tile)
		var caption := Label.new()
		caption.text = Screen.SKILL_SLOT_NAMES[k]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 12)
		column.add_child(caption)
		tile.pressed.connect(func(): _pick_slot(k))
		# Moving the focus onto a slot shows its choices.
		tile.focus_entered.connect(func():
			if picked != k and not MenuNav.by_mouse:
				picked = k
				_refresh(true))
		tiles.append(tile)
	return tiles


func _pick_slot(k: int) -> void:
	picked = k
	_refresh(false)


func _equipped_name(k: int) -> String:
	if k < HANDS:
		if k == 1 and _two_handed_main():
			return "(two-handed main hand)"
		var w: WeaponData = sheet.weapons[k]
		return w.display_name + attribute_suffix(w) if w else "Empty"
	var piece: ArmorData = sheet.armor[k - HANDS]
	return piece.display_name + attribute_suffix(piece) if piece else "None"


func _two_handed_main() -> bool:
	var main: WeaponData = sheet.weapons[0]
	return main != null and main.two_handed


## The weapons (an off hand item for the off hand, any other for the main
## hand) or the armor pieces of a slot that
## `c` wears or the Armory holds (`armory`: wearable copies; every piece in the
## catalog without `c`, or for a character made before archetypes); null first
## (empty).
static func choices(k: int, c: CharacterSheet = null, armory: Array = []) -> Array:
	var all: Array = [null]
	if k < HANDS:
		all.append_array(CATALOG.weapons.filter(func(w: WeaponData): return _fits_hand(w, k)))
	else:
		all = Screen.armor_choices(k - HANDS)
	if c == null or not c.owns_gear():
		return all
	var out: Array = [null]
	for item in c.owned + armory:
		if item in out:
			continue
		# The piece worn in the other hand is not offered again, unless
		# another copy of it is owned or in the Armory (two daggers).
		if k < HANDS and item is WeaponData and item == c.weapons[1 - k] and (c.owned + armory).count(item) <= 1:
			continue
		if (k < HANDS and item is WeaponData and _fits_hand(item, k)) or (k >= HANDS and item is ArmorData and item.slot == k - HANDS):
			out.append(item)
	return out


## `list` with the empty slot first, then what is worn, then the pieces the
## character can use now, then the locked and too heavy (GearOrder), each group
## in its order.
func _usable_first(k: int, list: Array) -> Array:
	var current = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
	var empties: Array = list.filter(func(item): return item == null)
	var items: Array = list.filter(func(item): return item != null)
	return empties + GearOrder.three_groups(items,
		func(item): return item == current,
		func(item): return meets(item, k) and (k < HANDS or fits(item, k - HANDS)))


## Whether weapon `w` may go in hand `k`: an off hand item only in the off
## hand, any other weapon in the main hand, and a one-handed weapon in the off
## hand too (it parries).
static func _fits_hand(w: WeaponData, k: int) -> bool:
	if k == 1:
		return w.is_off_hand() or w.can_off_hand()
	return not w.is_off_hand()


## The Armory's pieces as wearable copies, remembering which piece each is. A
## plain piece the character already wears stays: it is a second copy.
func _armory_copies() -> Array:
	_armory_items.clear()
	var out := []
	for piece in account.pieces:
		var item := piece.to_instance()
		if _armory_items.has(item):
			continue
		_armory_items[item] = piece
		out.append(item)
	return out


## What `c`'s armor would weigh with `piece` in its slot.
static func armor_weight_with(c: CharacterSheet, piece: ArmorData, armor_slot: int) -> int:
	return GearBest.weight_with(c, piece, armor_slot)


## Whether `c` can put on `piece`: the armor can't weigh more than the
## carry capacity (taking a piece off, or a lighter one, always works).
func fits(piece: ArmorData, armor_slot: int) -> bool:
	return GearBest.fits(sheet, rules, piece, armor_slot)


## Whether `sheet`'s stats meet `item`'s requirements (always for a
## character made before archetypes, which has no gear requirements, and
## for nothing).
func meets(item, hand := 0) -> bool:
	return GearBest.meets(sheet, item, hand)


static func _requirement_text(item, hand := 0) -> String:
	return item.requirement_text(hand == 1) if item is WeaponData else (item as ArmorData).requirement_text()


func _equipment_list(p: FighterStats) -> Button:
	var k := picked
	_list_title.text = EQUIPMENT_SLOTS[k]
	if k == 1 and _two_handed_main():
		_small("Two-handed main hand: an off hand replaces it")
	var current = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
	if sheet.owns_gear():
		_best_row()
	var grid := _choice_grid()
	var first: Button = null
	for item in _usable_first(k, choices(k, sheet, _armory_copies())):
		var heavy := k >= HANDS and item != null and not fits(item, k - HANDS)
		var locked := not meets(item, k)
		if wearable_only and sheet.owns_gear() and item != null and item != current and (heavy or locked):
			continue
		var detail := _choice_text(k, item, heavy, locked)
		var tile := ItemTile.of(item, _silhouette(k),
			item.display_name if item else "Empty: leave %s bare" % EQUIPMENT_SLOTS[k].to_lower(), CHOICE_TILE)
		tile.icon_view.set_flags(locked, heavy, item != null and item == current)
		tile.icon_view.set_better(not locked and not heavy and GearBest.is_better(item, current))
		tile.pressed.connect(func(): equip(k, item))
		tile.focus_entered.connect(func():
			_show_detail(detail, null, item, k)
			_show_stats(k, item))
		grid.add_child(tile)
		if first == null or item == current:
			first = tile
	# The jewels sit under the pieces: on a phone the list is short, and the
	# pieces are what this page is for (the jewels are used at the Blacksmith).
	_jewel_row()
	_show_detail(_choice_text(k, current, false, false), null, current, k)
	_show_stats()
	return first


## Equip best and the Wearable only switch, above the list.
func _best_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	var best := _button(row, "Equip best", func():
		var n := equip_best()
		_say("Nothing better to wear." if n == 0 else "Equipped the best piece in %d slot%s." % [n, "" if n == 1 else "s"]))
	best.tooltip_text = "Wears the best piece you can use in every slot: higher tier first, then upgrade level, then gems. A green arrow marks a piece better than the one worn."
	var only := CheckButton.new()
	only.text = "Wearable only"
	only.button_pressed = wearable_only
	only.tooltip_text = "Hides the pieces you cannot wear yet (locked or too heavy). Off shows everything."
	only.toggled.connect(func(on: bool):
		wearable_only = on
		_refresh(false))
	row.add_child(only)


## Whether `item` can go in slot `k` now.
func _wearable(k: int, item) -> bool:
	return GearBest.wearable(sheet, rules, k, item)


## Puts the best wearable piece in every slot (GearBest's rule), or only in the
## bare slots in `only_slots` when given. Never trades a worn off hand for a
## two-hander. Returns how many slots changed.
func equip_best(only_slots: Array = []) -> int:
	var changed := 0
	var plan := best_plan(only_slots)
	for k in plan:
		if k == 1 and _two_handed_main():
			continue
		if equip(k, plan[k]):
			changed += 1
	return changed


## {slot: the piece Equip best would put there}: only the slots a better
## wearable piece waits for.
func best_plan(only_slots: Array = []) -> Dictionary:
	var out := {}
	for k in EQUIPMENT_SLOTS.size():
		if k == 1 and _two_handed_main():
			continue
		var current = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
		if not only_slots.is_empty() and (k not in only_slots or current != null):
			continue
		var best = null
		for item in choices(k, sheet, _armory_copies()):
			if item == null or not _wearable(k, item):
				continue
			if k == 0 and item.two_handed and not (current != null and current.two_handed) and sheet.weapons[1] != null:
				continue
			if best == null or GearBest.score(item) > GearBest.score(best):
				best = item
		if best != null and GearBest.is_better(best, current):
			out[k] = best
	return out


## Points the closed menu at a character of the roster, as `open` would.
func _aim(character_roster: CharacterRoster, at: int) -> bool:
	roster = character_roster
	slot = at
	sheet = roster.slots[at]
	if sheet == null or not sheet.owns_gear():
		return false
	account = AccountStore.load_saved(account_path)
	return true


## How many slots of the character hold worse gear than a piece it could wear
## from the Armory (the loadout check and the "better piece" tip ask).
func better_waiting(character_roster: CharacterRoster, at: int) -> int:
	return best_plan().size() if _aim(character_roster, at) else 0


## Equip best without opening the menu (the loadout check's fix). Returns how
## many slots changed.
func equip_best_for(character_roster: CharacterRoster, at: int) -> int:
	return equip_best() if _aim(character_roster, at) else 0


## A run's loot was paid: wears the best piece in each bare slot the loot has a
## piece for (the courtyard calls it before the summary). Returns the names of
## the slots filled.
func equip_bare_from(character_roster: CharacterRoster, at: int, loot: ChestLoot) -> Array[String]:
	var out: Array[String] = []
	roster = character_roster
	slot = at
	sheet = roster.slots[at]
	if not sheet.owns_gear():
		return out
	account = AccountStore.load_saved(account_path)
	var slots: Array = []
	for piece in loot.gear:
		var k := GearBest.slot_of(piece)
		if k not in slots:
			slots.append(k)
	if slots.is_empty():
		return out
	var before := {}
	for k in slots:
		before[k] = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
	equip_best(slots)
	for k in slots:
		var now = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
		if before[k] == null and now != null:
			out.append("%s: %s" % [EQUIPMENT_SLOTS[k], now.display_name])
	return out


## The jewels the Armory holds, as tiles with their counts: normal items of
## the Armory (2026-10-25), used at the Celestial Blacksmith, not here.
func _jewel_row() -> void:
	_small("Armory: %d pieces. Jewels (for the Celestial Blacksmith):" % account.pieces.size() if sheet.owns_gear() \
		else "Jewels (for the Celestial Blacksmith):")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	for kind in account.jewels.size():
		var text: String = "%s  x%d" % [JEWEL_NAMES[kind], account.jewels[kind]]
		var tile := ItemTile.of_jewel(kind, account.jewels[kind], "", CHOICE_TILE)
		tile.tooltip_text = text
		tile.focus_entered.connect(func(): _show_detail(text))
		row.add_child(tile)


## Shows `text` (the item's name, then its numbers) under the choices.
func _show_detail(text: String, skill: ActionData = null, item = null, hand := 0) -> void:
	var reqs: Array = StatMarks.requirements_of(skill if skill else item, hand == 1)
	var stats: FighterStats = sheet.fighter_stats() if sheet != null and sheet.owns_gear() else null
	StatMarks.fill(_req_row, reqs, stats, 16, skill != null and skill in sheet.fighter_stats().free_skills)
	AttributeChips.fill_piece(_attr_row, item, 18) if item != null else AttributeChips.fill(_attr_row, [])
	_chart.scores = StarChart.scores_for(skill)
	_chart.visible = skill != null and not _chart.scores.is_empty()
	var lines := text.split("\n", true, 1)
	_detail_name.text = lines[0]
	_detail.text = lines[1] if lines.size() > 1 else ""
	if skill and SkillPurposes.id_for(skill) != "":
		_detail.text = "Purpose: %s\n%s" % [SkillPurposes.name_for(skill), _detail.text]


## An empty grid of choice tiles in the list column.
func _choice_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = STATS_COLUMNS if _stats_scroll.visible else CHOICE_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	return grid


## What the detail line says of `item` for slot `k`: its name and numbers,
## and why it can't be put on.
func _choice_text(k: int, item, heavy: bool, locked: bool) -> String:
	if item == null:
		return "Empty: nothing in %s." % EQUIPMENT_SLOTS[k].to_lower()
	var text: String = _weapon_text(item) + _damage_text(k, item) if k < HANDS else _armor_text(item)
	if heavy:
		text += "\nToo heavy: armor would weigh %d of %d" % [
			armor_weight_with(sheet, item, k - HANDS), rules.carry_capacity(sheet.fighter_stats())]
	if locked:
		text += "\nLocked: your stats are too low"
	return PlainText.under_name(text, PlainText.gear(item))


## The weapon's base damage, scaling and the damage this character deals with
## it (an off hand: what its scaling does for the block) (WeaponReadout).
func _damage_text(k: int, w: WeaponData) -> String:
	if w == null:
		return ""
	if k == 1 and w.can_off_hand():
		return "\n" + WeaponReadout.dual_text(w, sheet.fighter_stats(), rules)
	return "\n" + WeaponReadout.text(w, sheet.fighter_stats(), rules)


## The requirement is not in the text: the detail's chip row shows it.
static func _weapon_text(w: WeaponData) -> String:
	if w == null:
		return "Empty"
	return "%s%s\n%s%s%s" % [w.display_name, attribute_suffix(w), Screen._tier_text(w.tier, ""), w.types_text(),
		", two-handed: takes both hands" if w.two_handed else ", off hand: gives the block" if w.is_off_hand() else ""]


static func _armor_text(piece: ArmorData) -> String:
	if piece == null:
		return "None"
	return Screen._armor_text(piece, false) + attribute_suffix(piece)


## " [Rare, +3]" for a piece with attributes: its rarity and level; the attributes
## themselves are stat icons (AttributeChips), never names.
static func attribute_suffix(item) -> String:
	if GearAttributes.slots_of(item) == 0:
		return ""
	return "  [%s%s]" % [["Normal", "Uncommon", "Rare", "Unique"][clampi(item.rarity, 0, 3)],
		"" if item.gear_level == 0 else ", +%d" % item.gear_level]


## Puts `item` in equipment slot `k` (a hand or an armor slot) and saves.
## Gear whose requirements aren't met, and armor that would be too heavy,
## isn't put on.
## An off hand item (Shield, Seal, Catalyst, Buckler) goes in the off hand and
## any other weapon in the main hand; a two-handed one empties the off hand,
## and an off hand picked next to a two-handed weapon replaces it.
func equip(k: int, item) -> bool:
	if not meets(item, 1 if item is WeaponData and k == 1 and _fits_hand(item, 1) else 0):
		return false
	if k >= HANDS and not fits(item, k - HANDS):
		return false
	# The copy the tile was built with: asking again would make fresh copies of
	# pieces with gems or a level, none of them the one picked, and the piece
	# would be worn while its Armory original stayed behind.
	if item != null and not _armory_items.has(item):
		_armory_copies()
	var from_armory: LootItem = _armory_items.get(item) if item != null else null
	var weapons := sheet.weapons.duplicate()
	var armor := sheet.armor.duplicate()
	if from_armory != null:
		sheet.owned.append(item)
	_place(k, item)
	# What the character no longer wears goes back to the Armory, which must
	# have the room (the piece just taken out of it left one).
	var spares := AccountChest.spares(sheet)
	var left: Array[LootItem] = []
	for owned in spares:
		left.append(LootItem.from_instance(owned, sheet.archetype))
	var room := account.free_slots(CHEST_CONFIG) + (1 if from_armory != null else 0)
	if left.size() > room:
		sheet.weapons = weapons
		sheet.armor = armor
		if from_armory != null:
			sheet.owned.erase(item)
		_say("The Armory is full: make room first.")
		return false
	if from_armory != null:
		account.pieces.erase(from_armory)
	for owned in spares:
		sheet.owned.erase(owned)
	account.pieces.append_array(left)
	_save()
	if visible:
		_refresh(false)
	return true


## Puts `item` in slot `k` of the sheet's gear: an off hand item goes in the
## off hand and any other weapon in the main hand, a two-handed one empties
## the off hand, and an off hand next to a two-handed weapon replaces it.
func _place(k: int, item) -> void:
	if k < HANDS:
		var w: WeaponData = item
		if w and not _fits_hand(w, k):
			# The wrong hand: an off hand item goes in the off hand, the rest in the main hand.
			k = 1 if w.is_off_hand() else 0
		if w and w.two_handed:
			sheet.weapons[0] = w
			sheet.weapons[1] = null
		else:
			sheet.weapons[k] = w
			if w and k == 1 and _two_handed_main():
				sheet.weapons[0] = null
	else:
		sheet.armor[k - HANDS] = item


## The character's stats with `item` in slot `k` instead of what it wears,
## for the Character panel's before / after (the gear is put back).
func preview_stats(k: int, item) -> FighterStats:
	var weapons := sheet.weapons.duplicate()
	var armor := sheet.armor.duplicate()
	_place(k, item)
	var p := sheet.to_preset(CATALOG.presets, BASE)
	sheet.weapons = weapons
	sheet.armor = armor
	return p


## The Character panel's rows for the character as it is; with `k` and
## `item`, set against wearing `item` in slot `k` (CharacterStats.compare).
func stat_rows(k := -1, item = null) -> Array[Dictionary]:
	var before := CharacterStats.rows(sheet.to_preset(CATALOG.presets, BASE), rules, CONFIG)
	if k < 0:
		return CharacterStats.compare(before, before)
	return CharacterStats.compare(before, CharacterStats.rows(preview_stats(k, item), rules, CONFIG))


## Shows or hides the Character panel; the choices reflow around it.
func _toggle_stats() -> void:
	_stats_scroll.visible = _stats_toggle.button_pressed
	_refresh(false)


## Fills the Character panel: every number of the character, and with `k`
## and `item` (the focused choice) the change wearing it would make, "+12" in
## gold when better and "-3" in red when worse. Hover and focus are the same
## thing on the tiles, so the pad sees it too.
func _show_stats(k := -1, item = null) -> void:
	if _stats_body == null:
		return
	for child in _stats_body.get_children():
		_stats_body.remove_child(child)
		child.queue_free()
	var grid: GridContainer = null
	var group := ""
	for row in stat_rows(k, item):
		if row.group != group:
			group = row.group
			var title := Label.new()
			title.text = group
			title.add_theme_color_override("font_color", STYLE.grace)
			_stats_body.add_child(title)
			grid = GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 8)
			_stats_body.add_child(grid)
		grid.add_child(CharacterStatsPanel.name_cell(row, 14))
		grid.add_child(_stat_label(CharacterStats.format(row.value, row.fmt), STYLE.grace_pale, HORIZONTAL_ALIGNMENT_RIGHT))
		var tint := STYLE.buff_up if row.mood > 0 else STYLE.buff_down if row.mood < 0 else STYLE.bone
		var change := _stat_label(row.delta_text, tint, HORIZONTAL_ALIGNMENT_RIGHT)
		change.custom_minimum_size.x = 64
		grid.add_child(change)
		var gutter := Control.new()
		gutter.custom_minimum_size.x = 10
		grid.add_child(gutter)


func _stat_label(text: String, color: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	return l


## Tells the player why a pick was refused.
func _say(text: String) -> void:
	if _info == null:
		return
	_info.text = text
	SoundPlayer.sfx(&"ui_error", 0.6)


func _equipment_info(p: FighterStats) -> String:
	return "Armor weight %d of %d (carry capacity)   Defense %d   Barrier %d   Delayed damage %d%%   Health %d" % [
		CharacterSheet.armor_weight(sheet.armor), rules.carry_capacity(sheet.fighter_stats()), p.total_defense(rules), p.max_barrier(rules),
		p.glancing_percent(rules), rules.max_health(p)]


## The learned Skills of the picked slot's kind; those the weapons can't use
## are shown, locked, with why.
func _skill_list(p: FighterStats) -> Button:
	var i := picked
	var kind: CharacterSheet.Kind = CharacterSheet.SET_KINDS[i]
	_list_title.text = "%s: your %ss" % [Screen.SKILL_SLOT_NAMES[i], CharacterSheet.KIND_NAMES[kind]]
	var current: ActionData = sheet.set_skills[picked]
	var learned: Array[ActionData] = sheet.learned(kind)
	if learned.is_empty():
		_small("No %ss learned yet: Skill quests teach them (see the Skill book)." % CharacterSheet.KIND_NAMES[kind])
	var target := picked
	var forge_first: Button = null
	if kind == CharacterSheet.Kind.SUPER and current != null and not SuperMods.of(current).is_empty():
		forge_first = _forge(current)
	var first := _skill_tile(_choice_grid(), null, "", current == null, func(): put_skill(target, null), p)
	# One captioned group per weapon type, so a long list reads in parts.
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
			var why := locked_reason(a, p)
			var note := in_slot_note(a)
			var tile := _skill_tile(grid, a, why, a == current, func(): put_skill(target, a), p, note)
			if a == current:
				first = tile
	_show_detail(_skill_text(current, "", p), current)
	return forge_first if forge_first != null else first


## The Super forge (skill rework 2 step 2b, for now in the Armory until the big
## book): the 6 modifiers of `sup` as switches. The first carried is free,
## each further one costs a bar more and hits harder; locked ones show their
## quest. Returns the first switch.
func _forge(sup: ActionData) -> Button:
	var carried := sheet.mod_picks(sup)
	var bars := SuperMods.cost(sup, carried)
	_caption(_list, "Modifiers %d of %d, %d bar%s" % [carried.size(), SuperMods.max_picks(sup), bars,
		"" if bars == 1 else "s"])
	# On a phone the modifiers take the Character panel's room (to-do sweep 2026-11-12: they scrolled in a
	# small box), so all six show in two rows of three.
	if UiTheme.small_screen():
		_stats_scroll.visible = false
	var grid := GridContainer.new()
	grid.columns = FORGE_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(grid)
	var first: Button = null
	for m in SuperMods.of(sup):
		var id := str(m.id)
		var open := SuperMods.unlocked(sup, m, sheet.quest_flags)
		var on := id in carried
		var b := Button.new()
		b.custom_minimum_size = Vector2(FORGE_BUTTON, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		if not open:
			# Dimmed with its count, the name stays readable (the detail says how to unlock it).
			var have: Array = SuperMods.progress(sup, m, sheet.quest_flags)
			b.text = "%s  %d/%d" % [m.name, mini(have[0], have[1]), have[1]]
			b.modulate = Color(1, 1, 1, 0.6)
		else:
			# A switch, lit gold while carried (the tabs' look), not "[x]" text.
			b.text = str(m.name)
			b.toggle_mode = true
			b.button_pressed = on
		var detail: String = "%s\n%s" % [m.name, m.text]
		if not open:
			detail += "\nTo unlock: %s." % m.unlock.text
		elif not on:
			detail += "\n" + ("Free: the first modifier costs nothing." if carried.is_empty()
				else "Costs a bar more and adds %d%% damage." % SuperMods.DAMAGE_PER_BAR)
		b.focus_entered.connect(func(): _show_detail(detail, sup))
		b.pressed.connect(func(): toggle_mod(sup, id))
		grid.add_child(b)
		if first == null:
			first = b
	return first


## Puts modifier `id` on `sup` or takes it off, and saves. False when it can't
## go on (locked, or the gauge is full).
func toggle_mod(sup: ActionData, id: String) -> bool:
	var carried := sheet.mod_picks(sup)
	if id in carried:
		carried.erase(id)
	else:
		var m := SuperMods.find(sup, id)
		if m.is_empty() or not SuperMods.unlocked(sup, m, sheet.quest_flags):
			_say("Locked: %s." % m.get("unlock", {}).get("text", "not yet"))
			return false
		if carried.size() >= SuperMods.max_picks(sup):
			_say("The gauge holds %d bars: take a modifier off first." % SuperMods.MAX_BARS)
			return false
		carried.append(id)
	sheet.set_mod_picks(sup, carried)
	sheet.note_quest("super_mod_set")
	roster.save()
	if visible:
		_refresh(false)
	return true


## A tile in `grid` for Skill `a` (null: empty), locked when `why` isn't "".
## `p` is the fighter its damage is read for.
func _skill_tile(grid: GridContainer, a: ActionData, why: String, worn: bool, on_press: Callable,
		p: FighterStats, note := "") -> ItemTile:
	var tile := ItemTile.of_skill(a, a.display_name if a else "Empty", CHOICE_TILE)
	tile.icon_view.set_flags(why != "", false, worn and a != null)
	tile.pressed.connect(on_press)
	var text := _skill_text(a, why if why != "" else note, p)
	tile.focus_entered.connect(func(): _show_detail(text, a))
	grid.add_child(tile)
	return tile


## What the detail says of Skill `a`: its name, its kind and weapon type, what it
## needs and does, and why it can't be equipped.
## With `p` the fighter, the damage one hit deals (SkillReadout).
static func _skill_text(a: ActionData, why: String, p: FighterStats = null) -> String:
	if a == null:
		return "Empty\nNothing in this slot."
	# One sentence says what it does (PlainText, built from its data); the hand
	# written description shows only for a Skill that has none (menu text pass,
	# 2026-11-14). Its kind and weapon type are the list's headings.
	var plain := PlainText.skill(a)
	var text: String = a.display_name + ("\n" + a.description if plain == "" else "")
	var picks: Array = p.upgrades_of(a) if p else []
	if not picks.is_empty():
		text += "\nUpgrades: " + ", ".join(picks.map(func(id): return str(SkillUpgrades.node(a, str(id)).get("name", id))))
	var damage := SkillReadout.text(a, p, CONFIG) if p else ""
	if damage != "":
		text += "\n" + damage
	var body := PlainText.under_name(text, plain)
	if why == "":
		return body
	# The reason leads, so a long detail can't push it out of the window.
	var cut := body.find("\n")
	return body + "\n" + why if cut < 0 else body.substr(0, cut) + "\n" + why + body.substr(cut)


## Why Skill `a` can't be worn at all, or "": a stat short (named, with the
## points) or no weapon of its type in hand. Only these show the padlock and
## refuse a press; a learned Skill with neither is always equippable.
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
			return "Worn in %s: press to move it here." % Screen.SKILL_SLOT_NAMES[k]
	return ""


# --- The Skill book (skill rework 2 step 4) ---

## The book's pages, one per theme of the character's archetype (SkillQuests),
## as buttons: the theme's name and how many of its Skills are learned.
func _book_themes() -> Array[Button]:
	var out: Array[Button] = []
	_caption(_slots, "Skill book")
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
	if not themes.is_empty():
		# The last page: the equipped Super's forge (its modifiers).
		var k := themes.size()
		var forge := _button(_slots, "Super forge", func(): _pick_slot(k))
		forge.toggle_mode = true
		forge.button_pressed = picked == k
		forge.alignment = HORIZONTAL_ALIGNMENT_LEFT
		forge.focus_entered.connect(func():
			if picked != k and not MenuNav.by_mouse:
				picked = k
				_refresh(true))
		out.append(forge)
	if out.is_empty():
		out.append(_button(_slots, "Back to Skills", func(): show_tab(Tab.SKILLS)))
	return out


## The picked theme's page: the learned Skills, the next one with its quest and
## progress, and the ones after it as silhouettes with their quest. Returns the
## first tile.
var _book_seen := -1


func _book_page(p: FighterStats) -> Button:
	# Turning to another page of the book rustles.
	if _book_seen != picked:
		if _book_seen != -1:
			SoundPlayer.sfx(&"book_page")
		_book_seen = picked
	var themes := SkillQuests.visible_themes(sheet)
	if themes.is_empty():
		_list_title.text = "Skill book"
		return null
	if picked == themes.size():
		return _book_forge(p)
	var t: Dictionary = themes[clampi(picked, 0, themes.size() - 1)]
	var next := SkillQuests.next_step(sheet, t)
	# How far: a count, a level or the stats (the Ascension: "Strength 84 / 122").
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
	var shown_detail := false
	for step in t.steps:
		var a := SkillQuests.skill_of(step)
		if a == null:
			continue
		var tile: ItemTile
		var text := ""
		var skill: ActionData = a
		if sheet.knows(a):
			tile = ItemTile.of_skill(a, a.display_name, CHOICE_TILE)
			var why := locked_reason_any(a, p)
			tile.icon_view.set_flags(why != "", false, a in sheet.set_skills)
			text = _skill_text(a, why, p)
			if a in sheet.set_skills:
				text += "\nLearned and equipped."
			elif why == "":
				text += "\nLearned: press to equip it."
			tile.pressed.connect(func(): _book_equip(a, p))
		elif not shown_next:
			shown_next = true
			tile = ItemTile.of_skill(a, a.display_name, CHOICE_TILE)
			tile.icon_view.set_flags(true, false, false)
			var progress := SkillQuests.progress_text(sheet, t, step)
			text = _skill_text(a, "To learn it: %s%s." % [SkillQuests.quest_text_for(sheet, t, step),
				(" (" + progress + ")") if progress != "" else ""], p)
		else:
			tile = ItemTile.of_skill(null, "A %s Skill to come" % t.name, CHOICE_TILE)
			text = "A %s Skill to come\n%s to learn it." % [t.name, SkillQuests.quest_text_for(sheet, t, step)]
			skill = null
		tile.focus_entered.connect(func(): _show_detail(text, skill))
		# The page opens on the Skill being learned (or the last one learned).
		if not shown_detail and (not sheet.knows(a) or step == t.steps[-1]):
			shown_detail = true
			_show_detail(text, skill)
		grid.add_child(tile)
		if first == null:
			first = tile
	return first


## The book's forge page: the equipped Super's modifiers, with what the Super
## costs and how hard it hits with them.
func _book_forge(p: FighterStats) -> Button:
	_list_title.text = "Super forge"
	var sup: ActionData = sheet.set_skills[CharacterSheet.SET_SIZE - 1]
	if sup == null or SuperMods.of(sup).is_empty():
		_small("Equip a Super (press one on its theme's page, or on the Skills tab) to set its modifiers here.")
		_show_detail(_skill_text(sup, "", p), sup)
		return null
	var carried := sheet.mod_picks(sup)
	_small("Now: %d bar%s, +%d%% damage. The first modifier is free; each further one costs a bar and adds %d%% damage." % [
		SuperMods.cost(sup, carried), "" if SuperMods.cost(sup, carried) == 1 else "s",
		maxi(0, carried.size() - 1) * SuperMods.DAMAGE_PER_BAR, SuperMods.DAMAGE_PER_BAR])
	var first := _forge(sup)
	_show_detail(_skill_text(sup, "", p), sup)
	return first


## The book's press on a learned Skill: it goes in a slot of its kind (the
## Special slot filled longest ago when both are full) and saves.
var _book_last := -1


func _book_equip(a: ActionData, p: FighterStats) -> void:
	var k := SkillQuests.equip(sheet, a, p, _book_last)
	if k < 0:
		SoundPlayer.sfx(&"ui_error")
		return
	if a.is_special:
		_book_last = k
	roster.save()
	SoundPlayer.sfx(&"ui_select")
	_refresh(false)


## Why learned Skill `a` can't be worn at all (stats or weapons), or "".
func locked_reason_any(a: ActionData, p: FighterStats) -> String:
	if not CharacterSheet.meets(a, p):
		return "Learned. Your stats are too low to use it yet."
	if not CharacterSheet.usable(a, CharacterSheet.hands(p)):
		return "Learned. Needs a %s weapon in hand." % ActionData.skill_class_name(a.required_class)
	return ""


## Puts Skill `a` (or nothing) in Skill slot `k` and saves.
## A locked Skill (stats short, wrong weapon) or one not learned is refused with
## the reason; a Skill worn in another slot moves, leaving that slot empty.
func put_skill(k: int, a: ActionData) -> bool:
	if a != null:
		var why := "Not learned yet: see the Skill book." if not sheet.knows(a) else locked_reason(a, sheet.fighter_stats())
		if why != "":
			_say(why)
			return false
		for j in CharacterSheet.SET_SIZE:
			if j != k and sheet.set_skills[j] == a:
				sheet.set_skills[j] = null
	sheet.set_skills[k] = a
	roster.save()
	if visible:
		_refresh(false)
	return true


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


## B goes from the list of choices back to the slots; on the slots it does
## nothing (only Start, Esc and the Close button leave the Armory).
func _step_back() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus and _list.is_ancestor_of(focus) and not _slot_buttons.is_empty():
		_slot_buttons[mini(picked, _slot_buttons.size() - 1)].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Only Esc, Start and the Close button leave; B steps back a level, never out.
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
		show_tab(((int(tab) + (1 if right else TAB_NAMES.size() - 1)) % TAB_NAMES.size()) as Tab)
