extends SceneTree
## Screenshots of the quest windows (polish round 7, pictures over text): the
## Helper's Quests tab and the quest log, on a seeded level 12 character.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/quest_shots.gd -- out=<file.png> [screen=helper|log] [tab=0..4]
##     [focus=<n>] [script=res://...] [fresh=1]
## For a phone, run at 844x390 (`--resolution 844x390`, screen 844x390x24).
## `tab` is the log's tab (0 Active, 1 Available, 2 Done, 3 All, 4 Skills),
## `focus` the n-th quest row to focus, `script` another copy of the window
## (an older one, for before / after sheets), `fresh` a new level 1 character.

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


static func seeded(fresh := false) -> CharacterSheet:
	var sheet := CharacterSheet.new()
	sheet.name = "Brann"
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	if fresh:
		return sheet
	sheet.level = 12
	var done := 0
	for q in QuestBook.main_chain():
		if done >= 18:
			break
		sheet.quests_done.append(q.id)
		done += 1
	sheet.quests_done.append("tutorial_beginner")
	sheet.quests_accepted.assign(["tutorial_beginner", "upgrades_3", "world_3"])
	sheet.quest_flags["upgrades_done"] = 2
	sheet.quest_flags["world_camps_cleared"] = 1
	sheet.quest_flags["survivors_best_seconds"] = 200
	QuestBook.refresh(sheet, QuestBook.Context.new())
	return sheet


func _run() -> void:
	var back := ColorRect.new()
	back.color = Color("3a3542")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	root.add_child(layer)
	layer.add_child(back)
	var sheet := seeded(args.has("fresh"))
	var screen: String = args.get("screen", "log")
	var path: String = args.get("script", "res://scripts/game/%s.gd" % ("helper" if screen == "helper" else "quest_log"))
	var m: Node = load(path).new()
	root.add_child(m)
	if screen == "helper":
		m.sheet = sheet
		m.open()
		m._show_page(true)
	else:
		m.open(sheet, QuestBook.Context.new())
		if args.has("tab"):
			m._set_tab(int(args.tab))
	for k in 6:
		await process_frame
	if args.has("focus"):
		var rows := m.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.focus_mode != Control.FOCUS_NONE and (b.get("quest") != null or b.autowrap_mode != 0 or b.alignment == HORIZONTAL_ALIGNMENT_LEFT))
		var n := int(args.focus)
		if n < rows.size():
			rows[n].grab_focus()
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	if args.has("debug"):
		for r in m.find_children("*", "QuestRow", true, false):
			print(r.name_label.text, " row ", r.size, " min ", r.custom_minimum_size, " margin ", r._margin.get_combined_minimum_size(), " label ", r.name_label.size, r.name_label.get_combined_minimum_size())
	root.get_texture().get_image().save_png(args.get("out", "user://quests.png"))
	quit()
