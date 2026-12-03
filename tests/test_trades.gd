extends SceneTree
## Headless test for the trades' rules (docs/design/trades.md, Trades step 1): pay per stroke from the cart numbers, clean
## strokes, trade level and work party, the Storehouse limit, the builder's time off the order, Renown, trade XP, the timer
## shift, the weekly tally, the ledger line, the save and the great hall open from level 1. Run with:
##   godot --headless --path . --script res://tests/test_trades.gd

const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const START := 1000000

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_pay()
	_test_storehouse()
	_test_builder()
	_test_renown_xp()
	_test_shift()
	_test_tally_ledger()
	_test_save()
	_test_hall()
	if _failures.is_empty():
		print("test_trades: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _kingdom() -> KingdomState:
	var s := KingdomState.new()
	s.settle(START, C)
	return s


func _work(s: KingdomState, yard: StringName, strokes: int, clean := 0, level := 1, others := 0, at := START, member := "m1") -> Dictionary:
	return s.work_stroke(member, yard, strokes, clean, level, others, at, C, K, T, "Ann")


func _test_config() -> void:
	_check(T.yards.size() == 4 and TradeConfig.YARDS.size() == 4, "four yards")
	_check(T.trade_of(&"work_farm") == &"field_hand" and T.trade_of(&"work_quarry") == &"field_hand" and T.trade_of(&"work_build") == &"builder", "two trades")
	_check(T.good_of(&"work_farm") == &"food" and T.good_of(&"work_lumber") == &"timber" and T.good_of(&"work_quarry") == &"stone" and T.good_of(&"work_build") == &"", "each field yard brings its good")
	_check(T.multiplier(1, 0) == 100 and T.multiplier(2, 0) == 105 and T.multiplier(20, 0) == 195 and T.multiplier(1, 3) == 160, "+5% a level above 1, +20% a friend, linear")
	_check(T.level_of(0) == 1 and T.level_of(149) == 1 and T.level_of(150) == 2 and T.level_of(1 << 30) == 20, "trade XP gives level 1 to 20")
	_check(T.progress(0) == Vector2i(0, 150) and T.progress(200) == Vector2i(50, 300), "the level bar's numbers")
	_check(T.shift_percent == 10 and T.shift_max_seconds == 8 * 3600, "a shift pays 10% for up to 8 hours")


func _test_pay() -> void:
	# Ten minutes of plain strokes (300) = one depth 2 chest's cart at the yard's building level (0 pays as 1).
	var strokes := 10 * 60 / T.stroke_seconds
	for yard in [&"work_farm", &"work_lumber", &"work_quarry"]:
		var good := T.good_of(yard)
		var s := _kingdom()
		var before := s.goods_of(good)
		var got := _work(s, yard, strokes)
		_check(int(got.goods) == int(C.cart_for(1, 2)[str(good)]) and s.goods_of(good) == before + int(got.goods), "%s: ten minutes pay the depth 2 cart at level 1" % yard)
		var grown := _kingdom()
		var maker := CastleConfig.producer_of(good)
		grown.buildings[str(maker)] = 4
		grown.buildings["storehouse"] = 3
		var up := _work(grown, yard, strokes)
		_check(int(up.goods) == int(C.cart_for(4, 2)[str(good)]), "%s: ...at the building's level 4" % yard)
	var s2 := _kingdom()
	_check(int(_work(s2, &"work_farm", strokes, strokes).goods) == 9, "all clean strokes pay 150%")
	var s3 := _kingdom()
	_check(int(_work(s3, &"work_farm", strokes, 100).goods) == 7, "a third clean: 200 x 100% + 100 x 150%")
	var s4 := _kingdom()
	_check(int(_work(s4, &"work_farm", strokes, 0, 11).goods) == 9, "trade level 11 pays +50%")
	var s5 := _kingdom()
	_check(int(_work(s5, &"work_farm", strokes, 0, 1, 2).goods) == 8, "two friends at the yard pay +40%")
	var s6 := _kingdom()
	_check(int(_work(s6, &"work_farm", strokes, 0, 6, 1).goods) == 8, "level 6 (+25%) and a friend (+20%) add: +45% of 6")
	# Small batches add up: the remainder is kept, nothing is lost to rounding.
	var s7 := _kingdom()
	var total := 0
	for i in 30:
		total += int(_work(s7, &"work_farm", 10).goods)
	_check(total == 6 and s7.goods_of(&"food") == int(C.starting_goods["food"]) + 6, "thirty batches of ten strokes pay the same six")
	_check(int(_work(s7, &"work_farm", 0).strokes) == 0 and int(_work(s7, &"nowhere", 5).strokes) == 0, "no strokes or no such yard pay nothing")
	var s8 := _kingdom()
	_check(int(_work(s8, &"work_farm", 10, 99).goods) >= 0 and int(_work(s8, &"work_farm", 300, 500).goods) == 9, "clean is never more than the strokes")


func _test_storehouse() -> void:
	var s := _kingdom()
	var room := s.storage_of(&"food", C)
	s.goods["food"] = room - 3
	var got := _work(s, &"work_farm", 300, 0, 1)
	_check(int(got.goods) == 3 and s.goods_of(&"food") == room, "the Storehouse is the only limit: only what fits is stored")
	var again := _work(s, &"work_farm", 300)
	_check(int(again.goods) == 0 and s.goods_of(&"food") == room, "a full Storehouse takes nothing")
	_check(int(again.renown) > 0 and int(again.xp) == 300, "...but the work still pays Renown and XP")


func _order(end: int, start := START) -> Dictionary:
	return {"kind": "castle", "id": "farm", "level": 4, "plot": -1, "base": 900, "start": start, "end": end,
		"paid": {"timber": 0, "stone": 0, "gold": 0}}


func _test_builder() -> void:
	var s := _kingdom()
	s.orders.append(_order(START + 7200))
	var got := _work(s, &"work_build", 300)
	_check(int(got.seconds) == 1200 and int(s.orders[0].end) == START + 7200 - 1200, "ten minutes of hammering take twenty off the running order")
	var clean := _work(s, &"work_build", 300, 300, 1, 0, START + 5)
	_check(int(clean.seconds) == 1800, "clean hammering pays 150%")
	var left := int(s.orders[0].end) - (START + 5)
	var much := _work(s, &"work_build", 3000, 0, 1, 0, START + 10)
	_check(int(much.seconds) == left - 5 and s.orders.is_empty() and s.building_level(&"farm") == 4, "only what the order has left comes off, and it finishes")
	var none := _work(s, &"work_build", 300, 0, 1, 0, START + 20)
	_check(int(none.seconds) == 0 and int(none.renown) > 0, "no running order: no time off, still Renown")


func _test_renown_xp() -> void:
	var s := _kingdom()
	var hour := T.strokes_per_hour()
	var before := s.renown
	var got := _work(s, &"work_farm", hour)
	_check(int(got.renown) >= T.renown_per_hour - 20 and int(got.renown) <= T.renown_per_hour and s.renown == before + int(got.renown), "an hour of work is the Renown of an hour of level 30 dungeon play")
	_check(int(got.xp) == hour * T.xp_per_stroke, "a stroke is a point of trade XP")
	var lvl := _work(_kingdom(), &"work_farm", 100, 100, 8, 3)
	_check(int(lvl.xp) == 100, "XP does not grow with the pay")
	var clean := _work(_kingdom(), &"work_farm", 300, 300)
	var plain := _work(_kingdom(), &"work_farm", 300)
	_check(int(clean.renown) * 100 / maxi(int(plain.renown), 1) >= 149 and int(clean.renown) * 100 / maxi(int(plain.renown), 1) <= 151, "Renown follows the same pay rules")


func _test_shift() -> void:
	var s := _kingdom()
	_check(s.shift_start("m1", &"work_farm", START, 1, C, K, T, "Ann") == "" and s.shift_start("m1", &"nowhere", START, 1, C, K, T, "Ann") == "unknown", "a shift starts at a real yard")
	_check(s.shift_of("m1").yard == "work_farm" and int(s.shift_of("m1").ends) == START + 8 * 3600, "it runs up to eight hours")
	var hour := s.shift_settle("m1", START + 3600, 1, C, K, T, "Ann")
	var hands := _work(_kingdom(), &"work_farm", 1800)
	_check(int(hour.renown) == int(hands.renown) / 10 or absi(int(hour.renown) - int(hands.renown) / 10) <= 1, "an hour's shift pays 10% of the hands-on Renown")
	_check(int(hour.goods) == 3 and int(hour.xp) == 180, "...of the goods (3 of 36 from the 1800 strokes' 0.6 a minute) and of the XP")
	_check(not s.shift_of("m1").is_empty() and int(s.shift_of("m1").start) == START + 3600, "the shift goes on after a look")
	var long := s.shift_settle("m1", START + 20 * 3600, 1, C, K, T, "Ann")
	_check(s.shift_of("m1").is_empty() and int(long.strokes) == 7 * 3600 / 2, "it is paid to its end (8 hours in all) and no further")
	# Hands-on work ends and pays a shift.
	var w := _kingdom()
	w.shift_start("m1", &"work_lumber", START, 1, C, K, T, "Ann")
	var on := _work(w, &"work_farm", 10, 0, 1, 0, START + 600)
	_check(w.shift_of("m1").is_empty() and int(on.strokes) == 10 + 300 and int(on.renown) > 0, "starting hands-on work settles and ends the shift")
	# A new shift ends and pays the old one.
	var n := _kingdom()
	n.shift_start("m1", &"work_farm", START, 1, C, K, T, "Ann")
	var before := n.renown
	n.shift_start("m1", &"work_quarry", START + 7200, 1, C, K, T, "Ann")
	_check(n.renown > before and n.shift_of("m1").yard == "work_quarry", "a new shift pays and replaces the old one")
	var stop := n.shift_settle("m1", START + 7200 + 600, 1, C, K, T, "Ann", true)
	_check(n.shift_of("m1").is_empty() and int(stop.strokes) == 300, "stopping pays and ends")
	_check(n.shift_settle("m1", START + 99999, 1, C, K, T, "Ann").is_empty() and n.shift_settle("ghost", START, 1, C, K, T).is_empty(), "no shift, nothing to settle")


func _test_tally_ledger() -> void:
	var s := _kingdom()
	var week := START / T.week_seconds
	_work(s, &"work_farm", 300, 0, 1, 0, START, "m1")
	_work(s, &"work_build", 300, 0, 1, 0, START + 30, "m2")
	s.tally_renown("m1", "Ann", 500, START)
	s.tally_renown("m3", "Cy", 100, START)
	var rows := s.tally(week)
	_check(rows.size() == 3 and rows[0].member == "m1" and rows[0].renown == 500 and rows[0].goods == 6 and rows[0].built == 0, "the week's row: Renown from fights, goods gathered")
	_check(rows[1].member == "m2" and rows[1].built == 0 and rows[2].renown == 100, "(no order running: nothing built), a fighter's row")
	s.orders.append(_order(START + 9999))
	_work(s, &"work_build", 300, 0, 1, 0, START + 60, "m2")
	_check(s.tally(week)[1].built == 1200, "seconds built are counted")
	_check(s.tally(week + 1).is_empty(), "another week is empty")
	_work(s, &"work_farm", 10, 0, 1, 0, START + T.week_seconds, "m1")
	_check(s.tally(week + 1).size() == 1 and s.tally(week + 1)[0].renown == 0 and s.tally(week + 1)[0].goods == 0 and s.tally(week).size() == 2, "a new week starts that member's row afresh")
	# One ledger line a work session.
	var l := _kingdom()
	_work(l, &"work_farm", 100, 0, 1, 0, START, "m1")
	_work(l, &"work_farm", 100, 0, 1, 0, START + 30, "m1")
	_work(l, &"work_farm", 100, 0, 1, 0, START + 60, "m1")
	var lines := l.ledger.filter(func(e): return e.kind == "work")
	_check(lines.size() == 1 and lines[0].who == "Ann" and lines[0].amount == l.renown, "three reports in a session make one ledger line with the session's Renown")
	_work(l, &"work_farm", 100, 0, 1, 0, START + 60 + T.session_gap_seconds + 1, "m1")
	_work(l, &"work_quarry", 100, 0, 1, 0, START + 60 + T.session_gap_seconds + 2, "m1")
	_check(l.ledger.filter(func(e): return e.kind == "work").size() == 3, "a long gap or another yard is a new session")


func _test_save() -> void:
	var s := _kingdom()
	_work(s, &"work_farm", 7)
	s.shift_start("m2", &"work_build", START, 3, C, K, T, "Bo")
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.work == s.work and back.tally(START / T.week_seconds) == s.tally(START / T.week_seconds), "work, carry, shift and week survive the save")
	_check(back.shift_of("m2").yard == "work_build", "...the shift too")
	_check(not KingdomState.new().to_dict().has("work"), "a Kingdom that never worked saves no work")
	var old := KingdomState.from_dict({"treasury": 5, "renown": 9})
	_check(old.work.is_empty() and old.treasury == 5 and old.tally(0).is_empty(), "an old save loads at the defaults")
	var junk := KingdomState.from_dict({"work": {"m": {"shift": {"yard": "mars", "ends": 5}, "carry": {"food": 5000000}}, "x": 3}})
	_check(junk.shift_of("m").is_empty() and int(junk.work.m.carry.food) == 999999 and not junk.work.has("x"), "a bad save is cleaned")
	var chest := AccountChest.new()
	chest.trades = {"field_hand": 400, "builder": 0}
	var saved := AccountStore.to_dict(chest)
	var again := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(saved)), again)
	_check(again.trades == {"field_hand": 400}, "the family's trade XP is saved with the account (zero and unknown trades are dropped)")
	var empty := AccountChest.new()
	AccountStore.from_dict({}, empty)
	_check(empty.trades.is_empty() and not AccountStore.to_dict(empty).has("trades"), "an old account has no trades")
	var kingdom_only := AccountChest.new()
	kingdom_only.realm = s
	_check(AccountStore.to_dict(kingdom_only).has("realm"), "a Kingdom that only worked is saved")
	var vault := {"trades": {"field_hand": 300}}
	_check(AccountVault.keep_trades(vault, {"trades": {"field_hand": 9999}}, true).trades == {"field_hand": 300}, "the server keeps the XP it holds against a device's claim")
	_check(AccountVault.keep_trades(vault, {"trades": {"field_hand": 9999}}, false).trades == {"field_hand": 9999}, "a trusted device may raise it")
	_check(not AccountVault.keep_trades({}, {"trades": {"field_hand": 5}}, true).has("trades"), "a device cannot make XP appear on a checked server")


func _test_hall() -> void:
	_check(CourtyardLayout.OPEN_LEVEL == 1 and Marshal.OPEN_LEVEL == 10, "the great hall opens at level 1, the Marshal stays at 10")
	var fresh := CharacterSheet.new()
	_check(StopReveal.is_open(&"throne", fresh) and StopReveal.is_open(&"table", fresh) and not StopReveal.is_open(&"marshal", fresh), "a new character may enter the hall")
