extends SceneTree
## Headless tests for the orcs' god fight in the Red Maw (GorthakFight, docs/design/orc-lands.md): the arena map, the
## rest, the guard that holds until a formation breaks, the five formations (shield wall, pike square, siege line,
## wolf charge, red tide), the window, the checkpoints, the win and determinism. Run with:
##   godot --headless --path . --script res://tests/test_gorthak.gd

const ARENA: WorldRegion = preload("res://data/world/regions/warcamp_arena.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_guard_and_wall()
	_test_square()
	_test_battery()
	_test_charge()
	_test_tide()
	_test_checkpoints()
	_test_win()
	_test_determinism()
	_test_chest()
	if _failures.is_empty():
		print("test_gorthak: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(seed_value := 3) -> Dictionary:
	var map := WorldGenerator.generate_arena(ARENA, seed_value, 1, 13)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 13)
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


func _fight(w: Dictionary) -> GorthakFight:
	return w.runner.god_fight()


func _start(w: Dictionary, phase: int) -> GorthakFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	return f


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[0].slots[0]]


func _kill(w: Dictionary, slot: int) -> void:
	w.sim.hazard_hit(slot, 9999999)


func _test_map() -> void:
	var map := WorldGenerator.generate_arena(ARENA, 3, 1, 13)
	_check(map.arena and map.camps.size() == 1 and map.camps[0].has("god"), "the arena is one yard with a god")
	_check(map.camps[0].spawns[0].unit == &"orc_gorthak", "the god is Gor'Thak")
	var unit: UnitData = load("res://data/units/orc_gorthak.tres")
	_check(unit.category == UnitData.Category.BOSS and unit.size_percent >= 300, "he is a giant Boss")
	var w := _world()
	_check(_fight(w) is GorthakFight and _fight(w).phase_no == 1, "the fight begins at phase 1")
	_check(_fight(w).rest > 0 and _boss(w).is_invulnerable() and _boss(w).dormant, "he rests, untouchable, before phase 1")
	_check(ARENA.god.phase_lines.size() == 5 and ARENA.god.phase_music.size() == 5, "five phases have their line and track")


func _test_guard_and_wall() -> void:
	var w := _world()
	var f := _start(w, 1)
	_check(not _boss(w).dormant, "he wakes after the rest")
	_tick(w, 150)
	_check(_boss(w).is_invulnerable() and f.window == 0, "he cannot be hurt while a formation stands")
	_check(f.formations.size() == 1 and f.formations[0].kind == &"wall", "a shield wall marches")
	var fm: Dictionary = f.formations[0]
	var start: Vector2i = fm.pos
	_tick(w, 30)
	_check(fm.pos != start, "it advances")
	# Kill three shields: the wall breaks, the Maw opens, he can be hurt.
	for k in GorthakFight.WALL_BREAK:
		_kill(w, fm.members[k])
	_tick(w, 3)
	_check(f.window > 0 and f.formations.is_empty(), "three shields down: the Maw opens")
	_check(not _boss(w).is_invulnerable(), "he can be hurt now")
	_tick(w, GorthakFight.WINDOW_TICKS + 5)
	_check(f.window == 0 and _boss(w).is_invulnerable(), "and the window closes again")
	# A wall that arrives heals him.
	var f2 := _fight(_world())
	_check(f2 != null, "sanity")
	var w3 := _world()
	var g := _start(w3, 1)
	_tick(w3, 150)
	var wall: Dictionary = g.formations[0]
	wall.pos = g.center + Vector2i(0, GorthakFight.WALL_LOCK_PX - 10)
	var b := _boss(w3)
	b.health_milli = b.max_health() * 500
	_tick(w3, 3)
	_check(g.heals == 1 and b.health_milli > b.max_health() * 500, "a wall that locks its shields heals him")


func _test_square() -> void:
	var w := _world()
	var f := _start(w, 2)
	_tick(w, 150)
	_check(f.formations.size() == 1 and f.formations[0].kind == &"square", "a pike square comes")
	var fm: Dictionary = f.formations[0]
	_check(fm.members.size() == 1 + GorthakFight.PIKES, "a standard and four pikes")
	_tick(w, GorthakFight.PIKE_EVERY)
	_check(not f.strikes.is_empty(), "the pikes stab in telegraphed lines")
	_kill(w, fm.members[0])
	_tick(w, 3)
	_check(f.window > 0, "the standard falls: the Maw opens")


func _test_battery() -> void:
	var w := _world()
	var f := _start(w, 3)
	_tick(w, 250)
	_check(f.formations.size() == 1 and f.formations[0].kind == &"battery", "a siege line stands on the rim")
	var fm: Dictionary = f.formations[0]
	var thrown := false
	for i in GorthakFight.CATAPULT_EVERY + 20:
		_tick(w, 1)
		for s in f.strikes:
			thrown = thrown or s.kind == &"boulder"
	_check(thrown, "the catapults throw boulders")
	for s in fm.members:
		_kill(w, s)
	_tick(w, 3)
	_check(f.window > 0, "all three down: the Maw opens")


func _test_charge() -> void:
	var w := _world()
	var f := _start(w, 4)
	_tick(w, 250)
	_check(f.formations.size() == 1 and f.formations[0].kind == &"charge", "riders gather at the rim")
	var fm: Dictionary = f.formations[0]
	var aimed := false
	var moved := false
	var start: Vector2i = fm.pos
	for i in GorthakFight.LANE_REST + GorthakFight.LANE_AIM + 120:
		_tick(w, 1)
		aimed = aimed or fm.state == &"aim"
		moved = moved or fm.pos != start
	_check(aimed and moved, "the lane is shown first, then they charge")
	for k in GorthakFight.RIDER_BREAK:
		_kill(w, fm.members[k])
	_tick(w, 3)
	_check(f.window > 0, "three riders down: the Maw opens")


func _test_tide() -> void:
	var w := _world()
	var f := _start(w, 5)
	_tick(w, 150)
	_check(f.formations.size() == 4, "four walls close in")
	var fm: Dictionary = f.formations[0]
	for k in GorthakFight.TIDE_BREAK:
		_kill(w, fm.members[k])
	_tick(w, 3)
	_check(f.window > 0, "one wall broken: the Maw opens")
	# A tide that reaches him crushes.
	var w2 := _world()
	var g := _start(w2, 5)
	_tick(w2, 150)
	g.formations[0].pos = g.center + Vector2i(0, 100)
	w2.sim.fighters[w2.p].pos = g.center * CombatSim.UNITS_PER_PX + Vector2i(0, 300) * CombatSim.UNITS_PER_PX
	var crushed := false
	for i in 5:
		_tick(w2, 1, false)
		for e in w2.runner.events:
			crushed = crushed or e.type == "tide_crush"
	_check(crushed, "a tide that reaches him crushes whoever is near")


func _test_checkpoints() -> void:
	var w := _world()
	var f := _start(w, 2)
	var boss := _boss(w)
	f.start_health = boss.health_milli
	var me: FighterState = w.sim.fighters[w.p]
	me.health_milli = 0
	me.status = FighterState.Status.KO
	_tick(w, 3, false)
	_check(f.retries_left == f.god.retries - 1 and f.phase_no == 2 and f.rest > 0, "a wipe is a checkpoint")
	_check(f.formations.is_empty() and w.sim.fighters[w.p].status != FighterState.Status.KO, "the field is cleared and everyone stands")


func _test_win() -> void:
	var w := _world()
	var f := _start(w, 5)
	f.window = 200
	_tick(w, 1)
	_boss(w).health_milli = 1
	_kill(w, w.runner.camps[0].slots[0])
	var god_beaten := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			god_beaten = god_beaten or e.type == "god_beaten"
	_check(god_beaten and w.runner.camps[0].chest == WorldRunner.Chest.READY, "he falls: his chest is ready")


func _test_determinism() -> void:
	var a := _world(8)
	var b := _world(8)
	_start(a, 3)
	_start(b, 3)
	_tick(a, 600)
	_tick(b, 600)
	_check(a.runner.checksum() == b.runner.checksum(), "two runs agree")


## Gor'Thak's chest rolls his unique, the Red Maw Gauntlets, about one chest in ten, surely after enough misses.
func _test_chest() -> void:
	var config: ChestConfig = load("res://data/loot/chest_config.tres")
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var dropped := 0
	for seed_value in 200:
		var loot := WorldLoot.god_chest(ARENA, config, pool, 14, &"monk", seed_value, null, 0)
		_check(loot.unique_boss == &"orc_gorthak", "the chest says whose unique it rolled for")
		if loot.unique_dropped:
			dropped += 1
			var found := false
			for piece in loot.gear:
				found = found or piece.item.unique_id == &"red_maw_gauntlets"
			_check(found, "a dropped unique is the Red Maw Gauntlets")
	_check(dropped > 5 and dropped < 60, "about one in ten chests drops it (%d of 200)" % dropped)
	_check(WorldLoot.god_chest(ARENA, config, pool, 14, &"monk", 3, null, 100).unique_dropped, "after enough kills without it, it drops")
	# Each field boss of the Bloodfields has one too.
	var zone: WorldRegion = load("res://data/world/regions/warcamp.tres")
	for pair in [[&"orc_brakka", &"skullbanner_helm"], [&"orc_urzha", &"warchanters_greaves"], [&"orc_gorrek", &"cleaver_twins_gauntlets"], [&"orc_hakka", &"hakkas_feast_plate"]]:
		var sure := WorldLoot.camp_chest(zone, config, pool, 14, &"barbarian", 5, 1, false, null, true, pair[0], 100)
		var found := false
		for piece in sure.gear:
			found = found or piece.item.unique_id == pair[1]
		_check(sure.unique_dropped and found, "%s's camp chest drops %s after many misses" % [pair[0], pair[1]])
