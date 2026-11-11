extends SceneTree
## Screenshot of the loot summary the courtyard shows on arrival: focus must
## be on Continue (a gold rim), the gear tiles above it.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/loot_summary_shot.gd -- out=/tmp/loot.png

const SHOT_FRAME := 20
var _summary: Node
var _frames := 0
var _out := "/tmp/loot_summary.png"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_summary = preload("res://scripts/game/chest_reveal.gd").new()
	root.add_child(_summary)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames == 2:
		var loot := ChestLoot.new()
		loot.jewels = [2, 1, 0]
		loot.gold = 120
		_summary.show_loot(loot, {"stored": [], "sold": [], "gold": 120}, 100, 0)
	if _frames == SHOT_FRAME:
		RenderingServer.force_draw(false)
		var focus := root.gui_get_focus_owner()
		print("focus owner: ", focus.text if focus is Button else focus)
		root.get_texture().get_image().save_png(_out)
		quit(0)
