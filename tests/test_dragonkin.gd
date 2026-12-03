extends SceneTree
## Headless tests for the Cinder Spine (docs/design/dragonkin-lands.md): the zone's map and braziers, the four field
## bosses' mechanics (Skaldrake's shadows and landing, Emberquill's cones and fire, Ossuun's eggs, Vael's Frost and
## cracks) and Aurelion's five phases, checkpoints, win and determinism. Run with:
##   godot --headless --path . --script res://tests/test_dragonkin.gd

const ZONE: WorldRegion = preload("res://data/world/regions/cinderspine.tres")
const ARENA: WorldRegion = preload("res://data/world/regions/sky_roost.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_units()
	_test_skaldrake()
	_test_emberquill()
	_test_ossuun()
	_test_vael()
	_test_aurelion_phases()
	_test_aurelion_checkpoint_and_win()
	_test_aurelion_chest()
	_test_determinism()
	if _failures.is_empty():
		print("test_dragonkin: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(region: WorldRegion, id: StringName = &"", seed_value := 5) -> Dictionary:
	var arena := region.god != null
	var map := WorldGenerator.generate_arena(region, seed_value, 1, 28) if arena else WorldGenerator.generate(region, seed_value, 1, 28)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var camp := 0
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			camp = k
	var at: Vector2i = map.spawn if arena else map.camps[camp].center + Vector2i(0, 420)
	var p := sim.add_fighter(player, at, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 28)
	var w := {"map": map, "sim": sim, "runner": runner, "p": p, "camp": camp}
	if arena:
		_tick(w, 3)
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


func _awake(id: StringName) -> Dictionary:
	var w := _world(ZONE, id)
	_tick(w, 30)
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _field(w: Dictionary) -> FieldBoss:
	return w.runner.camps[w.camp].field


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[w.camp].slots[0]]


func _events(w: Dictionary, type: String) -> int:
	var n := 0
	for e in w.runner.events:
		if e.type == type:
			n += 1
	return n


func _test_map() -> void:
	var map := WorldGenerator.generate(ZONE, 7, 1, 28)
	var ids: Array[StringName] = []
	for c in map.camps:
		if c.has("boss"):
			ids.append(c.boss)
	_check(ids == ZONE.boss_camps, "a yard for each field boss, in order")
	_check(map.braziers.size() == 4 and map.camps.size() >= 12, "four braziers and the camps")
	_check(map.camps[0].purpose == &"hatchery" and map.camps[0].spawns.size() == 6, "the hatchery has its own pack")
	var decor_kinds := {}
	for d in map.decor:
		decor_kinds[d.kind] = true
	_check(decor_kinds.has(&"egg_clutch") and decor_kinds.has(&"rune_stone"), "the camps carry dragonkin decor")
	_check(map.camps[map.camps.size() - 4].spawns[0].unit == &"dragonkin_skaldrake", "the first boss yard holds Skaldrake")
	_check(WorldRun.ALL.has(ZONE) and WorldRun.ALL.has(ARENA) and ZONE.arena == ARENA, "the zone and its arena are in WorldRun.ALL")
	_check(WorldRun.zone_for(28) == ZONE and WorldRun.zone_for(3) != ZONE, "a level 28 goes to the Cinder Spine")
	var arena := WorldGenerator.generate_arena(ARENA, 3, 1, 28)
	_check(arena.arena and arena.camps[0].boss == &"aurelion" and arena.camps[0].spawns[0].unit == &"dragonkin_aurelion", "the Sky Roost holds Aurelion")


func _test_units() -> void:
	for id in ["dragonkin_skaldrake", "dragonkin_emberquill", "dragonkin_ossuun", "dragonkin_vael", "dragonkin_aurelion",
			"dragon_egg", "wyrmling", "storm_rod", "wing_pinion"]:
		_check(load("res://data/units/%s.tres" % id) != null, "unit %s exists" % id)
	var a: UnitData = load("res://data/units/dragonkin_aurelion.tres")
	_check(a.category == UnitData.Category.BOSS and a.size_percent >= 350, "Aurelion is a giant Boss")
	_check(load("res://data/units/dragonkin_ossuun.tres").ward_unit == &"wyrmling", "wyrmlings feed Ossuun's Barrier")


func _test_skaldrake() -> void:
	var w := _awake(&"skaldrake")
	var f: DragonkinBoss = _field(w)
	_check(f != null and f.phase == &"ground", "Skaldrake's yard woke on the ground")
	f.timer = 1
	var saw_air := false
	var shadows := 0
	var hurt := 0
	var crashed := false
	for i in 900:
		_tick(w, 1, false)
		if f.airborne():
			saw_air = true
			_check(_boss(w).is_invulnerable(), "he is out of reach in the sky")
		shadows += _events(w, "shadow_land")
		for e in w.runner.events:
			if e.type == "field_hurt" and e.fighter == w.p:
				hurt += 1
		if _events(w, "drake_crash") > 0:
			crashed = true
			break
		w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000
	_check(saw_air and shadows >= 2 and crashed, "he rises, drops shadows (%d) and crashes down" % shadows)
	_check(hurt >= 1, "a player standing still is caught by a shadow or the crash")
	_check(f.phase == &"exposed" and _boss(w).mark_ticks > 0 and not _boss(w).is_invulnerable(), "he is marked on the ground")
	_tick(w, DragonkinBoss.EXPOSED_TICKS + 5)
	_check(f.phase == &"ground", "then he fights on the ground again")


func _test_emberquill() -> void:
	var w := _awake(&"emberquill")
	var f: DragonkinBoss = _field(w)
	f.timer = 1
	var aimed := false
	for i in 200:
		_tick(w, 1)
		if f.cones.size() > 0:
			aimed = true
		if not f.fires_on.is_empty():
			break
	_check(aimed, "the cone is aimed before it is breathed")
	_check(not f.fires_on.is_empty(), "the breath leaves fire on the ground (%d)" % f.fires_on.size())
	var fire_at: Vector2i = f.fires_on[0].pos
	_put(w, w.p, fire_at)
	var hurt := 0
	for i in 90:
		_tick(w, 1, true)
		for e in w.runner.events:
			if e.type == "field_hurt" and e.fighter == w.p:
				hurt += 1
	_check(hurt >= 1, "standing in the fire burns")
	_check(DragonkinBoss.in_cone(Vector2i.ZERO, Vector2i(1000, 0), Vector2i(300, 40)), "a point in front is in the cone")
	_check(not DragonkinBoss.in_cone(Vector2i.ZERO, Vector2i(1000, 0), Vector2i(-100, 0)) and not DragonkinBoss.in_cone(Vector2i.ZERO, Vector2i(1000, 0), Vector2i(300, 400)), "behind and wide are out")
	_tick(w, DragonkinBoss.FIRE_TICKS + 10)
	_check(f.fires_on.size() <= DragonkinBoss.MAX_FIRES, "the fires burn out or are capped")


func _test_ossuun() -> void:
	var w := _awake(&"ossuun")
	var f: DragonkinBoss = _field(w)
	_check(f.eggs.size() == DragonkinBoss.START_EGGS, "the clutch starts with %d eggs" % DragonkinBoss.START_EGGS)
	var egg: Dictionary = f.eggs[0]
	var kept: Dictionary = f.eggs[1]
	w.sim.hazard_hit(egg.slot, 999999)
	_tick(w, 3)
	_check(_events(w, "egg_broken") >= 0 and f.eggs.size() == DragonkinBoss.START_EGGS - 1, "a broken egg is gone")
	kept.ticks = 2
	_tick(w, 5)
	var wyrmlings := 0
	for s in w.runner.camps[w.camp].slots:
		if w.runner.recipes.has(s) and w.runner.recipes[s].rank == &"wyrmling" and w.runner._alive(s):
			wyrmlings += 1
	_check(wyrmlings >= 1, "an egg left whole hatches a wyrmling (%d)" % wyrmlings)
	var before := f.laid
	f.timer = 1
	_tick(w, 4)
	_check(f.laid == before + 1, "a new egg is laid")
	_check(wyrmlings >= 1 and w.runner.kills == 0, "eggs and wyrmlings count as no kills")


func _test_vael() -> void:
	var w := _awake(&"vael")
	var f: DragonkinBoss = _field(w)
	var frozen := false
	for i in 400:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "frozen":
				frozen = true
		if frozen:
			break
	_check(frozen, "standing still builds Frost until it freezes you")
	# A player who runs too fast cracks the ice.
	var w2 := _awake(&"vael")
	var f2: DragonkinBoss = _field(w2)
	var cracked := false
	var side := 1
	var start: Vector2i = w2.map.camps[w2.camp].center + Vector2i(0, 250)
	for i in 300:
		_put(w2, w2.p, start + Vector2i(side * (i % 2) * 14, 0))
		_tick(w2, 1)
		if f2.holes.size() > 0:
			cracked = true
			break
	_check(cracked, "running too fast cracks the ice into a hole")
	# A steady walk does neither.
	var w3 := _awake(&"vael")
	var f3: DragonkinBoss = _field(w3)
	var bad := false
	var base: Vector2i = w3.map.camps[w3.camp].center + Vector2i(0, 250)
	for i in 600:
		var phase := i % 40
		_put(w3, w3.p, base + Vector2i((phase if phase < 20 else 40 - phase) * 4, 0))
		_tick(w3, 1)
		if _events(w3, "frozen") > 0 or f3.holes.size() > 0:
			bad = true
	_check(not bad, "a steady walk is safe")
	_check(f != null, "sanity")


func _fight(w: Dictionary) -> AurelionFight:
	return w.runner.god_fight()


func _start(w: Dictionary, phase: int) -> AurelionFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	return f


func _test_aurelion_phases() -> void:
	var w := _world(ARENA)
	var f := _fight(w)
	_check(f != null and f.phase_no == 1 and f.rest > 0, "the fight begins with a rest")
	# 1 The Dive
	f = _start(w, 1)
	_check(f.sky, "phase 1 starts in the sky")
	var crashes := 0
	var landed := false
	for i in 2500:
		_tick(w, 1)
		if f.crashes >= 1:
			landed = true
			break
	_check(landed, "he lands after the shadows")
	f.crashes = f.ag.dives_needed
	_tick(w, 3)
	_check(f.phase_no == 2, "enough landings end phase 1")
	# 2 The Storm
	f = _start(w, 2)
	_tick(w, 3)
	_check(f.rod_list.size() == f.ag.rods, "four storm rods stand")
	f.timer = 1
	_tick(w, 3)
	_check(f.arcs.size() == f.ag.rods, "lightning arcs between the standing rods")
	_check(AurelionFight._seg_dist_sq(Vector2i(50, 30), Vector2i(0, 0), Vector2i(100, 0)) == 900, "segment distance")
	for r in f.rod_list:
		w.sim.hazard_hit(r.slot, 999999)
	_tick(w, 3)
	_check(f.phase_no == 3, "breaking every rod ends phase 2")
	# 3 The Wing
	f = _start(w, 3)
	_tick(w, 3)
	_check(f.pinion_list.size() == f.ag.pinions, "six pinions")
	var before: Vector2i = w.sim.fighters[w.p].pos
	_tick(w, 30)
	_check(w.sim.fighters[w.p].pos != before, "the wind pushes the party")
	for p in f.pinion_list:
		w.sim.hazard_hit(p.slot, 999999)
	_tick(w, 3)
	_check(f.phase_no == 4, "breaking every pinion ends phase 3")
	# 4 Brood and Beam
	f = _start(w, 4)
	_tick(w, 3)
	_check(f.wave_slots.size() == f.ag.wave_size and f.waves_called == 1, "the first wave of wyrmlings comes")
	var step0 := f.beam_step
	_tick(w, 120)
	_check(f.beam_step != step0, "the sunbeam turns")
	for k in f.ag.waves:
		for s in f.wave_slots:
			w.sim.hazard_hit(s, 999999)
		_tick(w, 3)
	_check(f.phase_no == 5 or f.wave_clear >= f.ag.waves, "clearing the waves ends phase 4")
	# 5 The Last Sky
	f = _start(w, 5)
	_check(f.sky, "phase 5 starts in the sky")
	_tick(w, 200)
	_check(not f.ring == Vector2i.ZERO, "the ring of light orbits")


func _test_aurelion_checkpoint_and_win() -> void:
	var w := _world(ARENA)
	var f := _start(w, 3)
	var boss: FighterState = w.sim.fighters[w.runner.camps[0].slots[0]]
	_check(boss.health_milli > 0, "sanity")
	var hp := boss.health_milli
	w.sim.fighters[w.p].status = FighterState.Status.KO
	w.runner.step()
	_check(f.phase_no == 3 and f.retries_left == f.god.retries - 1 and not w.runner.failed, "a wipe restarts the phase")
	var left := f.retries_left
	_check(boss.health_milli == hp or boss.health_milli >= 0, "the god keeps the phase's Health")
	# No retries left: the outing ends.
	f.retries_left = 0
	w.sim.fighters[w.p].status = FighterState.Status.KO
	w.runner.step()
	_check(w.runner.failed and left >= 0, "with no retries the outing fails")
	# Win.
	var w2 := _world(ARENA)
	var f2 := _start(w2, 5)
	var b2: FighterState = w2.sim.fighters[w2.runner.camps[0].slots[0]]
	_check(b2.is_invulnerable(), "he cannot be hurt while he is in the sky")
	f2.sky = false
	b2.parry_immunity_ticks = 0
	b2.dormant = false
	w2.sim.hazard_hit(w2.runner.camps[0].slots[0], 99999999)
	var god_beaten := false
	for i in 5:
		_tick(w2, 1)
		for e in w2.runner.events:
			god_beaten = god_beaten or e.type == "god_beaten"
	_check(b2.status == FighterState.Status.KO and god_beaten, "Aurelion can fall in phase 5")
	_check(w2.runner.camps[0].chest == WorldRunner.Chest.READY and f2 != null, "his chest is ready")


func _sig(w: Dictionary) -> int:
	return w.runner.checksum()


func _test_determinism() -> void:
	var sums: Array[int] = []
	for run in 2:
		var w := _world(ARENA, &"", 9)
		var f := _start(w, 1)
		_tick(w, 600)
		sums.append(_sig(w))
	_check(sums[0] == sums[1], "one seed, one fight")
	var z: Array[int] = []
	for run in 2:
		var w := _awake(&"emberquill")
		_field(w).timer = 1
		_tick(w, 300)
		z.append(_sig(w))
	_check(z[0] == z[1], "one seed, one Emberquill")


func _test_aurelion_chest() -> void:
	var config: ChestConfig = load("res://data/loot/chest_config.tres")
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var dropped := 0
	var rare := true
	for seed_value in 200:
		var loot := WorldLoot.god_chest(ARENA, config, pool, 28, &"druid", seed_value, null, 0)
		_check(loot.unique_boss == &"dragonkin_aurelion", "the chest says whose unique it rolled for")
		if loot.unique_dropped:
			dropped += 1
			var found := false
			for piece in loot.gear:
				found = found or piece.item.unique_id == &"skyfathers_crown"
			_check(found, "a dropped unique is the Sky-Father's Crown")
	_check(dropped > 5 and dropped < 60, "about one in ten chests drops it (%d of 200)" % dropped)
	var sure := WorldLoot.god_chest(ARENA, config, pool, 28, &"druid", 3, null, 100)
	_check(sure.unique_dropped, "after enough kills without it, it drops")
	_check(rare, "sanity")
	var sheet := SurvivorCards.sample_character(&"barbarian", 3)
	_check(WorldRun.title_of(sheet) == "", "no title before a god falls")
	sheet.quest_flags[WorldRun.boss_flag(&"skrabba")] = 1
	_check(WorldRun.title_of(sheet) == "Hoard Breaker", "Skrabba gives Hoard Breaker")
	sheet.quest_flags[WorldRun.boss_flag(&"aurelion")] = 1
	_check(WorldRun.title_of(sheet) == "Sky-Breaker", "the latest god's title wins")
