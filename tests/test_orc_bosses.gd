extends SceneTree
## Headless tests for the Bloodfields' four field bosses (OrcBoss, docs/design/orc-lands.md): the map holds a yard
## for each; Brakka's banner rallies his side and falls when a player holds its post; Urzha's chant stacks, slams and
## spares whoever stands at a drum, and drums break in three hits; Gorrek's brothers must fall within five seconds of
## each other or the first rises; Hakka's rage follows his escorts' lost Health; the yard is won only when it should
## be; determinism. Run with:
##   godot --headless --path . --script res://tests/test_orc_bosses.gd

const REGION: WorldRegion = preload("res://data/world/regions/warcamp.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_brakka()
	_test_urzha()
	_test_gorrek()
	_test_hakka()
	_test_victory()
	_test_determinism()
	_test_civilians()
	if _failures.is_empty():
		print("test_orc_bosses: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(id: StringName, seed_value := 5) -> Dictionary:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 13)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var camp := _camp(map, id)
	var p := sim.add_fighter(player, map.camps[camp].center + Vector2i(0, 420), 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 13)
	return {"map": map, "sim": sim, "runner": runner, "p": p, "camp": camp}


func _camp(map: WorldMap, id: StringName) -> int:
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			return k
	return -1


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var sim: CombatSim = w.sim
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		sim.step(idle)
		if heal:
			sim.fighters[w.p].health_milli = sim.fighters[w.p].max_health() * 1000


func _put(w: Dictionary, slot: int, at: Vector2i) -> void:
	w.sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


func _awake(id: StringName, seed_value := 5) -> Dictionary:
	var w := _world(id, seed_value)
	_tick(w, 30)
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _field(w: Dictionary) -> OrcBoss:
	return w.runner.camps[w.camp].field


func _kill(w: Dictionary, slot: int) -> void:
	w.sim.hazard_hit(slot, 9999999)


func _px(w: Dictionary, slot: int) -> Vector2i:
	return w.sim.fighters[slot].pos / CombatSim.UNITS_PER_PX


func _events(w: Dictionary, type: String) -> int:
	var n := 0
	for e in w.runner.events:
		if e.type == type:
			n += 1
	return n


func _test_map() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 13)
	_check(map.braziers.size() == 4 and REGION.boss_camps.size() == 4, "four braziers, four orc bosses")
	for id in REGION.boss_camps:
		var k := _camp(map, id)
		_check(k >= 0, "a yard for %s" % id)
		_check(k >= 0 and map.camps[k].spawns[0].unit == StringName("orc_%s" % id), "%s's unit is orc_%s" % [id, id])
		_check(ResourceLoader.exists("res://data/units/orc_%s.tres" % id), "the unit of %s exists" % id)
	_check(WorldRun.ALL.has(REGION) and REGION.arena == WorldRun.ALL[WorldRun.index_of(REGION) + 1], "the zone's arena follows it in ALL")
	_check(WorldRun.zone_for(12) == REGION and WorldRun.zone_for(3) == WorldRun.REGIONS[0], "Go picks the zone by level")
	_check(REGION.boss_script == OrcBoss, "the zone names its boss script")
	var texts := ""
	for b in WorldBounties.roll(map):
		texts += b.text + "|"
	_check(not texts.contains("cook") and not texts.contains("pig pen") and not texts.contains("a field boss"), "the board speaks of orcs: " + texts)
	_check(WorldBounties.text(map, {"kind": &"field_boss", "boss": &"urzha"}).contains("Urzha"), "a bounty names the orc boss")


func _test_brakka() -> void:
	var w := _awake(&"brakka")
	var f := _field(w)
	_check(f is OrcBoss and f.banner == &"up", "Brakka's banner stands")
	var at := f.banner_at()
	# A guard near the banner is rallied; one far away is not.
	var guard: int = w.runner.add_minion(w.camp, &"orc_guard", at + Vector2i(40, 0))
	var far: int = w.runner.add_minion(w.camp, &"orc_guard", w.map.camps[w.camp].center + Vector2i(-480, 480))
	w.sim.fighters[guard].dormant = false
	w.sim.fighters[far].dormant = false
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 500))
	_tick(w, 40)
	_check(w.sim.fighters[guard].buff != null, "a guard at the banner is Rallied")
	_check(w.sim.fighters[far].buff == null, "a guard away from it is not")
	# Holding the post cuts the banner.
	_put(w, w.p, at)
	_tick(w, OrcBoss.CUT_TICKS + 5)
	_check(f.banner == &"down", "holding the post for three seconds fells the banner")
	_check(w.sim.fighters[w.runner.camps[w.camp].slots[0]].mark_percent >= OrcBoss.FELLED_MARK_PERCENT,
		"Brakka is marked while it lies")
	_tick(w, OrcBoss.DOWN_TICKS + 5)
	_check(f.banner == &"up" and f.banner_post == 2, "the banner rises at the far post")


func _test_urzha() -> void:
	var w := _awake(&"urzha")
	var f := _field(w)
	_check(f.drums.size() == OrcBoss.DRUMS and f.living_drums() == 4, "four drums stand")
	var d: Dictionary = f.drums[0]
	# Three hits break a drum.
	for i in OrcBoss.DRUM_HITS:
		w.sim.events.append({"type": "hit", "target": d.slot, "attacker": w.p})
		_tick(w, 1)
		w.sim.events.clear()
	_check(not d.up and f.living_drums() == 3, "three hits break a drum")
	# Raise it again after a while.
	_tick(w, OrcBoss.DRUM_RAISE + 5)
	_check(d.up, "a broken drum is raised again")
	# The chant stacks, and the slam spares whoever stands at a drum.
	f.stacks = OrcBoss.CHANT_MAX
	var hurt_far := _slam(w, f, w.map.camps[w.camp].center + Vector2i(0, -480))
	var w2 := _awake(&"urzha")
	var f2 := _field(w2)
	f2.stacks = OrcBoss.CHANT_MAX
	var hurt_near := _slam(w2, f2, f2.drums[0].pos)
	_check(hurt_far, "a player away from the drums is hurt by the slam")
	_check(not hurt_near, "a player at a drum is spared")
	_check(f.stacks == 0 and f.slams_done == 1, "the slam resets the chant")


## Runs the slam with the player standing at `at`: whether the player lost Health.
func _slam(w: Dictionary, f: OrcBoss, at: Vector2i) -> bool:
	_put(w, w.p, at)
	var lost := false
	for i in OrcBoss.SLAM_TELEGRAPH + 40:
		_tick(w, 1, false)
		_put(w, w.p, at)
		if w.sim.fighters[w.p].health_milli < w.sim.fighters[w.p].max_health() * 1000:
			lost = true
	return lost


func _test_gorrek() -> void:
	var w := _awake(&"gorrek")
	var f := _field(w)
	var a: int = w.runner.camps[w.camp].slots[0]
	var b: int = f.twin
	_check(b > 0 and w.sim.fighters[b].stats.unit.id == &"orc_twin", "Gorrek has a twin")
	_kill(w, a)
	_tick(w, 5)
	_check(f.bond == &"bonded", "one brother's fall starts the bond")
	_check(w.runner.camps[w.camp].state == WorldRunner.Camp.SPAWNED, "the yard is not won yet")
	_check(w.runner.kills == 0, "the first fall is not counted yet")
	_tick(w, OrcBoss.BOND_TICKS + 5)
	_check(w.sim.fighters[a].status != FighterState.Status.KO, "the fallen brother gets up")
	_check(f.revivals == 1 and f.bond == &"idle", "once, and the bond is open again")
	# Now both within the window.
	_kill(w, b)
	_tick(w, 5)
	_check(f.bond == &"bonded", "the other fall starts it again")
	_kill(w, a)
	_tick(w, 15)
	_check(f.bond == &"done" and w.runner.camps[w.camp].state == WorldRunner.Camp.CLEARED, "both down in time: the yard is won")
	_check(w.runner.kills == 1, "and counts as one kill")


func _test_hakka() -> void:
	var w := _awake(&"hakka")
	var f := _field(w)
	_check(f.escorts.size() == OrcBoss.ESCORTS, "Hakka keeps five escorts")
	_tick(w, 30)
	_check(f.rage == 0, "no rage while the escorts are whole")
	for s in f.escorts:
		_kill(w, s)
	_tick(w, 40)
	_check(f.rage == OrcBoss.RAGE_MAX, "every escort lost: full rage")
	var boss_f: FighterState = w.sim.fighters[w.runner.camps[w.camp].slots[0]]
	_check(boss_f.buff != null, "his rage is a buff on him")


func _test_victory() -> void:
	var w := _awake(&"brakka")
	_kill(w, w.runner.camps[w.camp].slots[0])
	_tick(w, 20)
	_check(w.runner.beaten.has(&"brakka") and w.runner.braziers_lit() == 1, "Brakka's fall lights a brazier")
	_check(w.runner.camps[w.camp].state == WorldRunner.Camp.CLEARED, "his yard is cleared")


func _test_determinism() -> void:
	var a := _awake(&"urzha", 9)
	var b := _awake(&"urzha", 9)
	_tick(a, 700)
	_tick(b, 700)
	_check(a.runner.checksum() == b.runner.checksum(), "the same seed plays the same")


func _test_civilians() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 13)
	var alive := WorldAlive.new(map)
	var folk := alive.things.filter(func(x): return x.kind == &"goblin")
	_check(REGION.civilians and REGION.civilian_figure == &"orc", "the Bloodfields have orc folk")
	_check(folk.size() >= map.camps.size(), "every camp has someone (%d)" % folk.size())
	_check(alive.things.filter(func(x): return x.kind in [&"frog", &"fly", &"rat", &"pig"]).is_empty(), "no Scrapmoor critters")
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kingdom/npc_cast.json"))
	_check(cast.has("orc") and cast.has("orc_kid"), "the figures are in the cast")
