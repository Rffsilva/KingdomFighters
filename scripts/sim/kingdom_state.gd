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
## The castle's passive tree (docs/design/castle-management.md, section 5), by member key: {"earned": Renown the member
## paid in, "ranks": {passive id: rank}}. Old saves have none.
var tree: Dictionary = {}

const TREE: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")


# --- The passive tree (docs/design/castle-management.md, section 5) ---

## `amount` Renown `member` paid in, which earns tree points (one per `point_xp`). Returns the points gained.
func tree_credit(member: String, amount: int, config: PassiveTreeConfig = TREE) -> int:
	if amount <= 0 or member == "":
		return 0
	var before := tree_points_total(member, config)
	var entry := _tree_entry(member)
	entry["earned"] = int(entry.earned) + amount
	return tree_points_total(member, config) - before


func _tree_entry(member: String) -> Dictionary:
	if not tree.has(member):
		tree[member] = {"earned": 0, "ranks": {}}
	return tree[member]


## Every point `member` has earned, spent or not.
func tree_points_total(member: String, config: PassiveTreeConfig = TREE) -> int:
	return int(tree.get(member, {}).get("earned", 0)) / maxi(config.point_xp, 1)


## `member`'s ranks: {passive id: rank} (a copy; empty when none).
func tree_ranks(member: String) -> Dictionary:
	var r: Variant = tree.get(member, {}).get("ranks", {})
	return (r as Dictionary).duplicate() if r is Dictionary else {}


func tree_rank(member: String, id: StringName) -> int:
	return int(tree_ranks(member).get(str(id), 0))


func tree_spent(member: String) -> int:
	var n := 0
	var r := tree_ranks(member)
	for id in r:
		n += int(r[id])
	return n


## Points `member` has earned and not spent.
func tree_points(member: String, config: PassiveTreeConfig = TREE) -> int:
	return maxi(tree_points_total(member, config) - tree_spent(member), 0)


## Why `member` cannot take a rank of `id` now, "" when they can: unknown, max, locked (the passive above holds fewer
## than `gate_ranks`), points.
func tree_problem(member: String, id: StringName, config: PassiveTreeConfig = TREE) -> String:
	if not config.has_passive(id):
		return "unknown"
	if tree_rank(member, id) >= PassiveTreeConfig.MAX_RANK:
		return "max"
	var up := config.above(id)
	if up != &"" and tree_rank(member, up) < config.gate_ranks:
		return "locked"
	if tree_points(member, config) <= 0:
		return "points"
	return ""


## `member` puts one point into `id`. Returns "" or the problem (see tree_problem).
func tree_buy(member: String, id: StringName, config: PassiveTreeConfig = TREE) -> String:
	var problem := tree_problem(member, id, config)
	if problem != "":
		return problem
	var entry := _tree_entry(member)
	entry.ranks[str(id)] = tree_rank(member, id) + 1
	return ""


## Takes back every point `member` spent (free, at any time). Returns how many.
func tree_refund(member: String) -> int:
	var n := tree_spent(member)
	if tree.has(member):
		tree[member]["ranks"] = {}
	return n


## Spends the waiting points: in the branch with the most ranks (Delver when none), always on the open passive with the
## fewest ranks, then the next branch when one is full. Returns the ranks bought.
func tree_recommend(member: String, config: PassiveTreeConfig = TREE) -> int:
	var bought := 0
	var ranks := tree_ranks(member)
	var order: Array = []
	for b in config.branch_ids():
		var n := 0
		for id in config.passives_of(b):
			n += int(ranks.get(str(id), 0))
		order.append([b, n])
	order.sort_custom(func(a, c): return a[1] > c[1])
	for pair in order:
		while tree_points(member, config) > 0:
			var pick := &""
			for id in config.passives_of(pair[0]):
				if tree_problem(member, id, config) == "" and (pick == &"" or tree_rank(member, id) < tree_rank(member, pick)):
					pick = id
			if pick == &"":
				break
			tree_buy(member, pick, config)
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
	return castle.storage_at(building_level(&"storehouse"))


## Units of `good` made an hour.
func production_of(good: StringName, castle: CastleConfig) -> int:
	var maker := CastleConfig.producer_of(good)
	return 0 if maker == &"" else castle.production_at(good, building_level(maker))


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
	if hours <= 0:
		return
	produced_at += hours * 3600
	for good in CastleConfig.GOODS:
		var have := goods_of(good)
		goods[str(good)] = maxi(have, mini(have + production_of(good, castle) * hours, storage_of(good, castle)))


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
	buildings[str(id)] = next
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
		var back_percent := PassiveEffects.percent(ranks, &"warlord_fallen")
		for kind in out.lost:
			var back: int = int(out.lost[kind]) * back_percent / 100
			if back > 0:
				army[str(kind)] = army_count(StringName(str(kind))) + back
				out.returned[str(kind)] = back
		out.spoils = PassiveEffects.more(ranks, &"warlord_spoils", battles.spoils_of(threat))
		earn("Siege spoils", out.spoils, at, config)
		out.renown = battles.renown_of(threat)
		out.levels = add_renown(out.renown, config)
		siege_open = clampi(maxi(siege_open, threat + 1), 1, battles.max_threat)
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
	return map.begin_defence(at, realm_cfg)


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
	if not tree.is_empty():
		out["tree"] = tree.duplicate(true)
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
	if grown is Dictionary:
		for member in grown:
			if not grown[member] is Dictionary:
				continue
			var ranks := {}
			var given: Variant = grown[member].get("ranks", {})
			if given is Dictionary:
				for id in given:
					if TREE.has_passive(StringName(str(id))) and int(given[id]) > 0:
						ranks[str(id)] = clampi(int(given[id]), 0, PassiveTreeConfig.MAX_RANK)
			s.tree[str(member)] = {"earned": maxi(int(grown[member].get("earned", 0)), 0), "ranks": ranks}
			# A save never holds more ranks than the points earned: the extra are taken back.
			if s.tree_spent(str(member)) > s.tree_points_total(str(member)):
				s.tree[str(member)]["ranks"] = {}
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
