extends SceneTree
## The castle's pace, read from the data with the real rules (docs/design/castle.md): the day each Keep level is
## reached by a Kingdom that logs in once a day, plays `hours` each, opens `chests` chests an hour at monster level
## `ml` and chest depth `depth`, and raises every other building to the Keep's level before the next Keep level.
## Gold and the Kingdom's level are taken as never short (the gold each Keep level has cost is printed).
##   godot --headless --path . --script res://tools/castle_sim.gd -- hours=1 members=1 chests=4 ml=15 depth=2 days=120
## Target (Proposed): solo at 1 hour a day reaches Keep 5 in about two weeks and Keep 10 in about three months;
## a Kingdom of four about twice as fast.

const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const OTHERS: Array[StringName] = [&"lumber_camp", &"quarry", &"storehouse", &"farm", &"barracks", &"walls", &"watchtower"]
const HOUR := 3600


func _init() -> void:
	var o := {"hours": 1, "members": 1, "chests": 4, "ml": 15, "depth": 2, "days": 120}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = maxi(int(kv[1]), 0)
	var k := KingdomState.new()
	k.renown = 1 << 40
	k.treasury = 1 << 40
	var gold0: int = k.treasury
	var at := 1000
	var reached := {}
	var carted := 0
	for day in range(1, int(o.days) + 1):
		k.settle(at, CASTLE)
		_build_all(k, at)
		for h in int(o.hours):
			for c in int(o.chests) * int(o.members):
				var cart: Dictionary = CASTLE.cart_for(int(o.ml), int(o.depth))
				carted += int(cart.get("timber", 0))
				k.add_goods("sim", cart, at, CASTLE)
				_build_all(k, at)
			at += HOUR
			k.settle(at, CASTLE)
		at += (24 - int(o.hours)) * HOUR
		var keep := k.building_level(CastleConfig.KEEP)
		if not reached.has(keep):
			reached[keep] = [day, gold0 - k.treasury]
	print("hours=%d members=%d chests/h=%d ml=%d depth=%d (timber carted %d)" % [o.hours, o.members, o.chests, o.ml, o.depth, carted])
	for lvl in range(1, CastleConfig.MAX_LEVEL + 1):
		if reached.has(lvl):
			print("  Keep %d: day %d, gold spent so far %d" % [lvl, reached[lvl][0], reached[lvl][1]])
		else:
			print("  Keep %d: not in %d days" % [lvl, o.days])
	quit()


## Raises what it can: the Keep first, then every other building still under the Keep's level, lowest first.
func _build_all(k: KingdomState, at: int) -> void:
	var built := true
	while built:
		built = false
		var keep := k.building_level(CastleConfig.KEEP)
		var behind := false
		var order := OTHERS.duplicate()
		order.sort_custom(func(a, b): return k.building_level(a) < k.building_level(b))
		for id in order:
			if k.building_level(id) < keep:
				behind = true
				if k.build("sim", id, at, KINGDOM, CASTLE) == "":
					built = true
					break
		if not built and not behind and k.build("sim", CastleConfig.KEEP, at, KINGDOM, CASTLE) == "":
			built = true
