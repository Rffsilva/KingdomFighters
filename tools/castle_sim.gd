extends SceneTree
## The castle's pace, read from the data with the real rules (docs/design/castle.md, castle-management.md): the day each Keep
## level is reached by a Kingdom that logs in once a day, plays `hours` each, opens `chests` chests an hour at monster level
## `ml` and chest depth `depth` (each chest's cart also takes ten minutes x depth off the running order), and orders through
## the crew's queue (build time, one crew and a second at Keep 8, the Workshop, the estate). Gold and the Kingdom's level are
## taken as never short (the gold spent so far is printed).
##   mode=all      raises every castle building to the Keep's level before the next Keep level (the whole castle);
##   mode=steward  follows the Steward's advice (RealmAdvice: the Keep first, the default estate, then the rest).
##   godot --headless --path . --script res://tools/castle_sim.gd -- hours=1 members=1 chests=4 ml=15 depth=2 days=400 mode=all
## Target (Proposed): solo at 1 hour a day reaches Keep 5 in about two weeks and Keep 10 in about three months (if Keep 10
## takes over about 150 days, every build time is shortened by the same share: TIME_SCALE in tools/gen_castle_config.py).

const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const OTHERS: Array[StringName] = [&"lumber_camp", &"quarry", &"storehouse", &"farm", &"barracks", &"walls", &"watchtower"]
const HOUR := 3600
var _mode := "all"


func _init() -> void:
	var o := {"hours": 1, "members": 1, "chests": 4, "ml": 15, "depth": 2, "days": 400}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and kv[0] == "mode":
			_mode = kv[1]
		elif kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = maxi(int(kv[1]), 0)
	var k := KingdomState.new()
	k.renown = 1 << 40
	k.treasury = 1 << 40
	var gold0: int = k.treasury
	var at := 1000
	var reached := {}
	var carted := 0
	var estate_day := {}
	for day in range(1, int(o.days) + 1):
		k.settle(at, CASTLE)
		_order_all(k, at)
		for h in int(o.hours):
			for c in int(o.chests) * int(o.members):
				var cart: Dictionary = CASTLE.cart_for(int(o.ml), int(o.depth))
				carted += int(cart.get("timber", 0))
				k.add_cart("sim", cart, int(o.depth), at, CASTLE)
				_order_all(k, at)
			at += HOUR
			k.settle(at, CASTLE)
			_order_all(k, at)
		at += (24 - int(o.hours)) * HOUR
		k.settle(at, CASTLE)
		var keep := k.building_level(CastleConfig.KEEP)
		if not reached.has(keep):
			reached[keep] = [day, gold0 - k.treasury]
		for id in RealmAdvice.DEFAULT_ESTATE:
			if k.estate_level(id) >= 3 and not estate_day.has(str(id)):
				estate_day[str(id)] = day
	print("mode=%s hours=%d members=%d chests/h=%d ml=%d depth=%d (timber carted %d)" % [_mode, o.hours, o.members, o.chests, o.ml, o.depth, carted])
	for lvl in range(1, CastleConfig.MAX_LEVEL + 1):
		if reached.has(lvl):
			print("  Keep %d: day %d, gold spent so far %d" % [lvl, reached[lvl][0], reached[lvl][1]])
		else:
			print("  Keep %d: not in %d days" % [lvl, o.days])
	var estate: Array[String] = []
	for p in k.estate:
		estate.append("%s %d" % [p.get("id", "-"), int(p.get("level", 0))] if not p.is_empty() else "-")
	print("  estate at the end: ", ", ".join(estate))
	var yard: Array[String] = []
	for id in CastleConfig.YARD:
		yard.append("%s %d" % [id, k.yard_level(id)])
	print("  courtyard at the end: ", ", ".join(yard))
	# The gold the buildings cost in total (castle management part 4): the castle's eight against the six stops.
	var castle_gold := 0
	for id in CastleConfig.BUILDINGS:
		for lvl in range(1, CastleConfig.MAX_LEVEL + 1):
			castle_gold += CASTLE.cost_of(id, lvl, &"gold")
	var yard_gold := 0
	for id in CastleConfig.YARD:
		for lvl in range(2, CastleConfig.MAX_YARD_LEVEL + 1):
			yard_gold += CASTLE.yard_level_cost(lvl, &"gold")
	print("  gold in total: the castle's %d buildings to level %d %d, the %d courtyard buildings to level %d %d" % [
		CastleConfig.BUILDINGS.size(), CastleConfig.MAX_LEVEL, castle_gold, CastleConfig.YARD.size(), CastleConfig.MAX_YARD_LEVEL, yard_gold])
	quit()


func _order_all(k: KingdomState, at: int) -> void:
	if _mode == "steward":
		var guard := 0
		while guard < 30:
			guard += 1
			var best := RealmAdvice.best_order(k, CASTLE, KINGDOM)
			if best.kind not in ["castle", "estate", "yard"]:
				return
			var id := StringName(str(best.id))
			var why := k.order_castle("sim", id, at, KINGDOM, CASTLE) if best.kind == "castle" else (k.yard_build("sim", id, at, KINGDOM, CASTLE) if best.kind == "yard" else k.estate_build("sim", int(best.plot), id, at, KINGDOM, CASTLE))
			if why != "":
				return
		return
	# mode=all: the Keep once every other building stands at its level, else the one furthest behind.
	var built := true
	while built:
		built = false
		var keep := k.building_level(CastleConfig.KEEP)
		var behind := false
		var order := OTHERS.duplicate()
		order.sort_custom(func(a, b): return k.building_level(a) + k.queued_levels("castle", a, -1) < k.building_level(b) + k.queued_levels("castle", b, -1))
		for id in order:
			if k.building_level(id) + k.queued_levels("castle", id, -1) < keep:
				behind = true
				if k.order_castle("sim", id, at, KINGDOM, CASTLE) == "":
					built = true
					break
		if not built and not behind and k.queued_levels("castle", CastleConfig.KEEP, -1) == 0 and k.order_castle("sim", CastleConfig.KEEP, at, KINGDOM, CASTLE) == "":
			built = true
