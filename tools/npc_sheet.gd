extends SceneTree
## A contact sheet of the NPCs as they are drawn in the game (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/npc_sheet.gd -- out=npcs.png [ids=a,b,...] [facing=2] [act=0.5] [zoom=2] [bg=none]
## Every cast entry of data/kingdom/npc_cast.json in a row (or the ids given), at `zoom`, standing facing `facing`
## (0 east, turning clockwise on screen, 2 toward the camera) or `facing=all` for the five drawn facings of the first id.
## `bg=none` leaves the background clear and the names off (a figure to lay on another picture).
## `act=0..1` shows the NPC mid act (its weapon move). Looks at `NpcFigures` itself, so it is what the courtyard shows.

class Sheet extends Node2D:
	var figures := NpcFigures.new()
	var ids: Array = []
	var facing := 2
	var act := 0.0
	var zoom := 3.0
	var cols := 6
	var cell := Vector2(75, 115)
	var clear := false
	func _draw() -> void:
		if not clear:
			draw_rect(Rect2(Vector2.ZERO, Vector2(cols * cell.x, ceil(ids.size() / float(cols)) * cell.y)), Color(0.28, 0.33, 0.24))
		for i in ids.size():
			var id: StringName = ids[i][0]
			var at := Vector2((i % cols + 0.5) * cell.x, (i / cols + 1) * cell.y - 14.0)
			figures.fighter(id).facing = int(ids[i][1])
			figures.draw(self, id, at, int(ids[i][1]), act, 0)
			if not clear:
				draw_string(ThemeDB.fallback_font, at + Vector2(-37, 12), "%s" % id, HORIZONTAL_ALIGNMENT_CENTER, 74, 7, Color.WHITE)

var _args := {}
var _sheet: Sheet
var _frames := 0
var _vp: SubViewport


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_sheet = Sheet.new()
	var list: Array = _args["ids"].split(",") if _args.has("ids") else NpcFigures.ids_in()
	if _args.get("facing", "2") == "all":
		for f in [2, 1, 0, 7, 6]:
			_sheet.ids.append([list[0], f])
	else:
		for id in list:
			_sheet.ids.append([StringName(id), int(_args.get("facing", "2"))])
	_sheet.act = float(_args.get("act", "0"))
	_sheet.zoom = float(_args.get("zoom", "3"))
	_sheet.cols = int(_args.get("cols", "6"))
	_sheet.clear = _args.get("bg", "") == "none"
	_sheet.scale = Vector2(_sheet.zoom, _sheet.zoom)
	_vp = SubViewport.new()
	_vp.size = Vector2i(Vector2(_sheet.cols * _sheet.cell.x, ceil(_sheet.ids.size() / float(_sheet.cols)) * _sheet.cell.y) * _sheet.zoom)
	_vp.transparent_bg = _sheet.clear
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_vp)
	_vp.add_child(_sheet)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 6:
		var img := _vp.get_texture().get_image()
		img.save_png(_args.get("out", "user://npcs.png"))
		quit()
	return false
