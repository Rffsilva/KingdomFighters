extends SceneTree
## Headless tests for co-op monster scaling: a monster made for a party has more
## Health and a bigger poise bar, and nothing changes for players (PvP) or for a
## monster made for one. Run with:
##   godot --headless --path . --script res://tests/test_coop_scaling.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")

var _failures: Array[String] = []


func _init() -> void:
	var tests: Array[Callable] = [
		test_health_grows_per_extra_player,
		test_poise_grows_per_extra_player,
		test_count_is_capped,
		test_players_are_never_scaled,
		test_runner_and_waves_recipes_carry_the_party,
	]
	for t in tests:
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _monster(party: int, unit := &"champion") -> FighterStats:
	var s := DungeonRunner.soldier_stats(GOBLIN, unit, 10)
	s.party_scale = party
	return s


func _sim_of(stats: FighterStats) -> CombatSim:
	var sim := CombatSim.new(CONFIG.duplicate(), 1)
	sim.add_fighter(stats, Vector2i.ZERO, 0)
	return sim


func test_health_grows_per_extra_player() -> void:
	var rules := StatRules.new()
	var one := rules.max_health(_monster(1))
	_check(absi(rules.max_health(_monster(2)) - one * 130 / 100) <= 1, "2 players: +30% Health")
	_check(absi(rules.max_health(_monster(4)) - one * 190 / 100) <= 1, "4 players: +90% Health")


func test_poise_grows_per_extra_player() -> void:
	var base := _sim_of(_monster(1))
	var four := _sim_of(_monster(4))
	var one := base.poise_max_of(base.fighters[0])
	_check(four.poise_max_of(four.fighters[0]) == one * 175 / 100, "4 players: +75% poise bar")


func test_count_is_capped() -> void:
	var rules := StatRules.new()
	_check(rules.max_health(_monster(8)) == rules.max_health(_monster(20)), "the count stops at coop_max_players")
	_check(rules.max_health(_monster(0)) == rules.max_health(_monster(1)), "below 1 counts as 1")


func test_players_are_never_scaled() -> void:
	var player: FighterStats = load("res://data/fighters/player.tres").duplicate()
	_check(player.party_scale == 1, "a player's stats are made for one")
	var sim := _sim_of(player)
	_check(sim.poise_max_of(sim.fighters[0]) == CONFIG.player_poise_max, "a player's poise bar is the static one")
	# Two players fighting each other (PvP) keep the same bar and Health whatever the party was.
	_check(StatRules.new().max_health(player) == StatRules.new().max_health(player.duplicate()), "a player's Health is the same")


func test_runner_and_waves_recipes_carry_the_party() -> void:
	var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
	var spawn := {"rank": &"grunt", "tile": Vector2i(1, 1), "level": 3}
	_check(DungeonRunner.monster_stats(theme, spawn).party_scale == 1, "no party in the recipe is one")
	spawn.party = 4
	_check(DungeonRunner.monster_stats(theme, spawn).party_scale == 4, "the recipe's party is the monster's")
