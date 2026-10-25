extends "res://scripts/game/gem_smith.gd"
## The kingdom chest, the big chest in the castle courtyard east of the
## Celestial Jeweler's counter: a dump box for most of the things the
## characters don't want, shared by the account's 3 characters and kept apart
## from the account chest (docs/design/loot-drops.md, Storage). Built on the
## Gemsmith's menu: the kingdom chest is always the left list, and the right
## list is where its pieces go to and come from, one tab each: the account
## chest (the dungeons' loot lands there) or the picked character's gear.
## Pressing a tile moves that piece to the other side. A full chest keeps the
## piece where it was (nothing is sold). Long lists get the Gemsmith's Sort
## and Show buttons. Every move is saved at once.
## Gamepad: D-pad or left stick, A to move a piece, LB / RB switch tabs, B or
## Start closes. Keyboard: arrows or WASD, Enter, Q / E, Esc. Touch: tap.

enum Side { ACCOUNT, CHARACTER }


func tab_names() -> Array:
	return ["Account chest", "Character"]


func open(character_roster: CharacterRoster, at: int) -> void:
	super(character_roster, at)
	SoundPlayer.sfx(&"chest_open")


func _title_text() -> String:
	return "Kingdom chest: %s" % sheet.name


func _hint() -> String:
	if int(tab) == Side.ACCOUNT:
		return "The kingdom chest is for what you don't want, shared by all your characters. Press a piece to move it across."
	return "Press a piece on the left to give it to %s, or one of %s's on the right to put it in the kingdom chest." % [
		sheet.name, sheet.name]


func _fill_tab() -> Button:
	_small(_list, "Kingdom chest: %d of %d pieces. Press a piece to take it:" % [account.kingdom.size(),
		CHEST_CONFIG.kingdom_capacity])
	var first: Button
	if int(tab) == Side.ACCOUNT:
		first = _piece_grid(_list, account.kingdom, func(piece): return "Take to the account chest  %s\n%s" % [
			piece_title(piece), slot_text(piece)], func(piece): to_account(piece))
		_small(_detail, "Account chest: %d of %d pieces. Press a piece to put it in the kingdom chest:" % [
			account.pieces.size(), CHEST_CONFIG.account_capacity])
		var side := _piece_grid(_detail, account.pieces, func(piece): return "Put in the kingdom chest  %s\n%s" % [
			piece_title(piece), slot_text(piece)], func(piece): from_account(piece))
		return first if first else side
	first = _piece_grid(_list, account.kingdom, func(piece): return "Give to %s  %s\n%s" % [
		sheet.name, piece_title(piece), slot_text(piece)], func(piece): to_character(piece))
	_small(_detail, "%s's gear. Press a piece to put it in the kingdom chest:" % sheet.name)
	if sheet.owned.is_empty():
		_small(_detail, "Nothing owned yet.")
	var side := _piece_grid(_detail, sheet.owned, func(item): return "Put in the kingdom chest  %s%s\n%s" % [
		piece_title(item), "   (worn)" if is_worn(item) else "", slot_text(item)], func(item): from_character(item))
	return first if first else side


## Kingdom chest to the account chest.
func to_account(piece: LootItem) -> bool:
	var spot := _focus_spot()
	if not account.move_to_account(piece, CHEST_CONFIG):
		return _refused("The account chest is full." if piece in account.kingdom else "That piece isn't in the kingdom chest.")
	return _moved("%s went to the account chest." % piece_name(piece), spot)


## Account chest to the kingdom chest.
func from_account(piece: LootItem) -> bool:
	var spot := _focus_spot()
	if not account.move_to_kingdom(piece, CHEST_CONFIG):
		return _refused("The kingdom chest is full." if piece in account.pieces else "That piece isn't in the account chest.")
	return _moved("%s was put in the kingdom chest." % piece_name(piece), spot)


## Kingdom chest to the character.
func to_character(piece: LootItem) -> bool:
	var spot := _focus_spot()
	if piece not in account.kingdom:
		return _refused("That piece isn't in the kingdom chest.")
	var item := piece.to_instance()
	if item in sheet.owned:
		return _refused("%s already has %s." % [sheet.name, piece_name(piece)])
	account.kingdom.erase(piece)
	sheet.owned.append(item)
	return _moved("%s took %s." % [sheet.name, piece_name(piece)], spot)


## Character to the kingdom chest; a worn piece is taken off first.
func from_character(item) -> bool:
	var spot := _focus_spot()
	if item not in sheet.owned:
		return _refused("%s doesn't own that." % sheet.name)
	if account.kingdom_free_slots(CHEST_CONFIG) == 0:
		return _refused("The kingdom chest is full.")
	_unequip(item)
	sheet.owned.erase(item)
	account.kingdom.append(LootItem.from_instance(item, sheet.archetype))
	return _moved("%s was put in the kingdom chest." % piece_name(item), spot)


func _refused(why: String) -> bool:
	message = why
	SoundPlayer.sfx(&"ui_error")
	if visible:
		_refresh(false)
	return false


func _moved(text: String, spot: Array) -> bool:
	message = text
	_save()
	if visible:
		_refresh(false)
		_refocus(spot)
	return true


## Which list the focused tile is in (0 left, 1 right) and its place in it, so
## a run of moves can go on from the same spot.
func _focus_spot() -> Array:
	if not is_inside_tree():
		return []
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not is_ancestor_of(owner):
		return []
	for k in 2:
		var tiles := _tiles_in(_list if k == 0 else _detail)
		var at := tiles.find(owner)
		if at >= 0:
			return [k, at]
	return []


## Focuses the tile now where the moved one was: the same place in the list,
## or the last tile when the list got shorter, else the other list's first.
func _refocus(spot: Array) -> void:
	if spot.is_empty():
		return
	for k in [spot[0], 1 - spot[0]]:
		var tiles := _tiles_in(_list if k == 0 else _detail)
		if not tiles.is_empty():
			tiles[mini(spot[1], tiles.size() - 1) if k == spot[0] else 0].grab_focus()
			return
