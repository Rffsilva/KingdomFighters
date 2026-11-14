extends SceneTree
## Headless test for the realm's server ops (docs/design/realm.md): realm_map, realm_collect, realm_attack,
## realm_settle_attack, shared by the Kingdom's members, saved and reloaded. Run with:
##   godot --headless --path . --script res://tests/test_realm_server.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const DIR := "user://test_realm_server"
const HOUR := 3600

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var now := [100000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword", "invite": _ask({"op": "make_access", "token": ann.token}).token})
	var outsider := _ask({"op": "register", "email": "c@x.com", "name": "Cy", "password": "longpassword", "invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Realmtest"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	var realm := _state.realm(code)
	realm.buildings["keep"] = 1

	_check(_ask({"op": "realm_map", "token": outsider.token, "kingdom": code}).get("error") == "forbidden", "a stranger is refused")
	var map := _ask({"op": "realm_map", "token": bob.token, "kingdom": code})
	_check(map.get("ok", false) and map.map.held == [], "a member reads the map")

	_check(_ask({"op": "realm_attack", "token": bob.token, "kingdom": code, "territory": 9}).get("error") == "not_adjacent", "not adjacent refused")
	var go := _ask({"op": "realm_attack", "token": bob.token, "kingdom": code, "territory": 0})
	_check(go.get("ok", false) and go.kit.race == R.race_of(0) and go.kit.threat == R.threat_of(0) and go.kit.leaders == [], "attack answers the defender kit")
	_check(go.kit.level == R.defender_kit(0).level and go.kit.soldiers > 0, "kit level and garrison by threat")
	_check(_ask({"op": "realm_attack", "token": ann.token, "kingdom": code, "territory": 4}).get("error") == "attacking", "the other member is locked out")
	realm.army = {"grunt": 10}
	now[0] += 120
	var done := _ask({"op": "realm_settle_attack", "token": ann.token, "kingdom": code, "won": true, "lost": {"grunt": 3}})
	_check(done.get("ok", false) and done.won and done.realm.map.held == [0] and realm.army_count(&"grunt") == 7, "a win takes the land and loses soldiers")
	_check(int(done.paid.spoils) > 0 and realm.treasury >= int(done.paid.spoils), "spoils reach the treasury")
	_check(_ask({"op": "realm_settle_attack", "token": ann.token, "kingdom": code, "won": true}).get("error") == "no_attack", "nothing left to settle")

	var before := realm.treasury
	now[0] += 3 * HOUR
	var got := _ask({"op": "realm_collect", "token": bob.token, "kingdom": code})
	_check(int(got.gold) == 3 * R.pay_of(0) and realm.treasury == before + int(got.gold), "collect pays the treasury")
	_check(realm.ledger.back().kind == "realm", "a ledger line")

	# Too fast a win counts as a loss; an attack left open ends as lost.
	_ask({"op": "realm_attack", "token": ann.token, "kingdom": code, "territory": 1})
	var quick := _ask({"op": "realm_settle_attack", "token": ann.token, "kingdom": code, "won": true})
	_check(quick.won == false and not realm.map.is_held(1), "a win under the minimum time is a loss")
	_ask({"op": "realm_attack", "token": ann.token, "kingdom": code, "territory": 1})
	now[0] += R.attack_timeout + 1
	var after := _ask({"op": "realm_map", "token": bob.token, "kingdom": code})
	_check(after.map.attacking == -1, "left open, the attack ends as lost")

	# Step 2: upgrade, govern, defend, settle the defence.
	var hero := JSON.stringify({"name": "Bran", "level": 30})
	var bob_id := str(_state.accounts.accounts.keys()[1])
	realm.sworn = {bob_id: [hero]}
	realm.treasury = 100000
	realm.goods = {"food": 500, "timber": 500, "stone": 500}
	realm.buildings["keep"] = 2
	_check(_ask({"op": "realm_upgrade", "token": outsider.token, "kingdom": code, "territory": 0, "track": "fort"}).get("error") == "forbidden", "a stranger cannot upgrade")
	var up := _ask({"op": "realm_upgrade", "token": bob.token, "kingdom": code, "territory": 0, "track": "fort"})
	_check(up.get("ok", false) and up.reason == "" and realm.map.track_level(0, "fort") == 1, "a member upgrades")
	_check(realm.map.track_level(0, "fort") == 1 and realm.treasury == 100000 - int(R.track_cost("fort", 1).gold), "the fort is paid")
	_check(_ask({"op": "realm_upgrade", "token": bob.token, "kingdom": code, "territory": 0, "track": "wall"}).reason == "track", "unknown track refused with a reason")
	_check(_ask({"op": "realm_upgrade", "token": bob.token, "kingdom": code, "territory": 30, "track": "fort"}).reason == "not_held", "not held refused")
	realm.map.set_track(0, "fort", 2)
	_check(_ask({"op": "realm_upgrade", "token": bob.token, "kingdom": code, "territory": 0, "track": "fort"}).reason == "keep", "Keep 2 caps the fort at 2")
	# Yield goods reach the stores on any realm op.
	realm.goods["food"] = 0
	var food0 := realm.goods_of(&"food")
	_ask({"op": "realm_upgrade", "token": bob.token, "kingdom": code, "territory": 0, "track": "yield"})
	now[0] += 5 * HOUR
	_ask({"op": "realm_ungovern", "token": bob.token, "kingdom": code, "territory": 0})
	_check(realm.goods_of(&"food") > food0, "Yield goods reach the stores")
	_check(_ask({"op": "realm_govern", "token": bob.token, "kingdom": code, "territory": 0, "code": "{}"}).reason == "not_sworn", "govern: not sworn")
	var gov := _ask({"op": "realm_govern", "token": bob.token, "kingdom": code, "territory": 0, "code": hero})
	_check(gov.reason == "" and realm.map.governors.has(0), "a sworn fighter governs")
	_check(_ask({"op": "realm_govern", "token": bob.token, "kingdom": code, "territory": 0, "code": hero}).reason == "taken", "one governor")
	_check(_ask({"op": "realm_ungovern", "token": ann.token, "kingdom": code, "territory": 0}).reason == "not_yours", "only the poster sends home")
	_check(_ask({"op": "realm_ungovern", "token": bob.token, "kingdom": code, "territory": 0}).reason == "" and not realm.map.governors.has(0), "ungovern")
	# A raid in the air: begin it, settle it once.
	_check(_ask({"op": "realm_defend", "token": bob.token, "kingdom": code}).get("error") == "no_raid", "no raid, no defence")
	_check(_ask({"op": "realm_settle_defence", "token": bob.token, "kingdom": code, "won": true}).get("error") == "no_defence", "no defence to settle")
	realm.army = {"grunt": 10}
	var raided := false
	for step in 40:
		now[0] += HOUR
		_ask({"op": "realm_map", "token": bob.token, "kingdom": code})
		if not realm.map.raid.is_empty():
			raided = true
			break
	_check(raided, "a raid is announced in time")
	if raided:
		var hold := realm.map.hold_of(int(realm.map.raid.territory))
		var defend := _ask({"op": "realm_defend", "token": bob.token, "kingdom": code})
		_check(defend.get("ok", false) and defend.kit.has("fort") and defend.kit.has("governor") and defend.kit.territory == int(realm.map.raid.territory), "the defence answers its kit")
		_check(_ask({"op": "realm_defend", "token": ann.token, "kingdom": code}).get("error") == "no_raid", "locked once begun")
		var early := _ask({"op": "realm_settle_defence", "token": bob.token, "kingdom": code, "won": true, "lost": {"grunt": 2}})
		_check(early.get("ok", false) and early.won == false and realm.army_count(&"grunt") == 8, "a win under the minimum time is a loss")
		_check(realm.map.raid.is_empty() and realm.map.hold_of(int(early.paid.territory)) < hold, "the raid is lost")
		_check(_ask({"op": "realm_settle_defence", "token": bob.token, "kingdom": code, "won": true}).get("error") == "no_defence", "settled once")
		# a played win after the minimum time
		var nxt := false
		for step in 40:
			now[0] += HOUR
			_ask({"op": "realm_map", "token": bob.token, "kingdom": code})
			if not realm.map.raid.is_empty():
				nxt = true
				break
		if nxt:
			var tre := realm.treasury
			_ask({"op": "realm_defend", "token": bob.token, "kingdom": code})
			now[0] += 120
			var win := _ask({"op": "realm_settle_defence", "token": ann.token, "kingdom": code, "won": true, "lost": {}})
			_check(win.get("ok", false) and win.won and int(win.paid.spoils) > 0 and realm.treasury == tre + int(win.paid.spoils), "a played win pays spoils")

	var reloaded := ServerState.new(SaveStore.new(DIR), rules)
	_check(reloaded.realm(code).map.held == [0], "the realm is saved")

	if _failures.is_empty():
		print("test_realm_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
