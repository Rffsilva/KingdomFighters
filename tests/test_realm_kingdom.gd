extends SceneTree
## Headless test for the Kingdom's realm (docs/design/realm.md): KingdomState owns a RealmState, saved with it, gold
## collected into the treasury with a "realm" ledger line, the Keep sets the land limit, an attack settles like a siege
## and one left open too long ends as lost. Run with:
##   godot --headless --path . --script res://tests/test_realm_kingdom.gd

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const HOUR := 3600
const DAY := 86400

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

	_test_upgrades()
	_test_governors()
	_test_defence()
	_test_old_saves()

	if _failures.is_empty():
		print("test_realm_kingdom: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _code(name: String) -> String:
	return JSON.stringify({"name": name, "level": 30})


## A Kingdom that holds territory 0 (taken at 0) with a castle, gold and goods.
func _kingdom() -> KingdomState:
	var k := KingdomState.new()
	k.settle(0, C)
	k.buildings["keep"] = 1
	k.treasury = 100000
	k.goods = {"food": 500, "timber": 500, "stone": 500}
	k.map.held = [0]
	k.map.chest_gold[0] = 0
	k.map.chest_at[0] = 0
	k.realm_settle(0, R, C)
	return k


func _test_upgrades() -> void:
	var k := _kingdom()
	_check(k.realm_upgrade(7, "yield", "Ann", 10, R, K, C) == "not_held", "upgrade: not_held")
	_check(k.realm_upgrade(0, "wall", "Ann", 10, R, K, C) == "track", "upgrade: unknown track")
	var gold0 := k.treasury
	_check(k.realm_upgrade(0, "fort", "Ann", 10, R, K, C) == "", "fort 1")
	var cost := R.track_cost("fort", 1)
	_check(k.treasury == gold0 - int(cost.gold) and k.goods_of(&"timber") == 500 - int(cost.timber) and k.goods_of(&"stone") == 500 - int(cost.stone), "gold and goods are paid")
	_check(k.map.track_level(0, "fort") == 1 and k.ledger.back().kind == "spend" and k.map.news.back().kind == "upgraded", "level, ledger line, news")
	_check(k.realm_upgrade(0, "fort", "Ann", 10, R, K, C) == "keep", "Keep 1 caps a track at level 1")
	k.buildings["keep"] = 0
	_check(k.realm_upgrade(0, "garrison", "Ann", 10, R, K, C) == "", "with no Keep a track still reaches level 1")
	k.buildings["keep"] = 5
	for track in ["yield", "fort", "garrison"]:
		for i in 5:
			k.realm_upgrade(0, track, "Ann", 10, R, K, C)
	_check(k.realm_upgrade(0, "yield", "Ann", 10, R, K, C) == "max" and k.map.track_level(0, "yield") == 5, "max level 5")
	var poor := _kingdom()
	poor.treasury = 100
	_check(poor.realm_upgrade(0, "yield", "Ann", 10, R, K, C) == "gold", "upgrade: gold")
	var bare := _kingdom()
	bare.goods = {}
	_check(bare.realm_upgrade(0, "garrison", "Ann", 10, R, K, C) == "goods" and bare.treasury == 100000, "upgrade: goods, nothing paid")
	# Yield: pay and goods. Farmland (0) makes food by the hour from Yield 1, into the stores up to the Storehouse.
	var y := _kingdom()
	y.goods = {"food": 0, "timber": 500, "stone": 500}
	y.realm_upgrade(0, "yield", "Ann", 0, R, K, C)
	var food_before := y.goods_of(&"food")
	var got := y.realm_collect("Ann", 10 * HOUR, R, K, C)
	_check(got == 10 * R.pay_with(0, 1, false), "Yield 1 pays 35 an hour")
	_check(y.goods_of(&"food") == food_before + 10 * int(R.yield_goods(0, 1).food), "goods come into the stores on collect")
	y.realm_settle(10 * DAY, R, C)
	_check(y.goods_of(&"food") <= y.storage_of(&"food", C), "goods stop at the Storehouse")
	# a shrine pays Renown
	var sh := _kingdom()
	sh.map.held = [4]
	sh.map.chest_gold = {4: 0}
	sh.map.chest_at = {4: 0}
	sh.map.hold = {4: 60}
	sh.map.hold_at = {4: 0}
	sh.map.taken_at = {4: 0}
	sh.map.goods_at = {4: 0}
	sh.map.raid_day = 1000000
	sh.realm_upgrade(4, "yield", "Ann", 0, R, K, C)
	var renown0 := sh.renown
	sh.realm_settle(5 * HOUR, R, C)
	_check(sh.renown == renown0 + 5 * int(R.yield_goods(4, 1).renown), "a shrine pays Renown")
	# without a castle config the goods wait
	var w := _kingdom()
	w.realm_upgrade(0, "yield", "Ann", 0, R, K, C)
	w.goods["food"] = 0
	w.realm_settle(4 * HOUR, R)
	_check(w.goods_of(&"food") == 0 and int(w.map.owed.get("food", 0)) > 0, "without a castle the goods wait")
	w.realm_settle(4 * HOUR, R, C)
	_check(w.goods_of(&"food") > 0 and w.map.owed.is_empty(), "and are paid at the next castle settle")


func _test_governors() -> void:
	var k := _kingdom()
	var bran := _code("Bran")
	var cora := _code("Cora")
	k.sworn = {"Ann": [bran, cora], "Bo": []}
	_check(k.realm_govern(9, "Ann", bran, 10, R, C) == "not_held", "govern: not_held")
	_check(k.realm_govern(0, "Ann", _code("Zed"), 10, R, C) == "not_sworn", "only a sworn fighter")
	_check(k.realm_govern(0, "Bo", bran, 10, R, C) == "not_sworn", "sworn under that member")
	_check(k.realm_govern(0, "Ann", bran, 10, R, C) == "", "Bran governs 0")
	_check(k.realm_govern(0, "Ann", cora, 10, R, C) == "taken", "one governor per territory")
	k.map.held.append(1)
	k.map.chest_gold[1] = 0
	k.map.chest_at[1] = 0
	_check(k.realm_govern(1, "Ann", bran, 10, R, C) == "busy", "one territory per fighter")
	_check(k.realm_govern(1, "Ann", cora, 10, R, C) == "", "Cora governs 1")
	_check(k.map.pay_at(0, R) == R.pay_with(0, 0, true), "a governor pays 10% more")
	_check(k.realm_ungovern(0, "Bo", 10, R, C) == "not_yours" and k.realm_ungovern(5, "Ann", 10, R, C) == "not_held", "only the poster sends a governor home")
	_check(k.realm_ungovern(0, "Ann", 10, R, C) == "" and not k.map.governors.has(0) and k.realm_ungovern(0, "Ann", 10, R, C) == "none", "ungovern")
	# the oath withdrawn sends the governor home
	k.unswear("Ann", cora)
	k.realm_settle(20, R, C)
	_check(not k.map.governors.has(1), "an oath withdrawn sends the governor home")
	# a governor comes home when the land is lost
	var l := _kingdom()
	l.sworn = {"Ann": [bran]}
	# territory 1 (threat 2) is more than a governor alone can hold
	l.map.held = [0, 1]
	l.map.chest_gold[1] = 0
	l.map.chest_at[1] = 0
	l.realm_settle(0, R, C)
	l.realm_govern(1, "Ann", bran, 0, R, C)
	l.realm_settle(20 * DAY, R, C)
	_check(not l.map.is_held(1) and not l.map.governors.has(1), "lost land sends the governor home")
	# the save keeps them
	var g := _kingdom()
	g.sworn = {"Ann": [bran]}
	g.realm_govern(0, "Ann", bran, 0, R, C)
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	_check(back.map.governors.has(0) and back.map.governing("Ann", bran) == 0, "governors survive the save")


func _test_defence() -> void:
	var k := _kingdom()
	k.army = {"grunt": 20}
	k.realm_settle(DAY + 17 * HOUR, R, C)
	var raid: Dictionary = k.map.raid
	_check(not raid.is_empty(), "a raid is announced")
	var lands := int(raid.lands_at)
	var kit := k.realm_begin_defence(lands - HOUR, R, C)
	_check(int(kit.threat) == int(raid.threat) and kit.has("race") and kit.has("level") and kit.has("soldiers") and kit.has("fort") and kit.has("garrison") and kit.has("governor"), "the defence kit")
	_check(k.realm_begin_defence(lands - HOUR, R, C).is_empty(), "locked once begun")
	var hold := k.map.hold_of(0)
	var tre := k.treasury
	var paid := k.realm_settle_defence(true, {"grunt": 5}, "Ann", lands - HOUR + 300, R, K, B, C)
	_check(paid.won and int(paid.territory) == 0 and not paid.land_lost, "a played win")
	_check(k.army_count(&"grunt") == 15, "the army's dead leave the army")
	_check(int(paid.spoils) == B.spoils_of(int(raid.threat)) and k.treasury == tre + int(paid.spoils), "spoils like a defence siege")
	_check(k.map.hold_of(0) == hold + 25 and k.map.raid.is_empty(), "Hold +25")
	_check(k.realm_settle_defence(true, {}, "Ann", lands, R, K, B, C).is_empty(), "nothing to settle twice")
	# a played loss
	var l := _kingdom()
	l.army = {"grunt": 20}
	l.realm_settle(DAY + 17 * HOUR, R, C)
	var lr := int(l.map.raid.lands_at)
	l.realm_begin_defence(lr - HOUR, R, C)
	var hold_l := l.map.hold_of(0)
	var tre_l := l.treasury
	var lp := l.realm_settle_defence(false, {"grunt": 8}, "Ann", lr - HOUR + 60, R, K, B, C)
	_check(not lp.won and l.army_count(&"grunt") == 12 and l.treasury == tre_l and l.map.hold_of(0) == hold_l - 34, "a played loss: dead gone, Hold -34, no spoils")
	# begun and not settled: lost after the timeout, and then settling finds nothing
	var t := _kingdom()
	t.army = {"grunt": 20}
	t.realm_settle(DAY + 17 * HOUR, R, C)
	var tl := int(t.map.raid.lands_at)
	t.realm_begin_defence(tl - HOUR, R, C)
	t.realm_settle(tl - HOUR + R.defence_timeout - 1, R, C)
	_check(not t.map.raid.is_empty(), "still on before the timeout")
	t.realm_settle(tl - HOUR + R.defence_timeout, R, C)
	_check(t.map.raid.is_empty() and t.map.news.back().kind == "lost_raid", "a defence not settled in the timeout counts as lost")
	_check(t.realm_settle_defence(true, {}, "Ann", tl, R, K, B, C).is_empty(), "late settle is refused")
	# a week away: three raids can lose the land, walls hold it
	var away := _kingdom()
	away.realm_settle(7 * DAY, R, C)
	_check(not away.map.is_held(0), "a week away, neglected: the edge is gone")
	var kept := _kingdom()
	kept.map.set_track(0, "fort", 4)
	kept.map.set_track(0, "garrison", 4)
	kept.realm_settle(7 * DAY, R, C)
	_check(kept.map.is_held(0), "a week away, built to its neighbours: held")
	var lost_gold := 0
	for e in away.map.news:
		if e.kind == "lost_raid":
			lost_gold += 1
	_check(lost_gold == 3, "three lost raids in the news")


func _test_old_saves() -> void:
	var old := KingdomState.from_dict({"treasury": 9, "map": {"held": [0], "gold": {"0": 5}, "at": {"0": 100}, "attacking": -1, "attack_at": 0, "news": []}})
	_check(old.map.track_level(0, "fort") == 0 and old.map.raid.is_empty() and old.map.governors.is_empty(), "old Kingdom save: no step 2 state")
	old.realm_settle(5 * DAY, R, C)
	_check(old.map.hold_of(0) == 60 and old.map.raid.is_empty(), "old save: Hold at its start, no raid yet")
