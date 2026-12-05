extends SceneTree
## Golden trace of KingdomState for the TypeScript port (migration, runners slice).
##   godot --headless --path . --script res://tools/golden/trace_kingdom.gd -- <out.json>
## A scenario is a list of ops {m: method, a: [args]}; an argument "@kingdom", "@castle", "@trade", "@realm", "@battle" or
## "@tree" stands for that config resource. The script writes the ops it chose (seeded here, replayed there), each op's
## return value, and the whole state (to_dict) every `CHECK_EVERY` ops and at the end.

const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const TRADE: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")
const TREE: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
const SCENARIOS := 8
const OPS := 260
const CHECK_EVERY := 20
const MEMBERS := ["ana", "bo", "cy"]
const CODES := ["ana#1", "bo#1", "cy#1", "cy#2"]
const T0 := 1_800_000_000

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_kingdom.json"
	var scenarios: Array = []
	for s in SCENARIOS:
		scenarios.append(_scenario(1000 + s))
	GoldenCodec.write(out_path, {"scenarios": scenarios})
	quit(0)


func _config_of(token: String) -> Variant:
	match token:
		"@kingdom": return KINGDOM
		"@castle": return CASTLE
		"@trade": return TRADE
		"@realm": return REALM
		"@battle": return BATTLE
		"@tree": return TREE
	return token


func _resolve(args: Array) -> Array:
	var out: Array = []
	for a in args:
		out.append(_config_of(a) if a is String and a.begins_with("@") else a)
	return out


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


## One random op for the state at time `at`.
func _op(at: int, st: KingdomState) -> Dictionary:
	var who: String = _pick(MEMBERS)
	var building: StringName = _pick(CASTLE.buildings.keys())
	var yard: StringName = _pick(TRADE.yards.keys())
	var passive: StringName = _pick(TREE.passives).id
	var territory := rng.randi() % 36
	var held: Array = st.map.held
	if rng.randi() % 4 != 0:
		# Mostly a territory the op can use: a reachable one to attack, a held one to work.
		var reach: Array = []
		for t in REALM.territory_count():
			if not st.map.is_held(t) and st.map._reaches(t, REALM):
				reach.append(t)
		if not held.is_empty() and rng.randi() % 3 != 0:
			territory = _pick(held)
		elif not reach.is_empty():
			territory = _pick(reach)
	var plot := rng.randi() % 6
	var order_index := rng.randi() % maxi(st.orders.size(), 1)
	if st.orders.size() > 0 and rng.randi() % 2 == 0:
		plot = maxi(st.estate_plot_of(_pick(CASTLE.outbuildings.keys())), 0)
	var good: StringName = _pick([&"food", &"timber", &"stone"])
	var table := [
		["add_renown", [rng.randi_range(50, 4000), "@kingdom"]],
		["give", [who, rng.randi_range(100, 5000), at, "@kingdom"]],
		["earn", ["loot", rng.randi_range(50, 3000), at, "@kingdom"]],
		["spend", [who, rng.randi_range(10, 2000), "test", at, "@kingdom"]],
		["claim", [who, rng.randi_range(1, 6), "@kingdom"]],
		["settle", [at, "@castle"]],
		["add_goods", [who, {"food": rng.randi_range(0, 400), "timber": rng.randi_range(0, 400), "stone": rng.randi_range(0, 400)}, at, "@castle"]],
		["add_cart", [who, {"food": rng.randi_range(0, 60), "timber": rng.randi_range(0, 60), "stone": rng.randi_range(0, 60)}, rng.randi_range(1, 20), at, "@castle"]],
		["hire", [who, _pick(["grunt", "archer", "champion", "elite"]), rng.randi_range(1, 6), at, "@kingdom", "@battle", "@castle"]],
		["build", [who, building, at, "@kingdom", "@castle"]],
		["order_castle", [who, building, at, "@kingdom", "@castle"]],
		["order_castle", [who, building, at, "@kingdom", "@castle"]],
		["estate_build", [who, plot, _pick(CASTLE.outbuildings.keys()), at, "@kingdom", "@castle"]],
		["estate_clear", [plot, at, "@castle"]],
		["settle_orders", [at, "@castle"]],
		["order_cancel", [order_index, at, "@castle"]],
		["speed_up", [rng.randi_range(30, 4000), at, "@castle"]],
		["work_stroke", [who, yard, rng.randi_range(1, 90), rng.randi_range(0, 90), rng.randi_range(1, 20), rng.randi() % 3, at, "@castle", "@kingdom", "@trade", who, _pick([100, 100, 50])]],
		["shift_start", [who, yard, at, rng.randi_range(1, 20), "@castle", "@kingdom", "@trade", who]],
		["shift_settle", [who, at, rng.randi_range(1, 20), "@castle", "@kingdom", "@trade", who, rng.randi() % 2 == 0]],
		["pick_dish", [_pick(TRADE.dishes.keys()), rng.randi_range(1, 20), who, "@trade"]],
		["eat", [who]],
		["swap", [good, _pick([&"food", &"timber", &"stone"]), rng.randi_range(1, 4), at, "@castle"]],
		["swear", [who, _pick(CODES), rng.randi_range(5, 30), "@castle"]],
		["unswear", [who, _pick(CODES)]],
		["tree_buy", [passive, "@tree"]],
		["tree_buy", [passive, "@tree"]],
		["tree_refund", []],
		["apply_battle", [{"threat": rng.randi_range(1, 6), "won": rng.randi() % 3 != 0, "lost": {"grunt": rng.randi_range(0, 4)}, "gate_damage": rng.randi_range(0, 30)}, who, at, "@kingdom", "@battle"]],
		["realm_settle", [at, "@realm", "@castle"]],
		["realm_collect", [who, at, "@realm", "@kingdom", "@castle"]],
		["realm_begin_attack", [territory, at, "@realm"]],
		["realm_settle_attack", [rng.randi() % 2 == 0, {}, who, at, "@realm", "@kingdom", "@battle"]],
		["realm_upgrade", [territory, _pick(["yield", "fort", "garrison"]), who, at, "@realm", "@kingdom", "@castle"]],
		["realm_govern", [territory, who, _pick(CODES), at, "@realm", "@castle"]],
		["realm_ungovern", [territory, who, at, "@realm", "@castle"]],
		["realm_begin_defence", [at, "@realm", "@castle"]],
		["realm_settle_defence", [rng.randi() % 2 == 0, {}, who, at, "@realm", "@kingdom", "@battle", "@castle"]],
	]
	if st.map.attacking >= 0 and rng.randi() % 10 < 7:
		return {"m": "realm_settle_attack", "a": [rng.randi() % 5 != 0, {"grunt": rng.randi_range(0, 3)}, who, at, "@realm", "@kingdom", "@battle"]}
	if st.map.attacking < 0 and rng.randi() % 4 == 0:
		return {"m": "realm_begin_attack", "a": [territory, at, "@realm"]}
	var pick: Array = _pick(table)
	return {"m": pick[0], "a": pick[1]}


func _scenario(seed_value: int) -> Dictionary:
	rng.seed = seed_value
	var st := KingdomState.new()
	var at := T0
	var ops: Array = []
	var rets: Array = []
	var checks: Array = []
	# A start that opens things: some Renown and gold, so builds and hires have something to spend.
	var warmup := [
		{"m": "add_renown", "a": [400000, "@kingdom"]},
		{"m": "give", "a": ["ana", 90000000, at, "@kingdom"]},
		{"m": "add_goods", "a": ["ana", {"food": 90000, "timber": 90000, "stone": 90000}, at, "@castle"]},
	]
	# Raise the castle a few levels, the Keep first, so the later ops have land, plots and crews to work with.
	for round in 3:
		for id in CASTLE.buildings.keys():
			warmup.append({"m": "build", "a": ["ana", id, at, "@kingdom", "@castle"]})
	for i in OPS + warmup.size():
		var op: Dictionary = warmup[i] if i < warmup.size() else _op(at, st)
		if i >= warmup.size():
			at += rng.randi_range(1, 7200)
			op = _op(at, st)
		ops.append(op)
		var ret: Variant = st.callv(op.m, _resolve(op.a))
		rets.append(ret)
		if (i + 1) % CHECK_EVERY == 0 or i == OPS + warmup.size() - 1:
			checks.append({"after": i, "state": st.to_dict()})
	return {"seed": seed_value, "ops": ops, "rets": rets, "checks": checks}
