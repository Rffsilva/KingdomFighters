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


const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
## The Treasury tab: the Kingdom's level and Renown, its gold and ledger (docs/design/kingdom.md).
const TREASURY_TAB := 1
## The server's copy of the Kingdom's own things and this member's key in it, once loaded.
var shared_realm := KingdomState.new()
var shared_member := ""
## Seconds since 1970 for the ledger (tests set their own).
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func tab_names() -> Array:
	return ["Bank", "Treasury"]


## The Bank tab shows the compare card of the focused piece against what the character wears.
func uses_card() -> bool:
	return uses_bank()


func _card_state(piece) -> String:
	return "A: take to the Armory" if piece in bank_pieces() else "A: put in the Kingdom Bank"


## The throne room's menus are built on this one and have no bank of their own.
func uses_bank() -> bool:
	return true


## The Kingdom's own things as this menu holds them: the server's in an Online Kingdom, else the device's.
func realm() -> KingdomState:
	return shared_realm if remote_kingdom != "" else account.realm


## This player's key in the Kingdom's reward list.
func member() -> String:
	return shared_member if remote_kingdom != "" else KingdomDues.LOCAL_MEMBER


func _take_realm(a: Dictionary) -> void:
	shared_realm = KingdomState.from_dict(a.get("realm", {}))
	KingdomDues.note_online(shared_realm)
	shared_member = str(a.get("member", ""))


## Gives `amount` gold from the purse to the treasury. False when it was refused before it was asked.
func give(amount: int) -> bool:
	if amount <= 0 or account.gold < amount:
		return _refused("You don't have that much gold.")
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the Kingdom Bank is answering.")
		_busy = true
		_ask({"op": "realm_give", "amount": amount}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused("You don't have that much gold." if a.get("error", "") == "no_gold" else _error_text(a))
				return
			_take_realm(a)
			account.gold -= amount
			_after_remote("%d gold went to the Kingdom's treasury." % amount))
		return true
	account.gold -= amount
	account.realm.give(sheet.name, amount, clock.call(), KINGDOM)
	SoundPlayer.sfx(&"gold_pickup")
	return _moved("%d gold went to the Kingdom's treasury." % amount, [])


## Takes jewel `kind` for the Kingdom level whose reward waits. False when it was refused before it was asked.
func claim(kind: int) -> bool:
	var lvl := realm().reward_waiting(member(), KINGDOM)
	if lvl == 0 or kind not in KINGDOM.reward_options(lvl):
		return _refused("No reward waits for you.")
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the Kingdom Bank is answering.")
		_busy = true
		_ask({"op": "realm_claim", "kind": kind}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused("No reward waits for you." if a.get("error", "") == "no_reward" else _error_text(a))
				return
			_take_realm(a)
			account.jewels[kind] += 1
			_after_remote("A %s for Kingdom level %d." % [JEWEL_NAMES[kind], lvl]))
		return true
	account.realm.claim(member(), kind, KINGDOM)
	account.jewels[kind] += 1
	SoundPlayer.sfx(&"sting_rare")
	return _moved("A %s for Kingdom level %d." % [JEWEL_NAMES[kind], lvl], [])


## After the server changed the vault (gold out, a jewel in): the device catches up and the page is redrawn.
func _after_remote(text: String) -> void:
	var sync := VaultSync.service()
	if sync:
		sync.refresh()
	SoundPlayer.sfx(&"gold_pickup")
	_moved(text, [])


## The Treasury tab: the Kingdom's level, Renown, the reward that waits and the gifts on the left, the ledger on
## the right. Returns the button to focus.
func _fill_treasury() -> Button:
	var state := realm()
	var lvl := state.level(KINGDOM)
	var first: Button = null
	var title := Label.new()
	title.text = "Kingdom level %d" % lvl
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_list.add_child(title)
	var need := KINGDOM.renown_to_next(lvl)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 22)
	bar.max_value = maxi(need, 1)
	bar.value = state.progress(KINGDOM) if need > 0 else 1
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back := StyleBoxFlat.new()
	back.bg_color = STYLE.ink
	var fill := StyleBoxFlat.new()
	fill.bg_color = STYLE.grace
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	_list.add_child(bar)
	_small(_list, ("Renown: %d of %d to level %d." % [state.progress(KINGDOM), need, lvl + 1]) if need > 0
		else "Renown: the Kingdom stands at its highest level.")
	_small(_list, "Each Kingdom level pays every member a jewel.")
	var waiting := state.reward_waiting(member(), KINGDOM)
	if waiting > 0 and (_loaded or remote_kingdom == ""):
		_small(_list, "Your reward for Kingdom level %d. Pick one:" % waiting)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_list.add_child(row)
		for kind in KINGDOM.reward_options(waiting):
			var t := _tile(row, ItemTile.of_jewel(kind, 1, "", JEWEL_TILE), "Take a %s\n%s" % [JEWEL_NAMES[kind], _jewel_use(kind)],
				func(): claim(kind))
			t.set_meta("key", "reward:%d" % kind)
			if first == null:
				first = t
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 6)
	_list.add_child(purse)
	var coin := TextureRect.new()
	coin.texture = ItemIcons.gold_texture()
	coin.custom_minimum_size = Vector2(30, 30)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	purse.add_child(coin)
	var held := Label.new()
	held.text = "Treasury: %d gold" % state.treasury
	held.add_theme_font_size_override("font_size", 22)
	purse.add_child(held)
	_small(_list, "You carry %d gold. Give (it stays with the Kingdom):" % account.gold)
	var gifts := HBoxContainer.new()
	gifts.add_theme_constant_override("separation", 8)
	_list.add_child(gifts)
	for amount in KINGDOM.gift_sizes:
		var b := _button(gifts, "%d gold" % amount, func(): give(amount))
		b.custom_minimum_size = Vector2(130, 44)
		b.disabled = account.gold < amount
		b.set_meta("key", "gift:%d" % amount)
		if first == null and not b.disabled:
			first = b
	_small(_detail, "The ledger, newest first:" if not state.ledger.is_empty() else "The ledger is empty.")
	for k in range(state.ledger.size() - 1, -1, -1):
		_small(_detail, ledger_line(state.ledger[k]))
	return first


## One ledger entry as a line.
static func ledger_line(e: Dictionary) -> String:
	match str(e.get("kind", "")):
		KingdomState.GIFT:
			return "%s gave %d gold." % [e.get("who", "Someone"), int(e.get("amount", 0))]
		KingdomState.SPEND:
			return "%s spent %d gold on %s." % [e.get("who", "Someone"), int(e.get("amount", 0)), e.get("what", "the Kingdom")]
	if str(e.get("kind", "")) == KingdomState.ORDER:
		return "%s." % e.get("what", "The crew finished")
	return "%d gold came in from %s." % [int(e.get("amount", 0)), e.get("what", "the Kingdom's holdings")]


func open(character_roster: CharacterRoster, at: int) -> void:
	_loaded = remote_kingdom == ""
	_busy = false
	shared = []
	super(character_roster, at)
	if remote_kingdom != "":
		if uses_bank():
			_ask({"op": "bank_get"}, func(a: Dictionary):
				if a.get("ok", false):
					_take_bank(a)
				else:
					message = _error_text(a)
				if visible:
					_refresh(false))
		_ask({"op": "realm_get"}, func(a: Dictionary):
			if a.get("ok", false):
				_take_realm(a)
				if visible and (tab == TREASURY_TAB or not uses_bank()):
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
	if tab == TREASURY_TAB:
		return "The Kingdom's gold and Renown, shared by every member."
	return "Press a piece to move it across."


func _fill_tab() -> Button:
	# The Treasury has no pieces: its list takes the room of the card.
	_list.get_parent().custom_minimum_size.x = 600 if tab == TREASURY_TAB else 380
	_card.visible = tab != TREASURY_TAB
	if tab != TREASURY_TAB:
		_card.clear()
	if tab == TREASURY_TAB:
		return _fill_treasury()
	_small(_list, ("Kingdom Bank, shared with your Kingdom: %d of %d pieces." if remote_kingdom != "" else
		"Kingdom Bank: %d of %d pieces.") % [bank_pieces().size(), CHEST_CONFIG.kingdom_capacity + PassiveEffects.bank_slots(realm().tree_ranks())]
		+ ("" if _loaded else " Loading..."))
	var first := _piece_grid(_list, bank_pieces(), func(piece): return "Take to the Armory  %s\n%s%s" % [
		piece_title(piece), slot_text(piece), _damage_line(piece)], func(piece): to_account(piece))
	_small(_detail, "Armory: %d pieces." % account.pieces.size())
	var side := _piece_grid(_detail, account.pieces, func(piece): return "Put in the Kingdom Bank  %s\n%s%s" % [
		piece_title(piece), slot_text(piece), _damage_line(piece)], func(piece): from_account(piece))
	return first if first else side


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
	if not account.move_to_kingdom(piece, CHEST_CONFIG, PassiveEffects.bank_slots(realm().tree_ranks())):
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
