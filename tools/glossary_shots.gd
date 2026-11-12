extends SceneTree
## Screenshots of the Glossary in pictures (polish round 7):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/glossary_shots.gd -- out=<file.png> [part=<Glossary topic id>] [read=1] [scroll=<px>]
##     [help=<topic id>] [tiles=1]
## For a phone, run at 844x390 (`--resolution 844x390`, screen 844x390x24): the list is then a page of
## tiles; `part` opens one (`tiles=1` shows the tiles). `read` puts the focus on the page, `scroll` scrolls
## it, `help` shoots the "?" popup of that part instead of the Info screen.

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	if args.has("help"):
		var holder := Control.new()
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		var back := ColorRect.new()
		back.color = Color("3a3542")
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(back)
		root.add_child(holder)
		var h: Node = load("res://scripts/game/help_popup.gd").new()
		holder.add_child(h)
		h.open(StringName(args.help))
		await _settle()
		_save()
		return
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await _settle()
	menu._show_info()
	menu._info_tabs.current_tab = 1
	await _settle()
	var g: GlossaryView = menu._glossary
	if args.has("part"):
		var id := StringName(args.part)
		if UiTheme.small_screen():
			if not args.has("tiles"):
				g._open_tile(id)
		else:
			g.buttons[id].grab_focus()
			if args.has("read"):
				g.reader.grab_focus()
	await _settle()
	if args.has("scroll"):
		g.reader.scroll_vertical = int(args.scroll)
		await _settle()
	_save()


func _settle() -> void:
	for k in 6:
		await process_frame


func _save() -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args.get("out", "user://glossary.png"))
	quit()
