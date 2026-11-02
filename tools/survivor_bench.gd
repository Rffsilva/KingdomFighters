extends SceneTree
## How long a CombatSim tick takes with one player and N soldiers chasing it
## (sizes the survivors hordes). godot --headless --path . --script res://tools/survivor_bench.gd -- 40

func _init() -> void:
	var n := 40
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			n = int(a)
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.arena_half_width = 3000
	config.arena_half_height = 3000
	var sim := CombatSim.new(config, 7)
	sim.cache_stats = true
	var player: FighterStats = (load("res://data/fighters/player.tres") as FighterStats).duplicate()
	player.team = DungeonRunner.PLAYER_TEAM
	player.refill_on_ko = true
	sim.add_fighter(player, Vector2i.ZERO, 2)
	var race: RaceData = load("res://data/races/goblin.tres")
	for k in n:
		var s := DungeonRunner.soldier_stats(race, &"grunt", 5, k)
		s.team = DungeonRunner.MONSTER_TEAM
		var angle := TAU * k / n
		sim.add_fighter(s, Vector2i(int(cos(angle) * 500), int(sin(angle) * 500)), 0)
	var inputs: Array[SimInput] = [SimInput.new()]
	var started := Time.get_ticks_usec()
	var ticks := 600
	for t in ticks:
		sim.step(inputs)
	var per := (Time.get_ticks_usec() - started) / float(ticks)
	print("%d soldiers: %.2f ms a tick (budget 16.6)" % [n, per / 1000.0])
	quit()
