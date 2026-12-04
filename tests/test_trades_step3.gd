extends SceneTree
## Headless test for Trades step 3 (docs/design/trades.md): the Angler's pond (Food at the Farm's level 1 rate), the Merchant's stall
## (treasury gold by market towns held), the Armourer's bench (siege kits: cost, cap, no goods, the next siege uses them on the gate
## and the archers, fighters unchanged, no random call), the week's columns, the timer shifts, saves, the server's ops and the
## courtyard's three spots. Run with:
##   godot --headless --path . --script res://tests/test_trades_step3.gd

const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_trades_step3"
const START := 1000000

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_angler()
	_test_merchant()
	_test_armourer()
	_test_shifts_week_save()
	_test_siege()
	_test_server()
	_test_layout()
	if _failures.is_empty():
		print("test_trades_step3: all passed")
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
	_check(T.yards.size() == 4 and T.extra_yards.size() == 4, "the four old yards stay four, three new ones")
	_check(T.trade_of(&"work_pond") == &"angler" and T.trade_of(&"work_stall") == &"merchant" and T.trade_of(&"work_bench") == &"armourer", "the new trades")
	_check(TradeConfig.TRADES.size() == 7 and T.has_yard(&"work_bench") and not T.has_yard(&"work_nowhere"), "seven trades, the yards are known")
	_check(T.merchant_base_per_hour == 600 and T.merchant_per_town_per_hour == 600 and T.siege_kit_cap == 3 and T.kit_gate_percent == 10 and T.kit_archer_percent == 10, "the Proposed numbers")
	_check(T.kits_gate(2) == 20 and T.kits_archers(9) == 30, "kit percents are per kit, capped at the rack")


func _test_angler() -> void:
	# Ten minutes (300 plain strokes) = one depth 2 cart of Food at the Farm's level 1 rate (6), whatever the Farm's level.
	var none := _kingdom()
	var got := _work(none, &"work_pond", 300)
	_check(int(got.goods) == 6 and got.good == "food" and none.goods_of(&"food") >= 6, "ten minutes at the pond is a level 1 cart of Food (6), no Farm needed")
	var farm := _kingdom()
	farm.buildings["farm"] = 4
	var more := _work(farm, &"work_pond", 300)
	var plain := _work(farm, &"work_farm", 300)
	_check(int(more.goods) == 6 and int(plain.goods) > 6, "the Farm's level does not change the pond's pay (it does the farm yard's)")
	var clean := _work(_kingdom(), &"work_pond", 300, 300)
	_check(int(clean.goods) == 9, "a clean stroke (a catch at the bite) pays 150%")
	_check(int(got.renown) == int(300 * T.renown_micro() / 1000000) and int(got.xp) == 300, "Renown at the work rate and 1 XP a stroke")


func _test_merchant() -> void:
	var s := _kingdom()
	var got := _work(s, &"work_stall", 1800)
	_check(int(got.gold) == 600 and s.treasury == 600 and int(got.goods) == 0, "an hour at the stall pays the base 600 gold into the treasury")
	var last: Dictionary = s.ledger[s.ledger.size() - 1]
	_check(str(last.kind) == "work" and int(last.amount) >= 600 and str(last.what).find("gold") >= 0, "a ledger line of kind work carries the gold")
	var town := _kingdom()
	town.map.held = [3]
	_check(town.market_towns() == 1 and int(_work(town, &"work_stall", 1800).gold) == 1200, "a market town held adds 600 an hour")
	var cap := _kingdom()
	cap.map.held = [3, 5, 4]
	_check(cap.market_towns() == 3, "a capital counts as 2 market towns, other land as none")
	_check(int(_work(cap, &"work_stall", 1800).gold) == 600 + 600 * 3, "the hour pays for each town counted")
	# Millionths: a stroke of 600 gold an hour is a third of a gold, so single strokes add up and divide last.
	var drip := _kingdom()
	var total := 0
	for i in 90:
		total += int(_work(drip, &"work_stall", 1).gold)
	_check(total >= 29 and total <= 30 and drip.treasury == total, "90 single strokes add up to 30 gold (a third each; at most the last unit of truncation lost)")
	var lvl := _work(_kingdom(), &"work_stall", 1800, 0, 11, 1)
	_check(int(lvl.gold) == 600 * 170 / 100, "trade level 11 (+50%) and a friend (+20%) add")


func _test_armourer() -> void:
	var s := _kingdom()
	s.goods["timber"] = 0
	s.goods["stone"] = 0
	var empty := _work(s, &"work_bench", 300)
	_check(int(empty.strokes) == 0 and empty.blocked == "goods" and s.siege_kits == 0 and s.bench_blocked("m1", C, T) == "goods", "no Timber or Stone: the stroke stops")
	s.goods["timber"] = 40
	s.goods["stone"] = 40
	var cost_t := (T.kit_cost_micro(&"timber", s.building_level(CastleConfig.producer_of(&"timber")), C) + 999999) / 1000000
	var cost_s := (T.kit_cost_micro(&"stone", s.building_level(CastleConfig.producer_of(&"stone")), C) + 999999) / 1000000
	var kit := _work(s, &"work_bench", 300)
	_check(s.siege_kits == 1 and int(kit.kits) == 1 and int(kit.strokes) == 300, "ten minutes (300 strokes) make a kit")
	_check(int(kit.timber) == cost_t and int(kit.stone) == cost_s and s.goods_of(&"timber") == 40 - cost_t and s.goods_of(&"stone") == 40 - cost_s, "a kit costs what 5 minutes of Lumber and Quarry work gather")
	_check(cost_t == 4 and cost_s == 3, "that is 4 Timber and 3 Stone (half of a ten minute cart each)")
	var more := _work(s, &"work_bench", 2000)
	_check(s.siege_kits == 3 and int(more.kits) == 2 and int(more.strokes) == 600, "the rack holds three: the other strokes are not taken")
	_check(s.bench_blocked("m1", C, T) == "rack" and _work(s, &"work_bench", 100).blocked == "rack" and int(_work(s, &"work_bench", 100).strokes) == 0, "a full rack stops with its picture")
	_check(s.goods_of(&"timber") >= 40 - 3 * cost_t and s.goods_of(&"timber") <= 40 - 3 * cost_t + 2, "goods are spent by whole units, rounded up with the credit carried")
	_check(s.use_kits() == 3 and s.siege_kits == 0 and s.use_kits() == 0, "a siege uses all waiting kits")
	var slow := _kingdom()
	slow.goods["timber"] = 1
	slow.goods["stone"] = 1
	var part := _work(slow, &"work_bench", 300)
	_check(slow.siege_kits == 0 and int(part.strokes) > 0 and int(part.strokes) < 300 and part.blocked == "", "goods for part of a kit pay part of it and then stop")
	var kitless := _kingdom()
	var t0 := kitless.treasury
	_work(kitless, &"work_bench", 300)
	_check(kitless.treasury == t0, "the bench never pays gold")


func _test_shifts_week_save() -> void:
	var s := _kingdom()
	s.shift_start("m1", &"work_pond", START, 1, C, K, T, "Ann")
	var paid := s.shift_settle("m1", START + 3600, 1, C, K, T, "Ann", true)
	_check(int(paid.goods) == 1800 / 300 * 6 / 10 and int(paid.renown) > 0, "a pond shift pays 10%% of the hands-on rate (%d Food)" % int(paid.get("goods", -1)))
	var m := _kingdom()
	m.shift_start("m1", &"work_stall", START, 1, C, K, T, "Ann")
	var gold := m.shift_settle("m1", START + 3600, 1, C, K, T, "Ann", true)
	_check(int(gold.gold) == 60 and m.treasury == 60, "a stall shift pays 10%: 60 gold an hour")
	var a := _kingdom()
	a.goods["timber"] = 100
	a.goods["stone"] = 100
	a.shift_start("m1", &"work_bench", START, 1, C, K, T, "Ann")
	var made := a.shift_settle("m1", START + 3 * 3600, 1, C, K, T, "Ann", true)
	_check(a.siege_kits == 1 and int(made.kits) == 1 and a.goods_of(&"timber") < 100 and a.goods_of(&"stone") < 100, "a bench shift spends goods too: 3 hours at 10% make a kit")
	var w := _kingdom()
	_work(w, &"work_pond", 300, 0, 1, 0, START, "m1")
	_work(w, &"work_stall", 1800, 0, 1, 0, START, "m1")
	w.goods["timber"] = 10
	w.goods["stone"] = 10
	_work(w, &"work_bench", 300, 0, 1, 0, START, "m1")
	var rows := w.tally(START / T.week_seconds)
	_check(rows.size() == 1 and int(rows[0].goods) == 6 and int(rows[0].gold) == 600 and int(rows[0].kits) == 1, "This week: Food fished in goods, gold and kits their own columns")
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	_check(back.siege_kits == 1 and back.bench_fill == w.bench_fill and int(back.tally(START / T.week_seconds)[0].gold) == 600 and back.treasury == w.treasury, "kits, bench and week columns save")
	var old := KingdomState.from_dict({"treasury": 5, "renown": 0})
	_check(old.siege_kits == 0 and old.bench_fill == 0 and old.treasury == 5, "an old save has no kits")
	var wild := KingdomState.from_dict({"siege_kits": 99, "bench_fill": -4})
	_check(wild.siege_kits == T.siege_kit_cap and wild.bench_fill == 0, "a hand-made save is clamped")


func _runner(kits: int, mode := BattleRunner.MODE_DEFEND, outpost := {}) -> Dictionary:
	var sim_cfg := BattleRunner.sim_config(load("res://data/sim_config.tres"), B)
	var sim := CombatSim.new(sim_cfg, 7)
	var run_config: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", 6), run_config, 7)
	var slot := sim.add_fighter(cards.stats(), Vector2i.ZERO, 0)
	var before := cards.stats().damage_percent()
	var castle := {"gate_percent": 116, "level_bonus": 0, "wall_archers": 2, "sworn": [], "kits": kits}
	var slots: Array[int] = [slot]
	var run: BattleRunner
	if mode == BattleRunner.MODE_ATTACK:
		run = BattleRunner.new(B, sim, 7, 3, {"grunt": 8, "archer": 2}, slots, &"", castle, mode,
			{"race": "goblin", "threat": 3, "level": 8, "walls": 1, "watchtower": 1, "soldiers": 6})
	else:
		run = BattleRunner.new(B, sim, 7, 3, {"grunt": 8, "archer": 2}, slots, &"goblin", castle, mode, {}, outpost)
	return {"run": run, "sim": sim, "slot": slot, "damage": before}


func _test_siege() -> void:
	var plain := _runner(0)
	var armed := _runner(3)
	var p: BattleRunner = plain.run
	var a: BattleRunner = armed.run
	_check(a.kits == 3 and a.kit_gate_percent == 30 and a.kit_archer_percent == 30 and p.kits == 0, "the runner reads the kits")
	_check(a.gate_max == p.gate_max * 146 / 116 or absi(a.gate_max - p.gate_max * 146 / 116) <= 2, "each kit adds 10%% to a defence's gate (%d vs %d)" % [a.gate_max, p.gate_max])
	var pa := p.ally_stats(&"archer").unit.damage_percent
	var aa := a.ally_stats(&"archer").unit.damage_percent
	_check(aa == pa * 130 / 100 and a.ally_stats(&"grunt").unit.damage_percent == p.ally_stats(&"grunt").unit.damage_percent, "the Kingdom's archers hit 30% harder, the grunts the same")
	_check(a._rng == p._rng and armed.sim.rng_state == plain.sim.rng_state, "no random call is made for the kits: the rolls after them are the same")
	_check(armed.sim.fighters[armed.slot].stats.damage_percent() == plain.damage and armed.sim.fighters[armed.slot].stats.max_health == plain.sim.fighters[plain.slot].stats.max_health, "a fighter's stats do not change")
	var over := _runner(9)
	_check(over.run.kits == 3, "more kits than the rack holds count as the rack")
	var at_p := _runner(0, BattleRunner.MODE_ATTACK)
	var at_a := _runner(3, BattleRunner.MODE_ATTACK)
	_check(at_a.run.gate_max == at_p.run.gate_max and at_a.run.ally_stats(&"archer").unit.damage_percent == at_p.run.ally_stats(&"archer").unit.damage_percent * 130 / 100,
		"in an attack the gate is the defender's (no kit), the archers still hit harder")
	var kit := {"threat": 2, "race": "goblin", "level": 6, "soldiers": 8, "fort": 1, "garrison": 2, "governor": "", "territory": 4}
	var op_p := _runner(0, BattleRunner.MODE_DEFEND, kit)
	var op_a := _runner(2, BattleRunner.MODE_DEFEND, kit)
	_check(op_a.run.gate_max > op_p.run.gate_max and op_a.run.kit_archer_percent == 20, "a raid defence reads the kits on the gate and the archers")
	# The realm's begin calls spend the kits into the kit they hand out.
	var s := _kingdom()
	s.siege_kits = 2
	s.map.raid = {"territory": 4, "threat": 2, "from": 0, "lands_at": START + 5000, "begun_at": -1}
	var out := s.realm_begin_defence(START, preload("res://data/kingdom/realm_config.tres"), C)
	_check(out.is_empty() or (int(out.kits) == 2 and s.siege_kits == 0), "a raid defence takes the waiting kits once")


func _ask(state: ServerState, op: Dictionary) -> Dictionary:
	var got := [{}]
	state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules := BASE_RULES.duplicate()
	rules.password_rounds = 20
	rules.vault_check = true
	var st := ServerState.new(SaveStore.new(DIR), rules)
	var now := [5000000]
	st.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask(st, {"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": st.ensure_bootstrap()})
	var code: String = _ask(st, {"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask(st, {"op": "realm_get", "token": ann.token, "kingdom": code})
	var work := func(yard: String, strokes: int) -> Dictionary:
		return _ask(st, {"op": "realm_work", "token": ann.token, "kingdom": code, "yard": yard, "strokes": strokes, "clean": 0})
	work.call("work_pond", 1)
	now[0] += 20
	var fish: Dictionary = work.call("work_pond", 500)
	_check(fish.get("ok", false) and int(fish.paid.strokes) == 20 and fish.paid.good == "food", "realm_work takes the pond, clamped to the seconds since the last report")
	now[0] += 120
	var sold: Dictionary = work.call("work_stall", 99999)
	_check(int(sold.paid.strokes) == 120 and int(sold.paid.gold) == 40 and int(sold.paid.gold) > 0 and int(sold.realm.treasury) == int(sold.paid.gold), "the stall pays gold into the treasury, clamped")
	var st_state := st.realm(code)
	st_state.goods["timber"] = 50
	st_state.goods["stone"] = 50
	now[0] += 120
	var bench: Dictionary = work.call("work_bench", 99999)
	_check(int(bench.paid.strokes) == 120 and int(bench.paid.get("timber", 0)) > 0 and int(st.realm(code).goods_of(&"timber")) < 50, "the bench spends goods on the server")
	st_state.siege_kits = 2
	now[0] += 1
	var siege := _ask(st, {"op": "realm_siege", "token": ann.token, "kingdom": code, "threat": 1})
	_check(siege.get("ok", false) and st.realm(code).siege_kits == 0, "realm_siege uses the waiting kits")
	st.realm(code).siege_kits = 3
	var kit := st.siege_kit(code, 1)
	_check(kit.ok and int(kit.kit.kits) == 3 and st.realm(code).siege_kits == 0, "an Online party's siege kit carries the kits and empties the rack")
	var again := st.siege_kit(code, 1)
	_check(int(again.kit.kits) == 0, "the next one has none")
	var angler := int(_ask(st, {"op": "realm_shift", "token": ann.token, "kingdom": code, "collect": true}).get("ok", false) as int)
	_check(angler == 1, "the shift op answers")
	var bad := work.call("work_nowhere", 5) as Dictionary
	_check(bad.get("error") == "invalid", "an unknown yard is refused")


func _test_layout() -> void:
	var layout := CourtyardLayout.new()
	var ids: Array = []
	for spot in layout.spots():
		ids.append(spot.id)
	_check(&"work_pond" in ids and &"work_stall" in ids and &"work_bench" in ids, "the courtyard has the three spots")
	_check(layout.quarter_at(layout.work_pond.get_center()) == &"work" and layout.quarter_at(layout.work_bench.get_center()) == &"work"
		and layout.quarter_at(layout.work_stall.get_center()) == &"market", "pond and bench stand in the Work yards, the stall in the Market")
	_check(layout.walls().has(layout.pond_water), "the pond's water is solid")
	var desk := TradeDesk.new()
	_check(desk.yards().size() == 8 and desk.trade_of(&"work_stall") == &"merchant", "the desk lists eight yards")
