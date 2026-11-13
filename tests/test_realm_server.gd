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

	var reloaded := ServerState.new(SaveStore.new(DIR), rules)
	_check(reloaded.realm(code).map.held == [0], "the realm is saved")

	if _failures.is_empty():
		print("test_realm_server: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
