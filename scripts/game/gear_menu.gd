extends Control
## The menu the Celestial Blacksmith and the Kingdom Bank are built on (it was
## the Gemsmith's until 2026-11-07, when that NPC went: attributes are gone, gear rolls
## attributes when it drops). Lists the pieces (the character's worn ones and
## the Armory's) as icon tiles.
## Pieces and jewels are icon tiles (ItemTile, docs/design/item-icons.md): the
## focused one's name and numbers show under the lists. Upgrade levels are the
## Celestial Blacksmith's (celestial_blacksmith.gd, which builds on this menu).
## Gamepad: D-pad or left stick, A to pick, Start closes (B steps back).
## Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## The character's gear changed and were saved (Online mode tells the room at once).
signal gear_changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const ATTRIBUTES: AttributeTable = preload("res://data/attributes/attribute_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const PANEL_SIZE := Vector2(1200, 690)
const RARITY_NAMES := ["Normal", "Uncommon", "Rare", "Unique"]
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const JEWEL_NAMES := ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos", "Jewel of Upgrade", "Jewel of Shuffle"]
## The side of a piece's tile, of a jewel's, and the tiles in a row.
const PIECE_TILE := 84
const JEWEL_TILE := 72
const PIECE_COLUMNS := 6
const CARD_WIDTH := 340
const SORT_NAMES := ["Default", "Tier", "Rarity", "Upgrade level", "Name"]
const FILTER_NAMES := ["All", "Weapons", "Armor", "Worn"]
## A list longer than this gets the sort and filter buttons.
const BAR_FROM := 12

enum Tab { GEAR }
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
var tab := Tab.GEAR
## The piece picked on the Gear tab (a LootItem in the Armory, or the
## character's own copy), and the action waiting for a second press.
var selected = null
var pending := ""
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
## Under the focus text: the focused piece's requirements as stat chips (StatMarks).
var _focus_reqs: HBoxContainer
## The focused piece's attributes as stat icons with values (AttributeChips).
var _focus_attrs: HFlowContainer
## The compare card of the focused piece, for the menus that opt in (`uses_card`); it is the third column.
var _card: CompareCard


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
	_button(header, UiTheme.close_text(), close).custom_minimum_size = \
		Vector2(100 if UiTheme.small_screen() else 190, 44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_list = _scrolled(row, 380 if uses_card() else 600)
	_detail = _scrolled(row, 0)
	if uses_card():
		_card = CompareCard.new()
		_card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
		row.add_child(_card)
	_focus = Label.new()
	_focus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_focus.custom_minimum_size = Vector2(0, 62)
	_focus.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_focus)
	_focus_reqs = HBoxContainer.new()
	_focus_reqs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_focus_reqs)
	_focus_attrs = AttributeChips.row()
	column.add_child(_focus_attrs)
	if uses_card():
		# The card says all of it (name, numbers, requirements, attributes, what a press does).
		_focus.visible = false
		_focus_reqs.visible = false
		_focus_attrs.visible = false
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


## Opens the menu for the character in `roster`'s slot `at`.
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
	SoundPlayer.window_opened()
	show_tab(0)


## Whether the menu shows a CompareCard for the focused piece (the Kingdom Bank does).
func uses_card() -> bool:
	return false


## What the card's state line says of `piece` ("A: take it to the Armory"); menus that use the card set it.
func _card_state(_piece) -> String:
	return ""


## The piece the character wears where `piece` would go (null: the slot is bare).
func worn_for(piece):
	var k := GearBest.slot_of(piece)
	return sheet.weapons[0] if k < 1 else sheet.armor[k - 1]


## Shows `piece` on the card against what is worn in its slot.
func _show_card(piece) -> void:
	if _card == null:
		return
	var now := sheet.fighter_stats()
	_card.show_gear(piece, worn_for(piece), now, now, _card_state(piece), false, rules)


## The menu's tabs, in order (Tab).
func tab_names() -> Array:
	return ["Gear"]


## The rules the menu works with, on the account just loaded.
func _make_shops() -> void:
	pass


func close() -> void:
	if not visible:
		return
	visible = false
	SoundPlayer.window_closed()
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
	StatMarks.fill(_focus_reqs, [])
	AttributeChips.fill(_focus_attrs, [])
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


func _tile_with_key(key: String) -> Control:
	for body in [_list, _detail]:
		for t in body.find_children("*", "Control", true, false):
			if t.get_meta("key", "") == key and t.focus_mode != Control.FOCUS_NONE:
				return t
	return null


func _tiles_in(node: Node) -> Array[ItemTile]:
	var out: Array[ItemTile] = []
	for child in node.get_children():
		if child is ItemTile:
			out.append(child)
		out.append_array(_tiles_in(child))
	return out


## Every tile in the left list (the pieces, attributes or jewels of the tab).
func list_tiles() -> Array[ItemTile]:
	return _tiles_in(_list).filter(func(t): return not str(t.get_meta("key", "")).begins_with("jewel:"))


## The Glossary part the header's "?" opens (the Blacksmith and the Bank say their own).
func help_topic_name() -> StringName:
	return &"attributes"


func _title_text() -> String:
	return "Workshop"


## Fills both columns for the tab; returns the button to focus.
func _fill_tab() -> Button:
	match tab:
		Tab.GEAR:
			var first := _gear_list()
			_gear_detail()
			return first
	return null


## The tiles in a row of a piece grid.
func piece_columns() -> int:
	return 4 if uses_card() else PIECE_COLUMNS


func _hint() -> String:
	match tab:
		Tab.GEAR:
			return "Pieces with attributes. Normal gear has none; Uncommon has 1 and Rare has 2."
	return ""


# --- Gear ---

## Every piece with attributes: the character's worn ones, then the Armory's.
func pieces() -> Array:
	var out: Array = []
	for item in sheet.owned:
		if item.attributes.size() > 0:
			out.append(item)
	for piece in account.pieces:
		if piece.attributes.size() > 0:
			out.append(piece)
	return out


func place_of(piece) -> Place:
	return Place.ACCOUNT if piece is LootItem else Place.CHARACTER


func piece_name(piece) -> String:
	return piece.display_name() if piece is LootItem else piece.display_name


func piece_tier(piece) -> int:
	return piece.tier() if piece is LootItem else piece.tier


## "Stonehead Hammer, Rare, +0".
func piece_title(piece) -> String:
	var plus := "" if piece.gear_level == 0 else ", +%d" % piece.gear_level
	return "%s  (tier %d, %s%s)" % [piece_name(piece), piece_tier(piece), RARITY_NAMES[clampi(piece.rarity, 0, 3)], plus]


## Attributes are never written by name (stat icons: AttributeChips); the tile's text
## only says when there are none.
func slot_text(piece) -> String:
	return "" if not piece.attributes.is_empty() else "No attributes"


func _gear_list() -> Button:
	var list := pieces()
	if list.is_empty():
		_small(_list, "No gear with attributes yet. Uncommon and Rare gear from the dungeon's chests has them.")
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
	var grid := _grid(parent, piece_columns())
	list = _worn_first(list)
	for piece in list:
		var t := _tile(grid, ItemTile.of(piece, 0, "", PIECE_TILE), text.call(piece), func(): press.call(piece))
		t.set_meta("key", "piece:%d" % piece.get_instance_id())
		if _card != null:
			t.focus_entered.connect(func(): _show_card(piece))
		else:
			t.focus_entered.connect(func():
				AttributeChips.fill_piece(_focus_attrs, piece, 18)
				CutView.fill(_focus_attrs, piece, 16))
		var reqs: Array = StatMarks.requirements_of(piece.item if piece is LootItem else piece)
		if not reqs.is_empty():
			var stats: FighterStats = sheet.fighter_stats() if sheet.owns_gear() else null
			t.focus_entered.connect(func(): StatMarks.fill(_focus_reqs, reqs, stats, 16))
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
		return base.requirements_met(p)
	return p.meets_requirement(base)


## Armor or a weapon the character couldn't carry in its slot (a weapon weighs like armor).
func _too_heavy(piece) -> bool:
	if not sheet.owns_gear():
		return false
	var base = piece.item if piece is LootItem else piece
	if not (base is ArmorData or base is WeaponData) or is_worn(piece):
		return false
	var cap: int = StatRules.new().carry_capacity(sheet.fighter_stats())
	return GearBest.carried(sheet) + base.weight > cap and base.weight > cap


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


## The right column: the picked piece and its attributes.
func _gear_detail() -> void:
	if selected == null or selected not in pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, slot_text(piece))


## The picked piece at the top of the detail: its icon, title and its
## attributes (one line each) and `extra`.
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
	var chips := AttributeChips.row()
	text.add_child(chips)
	AttributeChips.fill_piece(chips, piece, 18)
	CutView.fill(chips, piece, 16)
	if extra != "":
		_small(text, extra)
	if with_damage and piece is WeaponData:
		_small(text, damage_text(piece))


## A weapon's base damage, scaling and the damage the character deals with it (WeaponReadout).
func damage_text(w: WeaponData, stand_in: WeaponData = null) -> String:
	var shown := stand_in if stand_in else w
	if sheet == null:
		return WeaponReadout.text(shown, null, rules)
	return WeaponReadout.text(shown, sheet.fighter_stats(), rules)


## A character's piece that is still the shared data (the starting gear, a
## catalog piece, whatever its rarity) turns into its own copy, so its attributes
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
		var t := _tile(row, ItemTile.of_jewel(k, account.jewels[k], "", JEWEL_TILE), "%s  x%d\n%s" % [JEWEL_NAMES[k], account.jewels[k],
			_jewel_use(k)], Callable())
		t.set_meta("key", "jewel:%d" % k)


## What a jewel of `kind` is used for, from the table.
func _jewel_use(kind: int) -> String:
	if kind == ChestLoot.Jewel.UPGRADE:
		return "Adds a random attribute to a piece and raises its rarity. Not for Rare pieces."
	if kind == ChestLoot.Jewel.SHUFFLE:
		return "Rerolls one attribute of a piece into a new random one."
	var from := JEWELS.jewel_by_level.find(kind)
	var to := JEWELS.jewel_by_level.rfind(kind)
	return "Raises a piece from +%d up to +%d." % [from, to + 1]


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
	tile.focus_entered.connect(func():
		_focus.text = text
		AttributeChips.fill(_focus_attrs, [])
		StatMarks.fill(_focus_reqs, []))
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
