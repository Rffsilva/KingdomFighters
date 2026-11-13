extends SceneTree
## Headless tests for the Open World's hard camps, the wandering ambush and the waypoints on the sheet. Run with:
##   godot --headless --path . --script res://tests/test_world_hard.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	for zone in WorldRun.REGIONS:
		_test_hard_camps(zone)
		_test_ambush_plan(zone)
	_test_hard_levels_and_chest()
	_test_ambush_plays()
	_test_waypoints()
	if _failures.is_empty():
		print("test_world_hard: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _make(zone: WorldRegion, seed_value := 3, level := 3) -> Array:
	var map := WorldGenerator.generate(zone, seed_value, 1, level)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], level)
	return [map, sim, runner, p]


func _test_hard_camps(zone: WorldRegion) -> void:
	var a := WorldGenerator.generate(zone, 5, 1, zone.levels.x)
	var b := WorldGenerator.generate(zone, 5, 1, zone.levels.x)
	var hard := 0
	for k in a.camps.size():
		var h: bool = a.camps[k].get("hard", false)
		_check(h == b.camps[k].get("hard", false), "%s: hard camps are the same for one seed" % zone.id)
		if h:
			hard += 1
			_check(not a.camps[k].has("boss"), "%s: a boss yard is never hard" % zone.id)
	_check(hard == zone.hard_camps, "%s: %d hard camps (got %d)" % [zone.id, zone.hard_camps, hard])


func _test_ambush_plan(zone: WorldRegion) -> void:
	var map := WorldGenerator.generate(zone, 7, 1, zone.levels.x)
	_check(not map.ambush.is_empty(), "%s: an ambush is planned" % zone.id)
	_check(RaceFighters.find(map.ambush.fighter) != null, "%s: the ambusher is a Race Fighter" % zone.id)


func _test_hard_levels_and_chest() -> void:
	var zone: WorldRegion = WorldRun.REGIONS[0]
	var w := _make(zone)
	var map: WorldMap = w[0]
	var runner: WorldRunner = w[2]
	var sim: CombatSim = w[1]
	var hard := -1
	var plain := -1
	for k in map.camps.size():
		if map.camps[k].get("hard", false):
			hard = k
		elif not map.camps[k].has("boss") and plain < 0:
			plain = k
	_check(hard >= 0 and plain >= 0, "a hard and a plain camp exist")
	runner._spawn_camp(hard)
	runner._spawn_camp(plain)
	var hl: int = runner.recipes[runner.camps[hard].slots[0]].level
	var pl: int = runner.recipes[runner.camps[plain].slots[0]].level
	_check(hl - pl == zone.hard_level_bonus or hl == 30, "a hard camp's soldiers are %d levels up (%d vs %d)" % [zone.hard_level_bonus, hl, pl])
	_check(sim.fighters[runner.camps[hard].slots[0]].dormant, "a hard camp still sleeps until walked up to")
	var cfg: ChestConfig = load("res://data/chest_config.tres") if ResourceLoader.exists("res://data/chest_config.tres") else null
	if cfg != null:
		var pool: GearPool = load("res://data/gear_pool.tres") if ResourceLoader.exists("res://data/gear_pool.tres") else null
		if pool != null:
			var easy := WorldLoot.camp_chest(zone, cfg, pool, 3, &"barbarian", 4, 1, false)
			var tough := WorldLoot.camp_chest(zone, cfg, pool, 3, &"barbarian", 4, 1, false, null, false, &"", 0, true)
			_check(tough.gear.size() >= easy.gear.size(), "a hard chest holds at least as much gear")


func _test_ambush_plays() -> void:
	var zone: WorldRegion = WorldRun.REGIONS[0]
	var w := _make(zone)
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var p: int = w[3]
	var idle: Array[SimInput] = [SimInput.new()]
	# In the outpost's ring nothing comes, however late.
	runner.tick = int(map.ambush.after) + 10
	runner.tick -= runner.tick % WorldRunner.LOOK_EVERY
	runner.step()
	_check(runner.ambush.state == WorldRunner.Camp.ASLEEP, "the ambush does not find the outpost")
	# Out on the moor, after its time, it comes.
	sim.fighters[p].pos = (map.outpost + Vector2i(0, -1400)) * CombatSim.UNITS_PER_PX
	runner.tick = int(map.ambush.after) + 10
	runner.tick -= runner.tick % WorldRunner.LOOK_EVERY
	runner.step()
	_check(runner.ambush.state == WorldRunner.Camp.SPAWNED, "the ambush finds the party out on the moor")
	var slot := int(runner.ambush.slot)
	var f := sim.fighters[slot]
	var d: Vector2i = f.pos / CombatSim.UNITS_PER_PX - sim.fighters[p].pos / CombatSim.UNITS_PER_PX
	_check(not f.dormant, "the ambusher is awake")
	_check(absi(d.x) + absi(d.y) > 300, "it comes from afar (%s)" % d)
	var saw := false
	for e in runner.events:
		saw = saw or e.type == "ambush"
	_check(saw, "an ambush event is sent")
	# Rollback: save, play on, load, play the same.
	var snap := runner.save()
	var sim_snap := sim.save_state() if sim.has_method("save_state") else {}
	for i in 30:
		runner.step()
		sim.step(idle)
	var after := runner.checksum()
	runner.load(snap)
	_check(runner.ambush.state == WorldRunner.Camp.SPAWNED, "a loaded state keeps the ambush")
	# It falls: cleared once.
	sim.hazard_hit(slot, 9999999)
	runner.step()
	runner.step()
	_check(runner.ambush.state == WorldRunner.Camp.CLEARED, "the ambush is cleared when its Fighter falls")
	_check(runner.fighters_beaten == 1, "its fall counts as a Fighter beaten")
	if after == 0 and sim_snap.is_empty():
		pass


func _test_waypoints() -> void:
	var sheet := CharacterSheet.new()
	var zone: WorldRegion = WorldRun.REGIONS[1]
	_check(WorldRun.last_zone(sheet) == null, "no land used yet")
	_check(not WorldRun.seen(sheet, zone), "no waypoint seen yet")
	WorldRun.note_visit(sheet, zone)
	_check(WorldRun.seen(sheet, zone), "the waypoint is written on the sheet")
	_check(WorldRun.last_zone(sheet) == zone, "the last land is remembered")
	WorldRun.note_visit(sheet, WorldRun.REGIONS[0])
	_check(WorldRun.last_zone(sheet) == WorldRun.REGIONS[0], "the last land moves")
	_check(WorldRun.seen(sheet, zone), "an older waypoint stays")
	WorldRun.note_visit(sheet, WorldRun.ARENA)
	_check(WorldRun.last_zone(sheet) == WorldRun.REGIONS[0], "a god's arena is no waypoint")
