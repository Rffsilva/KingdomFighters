extends SceneTree
## Screenshots of the Weapon Master's window (polish round 7, the pictures sample):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/weapon_master_shots.gd -- out=<file.png> [weapon=war_hammer] [points=400]
##     [picks=1,0] [back=<png>] [focus=ender:1] [script=res://scripts/game/weapon_master.gd]
## For a phone, run the window at 844x390 (`--resolution 844x390`, screen 844x390x24).
## `weapon` is the main hand (data/weapons/<id>/<id>.tres), `points` its mastery,
## `picks` the equipped ender and Unique, `focus` the tile to focus (kind:index),
## `script` another copy of the window (an older one, for before / after sheets).

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	var back := ColorRect.new()
	back.color = Color("3a3542")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	root.add_child(layer)
	layer.add_child(back)
	if args.has("back"):
		# back=<png>: a picture (the courtyard) dimmed behind the window, as the game shows it.
		var pic := TextureRect.new()
		pic.texture = ImageTexture.create_from_image(Image.load_from_file(args.back))
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		layer.add_child(pic)
		var dim := ColorRect.new()
		dim.color = Color(0.05, 0.04, 0.07, 0.6)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(dim)
	var sheet := CharacterSheet.new()
	sheet.name = args.get("name", "Brann")
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	sheet.level = int(args.get("level", "12"))
	var weapon: String = args.get("weapon", "war_hammer")
	sheet.weapons[0] = load("res://data/weapons/%s/%s.tres" % [weapon, weapon])
	var ms := WeaponMastery.set_for(sheet.weapons[0])
	if ms:
		sheet.weapon_mastery[String(ms.family)] = int(args.get("points", "0"))
		var picks: PackedStringArray = args.get("picks", "0,0").split(",")
		WeaponMastery.pick(sheet, ms, &"ender", int(picks[0]))
		WeaponMastery.pick(sheet, ms, &"unique", int(picks[1]))
	var m: Node = load(args.get("script", "res://scripts/game/weapon_master.gd")).new()
	root.add_child(m)
	m.open(sheet)
	for k in 6:
		await process_frame
	if args.has("focus") and m.get("tiles") != null:
		var want: PackedStringArray = args.focus.split(":")
		for t in m.tiles:
			if String(t.kind) == want[0] and t.index == int(want[1]):
				t.tile.grab_focus()
	elif args.has("focus"):
		# The old window: its buttons in order, enders then Uniques (disabled ones can't take focus).
		var want: PackedStringArray = args.focus.split(":")
		var n := int(want[1]) + (3 if want[0] == "unique" else 0)
		var buttons := m.find_children("*", "Button", true, false).filter(func(b): return b.autowrap_mode != 0)
		if n < buttons.size() and not buttons[n].disabled:
			buttons[n].grab_focus()
	for k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args.get("out", "user://weapon_master.png"))
	quit()
