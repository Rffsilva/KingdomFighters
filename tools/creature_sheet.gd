extends SceneTree
## Throwaway: the creature kit on the dungeon stone, every kind, two sizes and both facings, saved as a PNG.
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 --script res://tools/creature_sheet.gd -- out=/tmp/x.png zoom=1
const ArenaView := preload("res://scripts/game/arena_view.gd")
const QUADS := [&"wolf", &"hound", &"boar", &"bull", &"lion", &"bear", &"stag", &"fox", &"ram"]
const BIRDS := [&"falcon", &"raven", &"eagle", &"owl", &"crane", &"phoenix"]
const SERPS := [&"snake", &"wyrm", &"dragon"]
const CW := 300.0
const CH := 260.0
var _view: ArenaView
var _st: SkillStage
var _zoom := 1.0
var _only := ""


func _init() -> void:
	var out := "/tmp/claude-0/beasts/sheet.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("zoom="):
			_zoom = float(a.substr(5))
		if a.begins_with("only="):
			_only = a.substr(5)
	var rows := 6
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CW * 9), int(CH * rows))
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
	var img := vp.get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	quit(0)


func _paint() -> void:
	var st: ArtStyle = ArenaView.STYLE
	_view.draw_rect(Rect2(0, 0, CW * 9, CH * 6), st.stone.lerp(st.stone_light, 0.5))
	var col := {&"wolf": Color("8a8f9a"), &"hound": Color("a07850"), &"boar": Color("7a5a48"), &"bull": Color("8a4a3a"),
		&"lion": Color("d0a050"), &"bear": Color("6a4a3a"), &"stag": Color("b08a58"), &"fox": Color("d8702a"), &"ram": Color("c8c0a8"),
		&"falcon": Color("7a8aa8"), &"raven": Color("3a3448"), &"eagle": Color("8a6a40"), &"owl": Color("b8a070"), &"crane": Color("e0e0e8"),
		&"phoenix": Color("e8602a"), &"snake": Color("5a9a4a"), &"wyrm": Color("4a8a9a"), &"dragon": Color("b83a3a")}
	for i in QUADS.size():
		var kd: StringName = QUADS[i]
		if _only != "" and _only != String(kd):
			continue
		var c := Vector2(CW * (i + 0.5), CH * 0.82)
		StageCreatures.quadruped(_st, c, 1.0, 1.25 * _zoom, kd, col[kd], 1.0, 0.1)
		var c2 := Vector2(CW * (i + 0.5), CH * 1.82)
		StageCreatures.quadruped(_st, c2, -1.0, 0.6 * _zoom, kd, col[kd], 1.0, 0.35)
		_view.draw_string(ThemeDB.fallback_font, Vector2(CW * i + 6, CH * 0.12), String(kd), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if true:
		for i in BIRDS.size():
			var kd: StringName = BIRDS[i]
			var g := Vector2(CW * (i + 0.5), CH * 2.88)
			StageCreatures.bird(_st, g + Vector2(0, -100 * _zoom), g, 1.0, 1.0 * _zoom, kd, col[kd], 1.0, 0.2)
			var g2 := Vector2(CW * (i + 0.5), CH * 3.88)
			StageCreatures.bird(_st, g2 + Vector2(0, -50), g2, -1.0, 0.6 * _zoom, kd, col[kd], 1.0, 0.72)
			_view.draw_string(ThemeDB.fallback_font, Vector2(CW * i + 6, CH * 2.12), String(kd), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if true:
		for i in SERPS.size():
			var kd: StringName = SERPS[i]
			var base := Vector2(CW * (i * 2 + 1.0), CH * 5.7)
			var pts := PackedVector2Array()
			for n in 24:
				var u := float(n) / 23.0
				pts.append(base + Vector2(-CW * 0.9 + u * CW * 1.8, -sin(u * TAU * 1.5) * 38.0 * _zoom - u * 20.0))
			StageCreatures.serpent(_st, pts, 16.0 * _zoom * (1.5 if kd != &"snake" else 0.8), kd, col[kd], 1.0)
			_view.draw_string(ThemeDB.fallback_font, Vector2(CW * i * 2 + 6, CH * 4.12), String(kd), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
