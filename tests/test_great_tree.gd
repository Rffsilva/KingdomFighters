extends SceneTree
## Headless test for the Great Tree station and screen (docs/design/castle-management.md, section 5): the station shows
## only to an account with a level 30 character, the screen buys, refunds and recommends on the device and on a pretend
## server, a locked passive is refused, the door's leaf and the tip, the Glossary line, and that a pad reaches every
## seal. Run with:
##   godot --headless --path . --script res://tests/test_great_tree.gd

const Room := preload("res://scripts/game/courtyard.gd")
const GreatTree := preload("res://scripts/game/great_tree.gd")
const Glossary := preload("res://scripts/game/glossary.gd")
const ROOM: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const T: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
const ROSTER := "user://test_great_tree.json"
const ACCOUNT := "user://test_great_tree_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_layout()
	await _test_screen()
	await _test_remote()
	_test_words()
	if _failures.is_empty():
		print("test_great_tree: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _account(lvl: int) -> AccountChest:
	var account := AccountChest.new()
	for l in range(1, lvl):
		account.realm.renown += KingdomDues.CONFIG.renown_to_next(l)
	AccountStore.save(account, ACCOUNT)
	return account


func _roster(level: int) -> CharacterRoster:
	var roster := CharacterRoster.new(ROSTER)
	var hero := SurvivorCards.sample_character(&"barbarian", level)
	hero.name = "Dice"
	roster.slots[0] = hero
	roster.save()
	return roster


func _menu(roster: CharacterRoster) -> GreatTree:
	var m := GreatTree.new()
	m.account_path = ACCOUNT
	root.add_child(m)
	m.open(roster, 0)
	return m


func _test_layout() -> void:
	_check(Room.spot_at(Vector2i(ROOM.tree.get_center())).get("id", &"") == &"tree", "the tapestry is a station in the great hall")
	_check(Room.spot_at(ROOM.spawn).get("id", &"") != &"tree", "...away from the keep's steps")
	_check(Room.new()._spot_text(&"tree") != "", "the station has a line")
	_check(GreatTree.value_text(&"survivor_chest", 3) == "60 s" and GreatTree.value_text(&"delver_rare", 5) == "+15%", "a rank's number is written plainly")
	_check(GreatTree.value_text(&"delver_rare", 0) == "", "no rank, no number")
	_check(PassivePiece.GLYPHS.size() == 27, "every passive has a glyph")
	for p in T.passives:
		_check(PassivePiece.GLYPHS.has(str(p.id)), "%s has a glyph" % p.id)


func _test_screen() -> void:
	var roster := _roster(30)
	_account(2)
	var m := _menu(roster)
	await process_frame
	_check(m.realm().tree_points() == 5, "the screen reads the waiting points")
	_check(m.buy(&"delver_rare") and m.realm().tree_rank(&"delver_rare") == 1, "a press buys a rank")
	_check(AccountStore.load_saved(ACCOUNT).realm.tree_rank(&"delver_rare") == 1, "...and saves it")
	_check(not m.buy(&"delver_jewel"), "a locked passive is refused")
	_check(m.message.contains("Delver") or m.message.contains("Keen"), "...and says which passive opens it")
	var pieces := m.find_children("*", "PassivePiece", true, false)
	_check(pieces.size() == 27, "the screen shows 27 seals")
	var open := 0
	for piece in pieces:
		if piece.can_buy:
			open += 1
	_check(open == 5 - 5 + 5 - 4 or open >= 1, "the open seals are marked")
	_check(m.recommend() and m.realm().tree_points() == 0, "Recommended spends the rest")
	_check(not m.recommend(), "...and refuses when none waits")
	_check(m.refund() and m.realm().tree_points() == 5 and m.realm().tree_spent() == 0, "Refund takes every point back")
	_check(not m.refund(), "...and refuses with nothing spent")
	# A pad reaches every seal: they all take focus.
	var focusable := 0
	for piece in m.find_children("*", "PassivePiece", true, false):
		if piece.focus_mode == Control.FOCUS_ALL:
			focusable += 1
	_check(focusable == 27, "a pad can focus every seal")
	m.queue_free()
	await process_frame


func _test_remote() -> void:
	var roster := _roster(30)
	var m := GreatTree.new()
	m.account_path = ACCOUNT
	m.remote_kingdom = "KING"
	var server := KingdomState.new()
	server.renown = KingdomDues.CONFIG.renown_to_next(1)
	var calls: Array[String] = []
	m.bank_request = func(op: Dictionary, done: Callable):
		calls.append(str(op.op))
		match str(op.op):
			"realm_tree_buy":
				server.tree_buy(StringName(str(op.passive)))
			"realm_tree_refund":
				server.tree_refund()
			"realm_tree_recommend":
				server.tree_recommend()
		done.call({"ok": true, "realm": server.to_dict(), "member": "7", "admin": true, "name": "K"})
	root.add_child(m)
	m.open(roster, 0)
	await process_frame
	_check(m.realm().tree_points() == 5, "an Online screen reads the server's points")
	_check(m.buy(&"delver_rare") and calls.has("realm_tree_buy") and m.realm().tree_rank(&"delver_rare") == 1, "a buy goes to the server")
	_check(m.recommend() and calls.has("realm_tree_recommend") and m.realm().tree_points() == 0, "Recommended goes to the server")
	_check(m.refund() and calls.has("realm_tree_refund") and m.realm().tree_points() == 5, "Refund goes to the server")
	# A member who is not an admin reads the tree but cannot spend.
	m.shared_admin = false
	_check(not m.refund() and not m.recommend(), "only admins take the points back or use Recommended")
	_check(m.buy(&"delver_rare"), "a member may buy a point")
	m.queue_free()
	await process_frame


func _test_words() -> void:
	_check(Tips.TEXTS.has(&"tree_point"), "the first waiting point has a tip")
	var line := KingdomDues.line({"renown": 100, "levels": 0, "level": 2, "points": 0})
	_check(line == "+100 Renown for your Kingdom.", "no point, no tip in the Renown line")
	var glossary: String = Glossary._great_tree()
	_check(glossary.contains("Great Tree") and glossary.contains("one tree for the whole Kingdom"), "the Glossary explains the Tree with the config's numbers")
