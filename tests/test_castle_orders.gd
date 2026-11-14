extends SceneTree
## Headless test for castle management part 1 and 2 (docs/design/castle-management.md): build time and the queue, the
## chest speed-up, calling orders off, the crews, the Workshop, the Ages and the Age moment, old saves. Run with:
##   godot --headless --path . --script res://tests/test_castle_orders.gd

const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const HOUR := 3600
const T0 := 1000

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_instant()
	_test_queue()
	_test_cancel()
	_test_away()
	_test_chests()
	_test_crews()
	_test_workshop()
	_test_ages()
	_test_save()
	if _failures.is_empty():
		print("test_castle_orders: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## A rich Kingdom whose buildings stand at `level` (Keep too), stores full, settled at T0.
func _rich(level: int, keep := -1) -> KingdomState:
	var s := KingdomState.new()
	s.settle(T0, C)
	s.renown = 1 << 40
	s.treasury = 1 << 40
	for id in CastleConfig.BUILDINGS:
		s.buildings[str(id)] = level
	s.buildings["keep"] = level + 1 if keep < 0 else keep
	for good in CastleConfig.GOODS:
		s.goods[str(good)] = 1 << 30
	return s


func _test_config() -> void:
	_check(C.castle_build_seconds(3) == 0 and C.castle_build_seconds(4) == 900 and C.castle_build_seconds(10) == 43200, "castle times")
	_check(C.out_build_seconds(1) == 0 and C.out_build_seconds(2) == 1800 and C.out_build_seconds(5) == 43200, "outbuilding times")
	_check(C.queue_size == 3 and C.crews_at(7) == 1 and C.crews_at(8) == 2, "queue of three, a second crew at Keep 8")
	_check(C.age_of(1) == 1 and C.age_of(3) == 1 and C.age_of(4) == 2 and C.age_of(7) == 2 and C.age_of(8) == 3 and C.age_of(10) == 3, "ages by Keep")
	_check(C.age_name(1) == "Fort" and C.age_name(2) == "Castle" and C.age_name(3) == "Citadel", "age names")


func _test_instant() -> void:
	var s := KingdomState.new()
	s.settle(T0, C)
	s.renown = 1 << 40
	s.treasury = 1 << 30
	for good in CastleConfig.GOODS:
		s.goods[str(good)] = 100000
	_check(s.order_castle("a", &"keep", T0, K, C) == "" and s.building_level(&"keep") == 1, "Keep 1 is at once")
	_check(s.order_castle("a", &"keep", T0, K, C) == "" and s.building_level(&"keep") == 2, "Keep 2 is at once")
	_check(s.order_castle("a", &"keep", T0, K, C) == "" and s.building_level(&"keep") == 3, "Keep 3 is at once")
	_check(s.orders.is_empty(), "instant levels use no crew")


func _test_queue() -> void:
	var s := _rich(3, 3)
	# Keep 4 takes 15 minutes: the crew starts it, the farm waits (needs Keep 4 to reach 4, so order the Keep to 4 first).
	_check(s.order_castle("a", &"keep", T0, K, C) == "", "Keep 4 ordered")
	_check(s.building_level(&"keep") == 3 and s.orders.size() == 1, "it is not built yet")
	_check(int(s.orders[0].end) == T0 + 900, "it ends in 15 minutes")
	_check(s.order_castle("a", &"farm", T0, K, C) != "", "the Keep must be built first (a queued Keep does not unlock)")
	s.settle(T0 + 899, C)
	_check(s.building_level(&"keep") == 3, "not before its time")
	s.settle(T0 + 900, C)
	_check(s.building_level(&"keep") == 4 and s.orders.is_empty(), "done at its time")
	# Fill: farm 4 (crew), lumber 4, quarry 4, storehouse 4 (three waiting), the fifth is refused.
	for id in [&"farm", &"lumber_camp", &"quarry", &"storehouse"]:
		_check(s.order_castle("a", id, T0 + 900, K, C) == "", "%s ordered" % id)
	_check(s.orders.size() == 4 and s.orders_running() == 1, "one runs, three wait")
	_check(s.order_castle("a", &"barracks", T0 + 900, K, C) == "The queue is full.", "a fourth waiting order is refused")
	_check(int(s.orders[1].end) == 0, "a waiting order has no end")
	# The second starts when the first ends, at that moment.
	s.settle(T0 + 900 + 900 + 5, C)
	_check(s.building_level(&"farm") == 4 and s.orders_running() == 1 and int(s.orders[0].start) == T0 + 1800, "the next starts the moment the crew is free")
	# Two orders for the same building queue as consecutive levels.
	var t := _rich(4)
	_check(t.order_castle("a", &"keep", T0, K, C) == "" and t.order_castle("a", &"keep", T0, K, C) == "", "Keep 5 and 6 queued")
	_check(int(t.orders[1].level) == 7, "the second is level 7")


func _test_cancel() -> void:
	var s := _rich(4)
	var gold: int = s.treasury
	var timber: int = s.goods_of(&"timber")
	s.order_castle("a", &"farm", T0, K, C)
	s.order_castle("a", &"lumber_camp", T0, K, C)
	var paid_t: int = int(s.orders[1].paid.timber)
	_check(s.orders.size() == 2, "two orders")
	s.goods["timber"] = 0
	_check(s.order_cancel(1, T0, C) == "" and s.orders.size() == 1, "a waiting order is called off")
	_check(s.goods_of(&"timber") == mini(paid_t, s.storage_of(&"timber", C)), "a waiting order pays all back")
	var running_paid: int = int(s.orders[0].paid.timber)
	s.goods["timber"] = 0
	_check(s.order_cancel(0, T0 + 10, C) == "" and s.orders.is_empty(), "the running order is called off")
	_check(s.goods_of(&"timber") == running_paid / 2, "a running order pays half back")
	_check(s.order_cancel(0, T0, C) == "none", "no such order")
	_check(gold != 0 and timber != 0, "setup")
	# Calling off the first Keep level calls off the next.
	var t := _rich(4)
	t.order_castle("a", &"keep", T0, K, C)
	t.order_castle("a", &"keep", T0, K, C)
	t.order_cancel(0, T0, C)
	_check(t.orders.is_empty(), "later levels of the same building go with it")


func _test_away() -> void:
	var s := _rich(4)
	s.order_castle("a", &"keep", T0, K, C)
	s.order_castle("a", &"farm", T0, K, C)
	_check(s.orders.size() == 2, "the Keep and the farm are ordered")
	# A week away: everything finishes.
	s.settle(T0 + 7 * 24 * HOUR, C)
	_check(s.orders.is_empty() and s.building_level(&"keep") == 6 and s.building_level(&"farm") == 5, "a queue only ever finishes while away")


func _test_chests() -> void:
	var s := _rich(4)
	s.order_castle("a", &"keep", T0, K, C)
	var end: int = int(s.orders[0].end)
	s.add_cart("a", {"timber": 1}, 2, T0 + 60, C)
	_check(int(s.orders[0].end) == end - 1200, "a depth 2 chest takes 20 minutes off")
	s.add_cart("a", {"timber": 1}, 4, T0 + 60, C)
	_check(s.building_level(&"keep") == 6 and s.orders.is_empty(), "enough chests finish it")
	var t := _rich(4)
	t.order_castle("a", &"keep", T0, K, C)
	t.add_cart("a", {"timber": 1}, 4, T0 + 100, C)
	_check(t.orders.is_empty() or int(t.orders[0].end) >= T0 + 100, "never earlier than now")


func _test_crews() -> void:
	var s := _rich(8, 9)
	s.order_castle("a", &"farm", T0, K, C)
	s.order_castle("a", &"quarry", T0, K, C)
	_check(s.orders_running() == 2, "a second crew at Keep 8")
	var t := _rich(5, 7)
	t.order_castle("a", &"farm", T0, K, C)
	t.order_castle("a", &"quarry", T0, K, C)
	_check(t.orders_running() == 1, "one crew before")
	_check(t.order_room(C) == 4 - 2, "room for the rest")


func _test_workshop() -> void:
	var s := _rich(6, 6)
	s.estate = [{"id": "workshop", "level": 5}, {}, {}, {}, {}, {}]
	s.order_castle("a", &"keep", T0, K, C)
	_check(int(s.orders[0].end) - T0 == 7200 * 60 / 100, "the Workshop at level 5 takes 40 percent off (2 h for Keep 7)")
	var t := _rich(6, 6)
	t.order_castle("a", &"keep", T0, K, C)
	_check(int(t.orders[0].end) - T0 == 7200, "Keep 7 takes two hours")


func _test_ages() -> void:
	var s := _rich(3, 3)
	s.ledger.clear()
	_check(s.age() == 1, "Fort")
	s.order_castle("a", &"keep", T0, K, C)
	s.settle(T0 + 900, C)
	_check(s.age() == 2, "Castle at Keep 4")
	var moment := false
	for e in s.ledger:
		if str(e.what).contains("Castle Age"):
			moment = true
	_check(moment, "the Age moment is in the ledger")
	_check(C.plot_needs(0) == 2 and C.plot_needs(5) == 10 and C.out_needs(3) == 6, "plots and the 2L rule")


func _test_save() -> void:
	var s := _rich(4)
	s.order_castle("a", &"keep", T0, K, C)
	s.order_castle("a", &"farm", T0, K, C)
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.orders.size() == 2 and int(back.orders[0].end) == int(s.orders[0].end), "orders survive a save")
	var old := KingdomState.from_dict({"treasury": 5})
	_check(old.orders.is_empty() and old.estate.is_empty(), "old saves load with no orders")
	_check(not old.to_dict().has("orders") and not old.to_dict().has("estate"), "nothing written when empty")
