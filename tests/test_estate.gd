extends SceneTree
## Headless test for castle management part 3, the estate (docs/design/castle-management.md): six plots opening by Keep
## level, eight outbuildings of five levels, the 2L rule, costs and refunds, every effect through CastleEffects (production,
## storage, carts, order time, the Market, the Infirmary and its cap), the server's ops. Run with:
##   godot --headless --path . --script res://tests/test_estate.gd

const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_estate_server"
const T0 := 1000

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_plots()
	_test_levels()
	_test_clear()
	_test_effects()
	_test_market()
	_test_infirmary()
	_test_server()
	if _failures.is_empty():
		print("test_estate: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _rich(keep: int) -> KingdomState:
	var s := KingdomState.new()
	s.settle(T0, C)
	s.renown = 1 << 40
	s.treasury = 1 << 40
	for id in CastleConfig.BUILDINGS:
		s.buildings[str(id)] = keep
	for good in CastleConfig.GOODS:
		s.goods[str(good)] = 1 << 28
	return s


func _test_config() -> void:
	_check(CastleConfig.OUTBUILDINGS.size() == 8 and C.plots() == 6, "eight outbuildings, six plots")
	for id in CastleConfig.OUTBUILDINGS:
		_check(C.has_outbuilding(id) and C.out_name(id) != str(id), "%s has a name" % id)
	_check(C.out_cost(1, &"gold") == 500 and C.out_cost(5, &"gold") == 25000, "gold 500 to 25000")
	_check(C.out_cost(1, &"timber") == 111 and C.out_cost(1, &"stone") == 74, "level 1 costs a level 2 producer")
	_check(C.out_cost(5, &"timber") == 15230 and C.out_cost(5, &"stone") == 10153, "level 5 costs a level 10 producer")
	_check(C.swap_rate(1) == {"give": 2, "get": 1} and C.swap_rate(5) == {"give": 5, "get": 4}, "Market 2 for 1 to 5 for 4")
	_check(C.out_percent_per_level(&"mill") == 10 and C.out_percent_per_level(&"granary") == 15 and C.out_percent_per_level(&"workshop") == 8, "per level numbers")


func _test_plots() -> void:
	var s := _rich(1)
	_check(s.estate_build("a", 0, &"mill", T0, K, C) != "", "plot 1 needs Keep 2")
	s.buildings["keep"] = 2
	_check(s.estate_build("a", 0, &"mill", T0, K, C) == "" and s.estate_level(&"mill") == 1, "Mill at Keep 2, level 1 at once")
	_check(s.estate_build("a", 1, &"sawmill", T0, K, C) != "", "plot 2 needs Keep 3")
	s.buildings["keep"] = 3
	_check(s.estate_build("a", 0, &"sawmill", T0, K, C) != "", "a plot holds one building")
	_check(s.estate_build("a", 1, &"mill", T0, K, C) != "", "no second Mill")
	_check(s.estate_build("a", 1, &"sawmill", T0, K, C) == "", "Sawmill on plot 2")
	var open := 0
	for k in 6:
		s.buildings["keep"] = 10
		if s.estate_problem(k, &"stonemason", C, K) == "" or s.estate_at(k).is_empty() == false:
			open += 1
	_check(open >= 5, "the plots open by Keep")
	_check(C.plot_needs(2) == 4 and C.plot_needs(3) == 6 and C.plot_needs(4) == 8, "plots at Keep 4, 6, 8")


func _test_levels() -> void:
	var s := _rich(3)
	s.estate_build("a", 0, &"mill", T0, K, C)
	# Level 2 needs Keep 4 and takes 30 minutes.
	_check(s.estate_build("a", 0, &"mill", T0, K, C) != "", "Mill 2 needs Keep 4")
	s.buildings["keep"] = 4
	_check(s.estate_build("a", 0, &"mill", T0, K, C) == "" and s.estate_level(&"mill") == 1 and s.orders.size() == 1, "Mill 2 is an order")
	_check(int(s.orders[0].end) - T0 == 1800, "30 minutes")
	s.settle(T0 + 1800, C)
	_check(s.estate_level(&"mill") == 2, "Mill is level 2 after the time")
	s.buildings["keep"] = 6
	var gold: int = s.treasury
	s.estate_build("a", 0, &"mill", T0 + 1800, K, C)
	_check(gold - s.treasury == 4000, "Mill 3 costs 4000 gold")
	s.buildings["keep"] = 10
	s.settle(T0 + 1800 + 7200, C)
	for i in 2:
		s.estate_build("a", 0, &"mill", T0 + 9000, K, C)
	s.settle(T0 + 9000 + 6 * 3600 + 12 * 3600, C)
	_check(s.estate_level(&"mill") == 5, "Mill reaches 5")
	_check(s.estate_build("a", 0, &"mill", T0 + 99999, K, C) == "It is at its highest level.", "no level 6")


func _test_clear() -> void:
	var s := _rich(10)
	s.estate = [{"id": "stables", "level": 3}, {}, {}, {}, {}, {}]
	s.goods["timber"] = 0
	var expect := (C.out_cost(1, &"timber") + C.out_cost(2, &"timber") + C.out_cost(3, &"timber")) / 2
	_check(s.estate_clear(0, T0, C) == "" and s.estate_at(0).is_empty(), "the plot is cleared")
	_check(s.goods_of(&"timber") == mini(expect, s.storage_of(&"timber", C)), "half its timber comes back")
	_check(s.estate_clear(0, T0, C) == "empty", "an empty plot")
	s.estate = [{"id": "stables", "level": 1}, {}, {}, {}, {}, {}]
	s.estate_build("a", 0, &"stables", T0, K, C)
	_check(s.estate_clear(0, T0, C) == "busy", "not while an order is on it")


func _test_effects() -> void:
	var s := _rich(10)
	s.buildings["farm"] = 5
	s.buildings["storehouse"] = 5
	var food: int = s.production_of(&"food", C)
	var room: int = s.storage_of(&"food", C)
	s.estate = [{"id": "mill", "level": 5}, {"id": "granary", "level": 5}, {"id": "stables", "level": 2}, {"id": "workshop", "level": 5}, {}, {}]
	_check(s.production_of(&"food", C) == food * 150 / 100, "Mill level 5 is +50 percent Food")
	_check(s.production_of(&"timber", C) == C.production_at(&"timber", s.building_level(&"lumber_camp")), "other goods untouched")
	_check(s.storage_of(&"food", C) == room * 175 / 100, "Granary level 5 is +75 percent room")
	_check(CastleEffects.cart_percent(s, C) == 20 and CastleEffects.order_time_less_percent(s, C) == 40, "Stables and Workshop")
	s.goods["timber"] = 0
	var stored := s.add_cart("a", {"timber": 100}, 1, T0, C)
	_check(int(stored.get("timber", 0)) == 120, "Stables add 20 percent to a cart")
	_check(s.estate_level(&"sawmill") == 0 and CastleEffects.production_percent(s, &"timber", C) == 0, "no Sawmill, no bonus")


func _test_market() -> void:
	var s := _rich(10)
	_check(s.swap(&"food", &"stone", 1, T0, C) == "market", "no Market, no swap")
	s.estate = [{"id": "market", "level": 1}, {}, {}, {}, {}, {}]
	s.goods["food"] = 100
	s.goods["stone"] = 0
	_check(s.swap(&"food", &"stone", 1, T0, C) == "" and s.goods_of(&"food") == 80 and s.goods_of(&"stone") == 10, "2 for 1 at level 1 (a batch of ten)")
	_check(s.swap(&"food", &"food", 1, T0, C) == "unknown", "same good")
	_check(s.swap(&"food", &"stone", 50, T0, C) == "short", "not enough")
	s.goods["stone"] = s.storage_of(&"stone", C)
	_check(s.swap(&"food", &"stone", 1, T0, C) == "full", "no room")
	s.estate = [{"id": "market", "level": 5}, {}, {}, {}, {}, {}]
	s.goods["stone"] = 0
	s.goods["food"] = 100
	s.swap(&"food", &"stone", 1, T0, C)
	_check(s.goods_of(&"food") == 50 and s.goods_of(&"stone") == 40, "5 for 4 at level 5")


func _test_infirmary() -> void:
	var s := _rich(10)
	s.army = {"grunt": 100}
	s.estate = [{"id": "infirmary", "level": 5}, {}, {}, {}, {}, {}]
	var paid := s.apply_battle({"won": true, "threat": 1, "lost": {"grunt": 20}}, "a", T0, K, B, {})
	_check(int(paid.returned.get("grunt", 0)) == 10, "the Infirmary at 5 brings half back")
	var lost := s.apply_battle({"won": false, "threat": 1, "lost": {"grunt": 10}}, "a", T0, K, B, {})
	_check(lost.returned.is_empty(), "nobody returns from a lost siege")
	_check(CastleEffects.fallen_back_percent(s, C, 40) == 50, "capped at 50 percent with the tree")
	s.estate = [{"id": "infirmary", "level": 2}, {}, {}, {}, {}, {}]
	_check(CastleEffects.fallen_back_percent(s, C, 15) == 35, "the Infirmary adds to the tree")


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
	# Make the Kingdom rich on the server's own copy (the test is the server).
	var k := _state.realm(code)
	k.settle(now[0], C)
	k.renown = 1 << 40
	k.treasury = 1 << 30
	k.buildings = {"keep": 3, "farm": 3, "lumber_camp": 3, "quarry": 3, "storehouse": 3}
	for good in CastleConfig.GOODS:
		k.goods[str(good)] = 100000
	_check(_ask({"op": "realm_estate_build", "token": bob.token, "kingdom": code, "plot": 0, "building": "mill"}).get("error") == "not_admin", "a member may not build on the estate")
	_check(_ask({"op": "realm_estate_build", "token": ann.token, "kingdom": code, "plot": 0, "building": "mill"}).get("ok", false), "an admin builds a Mill")
	_check(_ask({"op": "realm_estate_build", "token": ann.token, "kingdom": code, "plot": 3, "building": "mill"}).get("error") == "cannot_build", "a closed plot is refused")
	var keep := _ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "keep"})
	_check(keep.get("ok", false) and KingdomState.from_dict(keep.realm).orders.size() == 1, "Keep 4 is an order on the server")
	_check(KingdomState.from_dict(keep.realm).building_level(&"keep") == 3, "...not built yet")
	_check(_ask({"op": "realm_order_cancel", "token": bob.token, "kingdom": code, "index": 0}).get("error") == "not_admin", "a member may not call off")
	var cart := _ask({"op": "realm_cart", "token": bob.token, "kingdom": code, "cart": {"timber": 10}, "depth": 100})
	_check(cart.get("ok", false), "a member's cart is stored")
	var after := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm)
	_check(after.building_level(&"keep") == 4 and after.orders.is_empty(), "the cart's depth finished the order (the claim is clamped, not trusted)")
	now[0] += 3600
	var farm := _ask({"op": "realm_build", "token": ann.token, "kingdom": code, "building": "farm"})
	_check(farm.get("ok", false) and KingdomState.from_dict(farm.realm).orders.size() == 1, "farm 4 is ordered")
	_check(_ask({"op": "realm_order_cancel", "token": ann.token, "kingdom": code, "index": 0}).get("ok", false), "an admin calls it off")
	_check(_ask({"op": "realm_order_cancel", "token": ann.token, "kingdom": code, "index": 0}).get("error") == "invalid", "...once")
	_check(_ask({"op": "realm_swap", "token": ann.token, "kingdom": code, "from": "food", "to": "stone", "times": 1}).get("error") == "market", "no Market, no swap")
	_check(_ask({"op": "realm_estate_clear", "token": ann.token, "kingdom": code, "plot": 0}).get("ok", false), "an admin clears a plot")
	_check(_ask({"op": "realm_estate_clear", "token": ann.token, "kingdom": code, "plot": 0}).get("error") == "empty", "...once")
	# Age 2 now: the server's clock settles orders while everyone is away.
	var t := _state.realm(code)
	t.buildings["keep"] = 4
	_check(KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).age() == 2, "the server knows the Age")
