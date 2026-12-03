extends SceneTree
## Headless tests for the Open World's boss flames (docs: specs/open-world-branches.md, open question 2): locked before the
## boss falls, both ways after, the party within 600 px carried, refused with the yard awake, the same twice, and the
## input bit that carries it Online. Run with:
##   godot --headless --path . --script res://tests/test_world_flames.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	for zone in WorldRun.REGIONS:
		_test_flames_placed(zone)
	var zone: WorldRegion = WorldRun.REGIONS[0]
	_test_locked(zone)
	_test_both_ways(zone)
	_test_party(zone)
	_test_awake_yard(zone)
	_test_same_twice(zone)
	_test_input_bit()
	if _failures.is_empty():
		print("test_world_flames: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _make(zone: WorldRegion, players := 1, seed_value := 3) -> Array:
	var map := WorldGenerator.generate(zone, seed_value, players, zone.levels.x)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var slots: Array[int] = []
	for i in players:
		var player: FighterStats = BASE.duplicate()
		player.refill_on_ko = false
		slots.append(sim.add_fighter(player, map.spawn + Vector2i(40 * i, 0), 2))
	var runner := WorldRunner.new(map, sim, slots, zone.levels.x)
	return [map, sim, runner, slots]


func _put(sim: CombatSim, slot: int, at: Vector2i) -> void:
	sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


func _at(sim: CombatSim, slot: int) -> Vector2i:
	return sim.fighters[slot].pos / CombatSim.UNITS_PER_PX


func _test_flames_placed(zone: WorldRegion) -> void:
	var map := WorldGenerator.generate(zone, 5, 1, zone.levels.x)
	_check(map.flames.size() == zone.boss_camps.size(), "%s: one flame per boss" % zone.id)
	for b in map.flames.size():
		var camp: Dictionary = map.camps[WorldRunner.new(map, CombatSim.new(CONFIG, 1), [] as Array[int]).boss_camp(b)]
		_check(Vector2(map.flames[b] - camp.center).length() <= camp.radius, "%s: flame %d stands in its boss's yard" % [zone.id, b])
		_check(map.is_open(map.flames[b]), "%s: flame %d is on open ground" % [zone.id, b])


func _test_locked(zone: WorldRegion) -> void:
	var w := _make(zone)
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var p: int = w[3][0]
	_put(sim, p, map.flames[0])
	_check(not runner.ride_flame(p), "a flame is locked before its boss falls")
	_put(sim, p, map.braziers[0])
	_check(not runner.ride_flame(p), "a cold brazier does not carry")
	_check(_at(sim, p) == map.braziers[0], "the player stays put")


func _win(runner: WorldRunner, b: int) -> void:
	var id: StringName = runner.map.region.boss_camps[b]
	runner.beaten.append(id)
	var k := runner.boss_camp(b)
	runner.camps[k].state = WorldRunner.Camp.CLEARED


func _test_both_ways(zone: WorldRegion) -> void:
	var w := _make(zone)
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var p: int = w[3][0]
	_win(runner, 1)
	_put(sim, p, map.flames[1])
	_check(runner.ride_flame(p), "the beaten boss's flame carries")
	_check(_at(sim, p).distance_to(Vector2(map.braziers[1])) < 300.0, "to that boss's brazier at the hub")
	_check(runner.events.back().type == "flame_ride", "the ride is an event")
	_check(not runner.ride_flame(w[3][0]) or _at(sim, p).distance_to(Vector2(map.flames[1])) < 300.0, "a second press carries back")
	# From the lit brazier back to the flame.
	_put(sim, p, map.braziers[1])
	_check(runner.ride_flame(p), "a lit brazier carries back")
	_check(_at(sim, p).distance_to(Vector2(map.flames[1])) < 300.0, "to its boss's flame")
	# Another boss's brazier is cold and carries nowhere.
	_put(sim, p, map.braziers[2])
	_check(not runner.ride_flame(p), "a brazier of a boss still standing is cold")


func _test_party(zone: WorldRegion) -> void:
	var w := _make(zone, 3)
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var slots: Array = w[3]
	_win(runner, 0)
	_put(sim, slots[0], map.flames[0])
	_put(sim, slots[1], map.flames[0] + Vector2i(500, 0))
	_put(sim, slots[2], map.flames[0] + Vector2i(900, 0))
	_check(runner.ride_flame(slots[0]), "the party rides")
	_check(_at(sim, slots[0]).distance_to(Vector2(map.braziers[0])) < 300.0, "the rider is carried")
	_check(_at(sim, slots[1]).distance_to(Vector2(map.braziers[0])) < 300.0, "a player within 600 px is carried")
	_check(_at(sim, slots[2]) == map.flames[0] + Vector2i(900, 0), "a player beyond 600 px stays")
	# A fallen player is not carried.
	_put(sim, slots[1], map.flames[0])
	_put(sim, slots[0], map.flames[0])
	sim.fighters[slots[1]].status = FighterState.Status.KO
	runner.ride_flame(slots[0])
	_check(_at(sim, slots[1]) == map.flames[0], "a fallen player is not carried")


func _test_awake_yard(zone: WorldRegion) -> void:
	var w := _make(zone)
	var map: WorldMap = w[0]
	var sim: CombatSim = w[1]
	var runner: WorldRunner = w[2]
	var p: int = w[3][0]
	var k := runner.boss_camp(0)
	runner.beaten.append(zone.boss_camps[0])
	runner._spawn_camp(k)
	for s in runner.camps[k].slots:
		sim.fighters[s].dormant = false
	_put(sim, p, map.flames[0])
	_check(not runner.ride_flame(p), "refused while a monster of the yard is awake")
	_check(_at(sim, p) == map.flames[0], "and nobody moves")
	for s in runner.camps[k].slots:
		sim.fighters[s].health_milli = 0
		sim.fighters[s].status = FighterState.Status.KO
	_check(runner.ride_flame(p), "allowed once the yard is quiet")


func _test_same_twice(zone: WorldRegion) -> void:
	var out := []
	for run in 2:
		var w := _make(zone, 2, 9)
		var map: WorldMap = w[0]
		var sim: CombatSim = w[1]
		var runner: WorldRunner = w[2]
		_win(runner, 3)
		_put(sim, w[3][0], map.flames[3])
		_put(sim, w[3][1], map.flames[3] + Vector2i(200, 100))
		runner.ride_flame(w[3][0])
		runner.step()
		sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
		out.append([_at(sim, w[3][0]), _at(sim, w[3][1]), runner.checksum()])
	_check(out[0] == out[1], "a ride is the same twice")


func _test_input_bit() -> void:
	var input := SimInput.new()
	input.flame = true
	var packed := NetInput.pack(input)
	_check(NetInput.unpack(packed).flame, "the flame bit travels")
	_check(not NetInput.unpack(NetInput.pack(SimInput.new())).flame, "no bit, no flame")
	input.restock = true
	input.special_3 = true
	var both := NetInput.unpack(NetInput.pack(input))
	_check(both.flame and both.restock and both.special_3, "it does not disturb the other bits")
