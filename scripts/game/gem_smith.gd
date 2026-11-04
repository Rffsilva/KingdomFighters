extends Control
## The Gemsmith, the NPC at the castle courtyard's counter: a menu over the
## courtyard with two tabs, paid in the account's gold (docs/design/
## equipment-and-loot.md, Gems and Crafting).
## Gear: the pieces with gem slots (the character's worn ones and the Armory's);
## picking one lists the gems in the pouch to Enchant it with, and Prime
## (destroy all its gems, open its slots) and Salvage (break the piece, keep
## its gems). From +10 the gems are locked: Salvage still works, with a
## warning. Gems: the pouch; 3 gems of one kind and size combine into 1 of the
## next size.
## Every change is saved at once. Pieces, gems and jewels are icon tiles (ItemTile,
## docs/design/item-icons.md): the focused one's name and numbers show under
## the lists, a gem's count is on its tile. Upgrade levels are the Celestial
## Blacksmith's (celestial_blacksmith.gd, which builds on this menu).
## Gamepad: D-pad or left stick, A to pick, LB / RB switch tabs, Start
## closes (B steps back). Keyboard: arrows or WASD, Enter, Q / E, Esc. Touch: tap.

signal closed
## The character's gear or gems changed and were saved (Online mode tells the room at once).
signal gear_changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GEMS: GemTable = preload("res://data/gems/gem_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const PANEL_SIZE := Vector2(1200, 690)
const RARITY_NAMES := ["Normal", "Uncommon", "Rare"]
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const JEWEL_NAMES := ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos"]
## The side of a piece's tile, of a gem's or jewel's, and the tiles in a row.
const PIECE_TILE := 84
const GEM_TILE := 72
const PIECE_COLUMNS := 6
const SORT_NAMES := ["Default", "Tier", "Rarity", "Upgrade level", "Name"]
const FILTER_NAMES := ["All", "Weapons", "Armor", "Worn"]
## A list longer than this gets the sort and filter buttons.
const BAR_FROM := 12
const GEM_COLUMNS := 6

enum Tab { GEAR, GEMS }
enum Place { CHARACTER, ACCOUNT }
## How the long piece lists are ordered and which pieces they show.
enum Sort { DEFAULT, TIER, RARITY, GEAR_LEVEL, NAME }
enum Filter { ALL, WEAPONS, ARMOR, WORN }

var roster: CharacterRoster
var slot := 0
## The character being served (the roster's own, saved after each change).
var sheet: CharacterSheet
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
var account := AccountChest.new()
var shop: GemWorkshop
var tab := Tab.GEAR
## The piece picked on the Gear tab (a LootItem in the Armory, or the
## character's own copy), and the action waiting for a second press.
var selected = null
var pending := ""
## Steady Hands: double gold, half the chance to lose the gem.
var steady := false
## The pouch gem being set over a gem of a full piece (-1: none).
var replacing_with := -1
var message := ""
var sort_by := Sort.DEFAULT
var filter_by := Filter.ALL
## Where the account is saved (tests use their own file).
var account_path := ""
var _title: Label
var _header: MenuHeader
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _detail: VBoxContainer
var _info: Label
## The name and numbers of the focused tile.
var _focus: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE, UiTheme.COMPACT_PAD)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var hint_items: Array = [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK]
	if tab_names().size() > 1:
		hint_items.append(MenuHints.tabs())
	hint_items.append(MenuHints.MENU)
	MenuHints.attach(self, hint_items)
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
	header.add_child(_header)
	_title = _header.title
	_header.help_topic = help_topic_name()
	var names := tab_names()
	for t in names.size():
		var b := _button(header, names[t], func(): show_tab(t))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(96 if UiTheme.small_screen() else 130, 44)
		b.visible = names.size() > 1
		_tabs.append(b)
	_button(header, UiTheme.keyed("Close", "Esc / %s" % Gamepads.button_name(JOY_BUTTON_START)), close).custom_minimum_size = \
		Vector2(100 if UiTheme.small_screen() else 190, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_list = _scrolled(row, 600)
	_detail = _scrolled(row, 0)
	_focus = Label.new()
	_focus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_focus.custom_minimum_size = Vector2(0, 62)
	_focus.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_focus)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(0, 46)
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


## Opens the Gemsmith for the character in `roster`'s slot `at`.
func open(character_roster: CharacterRoster, at: int) -> void:
	roster = character_roster
	slot = at
	sheet = roster.slots[at]
	account = AccountStore.load_saved(account_path)
	if account.tuck_spares(sheet) > 0:
		_save()
	_make_shops()
	selected = null
	pending = ""
	message = ""
	visible = true
	show_tab(0)


## The menu's tabs, in order (Tab).
func tab_names() -> Array:
	return ["Gear", "Gems"]


## The rules the menu works with, on the account just loaded.
func _make_shops() -> void:
	shop = GemWorkshop.new(GEMS, account)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func show_tab(t: Tab) -> void:
	tab = t
	selected = null
	pending = ""
	message = ""
	for k in _tabs.size():
		_tabs[k].button_pressed = k == t
	_refresh()


func _save() -> void:
	AccountStore.save(account, account_path)
	roster.save()
	gear_changed.emit()


## Rebuilds both columns for the tab.
func _refresh(focus := true) -> void:
	var kept := _focused_key()
	var button_text := _focused_button_text()
	_focus.text = ""
	for body in [_list, _detail]:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
	_title.text = _title_text()
	_header.show_character(sheet, account.gold)
	var first := _fill_tab()
	_info.text = message if message != "" else _hint()
	var again := _tile_with_key(kept) if kept != "" else null
	if again:
		again.grab_focus()
	elif focus and first:
		first.grab_focus()
	elif button_text != "" and not _has_focus():
		_refocus_detail(button_text)
		if first and not _has_focus():
			first.grab_focus()


## The text of the right column's button that has focus ("" if none), so the
## cursor can come back to it when a press rebuilds the column.
func _focused_button_text() -> String:
	if not is_inside_tree():
		return ""
	var owner := get_viewport().gui_get_focus_owner()
	if owner is Button and not owner is ItemTile and _detail.is_ancestor_of(owner):
		return owner.text
	return ""


func _has_focus() -> bool:
	var owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return owner != null and is_ancestor_of(owner)


## Puts focus back on the button `text` in the rebuilt right column, else on the
## first button that can be pressed, so a pad is never left without a cursor.
func _refocus_detail(text: String) -> void:
	for button in _detail.find_children("*", "Button", true, false):
		if button.text == text and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus()
			return
	_focus_detail()


## The key of the tile that has focus ("" if none).
func _focused_key() -> String:
	if not is_inside_tree():
		return ""
	var owner := get_viewport().gui_get_focus_owner()
	return String(owner.get_meta("key", "")) if owner and is_ancestor_of(owner) else ""


func _tile_with_key(key: String) -> ItemTile:
	for body in [_list, _detail]:
		for t in _tiles_in(body):
			if t.get_meta("key", "") == key:
				return t
	return null


func _tiles_in(node: Node) -> Array[ItemTile]:
	var out: Array[ItemTile] = []
	for child in node.get_children():
		if child is ItemTile:
			out.append(child)
		out.append_array(_tiles_in(child))
	return out


## Every tile in the left list (the pieces, gems or jewels of the tab).
func list_tiles() -> Array[ItemTile]:
	return _tiles_in(_list)


## The Glossary part the header's "?" opens (the Blacksmith and the Bank say their own).
func help_topic_name() -> StringName:
	return &"gems"


func _title_text() -> String:
	return "Gemsmith"


## Fills both columns for the tab; returns the button to focus.
func _fill_tab() -> Button:
	match tab:
		Tab.GEAR:
			var first := _gear_list()
			_gear_detail()
			return first
		Tab.GEMS:
			return _gems_list()
	return null


func _hint() -> String:
	match tab:
		Tab.GEAR:
			return "Pick a piece with gem slots. Normal gear has none; Uncommon has 1 and Rare has 3."
		Tab.GEMS:
			return "3 gems of one kind and size make 1 of the next size. A gem takes one slot whatever its size."
	return ""


# --- Gear ---

## Every piece with gem slots: the character's worn ones, then the Armory's.
func pieces() -> Array:
	var out: Array = []
	for item in sheet.owned:
		if shop.slots_of(item) > 0:
			out.append(item)
	for piece in account.pieces:
		if shop.slots_of(piece) > 0:
			out.append(piece)
	return out


func place_of(piece) -> Place:
	return Place.ACCOUNT if piece is LootItem else Place.CHARACTER


func piece_name(piece) -> String:
	return piece.display_name() if piece is LootItem else piece.display_name


func piece_tier(piece) -> int:
	return GemWorkshop.tier_of(piece)


## "Stonehead Hammer, Rare, +0".
func piece_title(piece) -> String:
	var plus := "" if piece.gear_level == 0 else ", +%d" % piece.gear_level
	return "%s  (tier %d, %s%s)" % [piece_name(piece), piece_tier(piece), RARITY_NAMES[clampi(piece.rarity, 0, 2)], plus]


## The gems in a piece's slots, empty ones shown: "Small Lifesteal | empty | empty".
func slot_text(piece) -> String:
	var parts := PackedStringArray()
	for code in piece.gems:
		parts.append(GEMS.name_of(code))
	for k in shop.open_slots(piece):
		parts.append("empty")
	return " | ".join(parts)


func _gear_list() -> Button:
	var list := pieces()
	if list.is_empty():
		_small(_list, "No gear with gem slots yet. Keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), slot_text(piece), _where(piece)],
		func(piece): _select(piece))


func _where(piece) -> String:
	return "In the Armory." if place_of(piece) == Place.ACCOUNT else "Owned by %s." % sheet.name


## A grid of `list`'s pieces as tiles under `parent`: `text` makes each one's
## focus text, `press` is what a press does. Returns the picked piece's tile, else
## the first.
func _piece_grid(parent: Control, list: Array, text: Callable, press: Callable) -> Button:
	if list.size() > BAR_FROM or filter_by != Filter.ALL:
		_sort_bar(parent)
		list = ordered(list)
	var first: Button = null
	var grid := _grid(parent, PIECE_COLUMNS)
	list = _worn_first(list)
	for piece in list:
		var t := _tile(grid, ItemTile.of(piece, 0, "", PIECE_TILE), text.call(piece), func(): press.call(piece))
		t.set_meta("key", "piece:%d" % piece.get_instance_id())
		t.icon_view.selected = piece == selected
		t.icon_view.check_selected = true
		var unmet := not meets_piece(piece)
		var heavy := _too_heavy(piece)
		t.icon_view.set_flags(unmet or heavy, false, is_worn(piece) if place_of(piece) == Place.CHARACTER else false)
		t.icon_view.set_unmet(unmet)
		if piece == selected:
			first = t
		if first == null:
			first = t
	return first


## `list` with what the character wears first, then what it can use, then
## the rest (GearOrder), each group in its order.
func _worn_first(list: Array) -> Array:
	return GearOrder.three_groups(list,
		func(piece): return place_of(piece) == Place.CHARACTER and is_worn(piece),
		func(piece): return meets_piece(piece) and not _too_heavy(piece))


## Whether the character's stats meet `piece`'s requirements (always for a
## character made before archetypes).
func meets_piece(piece) -> bool:
	if not sheet.owns_gear():
		return true
	var base = piece.item if piece is LootItem else piece
	var p := sheet.fighter_stats()
	if base is WeaponData:
		return base.requirements_met(p, false) or (base.is_off_hand() and base.requirements_met(p, true))
	return p.meets_requirement(base)


## Armor the character couldn't carry in its slot.
func _too_heavy(piece) -> bool:
	if not sheet.owns_gear():
		return false
	var base = piece.item if piece is LootItem else piece
	if not (base is ArmorData) or is_worn(piece):
		return false
	var cap: int = StatRules.new().carry_capacity(sheet.fighter_stats())
	return CharacterSheet.armor_weight(sheet.armor) + base.weight > cap and base.weight > cap


## `list` with the filter applied and sorted (the biggest first, or by name);
## pieces that tie keep their order.
func ordered(list: Array) -> Array:
	var kept: Array = []
	for piece in list:
		if _passes_filter(piece):
			kept.append(piece)
	if sort_by == Sort.DEFAULT:
		return kept
	var keyed: Array = []
	for k in kept.size():
		keyed.append([_sort_key(kept[k]), k])
	var by_name := sort_by == Sort.NAME
	keyed.sort_custom(func(a, b):
		if a[0] != b[0]:
			return a[0] < b[0] if by_name else a[0] > b[0]
		return a[1] < b[1])
	var out: Array = []
	for pair in keyed:
		out.append(kept[pair[1]])
	return out


func _sort_key(piece):
	match sort_by:
		Sort.TIER:
			return piece_tier(piece)
		Sort.RARITY:
			return piece.rarity
		Sort.GEAR_LEVEL:
			return piece.gear_level
	return piece_name(piece)


func _passes_filter(piece) -> bool:
	var item = piece.item if piece is LootItem else piece
	match filter_by:
		Filter.WEAPONS:
			return item is WeaponData
		Filter.ARMOR:
			return item is ArmorData
		Filter.WORN:
			return place_of(piece) == Place.CHARACTER and is_worn(piece)
	return true


## The two buttons over a long list: each press goes to the next way of
## ordering or the next kind of piece shown.
func _sort_bar(parent: Control) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	parent.add_child(bar)
	var order := _button(bar, "Sort: %s" % SORT_NAMES[sort_by], func(): _cycle_bar(&"sort"))
	order.set_meta("bar", &"sort")
	var show := _button(bar, "Show: %s" % FILTER_NAMES[filter_by], func(): _cycle_bar(&"filter"))
	show.set_meta("bar", &"filter")


func _cycle_bar(which: StringName) -> void:
	if which == &"sort":
		sort_by = ((sort_by + 1) % SORT_NAMES.size()) as Sort
	else:
		filter_by = ((filter_by + 1) % FILTER_NAMES.size()) as Filter
	_refresh(false)
	for button in _list.find_children("*", "Button", true, false):
		if button.get_meta("bar", &"") == which:
			button.grab_focus()
			break


func _select(piece) -> void:
	selected = piece
	pending = ""
	_refresh(false)
	_focus_detail()


## Moves focus into the right column (the first button that can be pressed), so a
## pad can start the craft right after picking a piece.
func _focus_detail() -> void:
	for button in _detail.find_children("*", "Button", true, false):
		if not button.disabled and button.focus_mode != Control.FOCUS_NONE and button.is_visible_in_tree():
			button.grab_focus()
			return


func _gear_detail() -> void:
	if selected == null or selected not in pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, slot_text(piece))
	if GemWorkshop.locked(piece):
		_small(_detail, "Gems locked at +%d" % piece.gear_level)
	_confirm_button("prime", "Prime   %d gold" % shop.prime_price(piece), "Prime: its gems are lost. Press again.",
		shop.can_prime(piece), "Prime: destroys its %d gem(s) and opens the slots." % piece.gems.size())
	var salvage_warning := ""
	if GemWorkshop.locked(piece):
		salvage_warning = "Destroys a +%d piece!" % piece.gear_level
	_confirm_button("salvage", "Salvage   %d gold" % shop.salvage_price(piece), salvage_warning,
		shop.can_salvage(piece), "Salvage: breaks the piece, you keep its gems.")
	# Enchant: the gems in the pouch that fit; a full piece takes a gem over one it holds.
	var any := false
	var no_room := GemWorkshop.locked(piece)
	var full := shop.is_full(piece)
	if replacing_with >= 0 and not full:
		replacing_with = -1
	if replacing_with >= 0:
		_small(_detail, "Set %s over which gem? That one is destroyed." % GEMS.name_of(replacing_with))
		var over := _grid(_detail, GEM_COLUMNS)
		for i in piece.gems.size():
			var held: int = piece.gems[i]
			var t := _tile(over, ItemTile.of_gem(GEMS, held, 1, "", GEM_TILE), "%s\n%s" % [GEMS.name_of(held),
				GEMS.gem_of(held).describe(GEMS.size_of(held))], func(): _enchant(piece, replacing_with, i))
			t.set_meta("key", "over:%d" % i)
		_button(_detail, "Cancel", func():
			replacing_with = -1
			_refresh(false))
		return
	if not no_room:
		_button(_detail, "Steady Hands: %s" % ("on" if steady else "off"), func():
			steady = not steady
			_refresh(false)).tooltip_text = "Steady Hands: %d%% of the gold, half the chance to lose a gem." \
			% GEMS.steady_hands_cost_percent
	var grid: GridContainer = null
	for code in GEMS.code_count():
		if no_room or GEMS.is_retired(code) or account.gem_count(code) == 0 or GEMS.gem_of(code).face != GemWorkshop.face_of(piece):
			continue
		if grid == null:
			_small(_detail, "Set a gem from the pouch over one you hold:" if full else "Set a gem from the pouch:")
			grid = _grid(_detail, GEM_COLUMNS)
		any = true
		var r := shop.can_enchant(piece, code, 0 if full else -1, steady)
		var text := "Enchant: %s  x%d   %d gold\n%s" % [GEMS.name_of(code), account.gem_count(code),
			shop.enchant_price(piece, code, steady), GEMS.gem_of(code).describe(GEMS.size_of(code))]
		if shop.break_chance(code, steady) > 0:
			text += "\n%d%% chance to lose it" % shop.break_chance(code, steady)
		if r != GemWorkshop.Result.OK:
			text += "\n" + _why(r)
		var on_press := func(): _enchant(piece, code)
		if full:
			on_press = func():
				replacing_with = code
				_refresh(false)
		var t := _tile(grid, ItemTile.of_gem(GEMS, code, account.gem_count(code), "", GEM_TILE), text, on_press)
		t.set_meta("key", "gem:%d" % code)
		t.modulate = Color(1, 1, 1, 1.0 if r == GemWorkshop.Result.OK else 0.5)
	if not any and not no_room:
		_small(_detail, "No %s gems in the pouch." % ("weapon" if GemWorkshop.face_of(piece) == GemData.Face.WEAPON else "armor"))


## The picked piece at the top of the detail: its icon, title and what is in
## its slots (each gem a small tile) and `extra`.
func _piece_header(piece, extra: String, icon_size := 96, with_damage := true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_detail.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.set_item(piece)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_small(text, piece_title(piece))
	if not piece.gems.is_empty():
		var gems := HBoxContainer.new()
		gems.add_theme_constant_override("separation", 4)
		text.add_child(gems)
		for code in piece.gems:
			var t := ItemTile.of_gem(GEMS, code, -1, "", 48 if icon_size > 64 else 36)
			t.focus_entered.connect(func(): _focus.text = "%s\n%s" % [GEMS.name_of(code), GEMS.gem_of(code).describe(GEMS.size_of(code))])
			gems.add_child(t)
	_small(text, extra)
	if with_damage and piece is WeaponData:
		_small(text, damage_text(piece))


## A weapon's base damage, scaling and the damage the character deals with it
## (WeaponReadout), next to the weapon in the other hand when it is worn.
func _partner_of(w: WeaponData) -> WeaponData:
	var k := sheet.weapons.find(w) if sheet else -1
	return sheet.weapons[k ^ 1] if k >= 0 else null


func damage_text(w: WeaponData, stand_in: WeaponData = null) -> String:
	var shown := stand_in if stand_in else w
	if sheet == null:
		return WeaponReadout.text(shown, null, rules)
	var k := sheet.weapons.find(w)
	var partner: WeaponData = sheet.weapons[k ^ 1] if k >= 0 else null
	return WeaponReadout.text(shown, sheet.fighter_stats(), rules, partner)


## A button that needs a second press: the first shows `warning`. Salvage
## (it can destroy a +10 piece) is held down instead, with the warning in its text.
func _confirm_button(key: String, text: String, warning: String, r: GemWorkshop.Result, hint := "") -> void:
	var asking := pending == key
	var b: Button
	if key == "salvage":
		var hold := HoldButton.new()
		hold.held.connect(func(): _press_confirm(key))
		_detail.add_child(hold)
		hold.text = "Hold: " + text + ("\n" + warning if warning != "" else "")
		b = hold
		asking = false
	else:
		b = _button(_detail, warning if asking else text, func(): _press_confirm(key))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = r != GemWorkshop.Result.OK
	if hint != "":
		b.focus_entered.connect(func(): _focus.text = hint)
		b.tooltip_text = hint
	if asking or (key == "salvage" and warning != ""):
		b.add_theme_color_override("font_color", STYLE.health)
	if r != GemWorkshop.Result.OK:
		b.text += "\n" + _why(r)


func _press_confirm(key: String) -> void:
	if key != "salvage" and pending != key:
		pending = key
		message = ""
		_refresh(false)
		return
	pending = ""
	if key == "salvage":
		salvage(selected)
		return
	if key == "prime":
		prime(selected)
	else:
		salvage(selected)


func _why(r: GemWorkshop.Result) -> String:
	match r:
		GemWorkshop.Result.LOCKED:
			return "Locked: the gems can't change from +%d." % GEMS.lock_level
		GemWorkshop.Result.NO_SLOT:
			return "No open slot."
		GemWorkshop.Result.NO_GOLD:
			return "Not enough gold."
		GemWorkshop.Result.NO_GEM:
			return "No such gem."
		GemWorkshop.Result.NOTHING_TO_DO:
			return "Nothing to do."
	return ""


## Sets a gem of `code` in `piece` (over the gem at `replace` when it is full).
## The character's own shared piece becomes its own copy first. A medium or
## large gem can break.
func enchant(piece, code: int, replace := -1) -> GemWorkshop.Result:
	piece = _own_copy(piece)
	var r := shop.enchant(piece, code, replace, steady)
	if r == GemWorkshop.Result.OK:
		message = "%s set in %s." % [GEMS.name_of(code), piece_name(piece)]
		sheet.bump_quest("gems_set")
		SoundPlayer.sfx(&"gem_enchant")
	elif r == GemWorkshop.Result.BROKE:
		message = "The %s broke. %s is as it was." % [GEMS.name_of(code), piece_name(piece)]
		SoundPlayer.sfx(&"gem_destroyed")
	else:
		message = _why(r)
	if r == GemWorkshop.Result.OK or r == GemWorkshop.Result.BROKE:
		selected = piece
		_save()
	replacing_with = -1
	if visible:
		_refresh(false)
	return r


func _enchant(piece, code: int, replace := -1) -> void:
	enchant(piece, code, replace)


func prime(piece) -> GemWorkshop.Result:
	var held: int = piece.gems.size()
	var r := shop.prime(piece)
	if r == GemWorkshop.Result.OK:
		message = "%s primed: %d gem(s) destroyed, its slots are open." % [piece_name(piece), held]
		sheet.note_quest("gem_prime")
		SoundPlayer.sfx(&"gem_prime")
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


## Breaks `piece` for its gems; a worn piece is taken off first.
func salvage(piece) -> GemWorkshop.Result:
	var name := piece_name(piece)
	var r := shop.salvage(piece)
	if r == GemWorkshop.Result.OK:
		if place_of(piece) == Place.ACCOUNT:
			account.pieces.erase(piece)
		else:
			_unequip(piece)
			sheet.owned.erase(piece)
		selected = null
		message = "%s was broken. Its gems are in the pouch." % name
		sheet.note_quest("gem_salvage")
		SoundPlayer.sfx(&"gem_salvage")
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


## A character's piece that is still the shared data (the starting gear, a
## catalog piece, whatever its rarity) turns into its own copy, so its gems
## don't go on everyone's and the worn slot and `owned` both hold the copy.
func _own_copy(piece):
	if piece is LootItem or GearInstance.is_instance(piece):
		return piece
	var copy: Resource = GearInstance.own(piece)
	sheet.replace_item(piece, copy)
	return copy


func _unequip(piece) -> void:
	for k in sheet.weapons.size():
		if sheet.weapons[k] == piece:
			sheet.weapons[k] = null
	for k in sheet.armor.size():
		if sheet.armor[k] == piece:
			sheet.armor[k] = null


func is_worn(item) -> bool:
	if item is WeaponData:
		return item in sheet.weapons
	return item is ArmorData and item in sheet.armor


## The three jewels with how many the pouch holds, as tiles.
func _jewel_tiles(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	for k in JEWEL_NAMES.size():
		var t := _tile(row, ItemTile.of_jewel(k, account.jewels[k], "", GEM_TILE), "%s  x%d\n%s" % [JEWEL_NAMES[k], account.jewels[k],
			_jewel_use(k)], Callable())
		t.set_meta("key", "jewel:%d" % k)


## What a jewel of `kind` is used for, from the table.
func _jewel_use(kind: int) -> String:
	var from := JEWELS.jewel_by_level.find(kind)
	var to := JEWELS.jewel_by_level.rfind(kind)
	return "Raises a piece from +%d up to +%d." % [from, to + 1]


# --- Gems ---

func _gems_list() -> Button:
	var first: Button = null
	var grid: GridContainer = null
	for code in GEMS.code_count():
		var n := account.gem_count(code)
		if n == 0 or GEMS.is_retired(code):
			continue
		if grid == null:
			grid = _grid(_list, GEM_COLUMNS)
		var size := GEMS.size_of(code)
		var r := shop.can_combine(code)
		var text := "%s  x%d\n%s" % [GEMS.name_of(code), n, GEMS.gem_of(code).describe(size)]
		if size < GemTable.SIZES - 1:
			text += "\n" + ("Press to combine 3 into a %s%s" % [GemTable.SIZE_NAMES[size + 1].to_lower(),
				"" if GEMS.combine_price(size + 1) == 0 else "   %d gold" % GEMS.combine_price(size + 1)]
				if r == GemWorkshop.Result.OK else "Needs 3 to combine")
		var t := _tile(grid, ItemTile.of_gem(GEMS, code, n, "", GEM_TILE), text, func(): combine(code))
		t.set_meta("key", "gem:%d" % code)
		t.modulate = Color(1, 1, 1, 1.0 if r == GemWorkshop.Result.OK else 0.7)
		if first == null or (first.modulate.a < 1.0 and t.modulate.a >= 1.0):
			first = t
	if grid == null:
		_small(_list, "The pouch has no gems. They come from the chests at the end of dungeons.")
	return first


func combine(code: int) -> GemWorkshop.Result:
	var r := shop.combine(code)
	if r == GemWorkshop.Result.OK:
		message = "3 %s combined into a %s." % [GEMS.name_of(code), GEMS.name_of(code + 1)]
		sheet.note_quest("gem_combine")
		sheet.bump_quest("gems_combined")
		SoundPlayer.sfx(&"gem_combine")
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


# --- Widgets ---

func _grid(parent: Control, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	return grid


## Adds `tile` to `grid`: the focus text shows `text`, the tooltip is its first
## line, and a press does `on_press` (nothing when it isn't valid).
func _tile(grid: Control, tile: ItemTile, text: String, on_press: Callable) -> ItemTile:
	grid.add_child(tile)
	tile.tooltip_text = text.get_slice("\n", 0)
	tile.focus_entered.connect(func(): _focus.text = text)
	if on_press.is_valid():
		tile.pressed.connect(on_press)
	return tile


func _small(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## B steps back a level; this menu has one level, so it stays put (only Start,
## Esc and the Close button leave).
func _step_back() -> void:
	pass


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
		show_tab(wrapi(tab + (1 if right else -1), 0, tab_names().size()))
