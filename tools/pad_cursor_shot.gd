extends SceneTree
## Shot of the right-stick cursor on the main menu:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/pad_cursor_shot.gd -- <out.png>

func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var scene: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	root.add_child(scene.instantiate())
	for i in 20:
		await process_frame
	var cursor: Node = root.get_node("PadCursor")
	cursor.step(Vector2(0, 0.0), 0.1)
	cursor.show_cursor()
	cursor.position = Vector2(640, 360)
	# Walk it onto a button, as the stick would.
	for i in 12:
		cursor.step(Vector2(0.0, 0.8), 0.016)
		await process_frame
	for i in 5:
		await process_frame
	var focus := root.get_viewport().gui_get_focus_owner()
	print("cursor at ", cursor.position, " focus ", focus.name if focus else "none", " hovered ", root.get_viewport().gui_get_hovered_control())
	var args := OS.get_cmdline_user_args()
	root.get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/pad_cursor.png")
	quit()
