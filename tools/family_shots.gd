extends SceneTree
## Shots of the menus round 7's "one family" pass touched, in the game's own
## window (themed, as the player sees them): the Sound gallery, Trainer, pause,
## Rename, Delete, Gatekeeper, Warden, main menu.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/family_shots.gd -- out=<dir> [name ...]
## Phone: `-screen 0 844x390x24` and `--resolution 844x390`.

var _out := "/tmp"


func _init() -> void:
	run.call_deferred()


func _sheet() -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Hero"
	c.start_as(load("res://data/archetypes/barbarian.tres"))
	return c


func _members() -> Array[Dictionary]:
	var a: Array[Dictionary] = []
	a.append({"name": "Hero", "level": 12, "archetype": "barbarian"})
	return a


func _shot(label: String) -> void:
	for k in 12:
		await process_frame
	get_root().get_texture().get_image().save_png("%s/%s.png" % [_out, label])
	print("shot ", label)


## The courtyard's look under a window: a themed dim backdrop.
func _stage() -> Node:
	var c := Node.new()
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.1, 0.1)
	bg.size = Vector2(1280, 720)
	c.add_child(bg)
	root.add_child(c)
	return c


func _case(which: String) -> void:
	match which:
		"main":
			var m: Control = load("res://scenes/main_menu.tscn").instantiate()
			root.add_child(m)
			m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await _shot("main_menu")
			m._show_settings()
			await _shot("settings_audio")
			m._show_sound_test()
			await _shot("sound_gallery")
			m.queue_free()
		"trainer":
			var screen: Control = load("res://scenes/characters.tscn").instantiate()
			screen.roster = CharacterRoster.new("user://audit_roster.json")
			root.add_child(screen)
			var c := _sheet()
			c.name = "Brann"
			c.level = 12
			screen.roster.slots[0] = c
			screen._show_trainer(0)
			await _shot("trainer")
			screen._start_stats(0)
			await _shot("trainer_level_stats")
			screen._start_respend(0)
			await _shot("trainer_stats")
			screen._show_name(0)
			await _shot("rename")
			screen._show_delete(0)
			await _shot("delete")
			screen.queue_free()
		"pause":
			var st: Node = _stage()
			var m: Node = load("res://scripts/game/courtyard_menu.gd").new(InputBindings.new())
			root.add_child(m)
			m.open()
			await _shot("pause")
			st.queue_free()
			m.queue_free()
		"gate":
			var st: Node = _stage()
			var m: Node = load("res://scripts/game/dungeon_gate.gd").new()
			m.sheet = _sheet()
			root.add_child(m)
			m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			m.open(_members())
			await _shot("gatekeeper")
			st.queue_free()
			m.queue_free()
		"warden":
			var st: Node = _stage()
			var m: Node = load("res://scripts/game/warden_desk.gd").new()
			root.add_child(m)
			m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			m.open(_members())
			await _shot("warden")
			st.queue_free()
			m.queue_free()


func run() -> void:
	var names: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		else:
			names.append(a)
	if names.is_empty():
		names = ["main", "trainer", "pause", "gate", "warden"]
	for n in names:
		await _case(n)
	quit(0)
