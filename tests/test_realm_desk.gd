extends SceneTree
## Headless test for RealmDesk (docs/design/realm.md): the same calls on the device's Kingdom and on a pretend server.
## Run with:
##   godot --headless --path . --script res://tests/test_realm_desk.gd

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const ACCOUNT := "user://test_realm_desk_account.json"
const HOUR := 3600

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	# Solo.
	if FileAccess.file_exists(ACCOUNT):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	var now := [10000]
	var desk := RealmDesk.new()
	desk.account_path = ACCOUNT
	desk.clock = func() -> int: return now[0]
	_check(not desk.is_online() and desk.config() == R, "solo desk, the shared config")
	_check(desk.realm().held.is_empty() and desk.keep_level() == 0, "empty realm at first")
	var account := AccountStore.load_saved(ACCOUNT)
	account.realm.buildings["keep"] = 1
	account.realm.army = {"grunt": 10}
	AccountStore.save(account, ACCOUNT)
	var got := []
	desk.refresh(func(): got.append("refreshed"))
	_check(got == ["refreshed"] and desk.keep_level() == 1, "refresh reads the keep")
	desk.begin_attack(0, func(why, kit): got.append([why, kit]))
	_check(got[1][0] == "" and got[1][1].race == R.race_of(0) and got[1][1].soldiers > 0, "attack starts with the defender kit")
	desk.begin_attack(4, func(why, _kit): got.append(why))
	_check(got[2] == "attacking" and desk.realm().attacking == 0, "one attack at a time")
	desk.settle_attack(true, {"grunt": 2}, func(paid): got.append(paid))
	_check(got[3].won and got[3].territory == 0 and desk.realm().is_held(0), "a win holds the land")
	_check(AccountStore.load_saved(ACCOUNT).realm.army_count(&"grunt") == 8, "lost soldiers are saved")
	now[0] += 2 * HOUR
	desk.collect(func(gold): got.append(gold))
	_check(got[4] == 2 * R.pay_of(0) and AccountStore.load_saved(ACCOUNT).realm.treasury >= got[4], "collect pays the treasury")

	# The siege's ending settles the land (RealmDesk.settler is what the siege scene calls).
	var next := -1
	for t in R.territory_count():
		if desk.realm().can_attack(t, desk.keep_level(), R) == "":
			next = t
			break
	_check(next >= 0, "a second territory is in reach")
	desk.begin_attack(next, func(_why, _kit): pass)
	RealmDesk.settler(desk).call(false, {"grunt": 1}, 0)
	_check(not desk.realm().is_held(next) and desk.realm().attacking < 0, "a lost siege leaves the land and frees the attack")
	desk.begin_attack(next, func(_why, _kit): pass)
	RealmDesk.settler(desk).call(true, {}, 0)
	_check(desk.realm().is_held(next), "a won siege takes the land")

	# Online, with a pretend server that runs the same rules on its own Kingdom.
	var server := KingdomState.new()
	server.buildings["keep"] = 2
	server.army = {"grunt": 5}
	var seen := []
	var online := RealmDesk.new()
	online.kingdom_code = "KING1"
	online.request = func(op: Dictionary, done: Callable):
		seen.append(op.op)
		var t := int(now[0])
		var reply := {"ok": true}
		match op.op:
			"realm_map":
				server.realm_settle(t, R)
			"realm_collect":
				reply["gold"] = server.realm_collect("Ann", t, R, RealmDesk.KINGDOM)
			"realm_attack":
				var why := server.realm_begin_attack(int(op.territory), t, R)
				if why != "":
					reply = {"ok": false, "error": why}
				else:
					reply["kit"] = R.defender_kit(int(op.territory))
			"realm_settle_attack":
				reply["paid"] = server.realm_settle_attack(bool(op.won), op.lost, "Ann", t, R, RealmDesk.KINGDOM, RealmDesk.BATTLES)
				reply["won"] = bool(op.won)
		reply["realm"] = server.to_dict()
		done.call(reply)
	_check(online.is_online() and online.keep_level() == 0, "online knows nothing before it asks")
	online.refresh(func(): pass)
	_check(online.keep_level() == 2 and seen == ["realm_map"], "refresh asks realm_map and keeps the answer")
	var results := []
	online.begin_attack(9, func(why, _k): results.append(why))
	_check(results[0] == "not_adjacent", "a refusal comes back as the reason")
	online.begin_attack(0, func(why, kit): results.append([why, kit]))
	_check(results[1][0] == "" and results[1][1].level == R.defender_kit(0).level and online.realm().attacking == 0, "attack through the server")
	online.settle_attack(true, {"grunt": 1}, func(paid): results.append(paid))
	_check(results[2].won and results[2].territory == 0 and online.realm().is_held(0) and server.army_count(&"grunt") == 4, "settle through the server")
	now[0] += HOUR
	online.collect(func(gold): results.append(gold))
	_check(results[3] == R.pay_of(0), "collect through the server")
	_check(seen == ["realm_map", "realm_attack", "realm_attack", "realm_settle_attack", "realm_collect"], "the ops asked")

	# Step 2 on the same desks: upgrade, govern, defend, stores, raid.
	var hero := JSON.stringify({"name": "Bran", "level": 30})
	var chest := AccountStore.load_saved(ACCOUNT)
	chest.realm.treasury = 100000
	chest.realm.goods = {"food": 500, "timber": 500, "stone": 500}
	chest.realm.buildings["keep"] = 2
	chest.realm.sworn = {KingdomDues.LOCAL_MEMBER: [hero]}
	AccountStore.save(chest, ACCOUNT)
	desk.refresh(func(): pass)
	_check(desk.stores().gold == 100000 and desk.stores().timber == 500 and desk.raid().is_empty(), "stores and no raid")
	_check(desk.sworn_fighters() == [{"code": hero, "name": "Bran", "level": 30}], "the sworn fighters for the picker")
	var why := ["?"]
	desk.upgrade(0, "fort", func(r): why[0] = r)
	_check(why[0] == "" and desk.realm().track_level(0, "fort") == 1 and desk.stores().gold < 100000, "solo upgrade pays")
	desk.upgrade(0, "wall", func(r): why[0] = r)
	_check(why[0] == "track", "solo upgrade refusal reason")
	desk.govern(0, hero, func(r): why[0] = r)
	_check(why[0] == "" and desk.realm().governors.has(0), "solo govern")
	desk.govern(0, hero, func(r): why[0] = r)
	_check(why[0] == "taken", "solo govern refusal")
	desk.ungovern(0, func(r): why[0] = r)
	_check(why[0] == "" and not desk.realm().governors.has(0), "solo ungovern")
	var kitted := []
	desk.begin_defence(func(r, k): kitted.append([r, k]))
	_check(kitted[0][0] == "no_raid" and kitted[0][1].is_empty(), "no raid to defend")
	var day := 86400
	now[0] += 2 * day
	desk.refresh(func(): pass)
	var raided := not desk.raid().is_empty()
	while not raided and now[0] < 20 * day:
		now[0] += 6 * HOUR
		desk.refresh(func(): pass)
		raided = not desk.raid().is_empty()
	_check(raided, "a raid is announced and the desk knows it")
	var solo_army := AccountStore.load_saved(ACCOUNT)
	solo_army.realm.army = {"grunt": 10}
	AccountStore.save(solo_army, ACCOUNT)
	desk.refresh(func(): pass)
	if raided:
		var hold0 := desk.realm().hold_of(int(desk.raid().territory))
		desk.begin_defence(func(r, k): kitted.append([r, k]))
		_check(kitted[1][0] == "" and kitted[1][1].territory == desk.raid().territory and kitted[1][1].has("fort"), "solo defence kit")
		var paid := []
		RealmDesk.defender(desk).call(true, {"grunt": 3}, 0)
		_check(desk.raid().is_empty() and desk.realm().hold_of(int(kitted[1][1].territory)) > hold0 - 1 and AccountStore.load_saved(ACCOUNT).realm.army_count(&"grunt") == 7, "defender() settles a won defence once")
		desk.settle_defence(true, {}, func(p): paid.append(p))
		_check(paid[0].is_empty(), "nothing to settle twice")

	# Online step 2: a pretend server.
	var srv := KingdomState.new()
	srv.buildings["keep"] = 2
	srv.treasury = 50000
	srv.goods = {"food": 100, "timber": 100, "stone": 100}
	srv.map.held = [0]
	srv.map.chest_gold[0] = 0
	srv.map.chest_at[0] = 0
	srv.sworn = {"7": [hero]}
	srv.realm_settle(0, R, RealmDesk.CASTLE)
	var asked := []
	var line := RealmDesk.new()
	line.kingdom_code = "KING2"
	line.request = func(op: Dictionary, done: Callable):
		asked.append(op.op)
		var t := int(now[0])
		var reply := {"ok": true, "member": "7"}
		match op.op:
			"realm_upgrade":
				reply["reason"] = srv.realm_upgrade(int(op.territory), str(op.track), "Ann", t, R, RealmDesk.KINGDOM, RealmDesk.CASTLE)
			"realm_govern":
				reply["reason"] = srv.realm_govern(int(op.territory), "7", str(op.code), t, R, RealmDesk.CASTLE)
			"realm_ungovern":
				reply["reason"] = srv.realm_ungovern(int(op.territory), "7", t, R, RealmDesk.CASTLE)
			"realm_defend":
				var k := srv.realm_begin_defence(t, R, RealmDesk.CASTLE)
				if k.is_empty():
					reply = {"ok": false, "error": "no_raid"}
				else:
					reply["kit"] = k
			"realm_settle_defence":
				var p := srv.realm_settle_defence(bool(op.won), op.lost, "Ann", t, R, RealmDesk.KINGDOM, RealmDesk.BATTLES, RealmDesk.CASTLE)
				if p.is_empty():
					reply = {"ok": false, "error": "no_defence"}
				else:
					reply["paid"] = p
					reply["won"] = bool(op.won)
		reply["realm"] = srv.to_dict()
		done.call(reply)
	var res := []
	line.upgrade(0, "fort", func(r): res.append(r))
	line.upgrade(0, "wall", func(r): res.append(r))
	line.govern(0, hero, func(r): res.append(r))
	_check(res == ["", "track", ""] and line.realm().governors.has(0) and line.realm().track_level(0, "fort") == 1, "online upgrade and govern")
	_check(line.sworn_fighters().size() == 1 and line.stores().gold == srv.treasury, "online sworn fighters (by the member the server named) and stores")
	line.ungovern(0, func(r): res.append(r))
	_check(res[3] == "" and not line.realm().governors.has(0), "online ungovern")
	line.begin_defence(func(r, k): res.append([r, k]))
	_check(res[4][0] == "no_raid", "online: no raid, a reason")
	line.settle_defence(true, {}, func(p): res.append(p))
	_check(res[5].is_empty(), "online: nothing to settle")
	var when := 0
	while srv.map.raid.is_empty() and when < 20 * day:
		when += 6 * HOUR
		srv.realm_settle(when, R, RealmDesk.CASTLE)
	now[0] = when
	line.refresh(func(): pass)
	_check(not srv.map.raid.is_empty() and line.raid() == srv.map.raid, "online raid read")
	srv.army = {"grunt": 6}
	line.begin_defence(func(r, k): res.append([r, k]))
	_check(res[6][0] == "" and res[6][1].territory == srv.map.raid.territory, "online defence kit")
	RealmDesk.defender(line).call(false, {"grunt": 2}, 0)
	_check(srv.map.raid.is_empty() and srv.army_count(&"grunt") == 4, "online defender() settles a lost defence once")
	_check(asked == ["realm_upgrade", "realm_upgrade", "realm_govern", "realm_ungovern", "realm_defend", "realm_settle_defence", "realm_map", "realm_defend", "realm_settle_defence"], "the ops asked")

	# current() finds the solo desk when no Kingdom is named.
	var found := RealmDesk.current()
	_check(found != null and not found.is_online(), "current() is solo outside an Online Kingdom")

	if _failures.is_empty():
		print("test_realm_desk: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
