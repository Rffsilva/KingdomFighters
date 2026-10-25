extends SceneTree
## Headless tests for co-op tombstones: a fallen player of a party lies as a
## tombstone that their teammates' hits break to bring them back, monsters
## leave it alone, a lone player stays down, and the party loses only when
## every player is down. Run with:
##   godot --headless --path . --script res://tests/test_tombstone.gd

const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_a_fall_leaves_a_tombstone()
	_test_teammate_hits_break_it()
	_test_enemies_cannot_break_it()
	_test_a_lone_player_stays_down()
	_test_state_roundtrip()
	_test_the_party_loses_when_all_are_down()
	if _failures.is_empty():
		print("All tests passed.")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _party(tombstones := true) -> CombatSim:
	var sim := CombatSim.new(CONFIG.duplicate(), 5)
	for k in 2:
		var stats: FighterStats = PLAYER.duplicate()
		stats.team = 1
		stats.refill_on_ko = false
		stats.tombstone = tombstones
		sim.add_fighter(stats, Vector2i(-40 + k * 80, 0) * CombatSim.UNITS_PER_PX, 0 if k == 0 else 4)
	return sim


func _step(sim: CombatSim, ticks: int, a := SimInput.new(), b := SimInput.new()) -> void:
	for k in ticks:
		sim.step([a, b] as Array[SimInput])


func _kill(sim: CombatSim, index: int) -> void:
	sim.hazard_hit(index, sim.fighters[index].max_health() * 2)


func _light() -> SimInput:
	var input := SimInput.new()
	input.light_attack = true
	return input


## Player 1 attacks until the tombstone of player 0 has been hit `hits` times.
func _hit_tombstone(sim: CombatSim, hits: int) -> void:
	var seen := 0
	var guard := 0
	while seen < hits and guard < 4000:
		guard += 1
		sim.step([SimInput.new(), _light()] as Array[SimInput])
		for e in sim.events:
			if e.type == "tombstone_hit" or e.type == "revive":
				seen += 1


func _test_a_fall_leaves_a_tombstone() -> void:
	var sim := _party()
	_kill(sim, 0)
	_check(sim.fighters[0].is_tombstone(), "a fallen player is a tombstone")
	_check(sim.fighters[0].tombstone_hits_left == sim.config.tombstone_hits, "it takes the configured hits")
	_check(sim.fighters[0].status == FighterState.Status.KO, "a tombstone is down")


func _test_teammate_hits_break_it() -> void:
	var sim := _party()
	_kill(sim, 0)
	_hit_tombstone(sim, sim.config.tombstone_hits - 1)
	_check(sim.fighters[0].is_tombstone(), "one hit short, it still stands")
	_check(sim.fighters[0].tombstone_hits_left == 1, "one hit left, got %d" % sim.fighters[0].tombstone_hits_left)
	_hit_tombstone(sim, 1)
	var f := sim.fighters[0]
	_check(not f.is_tombstone() and f.status == FighterState.Status.FREE, "the last hit brings the player back")
	var expected := f.max_health() * 10 * sim.config.revive_health_percent
	_check(f.health_milli >= expected and f.health_milli < expected + 2000, "back with the configured share of Health: %d vs %d" % [f.health_milli, expected])
	_check(f.is_invulnerable(), "back with a moment of invulnerability")
	_step(sim, sim.config.revive_grace_ticks + 5)
	_check(not f.is_invulnerable(), "the grace runs out")


func _test_enemies_cannot_break_it() -> void:
	var sim := _party()
	var monster: FighterStats = BRIGAND.duplicate()
	monster.team = 2
	sim.add_fighter(monster, Vector2i(-40, 30) * CombatSim.UNITS_PER_PX, 0)
	_kill(sim, 0)
	for k in 600:
		sim.step([SimInput.new(), SimInput.new(), SimInput.new()] as Array[SimInput])
		sim.fighters[2].hitstop_ticks = 0
	_check(sim.fighters[0].tombstone_hits_left == sim.config.tombstone_hits, "monsters don't touch a tombstone")
	var enemy_hit := CombatSim.can_strike(sim.fighters[2], sim.fighters[0])
	_check(not enemy_hit, "an enemy can't strike a tombstone")
	_check(CombatSim.can_strike(sim.fighters[1], sim.fighters[0]), "a teammate can")
	_check(not CombatSim.can_strike(sim.fighters[0], sim.fighters[0]), "never itself")


func _test_a_lone_player_stays_down() -> void:
	var sim := _party(false)
	_kill(sim, 0)
	_check(not sim.fighters[0].is_tombstone(), "without the flag there is no tombstone")
	_hit_tombstone(sim, 0)
	_step(sim, 300, SimInput.new(), _light())
	_check(sim.fighters[0].status == FighterState.Status.KO, "a defeat without the flag stays a defeat")
	var one: Array[FighterStats] = [CATALOG.presets[0].duplicate()]
	var solo := DungeonGame.new(DungeonRun.new(THEME, 1, 3, [{"name": "A", "level": 5}] as Array[Dictionary]), one)
	_check(not solo.sim.fighters[0].stats.tombstone, "a solo descent has no tombstones")


func _test_state_roundtrip() -> void:
	var sim := _party()
	_kill(sim, 0)
	_hit_tombstone(sim, 2)
	var saved := sim.save_state()
	var left := sim.fighters[0].tombstone_hits_left
	_hit_tombstone(sim, 2)
	sim.load_state(saved)
	_check(sim.fighters[0].tombstone_hits_left == left and sim.fighters[0].is_tombstone(), "a rollback restores the tombstone")


func _test_the_party_loses_when_all_are_down() -> void:
	var presets: Array[FighterStats] = [CATALOG.presets[0].duplicate(), CATALOG.presets[1].duplicate()]
	var party: Array[Dictionary] = [{"name": "A", "level": 5}, {"name": "B", "level": 5}]
	var game := DungeonGame.new(DungeonRun.new(THEME, 1, 3, party), presets)
	_check(game.sim.fighters[0].stats.tombstone, "a party's players leave tombstones")
	game.sim.hazard_hit(0, 100000)
	game.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(not game.runner.failed, "one player down, the run goes on")
	game.sim.hazard_hit(1, 100000)
	game.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(game.runner.failed, "every player down loses the run")
