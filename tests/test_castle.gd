extends SceneTree
## Headless test for the castle's rules (docs/design/castle.md): the config, goods and production settled in real
## time, building, carts, sworn fighters, hiring with food, the effects for a siege and the save. Run with:
##   godot --headless --path . --script res://tests/test_castle.gd

const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const HOUR := 3600

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_castle_server"

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_settle()
	_test_build()
	_test_carts()
	_test_sworn()
	_test_hire()
	_test_effects()
	_test_save()
	_test_cart_rules()
	_test_server()
	if _failures.is_empty():
		print("test_castle: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## A Kingdom with the Keep and everything else at `level`, a settled clock and plenty of gold.
func _grown(level: int) -> KingdomState:
	var s := KingdomState.new()
	s.settle(1, C)
	for id in CastleConfig.BUILDINGS:
		s.buildings[str(id)] = level
	s.treasury = 1000000
	return s


func _test_config() -> void:
	_check(CastleConfig.GOODS == [&"food", &"timber", &"stone"], "three goods")
	_check(CastleConfig.BUILDINGS.size() == 8, "eight buildings")
	for id in CastleConfig.BUILDINGS:
		_check(C.has_building(id) and C.name_of(id) != str(id), "%s has a name" % id)
		for good in [&"timber", &"stone", &"gold"]:
			for lvl in range(2, 11):
				var a := C.cost_of(id, lvl - 1, good)
				var b := C.cost_of(id, lvl, good)
				_check(b >= a, "%s %s cost does not fall at level %d" % [id, good, lvl])
				if a > 0:
					_check(b > a, "%s %s cost rises at level %d" % [id, good, lvl])
		_check(C.cost_of(id, 1, &"timber") > 0 and C.cost_of(id, 10, &"stone") > 0, "%s costs timber and stone" % id)
		_check(C.cost_of(id, 0, &"timber") == 0 and C.cost_of(id, 11, &"timber") == 0, "%s has no level 0 or 11" % id)
		if id != &"keep":
			_check(C.cost_of(&"keep", 5, &"timber") > C.cost_of(id, 5, &"timber"), "the Keep is dearer than %s" % id)
	for good in CastleConfig.GOODS:
		_check(C.production_at(good, 0) == 0 and C.production_at(good, 1) > 0, "%s is made from level 1" % good)
		for lvl in range(2, 11):
			_check(C.production_at(good, lvl) > C.production_at(good, lvl - 1), "%s production rises at level %d" % [good, lvl])
	for lvl in range(1, 11):
		_check(C.storage_at(lvl) > C.storage_at(lvl - 1), "storage rises at level %d" % lvl)
	_check(C.storage_at(0) >= C.cost_of(&"keep", 1, &"timber"), "a new Kingdom can store its first Keep")
	_check(C.keep_needs(1) == 1 and C.keep_needs(10) == 22, "the Keep's Kingdom levels")
	_check(C.watchtower_archers.size() == 11 and C.archers_at(10) == 6 and C.archers_at(0) == 0, "0 to 6 wall archers")
	# Every level of a building can be stocked: its price fits the storage the level below it allows.
	for lvl in range(1, 11):
		for id in CastleConfig.BUILDINGS:
			for good in [&"timber", &"stone"]:
				_check(C.cost_of(id, lvl, good) <= C.storage_at(maxi(lvl - 1, 0)) or C.cost_of(id, lvl, good) <= C.storage_at(lvl), "%s %d fits the stores" % [id, lvl])


func _test_settle() -> void:
	var s := KingdomState.new()
	s.settle(1000, C)
	_check(s.produced_at == 1000 and s.goods_of(&"timber") == int(C.starting_goods["timber"]), "the first settle grants the starting goods")
	s.buildings["lumber_camp"] = 1
	s.settle(1000 + 5 * HOUR + 1799, C)
	_check(s.goods_of(&"timber") == int(C.starting_goods["timber"]) + 5 * C.production_at(&"timber", 1), "five whole hours")
	_check(s.produced_at == 1000 + 5 * HOUR, "the half hour stays as the remainder")
	s.settle(1000 + 6 * HOUR - 1, C)
	_check(s.goods_of(&"timber") == int(C.starting_goods["timber"]) + 5 * C.production_at(&"timber", 1), "just short of the hour adds nothing")
	s.settle(1000 + 6 * HOUR, C)
	_check(s.goods_of(&"timber") == int(C.starting_goods["timber"]) + 6 * C.production_at(&"timber", 1), "the hour completes with the remainder")
	_check(s.goods_of(&"food") == int(C.starting_goods["food"]), "a good with no producer stays")
	s.settle(500, C)
	_check(s.produced_at == 1000 + 6 * HOUR, "time going backward changes nothing")
	# A year away gives exactly one storage.
	var y := KingdomState.new()
	y.settle(1, C)
	y.goods["timber"] = 0
	y.buildings["lumber_camp"] = 3
	y.settle(1 + 365 * 24 * HOUR, C)
	_check(y.goods_of(&"timber") == C.storage_at(0), "a year away fills the stores to %d, got %d" % [C.storage_at(0), y.goods_of(&"timber")])
	# Stock over the cap is never taken away.
	y.goods["timber"] = C.storage_at(0) + 500
	y.settle(1 + 366 * 24 * HOUR, C)
	_check(y.goods_of(&"timber") == C.storage_at(0) + 500, "stock over the cap stays")
	y.buildings["storehouse"] = 2
	_check(y.storage_of(&"timber", C) == C.storage_at(2) and y.production_of(&"timber", C) == C.production_at(&"timber", 3), "storage and production by level")
	_check(y.production_of(&"food", C) == 0, "no farm, no food")


func _test_build() -> void:
	var s := KingdomState.new()
	s.settle(10, C)
	_check(s.build_problem(&"castle", C, K) != "", "an unknown building is refused")
	_check("Keep" in s.build_problem(&"farm", C, K), "the Keep caps every other building: " + s.build_problem(&"farm", C, K))
	# Keep 1: short of gold first fails on goods or gold with a plain reason.
	var p := s.build_problem(&"keep", C, K)
	_check("gold" in p, "the Keep 1 is short of gold: " + p)
	s.treasury = 500
	s.goods["timber"] = 119
	_check(s.build_problem(&"keep", C, K) == "Short of 1 timber.", "short by exactly one timber")
	s.goods["timber"] = 500
	s.goods["stone"] = 500
	var ledger_before := s.ledger.size()
	_check(s.build("Ann", &"keep", 10, K, C) == "" and s.building_level(&"keep") == 1, "the Keep is built")
	_check(s.goods_of(&"timber") == 500 - C.cost_of(&"keep", 1, &"timber") and s.goods_of(&"stone") == 500 - C.cost_of(&"keep", 1, &"stone"), "it took exactly its timber and stone")
	_check(s.treasury == 500 - C.cost_of(&"keep", 1, &"gold"), "and its gold")
	_check(s.ledger.size() == ledger_before + 1 and s.ledger[-1].kind == KingdomState.SPEND and s.ledger[-1].amount == C.cost_of(&"keep", 1, &"gold") and s.ledger[-1].who == "Ann", "with a ledger line")
	# The Kingdom's level caps the Keep: Keep L needs Kingdom level 1, 2, 3, 5, ... for L = 1, 2, 3, 4.
	s.treasury = 1000000
	s.goods["timber"] = 100000
	s.goods["stone"] = 100000
	_check("Kingdom must reach level 2" in s.build_problem(&"keep", C, K), "Keep 2 needs Kingdom level 2")
	s.renown = K.renown_per_level
	_check(s.build("Ann", &"keep", 10, K, C) == "" and s.building_level(&"keep") == 2, "Kingdom level 2 allows Keep 2")
	_check("Kingdom must reach level 3" in s.build_problem(&"keep", C, K), "Keep 3 needs Kingdom level 3")
	s.renown = 3 * K.renown_per_level
	_check(s.build("Ann", &"keep", 10, K, C) == "" and s.building_level(&"keep") == 3, "Kingdom level 3 allows Keep 3")
	_check("Kingdom must reach level 5" in s.build_problem(&"keep", C, K), "Keep 4 needs Kingdom level 5")
	# The Keep's level caps a farm; a farm can climb to the Keep's level.
	for i in 3:
		_check(s.build("Ann", &"farm", 10, K, C) == "", "farm level %d" % (i + 1))
	_check("Keep must reach level 4" in s.build_problem(&"farm", C, K), "a farm stops at the Keep's level")
	var top := _grown(10)
	_check(top.build_problem(&"farm", C, K) == "It is at its highest level." and top.build_problem(&"keep", C, K) == "It is at its highest level.", "level 10 is the highest")
	# Building settles first.
	var t := KingdomState.new()
	t.settle(0 + 1, C)
	t.buildings["keep"] = 1
	t.buildings["quarry"] = 1
	t.goods["stone"] = 0
	t.treasury = 1000
	t.goods["timber"] = 1000
	t.build("Ann", &"farm", 1 + 10 * HOUR, K, C)
	_check(t.goods_of(&"stone") == 0 + 10 * C.production_at(&"stone", 1) - C.cost_of(&"farm", 1, &"stone") and t.produced_at == 1 + 10 * HOUR, "building settles first: " + str(t.goods_of(&"stone")))
	var free := KingdomState.new()
	free.settle(5, C)
	free.buildings["keep"] = 1
	var before := free.ledger.size()
	_check(free.build("Ann", &"farm", 5, K, C) == "" and free.ledger.size() == before + 1 and free.treasury == 0, "a goldless building still writes its line")


func _test_carts() -> void:
	var s := KingdomState.new()
	s.settle(1, C)
	var room := C.storage_at(0) - s.goods_of(&"stone")
	var got := s.add_goods("Ann", {"stone": room + 400, "food": 10, "timber": -5}, 1, C)
	_check(int(got.get("stone", 0)) == room and s.goods_of(&"stone") == C.storage_at(0), "a cart stores only what fits")
	_check(int(got.get("food", 0)) == 10 and not got.has("timber"), "the rest of the cart and no negative goods")
	var more := s.add_goods("Ann", {"stone": 50}, 1, C)
	_check(more.is_empty(), "a full store takes nothing")
	var u := KingdomState.new()
	u.settle(1, C)
	u.buildings["farm"] = 1
	u.goods["food"] = 0
	u.add_goods("Ann", {"food": 5}, 1 + 3 * HOUR, C)
	_check(u.goods_of(&"food") == 5 + 3 * C.production_at(&"food", 1), "a cart settles first")


func _test_sworn() -> void:
	var s := KingdomState.new()
	var ann_a := CharacterSheet.new()
	ann_a.name = "Ann"
	ann_a.level = 12
	var old_code := ann_a.to_code()
	s.swear("Ann", "other", 12, C)
	s.swear("Ann", old_code, 12, C)
	ann_a.level = 14
	_check(s.refresh_sworn("Ann", ann_a.to_code()) and s.sworn_of("Ann") == ["other", ann_a.to_code()], "a refresh renews the oath in its place")
	_check(not s.refresh_sworn("Ann", ann_a.to_code()) and not s.refresh_sworn("Bob", ann_a.to_code()), "...nothing to do when current or not sworn")
	s = KingdomState.new()
	_check(s.swear("Ann", "c1", C.sworn_min_level - 1, C) == "level" and s.sworn_of("Ann").is_empty(), "too low a level")
	_check(s.swear("Ann", "c1", 10, C) == "" and s.swear("Ann", "c1", 10, C) == "already", "swear once")
	_check(s.swear("Ann", "c2", 30, C) == "" and s.swear("Ann", "c3", 30, C) == "limit", "two a member")
	_check(s.swear("Bob", "c3", 30, C) == "" and s.sworn_of("Bob") == ["c3"], "another member has their own two")
	_check(s.unswear("Ann", "c1") and not s.unswear("Ann", "c1") and s.sworn_of("Ann") == ["c2"], "unswear")
	_check(s.swear("Ann", "c3", 30, C) == "", "a place frees up")
	var copy := s.sworn_of("Ann")
	copy.append("x")
	_check(s.sworn_of("Ann").size() == 2, "sworn_of hands out a copy")


func _test_hire() -> void:
	var s := KingdomState.new()
	s.treasury = 100000
	_check(s.hire_problem(&"grunt", 2, B) == "" and s.hire_problem(&"grunt", 2, B, C) == "food", "food needed only when a castle is passed")
	_check(s.hire("Ann", &"grunt", 2, 5, K, B) == "" and s.army_count(&"grunt") == 2 and s.goods.is_empty(), "the old call hires as before")
	s.settle(10, C)
	s.goods["food"] = 9
	_check(s.hire("Ann", &"grunt", 2, 10, K, B, C) == "food" and s.army_count(&"grunt") == 2, "9 food is short for two grunts")
	_check(s.hire("Ann", &"grunt", 1, 10, K, B, C) == "" and s.goods_of(&"food") == 9 - C.food_of(&"grunt"), "one grunt costs its food")
	var gold := s.treasury
	s.goods["food"] = 1000
	s.hire("Ann", &"elite", 1, 10, K, B, C)
	_check(s.goods_of(&"food") == 1000 - C.food_of(&"elite") and s.treasury == gold - B.price_of(&"elite"), "an elite costs food and gold")
	_check(C.food_of(&"grunt") == 5 and C.food_of(&"archer") == 8 and C.food_of(&"champion") == 20 and C.food_of(&"elite") == 60, "the food prices")


func _test_effects() -> void:
	var none := KingdomState.new()
	_check(CastleEffects.gate_percent(none, C) == 100 and CastleEffects.soldier_level_bonus(none, C) == 0 and CastleEffects.hire_gold_percent(none, C) == 100 and CastleEffects.wall_archers(none, C) == 0, "no buildings, no effects")
	var five := _grown(5)
	_check(CastleEffects.gate_percent(five, C) == 140 and CastleEffects.soldier_level_bonus(five, C) == 2, "walls and barracks at 5")
	_check(CastleEffects.hire_gold_percent(five, C) == 85 and CastleEffects.wall_archers(five, C) == 3, "price and archers at 5")
	var ten := _grown(10)
	_check(CastleEffects.gate_percent(ten, C) == 180 and CastleEffects.soldier_level_bonus(ten, C) == 5, "walls and barracks at 10")
	_check(CastleEffects.hire_gold_percent(ten, C) == 70 and CastleEffects.wall_archers(ten, C) == 6, "price and archers at 10")


func _test_save() -> void:
	var s := _grown(4)
	s.buildings["farm"] = 2
	s.goods["food"] = 77
	s.swear("Ann", "code-a", 30, C)
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.produced_at == s.produced_at and back.goods_of(&"food") == 77 and back.building_level(&"farm") == 2 and back.building_level(&"keep") == 4, "goods and buildings round trip")
	_check(back.sworn_of("Ann") == ["code-a"], "the roll round trips")
	var old := KingdomState.from_dict({"treasury": 5, "renown": 7, "ledger": [], "claimed": {}})
	_check(old.treasury == 5 and old.goods.is_empty() and old.buildings.is_empty() and old.produced_at == 0 and old.sworn.is_empty(), "an old save loads with defaults")
	old.settle(100, C)
	_check(old.goods_of(&"food") == int(C.starting_goods["food"]), "and gets the starting goods on its first settle")
	_check(KingdomState.new().to_dict().keys().size() == 4, "a fresh Kingdom saves no castle keys")
	var junk := KingdomState.from_dict({"buildings": {"keep": 99, "moat": 3}, "goods": {"food": -4}})
	_check(junk.building_level(&"keep") == 10 and not junk.buildings.has("moat") and junk.goods_of(&"food") == 0, "junk is clamped")


# --- C2: carts, the dues and the server ---

func _test_cart_rules() -> void:
	var small := C.cart_for(5, 1)
	var big := C.cart_for(5, 4)
	_check(int(big.get("timber", 0)) > int(small.get("timber", 0)) and int(small.get("food", 0)) > 0, "a deeper chest carries more")
	_check(int(C.cart_for(20, 2).get("stone", 0)) > int(C.cart_for(5, 2).get("stone", 0)), "higher monsters carry more")
	_check(int(C.clamp_cart({"food": 99999, "bogus": 5}).get("food", 0)) == int(C.cart_cap["food"]) and not C.clamp_cart({"bogus": 5}).has("bogus"), "a claim is clamped")
	var loot := ChestLoot.new()
	loot.cart = {"food": 10}
	var entries: Array[Dictionary] = [{"loot": loot}, {"loot": loot}]
	_check(int(KingdomDues.cart_of(entries).get("food", 0)) == 20, "the dues add the waiting carts")
	var acc := AccountChest.new()
	var stored := KingdomDues.pay_cart_local(acc, {"food": 20}, 1000)
	_check(int(stored.get("food", 0)) == 20 and acc.realm.goods_of(&"food") == int(C.starting_goods["food"]) + 20, "a cart is paid to the device's Kingdom")
	var b := KingdomState.new()
	_check(b.hire_price(&"grunt", B, C) == B.price_of(&"grunt") and b.hire_price(&"grunt", B) == B.price_of(&"grunt"), "no Barracks, no discount")
	b.buildings["barracks"] = 10
	_check(b.hire_price(&"grunt", B, C) == B.price_of(&"grunt") * 70 / 100, "the Barracks cut the price")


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
	var now := [100000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	var first := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm)
	_check(first.goods_of(&"food") == int(C.starting_goods["food"]) and first.produced_at == 100000, "realm_get settles the starting goods")
	_check(_ask({"op": "realm_build", "token": bob.token, "kingdom": code, "building": "keep"}).get("error") != "not_admin", "a member may order a building (only the treasury stops it)")
	_check(_ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "keep"}).get("error") == "cannot_build", "the Keep needs gold the treasury lacks")
	var held := _ask({"op": "vault_get", "token": ann.token})
	var chest: Dictionary = held.chest
	chest["gold"] = 5000
	_ask({"op": "vault_put", "token": ann.token, "rev": held.rev, "roster": held.roster, "chest": chest})
	_ask({"op": "realm_give", "token": ann.token, "kingdom": code, "amount": 3000})
	_check(_ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "farm"}).get("error") == "cannot_build", "the Keep comes first")
	var keep := _ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "keep"})
	_check(keep.get("ok", false) and KingdomState.from_dict(keep.realm).building_level(&"keep") == 1, "an admin builds the Keep")
	_ask({"op": "realm_cart", "token": ann.token, "kingdom": code, "cart": {"timber": 300, "stone": 200}})
	var farm := _ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "farm"})
	_check(farm.get("ok", false) and KingdomState.from_dict(farm.realm).building_level(&"farm") == 1, "...then the farm")
	now[0] += 3 * 3600
	var later := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
	_check(later.goods_of(&"food") > KingdomState.from_dict(farm.realm).goods_of(&"food"), "the server's clock grows the food while away")
	var cart := _ask({"op": "realm_cart", "token": bob.token, "kingdom": code, "cart": {"timber": 999999, "bogus": 4}})
	_check(cart.get("ok", false) and int(cart.stored.get("timber", 0)) > 0 and int(cart.stored.timber) <= int(C.cart_cap["timber"]) and not cart.stored.has("bogus"), "a cart is clamped and stored")
	_check(_ask({"op": "realm_cart", "token": bob.token, "kingdom": code, "cart": {}}).get("error") == "invalid", "an empty cart is invalid")
	var sheet := CharacterSheet.new()
	sheet.name = "Hero"
	sheet.level = 12
	var oath := sheet.to_code()
	_check(_ask({"op": "realm_swear", "token": bob.token, "kingdom": code, "code": oath}).get("ok", false), "a member swears a fighter")
	_check(_ask({"op": "realm_swear", "token": bob.token, "kingdom": code, "code": oath}).get("error") == "already", "...once")
	_check(KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).sworn_of(str(bob.account.id)).size() == 1, "the roll is kept by member")
	sheet.level = 15
	var fresh := sheet.to_code()
	_check(_ask({"op": "realm_swear", "token": bob.token, "kingdom": code, "code": fresh, "refresh": true}).get("ok", false), "a refresh renews the oath")
	_check(KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).sworn_of(str(bob.account.id)) == [fresh], "...with the current code, in its place")
	var stranger := CharacterSheet.new()
	stranger.name = "Nobody"
	stranger.level = 12
	_check(_ask({"op": "realm_swear", "token": bob.token, "kingdom": code, "code": stranger.to_code(), "refresh": true}).get("error") == "not_sworn", "a fighter not sworn is not taken in by a refresh")
	oath = fresh
	_check(_ask({"op": "realm_unswear", "token": bob.token, "kingdom": code, "code": oath}).get("ok", false), "...and unsworn")
	var young := CharacterSheet.new()
	young.level = 3
	_check(_ask({"op": "realm_swear", "token": bob.token, "kingdom": code, "code": young.to_code()}).get("error") == "level", "below level 10 is refused")
	var before := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).goods_of(&"food")
	var fed := _ask({"op": "realm_hire", "token": ann.token, "kingdom": code, "kind": "grunt", "count": 1})
	_check(fed.get("ok", false) and KingdomState.from_dict(fed.realm).goods_of(&"food") == before - C.food_of(&"grunt"), "hiring spends food")
