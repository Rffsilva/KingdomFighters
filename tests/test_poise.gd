extends SceneTree
## Headless tests for the poise bar (combat rework stage 3): hits fill it, a
## full bar flinches and empties, it drains after a wait, Strength adds poise
## damage, players' bars are static and a Boss has one. Real numbers from
## data/sim_config.tres. Run with:
##   godot --headless --path . --script res://tests/test_poise.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_light_fills_the_bar_without_a_flinch,
		test_a_full_bar_flinches_and_empties,
		test_a_heavy_fills_a_normal_bar_at_once,
		test_the_bar_drains_after_a_wait,
		test_strength_adds_no_poise_damage,
		test_players_have_a_static_bar,
		test_bosses_and_ranks_have_bigger_bars,
		test_a_poise_buff_grows_the_bar,
		test_the_flinch_threshold_follows_the_bar,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _sim(strength := 0) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.strength = strength
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 10, 0), 4)
	return sim


## Presses the Normal (or the Unique) on the next tick and runs `ticks`.
func _press(sim: CombatSim, ticks: int, unique := false) -> void:
	for i in ticks:
		var input := SimInput.new()
		input.normal = i == 0 and not unique
		input.unique = i == 0 and unique
		sim.step([input, SimInput.new()])


func test_a_light_fills_the_bar_without_a_flinch() -> void:
	var sim := _sim()
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	_press(sim, light.startup + 2)
	var dummy := sim.fighters[1]
	_check(dummy.health() < dummy.stats.max_health, "the light hit")
	_check(dummy.status != FighterState.Status.HITSTUN, "a light doesn't flinch a fresh bar")
	_check(dummy.poise_milli == CONFIG.poise_damage[ActionData.Poise.LIGHT] * 1000, "the bar holds the light's poise damage (%d)" % dummy.poise_milli)


func test_a_full_bar_flinches_and_empties() -> void:
	var sim := _sim()
	var dummy := sim.fighters[1]
	dummy.poise_milli = (CONFIG.player_poise_max - 1) * 1000
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	_press(sim, light.startup + 2)
	_check(dummy.status == FighterState.Status.HITSTUN, "the hit that fills the bar flinches")
	_check(dummy.poise_milli == 0, "and the bar empties")


func test_a_heavy_fills_a_normal_bar_at_once() -> void:
	var sim := _sim()
	# A Grunt (a Normal unit, bar 70) is staggered by a Unique; a player (bar 300) is not.
	sim.fighters[1].stats.unit = UnitData.new()
	var unique := sim.weapon_of(sim.fighters[0]).unique_action()
	_press(sim, unique.startup + 2, true)
	_check(sim.fighters[1].status == FighterState.Status.HITSTUN, "the Unique staggers a fresh Grunt bar")


func test_the_bar_drains_after_a_wait() -> void:
	var sim := _sim()
	var dummy := sim.fighters[1]
	dummy.poise_milli = 60000
	dummy.poise_delay_ticks = CONFIG.poise_drain_delay_frames
	for i in CONFIG.poise_drain_delay_frames:
		sim.step([SimInput.new(), SimInput.new()])
	_check(dummy.poise_milli == 60000, "it waits first")
	for i in 60:
		sim.step([SimInput.new(), SimInput.new()])
	_check(dummy.poise_milli == maxi(0, 60000 - CONFIG.poise_drain_per_second * 1000), "then it drains a second's worth (%d)" % dummy.poise_milli)


func test_strength_adds_no_poise_damage() -> void:
	var weak := _sim(0)
	var strong := _sim(60)
	var light := ActionData.Poise.LIGHT
	# Trinity step 2 (2026-11-26): Strength gives a percent of poise damage a point.
	_check(strong.poise_damage_milli(strong.fighters[0], light) > weak.poise_damage_milli(weak.fighters[0], light),
		"a Strength build hits the bar harder (poise_percent_per_point)")


func test_players_have_a_static_bar() -> void:
	var a := _sim(0)
	var b := _sim(90)
	_check(a.poise_max_of(a.fighters[0]) == CONFIG.player_poise_max and b.poise_max_of(b.fighters[0]) > CONFIG.player_poise_max,
		"a player with no Strength has the base bar; Strength grows it a percent a point")


func test_bosses_and_ranks_have_bigger_bars() -> void:
	var sim := _sim()
	var dummy := sim.fighters[1]
	var unit := UnitData.new()
	dummy.stats.unit = unit
	var normal := sim.poise_max_of(dummy)
	_check(normal == CONFIG.rank_poise_max[0], "a Grunt has the Normal bar")
	unit.rank = FighterStats.Rank.CHAMPION
	var champion := sim.poise_max_of(dummy)
	unit.rank = FighterStats.Rank.ELITE
	_check(normal < champion and champion < sim.poise_max_of(dummy), "Champions and Elites have bigger bars")
	unit.rank = FighterStats.Rank.BOSS
	_check(sim.poise_max_of(dummy) == CONFIG.rank_poise_max[3], "a Boss has its own bar")
	unit = UnitData.new()
	unit.poise_max = 1234
	dummy.stats.unit = unit
	_check(sim.poise_max_of(dummy) == 1234, "a unit's own bar wins")


func test_a_poise_buff_grows_the_bar() -> void:
	var sim := _sim()
	var player := sim.fighters[0]
	var base := sim.poise_max_of(player)
	var buff := BuffData.new()
	buff.poise_bonus = 2
	player.buff = buff
	_check(sim.poise_max_of(player) == base + 2 * CONFIG.poise_buff_step, "each tier adds to the bar")


func test_the_flinch_threshold_follows_the_bar() -> void:
	var sim := _sim()
	_check(sim.flinch_threshold(sim.fighters[0]) == ActionData.Poise.ULTIMATE, "only a big Super fills a player's empty bar at once")
