extends Control
## The courtyard's Armory (2026-10-25; the gear chest before it): gear only (2026-12-03, "One job per NPC").
## The Armory is the account's one normal chest, shared by all its characters: what the end chests drop lands
## in it, and anything in it can be worn from here, the piece it replaces going back in. One page, three
## columns: what the character wears (the slots, with the armor's totals under them), the choices for the
## picked slot as an icon grid, and one CompareCard for the focused choice (what changes against what is
## worn, green up and red down, and whether the requirements are met). The Character toggle swaps the card
## for the full stat panel. Pieces whose stat requirements aren't met are shown but locked; armor is also
## limited by weight (what's worn can't weigh more than the carry capacity). Jewels are the Celestial
## Blacksmith's, Skills the Skill book stand's. Every change is saved at once.
## Gamepad: D-pad or left stick, A to pick, Start closes (B steps back). Keyboard: arrows or WASD, Enter, Esc.
## Touch: tap.

signal closed
## The character's gear changed and was saved (Online mode tells the room at once).
signal gear_changed
## No longer raised (the Kingdom Bank button left the Armory); kept so the courtyard's connect still parses.
@warning_ignore("unused_signal")
signal kingdom_requested

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const Screen := preload("res://scripts/game/characters_screen.gd")

## The one page. SKILLS and BOOK are dead names kept only so courtyard.gd and the tests that still
## say `Tab.BOOK` parse until the Skill book stand's wiring merges; they show the same gear page.
enum Tab { EQUIPMENT, SKILLS, BOOK }
## The slots: the weapon (CharacterSheet.weapons), then the armor slots (ArmorData.Slot).
const EQUIPMENT_SLOTS := ["Weapon", "Helm", "Gloves", "Chest", "Pants"]
const HANDS := 1
const PANEL_SIZE := Vector2(1200, 670)
## The side of a slot tile and of a choice tile, and the choice tiles in a row.
const SLOT_TILE := 64
const CHOICE_TILE := 72
const CHOICE_COLUMNS := 6
const SLOTS_WIDTH := 300
const CARD_WIDTH := 350
## The least height of the choice list: the grid is never squeezed out.
const LIST_MIN_HEIGHT := 200
## The small names under the slot tiles.
const SLOT_CAPTIONS := ["Weapon", "Helm", "Gloves", "Chest", "Pants"]

var roster: CharacterRoster
var slot := 0
## The character being equipped (the roster's own, saved after each change).
var sheet: CharacterSheet
## The account's Armory (`account.pieces`), loaded when the menu opens and saved
## with the character after every change; tests use their own file.
var account := AccountChest.new()
var account_path := ""
## The Armory pieces listed as wearable copies (a LootItem by its item), rebuilt with each list.
var _armory_items := {}
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
## The list shows only what the character can wear now (locked and too heavy pieces hidden); a switch
## above the list shows everything.
var wearable_only := true
var tab := Tab.EQUIPMENT
## Kept so the courtyard's older wiring still parses; the Armory has one page.
var next_tab := 0
## The slot picked: 0 to 4 (EQUIPMENT_SLOTS).
var picked := 0
var _title: Label
var _header: MenuHeader
var _slots: VBoxContainer
var _totals: GridContainer
var _list: VBoxContainer
var _list_title: Label
var _slot_buttons: Array[Button] = []
var _info: Label
## The right column: the compare card, or (the Character toggle on) the full stat panel.
var card: CompareCard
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
	MenuHints.attach(self, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK, MenuHints.MENU])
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
	_header.help_topic = &"attributes"
	header.add_child(_header)
	_title = _header.title
	_stats_toggle = _button(header, "Character", _toggle_stats)
	_stats_toggle.toggle_mode = true
	_stats_toggle.button_pressed = false
	_stats_toggle.custom_minimum_size = Vector2(100 if UiTheme.small_screen() else 130, 44)
	_button(header, UiTheme.close_text(), close).custom_minimum_size = \
		Vector2(100 if UiTheme.small_screen() else 190, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	# Left: what is worn, with the totals under it.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(SLOTS_WIDTH, 0)
	left.add_theme_constant_override("separation", 8)
	MenuNav.mark_zone(left)
	row.add_child(left)
	_slots = VBoxContainer.new()
	_slots.add_theme_constant_override("separation", 6)
	left.add_child(_slots)
	_totals = GridContainer.new()
	_totals.columns = 2
	_totals.add_theme_constant_override("h_separation", 12)
	_totals.add_theme_constant_override("v_separation", 2)
	left.add_child(_totals)
	# Middle: the choices.
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	_list_title = Label.new()
	_list_title.add_theme_color_override("font_color", STYLE.grace)
	middle.add_child(_list_title)
	_list = _scrolled(middle, 0)
	# The grid keeps room whatever the card says.
	_list.get_parent().custom_minimum_size = Vector2(0, LIST_MIN_HEIGHT)
	# Right: the card, or the full stats.
	card = CompareCard.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	row.add_child(card)
	_stats_body = _scrolled(row, CARD_WIDTH)
	_stats_scroll = _stats_body.get_parent()
	_stats_scroll.visible = false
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
	next_tab = 0
	show_tab(Tab.EQUIPMENT)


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


## Shows the page with slot `focus_slot` picked (the Armory has one page; `t` is kept for older callers).
func show_tab(_t: Tab = Tab.EQUIPMENT, focus_slot := 0) -> void:
	picked = focus_slot
	_refresh(true)


## Rebuilds the columns; `focus_slots` puts the focus on the picked slot,
## else on the list. A rebuild of the page already shown (a press on one of
## its tiles) keeps both columns where they were scrolled and the focus on the
## control pressed, so a tap on a phone doesn't jump back to the top.
func _refresh(focus_slots: bool) -> void:
	var same_page := _shown_page == [picked]
	var keep := {
		"list": _list.get_parent().scroll_vertical if same_page else 0,
		"focus": _focus_index(_list) if same_page else -1,
	}
	_shown_page = [picked]
	_stats_scroll.visible = _stats_toggle.button_pressed
	card.visible = not _stats_scroll.visible
	for body in [_slots, _list]:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
	var p := sheet.to_preset(CATALOG.presets, BASE)
	var slot_buttons := _equipment_slots()
	_fill_totals(p)
	var first_choice := _equipment_list(p)
	_info.text = ""
	_slot_buttons = slot_buttons
	var again := _focusables(_list)
	if not focus_slots and keep.focus >= 0 and keep.focus < again.size():
		again[keep.focus].grab_focus()
	elif focus_slots or first_choice == null:
		slot_buttons[mini(picked, slot_buttons.size() - 1)].grab_focus()
	else:
		first_choice.grab_focus()
	_restore_scroll(keep)


## The page `_refresh` last built: [picked].
var _shown_page := []


## Puts the list back where it was scrolled once the rebuilt page is laid out (setting it at once would
## be clamped to the empty page, and the focus change would scroll to it).
func _restore_scroll(keep: Dictionary) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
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


## The slots as tiles showing what is worn: the weapon, then the 4 armor slots. Returns them in slot order.
func _equipment_slots() -> Array[Button]:
	var tiles: Array[Button] = []
	_caption(_slots, "Weapon")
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
	row.add_theme_constant_override("separation", 8)
	_slots.add_child(row)
	return row


func _caption(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", STYLE.grace)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


## One slot: its tile (the worn item's icon, or the slot's silhouette) and its name under it.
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
			_refresh(true)
		else:
			_show_worn(k))
	return tile


## The totals under the slots: Defense, Barrier, Weight "x of y" (red when over), Health.
func _fill_totals(p: FighterStats) -> void:
	for child in _totals.get_children():
		_totals.remove_child(child)
		child.queue_free()
	var weight := GearBest.carried(sheet)
	var capacity := rules.carry_capacity(sheet.fighter_stats())
	var lines := [["Defense", str(p.total_defense(rules)), false], ["Barrier", str(p.max_barrier(rules)), false],
		["Weight", "%d of %d" % [weight, capacity], weight > capacity], ["Health", str(rules.max_health(p)), false]]
	for line in lines:
		var name := _stat_label(line[0], STYLE.bone, HORIZONTAL_ALIGNMENT_LEFT)
		name.name = "Total_" + line[0]
		_totals.add_child(name)
		var value := _stat_label(line[1], STYLE.health if line[2] else STYLE.grace_pale, HORIZONTAL_ALIGNMENT_LEFT)
		value.name = "Value_" + line[0]
		_totals.add_child(value)


## The empty slot silhouette ItemIcons.slot_texture draws for slot `k`: the
## art keeps room for four hands before the armor (only the first is used since trinity step 4b).
static func _silhouette(k: int) -> int:
	return k if k < HANDS else k + (4 - HANDS)


func _equipped_item(k: int):
	if k < HANDS:
		return sheet.weapons[k]
	return sheet.armor[k - HANDS]


## What the focused worn piece shows on the card: plain numbers, "Worn".
func _show_worn(k: int) -> void:
	var item = _equipped_item(k)
	var now := sheet.to_preset(CATALOG.presets, BASE)
	card.show_gear(item, item, now, now, "Worn" if item != null else "Nothing worn", false, rules)


func _pick_slot(k: int) -> void:
	picked = k
	_refresh(false)


func _equipped_name(k: int) -> String:
	if k < HANDS:
		var w: WeaponData = sheet.weapons[k]
		return w.display_name + attribute_suffix(w) if w else "Empty"
	var piece: ArmorData = sheet.armor[k - HANDS]
	return piece.display_name + attribute_suffix(piece) if piece else "None"


## The weapons or the armor pieces of a slot that
## `c` wears or the Armory holds (`armory`: wearable copies; every piece in the
## catalog without `c`, or for a character made before archetypes); null first
## (empty).
static func choices(k: int, c: CharacterSheet = null, armory: Array = []) -> Array:
	var all: Array = [null]
	if k < HANDS:
		all.append_array(CATALOG.weapons)
	else:
		all = Screen.armor_choices(k - HANDS)
	if c == null or not c.owns_gear():
		return all
	var out: Array = [null]
	for item in c.owned + armory:
		if item in out:
			continue
		if (k < HANDS and item is WeaponData) or (k >= HANDS and item is ArmorData and item.slot == k - HANDS):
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
		func(item): return meets(item) and fits_slot(k, item))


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


## Whether `item` (a weapon for slot 0, armor for the others) can be carried in equipment slot `k`: a weapon
## weighs like armor, so the same rule locks it (an empty slot always fits).
func fits_slot(k: int, item) -> bool:
	if item == null:
		return true
	return GearBest.fits_weapon(sheet, rules, item) if k < HANDS else fits(item, k - HANDS)


## Whether `sheet`'s stats meet `item`'s requirements (always for a
## character made before archetypes, which has no gear requirements, and
## for nothing).
func meets(item) -> bool:
	return GearBest.meets(sheet, item)


static func _requirement_text(item) -> String:
	return item.requirement_text()


func _equipment_list(_p: FighterStats) -> Button:
	var k := picked
	_list_title.text = EQUIPMENT_SLOTS[k]
	var current = _equipped_item(k)
	if sheet.owns_gear():
		_best_row()
	var grid := _choice_grid()
	var first: Button = null
	for item in _usable_first(k, choices(k, sheet, _armory_copies())):
		var heavy := item != null and not fits_slot(k, item)
		var locked := not meets(item)
		if wearable_only and sheet.owns_gear() and item != null and item != current and (heavy or locked):
			continue
		var tile := ItemTile.of(item, _silhouette(k),
			item.display_name if item else "Empty: leave %s bare" % EQUIPMENT_SLOTS[k].to_lower(), CHOICE_TILE)
		tile.icon_view.set_flags(locked, heavy, item != null and item == current)
		var kind := choice_badge(item, current, locked, heavy, GearBest.preferred_cut(sheet) if sheet.owns_gear() else &"")
		if kind != 0:
			tile.add_child(Badge.new(kind))
		tile.pressed.connect(func(): equip(k, item))
		tile.focus_entered.connect(func():
			_show_choice(k, item, heavy, locked)
			_show_stats(k, item))
		grid.add_child(tile)
		if first == null or item == current:
			first = tile
	_show_worn(k)
	_show_stats()
	return first


## The corner badge of a choice against what is worn: 1 green up (better), -1 red down (worse), 0 none
## (the piece worn, an empty slot, a tie, or a piece that is locked or too heavy, which show the lock).
static func choice_badge(item, current, locked: bool, heavy: bool, preferred: StringName = &"") -> int:
	if item == null or item == current or locked or heavy:
		return 0
	var mine := GearBest.score(item, preferred)
	var worn := GearBest.score(current, preferred)
	if mine > worn and not GearBest.keeps_defense(current, item):
		return 0
	return 1 if mine > worn else -1 if mine < worn else 0


## Why `item` can't go in slot `k`, or "": the first stat short ("Needs 12 Strength"), or too heavy.
func lock_reason(k: int, item) -> String:
	if item == null:
		return ""
	if not meets(item):
		var stats := sheet.fighter_stats()
		for pair in StatMarks.requirements_of(GearInstance.base_of(item) if item is Resource and GearInstance.is_instance(item) else item):
			if int(stats.get(pair[0])) < pair[1]:
				return "Needs %d %s" % [pair[1], StatMarks.NAMES[pair[0]]]
		return "Needs more stats"
	if not fits_slot(k, item):
		return "Too heavy: %d of %d" % [GearBest.weight_with_item(sheet, k, item), rules.carry_capacity(sheet.fighter_stats())]
	return ""


## Fills the card for the focused choice `item` of slot `k`.
func _show_choice(k: int, item, heavy: bool, locked: bool) -> void:
	var current = _equipped_item(k)
	var now := sheet.to_preset(CATALOG.presets, BASE)
	var why := lock_reason(k, item) if heavy or locked else ""
	var state := why
	if why == "":
		state = "Worn" if item != null and item == current else "A: leave it bare" if item == null else "A: wear"
	card.show_gear(item, current, now, preview_stats(k, item), state, why != "", rules)


## Equip best and the Wearable only switch, above the list.
func _best_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	var best := _button(row, "Equip best", func():
		var n := equip_best()
		_say("Nothing better to wear." if n == 0 else "Equipped the best piece in %d slot%s." % [n, "" if n == 1 else "s"]))
	best.tooltip_text = "Wears the best piece you can use in every slot: higher tier first, then upgrade level, then the cut you wear most, then attributes. A green arrow marks a piece better than the one worn."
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
## bare slots in `only_slots` when given. Returns how many slots changed.
func equip_best(only_slots: Array = []) -> int:
	var before := _worn_keys()
	# The weapon first (it decides damage): the best one the character can carry on its own. Armor comes off
	# from the helm down until it fits, then the armor is picked again in the room the weapon leaves.
	var weapon: WeaponData = _best_weapon(only_slots)
	if weapon != null:
		var room := rules.carry_capacity(sheet.fighter_stats()) - weapon.weight
		var fitted := CharacterSheet.fit_armor(sheet.armor, room)
		for k in sheet.armor.size():
			if sheet.armor[k] != null and fitted[k] == null:
				equip(HANDS + k, null)
		equip(0, weapon)
	var plan := best_plan(only_slots)
	for k in plan:
		if k >= HANDS:
			equip(k, plan[k])
	var changed := 0
	var after := _worn_keys()
	for k in before.size():
		if before[k] != after[k]:
			changed += 1
	return changed


## What each slot holds as a comparable text (the Armory hands pieces back as fresh copies).
func _worn_keys() -> Array:
	var out := []
	for k in EQUIPMENT_SLOTS.size():
		var item = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
		out.append("" if item == null else "%s|%d|%d|%d" % [item.display_name, item.tier if not item is LootItem else 0,
			int(item.gear_level), item.attributes.size()])
	return out


## The weapon Equip best would take: the best one that meets its requirements and weighs no more than the
## capacity alone (armor makes room for it), when it beats the weapon in hand. `only_slots` can leave it out.
func _best_weapon(only_slots: Array = []) -> WeaponData:
	var current = sheet.weapons[0]
	if not only_slots.is_empty() and (0 not in only_slots or current != null):
		return null
	var preferred := GearBest.preferred_cut(sheet)
	var best = null
	for item in choices(0, sheet, _armory_copies()):
		if item == null or not GearBest.carryable_weapon(sheet, rules, item):
			continue
		if best == null or GearBest.score(item, preferred) > GearBest.score(best, preferred):
			best = item
	return best if best != null and GearBest.is_better(best, current, preferred) else null


## {slot: the piece Equip best would put there}: only the slots a better
## wearable piece waits for.
func best_plan(only_slots: Array = []) -> Dictionary:
	var out := {}
	for k in EQUIPMENT_SLOTS.size():
		var current = sheet.weapons[k] if k < HANDS else sheet.armor[k - HANDS]
		if not only_slots.is_empty() and (k not in only_slots or current != null):
			continue
		var best = null
		var preferred := GearBest.preferred_cut(sheet)
		for item in choices(k, sheet, _armory_copies()):
			if item == null or not (GearBest.carryable_weapon(sheet, rules, item) if k < HANDS else _wearable(k, item)):
				continue
			if not GearBest.keeps_defense(current, item):
				continue
			if best == null or GearBest.score(item, preferred) > GearBest.score(best, preferred):
				best = item
		if best != null and GearBest.is_better(best, current, preferred):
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


## Puts `item` in equipment slot `k` (a hand or an armor slot) and saves.
## Gear whose requirements aren't met, and armor that would be too heavy,
## isn't put on.
func equip(k: int, item) -> bool:
	if not meets(item):
		return false
	if not fits_slot(k, item):
		return false
	# The copy the tile was built with: asking again would make fresh copies of
	# pieces with attributes or a level, none of them the one picked, and the piece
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


## Puts `item` in slot `k` of the sheet's gear: the weapon, or an armor piece.
func _place(k: int, item) -> void:
	if k < HANDS:
		sheet.weapons[k] = item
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
	if _stats_body == null or not _stats_scroll.visible:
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
		if row.get("sentence", "") != "":
			grid.add_child(CharacterStatsPanel.sentence_label(row))
			for _i in 3:
				grid.add_child(Control.new())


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


## An empty grid of choice tiles in the list column.
func _choice_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = CHOICE_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	return grid


## " [Rare, +3]" for a piece with attributes: its rarity and level; the attributes
## themselves are stat icons (AttributeChips), never names.
static func attribute_suffix(item) -> String:
	if GearAttributes.slots_of(item) == 0:
		return ""
	return "  [%s%s]" % [["Normal", "Uncommon", "Rare", "Unique"][clampi(item.rarity, 0, 3)],
		"" if item.gear_level == 0 else ", +%d" % item.gear_level]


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
	if back:
		get_viewport().set_input_as_handled()
		close()
	elif step_back:
		get_viewport().set_input_as_handled()
		_step_back()


## A small disc in a tile's top right corner: a green up arrow (better than what is worn) or a red down
## arrow (worse). Colours from the ArtStyle.
class Badge extends Control:
	var kind := 0

	func _init(k: int) -> void:
		kind = k
		name = "Badge"
		set_meta(&"kind", k)
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		custom_minimum_size = Vector2(24, 24)
		size = Vector2(24, 24)
		position = Vector2(-26, 2)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var style: ArtStyle = preload("res://art/style/kingdom.tres")
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 1.0
		draw_circle(c, r + 1.5, style.ink)
		draw_circle(c, r, style.stamina if kind > 0 else style.health)
		var up := -1.0 if kind > 0 else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.6 * up), c + Vector2(r * 0.6, -r * 0.45 * up),
			c + Vector2(-r * 0.6, -r * 0.45 * up)]), style.bone)
