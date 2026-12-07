class_name KingdomState
extends RefCounted
## What a Kingdom owns besides its Bank (docs/design/kingdom.md): the treasury's gold with its ledger, and Renown,
## which is the Kingdom's level. Every member adds to both; a player alone has a Kingdom of one. Plain data: the
## device keeps it in the account's save, the game server keeps one per Kingdom (ServerState.realm).

## Ledger kinds.
const GIFT := "gift"
const SPEND := "spend"
const INCOME := "income"
const REALM := "realm"
## A line the castle's crew wrote: an order done or called off (no gold in it).
const ORDER := "order"

## The treasury: gold for soldiers, repairs and buildings. It never goes back to a purse.
var treasury := 0
## All the Renown ever earned.
var renown := 0
## The treasury's ledger, newest last: {who, kind, amount, what, at}.
var ledger: Array = []
## The highest level each member has taken its reward for, by member key.
var claimed: Dictionary = {}
## The Kingdom's army (docs/design/battles.md): soldiers owned by kind ("grunt", "archer", "champion", "elite"). Hired
## with the treasury, lost in sieges, the survivors stay.
var army: Dictionary = {}
## The highest siege threat that is open (1 to BattleConfig.max_threat): winning a threat opens the next.
var siege_open := 1
## The castle (docs/design/castle.md): goods by id ("food", "timber", "stone"), building levels by id (missing is 0),
## the unix second production was last settled (0 = never) and the fighters each member swore in (member key to
## character codes).
var goods: Dictionary = {}
var buildings: Dictionary = {}
var produced_at := 0
var sworn: Dictionary = {}
## The Kingdom's realm (docs/design/realm.md): its land, chests, attack and news. Old saves have an empty one.
var map := RealmState.new()
## The castle's passive tree (docs/design/castle-management.md, section 5): {"ranks": {passive id: rank}}, one for the
## Kingdom. Old saves have none.
var tree: Dictionary = {}

## Castle management (docs/design/castle-management.md, sections 1 to 3). `orders` is the crew's list in the order they were
## placed: {kind: "castle" | "estate", id, level (the level it reaches), plot (-1 for the castle), base (seconds before the
## Workshop), start, end (unix seconds; 0 while it waits for a crew), paid: {timber, stone, gold}}. `estate` is the six
## plots, each {} (empty) or {id, level}. Old saves have neither.
var orders: Array = []
var estate: Array = []

const TREE: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
const KINGDOM_CONFIG: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const CASTLE_CFG: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const TRADE: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const REALM_CFG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
## Work (docs/design/trades.md): member -> {carry: {kind: millionths not yet paid}, shift: {yard, start, ends} or {},
## session: {yard, start, last} of the last work session (one ledger line), week: {w, name, renown, goods, built}}.
var work: Dictionary = {}
const WORK := "work"
## The Cook (Trades step 2, docs/design/trades.md): `feasts` wait on the long table [{dish, servings, cook}], `pot` is the one
## on the hearth ({dish, filled, cook}, {} when none), `fed` is {member: dish} the dish a member ate and not yet used.
var feasts: Array = []
var pot: Dictionary = {}
var fed: Dictionary = {}
## The Armourer (Trades step 3): the siege kits waiting for the next siege, and the millionths of strokes the bench holds
## towards the next one.
var siege_kits := 0
var bench_fill := 0
## The Smith (Trades step 4): the tempered steel waiting for a free Recut, and the millionths of strokes the forge holds
## towards the next one.
var tempered := 0
var forge_fill := 0
## Deeds (docs/design/shared-castle.md): what members did that the castle shows to everyone, newest last:
## {who, kind (DEED_KINDS), what (a boss, a land, a Depth), at, times}. One line per kind and what: doing it again
## moves the line to the end under the newest name. Old saves have none.
var deeds: Array = []
const DEED_BOSS := "boss"
const DEED_GOD := "god"
const DEED_DEEP := "deep"
const DEED_LAND := "land"
const DEED_SIEGE := "siege"
const DEED_KINDS: Array = [DEED_BOSS, DEED_GOD, DEED_DEEP, DEED_LAND, DEED_SIEGE]


# --- The passive tree (docs/design/castle-management.md, section 5): one tree for the Kingdom, every member gains ---

## Every point the Kingdom has: `points_per_kingdom_level` for each Kingdom level past the first.
func tree_points_total(config: PassiveTreeConfig = TREE) -> int:
	return config.points_per_kingdom_level * (level(KINGDOM_CONFIG) - 1)


## The Kingdom's ranks: {passive id: rank} (a copy; empty when none).
func tree_ranks() -> Dictionary:
	var r: Variant = tree.get("ranks", {})
	return (r as Dictionary).duplicate() if r is Dictionary else {}


func tree_rank(id: StringName) -> int:
	return int(tree_ranks().get(str(id), 0))


func tree_spent() -> int:
	var n := 0
	var r := tree_ranks()
	for id in r:
		n += int(r[id])
	return n


## Points the Kingdom has and has not spent.
func tree_points(config: PassiveTreeConfig = TREE) -> int:
	return maxi(tree_points_total(config) - tree_spent(), 0)


## Why a rank of `id` cannot be taken now, "" when it can: unknown, max, locked (the passive above holds fewer than
## `gate_ranks`), points.
func tree_problem(id: StringName, config: PassiveTreeConfig = TREE) -> String:
	if not config.has_passive(id):
		return "unknown"
	if tree_rank(id) >= PassiveTreeConfig.MAX_RANK:
		return "max"
	var up := config.above(id)
	if up != &"" and tree_rank(up) < config.gate_ranks:
		return "locked"
	if tree_points(config) <= 0:
		return "points"
	return ""


## Puts one point into `id` (the caller checks who may: admins). Returns "" or the problem (see tree_problem).
func tree_buy(id: StringName, config: PassiveTreeConfig = TREE) -> String:
	var problem := tree_problem(id, config)
	if problem != "":
		return problem
	var ranks := tree_ranks()
	ranks[str(id)] = tree_rank(id) + 1
	tree["ranks"] = ranks
	return ""


## Takes back every point (free, at any time). Returns how many.
func tree_refund() -> int:
	var n := tree_spent()
	tree = {}
	return n


## Spends the waiting points evenly: each point goes to the branch with the fewest ranks that can still take one, on its
## top open passive. Returns the ranks bought.
func tree_recommend(config: PassiveTreeConfig = TREE) -> int:
	var bought := 0
	while tree_points(config) > 0:
		var best := &""
		var best_ranks := 1 << 30
		var pick := &""
		for b in config.branch_ids():
			var open := &""
			var total := 0
			for id in config.passives_of(b):
				total += tree_rank(id)
				if open == &"" and tree_problem(id, config) == "":
					open = id
			if open != &"" and total < best_ranks:
				best_ranks = total
				best = b
				pick = open
		if pick == &"":
			break
		tree_buy(pick, config)
		bought += 1
	return bought


## The Kingdom's level (from 1) for its Renown.
func level(config: KingdomConfig) -> int:
	var lvl := 1
	var left := renown
	while lvl < config.max_level and left >= config.renown_to_next(lvl):
		left -= config.renown_to_next(lvl)
		lvl += 1
	return lvl


## Renown held toward the next level.
func progress(config: KingdomConfig) -> int:
	var lvl := 1
	var left := renown
	while lvl < config.max_level and left >= config.renown_to_next(lvl):
		left -= config.renown_to_next(lvl)
		lvl += 1
	return 0 if lvl >= config.max_level else left


## Adds Renown (never more than a report's cap). Returns the levels gained.
func add_renown(amount: int, config: KingdomConfig) -> int:
	var before := level(config)
	renown += clampi(amount, 0, config.report_cap)
	return level(config) - before


## `who` gives `amount` gold to the treasury. The caller takes it from the purse. False when it is not positive.
func give(who: String, amount: int, at: int, config: KingdomConfig) -> bool:
	if amount <= 0:
		return false
	treasury += amount
	_note(who, GIFT, amount, "", at, config)
	return true


## Gold that comes in by itself (tribute, spoils).
func earn(what: String, amount: int, at: int, config: KingdomConfig) -> void:
	if amount <= 0:
		return
	treasury += amount
	_note("", INCOME, amount, what, at, config)


## `who` spends `amount` of the treasury on `what`. False when it holds less.
func spend(who: String, amount: int, what: String, at: int, config: KingdomConfig) -> bool:
	if amount <= 0 or amount > treasury:
		return false
	treasury -= amount
	_note(who, SPEND, amount, what, at, config)
	return true


func _note(who: String, kind: String, amount: int, what: String, at: int, config: KingdomConfig) -> void:
	ledger.append({"who": who, "kind": kind, "amount": amount, "what": what, "at": at})
	while ledger.size() > config.ledger_lines:
		ledger.pop_front()


## Writes a deed of `who` (a member's name): false when the kind is unknown or a name is empty. The same kind and what
## done again is one line, moved to the end with the newest name and its count raised.
func note_deed(who: String, kind: String, what: String, at: int, config: KingdomConfig = KINGDOM_CONFIG) -> bool:
	var subject := what.strip_edges().left(config.deed_name_length)
	var by := who.strip_edges().left(config.deed_name_length)
	if not kind in DEED_KINDS or subject == "" or by == "":
		return false
	var times := 1
	for i in range(deeds.size() - 1, -1, -1):
		var d: Dictionary = deeds[i]
		if str(d.kind) == kind and str(d.what) == subject:
			times = int(d.get("times", 1)) + 1
			deeds.remove_at(i)
			break
	deeds.append({"who": by, "kind": kind, "what": subject, "at": at, "times": times})
	while deeds.size() > config.deed_lines:
		deeds.pop_front()
	return true


## The level whose reward `member` takes next, or 0 when none waits (level 1 pays nothing).
func reward_waiting(member: String, config: KingdomConfig) -> int:
	var next := maxi(int(claimed.get(member, 1)), 1) + 1
	return next if next <= level(config) else 0


## `member` takes jewel `kind` for the level that waits. False when none waits or the kind was not offered.
func claim(member: String, kind: int, config: KingdomConfig) -> bool:
	var lvl := reward_waiting(member, config)
	if lvl == 0 or kind not in config.reward_options(lvl):
		return false
	claimed[member] = lvl
	return true


# --- The army (docs/design/battles.md) ---

## Soldiers of `kind` the army holds.
func army_count(kind: StringName) -> int:
	return int(army.get(str(kind), 0))


func army_total() -> int:
	var n := 0
	for kind in army:
		n += int(army[kind])
	return n


## Why `count` soldiers of `kind` cannot be hired now, "" when they can: unknown (not a kind or count), full (past the
## army's battalions), archers (past one in five), elite (past one a battalion), gold (the treasury holds less).
func hire_problem(kind: StringName, count: int, battles: BattleConfig, castle: CastleConfig = null, ranks: Dictionary = {}) -> String:
	if kind not in BattleConfig.KINDS or count <= 0:
		return "unknown"
	var after := army_total() + count
	if after > battles.army_cap():
		return "full"
	if kind in [&"archer", &"elite"] and army_count(kind) + count > battles.allowed_of(kind, after):
		return "archers" if kind == &"archer" else "elite"
	if hire_price(kind, battles, castle, ranks) * count > treasury:
		return "gold"
	if castle != null and hire_food(kind, castle, ranks) * count > goods_of(&"food"):
		return "food"
	return ""


## The gold one soldier of `kind` costs: the config's price, less the Barracks' share when a castle is passed.
## `ranks` are the hirer's passive ranks (Cheap recruits): with the Barracks the two cuts add, at most half off.
func hire_price(kind: StringName, battles: BattleConfig, castle: CastleConfig = null, ranks: Dictionary = {}) -> int:
	var base := battles.price_of(kind)
	if castle == null:
		return PassiveEffects.less(ranks, &"warlord_gold", base)
	var cut := 100 - CastleEffects.hire_gold_percent(self, castle) + PassiveEffects.percent(ranks, &"warlord_gold")
	return base * (100 - mini(cut, maxi(50, 100 - CastleEffects.hire_gold_percent(self, castle)))) / 100


## The Food one soldier of `kind` costs to hire (Lean rations lowers it).
func hire_food(kind: StringName, castle: CastleConfig, ranks: Dictionary = {}) -> int:
	return PassiveEffects.less(ranks, &"warlord_food", castle.food_of(kind))


## `who` hires `count` soldiers of `kind` with the treasury, with a ledger line. Returns "" or the problem.
func hire(who: String, kind: StringName, count: int, at: int, config: KingdomConfig, battles: BattleConfig, castle: CastleConfig = null, ranks: Dictionary = {}) -> String:
	if castle != null:
		settle(at, castle)
	var problem := hire_problem(kind, count, battles, castle, ranks)
	if problem != "":
		return problem
	if castle != null:
		goods["food"] = goods_of(&"food") - hire_food(kind, castle, ranks) * count
	spend(who, hire_price(kind, battles, castle, ranks) * count, "Hired %d %s" % [count, kind], at, config)
	army[str(kind)] = army_count(kind) + count
	return ""


# --- The castle (docs/design/castle.md) ---

func goods_of(good: StringName) -> int:
	return int(goods.get(str(good), 0))


func building_level(id: StringName) -> int:
	return int(buildings.get(str(id), 0))


## What each good can hold with this Kingdom's Storehouse.
func storage_of(_good: StringName, castle: CastleConfig) -> int:
	return castle.storage_at(building_level(&"storehouse")) * (100 + CastleEffects.storage_percent(self, castle)) / 100


## Units of `good` made an hour.
func production_of(good: StringName, castle: CastleConfig) -> int:
	var maker := CastleConfig.producer_of(good)
	return 0 if maker == &"" else castle.production_at(good, building_level(maker)) * (100 + CastleEffects.production_percent(self, good, castle)) / 100


## Brings the goods up to `at`: the first settle grants the starting goods, later ones add whole hours of production
## since `produced_at`, never past the storage and never taking stock away. Only the whole seconds used are consumed.
func settle(at: int, castle: CastleConfig) -> void:
	if produced_at <= 0:
		produced_at = maxi(at, 1)
		for good in CastleConfig.GOODS:
			var start := int(castle.starting_goods.get(str(good), 0))
			goods[str(good)] = maxi(goods_of(good), mini(start, storage_of(good, castle)))
		return
	var hours := (at - produced_at) / 3600
	if hours > 0:
		produced_at += hours * 3600
		for good in CastleConfig.GOODS:
			var have := goods_of(good)
			goods[str(good)] = maxi(have, mini(have + production_of(good, castle) * hours, storage_of(good, castle)))
	settle_orders(at, castle)


## Why building `id` one level up cannot happen now, "" when it can (the goods and gold as they stand).
func build_problem(id: StringName, castle: CastleConfig, config: KingdomConfig) -> String:
	if not castle.has_building(id):
		return "There is no such building."
	var next := building_level(id) + 1
	if next > CastleConfig.MAX_LEVEL:
		return "It is at its highest level."
	if id == CastleConfig.KEEP:
		var need := castle.keep_needs(next)
		if level(config) < need:
			return "The Kingdom must reach level %d first." % need
	elif next > building_level(CastleConfig.KEEP):
		return "The Keep must reach level %d first." % next
	for good in [&"timber", &"stone"]:
		var short: int = castle.cost_of(id, next, good) - goods_of(good)
		if short > 0:
			return "Short of %d %s." % [short, good]
	var gold_short: int = castle.cost_of(id, next, &"gold") - treasury
	if gold_short > 0:
		return "Short of %d gold." % gold_short
	return ""


## `who` raises building `id` one level, paying timber, stone and treasury gold. Settles first. Returns "" or the problem.
func build(who: String, id: StringName, at: int, config: KingdomConfig, castle: CastleConfig) -> String:
	settle(at, castle)
	var problem := build_problem(id, castle, config)
	if problem != "":
		return problem
	var next := building_level(id) + 1
	for good in [&"timber", &"stone"]:
		goods[str(good)] = goods_of(good) - castle.cost_of(id, next, good)
	var gold := castle.cost_of(id, next, &"gold")
	if gold > 0:
		spend(who, gold, "Built %s %d" % [castle.name_of(id), next], at, config)
	else:
		_note(who, SPEND, 0, "Built %s %d" % [castle.name_of(id), next], at, config)
	_set_level(id, next, at, config)
	return ""


## A cart of goods comes home: settles, stores what fits and returns what was stored ({good: amount}).
func add_goods(_who: String, amounts: Dictionary, at: int, castle: CastleConfig) -> Dictionary:
	settle(at, castle)
	var stored := {}
	for good in CastleConfig.GOODS:
		var want := maxi(int(amounts.get(str(good), 0)), 0)
		var room := maxi(storage_of(good, castle) - goods_of(good), 0)
		var put := mini(want, room)
		if put > 0:
			goods[str(good)] = goods_of(good) + put
			stored[str(good)] = put
	return stored


## Sets building `id` to `level`.
func _set_level(id: StringName, level: int, _at: int, _config: KingdomConfig) -> void:
	buildings[str(id)] = level


# --- Orders and the estate (docs/design/castle-management.md, sections 1 to 3) ---

## Level of outbuilding `id` on the estate (0 when none stands).
func estate_level(id: StringName) -> int:
	var n := 0
	for p in estate:
		if p is Dictionary and str(p.get("id", "")) == str(id):
			n += int(p.get("level", 0))
	return n


## The plot (0 to 5) outbuilding `id` stands on, -1 for none.
func estate_plot_of(id: StringName) -> int:
	for k in estate.size():
		if estate[k] is Dictionary and str(estate[k].get("id", "")) == str(id):
			return k
	return -1


## What stands on plot `plot`: {id, level} or {}.
func estate_at(plot: int) -> Dictionary:
	if plot < 0 or plot >= estate.size() or not estate[plot] is Dictionary:
		return {}
	return (estate[plot] as Dictionary).duplicate()


## The orders waiting or running for this building (`plot` -1 for a castle building).
func queued_levels(kind: String, id: StringName, plot: int) -> int:
	var n := 0
	for o in orders:
		if str(o.kind) == kind and str(o.id) == str(id) and int(o.plot) == plot:
			n += 1
	return n


func orders_running() -> int:
	var n := 0
	for o in orders:
		if int(o.end) > 0:
			n += 1
	return n


## Orders the crews and the queue can hold now.
func order_room(castle: CastleConfig) -> int:
	return castle.crews_at(keep_level()) + castle.queue_size - orders.size()


## Seconds an order takes once its crew starts it, the Workshop taken off (at least 1).
func order_seconds(base: int, castle: CastleConfig) -> int:
	return maxi(base * (100 - CastleEffects.order_time_less_percent(self, castle)) / 100, 1) if base > 0 else 0


## What reaching `level` of a castle building (`plot` -1) or of an outbuilding costs: {timber, stone, gold}.
func order_cost(kind: String, id: StringName, level: int, castle: CastleConfig) -> Dictionary:
	if kind == "estate":
		return {"timber": castle.out_cost(level, &"timber"), "stone": castle.out_cost(level, &"stone"), "gold": castle.out_cost(level, &"gold")}
	return {"timber": castle.cost_of(id, level, &"timber"), "stone": castle.cost_of(id, level, &"stone"), "gold": castle.cost_of(id, level, &"gold")}


## The seconds order for `level` takes before the Workshop.
func order_base(kind: String, level: int, castle: CastleConfig) -> int:
	return castle.out_build_seconds(level) if kind == "estate" else castle.castle_build_seconds(level)


func _cost_problem(cost: Dictionary) -> String:
	for good in [&"timber", &"stone"]:
		var short: int = int(cost.get(str(good), 0)) - goods_of(good)
		if short > 0:
			return "Short of %d %s." % [short, good]
	var gold_short: int = int(cost.get("gold", 0)) - treasury
	if gold_short > 0:
		return "Short of %d gold." % gold_short
	return ""


## Why the next level of castle building `id` (after the ones queued) cannot be ordered now, "" when it can. The Keep's
## level is the one that is built, not the one that waits.
func order_problem(id: StringName, castle: CastleConfig, config: KingdomConfig) -> String:
	if not castle.has_building(id):
		return "There is no such building."
	var next := building_level(id) + queued_levels("castle", id, -1) + 1
	if next > CastleConfig.MAX_LEVEL:
		return "It is at its highest level."
	if id == CastleConfig.KEEP:
		var need := castle.keep_needs(next)
		if level(config) < need:
			return "The Kingdom must reach level %d first." % need
	elif next > building_level(CastleConfig.KEEP):
		return "The Keep must reach level %d first." % next
	var why := _cost_problem(order_cost("castle", id, next, castle))
	if why != "":
		return why
	if order_base("castle", next, castle) > 0 and order_room(castle) <= 0:
		return "The queue is full."
	return ""


## `who` orders the next level of castle building `id`: paid now, built at once when its time is 0, else it goes to the
## crew or waits in the queue. Settles first. Returns "" or the problem.
func order_castle(who: String, id: StringName, at: int, config: KingdomConfig, castle: CastleConfig) -> String:
	settle(at, castle)
	var problem := order_problem(id, castle, config)
	if problem != "":
		return problem
	var next := building_level(id) + queued_levels("castle", id, -1) + 1
	if order_base("castle", next, castle) == 0:
		return build(who, id, at, config, castle)
	_place("castle", id, next, -1, who, at, config, castle)
	return ""


## Why outbuilding `id` cannot be ordered on plot `plot` now, "" when it can.
func estate_problem(plot: int, id: StringName, castle: CastleConfig, _config: KingdomConfig) -> String:
	if plot < 0 or plot >= castle.plots():
		return "There is no such plot."
	if not castle.has_outbuilding(id):
		return "There is no such building."
	if keep_level() < castle.plot_needs(plot):
		return "This plot opens at Keep %d." % castle.plot_needs(plot)
	var here := estate_at(plot)
	var next := 1
	if not here.is_empty():
		if str(here.id) != str(id):
			return "The plot is taken."
		next = int(here.level) + queued_levels("estate", id, plot) + 1
	elif estate_plot_of(id) >= 0:
		return "It stands on another plot."
	if next > CastleConfig.MAX_OUT_LEVEL:
		return "It is at its highest level."
	if keep_level() < castle.out_needs(next):
		return "The Keep must reach level %d first." % castle.out_needs(next)
	var why := _cost_problem(order_cost("estate", id, next, castle))
	if why != "":
		return why
	if order_base("estate", next, castle) > 0 and order_room(castle) <= 0:
		return "The queue is full."
	return ""


## `who` builds outbuilding `id` on plot `plot`, or raises it a level: paid now, at once for level 1, else ordered.
func estate_build(who: String, plot: int, id: StringName, at: int, config: KingdomConfig, castle: CastleConfig) -> String:
	settle(at, castle)
	var problem := estate_problem(plot, id, castle, config)
	if problem != "":
		return problem
	var here := estate_at(plot)
	var next := 1 if here.is_empty() else int(here.level) + queued_levels("estate", id, plot) + 1
	if order_base("estate", next, castle) == 0:
		_pay(order_cost("estate", id, next, castle), who, "Built %s %d" % [castle.out_name(id), next], at, config)
		_put_plot(plot, id, next)
		return ""
	_place("estate", id, next, plot, who, at, config, castle)
	return ""


## Clears plot `plot`: the outbuilding is gone and `clear_refund_percent` of its timber and stone comes back (as much as
## the Storehouse holds). Returns "" or why not: empty, busy (an order is on the plot).
func estate_clear(plot: int, at: int, castle: CastleConfig) -> String:
	settle(at, castle)
	var here := estate_at(plot)
	if here.is_empty():
		return "empty"
	if queued_levels("estate", StringName(str(here.id)), plot) > 0:
		return "busy"
	var back := {}
	for good in [&"timber", &"stone"]:
		var sum := 0
		for lvl in range(1, int(here.level) + 1):
			sum += castle.out_cost(lvl, good)
		back[str(good)] = sum * castle.clear_refund_percent / 100
	_put_plot(plot, &"", 0)
	_refund_goods(back, castle)
	return ""


func _put_plot(plot: int, id: StringName, lvl: int) -> void:
	while estate.size() <= plot:
		estate.append({})
	estate[plot] = {} if lvl <= 0 else {"id": str(id), "level": lvl}


## Takes the price (goods now, gold from the treasury with a ledger line).
func _pay(cost: Dictionary, who: String, what: String, at: int, config: KingdomConfig) -> void:
	for good in [&"timber", &"stone"]:
		goods[str(good)] = goods_of(good) - int(cost.get(str(good), 0))
	var gold := int(cost.get("gold", 0))
	if gold > 0:
		spend(who, gold, what, at, config)
	else:
		_note(who, SPEND, 0, what, at, config)


## Puts back goods, never past the Storehouse and never taking stock away.
func _refund_goods(back: Dictionary, castle: CastleConfig) -> void:
	for good in [&"timber", &"stone", &"food"]:
		var n := int(back.get(str(good), 0))
		if n > 0:
			goods[str(good)] = maxi(goods_of(good), mini(goods_of(good) + n, storage_of(good, castle)))


func _place(kind: String, id: StringName, lvl: int, plot: int, who: String, at: int, config: KingdomConfig, castle: CastleConfig) -> void:
	var cost := order_cost(kind, id, lvl, castle)
	var name := order_name(kind, id, castle)
	_pay(cost, who, "Ordered %s %d" % [name, lvl], at, config)
	orders.append({"kind": kind, "id": str(id), "level": lvl, "plot": plot, "base": order_base(kind, lvl, castle), "start": 0, "end": 0,
		"paid": {"timber": int(cost.timber), "stone": int(cost.stone), "gold": int(cost.gold)}})
	_start_waiting(at, castle)


## Crews that are free take the waiting orders, in the order they were placed, starting at `t`.
func _start_waiting(t: int, castle: CastleConfig) -> void:
	for o in orders:
		if int(o.end) > 0:
			continue
		if orders_running() >= castle.crews_at(keep_level()):
			return
		o["start"] = maxi(t, 1)
		o["end"] = maxi(t, 1) + order_seconds(int(o.base), castle)


## Brings the crews up to `at`: every running order whose time is up is finished (in the order they end, the next one
## starting the moment its crew is free), so a queue goes on while everyone is away. Integer math, same everywhere.
func settle_orders(at: int, castle: CastleConfig) -> void:
	var guard := 0
	while guard < 64:
		guard += 1
		var best := -1
		for i in orders.size():
			var e := int(orders[i].end)
			if e > 0 and e <= at and (best < 0 or e < int(orders[best].end)):
				best = i
		if best < 0:
			break
		var done: Dictionary = orders[best]
		orders.remove_at(best)
		_finish(done, int(done.end), castle)
		_start_waiting(int(done.end), castle)
	_start_waiting(at, castle)


func _finish(o: Dictionary, at: int, castle: CastleConfig) -> void:
	var name := order_name(str(o.kind), StringName(str(o.id)), castle)
	if str(o.kind) == "estate":
		_put_plot(int(o.plot), StringName(str(o.id)), int(o.level))
	else:
		_set_level(StringName(str(o.id)), int(o.level), at, KINGDOM_CONFIG)
	_note("", ORDER, 0, "%s %d is done" % [name, int(o.level)], at, KINGDOM_CONFIG)


## The name of the building an order of `kind` is for.
func order_name(kind: String, id: StringName, castle: CastleConfig) -> String:
	return castle.out_name(id) if kind == "estate" else castle.name_of(id)


## Seconds left on a running order at `at` (its whole time for one that waits).
func order_left(o: Dictionary, at: int, castle: CastleConfig) -> int:
	return maxi(int(o.end) - at, 0) if int(o.end) > 0 else order_seconds(int(o.base), castle)


## Calls off order `index`: before it starts it pays everything back, under way `cancel_running_refund_percent`. Orders
## placed after it for the same building (the next levels) are called off too. Returns "" or "none" when there is no such order.
func order_cancel(index: int, at: int, castle: CastleConfig) -> String:
	settle(at, castle)
	if index < 0 or index >= orders.size():
		return "none"
	var first: Dictionary = orders[index]
	var gone: Array = []
	for o in orders:
		if str(o.kind) == str(first.kind) and str(o.id) == str(first.id) and int(o.plot) == int(first.plot) and int(o.level) >= int(first.level):
			gone.append(o)
	var back := {"timber": 0, "stone": 0}
	var gold := 0
	for o in gone:
		var pct := castle.cancel_running_refund_percent if int(o.end) > 0 else 100
		back.timber += int(o.paid.timber) * pct / 100
		back.stone += int(o.paid.stone) * pct / 100
		gold += int(o.paid.gold) * pct / 100
		orders.erase(o)
	_refund_goods(back, castle)
	if gold > 0:
		treasury += gold
		_note("", INCOME, gold, "An order called off", at, KINGDOM_CONFIG)
	_start_waiting(at, castle)
	return ""


## A chest's cart comes home: the Stables add their share, the goods are stored (add_goods) and the chest takes
## `chest_seconds_per_depth` x `depth` off the running order that ends first (never past `at`). Returns what was stored.
func add_cart(who: String, cart: Dictionary, depth: int, at: int, castle: CastleConfig) -> Dictionary:
	settle(at, castle)
	var more := {}
	var pct := CastleEffects.cart_percent(self, castle)
	for good in cart:
		more[str(good)] = int(cart[good]) * (100 + pct) / 100
	var stored := add_goods(who, more, at, castle)
	speed_up(clampi(depth, 0, castle.chest_depth_cap) * castle.chest_seconds_per_depth, at, castle)
	return stored


## Takes `seconds` off the running order that ends first.
func speed_up(seconds: int, at: int, castle: CastleConfig) -> void:
	if seconds <= 0:
		return
	var best := -1
	for i in orders.size():
		var e := int(orders[i].end)
		if e > 0 and (best < 0 or e < int(orders[best].end)):
			best = i
	if best >= 0:
		orders[best]["end"] = maxi(int(orders[best].end) - seconds, maxi(at, int(orders[best].start)))
	settle_orders(at, castle)


# --- Work (docs/design/trades.md, Trades step 1): integer rules, time passed in as `at` ---

func _work_rec(member: String) -> Dictionary:
	if not work.has(member):
		work[member] = {"carry": {}, "shift": {}, "session": {}, "week": {}}
	return work[member]


## The yard's building level (0 for the scaffold, which has no building).
func yard_level(yard: StringName, trade: TradeConfig = TRADE) -> int:
	if yard == TradeConfig.POND:
		return 1
	var good := trade.good_of(yard)
	return building_level(CastleConfig.producer_of(good)) if good != &"" else 0


## Pays `micro` millionths of `kind` with this member's remainder; returns the whole units due and keeps the rest.
func _work_units(rec: Dictionary, kind: String, micro: int) -> int:
	var total := int(rec.carry.get(kind, 0)) + maxi(micro, 0)
	rec.carry[kind] = total % 1000000
	return total / 1000000


## `strokes` strokes of work at `yard` by `member` (`clean` of them clean), at trade level `level` with `others` friends
## at the yard, by the clock `at`. `percent` is the share of the hands-on rate (100; a shift passes its own). Pays goods
## into the stores (the Storehouse is the limit), takes time off the running order, adds Renown and the tally, counts the
## work in a ledger line and returns {goods, good, seconds, renown, xp, strokes}. Hands-on work (percent 100) first
## settles and ends the member's shift.
func work_stroke(member: String, yard: StringName, strokes: int, clean: int, level: int, others: int, at: int,
		castle: CastleConfig, config: KingdomConfig, trade: TradeConfig = TRADE, name := "", percent := 100) -> Dictionary:
	var out := {"goods": 0, "good": "", "seconds": 0, "renown": 0, "xp": 0, "strokes": 0, "gold": 0}
	if not trade.has_yard(yard) or strokes <= 0:
		return out
	if percent >= 100:
		var shift := shift_settle(member, at, level, castle, config, trade, name, true)
		if not shift.is_empty():
			out = shift
	settle(at, castle)
	var rec := _work_rec(member)
	clean = clampi(clean, 0, strokes)
	var weighted := (strokes - clean) * 100 + clean * trade.clean_percent
	var scale := weighted * trade.multiplier(level, others) * percent
	var good := trade.good_of(yard)
	var own_goods := 0
	var own_built := 0
	var own_feasts := 0
	var own_gold := 0
	var own_kits := 0
	var own_steel := 0
	if yard == TradeConfig.STALL:
		own_gold = _work_units(rec, "gold", (trade.merchant_base_per_hour + trade.merchant_per_town_per_hour * market_towns()) * scale / trade.strokes_per_hour())
		if own_gold > 0:
			treasury += own_gold
		out["gold"] = int(out.get("gold", 0)) + own_gold
	elif yard == TradeConfig.BENCH:
		var made := _armour(rec, scale, castle, trade)
		out["timber"] = int(made.timber)
		out["stone"] = int(made.stone)
		out["kits"] = int(made.kits)
		out["blocked"] = str(made.blocked)
		own_kits = int(made.kits)
		if int(made.scale) <= 0:
			return out
		strokes = maxi(1, (strokes * int(made.scale) + scale - 1) / scale)
		scale = int(made.scale)
	elif yard == TradeConfig.FORGE:
		var forged := _temper(rec, scale, castle, trade)
		out["timber"] = int(forged.timber)
		out["stone"] = int(forged.stone)
		out["steel"] = int(forged.steel)
		out["blocked"] = str(forged.blocked)
		own_steel = int(forged.steel)
		if int(forged.scale) <= 0:
			return out
		strokes = maxi(1, (strokes * int(forged.scale) + scale - 1) / scale)
		scale = int(forged.scale)
	elif yard == TradeConfig.HEARTH:
		var cooked := _cook(rec, name, scale, at, castle, trade)
		out["food"] = int(cooked.food)
		out["feasts"] = int(cooked.feasts)
		out["nofood"] = bool(cooked.nofood)
		own_feasts = int(cooked.feasts)
		if int(cooked.scale) <= 0:
			return out
		strokes = maxi(1, (strokes * int(cooked.scale) + scale - 1) / scale)
		scale = int(cooked.scale)
	elif good != &"":
		var units := _work_units(rec, str(good), trade.field_cart(good, yard_level(yard, trade), castle) * scale / trade.strokes_per_cart())
		var stored := add_goods(member, {str(good): units}, at, castle)
		own_goods = int(stored.get(str(good), 0))
		out.goods = int(out.goods) + own_goods
		out.good = str(good)
	elif yard == TradeConfig.BUILD_YARD:
		var secs := _work_units(rec, "seconds", trade.stroke_seconds * trade.build_percent * scale / 100)
		own_built = _hammer(secs, at, castle)
		out.seconds = int(out.seconds) + own_built
	var gain := _work_units(rec, "renown", trade.renown_per_hour * scale / trade.strokes_per_hour())
	if gain > 0:
		add_renown(gain, config)
	out.renown = int(out.renown) + gain
	out.xp = int(out.xp) + _work_units(rec, "xp", strokes * trade.xp_per_stroke * 1000000 * percent / 100)
	out.strokes = int(out.strokes) + strokes
	_tally_work(member, name, own_goods, own_built, at, trade, own_feasts, own_gold, own_kits, own_steel)
	_work_line(member, name, yard, gain, at, config, trade)
	if own_gold > 0:
		_gold_line(name, yard, own_gold, at, config, trade)
	return out


## Takes up to `seconds` off the running order that ends first; returns what was really taken (0 with no order running).
func _hammer(seconds: int, at: int, castle: CastleConfig) -> int:
	if seconds <= 0:
		return 0
	var best := -1
	for i in orders.size():
		var e := int(orders[i].end)
		if e > 0 and (best < 0 or e < int(orders[best].end)):
			best = i
	if best < 0:
		return 0
	var left := maxi(int(orders[best].end) - maxi(at, int(orders[best].start)), 0)
	var taken := mini(seconds, left)
	speed_up(taken, at, castle)
	return taken


## One ledger line per work session: consecutive reports of a member at a yard less than `session_gap_seconds` apart add
## their Renown to the line the session started.
func _work_line(member: String, name: String, yard: StringName, renown_gain: int, at: int, config: KingdomConfig, trade: TradeConfig) -> void:
	var rec := _work_rec(member)
	var session: Dictionary = rec.session
	if not session.is_empty() and str(session.yard) == str(yard) and at - int(session.last) <= trade.session_gap_seconds:
		for i in range(ledger.size() - 1, -1, -1):
			var line: Dictionary = ledger[i]
			if str(line.kind) == WORK and str(line.who) == name and int(line.at) == int(session.start):
				line["amount"] = int(line.amount) + renown_gain
				session["last"] = at
				return
	rec.session = {"yard": str(yard), "start": at, "last": at}
	_note(name, WORK, renown_gain, trade.name_of(yard), at, config)


## The Merchant's gold is its own ledger line per session (kind work, what "<yard> gold"), the amount in gold.
func _gold_line(name: String, yard: StringName, gold: int, at: int, config: KingdomConfig, trade: TradeConfig) -> void:
	var what := "%s gold" % trade.name_of(yard)
	for i in range(ledger.size() - 1, maxi(ledger.size() - 6, -1), -1):
		var line: Dictionary = ledger[i]
		if str(line.kind) == WORK and str(line.what) == what and str(line.who) == name and at - int(line.at) <= trade.session_gap_seconds:
			line["amount"] = int(line.amount) + gold
			line["at"] = at
			return
	_note(name, WORK, gold, what, at, config)


## Market towns the Kingdom holds on the realm map, a capital counting as two.
func market_towns(realm_cfg: RealmConfig = REALM_CFG) -> int:
	var n := 0
	for t in map.held:
		match realm_cfg.kind_of(int(t)):
			"market_town": n += 1
			RealmConfig.CAPITAL: n += 2
	return n


# --- The Armourer (Trades step 3) ---

## The strokes' fill of the bench: each stroke takes Timber and Stone from the stores (whole units, rounded up, the credit
## left over pays the next stroke's start) and fills the kit; a full kit joins the waiting ones. Returns {scale (used), timber,
## stone, kits, blocked ("", "goods" or "rack")}.
func _armour(rec: Dictionary, scale: int, castle: CastleConfig, trade: TradeConfig) -> Dictionary:
	var out := {"scale": 0, "timber": 0, "stone": 0, "kits": 0, "blocked": ""}
	var full := trade.kit_full()
	var cost := {"timber": trade.kit_cost_micro(&"timber", building_level(CastleConfig.producer_of(&"timber")), castle),
		"stone": trade.kit_cost_micro(&"stone", building_level(CastleConfig.producer_of(&"stone")), castle)}
	var left := scale
	while left > 0 and siege_kits < trade.siege_kit_cap:
		var take := mini(left, full - bench_fill)
		for g in cost:
			if int(cost[g]) > 0:
				take = mini(take, (goods_of(StringName(g)) * 1000000 + int(rec.carry.get(g + "_credit", 0))) * full / int(cost[g]))
		if take <= 0:
			out.blocked = "goods" if out.scale == 0 else ""
			break
		for g in cost:
			var credit := int(rec.carry.get(g + "_credit", 0))
			var owed := take * int(cost[g]) / full - credit
			var units := maxi((owed + 999999) / 1000000, 0)
			rec.carry[g + "_credit"] = clampi(units * 1000000 - owed, 0, 999999)
			goods[g] = maxi(goods_of(StringName(g)) - units, 0)
			out[g] = int(out[g]) + units
		out.scale += take
		left -= take
		bench_fill += take
		if bench_fill >= full:
			bench_fill = 0
			siege_kits += 1
			out.kits += 1
	if out.scale == 0 and siege_kits >= trade.siege_kit_cap:
		out.blocked = "rack"
	return out


## The forge's strokes (Trades step 4), the Armourer's rule with its own stock: each stroke takes Timber and Stone, a full
## steel joins the waiting ones (`tempered_cap`). Returns {scale (used), timber, stone, steel, blocked ("", "goods" or "rack")}.
func _temper(rec: Dictionary, scale: int, castle: CastleConfig, trade: TradeConfig) -> Dictionary:
	var out := {"scale": 0, "timber": 0, "stone": 0, "steel": 0, "blocked": ""}
	var full := trade.temper_full()
	var cost := {"timber": trade.temper_cost_micro(&"timber", building_level(CastleConfig.producer_of(&"timber")), castle),
		"stone": trade.temper_cost_micro(&"stone", building_level(CastleConfig.producer_of(&"stone")), castle)}
	var left := scale
	while left > 0 and tempered < trade.tempered_cap:
		var take := mini(left, full - forge_fill)
		for g in cost:
			if int(cost[g]) > 0:
				take = mini(take, (goods_of(StringName(g)) * 1000000 + int(rec.carry.get(g + "_credit", 0))) * full / int(cost[g]))
		if take <= 0:
			out.blocked = "goods" if out.scale == 0 else ""
			break
		for g in cost:
			var credit := int(rec.carry.get(g + "_credit", 0))
			var owed := take * int(cost[g]) / full - credit
			var units := maxi((owed + 999999) / 1000000, 0)
			rec.carry[g + "_credit"] = clampi(units * 1000000 - owed, 0, 999999)
			goods[g] = maxi(goods_of(StringName(g)) - units, 0)
			out[g] = int(out[g]) + units
		out.scale += take
		left -= take
		forge_fill += take
		if forge_fill >= full:
			forge_fill = 0
			tempered += 1
			out.steel += 1
	if out.scale == 0 and tempered >= trade.tempered_cap:
		out.blocked = "rack"
	return out


## Why the forge cannot take a stroke now: "rack" (the most steel waits), "goods" (Timber or Stone is out), "" when it can.
func forge_blocked(member: String, castle: CastleConfig = CASTLE_CFG, trade: TradeConfig = TRADE) -> String:
	if tempered >= trade.tempered_cap:
		return "rack"
	var full := trade.temper_full()
	var rec := _work_rec(member)
	for g in ["timber", "stone"]:
		var c := trade.temper_cost_micro(StringName(g), building_level(CastleConfig.producer_of(StringName(g))), castle)
		if c > 0 and (goods_of(StringName(g)) * 1000000 + int(rec.carry.get(g + "_credit", 0))) * full / c <= 0:
			return "goods"
	return ""


## The Blacksmith spends one tempered steel on a free Recut: true when one was waiting.
func use_tempered() -> bool:
	if tempered <= 0:
		return false
	tempered -= 1
	return true


## Why the bench cannot take a stroke now: "rack" (the most kits wait), "goods" (Timber or Stone is out), "" when it can.
func bench_blocked(member: String, castle: CastleConfig = CASTLE_CFG, trade: TradeConfig = TRADE) -> String:
	if siege_kits >= trade.siege_kit_cap:
		return "rack"
	var full := trade.kit_full()
	var rec := _work_rec(member)
	for g in ["timber", "stone"]:
		var c := trade.kit_cost_micro(StringName(g), building_level(CastleConfig.producer_of(StringName(g))), castle)
		if c > 0 and (goods_of(StringName(g)) * 1000000 + int(rec.carry.get(g + "_credit", 0))) * full / c <= 0:
			return "goods"
	return ""


## The next siege takes every waiting kit: returns how many (0 when none) and empties the rack.
func use_kits() -> int:
	var n := siege_kits
	siege_kits = 0
	return n


# --- The Cook (Trades step 2) ---

## The dish the pot on the hearth holds (the first dish when no pot stands).
func pot_dish(trade: TradeConfig = TRADE) -> StringName:
	return StringName(str(pot.get("dish", TradeConfig.DISHES[0])))


## The cook picks `dish` for the next pot (one pick a pot: none once the pot has been stirred). "" or "unknown", "locked"
## (the cook's `level` is below the dish's), "started".
func pick_dish(dish: StringName, level: int, name := "", trade: TradeConfig = TRADE) -> String:
	if not trade.dish_known(dish):
		return "unknown"
	if level < trade.dish_level(dish):
		return "locked"
	if int(pot.get("filled", 0)) > 0:
		return "started"
	pot = {"dish": str(dish), "filled": 0, "cook": name}
	return ""


## `scale` of cooking (work_stroke's scale: a plain stroke at level 1 is 1,000,000): fills the pot with the Food the stores
## give. Returns {scale (what was used), food (units taken), feasts (0 or 1), nofood}. A full table or an empty larder stops it.
func _cook(rec: Dictionary, name: String, scale: int, at: int, castle: CastleConfig, trade: TradeConfig) -> Dictionary:
	var out := {"scale": 0, "food": 0, "feasts": 0, "nofood": false}
	var full := trade.pot_full()
	var per_pot := trade.pot_food_micro(building_level(CastleConfig.producer_of(&"food")), castle)
	var left := scale
	# One pot at a time (a long shift cooks several), until the table is full, the Food is out or the strokes are used.
	while left > 0 and feasts.size() < trade.table_max:
		var take := mini(left, full - int(pot.get("filled", 0)))
		# Food is taken in whole units (rounded up); the credit left over from the last unit pays the next stroke's start.
		var credit := int(rec.carry.get("food", 0))
		if per_pot > 0:
			take = mini(take, (goods_of(&"food") * 1000000 + credit) * full / per_pot)
		if take <= 0:
			out.nofood = out.scale == 0
			break
		if pot.is_empty():
			pot = {"dish": str(TradeConfig.DISHES[0]), "filled": 0, "cook": name}
		var owed := take * per_pot / full - credit
		var units := maxi((owed + 999999) / 1000000, 0)
		rec.carry["food"] = clampi(units * 1000000 - owed, 0, 999999)
		goods["food"] = maxi(goods_of(&"food") - units, 0)
		out.food += units
		out.scale += take
		left -= take
		pot["filled"] = int(pot.filled) + take
		if int(pot.filled) >= full:
			feasts.append({"dish": str(pot.dish), "servings": trade.servings, "cook": str(pot.get("cook", name))})
			pot = {}
			out.feasts += 1
	return out


## Why the hearth cannot take a stroke now: "table" (three feasts wait), "food" (the stores cannot give the next unit of
## Food), "" when it can.
func cook_blocked(member: String, castle: CastleConfig = CASTLE_CFG, trade: TradeConfig = TRADE) -> String:
	if feasts.size() >= trade.table_max:
		return "table"
	var per_pot := trade.pot_food_micro(building_level(CastleConfig.producer_of(&"food")), castle)
	var room := goods_of(&"food") * 1000000 + int(_work_rec(member).carry.get("food", 0))
	return "food" if per_pot > 0 and room * trade.pot_full() / per_pot <= 0 else ""


## The member eats one serving of the oldest feast: they are fed with its dish, replacing any dish they held. "" or "none".
func eat(member: String) -> String:
	if feasts.is_empty() or member == "":
		return "none"
	var feast: Dictionary = feasts[0]
	fed[member] = str(feast.dish)
	feast["servings"] = int(feast.servings) - 1
	if int(feast.servings) <= 0:
		feasts.pop_front()
	return ""


## The dish the member is fed with (&"" when none).
func fed_of(member: String) -> StringName:
	return StringName(str(fed.get(member, "")))


## The member's next run paid: takes the dish away and returns it (&"" when none).
func use_fed(member: String) -> StringName:
	var dish := fed_of(member)
	fed.erase(member)
	return dish


## Starts a timer shift ("leave a hand") at `yard`: ends the one running first (paying it). "" or why not (unknown).
func shift_start(member: String, yard: StringName, at: int, level: int, castle: CastleConfig, config: KingdomConfig,
		trade: TradeConfig = TRADE, name := "") -> String:
	if not trade.has_yard(yard):
		return "unknown"
	shift_settle(member, at, level, castle, config, trade, name, true)
	_work_rec(member).shift = {"yard": str(yard), "start": at, "ends": at + trade.shift_max_seconds}
	return ""


## Pays the member's shift for the time since it started or was last paid (up to its end) at `shift_percent` of the
## hands-on rate, whole strokes only. The shift ends when its time is up or `stop` is true. Returns the work_stroke result
## ({} with no shift).
func shift_settle(member: String, at: int, level: int, castle: CastleConfig, config: KingdomConfig,
		trade: TradeConfig = TRADE, name := "", stop := false) -> Dictionary:
	if not work.has(member) or work[member].shift.is_empty():
		return {}
	var rec: Dictionary = work[member]
	var shift: Dictionary = rec.shift
	var until := mini(at, int(shift.ends))
	var strokes := maxi(until - int(shift.start), 0) / maxi(trade.stroke_seconds, 1)
	var yard := StringName(str(shift.yard))
	if stop or at >= int(shift.ends):
		rec.shift = {}
	else:
		shift["start"] = int(shift.start) + strokes * trade.stroke_seconds
	if strokes <= 0:
		return {}
	return work_stroke(member, yard, strokes, 0, level, 0, at, castle, config, trade, name, trade.shift_percent)


## The member's shift ({} when none).
func shift_of(member: String) -> Dictionary:
	return work[member].shift.duplicate() if work.has(member) else {}


func _week_rec(member: String, name: String, at: int, trade: TradeConfig) -> Dictionary:
	var rec := _work_rec(member)
	var w := at / trade.week_seconds
	if int(rec.week.get("w", -1)) != w:
		rec.week = {"w": w, "name": name, "renown": 0, "goods": 0, "built": 0, "feasts": 0, "gold": 0, "kits": 0, "steel": 0}
	if name != "":
		rec.week["name"] = name
	return rec.week


func _tally_work(member: String, name: String, goods_in: int, built: int, at: int, trade: TradeConfig, pots := 0, gold := 0, kits := 0, steel := 0) -> void:
	var week := _week_rec(member, name, at, trade)
	week["goods"] = int(week.goods) + goods_in
	week["built"] = int(week.built) + built
	week["feasts"] = int(week.get("feasts", 0)) + pots
	week["gold"] = int(week.get("gold", 0)) + gold
	week["kits"] = int(week.get("kits", 0)) + kits
	week["steel"] = int(week.get("steel", 0)) + steel


## Renown a member's fighting brought in, for the week's tally.
func tally_renown(member: String, name: String, amount: int, at: int, trade: TradeConfig = TRADE) -> void:
	if amount > 0:
		var week := _week_rec(member, name, at, trade)
		week["renown"] = int(week.renown) + amount


## The "This week" rows of week `week` (`at / week_seconds`): [{member, name, renown, goods, built}], by member.
func tally(week: int) -> Array:
	var out: Array = []
	var ids: Array = work.keys()
	ids.sort()
	for member in ids:
		var w: Dictionary = work[member].week
		if not w.is_empty() and int(w.w) == week:
			out.append({"member": str(member), "name": str(w.name), "renown": int(w.renown), "goods": int(w.goods), "built": int(w.built), "feasts": int(w.get("feasts", 0)), "gold": int(w.get("gold", 0)), "kits": int(w.get("kits", 0)), "steel": int(w.get("steel", 0))})
	return out


## Why `times` swaps of `from` for `to` cannot happen, "" when they can: market (no Market), unknown, short (not enough
## of `from`), full (no room for the result).
func swap_problem(from: StringName, to: StringName, times: int, castle: CastleConfig) -> String:
	var rate := CastleEffects.swap_rate(self, castle)
	if int(rate.give) <= 0:
		return "market"
	if from == to or from not in CastleConfig.GOODS or to not in CastleConfig.GOODS or times <= 0:
		return "unknown"
	if goods_of(from) < int(rate.give) * castle.market_batch * times:
		return "short"
	if goods_of(to) + int(rate.get) * castle.market_batch * times > storage_of(to, castle):
		return "full"
	return ""


## Gives `times` x (the Market's give x the batch) of `from` for the get of `to`. Returns "" or swap_problem's.
func swap(from: StringName, to: StringName, times: int, at: int, castle: CastleConfig) -> String:
	settle(at, castle)
	var why := swap_problem(from, to, times, castle)
	if why != "":
		return why
	var rate := CastleEffects.swap_rate(self, castle)
	goods[str(from)] = goods_of(from) - int(rate.give) * castle.market_batch * times
	goods[str(to)] = goods_of(to) + int(rate.get) * castle.market_batch * times
	return ""


func sworn_of(member: String) -> Array:
	var codes: Variant = sworn.get(member, [])
	return (codes as Array).duplicate() if codes is Array else []


## `member` swears in a character (its code) at `level`. Returns "" or why not: level, limit, already.
func swear(member: String, code: String, level: int, castle: CastleConfig) -> String:
	if level < castle.sworn_min_level:
		return "level"
	var mine := sworn_of(member)
	if code in mine:
		return "already"
	if mine.size() >= castle.sworn_limit:
		return "limit"
	mine.append(code)
	sworn[member] = mine
	return ""


## The name inside a saved character code ("" when it is not one).
static func code_name(code: String) -> String:
	var json := JSON.new()
	if json.parse(code) != OK or not json.data is Dictionary:
		return ""
	return str(json.data.get("name", ""))


## `member`'s oath for the character `code` names is renewed with `code` (its current gear and level), keeping its
## place on the roll. False when that character is not sworn in or the oath already is `code`.
func refresh_sworn(member: String, code: String) -> bool:
	var name := code_name(code)
	var mine := sworn_of(member)
	if name == "":
		return false
	for k in mine.size():
		if code_name(str(mine[k])) == name:
			if str(mine[k]) == code:
				return false
			mine[k] = code
			sworn[member] = mine
			return true
	return false


func unswear(member: String, code: String) -> bool:
	var mine := sworn_of(member)
	if code not in mine:
		return false
	mine.erase(code)
	if mine.is_empty():
		sworn.erase(member)
	else:
		sworn[member] = mine
	return true


## What a battle's result does to the Kingdom: the dead leave the army, a win pays spoils into the treasury and
## Renown and opens the next threat, a loss costs a repair bill (what the treasury holds, at most). `result` is
## {won, threat, lost: {kind: count}}; the pay is the config's, never the result's. Returns {spoils, renown, repair,
## levels, lost}.
func apply_battle(result: Dictionary, who: String, at: int, config: KingdomConfig, battles: BattleConfig, ranks: Dictionary = {}) -> Dictionary:
	var threat := clampi(int(result.get("threat", 1)), 1, battles.max_threat)
	var out := {"spoils": 0, "renown": 0, "repair": 0, "levels": 0, "lost": {}, "returned": {}}
	var lost: Variant = result.get("lost", {})
	if lost is Dictionary:
		for kind in lost:
			var gone := clampi(int(lost[kind]), 0, army_count(StringName(str(kind))))
			if gone > 0 and str(kind) in army:
				army[str(kind)] = army_count(StringName(str(kind))) - gone
				out.lost[str(kind)] = gone
	if bool(result.get("won", false)):
		# Field surgeons: a share of the fallen come home after a won siege.
		var back_percent := CastleEffects.fallen_back_percent(self, CASTLE_CFG, PassiveEffects.percent(ranks, &"warlord_fallen"))
		for kind in out.lost:
			var back: int = int(out.lost[kind]) * back_percent / 100
			if back > 0:
				army[str(kind)] = army_count(StringName(str(kind))) + back
				out.returned[str(kind)] = back
		out.spoils = FeastEffects.more_gold(ranks, PassiveEffects.more(ranks, &"warlord_spoils", battles.spoils_of(threat)))
		earn("Siege spoils", out.spoils, at, config)
		out.renown = battles.renown_of(threat)
		out.levels = add_renown(out.renown, config)
		siege_open = clampi(maxi(siege_open, threat + 1), 1, battles.max_threat)
		note_deed(who, DEED_SIEGE, "Threat %d" % threat, at, config)
	else:
		out.repair = mini(PassiveEffects.less(ranks, &"warlord_repair", battles.repair_of(threat)), treasury)
		spend(who, out.repair, "Repairs", at, config)
	return out


## The Keep's level, which sets the land limit.
func keep_level() -> int:
	return building_level(&"keep")


## The realm settled to `at`: Hold, raids and chests settled, a governor whose oath was withdrawn sent home, an attack
## left open too long ended as lost, and (with `castle`) the goods and Renown the Yields made put in the stores, up to
## the Storehouse. Without `castle` they wait in map.owed.
func realm_settle(at: int, realm_cfg: RealmConfig, castle: CastleConfig = null) -> void:
	map.expire_attack(at, realm_cfg)
	for t in map.governors.keys():
		var g: Dictionary = map.governors[t]
		if not _is_sworn(str(g.member), str(g.code)):
			map.governors.erase(t)
	map.settle(at, realm_cfg)
	if castle != null and not map.owed.is_empty():
		var stock := map.owed.duplicate()
		var renown_made := int(stock.get("renown", 0))
		stock.erase("renown")
		add_goods("", stock, at, castle)
		renown += renown_made
		map.owed = {}


func _is_sworn(member: String, code: String) -> bool:
	var name := code_name(code)
	for c in sworn_of(member):
		if str(c) == code or (name != "" and code_name(str(c)) == name):
			return true
	return false


## Opens every chest of the realm into the treasury, with a ledger line (kind "realm"). Returns the gold.
func realm_collect(who: String, at: int, realm_cfg: RealmConfig, config: KingdomConfig, castle: CastleConfig = null) -> int:
	realm_settle(at, realm_cfg, castle)
	var gold := map.collect(at, realm_cfg)
	if gold > 0:
		treasury += gold
		_note(who, REALM, gold, "Realm gold", at, config)
	return gold


## `who` buys the next level of `track` ("yield", "fort", "garrison") for `territory`: gold from the treasury, goods
## from the stores. Returns "" or why not: not_held, track, max, keep (the Keep's level caps it, at least 1), gold, goods.
func realm_upgrade(territory: int, track: String, who: String, at: int, realm_cfg: RealmConfig, config: KingdomConfig, castle: CastleConfig = null) -> String:
	realm_settle(at, realm_cfg, castle)
	if castle != null:
		settle(at, castle)
	if not map.is_held(territory):
		return "not_held"
	if track not in RealmState.TRACKS:
		return "track"
	var next := map.track_level(territory, track) + 1
	if next > realm_cfg.max_track_level:
		return "max"
	if next > maxi(keep_level(), 1):
		return "keep"
	var cost := realm_cfg.track_cost(track, next)
	if int(cost.get("gold", 0)) > treasury:
		return "gold"
	for good in CastleConfig.GOODS:
		if int(cost.get(str(good), 0)) > goods_of(good):
			return "goods"
	for good in CastleConfig.GOODS:
		if int(cost.get(str(good), 0)) > 0:
			goods[str(good)] = goods_of(good) - int(cost[str(good)])
	spend(who, int(cost.get("gold", 0)), "Upgraded %s %d" % [track, next], at, config)
	map.set_track(territory, track, next)
	map._log("upgraded", territory, 0, at, realm_cfg, next, track)
	return ""


## `member` stations the sworn fighter `code` as governor of `territory`. Returns "" or why not: not_held, not_sworn (not on
## the Kingdom's roll under that member), taken (it has a governor), busy (the fighter governs elsewhere).
func realm_govern(territory: int, member: String, code: String, at: int, realm_cfg: RealmConfig, castle: CastleConfig = null) -> String:
	realm_settle(at, realm_cfg, castle)
	if not map.is_held(territory):
		return "not_held"
	if not _is_sworn(member, code):
		return "not_sworn"
	if map.governors.has(territory):
		return "taken"
	if map.governing(member, code) >= 0:
		return "busy"
	map.governors[territory] = {"member": member, "code": code}
	return ""


## Sends the governor of `territory` home (only the member who posted it). Returns "" or not_held, none, not_yours.
func realm_ungovern(territory: int, member: String, at: int, realm_cfg: RealmConfig, castle: CastleConfig = null) -> String:
	realm_settle(at, realm_cfg, castle)
	if not map.is_held(territory):
		return "not_held"
	if not map.governors.has(territory):
		return "none"
	if str(map.governors[territory].member) != member:
		return "not_yours"
	map.governors.erase(territory)
	return ""


## Locks the raid in the air for a played defence. Returns the defence kit (RealmState.begin_defence) or {}.
func realm_begin_defence(at: int, realm_cfg: RealmConfig, castle: CastleConfig = null) -> Dictionary:
	realm_settle(at, realm_cfg, castle)
	var outpost := map.begin_defence(at, realm_cfg)
	if not outpost.is_empty():
		outpost["kits"] = use_kits()
	return outpost


## Ends the played defence. The dead leave the army; a win pays spoils like a defence siege (apply_battle at the raid's
## threat) and beats the raid; a loss is a lost raid. Returns apply_battle's pay (a loss pays nothing) plus "territory",
## "won" and "land_lost"; {} when no defence was begun (or it already timed out as lost).
func realm_settle_defence(won: bool, lost: Dictionary, who: String, at: int, realm_cfg: RealmConfig, config: KingdomConfig, battles: BattleConfig, castle: CastleConfig = null, ranks: Dictionary = {}) -> Dictionary:
	realm_settle(at, realm_cfg, castle)
	if map.raid.is_empty() or int(map.raid.begun_at) < 0:
		return {}
	var threat := int(map.raid.threat)
	var paid := {"spoils": 0, "renown": 0, "repair": 0, "levels": 0, "lost": {}}
	if won:
		paid = apply_battle({"won": true, "threat": threat, "lost": lost}, who, at, config, battles, ranks)
	else:
		for kind in lost:
			var gone := clampi(int(lost[kind]), 0, army_count(StringName(str(kind))))
			if gone > 0 and str(kind) in army:
				army[str(kind)] = army_count(StringName(str(kind))) - gone
				paid.lost[str(kind)] = gone
	var ended := map.end_defence(won, at, realm_cfg)
	paid["territory"] = int(ended.get("territory", -1))
	paid["won"] = won
	paid["land_lost"] = bool(ended.get("land_lost", false))
	return paid


## "" when the Kingdom may attack `territory` (and the attack is begun), else the reason (RealmState.can_attack).
func realm_begin_attack(territory: int, at: int, realm_cfg: RealmConfig) -> String:
	realm_settle(at, realm_cfg)
	return map.begin_attack(territory, keep_level(), realm_cfg, at)


## Ends the open attack: the dead leave the army and a win pays spoils like a defence siege (apply_battle at the
## territory's threat), then the land is taken. Returns apply_battle's pay plus "territory"; {} when no attack is open.
func realm_settle_attack(won: bool, lost: Dictionary, who: String, at: int, realm_cfg: RealmConfig, config: KingdomConfig, battles: BattleConfig, ranks: Dictionary = {}) -> Dictionary:
	realm_settle(at, realm_cfg)
	var t := map.attacking
	if t < 0:
		return {}
	var paid := apply_battle({"won": won, "threat": realm_cfg.threat_of(t), "lost": lost}, who, at, config, battles, ranks)
	map.end_attack(won, at, realm_cfg)
	paid["territory"] = t
	if won:
		note_deed(who, DEED_LAND, ("%s %s" % [realm_cfg.land_of(t), realm_cfg.kind_of(t)]).replace("_", " "), at, config)
	return paid


func to_dict() -> Dictionary:
	var out := {"treasury": treasury, "renown": renown, "ledger": ledger.duplicate(true), "claimed": claimed.duplicate()}
	if not army.is_empty():
		out["army"] = army.duplicate()
	if siege_open > 1:
		out["siege_open"] = siege_open
	if produced_at > 0:
		out["produced_at"] = produced_at
	if not goods.is_empty():
		out["goods"] = goods.duplicate()
	if not buildings.is_empty():
		out["buildings"] = buildings.duplicate()
	if not sworn.is_empty():
		out["sworn"] = sworn.duplicate(true)
	if not orders.is_empty():
		out["orders"] = orders.duplicate(true)
	for p in estate:
		if p is Dictionary and not p.is_empty():
			out["estate"] = estate.duplicate(true)
			break
	if not tree_ranks().is_empty():
		out["tree"] = {"ranks": tree_ranks()}
	if not work.is_empty():
		out["work"] = work.duplicate(true)
	if not feasts.is_empty():
		out["feasts"] = feasts.duplicate(true)
	if not pot.is_empty():
		out["pot"] = pot.duplicate()
	if not fed.is_empty():
		out["fed"] = fed.duplicate()
	if siege_kits > 0:
		out["siege_kits"] = siege_kits
	if bench_fill > 0:
		out["bench_fill"] = bench_fill
	if tempered > 0:
		out["tempered"] = tempered
	if forge_fill > 0:
		out["forge_fill"] = forge_fill
	if not deeds.is_empty():
		out["deeds"] = deeds.duplicate(true)
	if not map.held.is_empty() or map.attacking >= 0 or not map.news.is_empty() or not map.owed.is_empty():
		out["map"] = map.to_dict()
	return out


static func from_dict(d: Variant) -> KingdomState:
	var s := KingdomState.new()
	if not d is Dictionary:
		return s
	s.treasury = maxi(int(d.get("treasury", 0)), 0)
	s.renown = maxi(int(d.get("renown", 0)), 0)
	var lines: Variant = d.get("ledger", [])
	if lines is Array:
		for e in lines:
			if e is Dictionary:
				s.ledger.append({"who": str(e.get("who", "")), "kind": str(e.get("kind", "")),
					"amount": maxi(int(e.get("amount", 0)), 0), "what": str(e.get("what", "")), "at": int(e.get("at", 0))})
	var took: Variant = d.get("claimed", {})
	if took is Dictionary:
		for member in took:
			s.claimed[str(member)] = maxi(int(took[member]), 1)
	# Saves from before the army have neither key: no soldiers, the first threat.
	var soldiers: Variant = d.get("army", {})
	if soldiers is Dictionary:
		for kind in soldiers:
			if str(kind) in BattleConfig.KINDS and int(soldiers[kind]) > 0:
				s.army[str(kind)] = int(soldiers[kind])
	s.siege_open = maxi(int(d.get("siege_open", 1)), 1)
	# Saves from before the realm have no map: an empty realm.
	var land: Variant = d.get("map", {})
	if land is Dictionary:
		s.map = RealmState.from_dict(land)
	# Saves from before the castle have none of these: no goods yet (the first settle grants the start), no buildings.
	s.produced_at = maxi(int(d.get("produced_at", 0)), 0)
	var stock: Variant = d.get("goods", {})
	if stock is Dictionary:
		for good in CastleConfig.GOODS:
			if stock.has(str(good)):
				s.goods[str(good)] = maxi(int(stock[str(good)]), 0)
	var built: Variant = d.get("buildings", {})
	if built is Dictionary:
		for id in CastleConfig.BUILDINGS:
			if int(built.get(str(id), 0)) > 0:
				s.buildings[str(id)] = clampi(int(built[str(id)]), 0, CastleConfig.MAX_LEVEL)
	var grown: Variant = d.get("tree", {})
	if grown is Dictionary and grown.get("ranks") is Dictionary:
		var ranks := {}
		for id in grown.ranks:
			if TREE.has_passive(StringName(str(id))) and int(grown.ranks[id]) > 0:
				ranks[str(id)] = clampi(int(grown.ranks[id]), 0, PassiveTreeConfig.MAX_RANK)
		if not ranks.is_empty():
			s.tree = {"ranks": ranks}
			# A save never holds more ranks than the Kingdom's level pays for: the extra are taken back.
			if s.tree_spent() > s.tree_points_total():
				s.tree = {}
	# Saves from before castle management have no orders and an empty estate.
	var plots: Variant = d.get("estate", [])
	if plots is Array:
		for p in plots:
			var id := StringName(str(p.get("id", ""))) if p is Dictionary else &""
			if s.estate.size() >= CASTLE_CFG.plots():
				break
			if id in CastleConfig.OUTBUILDINGS and int(p.get("level", 0)) > 0 and s.estate_plot_of(id) < 0:
				s.estate.append({"id": str(id), "level": clampi(int(p.level), 1, CastleConfig.MAX_OUT_LEVEL)})
			else:
				s.estate.append({})
	var queue: Variant = d.get("orders", [])
	if queue is Array:
		for o in queue:
			if o is Dictionary and str(o.get("kind", "")) in ["castle", "estate"] and int(o.get("level", 0)) > 0 and s.orders.size() < 16:
				var paid: Variant = o.get("paid", {})
				var pay: Dictionary = paid if paid is Dictionary else {}
				s.orders.append({"kind": str(o.kind), "id": str(o.get("id", "")), "level": int(o.level), "plot": int(o.get("plot", -1)),
					"base": maxi(int(o.get("base", 0)), 0), "start": maxi(int(o.get("start", 0)), 0), "end": maxi(int(o.get("end", 0)), 0),
					"paid": {"timber": maxi(int(pay.get("timber", 0)), 0), "stone": maxi(int(pay.get("stone", 0)), 0), "gold": maxi(int(pay.get("gold", 0)), 0)}})
	s._refund_old_yard(d)
	# Saves from before trades have no work: nothing carried, no shift, an empty week.
	var worked: Variant = d.get("work", {})
	if worked is Dictionary:
		for member in worked:
			if worked[member] is Dictionary:
				s.work[str(member)] = _work_from(worked[member])
	# Saves from before the Cook have no feasts, pot or fed.
	var table: Variant = d.get("feasts", [])
	if table is Array:
		for f in table:
			if f is Dictionary and TRADE.dish_known(StringName(str(f.get("dish", "")))) and int(f.get("servings", 0)) > 0 and s.feasts.size() < TRADE.table_max:
				s.feasts.append({"dish": str(f.dish), "servings": mini(int(f.servings), TRADE.servings), "cook": str(f.get("cook", ""))})
	var stove: Variant = d.get("pot", {})
	if stove is Dictionary and TRADE.dish_known(StringName(str(stove.get("dish", "")))):
		s.pot = {"dish": str(stove.dish), "filled": clampi(int(stove.get("filled", 0)), 0, TRADE.pot_full() - 1), "cook": str(stove.get("cook", ""))}
	# Saves from before the Armourer have no kits.
	s.siege_kits = clampi(int(d.get("siege_kits", 0)), 0, TRADE.siege_kit_cap)
	s.bench_fill = clampi(int(d.get("bench_fill", 0)), 0, TRADE.kit_full() - 1)
	# Saves from before the Smith have no steel.
	s.tempered = clampi(int(d.get("tempered", 0)), 0, TRADE.tempered_cap)
	s.forge_fill = clampi(int(d.get("forge_fill", 0)), 0, TRADE.temper_full() - 1)
	# Saves from before the shared castle have no deeds.
	var done: Variant = d.get("deeds", [])
	if done is Array:
		for e in done:
			if e is Dictionary and str(e.get("kind", "")) in DEED_KINDS and str(e.get("what", "")) != "" and s.deeds.size() < KINGDOM_CONFIG.deed_lines:
				s.deeds.append({"who": str(e.get("who", "")), "kind": str(e.kind), "what": str(e.what), "at": int(e.get("at", 0)), "times": maxi(int(e.get("times", 1)), 1)})
	var eaten: Variant = d.get("fed", {})
	if eaten is Dictionary:
		for member in eaten:
			if TRADE.dish_known(StringName(str(eaten[member]))):
				s.fed[str(member)] = str(eaten[member])
	var oaths: Variant = d.get("sworn", {})
	if oaths is Dictionary:
		for member in oaths:
			if oaths[member] is Array:
				var codes: Array = []
				for c in oaths[member]:
					codes.append(str(c))
				if not codes.is_empty():
					s.sworn[str(member)] = codes
	return s


static func _work_from(r: Dictionary) -> Dictionary:
	var out := {"carry": {}, "shift": {}, "session": {}, "week": {}}
	var carry: Variant = r.get("carry", {})
	if carry is Dictionary:
		for kind in carry:
			out.carry[str(kind)] = clampi(int(carry[kind]), 0, 999999)
	var shift: Variant = r.get("shift", {})
	if shift is Dictionary and TRADE.has_yard(StringName(str(shift.get("yard", "")))) and int(shift.get("ends", 0)) > 0:
		out.shift = {"yard": str(shift.yard), "start": maxi(int(shift.get("start", 0)), 0), "ends": int(shift.ends)}
	var session: Variant = r.get("session", {})
	if session is Dictionary and not session.is_empty():
		out.session = {"yard": str(session.get("yard", "")), "start": int(session.get("start", 0)), "last": int(session.get("last", 0))}
	var week: Variant = r.get("week", {})
	if week is Dictionary and not week.is_empty():
		out.week = {"w": int(week.get("w", 0)), "name": str(week.get("name", "")), "renown": maxi(int(week.get("renown", 0)), 0),
			"goods": maxi(int(week.get("goods", 0)), 0), "built": maxi(int(week.get("built", 0)), 0), "feasts": maxi(int(week.get("feasts", 0)), 0), "gold": maxi(int(week.get("gold", 0)), 0), "kits": maxi(int(week.get("kits", 0)), 0), "steel": maxi(int(week.get("steel", 0)), 0)}
	return out


## Courtyard levels were retired 2026-12-03 (the Great Tree holds those perks): a save that still has them gets what it
## paid for levels 2 to 5, and the full price of the "yard" orders still queued, back once, in the treasury and the goods
## (they may pass the Storehouse this once), with one ledger line. The next save no longer holds them, so it cannot
## repeat. `d` is the old save's dictionary.
func _refund_old_yard(d: Dictionary) -> void:
	var back := {"timber": 0, "stone": 0, "gold": 0}
	var raised: Variant = d.get("yard", {})
	if raised is Dictionary:
		for id in CastleConfig.OLD_YARD:
			var level := clampi(int(raised.get(str(id), 1)), 1, 5)
			for good in back:
				back[good] += CASTLE_CFG.yard_refund_total(level, StringName(good))
	var queue: Variant = d.get("orders", [])
	if queue is Array:
		for o in queue:
			if o is Dictionary and str(o.get("kind", "")) == "yard" and o.get("paid") is Dictionary:
				for good in back:
					back[good] += maxi(int(o.paid.get(good, 0)), 0)
	if int(back.timber) + int(back.stone) + int(back.gold) <= 0:
		return
	goods["timber"] = goods_of(&"timber") + int(back.timber)
	goods["stone"] = goods_of(&"stone") + int(back.stone)
	treasury += int(back.gold)
	_note("", INCOME, int(back.gold), "Courtyard levels refunded", produced_at, KINGDOM_CONFIG)
