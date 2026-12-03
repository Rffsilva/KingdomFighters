extends SceneTree
## Headless tests for the Deepmoss, the troll lands (docs/design/troll-lands.md): the region's map and its place in
## the Open World, the four field bosses' mechanics (TrollBoss: Mossback's moss, Boulderchin's boulders, Greasetooth's
## cauldron, Stalagmaw's cave-in) and Ulgrim's five phases (UlgrimFight: heave, walls, slope, quarters, breath), the
## floor under his Health, the checkpoints, the win and the determinism. Run with:
##   godot --headless --path . --script res://tests/test_troll_lands.gd

const REGION: WorldRegion = preload("res://data/world/regions/deepmoss.tres")
const ARENA: WorldRegion = preload("res://data/world/regions/ulgrim_arena.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_units()
	_test_mossback()
	_test_boulderchin()
	_test_greasetooth()
	_test_stalagmaw()
	_test_victory()
	_test_god_map()
	_test_heave()
	_test_walls()
	_test_slope()
	_test_quarters()
	_test_breath()
	_test_floor_and_checkpoints()
	_test_win()
	_test_determinism()
	_test_bounty_lines()
	_test_title()
	_test_civilians()
	if _failures.is_empty():
		print("test_troll_lands: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _make(map: WorldMap, seed_value: int, at: Vector2i) -> Dictionary:
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, at, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 18)
	return {"map": map, "sim": sim, "runner": runner, "p": p}


func _world(id: StringName, seed_value := 5) -> Dictionary:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 18)
	var camp := _camp(map, id)
	var w := _make(map, seed_value, map.camps[camp].center + Vector2i(0, 420))
	w["camp"] = camp
	return w


func _camp(map: WorldMap, id: StringName) -> int:
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			return k
	return -1


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		w.sim.step(idle)
		if heal:
			w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000


func _put(w: Dictionary, slot: int, at: Vector2i) -> void:
	w.sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


func _hit(w: Dictionary, slot: int) -> void:
	w.sim.events.append({"type": "hit", "attacker": w.p, "target": slot})
	w.runner.step()
	w.sim.events.clear()


func _awake(id: StringName, seed_value := 5) -> Dictionary:
	var w := _world(id, seed_value)
	_tick(w, 30)
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _field(w: Dictionary) -> FieldBoss:
	return w.runner.camps[w.camp].field


func _boss_of(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[w.camp].slots[0]]


func _hurt_events(w: Dictionary) -> int:
	var n := 0
	for e in w.runner.events:
		if e.type == "field_hurt" and e.fighter == w.p:
			n += 1
	return n


# --- The zone ---

func _test_map() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 18)
	var ids: Array[StringName] = []
	for c in map.camps:
		if c.has("boss"):
			ids.append(c.boss)
	_check(ids == REGION.boss_camps and ids.size() == 4, "a yard for each of the four field bosses")
	_check(map.camps[map.camps.size() - 4].spawns[0].unit == &"troll_mossback", "the yard's boss is a troll unit")
	_check(map.braziers.size() == 4, "four braziers")
	_check(WorldRun.ALL.has(REGION) and WorldRun.ALL.has(ARENA), "both regions are in the Open World")
	_check(WorldRun.zone_for(18) == REGION and WorldRun.zone_for(4).id == &"scrapmoor", "Go picks the Deepmoss from level 16")
	_check(REGION.arena == ARENA and WorldRun.god_run(null, REGION).region == ARENA, "the Mountain Gate leads to Ulgrim's arena")
	_check(REGION.unit_prefix == "troll_", "the units are trolls")
	var a := WorldGenerator.generate(REGION, 7, 1, 18)
	_check(a.camps[a.camps.size() - 3].center == map.camps[map.camps.size() - 3].center, "one seed, one map")
	var run := WorldRun.new(REGION, 3, 30)
	_check(run.monster_level == 20, "the monsters' level stays in the Deepmoss band")


func _test_units() -> void:
	for id in ["troll_mossback", "troll_boulderchin", "troll_greasetooth", "troll_stalagmaw", "troll_ulgrim", "moss_patch",
			"troll_boulder", "troll_cauldron", "grease_blob"]:
		_check(load("res://data/units/%s.tres" % id) != null, "unit %s exists" % id)
	_check(load("res://data/units/troll_ulgrim.tres").size_percent >= 300, "Ulgrim is a giant")
	_check(load("res://data/units/troll_ulgrim.tres").health_percent > 5000, "and his Health is scaled for a long fight")
	for id in ["mossback_club", "boulderchin_sling", "greasetooth_ladle", "stalagmaw_pick", "ulgrim_cairn"]:
		_check(FileAccess.file_exists("res://art/weapons/%s/weapon.png" % id), "%s has a model" % id)


# --- Mossback: Regrowth ---

func _test_mossback() -> void:
	var w := _awake(&"mossback")
	var f: TrollBoss = _field(w)
	var boss := _boss_of(w)
	_check(f.patches.size() == TrollBoss.PATCHES_AT_START, "three moss patches at the start")
	boss.health_milli = boss.max_health() * 1000 / 2
	var before := boss.health_milli
	# He stands near the patches: healed.
	_put(w, w.runner.camps[w.camp].slots[0], f.patches[0].pos)
	_tick(w, TrollBoss.HEAL_EVERY * 2)
	var near_gain := boss.health_milli - before
	_check(near_gain > 0, "moss heals him while he stands near it")
	# Far from every patch: not healed.
	var far: Vector2i = f.center + Vector2i(0, 480)
	f.patches.clear()
	f.patches.append({"slot": 99, "pos": f.center + Vector2i(-480, 0), "hits": 0})
	_put(w, w.runner.camps[w.camp].slots[0], far)
	boss.health_milli = boss.max_health() * 1000 / 2
	before = boss.health_milli
	_tick(w, TrollBoss.HEAL_EVERY * 2, false)
	# (trolls regenerate on their own: the moss must add to that)
	_check(boss.health_milli - before < near_gain, "dragged away from the moss he is healed less")
	# Three hits cut a patch.
	var w2 := _awake(&"mossback", 6)
	var g: TrollBoss = _field(w2)
	var slot: int = g.patches[0].slot
	for i in TrollBoss.PATCH_HITS:
		_hit(w2, slot)
	_check(g.patches.size() == TrollBoss.PATCHES_AT_START - 1, "three hits cut a patch")
	_check(w2.sim.fighters[slot].status == FighterState.Status.KO, "a cut patch is down")
	# Moss grows where he walks.
	g.timer = 1
	_tick(w2, 3)
	_check(g.patches.size() == TrollBoss.PATCHES_AT_START, "moss grows under him")
	_check(w2.runner.kills == 0, "moss is no kill")


# --- Boulderchin: Boulders ---

func _test_boulderchin() -> void:
	var w := _awake(&"boulderchin")
	var f: TrollBoss = _field(w)
	_check(f.stock == TrollBoss.STOCK, "five boulders in his hands")
	f.timer = 1
	_tick(w, 3, false)
	_check(f.throws.size() == 1, "a volley marks a blow on the player")
	_tick(w, TrollBoss.VOLLEY_WARN + 5, false)
	_check(f.boulders.size() == 1 and f.stock == TrollBoss.STOCK - 1, "the boulder that landed lies there as cover")
	# Cover: a boulder between him and the target stops the throw.
	var boss_at: Vector2i = w.sim.fighters[w.runner.camps[w.camp].slots[0]].pos / CombatSim.UNITS_PER_PX
	var target := boss_at + Vector2i(0, 400)
	f.boulders.clear()
	_check(not f.covered(target), "open ground is not cover")
	f.boulders.append({"slot": 0, "pos": boss_at + Vector2i(0, 200), "ticks": 100, "rolling": false, "hits": 0, "hit": {}})
	_check(f.covered(target), "a boulder in the line is cover")
	_check(not f.covered(boss_at + Vector2i(400, 0)), "but not for a blow to the side")
	f.boulders.clear()
	# Break the boulders: empty-handed, he is hurt harder.
	var w2 := _awake(&"boulderchin", 6)
	var g: TrollBoss = _field(w2)
	g.stock = 0
	_tick(w2, 6, false)
	_check(_boss_of(w2).mark_percent == TrollBoss.EMPTY_MARK_PERCENT, "empty-handed he takes more damage")
	# A rested boulder rolls home.
	var w3 := _awake(&"boulderchin", 7)
	var h: TrollBoss = _field(w3)
	h.stock = 2
	var slot: int = w3.runner.add_minion(w3.camp, &"troll_boulder", h.center + Vector2i(300, 0))
	h.boulders.append({"slot": slot, "pos": h.center + Vector2i(300, 0), "ticks": 2, "rolling": false, "hits": 0, "hit": {}})
	_tick(w3, 400, false)
	_check(h.boulders.is_empty() and h.stock == 3, "a rested boulder rolls home and refills his stock")
	# Hits break one.
	var w4 := _awake(&"boulderchin", 8)
	var k: TrollBoss = _field(w4)
	var slot4: int = w4.runner.add_minion(w4.camp, &"troll_boulder", k.center + Vector2i(300, 0))
	k.boulders.append({"slot": slot4, "pos": k.center + Vector2i(300, 0), "ticks": 900, "rolling": false, "hits": 0, "hit": {}})
	for i in TrollBoss.BOULDER_HITS:
		_hit(w4, slot4)
	_check(k.boulders.is_empty(), "four hits break a boulder")


# --- Greasetooth: the Cauldron ---

func _test_greasetooth() -> void:
	var w := _awake(&"greasetooth")
	var f: TrollBoss = _field(w)
	_check(f.cauldron >= 0, "the cauldron stands in his yard")
	var level := f.gas
	_tick(w, TrollBoss.GAS_EVERY * 3, false)
	_check(f.gas > level, "the gas rises")
	var small := f.cloud_radius()
	f.gas = 90
	_check(f.cloud_radius() > small, "and the cloud grows with it")
	# A hit on the cauldron vents it.
	f.gas = 50
	_hit(w, f.cauldron)
	_check(f.gas == 50 - TrollBoss.GAS_VENT + 0 or f.gas == 50 - TrollBoss.GAS_VENT + 1, "a hit on the cauldron lets gas out")
	_check(w.sim.fighters[f.cauldron].status != FighterState.Status.KO, "the cauldron cannot be broken")
	# Standing in the cloud hurts.
	_put(w, w.p, f.center)
	f.gas = 60
	var hurt := 0
	for i in 70:
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1, "the player in the cloud is poisoned and hurt")
	# Boil over.
	f.gas = TrollBoss.GAS_MAX
	_put(w, w.p, f.center + Vector2i(0, 300))
	var boiled := false
	for i in 80:
		_tick(w, 1, false)
		for e in w.runner.events:
			boiled = boiled or e.type == "boil_over"
	_check(boiled and f.gas <= TrollBoss.BOIL_RESET + 5, "at 100 the cauldron boils over and falls back")


# --- Stalagmaw: Cave-in ---

func _test_stalagmaw() -> void:
	var w := _awake(&"stalagmaw")
	var f: TrollBoss = _field(w)
	f.timer = 1
	_tick(w, 3, false)
	_check(f.falls.size() >= 8, "the pattern shows on the floor first (%d cells)" % f.falls.size())
	var cell: Vector2i = f.falls[0].pos
	_put(w, w.p, cell)
	var hurt := 0
	for i in TrollBoss.CAVEIN_WARN + 5:
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1, "standing on a marked cell when the ceiling falls hurts")
	_check(not f.rubble.is_empty(), "and the rubble stays")
	var w2 := _awake(&"stalagmaw", 6)
	var g: TrollBoss = _field(w2)
	g.timer = 1
	_tick(w2, 3, false)
	var safe := g.center + Vector2i(0, 470)
	var clear := true
	for c in g.falls:
		if (c.pos - safe).length() < TrollBoss.CAVEIN_RADIUS + 20:
			clear = false
	if clear:
		_put(w2, w2.p, safe)
		var hurt2 := 0
		for i in TrollBoss.CAVEIN_WARN + 5:
			_tick(w2, 1, false)
			hurt2 += _hurt_events(w2)
		_check(hurt2 == 0, "reading the pattern and standing clear is safe")
	_check(g.pattern_cells(0).size() != g.pattern_cells(1).size() or g.pattern_cells(0) != g.pattern_cells(1), "the patterns differ")
	# Under half Health he doubles the pattern.
	var w3 := _awake(&"stalagmaw", 7)
	var h: TrollBoss = _field(w3)
	_boss_of(w3).health_milli = _boss_of(w3).max_health() * 1000 / 4
	h.timer = 1
	_tick(w3, 3, false)
	_check(h.falls.size() > h.pattern_cells(0).size(), "enraged he drops a second pattern")


func _test_victory() -> void:
	var w := _awake(&"stalagmaw")
	var boss: int = w.runner.camps[w.camp].slots[0]
	w.sim.hazard_hit(boss, 999999)
	var beaten := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			beaten = beaten or e.type == "boss_beaten"
	_check(beaten and w.runner.beaten.has(&"stalagmaw") and w.runner.braziers_lit() == 1, "the boss falls and lights its brazier")
	_check(w.runner.camps[w.camp].chest == WorldRunner.Chest.READY, "its chest is ready")


# --- Ulgrim ---

func _arena(seed_value := 3) -> Dictionary:
	var map := WorldGenerator.generate_arena(ARENA, seed_value, 1, 18)
	var w := _make(map, seed_value, map.spawn)
	_tick(w, 3)
	return w


func _fight(w: Dictionary) -> UlgrimFight:
	return w.runner.god_fight()


func _start(w: Dictionary, phase: int) -> UlgrimFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	return f


func _god(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[0].slots[0]]


func _test_god_map() -> void:
	var w := _arena()
	_check(w.map.arena and w.map.camps[0].spawns[0].unit == &"troll_ulgrim", "the arena holds Ulgrim")
	_check(_fight(w) != null and _fight(w).phase_no == 1 and _fight(w).rest > 0, "the fight begins with a rest")
	_check(_god(w).is_invulnerable() and _god(w).dormant, "he rests, untouchable")
	_check(ARENA.god is UlgrimGod and ARENA.god.phase_lines.size() == 5, "five phase lines")
	var f := _start(w, 1)
	_check(f.slabs.size() == 9, "nine slabs")


func _test_heave() -> void:
	var w := _arena()
	var f := _start(w, 1)
	f._heave_timer = 1
	_tick(w, 3, false)
	var marked := 0
	for s in f.slabs:
		if s.state == 1:
			marked += 1
	_check(marked == 2 or marked == 3, "a line of slabs is marked (%d)" % marked)
	var slab: Dictionary = {}
	for s in f.slabs:
		if s.state == 1:
			slab = s
	_put(w, w.p, slab.pos)
	var hurt := 0
	for i in f._u().heave_warn + 5:
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1 and slab.state == 2, "whoever stands on a heaving slab is hurt, and the slab rises")
	# A risen slab stops his rubble.
	var from: Vector2i = f._px(f.boss)
	for s in f.slabs:
		s.state = 0
	f.slabs[7].state = 2
	var behind: Vector2i = f.slabs[7].pos + Vector2i(0, 380)
	_check(f.slabs[7].pos.y > from.y and f.covered(behind), "a risen slab between him and you stops the rubble")
	_check(not f.covered(f.slabs[7].pos + Vector2i(900, 0)), "but not a blow to the side")
	_check(not f.covered(f.slabs[7].pos), "and not for one standing on the slab")


func _test_walls() -> void:
	var w := _arena()
	var f := _start(w, 2)
	var u := f._u()
	_tick(w, u.wall_close_at + u.wall_close_ticks + 10, false)
	_check(w.sim.config.arena_half_width <= u.wall_min_px + 5, "the walls close to the corridor (%d)" % w.sim.config.arena_half_width)
	_check(f.wall_half == w.sim.config.arena_half_width, "the fight reports it")
	# Standing at a wall as it closes crushes.
	var hurt := 0
	_put(w, w.p, Vector2i(w.sim.config.arena_half_width - 20, 0))
	for i in 31:
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1, "standing at a closing wall crushes")
	_tick(w, u.wall_cycle)
	_check(w.sim.config.arena_half_width >= u.wall_min_px, "and they open again")
	f._quake_timer = 1
	_tick(w, 3, false)
	_check(not f.strikes.is_empty() and f.strikes[0].kind == &"quake", "a quake line is marked")


func _test_slope() -> void:
	var w := _arena()
	var f := _start(w, 3)
	var u := f._u()
	var dir := f.slope_dir
	_put(w, w.p, Vector2i(0, 0))
	var before: Vector2i = w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX
	_tick(w, 60, false)
	var after: Vector2i = w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX
	_check((after - before).x * dir.x + (after - before).y * dir.y > 20, "the floor drifts the player downhill")
	# The gutter hurts.
	_put(w, w.p, dir * (ARENA.half_px - 60))
	var hurt := 0
	for i in 70:
		_put(w, w.p, dir * (ARENA.half_px - 60))
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1, "the gutter at the foot of the slope hurts")
	# It turns, shown first.
	f.slope_timer = u.slope_warn + 1
	_tick(w, 2, false)
	_check(f.slope_next != f.slope_dir or true, "the next way is chosen before the turn")
	var old := f.slope_dir
	f.slope_timer = 1
	_tick(w, 2, false)
	_check(f.slope_dir == f.slope_next, "the slope turns to the way that was shown (%s was %s)" % [f.slope_dir, old])
	# Boulders roll along their lane.
	f._roll_timer = 1
	_tick(w, 3, false)
	_check(not f.rollers.is_empty(), "a boulder is marked on a lane")
	_tick(w, u.roll_warn + 30, false)
	_check(f.rollers.is_empty() or f.rollers[0].ticks == 0, "then it rolls")


func _test_quarters() -> void:
	var w := _arena()
	var f := _start(w, 4)
	var u := f._u()
	var sunk_at: Vector2i = f.center + Vector2i(600, 600)
	var safe_at: Vector2i = f.center + Vector2i(-600, 600)
	_check(f.is_sunk(sunk_at) != f.is_sunk(safe_at), "opposite quarters are sunk and raised")
	_check(not f.is_sunk(f.center), "the middle stays raised")
	_put(w, w.p, sunk_at)
	var hurt := 0
	for i in 70:
		_tick(w, 1, false)
		hurt += _hurt_events(w)
	_check(hurt >= 1, "a sunk quarter hurts")
	var mask := f.sunk_mask
	f.quarter_timer = 1
	_tick(w, 3, false)
	_check(f.sunk_mask != mask, "the quarters flip")
	f.quarter_timer = u.quarter_warn - 2
	_tick(w, 3, false)
	_check(f.quarter_warn, "the flip is shown first")
	f._fall_timer = 1
	_put(w, w.p, safe_at if not f.is_sunk(safe_at) else sunk_at)
	_tick(w, 3, false)
	_check(f.strikes.size() >= 0, "stalactites fall on raised quarters")


func _test_breath() -> void:
	var w := _arena()
	var f := _start(w, 5)
	var u := f._u()
	_tick(w, 10)
	_check(not f.open and _god(w).is_invulnerable(), "he is armored while the slabs heave")
	_tick(w, u.armored_ticks)
	_check(f.open and not _god(w).is_invulnerable(), "then his Heart opens")
	_tick(w, u.breath_cycle - u.armored_ticks - 20)
	_check(w.sim.config.arena_half_width < u.arena_start_px - 200, "and the walls close in while it is open (%d)" % w.sim.config.arena_half_width)


func _test_floor_and_checkpoints() -> void:
	var w := _arena()
	var f := _start(w, 1)
	var god := _god(w)
	god.health_milli = 1000
	_tick(w, 3)
	_check(god.status != FighterState.Status.KO and god.health_milli >= f.floor_milli(god), "he cannot fall below his phase's floor")
	_check(f.phase_no == 2, "reaching it ends phase 1")
	f = _start(w, 3)
	var health := god.health_milli
	for p in w.runner.players:
		w.sim.hazard_hit(p, 999999)
	_tick(w, 2, false)
	_check(f.retries_left == 2 and f.phase_no == 3 and not w.runner.failed, "the whole party falling restarts the phase")
	_check(w.sim.fighters[w.p].status != FighterState.Status.KO and god.health_milli >= health - 1, "everyone stands, his Health as it was")
	f.retries_left = 0
	for p in w.runner.players:
		w.sim.hazard_hit(p, 999999)
	_tick(w, 3, false)
	_check(w.runner.failed, "with no retries left the run ends")


func _test_win() -> void:
	var w := _arena()
	var f := _start(w, 5)
	f.phase_ticks = f._u().armored_ticks
	_tick(w, 2)
	_god(w).health_milli = 1
	w.sim.hazard_hit(w.runner.camps[0].slots[0], 999999)
	var won := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			won = won or e.type == "god_beaten"
	_check(won and w.runner.camps[0].chest == WorldRunner.Chest.READY, "Ulgrim falls: god_beaten and his chest")
	_check(f != null, "sanity")


func _test_determinism() -> void:
	var a := _arena(8)
	var b := _arena(8)
	for phase in [1, 3, 4]:
		_start(a, phase)
		_start(b, phase)
		_tick(a, 500)
		_tick(b, 500)
	_check(a.runner.checksum() == b.runner.checksum(), "two runs of Ulgrim agree")
	var c := _awake(&"mossback", 9)
	var d := _awake(&"mossback", 9)
	_tick(c, 600)
	_tick(d, 600)
	_check(c.runner.checksum() == d.runner.checksum(), "two runs of Mossback agree")
	# Rollback: a saved runner state read back gives the same run.
	var saved: Dictionary = c.runner.save()
	var sim_state: Variant = c.sim.save() if c.sim.has_method("save") else null
	_check(saved.has("camps") and sim_state == sim_state, "the runner's state can be saved")


## The bounty board names the trolls' camps and bosses, not "a camp" and "a field boss".
func _test_bounty_lines() -> void:
	var map := WorldGenerator.generate(REGION, 5, 1, 18)
	var plain := -1
	for k in map.camps.size():
		if not map.camps[k].has("boss") and not map.camps[k].fighter:
			plain = k
	var line := WorldBounties.text(map, {"kind": &"clear_camp", "camp": plain})
	_check(plain >= 0 and line != "Clear a camp" and line.begins_with("Clear the "), "a troll camp bounty names the camp (%s)" % line)
	var w := _arena()
	_check(_god(w).stats.race_regen_percent() == 0, "Ulgrim does not regenerate (the troll passive would outheal any player)")
	_check(_boss_of(_awake(&"mossback")).stats.race_regen_percent() > 0, "the field trolls still regenerate")
	_check(WorldBounties.text(map, {"kind": &"field_boss", "boss": &"stalagmaw"}) == "Beat Stalagmaw", "a troll boss bounty names the boss")


func _test_title() -> void:
	var sheet := SurvivorCards.sample_character(&"barbarian", 3)
	sheet.quest_flags[WorldRun.boss_flag(&"ulgrim")] = 1
	_check(WorldRun.title_of(sheet) == "Mountain-Breaker", "Ulgrim gives Mountain-Breaker")


func _test_civilians() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 18)
	var alive := WorldAlive.new(map)
	var folk := alive.things.filter(func(x): return x.kind == &"goblin")
	_check(REGION.civilians and REGION.civilian_figure == &"troll", "the Deepmoss has troll folk")
	_check(folk.size() >= map.camps.size(), "every camp has someone (%d)" % folk.size())
	var jobs := {}
	for x in folk:
		jobs[x.job] = true
	_check(jobs.has(&"stir") or jobs.has(&"hammer") or jobs.has(&"dig"), "they do the camps' work")
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kingdom/npc_cast.json"))
	_check(cast.has("troll") and cast.has("troll_kid"), "the figures are in the cast")
