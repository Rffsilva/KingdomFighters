extends SceneTree
## Headless tests for the Open World's patrols, the Quartermaster and the bounty board: patrols exist in the map, walk
## their loop, spot a player and hunt, are counted when cleared; bounties roll the same for one seed and finish from
## the runner; the Quartermaster refills. Run with:
##   godot --headless --path . --script res://tests/test_world_patrols.gd

const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_patrols()
	_test_bounties()
	_test_restock()
	_test_one_archer_a_pack()
	if _failures.is_empty():
		print("test_world_patrols: all passed")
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


func _test_patrols() -> void:
	var w := _make()
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	_check(map.patrols.size() == REGION.patrol_count, "the map holds its patrols")
	_check(map.quartermaster != Vector2i.ZERO and map.board != Vector2i.ZERO, "the outpost has a Quartermaster and a board")
	var pt: Dictionary = map.patrols[0]
	_put(sim, w[3], pt.loop[0] + Vector2i(0, 1500))
	_run(sim, runner, 30)
	_check(runner.patrols[0].state == WorldRunner.Camp.SPAWNED, "a patrol comes in when a player is near")
	var first: Vector2i = runner.patrols[0].at
	_run(sim, runner, 120)
	_check(runner.patrols[0].at != first, "and walks its loop")
	_put(sim, w[3], runner.patrols[0].at + Vector2i(100, 0))
	_run(sim, runner, 30)
	_check(runner.patrols[0].hunting, "it spots a player who comes close and hunts")
	for s in runner.patrols[0].slots:
		sim.fighters[s].health_milli = 0
		sim.fighters[s].status = FighterState.Status.KO
	_run(sim, runner, 5)
	_check(runner.patrols_cleared == 1, "a broken patrol is counted")
	var a := _make()
	var b := _make()
	_put(a[1], a[3], pt.loop[0] + Vector2i(0, 1500))
	_put(b[1], b[3], pt.loop[0] + Vector2i(0, 1500))
	_run(a[1], a[2], 200)
	_run(b[1], b[2], 200)
	_check(a[2].checksum() == b[2].checksum(), "two runs of one seed agree")


func _test_bounties() -> void:
	var a := _make()
	var b := _make()
	var ra: WorldRunner = a[2]
	var rb: WorldRunner = b[2]
	_check(ra.bounties.size() == REGION.bounty_count and ra.bounties[0].kind == &"clear_camp", "the board starts with a camp to clear")
	var same := true
	for i in ra.bounties.size():
		same = same and ra.bounties[i].text == rb.bounties[i].text
	_check(same, "the same seed gives the same board")
	_check(not ra.bounty_ready(0), "a fresh bounty is not done")
	var camp: int = ra.bounties[0].camp
	var run: Dictionary = ra.camps[camp]
	run.state = WorldRunner.Camp.CLEARED
	_check(ra.bounty_ready(0), "a cleared camp finishes its bounty")
	var loot := WorldLoot.bounty(REGION, preload("res://data/loot/chest_config.tres"), 3, int(ra.bounties[0].gold), 5, 0)
	_check(loot.gold == int(ra.bounties[0].gold), "the bounty pays its gold")


func _test_restock() -> void:
	var w := _make()
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var f := sim.fighters[w[3]]
	pass
	f.health_milli = 1000
	_check(runner.needs_restock(w[3]), "a hurt fighter needs the Quartermaster")
	_check(runner.restock_cost() == REGION.quartermaster_gold_per_level * 3, "the price is per monster level")
	runner.restock(w[3])
	_check(f.health_milli == f.max_health() * 1000, "he fills Health back up")


## A single archer per camp and per patrol (Ricardo 2026-11-06), carrying the goblins' bow; every other Grunt keeps the cleaver.
func _test_one_archer_a_pack() -> void:
	for seed_value in [3, 11]:
		var parts: Array = _make(seed_value)
		var map: WorldMap = parts[0]
		var runner: WorldRunner = parts[2]
		var packs: Array = []
		for c in map.camps:
			if not c.has("boss"):
				packs.append(c.spawns)
		for pt in map.patrols:
			packs.append(pt.spawns)
		_check(packs.size() >= 5, "there are packs to look at")
		for pack in packs:
			var archers := 0
			for s in pack:
				var recipe := {"camp": 0, "rank": s.rank, "level": 3, "fighter": s.get("fighter", &""), "tile": s.tile,
					"party": 1, "pos": Vector2i.ZERO, "unit": &"", "archer": s.get("archer", false)}
				if s.rank == &"fighter":
					continue
				var stats := runner.stats_for(recipe)
				if stats.weapon != null and stats.weapon.ranged:
					archers += 1
			_check(archers == 1, "a pack has exactly one archer (%d)" % archers)
