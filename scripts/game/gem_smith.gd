extends Control
## The Gemsmith, the NPC at the castle courtyard's counter: a menu over the
## courtyard with four tabs, paid in the account's gold (docs/design/
## equipment-and-loot.md, Gems and Crafting).
## Gear: the pieces with gem slots (the character's and the account chest's);
## picking one lists the gems in the pouch to Enchant it with, and Prime
## (destroy all its gems, open its slots) and Salvage (break the piece, keep
## its gems). From +10 the gems are locked: Salvage still works, with a
## warning. Gems: the pouch; 3 gems of one kind and size combine into 1 of the
## next size. Chest: take a piece from the account chest to the character, store
## one back, and open a test chest (free, until dungeons can be played).
## Every change is saved at once. Pieces, gems and jewels are icon tiles (ItemTile,
## docs/design/item-icons.md): the focused one's name and numbers show under
## the lists, a gem's count is on its tile.
## Upgrade: every piece (the character's and the account chest's); picking one
## shows the jewel its next gear level takes, the chance and what a failure
## does; from +10 more jewels of any kind can be added to raise the chance.
## Gamepad: D-pad or left stick, A to pick, LB / RB switch tabs, B or Start
## closes. Keyboard: arrows or WASD, Enter, Q / E, Esc. Touch: tap.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GEMS: GemTable = preload("res://data/gems/gem_table.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const PANEL_SIZE := Vector2(1200, 670)
const JEWELS: JewelTable = preload("res://data/loot/jewel_table.tres")
const TAB_NAMES := ["Gear", "Upgrade", "Gems", "Chest"]
const RARITY_NAMES := ["Normal", "Uncommon", "Rare"]
const JEWEL_NAMES := ["Jewel of Power", "Jewel of Chance", "Jewel of Chaos"]
## The side of a piece's tile, of a gem's or jewel's, and the tiles in a row.
const PIECE_TILE := 84
const GEM_TILE := 72
const PIECE_COLUMNS := 6
const GEM_COLUMNS := 6

enum Tab { GEAR, UPGRADE, GEMS, CHEST }
enum Place { CHARACTER, ACCOUNT }

var roster: CharacterRoster
var slot := 0
## The character being served (the roster's own, saved after each change).
var sheet: CharacterSheet
var account := AccountChest.new()
var shop: GemWorkshop
var forge: GearUpgrade
## The extra jewels (by kind) added to the picked piece's next try, and the
## dice of the tries (tests seed it).
var extras: Array[int] = [0, 0, 0]
var rng := RandomNumberGenerator.new()
var tab := Tab.GEAR
## The piece picked on the Gear tab (a LootItem in the account chest, or the
## character's own copy), and the action waiting for a second press.
var selected = null
var pending := ""
var message := ""
## Where the account is saved (tests use their own file).
var account_path := AccountStore.SAVE_PATH
var _title: Label
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _detail: VBoxContainer
var _info: Label
## The name and numbers of the focused tile.
var _focus: Label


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
	var box := PanelContainer.new()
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
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	for t in TAB_NAMES.size():
		var b := _button(header, TAB_NAMES[t], func(): show_tab(t))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(130, 40)
		_tabs.append(b)
	_button(header, "Close  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), close).custom_minimum_size = \
		Vector2(190, 40)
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
	shop = GemWorkshop.new(GEMS, account)
	forge = GearUpgrade.new(JEWELS, account)
	rng.randomize()
	selected = null
	pending = ""
	message = ""
	visible = true
	show_tab(Tab.GEAR)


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
	extras = [0, 0, 0]
	for k in _tabs.size():
		_tabs[k].button_pressed = k == t
	_refresh()


func _save() -> void:
	AccountStore.save(account, account_path)
	roster.save()


## Rebuilds both columns for the tab.
func _refresh(focus := true) -> void:
	var kept := _focused_key()
	_focus.text = ""
	for body in [_list, _detail]:
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
	_title.text = "Gemsmith: %s     Gold: %d" % [sheet.name, account.gold]
	var first: Button = null
	match tab:
		Tab.GEAR:
			first = _gear_list()
			_gear_detail()
		Tab.UPGRADE:
			first = _upgrade_list()
			_upgrade_detail()
		Tab.GEMS:
			first = _gems_list()
		Tab.CHEST:
			first = _chest_list()
	_info.text = message if message != "" else _hint()
	var again := _tile_with_key(kept) if kept != "" else null
	if again:
		again.grab_focus()
	elif focus and first:
		first.grab_focus()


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


func _hint() -> String:
	match tab:
		Tab.GEAR:
			return "Pick a piece with gem slots. Normal gear has none; Uncommon has 1 and Rare has 3."
		Tab.UPGRADE:
			return ("Each gear level is worth %d%% more of everything the piece gives. Jewels of Power raise it to +%d, "
				+ "Jewels of Chance to +%d (a failure goes back to +%d), Jewels of Chaos to +%d (a failure destroys it).") % [
				JEWELS.percent_per_level, JEWELS.intensity_until_level, JEWELS.extra_jewels_from_level - 1,
				JEWELS.fail_to[JEWELS.intensity_until_level], JEWELS.max_level]
		Tab.GEMS:
			return "3 gems of one kind and size make 1 of the next size. A gem takes one slot whatever its size."
	return "Gear comes from the chests at the end of dungeons. Until they can be played, a test chest is free here."


# --- Gear ---

## Every piece with gem slots: the character's, then the account chest's.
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
		_small(_list, "No gear with gem slots yet. Open a test chest in the Chest tab, or keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), slot_text(piece), _where(piece)],
		func(piece): _select(piece))


func _where(piece) -> String:
	return "In the account chest." if place_of(piece) == Place.ACCOUNT else "Owned by %s." % sheet.name


## A grid of `list`'s pieces as tiles under `parent`: `text` makes each one's
## focus text, `press` is what a press does. Returns the picked piece's tile, else
## the first.
func _piece_grid(parent: Control, list: Array, text: Callable, press: Callable) -> Button:
	var first: Button = null
	var grid := _grid(parent, PIECE_COLUMNS)
	for piece in list:
		var t := _tile(grid, ItemTile.of(piece, 0, "", PIECE_TILE), text.call(piece), func(): press.call(piece))
		t.set_meta("key", "piece:%d" % piece.get_instance_id())
		t.icon_view.selected = piece == selected
		t.icon_view.set_flags(false, false, is_worn(piece) if place_of(piece) == Place.CHARACTER else false)
		if piece == selected:
			first = t
		if first == null:
			first = t
	return first


func _select(piece) -> void:
	selected = piece
	pending = ""
	extras = [0, 0, 0]
	_refresh(false)


func _gear_detail() -> void:
	if selected == null or selected not in pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, slot_text(piece))
	if GemWorkshop.locked(piece):
		_small(_detail, "Its gems are locked: it is +%d. It can still be Salvaged." % piece.gear_level)
	_confirm_button("prime", "Prime: destroy its %d gem(s), open the slots   %d gold" % [piece.gems.size(), shop.prime_price(piece)],
		"Really Prime? The gems in it are destroyed.", shop.can_prime(piece))
	var salvage_warning := "Really Salvage? The piece is destroyed and its gems come back."
	if GemWorkshop.locked(piece):
		salvage_warning = "WARNING: this is a +%d piece, an item of great value. Salvaging destroys it. Press again to destroy it." % \
			piece.gear_level
	_confirm_button("salvage", "Salvage: break it, keep its gems   %d gold" % shop.salvage_price(piece), salvage_warning,
		shop.can_salvage(piece))
	# Enchant: the gems in the pouch that fit (none to list when it has no open slot).
	var any := false
	var no_room := GemWorkshop.locked(piece) or shop.open_slots(piece) == 0
	if no_room and not GemWorkshop.locked(piece):
		_small(_detail, "No open slot: Prime it to set other gems.")
	var grid: GridContainer = null
	for code in GEMS.code_count():
		if no_room or account.gem_count(code) == 0 or GEMS.gem_of(code).face != GemWorkshop.face_of(piece):
			continue
		if grid == null:
			_small(_detail, "Enchant with a gem from the pouch:")
			grid = _grid(_detail, GEM_COLUMNS)
		any = true
		var r := shop.can_enchant(piece, code)
		var text := "Enchant: %s  x%d   %d gold\n%s" % [GEMS.name_of(code), account.gem_count(code),
			shop.enchant_price(piece, code), GEMS.gem_of(code).describe(GEMS.size_of(code))]
		if r != GemWorkshop.Result.OK:
			text += "\n" + _why(r)
		var t := _tile(grid, ItemTile.of_gem(GEMS, code, account.gem_count(code), "", GEM_TILE), text,
			func(): _enchant(piece, code))
		t.set_meta("key", "gem:%d" % code)
		t.modulate = Color(1, 1, 1, 1.0 if r == GemWorkshop.Result.OK else 0.5)
	if not any and not no_room:
		_small(_detail, "No %s gems in the pouch." % ("weapon" if GemWorkshop.face_of(piece) == GemData.Face.WEAPON else "armor"))


## The picked piece at the top of the detail: its icon, title and what is in
## its slots (each gem a small tile) and `extra`.
func _piece_header(piece, extra: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_detail.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(96, 96)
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
			var t := ItemTile.of_gem(GEMS, code, -1, "", 48)
			t.focus_entered.connect(func(): _focus.text = "%s\n%s" % [GEMS.name_of(code), GEMS.gem_of(code).describe(GEMS.size_of(code))])
			gems.add_child(t)
	_small(text, extra)


## A button that needs a second press: the first shows `warning`.
func _confirm_button(key: String, text: String, warning: String, r: GemWorkshop.Result) -> void:
	var asking := pending == key
	var b := _button(_detail, warning if asking else text, func(): _press_confirm(key))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = r != GemWorkshop.Result.OK
	if asking:
		b.add_theme_color_override("font_color", STYLE.health)
	if r != GemWorkshop.Result.OK:
		b.text += "\n" + _why(r)


func _press_confirm(key: String) -> void:
	if pending != key:
		pending = key
		message = ""
		_refresh(false)
		return
	pending = ""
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


## Puts a gem of `code` in `piece`. The character's own shared piece becomes
## its own copy first.
func enchant(piece, code: int) -> GemWorkshop.Result:
	piece = _own_copy(piece)
	var r := shop.enchant(piece, code)
	if r == GemWorkshop.Result.OK:
		message = "%s set in %s." % [GEMS.name_of(code), piece_name(piece)]
		selected = piece
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


func _enchant(piece, code: int) -> void:
	enchant(piece, code)


func prime(piece) -> GemWorkshop.Result:
	var held: int = piece.gems.size()
	var r := shop.prime(piece)
	if r == GemWorkshop.Result.OK:
		message = "%s primed: %d gem(s) destroyed, its slots are open." % [piece_name(piece), held]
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
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


## A character's piece that is still the shared data (a Rare from the
## catalog) turns into its own copy, so its gems don't go on everyone's.
func _own_copy(piece):
	if piece is LootItem or GearInstance.is_instance(piece):
		return piece
	var copy: Resource = GearInstance.ensure(piece)
	if copy != piece:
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
	return (item in sheet.weapons) if item is WeaponData else (item in sheet.armor)


# --- Upgrade ---

## Every piece: the character's, then the account chest's.
func all_pieces() -> Array:
	var out: Array = []
	out.append_array(sheet.owned)
	out.append_array(account.pieces)
	return out


## What a try at `piece`'s next level does on a failure.
func failure_text(piece) -> String:
	var to := JEWELS.failed_level(piece.gear_level)
	if to < 0:
		return "the piece is destroyed and its gems are lost"
	if to == piece.gear_level:
		return "it stays +%d" % to
	return "it goes back to +%d" % to


## "Next: +4 with a Jewel of Power, 100%", or that it is at the top.
func next_step_text(piece) -> String:
	var kind := forge.next_jewel(piece)
	if kind < 0:
		return "At the top: +%d" % piece.gear_level
	var none: Array[int] = []
	return "Next: +%d with a %s, %d%%" % [piece.gear_level + 1, JEWEL_NAMES[kind], forge.chance(piece, extras if piece == selected else none)]


func _upgrade_list() -> Button:
	var list := all_pieces()
	if list.is_empty():
		_small(_list, "No gear yet. Open a test chest in the Chest tab, or keep the dungeon's chests.")
	return _piece_grid(_list, list, func(piece): return "%s\n%s\n%s" % [piece_title(piece), next_step_text(piece), _where(piece)],
		func(piece): _select(piece))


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


func _upgrade_detail() -> void:
	_small(_detail, "Jewels in the pouch:")
	_jewel_tiles(_detail)
	if selected == null or selected not in all_pieces():
		selected = null
		_small(_detail, "Pick a piece on the left.")
		return
	var piece = selected
	_piece_header(piece, "At +%d it is worth %d%% of what it gives at +0." % [piece.gear_level,
		JEWELS.level_percent(piece.gear_level)])
	var kind := forge.next_jewel(piece)
	if kind < 0:
		_small(_detail, "It is at the top gear level.")
		return
	_small(_detail, "+%d takes 1 %s (%d in the pouch). Chance: %d%%. On a failure %s." % [piece.gear_level + 1,
		JEWEL_NAMES[kind], account.jewels[kind], forge.chance(piece, extras), failure_text(piece)])
	if JEWELS.takes_extras(piece.gear_level):
		_small(_detail, "Add more jewels of any kind to raise the chance, up to %d%%:" % JEWELS.max_success_percent)
		for k in JEWEL_NAMES.size():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_detail.add_child(row)
			var jewel := ItemIcon.new()
			jewel.custom_minimum_size = Vector2(44, 44)
			jewel.set_jewel(k)
			row.add_child(jewel)
			_small(row, "%s (+%d%% each): %d added" % [JEWEL_NAMES[k], JEWELS.extra_jewel_percent[k], extras[k]])
			var less := _button(row, "  -  ", func(): add_extra(k, -1))
			less.disabled = extras[k] == 0
			var more := _button(row, "  +  ", func(): add_extra(k, 1))
			var with_more := extras.duplicate()
			with_more[k] += 1
			more.disabled = forge.can_upgrade(piece, with_more) != GearUpgrade.Result.OK \
				or forge.chance(piece, extras) >= JEWELS.max_success_percent
	var r := forge.can_upgrade(piece, extras)
	var odds := forge.chance(piece, extras)
	var text := "Upgrade to +%d   %d%%" % [piece.gear_level + 1, odds]
	var warning := "Really? On a failure %s. Press again to try." % failure_text(piece)
	if JEWELS.failed_level(piece.gear_level) < 0:
		warning = "WARNING: on a failure (%d%%) %s. Press again to try." % [100 - odds, failure_text(piece)]
	if odds >= 100:
		var b := _button(_detail, text, func(): upgrade(selected))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = r != GearUpgrade.Result.OK
		if r != GearUpgrade.Result.OK:
			b.text += "\n" + _upgrade_why(r)
	else:
		_confirm_upgrade(text, warning, r)


## The Upgrade button when a try can fail: the first press shows `warning`.
func _confirm_upgrade(text: String, warning: String, r: GearUpgrade.Result) -> void:
	var asking := pending == "upgrade"
	var b := _button(_detail, warning if asking else text, func(): _press_upgrade())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = r != GearUpgrade.Result.OK
	if asking:
		b.add_theme_color_override("font_color", STYLE.health)
	if r != GearUpgrade.Result.OK:
		b.text += "\n" + _upgrade_why(r)


func _press_upgrade() -> void:
	if pending != "upgrade":
		pending = "upgrade"
		message = ""
		_refresh(false)
		return
	pending = ""
	upgrade(selected)


## Changes the extra jewels of kind `k` on the next try by `by`.
func add_extra(k: int, by: int) -> void:
	var next := extras.duplicate()
	next[k] = maxi(next[k] + by, 0)
	if by > 0 and (selected == null or forge.can_upgrade(selected, next) != GearUpgrade.Result.OK):
		return
	extras = next
	pending = ""
	if visible:
		_refresh(false)


func _upgrade_why(r: GearUpgrade.Result) -> String:
	match r:
		GearUpgrade.Result.MAXED:
			return "It is at the top gear level."
		GearUpgrade.Result.NO_JEWEL:
			return "No such jewel in the pouch."
		GearUpgrade.Result.NO_EXTRA:
			return "Not enough jewels for the extras."
	return ""


## Tries the next gear level of `piece` with the extras added, rolling `roll`
## (0 to 99; a random one when negative). The character's own shared piece
## becomes its own copy first; a destroyed piece is taken off and removed.
func upgrade(piece, roll := -1) -> GearUpgrade.Result:
	if forge.can_upgrade(piece, extras) != GearUpgrade.Result.OK:
		var why := forge.can_upgrade(piece, extras)
		message = _upgrade_why(why)
		if visible:
			_refresh(false)
		return why
	piece = _own_level_copy(piece)
	var name := piece_name(piece)
	var r := forge.upgrade(piece, extras, roll if roll >= 0 else rng.randi_range(0, 99))
	extras = [0, 0, 0]
	selected = piece
	match r:
		GearUpgrade.Result.UPGRADED:
			message = "Success: %s is now +%d." % [name, piece.gear_level]
		GearUpgrade.Result.FAILED:
			message = "The jewel failed: %s is +%d." % [name, piece.gear_level]
		GearUpgrade.Result.DESTROYED:
			if place_of(piece) == Place.ACCOUNT:
				account.pieces.erase(piece)
			else:
				_unequip(piece)
				sheet.owned.erase(piece)
			selected = null
			message = "The Jewel of Chaos failed: %s was destroyed, its gems with it." % name
	_save()
	if visible:
		_refresh(false)
	return r


## A character's piece that is still the shared data turns into its own copy,
## so its gear level isn't everyone's.
func _own_level_copy(piece):
	if piece is LootItem or GearInstance.is_instance(piece):
		return piece
	var copy: Resource = GearInstance.own(piece)
	sheet.replace_item(piece, copy)
	return copy


# --- Gems ---

func _gems_list() -> Button:
	var first: Button = null
	var grid: GridContainer = null
	for code in GEMS.code_count():
		var n := account.gem_count(code)
		if n == 0:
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
	_small(_detail, "Jewels in the pouch (for gear levels, in the Upgrade tab):")
	_jewel_tiles(_detail)
	return first


func combine(code: int) -> GemWorkshop.Result:
	var r := shop.combine(code)
	if r == GemWorkshop.Result.OK:
		message = "3 %s combined into a %s." % [GEMS.name_of(code), GEMS.name_of(code + 1)]
		_save()
	else:
		message = _why(r)
	if visible:
		_refresh(false)
	return r


# --- Chest ---

func _chest_list() -> Button:
	var first := _button(_list, "Open a test chest   (free, until the dungeons can be played)", func(): open_test_chest())
	first.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_small(_list, "The account chest holds %d of %d pieces. Press a piece to take it:" % [account.pieces.size(),
		CHEST_CONFIG.account_capacity])
	var taking := func(piece): return "Take  %s\n%s" % [piece_title(piece), slot_text(piece)]
	_piece_grid(_list, account.pieces, taking, func(piece): take(piece))
	_small(_detail, "%s's gear. Press a piece to store it:" % sheet.name)
	if sheet.owned.is_empty():
		_small(_detail, "Nothing owned yet.")
	var storing := func(item): return "Store  %s%s\n%s" % [piece_title(item), "   (worn)" if is_worn(item) else "", slot_text(item)]
	_piece_grid(_detail, sheet.owned, storing, func(item): store(item))
	return first


## Rolls an end chest (dungeon level 1, Easy) and puts it in the account.
func open_test_chest() -> ChestLoot:
	var loot := ChestRoller.roll(CHEST_CONFIG, POOL, 1, ChestConfig.Difficulty.EASY, sheet.archetype,
		randi(), 0)
	var got := account.receive(loot, CHEST_CONFIG)
	var gems := PackedStringArray()
	for code in loot.gems.size():
		if loot.gems[code] > 0:
			gems.append(GEMS.name_of(code))
	message = "The chest held %d piece(s), %s, %d gold%s." % [loot.gear.size(), ", ".join(gems) if not gems.is_empty() else "no gem",
		got.gold, " (some gear was sold: the chest is full)" if not got.sold.is_empty() else ""]
	_save()
	if visible:
		_refresh(false)
	return loot


## Moves a piece from the account chest to the character.
func take(piece: LootItem) -> void:
	if piece not in account.pieces:
		return
	var item := piece.to_instance()
	account.pieces.erase(piece)
	if item in sheet.owned:
		# A plain piece the character already has: the spare is sold.
		var gold := CHEST_CONFIG.sale_value(piece.tier(), piece.rarity)
		account.gold += gold
		message = "%s already has %s: the spare was sold for %d gold." % [sheet.name, piece_name(piece), gold]
	else:
		sheet.owned.append(item)
		message = "%s took %s." % [sheet.name, piece_name(piece)]
	_save()
	if visible:
		_refresh(false)


## Moves a piece the character owns (and doesn't wear) to the account chest.
func store(item) -> void:
	if item not in sheet.owned or is_worn(item) or account.free_slots(CHEST_CONFIG) == 0:
		message = "The chest is full." if account.free_slots(CHEST_CONFIG) == 0 else "Take it off first."
		if visible:
			_refresh(false)
		return
	sheet.owned.erase(item)
	account.pieces.append(LootItem.from_instance(item, sheet.archetype))
	message = "%s was put in the account chest." % piece_name(item)
	_save()
	if visible:
		_refresh(false)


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


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var back: bool = event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_START)
	var left: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_LEFT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_Q)
	var right: bool = (event is InputEventJoypadButton and event.pressed
		and event.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (event is InputEventKey and event.pressed
		and not event.echo and event.physical_keycode == KEY_E)
	if back:
		get_viewport().set_input_as_handled()
		close()
	elif left or right:
		get_viewport().set_input_as_handled()
		show_tab(wrapi(tab + (1 if right else -1), 0, TAB_NAMES.size()))
