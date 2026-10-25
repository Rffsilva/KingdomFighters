extends "res://scripts/game/gem_smith.gd"
## The kingdom chest, the big chest in the castle courtyard east of the
## Celestial Jeweler's counter: a dump box for most of the things the
## characters don't want, shared by the account's 3 characters and kept apart
## from the Armory (docs/design/loot-drops.md, Storage). Built on the
## Gemsmith's menu: the kingdom chest is the left list and the Armory (where
## the dungeons' loot lands) the right one. Pressing a tile moves that piece to
## the other side; what a character wears has to be taken off in the Armory
## first. A full chest keeps the piece where it was (nothing is sold). Long
## lists get the Gemsmith's Sort and Show buttons. Every move is saved at once.
## Gamepad: D-pad or left stick, A to move a piece, B or Start closes.
## Keyboard: arrows or WASD, Enter, Esc. Touch: tap.


func tab_names() -> Array:
	return ["Armory"]


func open(character_roster: CharacterRoster, at: int) -> void:
	super(character_roster, at)
	SoundPlayer.sfx(&"chest_open")


func _title_text() -> String:
	return "Kingdom chest: %s" % sheet.name


func _hint() -> String:
	return "The kingdom chest is for what you don't want, shared by all your characters. Press a piece to move it across."


func _fill_tab() -> Button:
	_small(_list, "Kingdom chest: %d of %d pieces. Press a piece to move it to the Armory:" % [account.kingdom.size(),
		CHEST_CONFIG.kingdom_capacity])
	var first := _piece_grid(_list, account.kingdom, func(piece): return "Take to the Armory  %s\n%s" % [
		piece_title(piece), slot_text(piece)], func(piece): to_account(piece))
	_small(_detail, "Armory: %d of %d pieces. Press a piece to put it in the kingdom chest:" % [
		account.pieces.size(), CHEST_CONFIG.armory_capacity])
	var side := _piece_grid(_detail, account.pieces, func(piece): return "Put in the kingdom chest  %s\n%s" % [
		piece_title(piece), slot_text(piece)], func(piece): from_account(piece))
	return first if first else side


## Kingdom chest to the Armory.
func to_account(piece: LootItem) -> bool:
	var spot := _focus_spot()
	if not account.move_to_account(piece, CHEST_CONFIG):
		return _refused("The Armory is full." if piece in account.kingdom else "That piece isn't in the kingdom chest.")
	return _moved("%s went to the Armory." % piece_name(piece), spot)


## Armory to the kingdom chest.
func from_account(piece: LootItem) -> bool:
	var spot := _focus_spot()
	if not account.move_to_kingdom(piece, CHEST_CONFIG):
		return _refused("The kingdom chest is full." if piece in account.pieces else "That piece isn't in the Armory.")
	return _moved("%s was put in the kingdom chest." % piece_name(piece), spot)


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
