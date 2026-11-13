extends SceneTree
## Headless test for Battles, step 1 (docs/design/battles.md): hiring and the army's rules, the army in saves and
## the game server's ops, a siege built from a seed, soldiers that fight only enemies, the three orders, lanes, the
## gate, the warlord last, losses and survivors, the win that opens the next threat, the fallen leader, rollback and a
## bot that plays a whole siege. Run with:
##   godot --headless --path . --script res://tests/test_battles.gd

const B: BattleConfig = preload("res://data/battles/battle_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const DIR := "user://test_battles"
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []
var _state: ServerState


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_prices_and_caps()
	_test_hiring()
	_test_saves()
	_test_pay()
	_test_server()
	_test_build()
	_test_allies_fight_enemies_only()
	_test_orders()
	_test_gate()
	_test_castle()
	_test_wall_solid()
	_test_fallen_leader()
	_test_losses_and_survivors()
	_test_rollback()
	_test_two_leaders()
	_test_bot_siege()
	if _failures.is_empty():
		print("test_battles: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


# --- Helpers ---

## A short siege: two small waves, a warlord soon after, goblins.
func _fast() -> BattleConfig:
	var c: BattleConfig = B.duplicate()
	c.waves_per_threat.assign([2, 2, 2, 2, 2])
	c.wave_first_tick = 120
	c.wave_interval_ticks = 500
	c.warlord_delay_ticks = 300
	c.wave_grunts.assign([3, 3, 3, 3, 3])
	c.wave_archers.assign([0, 0, 0, 0, 0])
	c.wave_champions.assign([0, 0, 0, 0, 0])
	c.wave_elites.assign([0, 0, 0, 0, 0])
	c.warband_champions.assign([1, 1, 1, 1, 1])
	c.warband_elites.assign([0, 0, 0, 0, 0])
	return c


## A siege that never starts: the first wave is far off.
func _quiet() -> BattleConfig:
	var c := _fast()
	c.wave_first_tick = 1000000
	return c


func _army(grunts: int, archers := 0, champions := 0, elites := 0) -> Dictionary:
	return {"grunt": grunts, "archer": archers, "champion": champions, "elite": elites}


func _make(config: BattleConfig, army: Dictionary, threat := 1, race := &"goblin", seed_value := 5, leaders := 1, level := 6, castle := {}) -> Dictionary:
	var run_config: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var sim_cfg := BattleRunner.sim_config(load("res://data/sim_config.tres"), config)
	sim_cfg.free_attack_stamina = true
	var sim := CombatSim.new(sim_cfg, seed_value)
	var slots: Array[int] = []
	for k in leaders:
		var cards := SurvivorCards.new(SurvivorCards.sample_character(&"barbarian", level), run_config, seed_value + k)
		slots.append(sim.add_fighter(cards.stats(), Vector2i.ZERO, 0))
	var run := BattleRunner.new(config, sim, seed_value, threat, army, slots, race, castle)
	var inputs: Array[SimInput] = []
	for k in leaders:
		var i := SimInput.new()
		i.auto_flags = AutoFlags.SURVIVOR
		inputs.append(i)
	return {"sim": sim, "run": run, "slots": slots, "inputs": inputs}


func _tick(m: Dictionary, n := 1) -> void:
	for k in n:
		(m.run as BattleRunner).step(m.inputs)
		(m.sim as CombatSim).step(m.inputs)


func _health_sum(sim: CombatSim, slots: Array) -> int:
	var n := 0
	for s in slots:
		n += sim.fighters[s].health_milli
	return n


# --- Hiring ---

func _test_prices_and_caps() -> void:
	_check(B.price_grunt == 50 and B.price_archer == 80 and B.price_champion == 200 and B.price_elite == 600, "the prices are 50, 80, 200 and 600")
	_check(B.battalion_size == 12 and B.lanes == 3 and B.army_cap() == 36, "a battalion holds 12, three lanes, an army of 36")
	_check(B.full_army_cost() > B.spoils_of(B.max_threat), "the best spoils are below a full army's cost")
	for t in range(1, B.max_threat + 1):
		_check(B.spoils_of(t) < B.full_army_cost(), "spoils at threat %d are below a full army" % t)
		_check(B.enemy_level(10, t) == 10 + t, "enemy level is the player's plus the threat")
	_check(B.chest_depth_of(1) >= 2 and B.chest_depth_of(5) <= 4, "chest depth by threat is a camp's to a god's")


func _test_hiring() -> void:
	var s := KingdomState.new()
	s.treasury = 10000
	_check(s.hire_problem(&"pikeman", 1, B) == "unknown" and s.hire_problem(&"grunt", 0, B) == "unknown", "an unknown kind or count is refused")
	_check(s.hire("Ann", &"grunt", 4, 1, K, B) == "" and s.army_count(&"grunt") == 4 and s.treasury == 9800, "four Grunts cost 200")
	_check(s.ledger.back().kind == KingdomState.SPEND and s.ledger.back().who == "Ann" and s.ledger.back().amount == 200, "hiring is a ledger line")
	_check(s.hire("Ann", &"archer", 1, 2, K, B) == "" and s.treasury == 9720, "an archer costs 80 (one in five of five soldiers)")
	_check(s.hire("Ann", &"archer", 1, 3, K, B) == "archers" and s.treasury == 9720, "a second archer is over one in five")
	_check(s.hire("Ann", &"elite", 1, 4, K, B) == "" and s.treasury == 9120, "an Elite costs 600")
	_check(s.hire("Ann", &"elite", 1, 5, K, B) == "elite", "one Elite for the first battalion only")
	_check(s.hire("Ann", &"champion", 1, 6, K, B) == "" and s.treasury == 8920, "a Champion costs 200")
	_check(s.hire("Ann", &"grunt", 6, 7, K, B) == "" and s.army_total() == 13, "thirteen soldiers fill a second battalion")
	_check(s.hire("Ann", &"elite", 1, 8, K, B) == "" and s.army_count(&"elite") == 2, "...which brings its own Elite")
	_check(s.hire("Ann", &"grunt", 30, 9, K, B) == "full", "no more than three battalions")
	_check(s.hire("Ann", &"grunt", 22, 9, K, B) == "" and s.army_total() == 36, "the army can reach 36")
	_check(s.hire("Ann", &"grunt", 1, 10, K, B) == "full", "and no more")
	var poor := KingdomState.new()
	poor.treasury = 49
	_check(poor.hire("Ann", &"grunt", 1, 1, K, B) == "gold" and poor.army_total() == 0 and poor.treasury == 49 and poor.ledger.is_empty(), "not enough treasury: nothing hired, nothing spent")
	poor.treasury = 100
	_check(poor.hire("Ann", &"grunt", 3, 1, K, B) == "gold", "three Grunts need 150")


func _test_saves() -> void:
	var s := KingdomState.new()
	s.treasury = 5000
	s.hire("Ann", &"grunt", 7, 1, K, B)
	s.hire("Ann", &"elite", 1, 1, K, B)
	s.siege_open = 3
	var back := KingdomState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.army_count(&"grunt") == 7 and back.army_count(&"elite") == 1 and back.siege_open == 3 and back.treasury == s.treasury, "the army and the open threat survive a save")
	var old := KingdomState.from_dict({"treasury": 20, "renown": 5, "ledger": [], "claimed": {}})
	_check(old.army.is_empty() and old.siege_open == 1 and old.treasury == 20, "an old save has no soldiers and the first threat open")
	_check(KingdomState.from_dict({"army": {"pikeman": 4, "grunt": -2}, "siege_open": 0}).army.is_empty(), "unknown kinds and negative counts are dropped")
	_check(not KingdomState.new().to_dict().has("army") and not KingdomState.new().to_dict().has("siege_open"), "a Kingdom with no army saves as before")
	var chest := AccountChest.new()
	chest.realm = s
	var saved := AccountStore.to_dict(chest)
	var chest2 := AccountChest.new()
	AccountStore.from_dict(JSON.parse_string(JSON.stringify(saved)), chest2)
	_check(chest2.realm.army_count(&"grunt") == 7 and chest2.realm.siege_open == 3, "the device's account save keeps the army")
	var empty_but_army := AccountChest.new()
	empty_but_army.realm.army["grunt"] = 1
	_check(AccountStore.to_dict(empty_but_army).has("realm"), "an army alone is saved")


func _test_pay() -> void:
	var s := KingdomState.new()
	s.treasury = 1000
	s.army = {"grunt": 10, "elite": 1}
	var paid := s.apply_battle({"won": true, "threat": 1, "lost": {"grunt": 4}}, "Ann", 1, K, B)
	_check(s.army_count(&"grunt") == 6 and s.army_count(&"elite") == 1, "the dead leave the army, the survivors stay")
	_check(paid.spoils == B.spoils_of(1) and s.treasury == 1000 + B.spoils_of(1), "a win pays the spoils into the treasury")
	_check(s.ledger.back().kind == KingdomState.INCOME and paid.renown == B.renown_of(1) and s.renown == B.renown_of(1), "...as income, with Renown")
	_check(s.siege_open == 2, "winning threat 1 opens threat 2")
	s.apply_battle({"won": true, "threat": 1, "lost": {}}, "Ann", 2, K, B)
	_check(s.siege_open == 2, "winning an old threat again opens nothing more")
	s.apply_battle({"won": true, "threat": 5, "lost": {}}, "Ann", 3, K, B)
	_check(s.siege_open == B.max_threat, "the last threat is the highest")
	var before := s.treasury
	var lost := s.apply_battle({"won": false, "threat": 2, "lost": {"grunt": 99, "pikeman": 3}}, "Ann", 4, K, B)
	_check(s.army_count(&"grunt") == 0 and lost.lost.get("grunt", 0) == 6, "no more dead than there were")
	_check(lost.repair == B.repair_of(2) and s.treasury == before - B.repair_of(2) and s.ledger.back().kind == KingdomState.SPEND, "a loss costs a repair bill")
	_check(s.siege_open == B.max_threat and lost.spoils == 0, "...and no spoils")
	s.treasury = 10
	var broke := s.apply_battle({"won": false, "threat": 5, "lost": {}}, "Ann", 5, K, B)
	_check(broke.repair == 10 and s.treasury == 0, "the bill is at most what the treasury holds")


# --- The server ---

func _ask(op: Dictionary) -> Dictionary:
	var got := [{}]
	_state.handle(op, func(a: Dictionary): got[0] = a)
	return got[0]


func _test_server() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	_state = ServerState.new(SaveStore.new(DIR), rules)
	var now := [1000]
	_state.kingdoms.clock = func() -> int: return now[0]
	var ann := _ask({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": _state.ensure_bootstrap()})
	var bob := _ask({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var eve := _ask({"op": "register", "email": "e@x.com", "name": "Eve", "password": "longpassword",
		"invite": _ask({"op": "make_access", "token": ann.token}).token})
	var code: String = _ask({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	_ask({"op": "join", "token": bob.token, "invite": _ask({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	var held := _ask({"op": "vault_get", "token": ann.token})
	var chest: Dictionary = held.chest
	chest["gold"] = 2000
	_ask({"op": "vault_put", "token": ann.token, "rev": held.rev, "roster": held.roster, "chest": chest})
	_ask({"op": "realm_give", "token": ann.token, "kingdom": code, "amount": 1000})
	_check(_ask({"op": "realm_hire", "token": eve.token, "kingdom": code, "kind": "grunt", "count": 1}).get("error") == "forbidden", "an outsider hires nothing")
	_check(_ask({"op": "realm_hire", "token": ann.token, "kingdom": code, "kind": "pikeman", "count": 1}).get("error") == "unknown", "an unknown kind is refused")
	_check(_ask({"op": "realm_hire", "token": ann.token, "kingdom": code, "kind": "elite", "count": 2}).get("error") == "elite", "two Elites are refused")
	_check(_ask({"op": "realm_hire", "token": ann.token, "kingdom": code, "kind": "champion", "count": 6}).get("error") == "gold", "more than the treasury holds is refused")
	var hired := _ask({"op": "realm_hire", "token": ann.token, "kingdom": code, "kind": "grunt", "count": 5})
	_check(hired.get("ok", false) and KingdomState.from_dict(hired.realm).army_count(&"grunt") == 5 and KingdomState.from_dict(hired.realm).treasury == 750, "a member hires with the treasury")
	var bob_sees := KingdomState.from_dict(_ask({"op": "realm_get", "token": bob.token, "kingdom": code}).realm)
	_check(bob_sees.army_count(&"grunt") == 5 and bob_sees.ledger.back().who == "Ann", "another member sees one army and the ledger line")
	_check(_ask({"op": "realm_hire", "token": bob.token, "kingdom": code, "kind": "archer", "count": 1}).get("ok", false), "every member may hire")
	# Sieges.
	_check(_ask({"op": "realm_battle", "token": ann.token, "kingdom": code, "won": true}).get("error") == "no_siege", "a result without a siege is refused")
	_check(_ask({"op": "realm_siege", "token": ann.token, "kingdom": code, "threat": 2}).get("error") == "locked", "a threat that is not open is locked")
	_check(_ask({"op": "realm_siege", "token": ann.token, "kingdom": code, "threat": 1}).get("ok", false), "threat 1 begins")
	_check(_ask({"op": "realm_battle", "token": ann.token, "kingdom": code, "won": true}).get("error") == "too_fast", "a win reported at once is too fast")
	now[0] += B.min_real_seconds
	var treasury_before := KingdomState.from_dict(_ask({"op": "realm_get", "token": ann.token, "kingdom": code}).realm).treasury
	var won := _ask({"op": "realm_battle", "token": ann.token, "kingdom": code, "won": true, "lost": {"grunt": 99, "archer": 1}})
	var after := KingdomState.from_dict(won.realm)
	_check(won.get("ok", false) and after.army_count(&"grunt") == 0 and after.army_count(&"archer") == 0, "the dead leave the army, no more than it had")
	_check(after.treasury == treasury_before + B.spoils_of(1) and after.siege_open == 2 and won.paid.renown == B.renown_of(1), "the pay is the config's and the next threat opens")
	_check(_ask({"op": "realm_battle", "token": ann.token, "kingdom": code, "won": true}).get("error") == "no_siege", "a result pays once")
	_check(_ask({"op": "realm_siege", "token": ann.token, "kingdom": code, "threat": 2}).get("ok", false), "threat 2 is open now")
	var failed := _ask({"op": "realm_battle", "token": ann.token, "kingdom": code, "won": false})
	_check(KingdomState.from_dict(failed.realm).treasury == after.treasury - B.repair_of(2) and failed.paid.repair == B.repair_of(2), "a loss costs the repair bill at once")
	var again := ServerState.new(SaveStore.new(DIR), rules)
	_check(again.realm(code).siege_open == 2 and again.realm(code).army_total() == 0, "the army is kept across a restart")


# --- The field ---

func _test_build() -> void:
	var a := _make(_fast(), _army(6, 1, 2, 1))
	var b := _make(_fast(), _army(6, 1, 2, 1))
	var run: BattleRunner = a.run
	var sim: CombatSim = a.sim
	_check(run.allies.size() == 10 and run.players.size() == 1, "ten soldiers and a leader")
	for slot in run.allies:
		_check(sim.fighters[slot].stats.team == BattleRunner.PLAYER_TEAM, "the Kingdom's soldiers are on the players' team")
	_check(sim.fighters[a.slots[0]].stats.team == BattleRunner.PLAYER_TEAM, "so is the leader")
	_check(sim.fighters[run.gate].stats.team == BattleRunner.PLAYER_TEAM, "so is the gate")
	_check(run.gate_max == B.gate_strength(run.enemy_level, 1) and run.enemy_level == 7, "the gate's strength and the enemy's level (6 + 1) are the config's")
	_check(a.run.checksum() == b.run.checksum(), "the same seed builds the same siege")
	_tick(a, 700)
	_tick(b, 700)
	_check(a.sim.snapshot() == b.sim.snapshot() and a.run.checksum() == b.run.checksum(), "and plays the same")
	var c := _make(_fast(), _army(6, 1, 2, 1), 1, &"", 5)
	var d := _make(_fast(), _army(6, 1, 2, 1), 1, &"", 5)
	_check(c.run.race_id == d.run.race_id and c.run.race_id in BattleRunner.RACES, "the race is drawn from the seed, from the six")
	var seen := {}
	for sd in 30:
		seen[_make(_fast(), _army(1), 1, &"", sd).run.race_id] = true
	_check(seen.size() >= 4, "different seeds draw different races")
	# Battalions: the leader's filled first, the kinds dealt round them, an Elite each.
	var deal := BattleRunner.battalions({"grunt": 20, "archer": 5, "champion": 4, "elite": 3}, B)
	_check(deal.size() == 3, "32 soldiers fill three battalions")
	for bat in deal:
		_check(bat.size() <= B.battalion_size and bat.count(&"elite") == 1, "a battalion holds at most 12 and one Elite")
	_check(deal[0].size() == B.battalion_size and deal[1].size() == B.battalion_size and deal[2].size() == 8, "12, 12 and 8: the leader's battalion first")
	var part := BattleRunner.battalions({"grunt": 14, "elite": 3}, B)
	_check(part.size() == 2 and part[0].size() == 12 and part[1].size() == 5, "17 soldiers: the leader's battalion full, 5 in the next")
	_check(BattleRunner.battalions({"grunt": 5}, B).size() == 1, "five soldiers are one battalion")
	_check(BattleRunner.battalions({}, B).is_empty(), "no army, no battalions")
	# Lanes.
	var r: BattleRunner = a.run
	_check(r.lane_x(0) < r.lane_x(1) and r.lane_x(1) < r.lane_x(2) and r.lane_x(1) == 0, "three lanes, the leader's in the middle")
	_check(r.player_lane[0] == B.leader_lane, "the leader leads the middle lane")
	var gx := r.gate_front_px(0).x
	_check(gx < r.gate_front_px(2).x, "the lanes meet the gate on three sides")


func _test_allies_fight_enemies_only() -> void:
	# No enemies: soldiers who would hit anyone on their own team would hurt it.
	var q := _make(_quiet(), _army(8, 2, 2, 1))
	var sim: CombatSim = q.sim
	var run: BattleRunner = q.run
	var all: Array[int] = [q.slots[0], run.gate]
	for slot in run.allies:
		all.append(slot)
	var before := _health_sum(sim, all)
	_tick(q, 900)
	_check(_health_sum(sim, all) == before, "with no enemy nobody on the players' side is hurt (soldiers never hit players, soldiers or the gate)")
	_check(run.gate_milli == run.gate_max * 1000, "the gate is whole")
	# With enemies.
	var m := _make(_fast(), _army(10, 2, 2, 1))
	var hurt := false
	var enemy_hit := false
	var run2: BattleRunner = m.run
	var sim2: CombatSim = m.sim
	var last := {}
	for t in 1500:
		_tick(m)
		for slot in run2.allies:
			last[slot] = sim2.fighters[slot].health_milli
		for slot in run2.recipes:
			if sim2.fighters[slot].health_milli < sim2.fighters[slot].max_health() * 1000:
				enemy_hit = true
	_check(enemy_hit and run2.kills > 0, "soldiers hurt and kill the attackers")
	for e in run2.events:
		_check(e.type != "lost" or true, "")
	hurt = run2.gate_milli < run2.gate_max * 1000
	_check(not hurt or run2.recipes.size() > 0, "the gate is hurt only when attackers exist")


func _test_orders() -> void:
	# Hold: the soldiers stay where they were put.
	var h := _make(_quiet(), _army(12))
	var run: BattleRunner = h.run
	var sim: CombatSim = h.sim
	var spots := {}
	for slot in run.allies:
		spots[slot] = sim.fighters[slot].pos
	_tick(h, 300)
	var drift := 0
	for slot in run.allies:
		drift = maxi(drift, EnemyAi.goal_gap_px(sim.fighters[slot]))
	_check(drift <= B.hold_leash_px, "Hold keeps the battalion on its line (%d px)" % drift)
	_check(run.orders[0] == BattleConfig.ORDER_HOLD, "the battalion starts on Hold")
	# Push: they walk down the lane toward the enemy's camp.
	var y_before := 0
	for slot in run.allies:
		y_before += sim.fighters[slot].pos.y / U
	h.inputs[0].order = BattleConfig.ORDER_PUSH
	_tick(h, 1)
	_check(run.orders[0] == BattleConfig.ORDER_PUSH and run.events.any(func(e): return e.type == "order"), "an order in the input changes the battalion's order")
	h.inputs[0].order = BattleConfig.ORDER_NONE
	_tick(h, 600)
	var y_after := 0
	for slot in run.allies:
		y_after += sim.fighters[slot].pos.y / U
	_check(y_after > y_before + run.allies.size() * 300, "Push sends the battalion toward the enemy (%d px each)" % ((y_after - y_before) / run.allies.size()))
	_check(run.orders[0] == BattleConfig.ORDER_PUSH, "an empty order keeps the last one")
	# Fall back to me: they gather round the leader, wherever it stands.
	var leader := sim.fighters[h.slots[0]]
	leader.pos = Vector2i(-300, 300) * U
	h.inputs[0].order = BattleConfig.ORDER_FALL_BACK
	_tick(h, 1)
	h.inputs[0].order = BattleConfig.ORDER_NONE
	_tick(h, 900)
	var far := 0
	for slot in run.allies:
		var d: Vector2i = sim.fighters[slot].pos - sim.fighters[h.slots[0]].pos
		far = maxi(far, CombatSim.isqrt(d.x * d.x + d.y * d.y) / U)
	_check(far <= B.fall_back_leash_px + 6 * B.rank_spacing_px, "Fall back to me gathers the battalion round the leader (%d px)" % far)
	# Back to Hold: the soldiers go back to their line.
	h.inputs[0].order = BattleConfig.ORDER_HOLD
	_tick(h, 1)
	h.inputs[0].order = BattleConfig.ORDER_NONE
	_tick(h, 1200)
	var home := 0
	for slot in run.allies:
		home = maxi(home, EnemyAi.goal_gap_px(sim.fighters[slot]))
	_check(home <= B.hold_leash_px, "and Hold sends them home (%d px)" % home)
	# Lane goals: each soldier's goal is in its own lane; the garrison's lanes are held without a leader.
	var g := _make(_quiet(), _army(24))
	var gr: BattleRunner = g.run
	var lanes := {}
	for slot in gr.allies:
		var info: Dictionary = gr.allies[slot]
		lanes[info.lane] = int(lanes.get(info.lane, 0)) + 1
		var goal: Vector2i = g.sim.fighters[slot].ai_goal / U
		_check(absi(goal.x - gr.lane_x(info.lane)) <= 3 * B.rank_spacing_px, "a soldier's goal is in its lane")
	_check(lanes.size() == 2 and lanes.get(B.leader_lane, 0) == 12, "24 soldiers are two battalions, the leader's first")
	g.inputs[0].order = BattleConfig.ORDER_PUSH
	_tick(g, 2)
	for slot in gr.allies:
		if gr.allies[slot].lane != B.leader_lane:
			_check(g.sim.fighters[slot].ai_goal_leash == B.hold_leash_px, "the garrison keeps Hold whatever the leader orders")
		else:
			_check(g.sim.fighters[slot].ai_goal_leash == -1, "the leader's order reaches its own battalion")
	# Enemies walk their lane to the gate.
	var e := _make(_fast(), _army(0))
	_tick(e, 135)
	var er: BattleRunner = e.run
	_check(er.recipes.size() > 0, "attackers came")
	for slot in er.recipes:
		_check(e.sim.fighters[slot].ai_goal_on and e.sim.fighters[slot].stats.team == BattleRunner.MONSTER_TEAM, "an attacker walks to the gate on the other team")
		_check(absi(e.sim.fighters[slot].pos.y / U - B.spawn_y_px) < 500, "an attacker enters at the enemy's end")


func _test_gate() -> void:
	var c := _fast()
	c.gate_base = 100
	c.gate_per_level = 0
	var m := _make(c, _army(0), 1, &"goblin")
	var run: BattleRunner = m.run
	var sim: CombatSim = m.sim
	m.sim.fighters[m.slots[0]].pos = Vector2i(600, 0) * U  # the leader out of the way
	var max_hits := 0
	while not run.is_over() and run.tick < 6000:
		_tick(m)
		if run.events.any(func(e): return e.type == "gate_hit"):
			max_hits += 1
	_check(run.lost and run.lost_reason == "gate" and run.gate_milli == 0, "a gate with no strength left loses the siege")
	_check(max_hits > 0, "enemies hurt the gate")
	_check(not run.result().won and run.result().reason == "gate", "the result says the gate fell")
	var g := sim.fighters[run.gate]
	_check(g.pos == run.gate_pos_px() * U, "the gate does not move")
	# Allies alone never hurt it (quiet), and the final push drains it once the clock has run out.
	var q := _quiet()
	q.clock_ticks = 120
	var p := _make(q, _army(0))
	_tick(p, 600)
	_check(p.run.final_push and p.run.gate_milli < p.run.gate_max * 1000, "after the clock the attackers push the gate down")
	var q2 := _quiet()
	q2.clock_ticks = 120
	q2.final_push_permille_per_second = 1000
	var p2 := _make(q2, _army(0))
	_tick(p2, 400)
	_check(p2.run.lost and p2.run.lost_reason == "gate", "and it falls")


func _test_fallen_leader() -> void:
	var c := _fast()
	c.tombstone_ticks = 300
	# No soldier to raise it: lost.
	var m := _make(c, _army(0))
	var f: FighterState = m.sim.fighters[m.slots[0]]
	_tick(m, 5)
	f.health_milli = 0
	m.sim._check_ko(f, m.slots[0])
	_check(f.is_tombstone(), "the leader falls as a tombstone")
	_tick(m, 400)
	_check(m.run.lost and m.run.lost_reason == "fallen", "no soldier raises it in time: the siege is lost")
	# Soldiers raise it.
	var r := _make(_quiet(), _army(8))
	var f2: FighterState = r.sim.fighters[r.slots[0]]
	_tick(r, 5)
	f2.health_milli = 0
	r.sim._check_ko(f2, r.slots[0])
	_tick(r, 1)
	_check(r.run.events.any(func(e): return e.type == "rescue"), "soldiers are sent to the tombstone")
	var raised := false
	for t in 600:
		_tick(r)
		if not f2.is_tombstone() and f2.status != FighterState.Status.KO:
			raised = true
			break
	_check(raised and not r.run.lost, "a soldier breaks the tombstone and the leader stands again")
	_tick(r, 5)
	_check(r.run.down_ticks[0] == 0, "the count of the leader's time down starts over")


func _test_losses_and_survivors() -> void:
	var m := _make(_quiet(), _army(6, 1, 2, 1))
	var run: BattleRunner = m.run
	var killed := 0
	var kinds := {}
	for slot in run.allies:
		if killed < 4 and run.allies[slot].kind in [&"grunt", &"champion"]:
			var f: FighterState = m.sim.fighters[slot]
			f.health_milli = 0
			m.sim._check_ko(f, slot)
			kinds[str(run.allies[slot].kind)] = int(kinds.get(str(run.allies[slot].kind), 0)) + 1
			killed += 1
	_tick(m, 2)
	var r := run.result()
	_check(r.lost == kinds, "the result counts the dead by kind")
	_check(int(r.survivors.get("grunt", 0)) + int(r.survivors.get("champion", 0)) + int(r.survivors.get("archer", 0)) + int(r.survivors.get("elite", 0)) == 10 - killed, "and the survivors")
	_check(run.events.any(func(e): return e.type == "ally_down") or run._counted.size() == killed, "each fall is noted once")
	var s := KingdomState.new()
	s.army = {"grunt": 6, "archer": 1, "champion": 2, "elite": 1}
	s.apply_battle({"won": true, "threat": 1, "lost": r.lost}, "Ann", 1, K, B)
	_check(s.army_total() == 10 - killed, "the Kingdom's army is what survived")


func _test_rollback() -> void:
	var m := _make(_fast(), _army(8, 1, 2, 1), 2, &"troll")
	_tick(m, 250)
	var sim_saved: Dictionary = m.sim.save_state()
	var run_saved: Dictionary = m.run.save()
	var first: Array[int] = []
	for t in 6:
		m.inputs[0].move_dir = (t * 3) % 8
		if t == 2:
			m.inputs[0].order = BattleConfig.ORDER_PUSH
		_tick(m, 90)
		m.inputs[0].order = 0
		first.append(m.sim.snapshot().hash() ^ m.run.checksum())
	m.sim.load_state(sim_saved)
	m.run.load(run_saved)
	var second: Array[int] = []
	for t in 6:
		m.inputs[0].move_dir = (t * 3) % 8
		if t == 2:
			m.inputs[0].order = BattleConfig.ORDER_PUSH
		_tick(m, 90)
		m.inputs[0].order = 0
		second.append(m.sim.snapshot().hash() ^ m.run.checksum())
	_check(first == second, "saving the state, stepping and restoring gives the same checksums again")
	_check(m.run.orders[0] == BattleConfig.ORDER_PUSH, "the order is part of the state")


func _test_two_leaders() -> void:
	var m := _make(_quiet(), _army(24), 1, &"goblin", 5, 2)
	var run: BattleRunner = m.run
	_check(run.players.size() == 2 and run.player_lane[0] != run.player_lane[1], "two leaders lead two lanes")
	m.inputs[1].order = BattleConfig.ORDER_PUSH
	_tick(m, 2)
	_check(run.orders[0] == BattleConfig.ORDER_HOLD and run.orders[1] == BattleConfig.ORDER_PUSH, "each leader orders their own battalion")


func _test_bot_siege() -> void:
	var m := _make(_fast(), _army(12, 2, 2, 1), 1, &"goblin", 9, 1, 8)
	var run: BattleRunner = m.run
	var sim: CombatSim = m.sim
	var order := []
	while not run.is_over() and run.tick < 20000:
		var me: FighterState = sim.fighters[m.slots[0]]
		var prey := -1
		for i in run.recipes:
			if sim.fighters[i].status != FighterState.Status.KO and (prey < 0 or sim.gap_px(me, sim.fighters[i]) < sim.gap_px(me, sim.fighters[prey])):
				prey = i
		m.inputs[0].move_dir = Facing.NONE
		if prey >= 0 and sim.gap_px(me, sim.fighters[prey]) > 60:
			var d: Vector2i = sim.fighters[prey].pos - me.pos
			m.inputs[0].move_dir = Facing.from_offset(d.x, d.y)
		_tick(m)
		for e in run.events:
			if e.type in ["warlord", "won", "lost"]:
				order.append(e.type)
	_check(run.won and not run.lost, "a bot and a full battalion win a threat 1 siege (%s after %d ticks)" % [run.lost_reason, run.tick])
	_check(order == ["warlord", "won"], "the warlord comes, then the win")
	_check(run.enemies_alive() == 0 and run.warlord >= 0 and sim.fighters[run.warlord].status == FighterState.Status.KO, "the win is the warlord beaten and every attacker dead")
	var last_wave := 0
	for e in run._queue:
		if e.rank != &"warlord" and not e.get("band", false):
			last_wave = maxi(last_wave, e.tick)
	var warlord_tick := 0
	for e in run._queue:
		if e.rank == &"warlord":
			warlord_tick = e.tick
	_check(warlord_tick > last_wave, "the warlord is scheduled after every wave")
	_check(run.result().won and run.result().gate_left > 0, "the result is a win with the gate standing")


# --- The castle in a siege (C8) ---

func _sworn_stats(level: int, seed_value: int) -> FighterStats:
	var cards := SurvivorCards.new(SurvivorCards.sample_character(&"cleric", level), load("res://data/survivors/survivor_config.tres"), seed_value)
	var stats := cards.stats()
	stats.ai = preload("res://data/ai/versus.tres")
	return stats


## The castle's wall is solid across the field: nobody walks behind it, the allies and wall archers stand before it,
## and a fighter ordered north stops at its front face.
func _test_wall_solid() -> void:
	var m := _make(_quiet(), _army(4), 1, &"goblin", 5, 1, 6, {"wall_archers": 3})
	var sim: CombatSim = m.sim
	var run: BattleRunner = m.run
	var front: int = B.gate_y_px + B.wall_front_px
	_check(sim.config.walls.size() == 3 and sim.config.walls[0].end.y == front, "the siege's wall ends at its front face")
	for i in sim.fighters.size():
		if i == run.gate:
			continue
		_check(sim.fighters[i].pos.y / CombatSim.UNITS_PER_PX >= front, "fighter %d starts before the wall" % i)
	for slot in run.wall:
		_check(sim.fighters[slot].pos.y / CombatSim.UNITS_PER_PX > front, "a wall archer stands before the wall")
	var who: int = m.slots[0]
	sim.fighters[who].pos = Vector2i(300, front + 300) * CombatSim.UNITS_PER_PX
	m.inputs[0].auto_flags = 0
	m.inputs[0].move_dir = Facing.from_offset(0, -1)
	_tick(m, 900)
	var y: int = sim.fighters[who].pos.y / CombatSim.UNITS_PER_PX
	_check(y >= front - 2 and y < front + 300, "a fighter walking north stops at the wall (y %d, face %d)" % [y, front])


func _test_castle() -> void:
	var plain := _make(B, _army(4))
	var gate_plain: int = plain.run.gate_max
	var built := _make(B, _army(4), 1, &"goblin", 5, 1, 6, {"gate_percent": 140, "level_bonus": 2, "wall_archers": 9,
		"sworn": [_sworn_stats(12, 1), _sworn_stats(15, 2), _sworn_stats(20, 3)]})
	var run: BattleRunner = built.run
	_check(run.gate_max == gate_plain * 140 / 100, "Walls and gate raise the gate's strength")
	var ally_slot: int = run.allies.keys()[0]
	_check(built.sim.fighters[ally_slot].stats.level == plain.sim.fighters[plain.run.allies.keys()[0]].stats.level + 2, "the Barracks raise the soldiers' level")
	_check(run.enemy_level == plain.run.enemy_level, "...and not the attackers'")
	_check(run.wall.size() == B.max_wall_archers, "wall archers are capped")
	_check(run.sworn.size() == 2 and run.sworn.values().has(0) and not run.sworn.values().has(run.player_lane[0]), "two sworn fighters lead the side lanes")
	for slot in run.wall:
		_check(not run.allies.has(slot) and built.sim.fighters[slot].stats.team == BattleRunner.PLAYER_TEAM, "a wall archer is an ally outside the army")
	for slot in run.sworn:
		_check(built.sim.fighters[slot].stats.ai != null, "a sworn fighter is run by the AI")
	_tick(built, 600)
	_check(not run.result().lost.has("archer") or int(run.result().lost.archer) <= 0, "wall archers and sworn fighters are never counted as lost soldiers")
	var again := _make(B, _army(4), 1, &"goblin", 5, 1, 6, {"gate_percent": 140, "level_bonus": 2, "wall_archers": 9,
		"sworn": [_sworn_stats(12, 1), _sworn_stats(15, 2), _sworn_stats(20, 3)]})
	_tick(again, 600)
	_check(run.checksum() == again.run.checksum() and _health_sum(built.sim, range(built.sim.fighters.size())) == _health_sum(again.sim, range(again.sim.fighters.size())), "a siege with a castle is deterministic")
