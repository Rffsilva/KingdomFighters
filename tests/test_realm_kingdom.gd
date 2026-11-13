extends SceneTree
## Headless test for the Kingdom's realm (docs/design/realm.md): KingdomState owns a RealmState, saved with it, gold
## collected into the treasury with a "realm" ledger line, the Keep sets the land limit, an attack settles like a siege
## and one left open too long ends as lost. Run with:
##   godot --headless --path . --script res://tests/test_realm_kingdom.gd

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const HOUR := 3600

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	var old := KingdomState.from_dict({"treasury": 5, "renown": 3})
	_check(old.map.held.is_empty() and old.map.attacking == -1, "an old save loads with an empty realm")
	_check(not old.to_dict().has("map"), "an empty realm is not written")

	var k := KingdomState.new()
	_check(k.keep_level() == 0, "no Keep yet")
	k.buildings["keep"] = 1
	_check(k.keep_level() == 1, "the Keep's level comes from the castle")
	_check(k.realm_begin_attack(0, 100, R) == "", "begin an attack")
	_check(k.realm_begin_attack(4, 100, R) == "attacking", "one attack at a time")
	k.army = {"grunt": 10}
	var paid := k.realm_settle_attack(true, {"grunt": 4}, "Ann", 200, R, K, B)
	_check(paid.get("territory", -1) == 0 and k.map.is_held(0) and k.army_count(&"grunt") == 6, "a win takes land and loses soldiers")
	_check(int(paid.spoils) == B.spoils_of(R.threat_of(0)) and k.treasury == int(paid.spoils), "spoils paid like a siege")
	_check(k.realm_settle_attack(true, {}, "Ann", 200, R, K, B).is_empty(), "no attack, no settle")

	var before := k.treasury
	_check(k.realm_collect("Ann", 200 + HOUR * 2, R, K) == 2 * R.pay_of(0), "collect two hours of pay")
	_check(k.treasury == before + 2 * R.pay_of(0), "gold in the treasury")
	var last: Dictionary = k.ledger.back()
	_check(last.kind == "realm" and last.amount == 2 * R.pay_of(0), "ledger line of kind realm")
	_check(k.realm_collect("Ann", 200 + HOUR * 2, R, K) == 0, "nothing more to collect")

	var again := KingdomState.from_dict(k.to_dict())
	_check(again.map.held == [0] and again.map.is_held(0), "the realm saves and loads")

	# The land limit follows the Keep: 3 at Keep 1.
	_check(k.realm_begin_attack(1, 300, R) == "", "second land")
	k.realm_settle_attack(true, {}, "Ann", 300, R, K, B)
	_check(k.realm_begin_attack(2, 300, R) == "", "third land at Keep 1")
	k.realm_settle_attack(true, {}, "Ann", 300, R, K, B)
	_check(k.map.held_count() == 3, "three held")
	_check(k.realm_begin_attack(3, 300, R) == "limit", "limit at Keep 1")
	k.buildings["keep"] = 2
	_check(k.realm_begin_attack(3, 300, R) == "", "Keep 2 allows a fourth")

	# A loss costs repairs and leaves the land; an unsettled attack ends as lost after the timeout.
	var held := k.map.held_count()
	k.realm_settle_attack(false, {}, "Ann", 400, R, K, B)
	_check(k.map.held_count() == held and k.map.attacking == -1, "a loss leaves the land")
	k.realm_begin_attack(3, 1000, R)
	k.realm_settle(1000 + R.attack_timeout - 1, R)
	_check(k.map.attacking == 3, "still on before the timeout")
	k.realm_settle(1000 + R.attack_timeout, R)
	_check(k.map.attacking == -1 and not k.map.is_held(3), "ended as lost after 30 minutes")

	var kit := R.defender_kit(17)
	_check(kit.race == R.race_of(17) and kit.threat == 5 and kit.leaders == [] and kit.level > R.defender_kit(0).level, "the defender kit by threat")

	if _failures.is_empty():
		print("test_realm_kingdom: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)
