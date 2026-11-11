extends SceneTree
## Headless tests for the skeletons' god fight in the Hollow Court (MorwenFight, docs/design/barrowfields.md section 4):
## the arena map and the gate that opens it, the rest, the five phases (the clock hand, the Court, the Black Veil, the
## Weeping, the Hollow Crown), the floor under her Health, the checkpoints and the determinism. Run with:
##   godot --headless --path . --script res://tests/test_morwen.gd

const ARENA: WorldRegion = preload("res://data/world/regions/hollow_arena.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_clock()
	_test_court()
	_test_veil()
	_test_weeping()
	_test_crown()
	_test_checkpoints()
	_test_floor()
	_test_determinism()
	_test_cues()
	if _failures.is_empty():
		print("test_morwen: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(seed_value := 3) -> Dictionary:
	var map := WorldGenerator.generate_arena(ARENA, seed_value, 1, 8)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 8)
	var w := {"map": map, "sim": sim, "runner": runner, "p": p}
	_tick(w, 3)
	return w


func _tick(w: Dictionary, n := 1) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		w.sim.step(idle)
		w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000


func _fight(w: Dictionary) -> MorwenFight:
	return w.runner.god_fight()


func _start(w: Dictionary, phase: int) -> MorwenFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	return f


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[0].slots[0]]


func _test_map() -> void:
	var map := WorldGenerator.generate_arena(ARENA, 3, 1, 8)
	_check(map.arena and map.camps[0].get("boss", &"") == &"morwen", "the arena holds Morwen")
	_check(map.camps[0].spawns[0].unit == &"skeleton_morwen", "the god is a skeleton")
	var unit: UnitData = load("res://data/units/skeleton_morwen.tres")
	_check(unit.category == UnitData.Category.BOSS and unit.size_percent >= 300, "she is a giant Boss")
	_check(unit.health_percent > 5000, "her Health is scaled for a long fight")
	_check(ARENA.god.title == "Hollow-Crowned" and WorldRun.title_of(null) == "", "beating her earns a title")
	var zone: WorldRegion = load("res://data/world/regions/barrowfields.tres")
	_check(zone.arena == ARENA and WorldRun.ALL.has(ARENA), "the Hollow Gate leads to the arena")
	_check(WorldRun.god_run(null, zone).region == ARENA, "a god run goes to the zone's arena")
	var w := _world()
	_check(_fight(w) is MorwenFight and _fight(w).phase_no == 1, "the fight begins at phase 1")
	_check(_fight(w).rest > 0 and _boss(w).is_invulnerable(), "she rests first, untouchable")


func _test_clock() -> void:
	var w := _world()
	var f := _start(w, 1)
	var a := f.hand_a
	f.phase_ticks = MorwenFight.HOUR_EVERY - 1
	_tick(w, 1)
	_check(f.hours == 1 and f.hand_a != a, "the hand turns an hour")
	_check(f.strikes.size() >= MorwenFight.HAND_BLOWS, "and lays its blows along it")
	var hurt := false
	w.sim.fighters[w.p].pos = f.strikes[0].pos * CombatSim.UNITS_PER_PX
	for i in 120:
		w.runner.step()
		w.sim.step([SimInput.new()] as Array[SimInput])
		for e in w.runner.events:
			if e.type == "field_hurt":
				hurt = true
	_check(hurt, "a blow hurts whoever stands where it lands")


func _test_court() -> void:
	var w := _world()
	var f := _start(w, 2)
	f.court_in = 1
	_tick(w, 2)
	_check(f.courtiers() == MorwenFight.COURT_RAISE, "she raises her Champions")
	var boss := _boss(w)
	boss.health_milli = boss.max_health() * 500
	var before := boss.health_milli
	boss.health_milli -= 100 * 1000
	w.sim.events.append({"type": "hit", "attacker": w.p, "target": w.runner.camps[0].slots[0], "damage": 100})
	w.runner.step()
	_check(boss.health_milli > before - 100 * 1000 + 80 * 1000, "while the Court stands her bones turn the blow aside")
	for s in w.runner.camps[0].slots.duplicate():
		if w.runner.recipes.has(s) and w.runner.recipes[s].rank == &"champion":
			w.runner._counted[s] = true
			w.sim.fighters[s].health_milli = 1
			w.sim.fighters[s].parry_immunity_ticks = 0
			w.sim.hazard_hit(s, 999999)
	_check(f.courtiers() == 0, "the Court can be put down")


func _test_veil() -> void:
	var w := _world()
	var f := _start(w, 3)
	_check(f.veiled and f.lanterns.size() == MorwenFight.LANTERNS, "the court goes dark under three lanterns")
	var at: Vector2i = f.lanterns[0]
	_check(f.lit(at), "a lantern's own place is lit")
	var dark := Vector2i(f.center.x + 1500, f.center.y)
	_check(not f.lit(dark), "far from them it is dark")
	var first: Vector2i = f.lanterns[0]
	_tick(w, 300)
	_check(f.lanterns[0] != first, "the lanterns drift")
	w.sim.fighters[w.p].pos = dark * CombatSim.UNITS_PER_PX
	var hurt := false
	for i in 80:
		w.runner.step()
		w.sim.step([SimInput.new()] as Array[SimInput])
		for e in w.runner.events:
			if e.type == "field_hurt":
				hurt = true
	_check(hurt, "whoever is out of the light is lost")


func _test_weeping() -> void:
	var w := _world()
	var f := _start(w, 4)
	f.phase_ticks = MorwenFight.RAIN_EVERY - 1
	_tick(w, 1)
	_check(f.rain_n == 1 and f.strikes.size() >= MorwenFight.RAIN_BASE, "ash rains in telegraphed blasts")
	var on_me := false
	for s in f.strikes:
		if s.pos == w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX:
			on_me = true
	_check(on_me, "one falls on each player")


func _test_crown() -> void:
	var w := _world()
	var f := _start(w, 5)
	var start: int = w.sim.config.arena_half_width
	f.phase_ticks = f.god.shrink_ticks - 1
	_tick(w, 2)
	_check(w.sim.config.arena_half_width < start, "the court shrinks")
	_check(f.veiled and f.lanterns.size() == 1, "one lantern drifts")
	f.phase_ticks = MorwenFight.HOUR_EVERY - 1
	_tick(w, 1)
	_check(f.strikes.size() >= 2 * MorwenFight.HAND_BLOWS, "two hands sweep")


func _test_checkpoints() -> void:
	var w := _world()
	var f := _start(w, 3)
	var tries := f.retries_left
	w.sim.hazard_hit(w.p, 999999)
	w.sim.fighters[w.p].status = FighterState.Status.KO
	w.runner.step()
	_check(f.retries_left == tries - 1 and f.phase_no == 3, "the party falling starts the phase again")


func _test_floor() -> void:
	var w := _world()
	var f := _start(w, 1)
	var boss := _boss(w)
	boss.health_milli = 1000
	_tick(w, 2)
	_check(boss.health_milli >= f.floor_milli(boss) - 1 or f.phase_no == 2, "she cannot fall below her phase's end")


func _test_determinism() -> void:
	var sums: Array[int] = []
	for run in 2:
		var w := _world(7)
		_start(w, 3)
		_tick(w, 500)
		sums.append(_fight(w).checksum())
	_check(sums[0] == sums[1], "the same seed plays the same")


## Her cues (polish round 6): a cue of its own for each phase, and the veil warns once when you step out of the light.
func _test_cues() -> void:
	var w := _world()
	var god: RaceGod = w.map.region.god
	var heard := {}
	for phase in range(1, 6):
		var c := WorldCues.phase_cue(god.id, phase)
		_check(not c.is_empty(), "phase %d has a cue" % phase)
		heard[c.get("sound", &"")] = true
	_check(heard.size() == 5, "five phases, five cues")
	_check(WorldCues.phase_cue(&"skrabba", 1).is_empty(), "a god without cues keeps the fight jingle")
	for pair in [[&"hour", &"cue_morwen_clock"], [&"court_raised", &"cue_morwen_court"], [&"rain", &"cue_morwen_weep"]]:
		_check(WorldCues.cue({"type": pair[0], "camp": 0}).get("sound", &"") == pair[1], "%s plays %s" % pair)
	var f := _start(w, 3)
	var watch := BarrowWatch.new()
	w.sim.fighters[w.p].pos = f.lanterns[0] * CombatSim.UNITS_PER_PX
	_tick(w, 1)
	_check(watch.step(w.runner, w.sim, w.p).is_empty(), "in the light: no warning")
	w.sim.fighters[w.p].pos = Vector2i(f.center.x + 1500, f.center.y) * CombatSim.UNITS_PER_PX
	var lost := 0
	for i in 60:
		_tick(w, 1)
		w.sim.fighters[w.p].pos = Vector2i(f.center.x + 1500, f.center.y) * CombatSim.UNITS_PER_PX
		for c in watch.step(w.runner, w.sim, w.p):
			if c.sound == &"cue_morwen_veil":
				lost += 1
	_check(lost == 1, "stepping out of the light warns once (%d)" % lost)
