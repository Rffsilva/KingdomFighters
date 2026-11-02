extends SceneTree
## Looks for nodes left behind by scene changes: opens and frees each scene several
## times (running it for some frames) and prints the object, node and orphan counts.
##   godot --headless --path . --script res://tools/scene_leak_probe.gd -- rounds=6 frames=120 scenes=courtyard,dungeon

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var rounds := 6
	var frames := 120
	var names := ["main_menu", "characters", "training_room", "courtyard", "survivors", "dungeon", "versus", "duel_pit", "tutorial"]
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"rounds": rounds = int(kv[1])
			"frames": frames = int(kv[1])
			"scenes": names = kv[1].split(",")
	for n in names:
		var line := "%-14s" % n
		for r in rounds:
			var scene := load("res://scenes/%s.tscn" % n) as PackedScene
			var node := scene.instantiate()
			root.add_child(node)
			for f in frames:
				await process_frame
			node.queue_free()
			for f in 3:
				await process_frame
			line += "  %d/%d/%d" % [Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)]
		if OS.get_cmdline_user_args().has("orphans"):
			Node.print_orphan_nodes()
		print(line, "   (objects/nodes/orphans after each round)")
	quit()
