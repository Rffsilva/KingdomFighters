extends SceneTree
## Plays the courtyard for a while (and opens and frees it a few times) and prints the
## object, node, orphan and memory counts, to see whether a scene keeps growing.
##   godot --headless --path . --script res://tools/scene_soak.gd -- frames=6000 rounds=4

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://soak_roster.json"
const ACCOUNT := "user://soak_account.json"


func _init() -> void:
	_run.call_deferred()


func _stats(label: String) -> void:
	print("%-22s objects %d  nodes %d  orphans %d  resources %d  static %.1f MB" % [label,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


func _run() -> void:
	var frames := 6000
	var rounds := 4
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"frames": frames = int(kv[1])
				"rounds": rounds = int(kv[1])
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 4
	roster.slots[1] = c
	roster.save()
	Courtyard.roster_path = SAVE
	Courtyard.account_path = ACCOUNT
	Screen.courtyard_slot = 1
	for r in rounds:
		var yard = load("res://scenes/courtyard.tscn").instantiate()
		root.add_child(yard)
		for f in frames:
			if f % 90 == 0:
				var ev := InputEventKey.new()
				ev.keycode = [KEY_D, KEY_S, KEY_A, KEY_W][(f / 90) % 4]
				ev.physical_keycode = ev.keycode
				ev.pressed = true
				Input.parse_input_event(ev)
			await process_frame
			if f % 2000 == 1999:
				_stats("round %d frame %d" % [r, f + 1])
		yard.queue_free()
		for f in 3:
			await process_frame
		_stats("round %d freed" % r)
		Node.print_orphan_nodes()
	quit()
