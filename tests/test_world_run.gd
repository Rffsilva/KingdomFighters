extends SceneTree
## Headless tests for the Open World's rules (WorldRunner): a camp's soldiers come in asleep when a player
## is near and go away after a while without one, walking up wakes them, a hit on one wakes the pack, a cleared
## camp stays cleared with a chest, a fall loses the unopened chests and stands the party at the outpost,
## the spring heals, two runs of one seed agree, and camp loot is a small chest. Run with:
##   godot --headless --path . --script res://tests/test_world_run.gd

const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_spawn_and_wake()
	_test_despawn()
	_test_clear_and_chest()
	_test_fall()
	_test_spring()
	_test_determinism()
	_test_loot()
	if _failures.is_empty():
		print("test_world_run: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _make(seed_value := 3) -> Array:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 3)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 3)
	return [map, sim, runner, p]


func _run(sim: CombatSim, runner: WorldRunner, ticks: int) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in ticks:
		runner.step()
		sim.step(idle)


func _put(sim: CombatSim, p: int, at: Vector2i) -> void:
	sim.fighters[p].pos = at * CombatSim.UNITS_PER_PX


func _test_spawn_and_wake() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	_run(sim, runner, 30)
	_check(runner.alive_count() == 0, "nothing spawns at the outpost, far from every camp")
	var camp: Dictionary = map.camps[0]
	_put(sim, w[3], camp.center + Vector2i(0, 1300))
	_run(sim, runner, 30)
	_check(runner.camps[0].state == WorldRunner.Camp.SPAWNED, "a camp spawns when a player comes within range")
	_check(runner.camps[0].slots.size() == camp.spawns.size(), "the whole pack is in")
	var asleep := true
	for s in runner.camps[0].slots:
		asleep = asleep and sim.fighters[s].dormant
	_check(asleep, "they sleep")
	_put(sim, w[3], camp.center + Vector2i(0, 300))
	_run(sim, runner, 30)
	var awake := true
	for s in runner.camps[0].slots:
		awake = awake and not sim.fighters[s].dormant
	_check(awake, "walking up wakes the camp")


func _test_despawn() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	_put(sim, w[3], map.camps[0].center + Vector2i(0, 1300))
	_run(sim, runner, 30)
	var count := sim.fighters.size()
	_put(sim, w[3], map.spawn)
	_run(sim, runner, REGION.despawn_ticks + 60)
	_check(runner.camps[0].state == WorldRunner.Camp.ASLEEP, "a camp nobody is near resets")
	_check(runner.alive_count() == 0, "its soldiers are out of the world")
	_put(sim, w[3], map.camps[0].center + Vector2i(0, 1300))
	_run(sim, runner, 30)
	_check(sim.fighters.size() == count, "the slots are used again (%d vs %d)" % [sim.fighters.size(), count])
	# A hit on one wakes the rest.
	var first: int = runner.camps[0].slots[0]
	sim.fighters[first].dormant = false
	_run(sim, runner, 20)
	var awake := true
	for s in runner.camps[0].slots:
		awake = awake and not sim.fighters[s].dormant
	_check(awake, "one woken soldier wakes its camp-mates")


func _clear(sim: CombatSim, runner: WorldRunner, k: int) -> void:
	for s in runner.camps[k].slots:
		sim.fighters[s].health_milli = 0
		sim.fighters[s].status = FighterState.Status.KO
		sim.fighters[s].dormant = false
	_run(sim, runner, 2)


func _test_clear_and_chest() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	_put(sim, w[3], map.camps[1].center + Vector2i(0, 1300))
	_run(sim, runner, 30)
	_clear(sim, runner, 1)
	_check(runner.camps[1].state == WorldRunner.Camp.CLEARED, "all down clears the camp")
	_check(runner.camps[1].chest == WorldRunner.Chest.READY, "its chest is ready")
	_check(runner.kills == map.camps[1].spawns.size(), "every soldier counted once (%d)" % runner.kills)
	_check(runner.xp > 0, "kills give XP")
	_put(sim, w[3], map.spawn)
	_run(sim, runner, REGION.despawn_ticks + 60)
	_check(runner.camps[1].state == WorldRunner.Camp.CLEARED, "a cleared camp stays cleared")
	_check(runner.chest_at(w[3]) == -1, "the chest is not at the outpost")
	_put(sim, w[3], map.camps[1].chest + Vector2i(20, 0))
	_check(runner.chest_at(w[3]) == 1, "standing at the chest finds it")
	_check(runner.open_chest(1) and not runner.open_chest(1), "a chest opens once")
	_check(runner.chests_opened == [1], "the opened chest is kept")


func _test_fall() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	_put(sim, w[3], map.camps[2].center + Vector2i(0, 1300))
	_run(sim, runner, 30)
	_clear(sim, runner, 2)
	sim.fighters[w[3]].status = FighterState.Status.KO
	_run(sim, runner, 2)
	_check(runner.failed, "everyone down is a fall")
	_check(runner.lose_unopened_chests() == 1, "the unopened chest is lost")
	_check(runner.camps[2].chest == WorldRunner.Chest.LOST, "and marked lost")
	runner.respawn_party()
	_check(not runner.failed and sim.fighters[w[3]].status != FighterState.Status.KO, "the party stands up")
	var d: Vector2i = sim.fighters[w[3]].pos / CombatSim.UNITS_PER_PX - map.spawn
	_check(absi(d.x) < 200 and absi(d.y) < 200, "at the outpost")
	_check(runner.camps[2].state == WorldRunner.Camp.CLEARED, "the cleared camp is still cleared")


func _test_spring() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var f: FighterState = sim.fighters[w[3]]
	_put(sim, w[3], map.spring)
	f.health_milli = f.max_health() * 500
	_run(sim, runner, 120)
	_check(f.health_milli > f.max_health() * 500, "the spring heals")
	_put(sim, w[3], map.spawn)
	var before := f.health_milli
	_run(sim, runner, 120)
	_check(f.health_milli <= before + f.max_health() * 60, "and only at the spring")


func _test_determinism() -> void:
	var sums: Array[int] = []
	for i in 2:
		var w := _make(11)
		var map: WorldMap = w[0]
		_put(w[1], w[3], map.camps[0].center + Vector2i(0, 600))
		_run(w[1], w[2], 400)
		sums.append(w[2].checksum() ^ _positions(w[1]))
	_check(sums[0] == sums[1], "two runs of one seed agree")


func _positions(sim: CombatSim) -> int:
	var parts: Array[String] = []
	for f in sim.fighters:
		parts.append("%s%d" % [f.pos, f.health_milli])
	return "".join(parts).hash()


func _test_loot() -> void:
	var map := WorldGenerator.generate(REGION, 3, 1, 3)
	var chest := WorldLoot.camp_chest(REGION, CHEST_CONFIG, GEAR_POOL, 3, &"barbarian", 3, 0, false)
	var big := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, 3, 13, 0, &"barbarian", 3, 0)
	_check(chest.gear.size() <= REGION.chest_gear, "a camp chest holds %d piece" % REGION.chest_gear)
	_check(chest.gold < big.gold, "and less gold than a dungeon chest")
	# One loot level (2026-11-11): the monsters' level sets the tier and the gold, the region's depths the rarity.
	_check(REGION.chest_depth == 2 and REGION.boss_chest_depth == 3 and REGION.god_chest_depth == 4, "a camp, a field boss and the god roll at depths 2, 3 and 4")
	_check(chest.gold == CHEST_CONFIG.gold_per_level * 3 * REGION.chest_gold_percent / 100, "a camp's gold is its share of 100 a monster level")
	for seed_value in 60:
		for g in WorldLoot.camp_chest(REGION, CHEST_CONFIG, GEAR_POOL, 3, &"barbarian", seed_value, 0, true).gear:
			_check(g.tier() <= 2, "level 3 monsters' camps never hold tier 3 or 4")
		for g in WorldLoot.camp_chest(REGION, CHEST_CONFIG, GEAR_POOL, 28, &"barbarian", seed_value, 0, true).gear:
			_check(g.tier() >= 3, "level 28 monsters' camps hold tier 3 and 4")
	var fighter := WorldLoot.camp_chest(REGION, CHEST_CONFIG, GEAR_POOL, 3, &"barbarian", 3, 4, true)
	_check(fighter.gear.size() <= REGION.fighter_chest_gear and fighter.gear.size() >= chest.gear.size(), "the Fighter's camp holds more")
	var sum := ChestLoot.new()
	WorldLoot.add(sum, chest)
	WorldLoot.add(sum, fighter)
	_check(sum.gold == chest.gold + fighter.gold and sum.gear.size() == chest.gear.size() + fighter.gear.size(), "chests add up")
	_check(map != null, "the map is made")
