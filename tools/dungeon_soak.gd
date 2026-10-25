extends SceneTree
## Times a 4-player dungeon game and prints checksums of its state, to prove a sim speed-up changes nothing:
## run it before and after and compare the "sum" lines (and the ms numbers for the gain).
##   godot --headless --path . --script res://tools/dungeon_sim_check.gd -- [ticks=3000] [level=4] [seed=7] [theme=crypt]

func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1]
	var ticks := int(args.get("ticks", "3000"))
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % args.get("theme", "crypt"))
	var party: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	var base: FighterStats = load("res://data/fighters/player.tres")
	for i in 4:
		party.append({"name": "P%d" % i, "level": 20})
		var s := DungeonGame.player_stats(base)
		s.team = DungeonRunner.PLAYER_TEAM
		presets.append(s)
	var run := DungeonRun.new(theme, int(args.get("level", "4")), int(args.get("seed", "7")), party)
	var game := DungeonGame.new(run, presets, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var rooms: Array = game.map.rooms
	var inputs: Array[SimInput] = []
	var step_us := 0
	var win_us := 0
	var last_us := 0
	var save_us := 0
	var saves := 0
	var hash_acc := 0
	for t in ticks:
		if t % 240 == 0 and t > 0:
			# Everyone to the next room, so the monsters wake and fight.
			var r = rooms[(t / 240) % rooms.size()]
			for p in game.runner.players:
				game.sim.fighters[p].pos = game.map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
		inputs.clear()
		for i in 4:
			var inp := SimInput.new()
			inp.move_dir = rng.randi_range(-1, 7)
			inp.light_attack = rng.randi_range(0, 9) == 0
			inp.medium_attack = rng.randi_range(0, 24) == 0
			inp.heavy_attack = rng.randi_range(0, 49) == 0
			inp.dodge = rng.randi_range(0, 39) == 0
			inp.special_x = rng.randi_range(0, 59) == 0
			inputs.append(inp)
		var t0 := Time.get_ticks_usec()
		game.step(inputs)
		last_us = Time.get_ticks_usec() - t0
		step_us += last_us
		if t % 3 == 0:
			var t1 := Time.get_ticks_usec()
			var saved := game.save()
			save_us += Time.get_ticks_usec() - t1
			saves += 1
		if t % 2000 == 1999:
			var ko := game.sim.fighters.filter(func(f): return f.status == FighterState.Status.KO).size()
			print("SOAK tick %d fighters %d ko %d projectiles %d pickups %d gold %d events %d step(last 2000) %.3f ms" % [t + 1, game.sim.fighters.size(), ko,
				game.sim.projectiles.size(), game.sim.pickups.size(), game.sim.gold, game.sim.events.size(), win_us / 2000.0 / 1000.0])
			win_us = 0
		win_us += last_us
		if t % 100 == 99:
			hash_acc = ("%d|%d" % [hash_acc, game.checksum()]).hash()
			print("tick %d  fighters %d  checksum %d" % [t + 1, game.sim.fighters.size(), game.checksum()])
	print("sum %d" % hash_acc)
	print("step %.3f ms/tick   save %.2f ms/save   (%d fighters at the end)" % [step_us / 1000.0 / ticks, save_us / 1000.0 / saves, game.sim.fighters.size()])
	# Going back: load a save and play the same ticks again must give the same state.
	var saved := game.save()
	var before := game.checksum()
	game.load(saved)
	print("load round trip ok: ", game.checksum() == before)
	quit()
