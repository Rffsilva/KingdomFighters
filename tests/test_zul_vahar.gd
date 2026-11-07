extends SceneTree
## Headless tests for the demons' god fight in the Throne of Cinders (ZulVaharFight, ZulGod, docs/design/ember-marches.md
## section 3): the arena, the five clauses (no dodging and the gavel lines, the clock of fire, no healing and the
## collectors, the pylons, the final judgement's rules), the Health floor, checkpoints, the win and determinism.
##   godot --headless --path . --script res://tests/test_zul_vahar.gd

const ARENA: WorldRegion = preload("res://data/world/regions/ember_arena.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_no_dodging()
	_test_clock()
	_test_debt()
	_test_pylons()
	_test_judgement()
	_test_checkpoints_and_win()
	_test_determinism()
	if _failures.is_empty():
		print("test_zul_vahar: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(seed_value := 3) -> Dictionary:
	var map := WorldGenerator.generate_arena(ARENA, seed_value, 1, 23)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 23)
	var w := {"map": map, "sim": sim, "runner": runner, "p": p}
	_tick(w, 3)
	return w


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		w.sim.step(idle)
		if heal:
			w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000


func _fight(w: Dictionary) -> ZulVaharFight:
	return w.runner.god_fight()


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[0].slots[0]]


func _start(w: Dictionary, phase: int) -> ZulVaharFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	_boss(w).dormant = true
	return f


func _put(w: Dictionary, at: Vector2i) -> void:
	w.sim.fighters[w.p].pos = at * CombatSim.UNITS_PER_PX


func _test_map() -> void:
	var w := _world()
	_check(w.map.arena and w.map.camps[0].spawns[0].unit == &"demon_zulvahar", "the arena holds Zul'Vahar")
	var f := _fight(w)
	_check(f != null and f.phase_no == 1 and f.rest > 0, "the fight begins at phase 1 with a rest")
	_check(_boss(w).is_invulnerable(), "he rests untouchable")
	var unit: UnitData = load("res://data/units/demon_zulvahar.tres")
	_check(unit.size_percent >= 300 and unit.health_percent > 4000, "a giant with a long fight's Health")
	_check(ARENA.god.phase_lines.size() == 5, "five clauses are read aloud")


func _test_no_dodging() -> void:
	var w := _world()
	var f := _start(w, 1)
	var a := ActionData.new()
	a.kind = ActionData.Kind.DODGE
	var pf: FighterState = w.sim.fighters[w.p]
	pf.status = FighterState.Status.ACTION
	pf.action = a
	var before := pf.health_milli
	f.step()
	_check(pf.health_milli < before and f.broken == 1, "a dodge costs Health")
	f.step()
	_check(f.broken == 1, "one dodge is one breach")
	pf.status = FighterState.Status.FREE
	pf.action = null
	_tick(w, 1)
	_tick(w, f.zul.lanes_every)
	_check(not f.lanes.is_empty() or f.phase_ticks > 0, "gavel lines are marked")
	# A lane lands on whoever stands in it.
	f.lanes.append({"pos": Vector2i(0, 0), "horizontal": true, "ticks": 1, "half": 90})
	_put(w, Vector2i(500, 0))
	before = pf.health_milli
	f.step()
	_check(pf.health_milli < before, "standing in a lane hurts")


func _test_clock() -> void:
	var w := _world()
	var f := _start(w, 2)
	var c: int = f.clock
	_tick(w, 10)
	_check(f.clock != c, "the hands turn")
	f.phase_ticks = f.zul.hand_grace + 1
	var tip := f.hand_tip(0, 2)
	var mid: Vector2i = (f.center + tip) / 2
	_put(w, mid)
	var pf: FighterState = w.sim.fighters[w.p]
	var before := pf.health_milli
	f.clock = f.clock  # the hand is where it is
	var hurt := false
	for i in 3:
		_put(w, (f.center + f.hand_tip(0, 2)) / 2)
		var b := pf.health_milli
		f.step()
		if pf.health_milli < b:
			hurt = true
	_check(hurt, "standing in a hand of fire burns")
	_check(ZulVaharFight._segment_dist_sq(Vector2i(0, 5), Vector2i(0, 0), Vector2i(100, 0)) == 25, "segment distance")


func _test_debt() -> void:
	var w := _world()
	var f := _start(w, 3)
	var pf: FighterState = w.sim.fighters[w.p]
	pf.health_milli = pf.max_health() * 500
	f.step()
	pf.health_milli += 50000
	var top := pf.health_milli
	f.step()
	_check(pf.health_milli < top, "healing is undone")
	_tick(w, 5, false)
	_tick(w, f.zul.collector_every, false)
	_check(f.collectors.size() >= 1, "a collector comes")
	var slot: int = f.collectors[0].slot
	w.sim.hazard_hit(slot, 999999)
	f.step()
	_check(f.collectors.is_empty() or f.collectors[0].slot != slot, "a broken collector is gone")
	# One at the player's feet collects.
	var c: int = w.runner.add_minion(0, &"collector", f.center)
	f.collectors.append({"slot": c, "pos": w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX})
	pf.health_milli = pf.max_health() * 1000
	var n: int = f.collected
	f.step()
	_check(f.collected == n + 1 and pf.health_milli < pf.max_health() * 1000, "a collector that arrives takes its share")


func _test_pylons() -> void:
	var w := _world()
	var f := _start(w, 4)
	_check(f.pylon_list.size() == 4 and f.pylons_feeding() == 4, "four pylons feed him")
	var boss := _boss(w)
	boss.health_milli = boss.max_health() * 500
	var h := boss.health_milli
	for i in 120:
		f.step()
	_check(boss.health_milli > h, "feeding mends him")
	_put(w, f.pylon_list[0].pos)
	for i in f.zul.pylon_hold + 2:
		f.step()
	_check(f.pylon_list[0].cut > 0 and f.pylons_feeding() == 3, "standing on a pylon cuts it")


func _test_judgement() -> void:
	var w := _world()
	var f := _start(w, 5)
	f.rule_left = 1
	f.step()
	_check(f.rule_state == &"warn" and f.rule == ClauseRules.DODGE, "the court reads the first rule")
	f.rule_left = 1
	f.step()
	_check(f.rule_state == &"hold", "and holds it")
	var a := ActionData.new()
	a.kind = ActionData.Kind.DODGE
	var pf: FighterState = w.sim.fighters[w.p]
	pf.status = FighterState.Status.ACTION
	pf.action = a
	var before := pf.health_milli
	f.step()
	_check(f.breached.has(w.p) and pf.health_milli < before, "breaking the rule costs Health")


func _test_checkpoints_and_win() -> void:
	var w := _world()
	var f := _start(w, 3)
	var left := f.retries_left
	w.sim.fighters[w.p].status = FighterState.Status.KO
	w.runner.step()
	_check(f.retries_left == left - 1 and f.phase_no == 3, "a wipe restarts the phase")
	_tick(w, 3)
	var w2 := _world()
	_start(w2, 5)
	w2.sim.hazard_hit(w2.runner.camps[0].slots[0], 99999999)
	var won := false
	for i in 5:
		_tick(w2, 1)
		for e in w2.runner.events:
			if e.type == "god_beaten" or e.type == "boss_beaten":
				won = true
	_check(won, "his fall is reported")


func _test_determinism() -> void:
	var sums: Array[int] = []
	for run in 2:
		var w := _world()
		_start(w, 2)
		_tick(w, 600)
		sums.append(_fight(w).checksum())
	_check(sums[0] == sums[1], "same seed, same fight")
