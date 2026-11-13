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
