extends SceneTree
## Screenshots of the Timeline Manager's window (polish round 7, the pictures pass):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/timeline_shots.gd -- out=<file.png> [beaten=snaggle,fenwick,choir] [rewind=snaggle]
##     [focus=<boss id>|clock:<region id>] [strike=<region id>] [script=res://scripts/game/timeline_manager.gd]
## For a phone, run at 844x390 (`--resolution 844x390`, screen 844x390x24).
## `beaten` the field bosses the character has beaten, `rewind` bosses then turned back through the window,
## `strike` a land whose great clock is struck once (waiting for the second strike), `focus` the tile to focus,
## `script` another copy of the window (an older one, for before / after sheets; focus is ignored there).

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _region_of(id: StringName) -> WorldRegion:
	for r in WorldRun.REGIONS:
		if r.boss_camps.has(id) or r.id == id:
			return r
	return null


func _run() -> void:
	var back := ColorRect.new()
	back.color = Color("3a3542")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	root.add_child(layer)
	layer.add_child(back)
	var sheet := CharacterSheet.new()
	sheet.name = args.get("name", "Brann")
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	sheet.level = int(args.get("level", "14"))
	for id in String(args.get("beaten", "")).split(",", false):
		sheet.note_quest(WorldRun.boss_flag(StringName(id)))
	var m: Node = load(args.get("script", "res://scripts/game/timeline_manager.gd")).new()
	root.add_child(m)
	m.open(sheet)
	for k in 4:
		await process_frame
	var fresh: bool = m.get("tiles") != null
	if fresh:
		for id in String(args.get("rewind", "")).split(",", false):
			m._on_boss(_region_of(StringName(id)), StringName(id))
		if args.has("strike"):
			m._on_clock(_region_of(StringName(args.strike)))
		if args.has("focus"):
			var want: String = args.focus
			for t in m.tiles:
				if (want.begins_with("clock:") and t.kind == &"clock" and String(t.region) == want.substr(6)) \
						or (t.kind == &"boss" and String(t.id) == want):
					t.tile.grab_focus()
	for k in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args.get("out", "user://timeline.png"))
	quit()
