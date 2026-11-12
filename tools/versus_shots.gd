extends SceneTree
## Screenshots of the Versus pickers and the emblem windows (polish round 7, pictures
## over text):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/versus_shots.gd -- <mode> out=<file.png> [pads=1] [chars=2]
##     [cursor=4] [locked=1]
## For a phone, run the window at 844x390 (`--resolution 844x390`, screen 844x390x24).
## Modes: versus_sides, versus_chars (each side's grid; `pads` gamepads connected,
## `chars` saved characters after the presets, `cursor` P1's tile, `locked` P2 picked),
## herald, herald_online, warden (with a party to join and a kept run), combat_ask,
## online_pick (Online Versus's pick page; `pick` picks a tile).

const KB := InputBindings.KEYBOARD_CONTROLLER
const WATCHDOG_SECONDS := 60

var args := {}


func _initialize() -> void:
	var mode := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 1 and mode == "":
			mode = a
		else:
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	args["mode"] = mode
	# A script that fails to parse stops _run mid way: quit instead of waiting for the caller's timeout.
	create_timer(WATCHDOG_SECONDS).timeout.connect(func():
		push_error("versus_shots: gave up after %d s (a script error?)" % WATCHDOG_SECONDS)
		quit(2))
	_run.call_deferred()


## A new node of the script at `path`, or null (and the tool quits with 1) when it does not parse.
func _new(path: String) -> Node:
	var script: Script = load(path)
	if script == null or not script.can_instantiate():
		push_error("versus_shots: %s does not parse" % path)
		quit(1)
		return null
	return script.new()


func _characters(presets: Array[FighterStats], n: int, archetypes: Array[StringName]) -> Array[FighterStats]:
	var out: Array[FighterStats] = []
	var kinds := ["ranger", "cleric", "barbarian", "wizard", "monk"]
	var names := ["Wolfgangmark", "Sister Ilsa", "Brann", "Odo", "Mei"]
	for k in n:
		var c := CharacterSheet.new()
		c.name = names[k % names.size()]
		c.start_as(load("res://data/archetypes/%s.tres" % kinds[k % kinds.size()]))
		c.level = 7 + 5 * k
		out.append(c.to_preset(presets))
		archetypes.append(c.archetype)
	return out


func _run() -> void:
	var back := ColorRect.new()
	back.color = Color("3a3542")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	root.add_child(layer)
	layer.add_child(back)
	var mode: String = args.mode
	match mode:
		"versus_sides", "versus_chars":
			var catalog: TrainingCatalog = load("res://data/training_catalog.tres")
			var presets: Array[FighterStats] = []
			presets.assign(catalog.presets)
			var archetypes: Array[StringName] = []
			var saved := _characters(presets, int(args.get("chars", "2")), archetypes)
			presets.append_array(saved)
			var setup := VersusSetup.new(KB, presets.size())
			var select: CanvasLayer = _new("res://scripts/game/versus_select.gd")
			if select == null:
				return
			select.setup = setup
			select.presets = presets
			if "character_archetypes" in select:
				select.character_archetypes = archetypes
			root.add_child(select)
			await process_frame
			var pads := int(args.get("pads", "1"))
			var list: Array[int] = [KB]
			for p in pads:
				list.append(p)
			setup.set_controllers(list)
			if pads > 0:
				setup.place(0, 1)
			if mode == "versus_chars":
				setup.pick[0] = int(args.get("cursor", "4"))
				if args.get("locked", "1") == "1":
					setup.pick[1] = presets.size() - 1
					setup.locked[1] = true
				select.show_characters()
			else:
				select.show_sides()
		"herald", "herald_online":
			var m: Node = _new("res://scripts/game/herald_menu.gd")
			if m == null:
				return
			_over().add_child(m)
			m.sheet = _sheet()
			m.open(mode == "herald_online")
		"warden":
			var m: Node = _new("res://scripts/game/warden_desk.gd")
			if m == null:
				return
			_over().add_child(m)
			m.sheet = _sheet()
			var members: Array[Dictionary] = [{"name": "Brann", "level": 12, "archetype": &"barbarian"},
				{"name": "Sister Ilsa", "level": 11, "archetype": &"cleric"}]
			m.open(members, true, "", [{"run": 3, "text": "Join Odo's party on the field (act 2, 2 of 4)"},
				{"resume": 9, "text": "Continue the kept run (act 3, 11:40 left)"}])
		"online_pick":
			# Online Versus's pick page, as it opens once the friend has joined (view only).
			var scene: PackedScene = load("res://scenes/online_versus.tscn")
			if scene == null or not scene.can_instantiate():
				push_error("versus_shots: online_versus.tscn does not load")
				quit(1)
				return
			var online: Node = scene.instantiate()
			root.add_child(online)
			await process_frame
			online.is_host = true
			online.screen = online.Screen.HOSTING
			online._on_connected()
			if args.has("pick"):
				online._pick(int(args.pick))
		"combat_ask":
			var m: Node = _new("res://scripts/game/combat_ask_card.gd")
			if m == null:
				return
			root.add_child(m)
			m.open()
		_:
			push_error("unknown mode %s" % mode)
			quit(1)
			return
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args.get("out", "user://versus_shot.png"))
	quit()


## A layer over the backdrop for the windows that are plain Controls.
func _over() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 5
	root.add_child(l)
	return l


func _sheet() -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Brann"
	c.start_as(load("res://data/archetypes/barbarian.tres"))
	c.level = 12
	return c
