extends SceneTree
## Headless test for the trades on the game server (docs/design/trades.md, Trades step 1): realm_work clamped by the clock,
## the work party, the family's trade XP in the account's vault (only the server raises it), realm_shift (start, collect,
## stop, the 8 hour cap), the week's tally, the ledger line and the save. Run with:
##   godot --headless --path . --script res://tests/test_trades_server.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const DIR := "user://test_trades_server"

var _failures: Array[String] = []
var _state: ServerState
var _rules: ServerRules


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test()
	if _failures.is_empty():
		print("test_trades_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _work(token: String, code: String, yard: String, strokes: int, clean := 0) -> Dictionary:
	return _ask({"op": "realm_work", "token": token, "kingdom": code, "yard": yard, "strokes": strokes, "clean": clean})


func _test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	_rules = BASE_RULES.duplicate()
	_rules.password_rounds = 20
	_rules.vault_check = true
	_state = ServerState.new(SaveStore.new(DIR), _rules)
	var now := [5000000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var eve := _ask({"op": "register", "email": "e@x.com", "name": "Eve", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	_ask({"op": "realm_get", "token": ann.token, "kingdom": code})
	var ann_id := int(ann.account.id)

	# The clamp: the strokes are limited by the seconds since the last report.
	_check(_work(eve.token, code, "work_farm", 5).get("error") == "forbidden", "a stranger cannot work")
	_check(_work(ann.token, code, "nowhere", 5).get("error") == "invalid", "an unknown yard is invalid")
	var first := _work(ann.token, code, "work_farm", 500)
	_check(first.get("ok", false) and int(first.paid.strokes) == T.report_seconds * T.max_strokes_per_second, "a first report is worth at most one report's seconds")
	_check(int(first.paid.xp) == int(first.paid.strokes) and first.trades.get("field_hand", 0) == first.paid.xp, "XP goes to the family's trade in the account's vault")
	_check(_work(ann.token, code, "work_farm", 50).paid.strokes == 0, "a second report at once pays nothing")
	now[0] += 10
	_check(_work(ann.token, code, "work_farm", 50).paid.strokes == 10, "ten seconds later: ten strokes")
	now[0] += 99999
	var long := _work(ann.token, code, "work_farm", 99999, 99999)
	_check(int(long.paid.strokes) == T.max_report_seconds * T.max_strokes_per_second, "a long silence is worth no more than max_report_seconds")
	var plain_xp := int(long.trades.field_hand)

	# Pay, the Kingdom's stores and Renown.
	var realm := KingdomState.from_dict(long.realm)
	_check(realm.renown > 0 and realm.goods_of(&"food") > int(CastleConfig.new().starting_goods.get("food", 0)) - 1, "the work pays the Kingdom's Renown and goods")
	var line := realm.ledger.filter(func(e): return e.kind == "work")
	_check(line.size() >= 1 and line[0].who == "Ann", "a work line is in the ledger")

	# Work party: Bob at the same yard within a minute adds 20% for Ann, and the other way round.
	now[0] += 30
	var bobs := _work(bob.token, code, "work_lumber", 20)
	_check(int(bobs.others) == 0, "alone at the lumber yard")
	now[0] += 20
	var bob_farm := _work(bob.token, code, "work_farm", 20)
	_check(int(bob_farm.others) == 1, "Ann worked the farm 50 seconds ago: one friend")
	now[0] += 20
	var anns := _work(ann.token, code, "work_farm", 20)
	_check(int(anns.others) == 1, "...and Bob is Ann's friend there")
	now[0] += 100
	_check(int(_work(ann.token, code, "work_farm", 20).others) == 0, "friends who stopped working are no party")

	# Trade level up, server side only.
	_state.grant(ann_id, func(vault: Dictionary): vault.chest["trades"] = {"field_hand": 140})
	now[0] += 20
	var up := _work(ann.token, code, "work_farm", 20)
	_check(up.paid.level_up == true and up.trades.field_hand == 160, "crossing 150 XP is a level up")
	var held := _ask({"op": "vault_get", "token": ann.token})
	var chest: Dictionary = held.chest.duplicate(true)
	chest["trades"] = {"field_hand": 999999}
	_ask({"op": "vault_put", "token": ann.token, "rev": held.rev, "roster": held.roster, "chest": chest})
	_check(int(_ask({"op": "vault_get", "token": ann.token}).chest.trades.field_hand) == 160, "a device cannot raise the trade XP")
	_check(_state.trade_level(ann_id, &"field_hand") == 2 and _state.trade_level(ann_id, &"builder") == 1, "level from the vault's XP")
	now[0] += 20
	var lv2 := _work(ann.token, code, "work_farm", 20)
	var lv1 := _work(bob.token, code, "work_quarry", 20)
	_check(int(lv2.paid.renown) > 0 and int(lv1.paid.renown) > 0 and lv2.trades.field_hand == 180, "level 2 works on")

	# The builder's time off the running order.
	var admin := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm)
	_check(admin.orders.is_empty(), "no order yet")
	# A running order for the crew (the Keep's levels need a higher Kingdom level than this test earns).
	_state.realm(code).orders.append({"kind": "castle", "id": "farm", "level": 4, "plot": -1, "base": 900, "start": now[0] - 100,
		"end": now[0] + 7200, "paid": {"timber": 0, "stone": 0, "gold": 0}})
	var running := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm)
	var ends := -1
	for o in running.orders:
		if int(o.end) > 0:
			ends = int(o.end)
	_check(ends > 0, "an order of the crew is running (setup)")
	if ends > 0:
		now[0] += 20
		var built := _work(ann.token, code, "work_build", 20)
		_check(int(built.paid.seconds) == 20 * 4 or int(built.paid.seconds) == int(ends - now[0]), "20 strokes of hammering take 80 seconds off the order")
		var after := KingdomState.from_dict(built.realm)
		var end_now := ends
		for o in after.orders:
			if int(o.end) > 0:
				end_now = mini(end_now, int(o.end))
		_check(end_now < ends or int(built.paid.seconds) > 0, "the running order is shorter")
		_check(_state.trade_level(ann_id, &"builder") == 1 and int(built.trades.get("builder", 0)) == 20, "the builder's XP is its own trade's")

	# The timer shift.
	var started := _ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "yard": "work_quarry"})
	_check(started.get("ok", false) and started.shift.yard == "work_quarry" and int(started.shift.ends) == now[0] + T.shift_max_seconds, "a shift starts and runs up to 8 hours")
	now[0] += 3600
	var peek := _ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "collect": true})
	_check(int(peek.paid.strokes) == 1800 and int(peek.paid.xp) == 180 and not peek.shift.is_empty(), "a look pays the run so far at 10% and the shift goes on")
	_check(absi(int(peek.paid.renown) - T.renown_per_hour / 10) <= 20, "...a tenth of an hour's Renown")
	now[0] += 20 * 3600
	var done := _ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "collect": true})
	_check(int(done.paid.strokes) == (T.shift_max_seconds - 3600) / T.stroke_seconds and done.shift.is_empty(), "twenty hours later only the 8 hours were paid, and the shift is over")
	_ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "yard": "work_lumber"})
	now[0] += 600
	var hands_on := _work(bob.token, code, "work_quarry", 20)
	_check(int(hands_on.shift.strokes) == 300 and KingdomState.from_dict(hands_on.realm).shift_of(str(bob.account.id)).is_empty(), "hands-on work pays and ends the shift")
	var stopped := _ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "yard": "work_farm"})
	now[0] += 400
	var stop := _ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "stop": true})
	_check(stopped.get("ok", false) and int(stop.paid.strokes) == 200 and stop.shift.is_empty(), "stop pays and ends")
	_check(_ask({"op": "realm_shift", "token": bob.token, "kingdom": code, "yard": "mars"}).get("error") == "invalid", "an unknown yard cannot be a shift")

	# The tally, the fight Renown and the save.
	_ask({"op": "realm_renown", "token": bob.token, "kingdom": code, "amount": 700})
	var week: int = now[0] / T.week_seconds
	var rows := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).tally(week)
	var names := rows.map(func(r): return r.name)
	_check(rows.size() == 2 and "Ann" in names and "Bob" in names, "one row per member who did something")
	for r in rows:
		if r.name == "Bob":
			_check(r.renown == 700 and r.goods > 0, "Bob: 700 Renown from fights and goods gathered")
		else:
			_check(r.goods > 0 and r.built > 0, "Ann: goods and seconds built" if ends > 0 else "Ann: goods")
	var again := ServerState.new(SaveStore.new(DIR), _rules)
	again.kingdoms.clock = func() -> int: return now[0]
	_check(again.realm(code).tally(week).size() == 2 and again.trade_level(ann_id, &"field_hand") == 2, "the work and the trade XP are saved")
	_check(plain_xp > 0, "the clamped long report still paid")
