extends SceneTree
## Headless test for the Kingdom foundation (docs/design/kingdom.md): the Kingdom's state (Renown, level, treasury,
## ledger, rewards), XP past the highest level becoming Renown, the dues a character pays on arrival, the Kingdom
## Bank's Treasury page on the device and the game server's realm ops. Run with:
##   godot --headless --path . --script res://tests/test_kingdom.gd

const KingdomBank := preload("res://scripts/game/kingdom_bank.gd")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const XP: XpConfig = preload("res://data/xp_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_kingdom"
const TEST_ACCOUNT := "user://test_kingdom_account.json"
const TEST_ROSTER := "user://test_kingdom_roster.json"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_state()
	_test_deeds()
	_test_spill()
	_test_saves()
	_test_dues()
	await _test_menu()
	_test_server()
	if _failures.is_empty():
		print("test_kingdom: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _test_state() -> void:
	var s := KingdomState.new()
	_check(s.level(K) == 1 and s.progress(K) == 0, "a new Kingdom is level 1")
	_check(K.renown_to_next(1) == K.renown_per_level and K.renown_to_next(2) == 2 * K.renown_per_level, "leaving level L costs renown_per_level x L")
	_check(K.renown_to_next(K.max_level) == 0, "the highest level costs nothing more")
	_check(s.add_renown(K.renown_per_level - 1, K) == 0 and s.level(K) == 1, "one short stays level 1")
	_check(s.add_renown(1, K) == 1 and s.level(K) == 2 and s.progress(K) == 0, "the next point makes level 2")
	_check(s.add_renown(5 * K.renown_per_level, K) == 2 and s.level(K) == 4, "a big report gains two levels (2 to 3 and 3 to 4 cost 2 and 3 steps)")
	var before_cap := s.renown
	s.add_renown(K.report_cap * 5, K)
	_check(s.renown == before_cap + K.report_cap, "a report adds at most the cap")
	var top := KingdomState.new()
	top.renown = 100000000
	_check(top.level(K) == K.max_level and top.progress(K) == 0, "the level stops at the highest")
	# Treasury and ledger.
	var t := KingdomState.new()
	_check(not t.give("Ann", 0, 1, K) and not t.give("Ann", -5, 1, K), "a gift must be positive")
	_check(t.give("Ann", 100, 1, K) and t.treasury == 100, "a gift is kept")
	t.earn("tribute", 50, 2, K)
	_check(t.treasury == 150, "income comes in")
	_check(not t.spend("Ann", 151, "soldiers", 3, K) and t.treasury == 150, "a spend over the treasury is refused")
	_check(t.spend("Ann", 40, "soldiers", 3, K) and t.treasury == 110, "a spend takes from the treasury")
	_check(t.ledger.size() == 3 and t.ledger[2].kind == KingdomState.SPEND, "the ledger notes gift, income and spend")
	for k in K.ledger_lines + 10:
		t.give("Bob", 1, k, K)
	_check(t.ledger.size() == K.ledger_lines, "the ledger keeps its last %d lines" % K.ledger_lines)
	# Rewards.
	var r := KingdomState.new()
	_check(r.reward_waiting("a", K) == 0, "level 1 pays nothing")
	r.renown = K.renown_per_level * 3
	_check(r.level(K) == 3, "3 x the first step is level 3 (1 + 2 = 3 steps)")
	_check(r.reward_waiting("a", K) == 2, "the first reward waiting is level 2")
	var options := K.reward_options(2)
	_check(options.size() == K.reward_choices and options[0] != options[1], "a reward offers different kinds")
	_check(not r.claim("a", 99, K), "a kind that wasn't offered is refused")
	_check(r.claim("a", options[0], K) and r.reward_waiting("a", K) == 3, "claiming takes level 2 and level 3 waits")
	_check(r.claim("a", K.reward_options(3)[0], K) and r.reward_waiting("a", K) == 0, "level 3 taken, none waits")
	_check(not r.claim("a", K.reward_options(3)[0], K), "a level is claimed once")
	_check(r.reward_waiting("late", K) == 2, "a member who joins later still has level 2 waiting")
	for lvl in range(1, K.max_level + 1):
		var opts := K.reward_options(lvl)
		_check(opts.size() == mini(K.reward_choices, K.reward_kinds.size()), "level %d offers a full choice" % lvl)
	# Round trip.
	var back := KingdomState.from_dict(r.to_dict())
	_check(back.renown == r.renown and back.claimed == r.claimed and back.treasury == r.treasury, "to_dict and from_dict round trip")
	var full := KingdomState.from_dict(t.to_dict())
	_check(full.ledger.size() == t.ledger.size() and full.ledger[0].who == t.ledger[0].who, "the ledger round trips")
	var junk := KingdomState.from_dict("nope")
	_check(junk.renown == 0 and junk.level(K) == 1, "junk loads as an empty Kingdom")


## Deeds (docs/design/shared-castle.md): one line per kind and subject, the newest name, a count, a cap, saved.
func _test_deeds() -> void:
	var k := KingdomState.new()
	_check(k.note_deed("Ana", "boss", "Horned Maw", 100, K) and k.note_deed("Rui", "boss", "Horned Maw", 200, K), "deeds are written")
	_check(not k.note_deed("Rui", "dance", "x", 200, K) and not k.note_deed("", "boss", "x", 200, K) and not k.note_deed("Rui", "boss", " ", 200, K), "bad deeds are refused")
	_check(k.deeds.size() == 1 and k.deeds[0].who == "Rui" and int(k.deeds[0].times) == 2, "the same deed again is one line under the newest name")
	for i in K.deed_lines + 5:
		k.note_deed("Ana", "deep", "Depth %d" % i, 300 + i, K)
	_check(k.deeds.size() == K.deed_lines, "the oldest deeds fall off")
	_check(KingdomState.from_dict(k.to_dict()).deeds == k.deeds, "deeds are saved and read back")
	_check(not KingdomState.new().to_dict().has("deeds"), "a Kingdom without deeds saves none")


func _test_spill() -> void:
	var need := XpRules.xp_to_next(XP, 29, 30)
	_check(XpRules.spill(XP, 30, 0, 5000, 30) == 5000, "at the highest level all XP spills")
	_check(XpRules.spill(XP, 1, 0, 100, 30) == 0, "XP that makes no top level doesn't spill")
	_check(XpRules.spill(XP, 29, 0, need + 777, 30) == 777, "XP past the last level spills")
	_check(XpRules.spill(XP, 30, 0, -5, 30) == 0, "no negative spill")
	var rules := StatRules.new()
	var c := CharacterSheet.new()
	c.level = 30
	c.gain_xp(1234, rules, XP)
	_check(c.renown_owed == 1234 * K.xp_renown_percent / 100 and c.level == 30, "gain_xp at level 30 becomes Renown")
	var d := CharacterSheet.new()
	d.gain_xp(10, rules, XP)
	_check(d.renown_owed == 10 * K.renown_share_percent / 100, "a level 1 character gives its share of the XP")
	var e := CharacterSheet.new()
	e.level = 5
	e.gain_xp(1000, rules, XP)
	_check(e.renown_owed == 1000 * K.renown_share_percent / 100 and K.renown_share_percent == 10, "a level 5 fighter earning 1000 XP reports 100 Renown (renown_share_percent 10)")
	var kept := XpRules.add_xp(XP, 5, 0, 1000, 30)
	_check(e.level == kept[0] and e.xp == kept[1], "...and keeps the XP")
	_check(c.renown_owed == 1234, "a level 30 fighter is unchanged (the share is for those below)")
	c.earn_renown(K.field_boss_renown)
	c.earn_renown(-5)
	_check(c.renown_owed == 1234 + K.field_boss_renown, "a boss adds Renown, never a negative")


func _test_saves() -> void:
	var c := CharacterSheet.new()
	c.renown_owed = 321
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.renown_owed == 321, "renown_owed is saved")
	var old := c.to_dict()
	old.erase("renown_owed")
	_check(CharacterSheet.from_dict(old).renown_owed == 0, "an old character loads with none owed")
	var chest := AccountChest.new()
	chest.realm.renown = 5000
	chest.realm.give("Ivo", 700, 9, K)
	var out := AccountStore.to_dict(chest)
	_check(out.has("realm"), "a Kingdom with something in it is saved")
	var loaded := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(out)), loaded)
	_check(loaded.realm.renown == 5000 and loaded.realm.treasury == 700 and loaded.realm.ledger.size() == 1, "and loads back through JSON")
	var empty := AccountChest.new()
	_check(not AccountStore.to_dict(empty).has("realm"), "an empty Kingdom is not written")
	var oldchest := AccountChest.new()
	AccountStore.from_dict({"pieces": [], "gold": 3}, oldchest)
	_check(oldchest.realm.renown == 0 and oldchest.gold == 3, "an account from before has an empty Kingdom")


func _test_dues() -> void:
	var c := CharacterSheet.new()
	var account := AccountChest.new()
	var none := KingdomDues.pay_local(c, account)
	_check(none.renown == 0 and KingdomDues.line(none) == "", "nothing owed, nothing said")
	c.renown_owed = 500
	var paid := KingdomDues.pay_local(c, account)
	_check(paid.renown == 500 and paid.levels == 0 and c.renown_owed == 0 and account.realm.renown == 500, "dues move to the Kingdom")
	_check(KingdomDues.line(paid) == "+500 Renown for your Kingdom.", "and say so")
	c.renown_owed = K.renown_per_level
	var up := KingdomDues.pay_local(c, account)
	_check(up.levels == 1 and up.level == 2 and KingdomDues.line(up).contains("level 2"), "a level up says the level")
	# Remote: a fake server.
	var code := "ABCDE"
	var sent := []
	var realm := KingdomState.new()
	var request := func(op: Dictionary, done: Callable):
		sent.append(op)
		realm.add_renown(int(op.amount), K)
		done.call({"ok": true, "realm": realm.to_dict(), "member": "1"})
	var got := [{}]
	c.renown_owed = 900
	KingdomDues.pay_remote(c, code, request, func(p: Dictionary): got[0] = p)
	_check(sent.size() == 1 and sent[0].op == "realm_renown" and sent[0].kingdom == code and sent[0].amount == 900, "the dues are asked of the server")
	_check(c.renown_owed == 0 and got[0].renown == 900 and got[0].level == 1, "and paid when it answers")
	c.renown_owed = 50
	KingdomDues.pay_remote(c, code, func(_op, done): done.call({"ok": false, "error": "unreachable"}), func(_p): pass)
	_check(c.renown_owed == 50, "a failed request keeps the debt")
	c.renown_owed = K.report_cap + 77
	KingdomDues.pay_remote(c, code, request, func(p: Dictionary): got[0] = p)
	_check(sent.back().amount == K.report_cap and c.renown_owed == 77, "one report carries at most the cap, the rest waits")


func _test_menu() -> void:
	DirAccess.remove_absolute(TEST_ACCOUNT)
	var roster := CharacterRoster.new(TEST_ROSTER)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(preload("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	var menu: KingdomBank = KingdomBank.new()
	menu.account_path = TEST_ACCOUNT
	menu.clock = func() -> int: return 1000
	root.add_child(menu)
	await process_frame
	menu.open(roster, 0)
	_check(menu.tab_names() == ["Bank", "Treasury"], "the Bank has a Treasury tab")
	menu.account.gold = 20000
	menu.account.realm.renown = K.renown_per_level * 3
	menu.show_tab(KingdomBank.TREASURY_TAB)
	_check(menu.visible, "the Treasury tab opens")
	var keys := []
	for b in MenuNav.focusables(menu):
		if b is Button and b.has_meta("key"):
			keys.append(b.get_meta("key"))
	_check("gift:100" in keys and "gift:10000" in keys, "the gift buttons are in the grid")
	_check(keys.any(func(k): return str(k).begins_with("reward:")), "a waiting reward shows as tiles")
	_check(not menu.give(30000) and menu.account.gold == 20000, "a gift over the purse is refused")
	_check(not menu.give(0), "a zero gift is refused")
	_check(menu.give(1000) and menu.account.gold == 19000 and menu.account.realm.treasury == 1000, "a gift leaves the purse and fills the treasury")
	_check(menu.account.realm.ledger.size() == 1 and menu.account.realm.ledger[0].who == "Ivo" and menu.account.realm.ledger[0].at == 1000, "the ledger says who and when")
	_check(AccountStore.load_saved(TEST_ACCOUNT).realm.treasury == 1000, "at once saved")
	_check(KingdomBank.ledger_line(menu.account.realm.ledger[0]) == "Ivo gave 1000 gold.", "a ledger line reads plainly")
	var jewels_before: int = menu.account.jewels[K.reward_options(2)[0]]
	_check(not menu.claim(99), "an unoffered jewel is refused")
	_check(menu.claim(K.reward_options(2)[0]) and menu.account.jewels[K.reward_options(2)[0]] == jewels_before + 1, "a claim pays a jewel")
	_check(menu.claim(K.reward_options(3)[0]), "then the next level's")
	_check(not menu.claim(K.reward_options(3)[0]), "and nothing more waits")
	_check(AccountStore.load_saved(TEST_ACCOUNT).realm.claimed.get(KingdomDues.LOCAL_MEMBER, 0) == 3, "the claims are saved")
	menu.show_tab(0)
	menu.show_tab(KingdomBank.TREASURY_TAB)
	menu.close()
	menu.queue_free()
	# An Online Kingdom: the server's copy.
	var realm := KingdomState.new()
	realm.renown = K.renown_per_level
	var asked := []
	var remote: KingdomBank = KingdomBank.new()
	remote.account_path = TEST_ACCOUNT
	remote.remote_kingdom = "ABCDE"
	remote.bank_request = func(op: Dictionary, done: Callable):
		asked.append(op)
		match op.op:
			"realm_give":
				realm.give("Ivo", int(op.amount), 1, K)
			"realm_claim":
				realm.claim("7", int(op.kind), K)
		done.call({"ok": true, "pieces": [], "realm": realm.to_dict(), "member": "7"})
	root.add_child(remote)
	await process_frame
	DirAccess.remove_absolute(TEST_ACCOUNT)
	remote.open(roster, 0)
	_check(asked.any(func(o): return o.op == "realm_get"), "the Online Bank asks the server for the Kingdom")
	remote.account.gold = 300
	remote.show_tab(KingdomBank.TREASURY_TAB)
	_check(remote.give(200) and asked.back().op == "realm_give" and remote.account.gold == 100 and remote.realm().treasury == 200, "an Online gift goes to the server and leaves the purse")
	_check(remote.account.realm.treasury == 0, "the device's own Kingdom is not touched")
	var kind := K.reward_options(2)[0]
	var had: int = remote.account.jewels[kind]
	_check(remote.claim(kind) and remote.account.jewels[kind] == had + 1 and asked.back().op == "realm_claim", "an Online claim asks the server")
	remote.bank_request = func(_o, done: Callable): done.call({"ok": false, "error": "no_gold"})
	_check(remote.give(50) and remote.account.gold == 100 and remote.message == "You don't have that much gold.", "the server's no_gold keeps the purse")
	remote.close()
	remote.queue_free()
	DirAccess.remove_absolute(TEST_ACCOUNT)
	DirAccess.remove_absolute(TEST_ROSTER)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var eve := _ask({"op": "register", "email": "e@x.com", "name": "Eve", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	var invite: String = _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token
	_ask({"op": "join", "token": bob.token, "invite": invite})
	var got := _ask({"op": "realm_get", "token": ann.token, "kingdom": code})
	_check(got.get("ok", false) and KingdomState.from_dict(got.realm).renown == 0, "a new Kingdom's realm is empty")
	_check(_ask({"op": "realm_get", "token": eve.token, "kingdom": code}).get("error") == "forbidden", "an outsider sees nothing")
	_check(_ask({"op": "realm_give", "token": eve.token, "kingdom": code, "amount": 1}).get("error") == "forbidden", "and gives nothing")
	# The shared castle: a member's deed is written under the account's name and every member reads it.
	_check(_ask({"op": "realm_deed", "token": bob.token, "kingdom": code, "kind": "boss", "what": "Horned Maw"}).get("ok", false), "a member writes a deed")
	_check(_ask({"op": "realm_deed", "token": bob.token, "kingdom": code, "kind": "dance", "what": "x"}).get("error") == "invalid", "an unknown deed kind is refused")
	_check(_ask({"op": "realm_deed", "token": eve.token, "kingdom": code, "kind": "boss", "what": "x"}).get("error") == "forbidden", "an outsider writes none")
	var deeds: Array = KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).deeds
	_check(deeds.size() == 1 and deeds[0].who == "Bob" and deeds[0].what == "Horned Maw", "the other member reads the deed with the name")
	# Gold in Ann's purse.
	var held := _ask({"op": "vault_get", "token": ann.token})
	var chest: Dictionary = held.chest
	chest["gold"] = 500
	_ask({"op": "vault_put", "token": ann.token, "rev": held.rev, "roster": held.roster, "chest": chest})
	_check(_ask({"op": "realm_give", "token": ann.token, "kingdom": code, "amount": 501}).get("error") == "no_gold", "a gift over the purse is no_gold")
	_check(_ask({"op": "realm_give", "token": ann.token, "kingdom": code, "amount": 0}).get("error") == "invalid", "a zero gift is invalid")
	var gave := _ask({"op": "realm_give", "token": ann.token, "kingdom": code, "amount": 200})
	_check(gave.get("ok", false) and KingdomState.from_dict(gave.realm).treasury == 200, "a gift reaches the treasury")
	_check(int(_ask({"op": "vault_get", "token": ann.token}).chest.gold) == 300, "and leaves the vault's gold exactly once")
	var seen := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
	_check(seen.treasury == 200 and seen.ledger.size() == 1 and seen.ledger[0].who == "Ann", "another member sees the same treasury and ledger")
	# Renown.
	_check(_ask({"op": "realm_renown", "token": bob.token, "kingdom": code, "amount": -1}).get("error") == "invalid", "negative Renown is invalid")
	var over := _ask({"op": "realm_renown", "token": bob.token, "kingdom": code, "amount": K.report_cap * 10})
	_check(KingdomState.from_dict(over.realm).renown == K.report_cap, "a report adds at most the cap")
	# Rewards.
	var lvl := KingdomState.from_dict(over.realm).level(K)
	_check(lvl > 1, "the Kingdom rose")
	_check(_ask({"op": "realm_claim", "token": bob.token, "kingdom": code, "kind": 99}).get("error") == "no_reward", "a wrong kind is no_reward")
	var kind := K.reward_options(2)[0]
	var before: int = (_ask({"op": "vault_get", "token": bob.token}).chest.jewels as Array)[kind]
	var cl := _ask({"op": "realm_claim", "token": bob.token, "kingdom": code, "kind": kind})
	_check(cl.get("ok", false) and (_ask({"op": "vault_get", "token": bob.token}).chest.jewels as Array)[kind] == before + 1, "a claim pays a jewel into the vault")
	var others := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm)
	_check(others.reward_waiting(str(int(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).member)), K) == 2, "Ann's level 2 still waits")
	# Claim every level for Bob until none waits.
	var guard := 0
	while guard < 40:
		guard += 1
		var r := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
		var w := r.reward_waiting(str(int(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).member)), K)
		if w == 0:
			break
		_ask({"op": "realm_claim", "token": bob.token, "kingdom": code, "kind": K.reward_options(w)[0]})
	_check(_ask({"op": "realm_claim", "token": bob.token, "kingdom": code, "kind": 0}).get("error") == "no_reward", "with none waiting a claim is no_reward")
	# Kept across a restart.
	var again := ServerState.new(SaveStore.new(DIR), rules)
	_check(again.realm(code).treasury == 200 and again.realm(code).renown == K.report_cap, "the Kingdom's realm is kept")
	# Deleted with the Kingdom.
	_check(_ask({"op": "delete_kingdom", "token": ann.token, "kingdom": code}).get("ok", false), "the owner deletes the Kingdom")
	_check(_state.realm(code).treasury == 0 and _state.realm(code).renown == 0, "and its treasury and Renown end with it")
