extends SceneTree
## Headless tests for the Ember Marches' four field bosses (docs/design/ember-marches.md): the zone's map and units;
## Cinderwick's contracts (paid with blows, falling due, growing him), Lady Brimstone's lava tide and islands, the
## Ashen Magistrate's verdicts (breaking one costs, keeping one overrules him), Forgeborn Axel's reforge; the rules
## helper; determinism. Run with:
##   godot --headless --path . --script res://tests/test_demon_bosses.gd

const REGION: WorldRegion = preload("res://data/world/regions/ember_marches.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_rules()
	_test_cinderwick()
	_test_brimstone()
	_test_magistrate()
	_test_axel()
	_test_determinism()
	if _failures.is_empty():
		print("test_demon_bosses: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(id: StringName, seed_value := 5) -> Dictionary:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 22)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var camp := -1
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			camp = k
	var p := sim.add_fighter(player, map.camps[camp].center + Vector2i(0, 420), 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 22)
	var w := {"map": map, "sim": sim, "runner": runner, "p": p, "camp": camp}
	_tick(w, 30)
	_put(w, p, map.camps[camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		w.sim.step(idle)
		if heal:
			w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000


func _put(w: Dictionary, slot: int, at: Vector2i) -> void:
	w.sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


func _field(w: Dictionary) -> DemonBoss:
	return w.runner.camps[w.camp].field


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[w.camp].slots[0]]


func _hit_boss(w: Dictionary) -> void:
	w.sim.events.append({"type": "hit", "attacker": w.p, "target": w.runner.camps[w.camp].slots[0]})
	w.runner.step()
	w.sim.events.clear()


func _test_map() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 22)
	var ids: Array[StringName] = []
	for c in map.camps:
		if c.has("boss"):
			ids.append(c.boss)
	_check(ids == REGION.boss_camps and ids.size() == 4, "a yard for each demon field boss")
	_check(map.braziers.size() == 4, "four braziers")
	_check(map.monster_level >= 21 and map.monster_level <= 25, "the monsters are level 21 to 25")
	_check(WorldRun.ALL.has(REGION) and WorldRun.ALL.has(REGION.arena), "the zone and its arena are registered")
	_check(WorldRun.zone_for(23) == REGION and WorldRun.zone_for(3) != REGION, "Go picks the Marches from level 21")
	for id in ["cinderwick", "brimstone", "magistrate", "axel", "zulvahar"]:
		var unit: UnitData = load("res://data/units/demon_%s.tres" % id)
		_check(unit != null and unit.category == UnitData.Category.BOSS, "%s is a Boss unit" % id)
	_check(load("res://data/units/collector.tres") != null, "the collector exists")


func _test_rules() -> void:
	var f := FighterState.new(BASE.duplicate(), null)
	var a := ActionData.new()
	a.kind = ActionData.Kind.DODGE
	f.status = FighterState.Status.ACTION
	f.action = a
	_check(ClauseRules.broken(f, ClauseRules.DODGE), "a dodge breaks no dodging")
	_check(not ClauseRules.broken(f, ClauseRules.DODGE, true), "a dodge already under way is one breach")
	_check(not ClauseRules.broken(f, ClauseRules.ATTACK), "a dodge is no attack")
	a.kind = ActionData.Kind.ATTACK
	_check(ClauseRules.broken(f, ClauseRules.ATTACK), "an attack breaks no striking")
	a.kind = ActionData.Kind.PARRY
	_check(ClauseRules.broken(f, ClauseRules.DEFEND), "a parry breaks no defending")
	_check(ClauseRules.broken(f, ClauseRules.STILL, false, true), "walking breaks standing still")
	_check(not ClauseRules.broken(f, ClauseRules.STILL), "standing is fine")


func _test_cinderwick() -> void:
	var w := _awake_for(&"cinderwick")
	var f := _field(w)
	_check(f.marked < 0, "no contract at first")
	_tick(w, DemonBoss.CONTRACT_EVERY)
	_check(f.marked == w.p, "he names the player")
	# Pay it with blows.
	for i in DemonBoss.CONTRACT_HITS:
		_hit_boss(w)
	_check(f.marked < 0 and f.power == 0, "eight blows pay the contract")
	_check(_boss(w).mark_ticks > 0, "a paid contract leaves him exposed")
	# Let the next one fall due.
	_tick(w, DemonBoss.CONTRACT_EVERY + 5)
	_check(f.marked == w.p, "the next contract is named")
	_tick(w, DemonBoss.CONTRACT_TICKS + 5)
	_check(f.power == 1, "a contract that falls due makes him stronger")
	# The mark dies: he grows again.
	_tick(w, DemonBoss.CONTRACT_EVERY + 5)
	_check(f.marked == w.p, "a third contract")
	w.sim.fighters[w.p].status = FighterState.Status.KO
	f.step()
	_check(f.power == 2 and f.marked < 0, "the mark dying makes him stronger")


func _awake_for(id: StringName) -> Dictionary:
	return _world(id)


func _test_brimstone() -> void:
	var w := _awake_for(&"brimstone")
	var f := _field(w)
	_check(f.islands.size() == DemonBoss.ISLANDS and f.tide == &"ebb", "four islands, the tide is out")
	_tick(w, DemonBoss.EBB_TICKS + 2)
	_check(f.tide == &"warn" and f.dry.size() == 2, "the tide warns and two islands are lit")
	var first: Array[int] = f.dry.duplicate()
	_boss(w).dormant = true
	_tick(w, DemonBoss.WARN_TICKS)
	_check(f.tide == &"flood", "then it floods")
	# Off the islands: burned. On a dry island: safe.
	_put(w, w.p, f.center)
	var before: int = w.sim.fighters[w.p].health_milli
	_tick(w, DemonBoss.TIDE_EVERY, false)
	_check(w.sim.fighters[w.p].health_milli < before, "standing in the flood burns")
	_put(w, w.p, f.islands[first[0]])
	before = w.sim.fighters[w.p].health_milli
	_tick(w, DemonBoss.TIDE_EVERY * 2, false)
	_check(w.sim.fighters[w.p].health_milli >= before, "a dry island is safe")
	_check(f.on_dry(f.islands[first[0]]) and not f.on_dry(f.center), "on_dry reads the islands")
	_tick(w, DemonBoss.FLOOD_TICKS)
	_tick(w, DemonBoss.EBB_TICKS + 2)
	_check(f.tide == &"warn" and f.dry != first, "the lit pair shifts")


func _test_magistrate() -> void:
	var w := _awake_for(&"magistrate")
	var f := _field(w)
	_tick(w, DemonBoss.VERDICT_EVERY + 2)
	_check(f.verdict == &"warn" and f.rule != &"", "he reads a verdict")
	_tick(w, DemonBoss.VERDICT_WARN + 1)
	_check(f.verdict == &"hold", "the verdict holds")
	# Keep it: overruled.
	f.rule = ClauseRules.ATTACK
	_tick(w, DemonBoss.VERDICT_HOLD + 2)
	_check(f.verdict == &"idle" and _boss(w).mark_ticks > 0, "a court that keeps the rule is overruled")
	# Break the next one.
	_tick(w, DemonBoss.VERDICT_EVERY + 2)
	_tick(w, DemonBoss.VERDICT_WARN + 1)
	f.rule = ClauseRules.ATTACK
	var a := ActionData.new()
	a.kind = ActionData.Kind.ATTACK
	var pf: FighterState = w.sim.fighters[w.p]
	pf.status = FighterState.Status.ACTION
	pf.action = a
	var before := pf.health_milli
	w.runner.step()
	_check(f.guilty.has(w.p) and pf.health_milli < before, "striking during an attack verdict is guilty")
	pf.status = FighterState.Status.FREE
	pf.action = null


func _test_axel() -> void:
	var w := _awake_for(&"axel")
	var f := _field(w)
	_tick(w, 40)
	_check(f.armor == &"cold" and _boss(w).buff != null and _boss(w).buff.damage_taken_percent == 50, "his armor is cold: he takes half")
	_tick(w, DemonBoss.COLD_TICKS)
	_check(f.armor == &"glow", "the anvil rings")
	for i in DemonBoss.REFORGE_HITS:
		_hit_boss(w)
	_tick(w, DemonBoss.GLOW_TICKS)
	_check(f.armor == &"open" and not f.doubled and _boss(w).mark_ticks > 0, "six blows reforge it: he is open")
	_tick(w, DemonBoss.OPEN_TICKS + DemonBoss.COLD_TICKS + 5)
	_check(f.armor == &"glow", "the anvil rings again")
	_tick(w, DemonBoss.GLOW_TICKS + 2)
	_check(f.armor == &"cold" and f.doubled, "too few blows: it comes back twice as hard")
	_tick(w, 40)
	_check(_boss(w).buff != null and _boss(w).buff.damage_taken_percent == 25, "he takes a quarter")


func _test_determinism() -> void:
	var sums: Array[int] = []
	for run in 2:
		var w := _awake_for(&"brimstone")
		_tick(w, 900)
		sums.append(_field(w).checksum())
	_check(sums[0] == sums[1], "the same seed gives the same fight")
