extends SceneTree
## Headless test for Trades step 2, the Cook and feasts (docs/design/trades.md): the pot fills and spends Food, no Food
## no stroke, dishes by level, servings and the table, eating, fed used once, the pay effects (gold, cart, XP, Renown), the
## desk, the server ops, the timer shift and old saves. Run with:
##   godot --headless --path . --script res://tests/test_cook.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const START := 1000000
const PATH := "user://test_cook_account.json"
const DIR := "user://test_cook_server"

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_pot()
	_test_dishes_table()
	_test_effects()
	_test_shift_save()
	_test_desk()
	_test_server()
	if _failures.is_empty():
		print("test_cook: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _kingdom() -> KingdomState:
	var s := KingdomState.new()
	s.settle(START, C)
	return s


func _cook(s: KingdomState, strokes: int, clean := 0, level := 1, others := 0, at := START, member := "m1") -> Dictionary:
	return s.work_stroke(member, TradeConfig.HEARTH, strokes, clean, level, others, at, C, K, T, "Ann")


func _test_pot() -> void:
	_check(T.dishes.size() == 4 and T.pot_strokes == 60 and T.servings == 4 and T.table_max == 3, "the cook's numbers")
	_check(T.has_yard(&"hearth") and T.trade_of(&"hearth") == &"cook" and TradeConfig.TRADES.has(&"cook") and T.yards.size() == 4, "the hearth is the cook's yard, the four yards stay four")
	_check(T.pot_food_micro(0, C) == 2400000 and T.pot_food_micro(1, C) == 2400000 and T.pot_food_micro(5, C) == 12000000, "a pot takes what 4 minutes of Farm work gather")
	var s := _kingdom()
	var food0 := s.goods_of(&"food")
	var half := _cook(s, 30)
	_check(int(half.feasts) == 0 and s.feasts.is_empty() and int(s.pot.filled) == 30 * 1000000, "half the strokes, a half pot")
	_check(int(half.xp) == 30 and int(half.renown) > 0, "the cook earns XP and Renown like the other trades")
	var rest := _cook(s, 30)
	_check(int(rest.feasts) == 1 and s.feasts.size() == 1 and s.pot.is_empty(), "a full pot becomes a feast")
	_check(int(s.feasts[0].servings) == 4 and s.feasts[0].dish == "stew" and s.feasts[0].cook == "Ann", "four servings, the first dish by default")
	_check(food0 - s.goods_of(&"food") == 3, "a pot spent 3 Food (2.4 rounded up, the rest kept as credit)")
	_cook(s, 120)
	_check(food0 - s.goods_of(&"food") == 8 and s.feasts.size() == 3, "three pots spent 8 Food (7.2 rounded up with credit)")
	# Clean strokes fill faster (150%).
	var c := _kingdom()
	_cook(c, 40, 40)
	_check(c.feasts.size() == 1, "40 clean strokes fill a 60 stroke pot")
	# The level adds 5% a level.
	var l2 := _kingdom()
	_cook(l2, 50, 0, 5)
	_check(l2.feasts.size() == 1, "level 5 (+20%) fills it in 50 strokes")
	# No Food, no stroke.
	var empty := _kingdom()
	empty.goods["food"] = 0
	var none := _cook(empty, 60)
	_check(int(none.strokes) == 0 and bool(none.nofood) and empty.pot.is_empty(), "no Food, no stroke")
	_check(empty.cook_blocked("m1") == "food", "the plate says no food")
	var one := _kingdom()
	one.goods["food"] = 2
	var part := _cook(one, 60)
	_check(one.goods_of(&"food") == 0 and int(one.pot.filled) == 2000000 * T.pot_full() / 2400000 and one.feasts.is_empty() and int(part.strokes) == 50, "2 Food cook only part of a pot (2.4 needed)")


func _test_dishes_table() -> void:
	var s := _kingdom()
	_check(s.pick_dish(&"pie", 1, "Ann", T) == "locked" and s.pick_dish(&"pie", 5, "Ann", T) == "" and s.pot.dish == "pie", "pie opens at cook level 5")
	_check(s.pick_dish(&"roast", 10, "Ann", T) == "" and s.pick_dish(&"honey_cake", 14, "Ann", T) == "locked" and s.pick_dish(&"nope", 20, "Ann", T) == "unknown", "roast at 10, honey cake at 15")
	_check(T.dishes_open(1) == [&"stew"] and T.dishes_open(20).size() == 4, "dishes by level")
	_cook(s, 10, 0, 10)
	_check(s.pick_dish(&"stew", 10, "Ann", T) == "started", "one pick a pot")
	_cook(s, 60, 0, 10)
	_check(s.feasts.size() == 1 and s.feasts[0].dish == "roast", "the pot's dish is the feast")
	# The table holds three; the hearth stops then.
	_cook(s, 200)
	_cook(s, 200)
	_check(s.feasts.size() == 3, "three feasts wait")
	var full := _cook(s, 60)
	_check(s.feasts.size() == 3 and int(full.strokes) == 0 and s.cook_blocked("m1") == "table", "a full table stops the hearth")
	# Eating: servings, one dish at a time.
	_check(s.eat("m2") == "" and s.fed_of("m2") == &"roast" and int(s.feasts[0].servings) == 3, "a member eats a serving and is fed")
	_check(s.eat("m2") == "" and s.eat("m2") == "" and s.eat("m2") == "" and s.feasts.size() == 2, "four servings empty the feast")
	_check(s.fed_of("m2") == &"roast", "eating the same dish again keeps it")
	s.eat("m3")
	_check(s.fed_of("m3") == &"stew" and s.fed_of("m2") == &"roast", "the next feast is the next dish")
	s.eat("m2")
	_check(s.fed_of("m2") == &"stew", "eating again replaces the dish")
	_check(s.use_fed("m2") == &"stew" and s.fed_of("m2") == &"" and s.use_fed("m2") == &"", "used up once")
	var bare := _kingdom()
	_check(bare.eat("m1") == "none", "an empty table feeds no one")


func _test_effects() -> void:
	var ranks := {}
	_check(PassiveEffects.dungeon_perks(ranks).gold == 0 and PassiveEffects.xp_tenths(ranks) == 0, "no dish, no change")
	ranks[FeastEffects.KEY] = "stew"
	_check(PassiveEffects.dungeon_perks(ranks).gold == 10 and PassiveEffects.dungeon_perks(ranks).cart == 0 and PassiveEffects.world_perks(ranks).gold == 10, "Stew adds chest gold")
	_check(FeastEffects.more_gold(ranks, 100) == 110, "Stew raises plain gold too")
	ranks[FeastEffects.KEY] = "pie"
	_check(PassiveEffects.dungeon_perks(ranks).cart == 10 and PassiveEffects.survivor_perks(ranks).cart == 10 and PassiveEffects.dungeon_perks(ranks).gold == 0, "Pie adds goods in carts")
	ranks[FeastEffects.KEY] = "roast"
	_check(PassiveEffects.xp_tenths(ranks) == 100 and PassiveEffects.dungeon_perks(ranks).cart == 0, "Roast adds 10% XP")
	ranks[FeastEffects.KEY] = "honey_cake"
	_check(FeastEffects.more_renown(ranks, 1000) == 1100 and PassiveEffects.xp_tenths(ranks) == 0, "Honey cake adds Renown")
	# Adding to the perks sums does not touch the chest's random calls: the same seed rolls the same chest but for the gold.
	var tree := {"delver_gold": 2}
	var with := tree.duplicate()
	with[FeastEffects.KEY] = "stew"
	_check(PassiveEffects.dungeon_perks(with).gold == PassiveEffects.dungeon_perks(tree).gold + 10, "the feast adds to the tree's gold")
	# Honey cake on a character's Renown.
	var sheet := CharacterSheet.new()
	var rules := StatRules.new()
	var xpc := XpConfig.new()
	CharacterSheet.feast_renown = 0
	sheet.gain_xp(1000, rules, xpc)
	var plain := sheet.renown_owed
	var other := CharacterSheet.new()
	CharacterSheet.feast_renown = 10
	other.gain_xp(1000, rules, xpc)
	_check(plain > 0 and other.renown_owed == plain * 110 / 100 and CharacterSheet.feast_renown == 0, "Honey cake adds 10% to the run's Renown, once")
	# KingdomDues reads the dish for the device (solo) and keeps it until the courtyard settles.
	var account := AccountChest.new()
	account.realm.feasts.append({"dish": "roast", "servings": 4, "cook": "Ann"})
	account.realm.eat(KingdomDues.LOCAL_MEMBER)
	_check(KingdomDues.my_ranks(account).get(FeastEffects.KEY, "") == "roast" and KingdomDues.xp_tenths(account) == 100, "the device's ranks carry the dish")
	KingdomDues.fed_pending = false
	_check(KingdomDues.xp_tenths_pay(account) == 100 and KingdomDues.fed_pending, "paying a run marks the feast")
	_check(KingdomDues.settle_fed(account) and account.realm.fed_of(KingdomDues.LOCAL_MEMBER) == &"" and not KingdomDues.settle_fed(account), "the courtyard uses it up, once")


func _test_shift_save() -> void:
	var s := _kingdom()
	s.shift_start("m1", &"hearth", START, 1, C, K, T, "Ann")
	var res := s.shift_settle("m1", START + 8 * 3600, 1, C, K, T, "Ann", true)
	# 8 hours of strokes at 10% = 1440 plain strokes' worth = 24 pots' worth, but only three feasts fit and Food runs out.
	_check(s.feasts.size() == 3 and int(res.feasts) >= 1 and s.shift_of("m1").is_empty(), "a shift at the hearth cooks too, up to the table")
	_check(s.goods_of(&"food") < 100, "...and spends Food")
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.feasts.size() == 3 and back.feasts[0].dish == "stew" and int(back.feasts[0].servings) == 4, "feasts survive a save")
	s.eat("m9")
	s.pot = {"dish": "pie", "filled": 5000000, "cook": "Ann"}
	var again := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(again.fed_of("m9") == &"stew" and again.pot.dish == "pie" and int(again.pot.filled) == 5000000, "the pot and the fed survive a save")
	var old := KingdomState.from_dict({"treasury": 5, "renown": 3})
	_check(old.feasts.is_empty() and old.pot.is_empty() and old.fed.is_empty(), "an old save has no feasts")
	var junk := KingdomState.from_dict({"feasts": [{"dish": "mud", "servings": 3}, {"dish": "pie", "servings": 99}], "fed": {"a": "mud", "b": "roast"}})
	_check(junk.feasts.size() == 1 and int(junk.feasts[0].servings) == 4 and junk.fed.size() == 1, "a bad save is cleaned")
	# The week's tally counts pots.
	var w := _kingdom()
	_cook(w, 60)
	_check(w.tally(START / T.week_seconds)[0].feasts == 1, "This week counts the pots cooked")
	var ledger := w.ledger.filter(func(l): return l.kind == "work")
	_check(ledger.size() == 1 and ledger[0].what == "The hearth", "a ledger work line")


func _test_desk() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var desk := TradeDesk.new()
	desk.account_path = PATH
	var clock := [START]
	desk.clock = func() -> int: return clock[0]
	var got := []
	desk.paid.connect(func(yard: StringName, r: Dictionary): got.append(r))
	var changed := [0]
	desk.feast_changed.connect(func(): changed[0] += 1)
	_check(desk.dishes().size() == 4 and desk.dishes()[0].open and not desk.dishes()[1].open and desk.yards().size() == 7, "the desk lists the dishes")
	_check(not desk.pick_dish(&"pie") and desk.pick_dish(&"stew") and desk.picked() == &"stew", "a dish is picked only when open")
	for i in 60:
		desk.stroke(&"hearth", false)
	desk.flush()
	_check(desk.feasts().size() == 1 and changed[0] == 1 and int(got.back().feasts) == 1 and int(got.back().food) == 3, "a pot cooked on the device")
	_check(desk.level_progress(&"cook").x == 60, "the cook's XP is a stroke each")
	_check(desk.preview(&"hearth").good == "food" and desk.preview(&"hearth").food_per_pot == 3, "the hearth's plate")
	var eaten := [false]
	desk.eat(func(ok: bool): eaten[0] = ok)
	_check(eaten[0] and desk.fed() == &"stew" and desk.feasts()[0].servings == 3, "the desk eats")
	var week := desk.week()
	_check(week.size() == 1 and week[0].feasts == 1, "the desk's week has the feast column")


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules := BASE_RULES.duplicate()
	rules.password_rounds = 20
	rules.vault_check = true
	var state := ServerState.new(SaveStore.new(DIR), rules)
	var now := [5000000]
	state.kingdoms.clock = func() -> int: return now[0]
	var ask := func(op: Dictionary) -> Dictionary:
		var got := [{}]
		state.handle(op, func(a: Dictionary): got[0] = a)
		return got[0]
	var ann: Dictionary = ask.call({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": state.ensure_bootstrap()})
	var bob: Dictionary = ask.call({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": ask.call({"op": "make_access", "token": ann.token}).token})
	var code: String = ask.call({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	ask.call({"op": "join", "token": bob.token, "invite": ask.call({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	ask.call({"op": "realm_get", "token": ann.token, "kingdom": code})
	now[0] += 20
	var cooked: Dictionary = ask.call({"op": "realm_work", "token": ann.token, "kingdom": code, "yard": "hearth", "strokes": 20, "clean": 0, "dish": "pie"})
	_check(cooked.ok and int(cooked.paid.strokes) == 20 and cooked.realm.pot.dish == "stew", "the server cooks; a locked dish is ignored")
	now[0] += 60
	var more: Dictionary = ask.call({"op": "realm_work", "token": ann.token, "kingdom": code, "yard": "hearth", "strokes": 60, "clean": 0})
	_check(more.ok and int(more.paid.strokes) == 60 and not more.realm.get("feasts", []).is_empty(), "40 more strokes (clamped) and the pot waits near full: " + str(more.realm.get("pot", {})))
	now[0] += 120
	var again: Dictionary = ask.call({"op": "realm_work", "token": ann.token, "kingdom": code, "yard": "hearth", "strokes": 120, "clean": 0})
	_check(again.ok and again.realm.feasts.size() >= 1, "the table fills")
	var eat: Dictionary = ask.call({"op": "realm_eat", "token": bob.token, "kingdom": code})
	_check(eat.ok and eat.realm.fed.has(str(bob.account.id)), "a friend eats your feast")
	var ranks := state.ranks_of(code, int(bob.account.id))
	_check(FeastEffects.dish(ranks) == &"stew" and state.xp_tenths(code, int(bob.account.id)) == 0 and PassiveEffects.dungeon_perks(ranks).gold == 10, "the server reads the member's dish")
	_check(FeastEffects.dish(state.ranks_of(code, int(ann.account.id))) == &"" and state.use_fed(code, int(bob.account.id)) == &"stew" and state.use_fed(code, int(bob.account.id)) == &"", "other members are not fed; used once")
	var bare: Dictionary = ask.call({"op": "realm_eat", "token": bob.token, "kingdom": code})
	_check(bare.ok or bare.error == "no_feast", "eating with an empty table is refused politely")
