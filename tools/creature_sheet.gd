extends SceneTree
## Throwaway: the creature kit on the dungeon stone. Every kind of one family (column), natural colour on top and the five
## run colours below, saved as a PNG.
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 --script res://tools/creature_sheet.gd -- out=/tmp/x.png sect=quad|bird|serp [only=wolf] [zoom=1]
const ArenaView := preload("res://scripts/game/arena_view.gd")
const QUADS := [&"wolf", &"hound", &"boar", &"bull", &"lion", &"bear", &"stag", &"fox", &"ram", &"cat"]
const BIRDS := [&"falcon", &"raven", &"eagle", &"owl", &"crane", &"phoenix"]
const SERPS := [&"snake", &"wyrm", &"dragon"]
const RUN_COLORS := [Color("c83a3a"), Color("4aa84a"), Color("8a4ac8"), Color("3aa8a8"), Color("d8b030")]
const NATURAL := {&"wolf": Color("8a8f9a"), &"hound": Color("a07850"), &"boar": Color("7a5a48"), &"bull": Color("8a4a3a"),
	&"lion": Color("d0a050"), &"bear": Color("6a4a3a"), &"stag": Color("b08a58"), &"fox": Color("d8702a"), &"ram": Color("c8c0a8"),
	&"cat": Color("9a8a78"), &"falcon": Color("7a8aa8"), &"raven": Color("3a3448"), &"eagle": Color("8a6a40"), &"owl": Color("b8a070"),
	&"crane": Color("e0e0e8"), &"phoenix": Color("e8602a"), &"snake": Color("5a9a4a"), &"wyrm": Color("4a8a9a"), &"dragon": Color("b83a3a")}
const ROWS := 6
var _view: ArenaView
var _st: SkillStage
var _zoom := 1.0
var _only := ""
var _sect := "quad"
var _cw := 230.0
var _ch := 190.0
var _kinds: Array


func _init() -> void:
	var out := "/tmp/claude-0/kit/sheet.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("zoom="):
			_zoom = float(a.substr(5))
		if a.begins_with("only="):
			_only = a.substr(5)
		if a.begins_with("sect="):
			_sect = a.substr(5)
	_kinds = {"quad": QUADS, "bird": BIRDS, "serp": SERPS}[_sect]
	if _sect == "serp":
		_cw = 560.0
	if _only != "":
		_kinds = [StringName(_only)]
		_cw = 380.0
		_ch = 300.0
	var vp := SubViewport.new()
	vp.size = Vector2i(int(_cw * _kinds.size()), int(_ch * ROWS))
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	_view = ArenaView.new()
	vp.add_child(_view)
	_st = SkillStage.new(_view)
	_view.draw.connect(_paint)
	_view.queue_redraw()
	await process_frame
	await process_frame
	await process_frame
	vp.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit(0)


func _paint() -> void:
	var st: ArtStyle = ArenaView.STYLE
	_view.draw_rect(Rect2(0, 0, _cw * _kinds.size(), _ch * ROWS), st.stone.lerp(st.stone_light, 0.5))
	for i in _kinds.size():
		var kd: StringName = _kinds[i]
		_view.draw_string(ThemeDB.fallback_font, Vector2(_cw * i + 6, 16), String(kd), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		for r in ROWS:
			var col: Color = NATURAL[kd] if r == 0 else RUN_COLORS[r - 1]
			var big := r == 0
			var cx := _cw * (i + 0.5)
			var gy := _ch * (r + 0.86)
			if _only != "":
				gy = _ch * (r + 0.8)
			var flip := -1.0 if r % 2 == 1 else 1.0
			match _sect:
				"quad":
					StageCreatures.quadruped(_st, Vector2(cx, gy), flip, (1.15 if big else 0.95) * _zoom, kd, col, 1.0, 0.1 + 0.13 * r)
				"bird":
					var g := Vector2(cx, gy - 10)
					StageCreatures.bird(_st, g + Vector2(0, -60), g, flip, (1.0 if big else 0.8) * _zoom, kd, col, 1.0, 0.2 + 0.17 * r)
				"serp":
					var pts := PackedVector2Array()
					var base := Vector2(cx, gy - 30)
					for n in 24:
						var u := float(n) / 23.0
						pts.append(base + Vector2(-_cw * 0.45 + u * _cw * 0.9, -sin(u * TAU * 1.2) * 26.0 * _zoom - u * 20.0))
					StageCreatures.serpent(_st, pts, 20.0 * _zoom * (1.35 if kd != &"snake" else 0.9), kd, col, 1.0)
