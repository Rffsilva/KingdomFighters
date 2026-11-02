extends SceneTree
## Looks for memory growth: plays an Online Survivors game (SurvivorGame) headless
## with a rollback-like load of a saved state every few ticks, and prints the
## engine's object, resource, orphan and static memory counts each 30 seconds.
##   godot --headless --path . --script res://tools/leak_probe.gd -- seconds=600 players=2 rollback=1

func _init() -> void:
	var seconds := 300
	var players := 1
	var rollback := true
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"seconds": seconds = int(kv[1])
			"players": players = int(kv[1])
			"rollback": rollback = kv[1] != "0"
	var sheets: Array = []
	for i in players:
		sheets.append(SurvivorCards.sample_character(&"barbarian", 10))
	var game := SurvivorGame.new(sheets, 11)
	var inputs: Array[SimInput] = []
	for i in SurvivorGame.SEATS:
		var inp := SimInput.new()
		inp.auto_flags = AutoFlags.SURVIVOR
		inputs.append(inp)
	var saved: Array[Dictionary] = []
	for t in seconds * 60:
		inputs[0].move_dir = (t / 90) % 8
		game.step(inputs)
		game.step_events()
		if rollback:
			if t % 8 == 0:
				saved.append(game.save())
				if saved.size() > 12:
					saved.pop_front()
			if t % 50 == 49:
				game.load(saved[maxi(saved.size() - 4, 0)])
		if t % 1800 == 1799:
			print("%4d s  objects %d  resources %d  orphans %d  static %.1f MB  fighters %d" % [
				(t + 1) / 60, Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, game.sim.fighters.size()])
		if game.over():
			print("run over at %d s" % (t / 60))
			break
	quit()
