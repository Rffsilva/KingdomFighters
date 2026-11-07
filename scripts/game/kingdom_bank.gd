extends "res://scripts/game/gear_menu.gd"
## The Kingdom Bank, the stone strongroom in the castle courtyard east of the
## Celestial Blacksmith's counter: the Kingdom's storage, for most of the things
## the characters don't want, kept apart from the Armory (the account's chest,
## docs/design/loot-drops.md, Storage). Built on the gear_menu.gd menu: the
## Kingdom Bank is the left list and the Armory (where the dungeons' loot
## lands) the right one. Pressing a tile moves that piece to the other side;
## what a character wears has to be taken off in the Armory first. A full
## chest keeps the piece where it was (nothing is sold). Long lists get the
## gear_menu.gd Sort and Show buttons. Every move is saved at once.
## Two kinds of bank: in a Kingdom on the game server (`remote_kingdom` is its
## code) the bank is the Kingdom's, shared by every member, and the server
## moves the piece (ServerState.bank_move), so two members can't take the same
## one; in your own castle (Kingdom mode, or an Online room without accounts)
## it is the local one, shared by your 5 characters (AccountChest.kingdom).
## Gamepad: D-pad or left stick, A to move a piece, Start closes, B steps back.
## Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

## The code of the Kingdom whose bank the server keeps, or "" for the local one.
var remote_kingdom := ""
## Where requests to the server go: (op: Dictionary, done: Callable). Tests
## set their own; by default the signed-in account's VaultSync.
var bank_request := Callable()
## The server's bank, once loaded.
var shared: Array[LootItem] = []
var _loaded := false
var _busy := false


func tab_names() -> Array:
	return ["Armory"]


func open(character_roster: CharacterRoster, at: int) -> void:
	_loaded = remote_kingdom == ""
	_busy = false
	shared = []
	super(character_roster, at)
	SoundPlayer.sfx(&"chest_open")
	if remote_kingdom != "":
		_ask({"op": "bank_get"}, func(a: Dictionary):
			if a.get("ok", false):
				_take_bank(a)
			else:
				message = _error_text(a)
			if visible:
				_refresh(false))


## The pieces of the Kingdom Bank as this menu holds them.
func bank_pieces() -> Array[LootItem]:
	return shared if remote_kingdom != "" else account.kingdom


func _take_bank(a: Dictionary) -> void:
	_loaded = true
	shared = []
	AccountStore._pieces_from_array(a.get("pieces", []), shared)


func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = remote_kingdom
	if bank_request.is_valid():
		bank_request.call(op, done)
		return
	var sync := VaultSync.service()
	if sync == null:
		done.call({"ok": false, "error": "unreachable"})
	else:
		sync.request(op, done)


func _error_text(a: Dictionary) -> String:
	match str(a.get("error", "")):
		"not_found":
			return "That piece isn't there any more. Your pieces are being brought up to date: try again."
		"bank_full":
			return "The Kingdom Bank is full."
		"armory_full":
			return "The Armory is full."
		"forbidden":
			return "You are not in that Kingdom."
	return "The Kingdom Bank can't be reached. Try again."


func help_topic_name() -> StringName:
	return &"kingdom"


func _title_text() -> String:
	return "Kingdom Bank"


func _hint() -> String:
	return "The Kingdom Bank is the Kingdom's storage, for what you don't want. Press a piece to move it across."


func _fill_tab() -> Button:
	_small(_list, ("Kingdom Bank, shared with your Kingdom: %d of %d pieces." if remote_kingdom != "" else
		"Kingdom Bank: %d of %d pieces.") % [bank_pieces().size(), CHEST_CONFIG.kingdom_capacity]
		+ (" Press a piece to move it to the Armory:" if _loaded else " Loading..."))
	var first := _piece_grid(_list, bank_pieces(), func(piece): return "Take to the Armory  %s\n%s%s" % [
		piece_title(piece), slot_text(piece), _damage_line(piece) + _needs_line(piece)], func(piece): to_account(piece))
	_small(_detail, "Armory: %d pieces. Press a piece to put it in the Kingdom Bank:" % account.pieces.size())
	var side := _piece_grid(_detail, account.pieces, func(piece): return "Put in the Kingdom Bank  %s\n%s%s" % [
		piece_title(piece), slot_text(piece), _damage_line(piece) + _needs_line(piece)], func(piece): from_account(piece))
	return first if first else side


## What a piece needs to be worn ("Needs Str 30", "Locked: needs Str 30" when
## this character falls short); "" when it needs nothing.
func _needs_line(piece: LootItem) -> String:
	var base = piece.item
	var needs: String = base.requirement_text()
	if needs == "":
		return ""
	return "\n%s: needs %s" % ["Locked" if not meets_piece(piece) else "Requires", needs]


## A weapon piece's damage on its tile (WeaponReadout, as this character would
## deal it); "" for armor.
func _damage_line(piece: LootItem) -> String:
	if not piece.item is WeaponData:
		return ""
	return "\n" + damage_text(piece.to_instance())


## Kingdom Bank to the Armory.
func to_account(piece: LootItem) -> bool:
	if remote_kingdom != "":
		return _remote_move(piece, false)
	var spot := _focus_spot()
	if not account.move_to_account(piece, CHEST_CONFIG):
		return _refused("The Armory is full." if piece in account.kingdom else "That piece isn't in the Kingdom Bank.")
	return _moved("%s went to the Armory." % piece_name(piece), spot)


## Armory to the Kingdom Bank.
func from_account(piece: LootItem) -> bool:
	if remote_kingdom != "":
		return _remote_move(piece, true)
	var spot := _focus_spot()
	if not account.move_to_kingdom(piece, CHEST_CONFIG):
		return _refused("The Kingdom Bank is full." if piece in account.pieces else "That piece isn't in the Armory.")
	return _moved("%s was put in the Kingdom Bank." % piece_name(piece), spot)


## A move in the server's bank: the server moves the piece, then the same move
## is made in this menu's copy of the Armory (the vault catches up with it).
## False when it was refused before it was asked.
func _remote_move(piece: LootItem, putting: bool) -> bool:
	if _busy or not _loaded:
		return _refused("Wait a moment: the Kingdom Bank is answering.")
	if putting and piece not in account.pieces:
		return _refused("That piece isn't in the Armory.")
	if not putting and (piece not in shared or account.free_slots(CHEST_CONFIG) == 0):
		return _refused("The Armory is full." if piece in shared else "That piece isn't in the Kingdom Bank.")
	var spot := _focus_spot()
	_busy = true
	_ask({"op": "bank_put" if putting else "bank_take", "piece": AccountStore._pieces_to_array([piece])[0]},
		func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused(_error_text(a))
				var behind := VaultSync.service()
				if behind and a.get("error", "") == "not_found":
					behind.refresh()
				return
			_take_bank(a)
			if putting:
				account.pieces.erase(piece)
			else:
				account.pieces.append(piece)
			var sync := VaultSync.service()
			if sync:
				sync.refresh()
			_moved("%s was put in the Kingdom Bank." % piece_name(piece) if putting
				else "%s went to the Armory." % piece_name(piece), spot))
	return true


func _refused(why: String) -> bool:
	message = why
	SoundPlayer.sfx(&"ui_error", 0.6)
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
