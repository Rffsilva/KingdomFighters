extends SceneTree
## What a party's game costs the machines and the wire as monsters are added, with the
## numbers a rollback party pays: a step, a state save, a state load, the size of a
## checkpoint text (what the server stores) and of a joiner's snapshot.
##   godot --headless --path . --script res://tools/online_cost.gd -- 25 100 200 400

func _init() -> void:
	var counts: Array[int] = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			counts.append(int(a))
	if counts.is_empty():
		counts = [25, 100, 200, 400]
	print("monsters  step ms  save ms  load ms  checkpoint KB")
	for n in counts:
		var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
		config.arena_half_width = 3000
		config.arena_half_height = 3000
		var sim := CombatSim.new(config, 7)
		sim.cache_stats = true
		for p in 4:
			var player: FighterStats = (load("res://data/fighters/player.tres") as FighterStats).duplicate()
			player.team = DungeonRunner.PLAYER_TEAM
			sim.add_fighter(player, Vector2i(p * 40000, 0), 2)
		var race: RaceData = load("res://data/races/goblin.tres")
		for k in n:
			var s := DungeonRunner.soldier_stats(race, &"grunt", 5, k)
			s.team = DungeonRunner.MONSTER_TEAM
			var angle := TAU * k / n
			sim.add_fighter(s, Vector2i(int(cos(angle) * 500), int(sin(angle) * 500)), 0)
		var inputs: Array[SimInput] = []
		for p in 4:
			inputs.append(SimInput.new())
		for t in 120:
			sim.step(inputs)
		var t0 := Time.get_ticks_usec()
		for t in 120:
			sim.step(inputs)
		var step_ms := (Time.get_ticks_usec() - t0) / 120000.0
		t0 = Time.get_ticks_usec()
		var saved: Dictionary = {}
		for t in 20:
			saved = sim.save_state()
		var save_ms := (Time.get_ticks_usec() - t0) / 20000.0
		t0 = Time.get_ticks_usec()
		for t in 20:
			sim.load_state(saved)
		var load_ms := (Time.get_ticks_usec() - t0) / 20000.0
		var text := StateCodec.pack({"sim": saved})
		print("%8d  %7.2f  %7.2f  %7.2f  %8.1f" % [n, step_ms, save_ms, load_ms, text.length() / 1024.0])
	quit()
