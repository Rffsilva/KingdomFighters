extends SceneTree
## The Characters screen with its Family color row and banner bands (docs/design/art-style.md, Family color):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/family_color_shots.gd -- out=<file.png> [hex=#3f78d0]
## Phone: `-screen 0 844x390x24` and `--resolution 844x390`.

func _init() -> void:
	run.call_deferred()


func run() -> void:
	var out := "/tmp/family_row.png"
	var hex := "#3f78d0"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("hex="):
			hex = a.substr(4)
	var screen: Control = load("res://scenes/characters.tscn").instantiate()
	screen.roster = CharacterRoster.new("user://family_shot_roster.json")
	root.add_child(screen)
	for k in 2:
		var c := CharacterSheet.new()
		c.name = ["Brann", "Sister Ilsa"][k]
		c.start_as(load("res://data/archetypes/%s.tres" % ["barbarian", "cleric"][k]))
		c.level = 12 + k
		c.family_color = hex
		screen.roster.slots[k] = c
	screen._show_slots()
	for k in 12:
		await process_frame
	root.get_texture().get_image().save_png(out)
	quit()
