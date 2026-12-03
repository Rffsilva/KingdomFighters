extends SceneTree
## Headless test for the castle table's queue, Estate page and Steward (castle management): the order tiles with their ring,
## Cancel, a scaffold on the building's piece, the six plots, the outbuilding tiles, Build and Clear, the Market's swap, the
## Steward's order, and that a pad reaches every control on both pages. Run with:
##   godot --headless --path . --script res://tests/test_castle_table_orders.gd

const CastleTable := preload("res://scripts/game/castle_table.gd")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const ROSTER := "user://test_castle_table_orders.json"
const ACCOUNT := "user://test_castle_table_orders_account.json"

var _failures: Array[String] = []
var _now := 100000


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	await _test_table()
	if _failures.is_empty():
		print("test_castle_table_orders: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _reach(m) -> int:
	var items := MenuNav.focusables(MenuNav.top_control(m))
	var grid := MenuNav.grid_of(items)
	var seen := {}
	var queue := [0]
	while not queue.is_empty():
		var i: int = queue.pop_back()
		if i < 0 or seen.has(i):
			continue
		seen[i] = true
		for dir in MenuNav.DIRECTIONS:
			queue.append(MenuNav.pick(grid.rects, i, dir, grid.rects[i].get_center().x, grid.zones, grid.zone_rects))
	return items.size() - seen.size()


func _test_table() -> void:
	var roster := CharacterRoster.new(ROSTER)
	var hero := SurvivorCards.sample_character(&"barbarian", 12)
	hero.name = "Hero"
	roster.slots[0] = hero
	roster.save()
	var account := AccountChest.new()
	var k := account.realm
	k.renown = 1 << 30
	k.treasury = 1 << 30
	k.produced_at = _now
	k.buildings = {"keep": 5, "farm": 4, "lumber_camp": 4, "quarry": 4, "storehouse": 5}
	k.goods = {"food": 100000, "timber": 100000, "stone": 100000}
	AccountStore.save(account, ACCOUNT)
	var m = CastleTable.new()
	m.account_path = ACCOUNT
	root.add_child(m)
	m.clock = func() -> int: return _now
	m.open(roster, 0)
	await process_frame
	await process_frame
	root.size = Vector2i(1280, 720)
	_check(m.tab_names() == ["Castle", "Estate", "Courtyard"], "three pages")
	_check(m.build(&"keep") and m.realm().orders.size() == 1, "Keep 6 is an order, not a build")
	_check(m.realm().building_level(&"keep") == 5, "...the Keep is still 5")
	_check(m._order_tiles.size() == 1 and m._pieces["keep"].scaffold, "a tile in the queue and a scaffold on the Keep")
	_check(AccountStore.load_saved(ACCOUNT).realm.orders.size() == 1, "...saved")
	_check(_reach(m) == 0, "a pad reaches every control of the castle page")
	_now += 600
	m._tick = 2.0
	m._process(0.0)
	_check(m._order_tiles[0].progress > 0, "the ring fills with time")
	_check(m.cancel_order(0) and m.realm().orders.is_empty(), "Cancel calls it off")
	_check(m.realm().goods_of(&"timber") > 0, "...and pays back")
	# The crew goes on while the table is open.
	m.build(&"keep")
	_now += 100000
	m._tick = 2.0
	m._process(0.0)
	_check(m.realm().building_level(&"keep") == 6 and m.realm().orders.is_empty(), "the table settles the clock")
	# The Estate page.
	m.show_tab(1)
	await process_frame
	_check(m._plots.size() == 6, "six plots")
	_check(m.estate_build(0, &"mill") and m.realm().estate_level(&"mill") == 1, "a Mill on plot 1")
	_check(not m.estate_build(0, &"sawmill"), "the plot is taken")
	_check(m.estate_build(1, &"market") and m.estate_build(2, &"workshop"), "more outbuildings")
	m.picked_plot = 1
	m._fill_detail()
	_check(not m._detail.find_children("*", "Button", true, false).is_empty(), "the Market shows its swaps")
	m.realm().goods["food"] = 100
	m.realm().goods["timber"] = 0
	_check(m.swap_goods(&"food", &"timber") and m.realm().goods_of(&"timber") == 10, "the Market swaps a batch")
	_check(_reach(m) == 0, "a pad reaches every control of the Estate page")
	_check(m.estate_clear(2) and m.realm().estate_at(2).is_empty(), "Clear empties a plot")
	# The Steward.
	m.show_tab(0)
	await process_frame
	var before := JSON.stringify(m.realm().to_dict())
	var advice := RealmAdvice.best_order(m.realm(), C, K)
	_check(advice.kind in ["castle", "estate"] and advice.button == "Order", "the Steward names an order")
	var placed := [-1]
	m.steward(func(n): placed[0] = n)
	_check(placed[0] > 0, "the Steward placed orders (%d)" % placed[0])
	_check(JSON.stringify(m.realm().to_dict()) != before, "...the castle changed")
	_check(m.realm().order_room(C) >= 0, "...never past the queue")
	_check(CastleTable.out_effect_text(&"infirmary", 5, C).contains("50"), "an outbuilding says what it does")
